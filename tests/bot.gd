## Prosty gracz do sprawdzania balansu: zachłannie wybiera najlepszy ruch.
class_name Bot
extends RefCounted


static func score(run: Run, fight: Fight) -> float:
	var total: float = run.r.hp * 1.2
	var incoming := 0
	for i in fight.alive():
		var e: Dictionary = fight.s.enemies[i]
		var m := fight.move(e)
		var hit: int = fight.hit_value(e) * m.get("x", 1)
		incoming += hit
		total -= e.hp * 0.7 + e.block * 0.4 + 9.0
		total += minf(e.bleed, 8) * 2.0
		if m.t == "steal" and e.took < m.n and not e.weak:
			total -= 14.0
	total -= maxf(0.0, incoming - fight.s.block) * 1.1
	total += minf(fight.s.block, incoming) * 0.05
	for d in fight.s.dice:
		if not d.used:
			total += 2.0
	return total


## Wykonuje jedną turę i kończy ją.
static func turn(run: Run, fight: Fight) -> void:
	for step in 14:
		if fight.s.result != "":
			return
		var target := -1
		for i in fight.alive():
			if target < 0 or fight.s.enemies[i].hp < fight.s.enemies[target].hp:
				target = i
		var best := score(run, fight) + 0.01
		var move: Array = []
		for die in fight.s.dice.size():
			for action in ["bite", "guard", "growl"]:
				for t in fight.alive():
					if fight.can_dog(die, action):
						fight.dog(die, action, t)
						var value := score(run, fight)
						if value > best:
							best = value
							move = ["dog", die, action, t]
						fight.undo()
			for item in run.worn_items():
				if item.id == "paczka" and run.r.hp > run.r.max_hp * 0.3:
					continue
				if fight.can_use(die, item.uid):
					fight.use(die, item.uid, target)
					var value := score(run, fight)
					if value > best:
						best = value
						move = ["use", die, item.uid, target]
					fight.undo()
		if move.is_empty():
			if not fight.reroll():
				break
		elif move[0] == "dog":
			fight.dog(move[1], move[2], move[3])
		else:
			fight.use(move[1], move[2], move[3])
	if fight.s.result == "":
		fight.end_turn()


## Zakłada najlepsze rzeczy, łączy w kuźni, ulepsza i buduje: to, co robi gracz na poczcie.
static func tend(run: Run) -> void:
	for round_ in 40:
		var groups := run.forge_groups()
		if groups.is_empty() or run.forge(groups[0].slot, groups[0].q) < 0:
			break
	for slot in Data.SLOTS:
		var list := run.spare(slot)
		list.sort_custom(func(a, b): return run.score(a) > run.score(b))
		if not list.is_empty() and (run.worn(slot).is_empty() or run.score(list[0]) > run.score(run.worn(slot))):
			run.equip(list[0].uid)
	while run.meta.choices > 0:
		var offer := run.skill_offer()
		if offer.is_empty():
			break
		run.learn(offer[run.rng.randi() % offer.size()])
	var built := true
	while built:
		built = false
		for id in ["kuznia", "warsztat", "lazaret", "buda", "zwiad", "magazyn"]:
			if run.build(id):
				built = true
	for round_ in 200:
		var best := {}
		for item in run.worn_items():
			if run.can_upgrade(item) and (best.is_empty() or run.upgrade_cost(item) < run.upgrade_cost(best)):
				best = item
		if best.is_empty() or not run.improve(best.uid):
			break


static func wear(run: Run, uid: int) -> void:
	var item := run.item_by_uid(uid)
	if not item.is_empty() and not item.on and run.score(item) > run.score(run.worn(run.def(item).slot)) + 0.5:
		run.equip(uid)


## Gra cały kurs. Zwraca statystyki.
static func play(run: Run, contract: String, log_: Dictionary) -> bool:
	run.start(contract)
	for step in 200:
		if not run.active() or run.r.pending.kind == "end":
			break
		match run.r.pending.kind:
			"map":
				var options: Array = run.node().links
				var pick: int = options[run.rng.randi() % options.size()]
				for c in options:
					var type: String = run.r.map[run.r.row + 1][c].type
					var ratio: float = float(run.r.hp) / run.r.max_hp
					if type == "camp" and ratio < 0.65:
						pick = c
					if type == "elite" and ratio > 0.8:
						pick = c
				run.enter(run.r.row + 1, pick)
			"fight":
				var fight := Fight.new(run)
				var type: String = fight.s.type
				var district: int = run.r.district
				var before: int = run.r.hp
				var hp_total: int = fight.s.total_hp
				while fight.s.result == "" and fight.s.turn < 30:
					turn(run, fight)
				var key := "%d-%s" % [district, type]
				var entry: Array = log_.get(key, [0, 0, 0, 0])
				entry[0] += 1
				entry[1] += fight.s.turn
				entry[2] += before - run.r.hp
				if fight.s.result != "won":
					entry[3] += 1
					log_[key] = entry
					run.finish(false)
					return false
				log_[key] = entry
				run.win_fight(type, hp_total)
			"reward":
				if not run.r.pending.talismans.is_empty():
					run.add_talisman(run.r.pending.talismans[0])
				var items: Array = run.r.pending.items.duplicate()
				var best := 0
				for i in items.size():
					if run.score(items[i]) > run.score(items[best]):
						best = i
				if not items.is_empty():
					wear(run, run.take(best))
				run.leave_reward()
			"event":
				var event: Dictionary = Data.EVENTS[run.r.pending.id]
				var enabled: Array = []
				for i in event.options.size():
					if run.option_enabled(event.options[i]):
						enabled.append(i)
				run.choose(enabled[run.rng.randi() % enabled.size()])
			"camp":
				var items: Array = run.worn_items().filter(run.can_upgrade)
				if run.r.hp > run.r.max_hp * 0.7 and not items.is_empty():
					run.camp_upgrade(items[run.rng.randi() % items.size()].uid)
				else:
					run.camp_rest()
			"trader":
				run.buy_talisman()
				if run.r.hp < run.r.max_hp * 0.6:
					run.buy_service("heal")
				for i in range(run.r.pending.items.size() - 1, -1, -1):
					var uid: int = run.meta.uid
					if run.buy_item(i):
						wear(run, uid)
				run.r.pending = {"kind": "map"}
	return run.r.pending.get("won", false)

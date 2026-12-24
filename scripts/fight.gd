## Walka na kościach. Cały stan siedzi w run.r.fight (zapis i cofanie ruchów).
class_name Fight
extends RefCounted

var run: Run
var history: Array = []  # migawki do cofania w obrębie tury


func _init(run_: Run) -> void:
	run = run_


var s: Dictionary:
	get:
		return run.r.fight


func begin(kinds: Array, type: String) -> void:
	run.r.fight = {"type": type, "turn": 0, "enemies": [], "dice": [], "block": 0, "thorns": 0, "bleed": 0,
		"rerolls": 0, "uses": {}, "fight_uses": {}, "locked": [], "dog_tired": false, "art": "", "weapon_used": false,
		"result": "", "total_hp": 0}
	var district: Dictionary = Data.DISTRICTS[run.r.district]
	var arts: Array = district.art
	s.art = arts[0 if type == "fight" else (2 if type == "boss" else 1)]
	for kind in kinds:
		s.enemies.append(_make(kind))
	for enemy in s.enemies:
		s.total_hp += enemy.max
	s.block = run.r.boon_block + (10 if run.has_talisman("kaptur") else 0)
	run.r.boon_block = 0
	run.r.curse_str = 0
	_new_turn(true)
	_plan_locks()


func _make(kind: String) -> Dictionary:
	var base: Dictionary = Data.ENEMIES[kind]
	var district: Dictionary = Data.DISTRICTS[run.r.district]
	var hp: float = base.hp * district.hp * run.zone_hp()
	if run.r.contract == "czarna" and run.r.cargo_hp > 0:
		hp *= 1.15
	return {"kind": kind, "hp": int(hp), "max": int(hp), "block": 0, "bleed": 0, "str": run.r.curse_str,
		"i": 0 if base.moves.size() > 4 else run.rng.randi() % base.moves.size(), "stun": false, "weak": false,
		"took": 0, "locks": [], "boss": kind in ["brute", "diver", "toll"], "rage": false}


# ---------- zapytania ----------

func info(enemy: Dictionary) -> Dictionary:
	return Data.ENEMIES[enemy.kind]


func move(enemy: Dictionary) -> Dictionary:
	var moves: Array = info(enemy).moves
	return moves[enemy.i % moves.size()]


## Obrażenia, które wróg zada w tej turze (z siłą i skalą dzielnicy).
func hit_value(enemy: Dictionary) -> int:
	var m := move(enemy)
	if not m.t in ["atk", "heavy", "dog", "lock"]:
		return 0
	var district: Dictionary = Data.DISTRICTS[run.r.district]
	var value: int = roundi(m.n * district.dmg * run.zone_dmg()) + enemy.str
	if enemy.weak:
		value = int(value * 0.65)
	return value


func steal_limit(enemy: Dictionary) -> int:
	return roundi(move(enemy).n * run.zone_hp())


func intent(enemy: Dictionary) -> Dictionary:
	if enemy.stun:
		return {"text": "Ogłuszony", "warn": false, "help": "Ten wróg straci swój ruch."}
	var m := move(enemy)
	var times: int = m.get("x", 1)
	var hit := hit_value(enemy)
	var extra: String = (" +%d osł." % m.block) if m.has("block") else ""
	match m.t:
		"atk":
			return {"text": ("Atak %d" % hit) + ("x%d" % times if times > 1 else "") + extra, "warn": false,
				"help": "Zaatakuje za %d." % (hit * times)}
		"heavy":
			return {"text": "CIOS %d!" % hit, "warn": true, "help": "Potężne uderzenie. Zbierz osłonę."}
		"charge":
			return {"text": "Szykuje się", "warn": false, "help": "Teraz nie atakuje, za turę uderzy mocno."}
		"block":
			return {"text": "Osłona %d" % m.n, "warn": false, "help": "Zasłoni się."}
		"bleed":
			return {"text": "Krwawienie %d" % m.n, "warn": true, "help": "Rany będą boleć przez kilka tur."}
		"buff":
			return {"text": "Siła +%d" % m.n + extra, "warn": false, "help": "Każdy jego cios będzie mocniejszy."}
		"lock":
			return {"text": "Chwyt %d" % hit, "warn": true,
				"help": "Atakuje i zablokuje Ci przedmiot oznaczony na czerwono w następnej turze."}
		"steal":
			return {"text": "KRADZIEŻ <%d" % steal_limit(enemy), "warn": true,
				"help": "Zadaj mu w tej turze %d obrażeń, inaczej uszkodzi ładunek (lub zabierze żetony)." % steal_limit(enemy)}
		"dog":
			return {"text": "Na Burka %d" % hit, "warn": true, "help": "Uderzy, a Burek straci następną kość."}
		"summon":
			return {"text": "Przyzywa", "warn": true, "help": "Wezwie szczura."}
	return {"text": "?", "warn": false, "help": ""}


func alive() -> Array:
	return range(s.enemies.size()).filter(func(i): return s.enemies[i].hp > 0)


func locked(uid: int) -> bool:
	return uid in s.locked


func uses_left(item: Dictionary) -> int:
	var d: Dictionary = run.def(item)
	var left: int = d.get("uses", 1) - int(s.uses.get(str(item.uid), 0))
	if d.has("per_fight"):
		left = mini(left, d.per_fight - int(s.fight_uses.get(str(item.uid), 0)))
	return left


static func matches(req: String, value: int) -> bool:
	match req:
		"any":
			return true
		"low":
			return value <= 3
		"high":
			return value >= 4
		"even":
			return value % 2 == 0
		"odd":
			return value % 2 == 1
		"six":
			return value == 6
	return false


func can_use(die: int, uid: int) -> bool:
	if s.result != "" or die < 0 or die >= s.dice.size():
		return false
	var d: Dictionary = s.dice[die]
	if d.used or d.dog:
		return false
	var item := run.item_by_uid(uid)
	if item.is_empty() or locked(uid) or uses_left(item) <= 0:
		return false
	var def: Dictionary = run.def(item)
	if not item.on or def.req == "" or (item.id == "paczka" and not run.r.sealed):
		return false
	return matches(def.req, d.v)


## Wartość efektu przedmiotu dla danej kości, z premiami.
func amount(item: Dictionary, effect: Array, value: int) -> int:
	var total: int = value * effect[1] + effect[2]
	if effect[0] in ["dmg", "aoe", "block", "heal", "bleed", "thorns"]:
		total = roundi(total * run.power(item))
	if effect[0] in ["dmg", "aoe", "block", "heal", "bleed"]:
		total += run.bonus(item)
	if effect[0] == "dmg" and run.has_talisman("licznik") and not s.weapon_used:
		total += 5
	if effect[0] == "bleed" and run.has_talisman("wstazka"):
		total += 2
	return total


# ---------- ruchy gracza ----------

func _snapshot() -> void:
	history.append(run.r.fight.duplicate(true))
	history[-1]["_hp"] = run.r.hp
	history[-1]["_sealed"] = run.r.sealed


func can_undo() -> bool:
	return not history.is_empty() and s.result == ""


func undo() -> bool:
	if not can_undo():
		return false
	var past: Dictionary = history.pop_back()
	run.r.hp = past._hp
	run.recalc()
	run.r.sealed = past._sealed
	for key in ["_hp", "_sealed"]:
		past.erase(key)
	run.r.fight = past
	return true


func use(die: int, uid: int, target: int) -> Array:
	var events: Array = []
	if not can_use(die, uid):
		return events
	_snapshot()
	var item := run.item_by_uid(uid)
	var def: Dictionary = run.def(item)
	var value: int = s.dice[die].v
	s.dice[die].used = true
	s.uses[str(uid)] = int(s.uses.get(str(uid), 0)) + 1
	if def.has("per_fight"):
		s.fight_uses[str(uid)] = int(s.fight_uses.get(str(uid), 0)) + 1
	target = _target(target)
	for effect in def.fx:
		var n := amount(item, effect, value)
		match effect[0]:
			"dmg":
				s.weapon_used = true
				_damage(events, "hero", target, n)
			"aoe":
				for i in alive():
					_damage(events, "hero", i, n)
			"block":
				s.block += n
				events.append({"type": "block", "on": "hero", "text": "+%d osłony" % n})
			"heal":
				var healed := mini(n, run.r.max_hp - run.r.hp)
				run.r.hp += healed
				events.append({"type": "heal", "on": "hero", "text": "+%d" % healed})
			"bleed":
				if s.enemies[target].hp > 0:
					s.enemies[target].bleed += n
					events.append({"type": "text", "on": target, "text": "Krwawi %d" % n})
			"thorns":
				s.thorns += n
			"plus":
				_add_die(mini(6, value + effect[2]), false)
				events.append({"type": "die", "on": "hero", "text": ""})
			"split":
				_add_die(int(value / 2.0), false)
				_add_die(value - int(value / 2.0), false)
				events.append({"type": "die", "on": "hero", "text": ""})
			"flip":
				_add_die(7 - value, false)
				events.append({"type": "die", "on": "hero", "text": ""})
			"newdie":
				_add_die(clampi(n, 1, 6), false)
				events.append({"type": "die", "on": "hero", "text": "Nowa kość"})
			"reroll":
				s.rerolls += effect[2]
			"dogdie":
				_add_die(value, true)
				events.append({"type": "die", "on": "dog", "text": "Hau!"})
	_after_die(events, value)
	_phase(events)
	if item.id == "paczka":
		run.r.sealed = false
		events.append({"type": "seal", "on": "hero", "text": "PIECZĘĆ PĘKA"})
	_check()
	return events


func dog_power(value: int) -> int:
	return value + 2 + run.passive("dog")


## Burek: "bite" gryzie, "guard" osłania, "growl" (kość 4+) osłabia wroga i płoszy złodzieja.
func can_dog(die: int, action: String) -> bool:
	if s.result != "" or die < 0 or die >= s.dice.size():
		return false
	var d: Dictionary = s.dice[die]
	return d.dog and not d.used and (action != "growl" or d.v >= 4)


func dog(die: int, action: String, target: int) -> Array:
	var events: Array = []
	if not can_dog(die, action):
		return events
	_snapshot()
	var value: int = s.dice[die].v
	s.dice[die].used = true
	target = _target(target)
	match action:
		"bite":
			_damage(events, "dog", target, dog_power(value))
		"guard":
			s.block += dog_power(value)
			events.append({"type": "block", "on": "dog", "text": "+%d osłony" % dog_power(value)})
		"growl":
			s.enemies[target].weak = true
			events.append({"type": "text", "on": target, "text": "Spłoszony"})
	_after_die(events, value)
	_phase(events)
	_check()
	return events


func _after_die(events: Array, value: int) -> void:
	if value % 2 == 0 and run.has_talisman("zebatka"):
		s.block += 3
	if value == 6 and run.passive("six_aoe") > 0:
		for i in alive():
			_damage(events, "hero", i, run.passive("six_aoe"))


func reroll() -> bool:
	if s.result != "" or s.rerolls <= 0 or s.dice.all(func(d): return d.used):
		return false
	s.rerolls -= 1
	for d in s.dice:
		if not d.used:
			d.v = _roll()
	history.clear()
	return true


func _target(target: int) -> int:
	if target >= 0 and target < s.enemies.size() and s.enemies[target].hp > 0:
		return target
	var list := alive()
	return 0 if list.is_empty() else list[0]


func _damage(events: Array, who: String, target: int, value: int) -> void:
	var enemy: Dictionary = s.enemies[target]
	if enemy.hp <= 0:
		return
	var absorbed := mini(enemy.block, value)
	enemy.block -= absorbed
	var through := value - absorbed
	enemy.hp = maxi(0, enemy.hp - through)
	enemy.took += through
	events.append({"type": "hit", "who": who, "on": target, "v": through,
		"text": "-%d" % through if through > 0 else "Zablokowane", "kill": enemy.hp <= 0})


## Boss poniżej połowy zdrowia wpada w szał: osłona i mocniejsze ciosy.
func _phase(events: Array) -> void:
	for i in s.enemies.size():
		var enemy: Dictionary = s.enemies[i]
		if enemy.get("boss", false) and not enemy.rage and enemy.hp > 0 and enemy.hp * 2 <= enemy.max:
			enemy.rage = true
			enemy.str += roundi(4 * run.zone_dmg())
			enemy.block += roundi(enemy.max * 0.08)
			events.append({"type": "block", "on": i, "text": "SZAŁ!"})


func _check() -> void:
	if alive().is_empty():
		s.result = "won"
	elif run.r.hp <= 0:
		s.result = "lost"


func _roll() -> int:
	var low := 2 if run.has_talisman("olow") else 1
	return run.rng.randi_range(low, 6)


func _add_die(value: int, is_dog: bool) -> void:
	s.dice.append({"v": value, "dog": is_dog, "used": false})


func _new_turn(first := false) -> void:
	s.turn += 1
	s.uses = {}
	s.thorns = run.passive("thorns")
	s.weapon_used = false
	history.clear()
	if not first:
		s.block = int(s.block / 2.0) if run.has_talisman("szew") else 0
	s.block += run.passive("turn_block")
	for enemy in s.enemies:
		enemy.took = 0
		enemy.weak = false
	s.dice = []
	var count := 3 + (1 if run.has_talisman("stempel") else 0)
	for i in count:
		_add_die(_roll(), false)
	if run.has_talisman("zeton"):
		var values: Array = s.dice.map(func(d): return d.v)
		for v in values:
			if values.count(v) >= 2:
				_add_die(_roll(), false)
				break
	if not s.dog_tired:
		_add_die(_roll(), true)
		if run.has_talisman("obroza"):
			_add_die(_roll(), true)
	s.dog_tired = false
	s.rerolls = 1 + run.passive("reroll") + (1 if run.has_talisman("mapa") else 0) + (1 if first and run.has_talisman("kaptur") else 0)


## Ruch wrogów i nowa tura.
func end_turn() -> Array:
	var events: Array = []
	if s.result != "":
		return events
	s.locked = []
	var lost := 0
	for i in s.enemies.size():
		var enemy: Dictionary = s.enemies[i]
		if enemy.hp <= 0:
			continue
		enemy.block = 0
		if enemy.bleed > 0:
			enemy.hp = maxi(0, enemy.hp - enemy.bleed)
			events.append({"type": "hit", "who": "bleed", "on": i, "v": enemy.bleed, "text": "-%d krew" % enemy.bleed, "kill": enemy.hp <= 0})
			enemy.bleed -= 1
			if enemy.hp <= 0:
				continue
		if enemy.stun:
			enemy.stun = false
			enemy.i += 1
			continue
		var m := move(enemy)
		var hit := hit_value(enemy)
		if m.has("block"):
			enemy.block += m.block
		match m.t:
			"atk", "heavy", "dog", "lock":
				for n in m.get("x", 1):
					lost += _strike(events, i, hit)
				if m.t == "dog":
					s.dog_tired = run.passive("dog_safe") == 0
				if m.t == "lock":
					for uid in enemy.locks:
						s.locked.append(uid)
			"block":
				enemy.block += m.n
				events.append({"type": "block", "on": i, "text": "Osłona %d" % m.n})
			"bleed":
				s.bleed += maxi(0, m.n - run.passive("bleed_resist"))
				events.append({"type": "text", "on": "hero", "text": "Krwawienie!"})
			"buff":
				enemy.str += m.n
				events.append({"type": "text", "on": i, "text": "Siła +%d" % m.n})
			"steal":
				if enemy.took < steal_limit(enemy) and not enemy.weak:
					if run.r.cargo_hp > 0:
						run.damage_cargo(-1)
						events.append({"type": "text", "on": "hero", "text": "Ładunek uszkodzony!"})
					else:
						run.r.tokens = maxi(0, run.r.tokens - 12)
						events.append({"type": "text", "on": "hero", "text": "-12 żetonów"})
				else:
					events.append({"type": "text", "on": i, "text": "Nie dał rady"})
			"summon":
				if alive().size() < 3:
					_summon(events)
		enemy.i += 1
	if s.bleed > 0 and run.r.hp > 0:
		run.r.hp = maxi(0, run.r.hp - s.bleed)
		lost += s.bleed
		events.append({"type": "hurt", "who": "bleed", "on": "hero", "v": s.bleed, "text": "-%d krew" % s.bleed})
		s.bleed -= 1
	if lost >= 12 and run.r.contract == "leki" and run.r.cargo_hp > 0:
		run.damage_cargo(-1)
		events.append({"type": "text", "on": "hero", "text": "Leki potłuczone!"})
	_check()
	if s.result == "":
		if s.turn >= 7:
			for enemy in s.enemies:
				enemy.str += roundi(2 * run.zone_dmg())
			events.append({"type": "text", "on": "hero", "text": "Mgła gęstnieje!"})
		_new_turn()
		_plan_locks()
	return events


func _strike(events: Array, who: int, hit: int) -> int:
	if run.r.hp <= 0:
		return 0
	var absorbed := mini(s.block, hit)
	s.block -= absorbed
	var through := hit - absorbed
	run.r.hp = maxi(0, run.r.hp - through)
	events.append({"type": "hurt", "who": who, "on": "hero", "v": through,
		"text": "-%d" % through if through > 0 else "Blok!"})
	if s.thorns > 0:
		var enemy: Dictionary = s.enemies[who]
		enemy.hp = maxi(0, enemy.hp - s.thorns)
		events.append({"type": "hit", "who": "bleed", "on": who, "v": s.thorns, "text": "-%d kolce" % s.thorns, "kill": enemy.hp <= 0})
	return through


func _summon(events: Array) -> void:
	var rat := _make("rat")
	for i in s.enemies.size():
		if s.enemies[i].hp <= 0:
			s.enemies[i] = rat
			events.append({"type": "summon", "on": i, "text": "Szczur!"})
			return
	s.enemies.append(rat)
	events.append({"type": "summon", "on": s.enemies.size() - 1, "text": "Szczur!"})


## Zapowiada, które przedmioty zostaną chwycone, żeby gracz mógł je jeszcze użyć.
func _plan_locks() -> void:
	for enemy in s.enemies:
		enemy.locks = []
		var m := move(enemy)
		if enemy.hp <= 0 or m.t != "lock":
			continue
		var items: Array = run.worn_items().filter(func(i): return run.def(i).req != "" and i.id != "paczka")
		for n in m.get("k", 1):
			if not items.is_empty():
				var item: Dictionary = items[run.rng.randi() % items.size()]
				items.erase(item)
				enemy.locks.append(item.uid)


## Przedmioty, które wróg zamierza chwycić (do czerwonego podświetlenia).
func threatened() -> Array:
	var list: Array = []
	for i in alive():
		list.append_array(s.enemies[i].locks)
	return list

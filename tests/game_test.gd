## godot --headless -s tests/game_test.gd
## Zasady gry, zapis i pełny kurs rozegrany prawdziwymi dotknięciami ekranu.
extends SceneTree

var main
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, what: String) -> void:
	print(("ok   " if condition else "BŁĄD ") + what)
	failed = failed or not condition


func _rules() -> void:
	var run := Run.new()
	run.rng.seed = 3
	run.start("leki")
	check(run.r.bag.size() == 7, "startowy plecak z ładunkiem i paczką")
	var overlap := false
	for item in run.r.bag:
		var def: Dictionary = run.def(item)
		overlap = overlap or not run.fits(item.id, item.x, item.y, item.uid) or item.x + def.w > run.r.bag_w
	check(not overlap, "przedmioty się nie nakładają")
	check(run.r.map.size() == Run.ROWS and run.r.map[Run.ROWS - 1][0].type == "boss", "mapa kończy się bossem")
	for row in range(1, Run.ROWS):
		for c in run.r.map[row].size():
			if not run.r.map[row - 1].any(func(n): return c in n.links):
				check(false, "nieosiągalne pole mapy")

	run.enter(1, run.node().links[0])
	check(run.r.pending.kind == "fight", "wejście w walkę")
	var fight := Fight.new(run)
	fight.s.dice = [{"v": 2, "dog": false, "used": false}, {"v": 5, "dog": true, "used": false}]
	var lom: int = run.r.bag[0].uid
	var proca: int = run.r.bag[2].uid
	var glany: int = run.r.bag[3].uid
	check(fight.can_use(0, proca) and not fight.can_use(1, proca), "proca przyjmuje małe kości, nie kość Burka")
	var before: int = fight.s.enemies[0].hp
	fight.use(0, lom, 0)
	check(fight.s.enemies[0].hp < before and not fight.can_use(0, glany), "kość zużyta, wróg ranny")
	check(fight.undo() and fight.s.enemies[0].hp == before and not fight.s.dice[0].used, "cofnięcie ruchu")
	fight.use(0, glany, 0)
	check(fight.s.dice.size() == 3 and fight.s.dice[2].v == 5, "buty powiększają kość")
	check(fight.can_dog(1, "growl"), "Burek warczy przy 4+")

	var path := "user://test4.json"
	run.save(path)
	var loaded := Run.new()
	loaded.load_from(path)
	check(loaded.r.pending.kind == "fight" and loaded.r.fight.dice.size() == 3 and loaded.r.bag.size() == 7
		and loaded.r.hp == run.r.hp, "zapis w środku walki")

	var wins := 0
	var log_ := {}
	for i in 60:
		var bot_run := Run.new()
		bot_run.rng.seed = 900 + i
		if Bot.play(bot_run, ["leki", "listy", "czarna"][i % 3], log_):
			wins += 1
	print("automat wygrał %d z 60 kursów" % wins)
	check(wins > 15 and wins < 52, "gra nie jest ani za łatwa, ani niemożliwa")


func _run() -> void:
	_rules()
	root.size = Vector2i(720, 1280)
	main = load("res://main.tscn").instantiate()
	main.save_path = ""
	main.speed = 25.0
	root.add_child(main)
	await _frames(8)
	await _tap("new_run")
	await _tap("take_listy")
	await _tap("go")
	check(main.screen == "map", "dotyk: start kursu")
	await _tap("bag")
	check(main.screen == "bag", "dotyk: plecak")
	var bandage: Dictionary = main.run.r.bag[4]
	await _tap("item%d" % bandage.uid)
	await _tap("cell4_3")
	check(main.run.item_at(4, 3).get("id", "") == "bandaz", "dotyk: przełożenie przedmiotu")
	await _tap("done")
	main.run.rng.seed = 11
	await _tap("node1_%d" % main.run.node().links[0])
	check(main.screen == "fight", "dotyk: walka")
	check(main.overlay != null, "samouczek w pierwszej walce")
	await _tap("resume")
	await _tap("die0")
	await _tap("reroll")
	check(main.run.r.fight.rerolls == 0, "dotyk: przerzut")

	# cały kurs przez prawdziwe przyciski; wrogów osłabiamy, żeby dojść do końca
	var seen := {}
	for step in 500:
		if main.screen == "end":
			break
		seen[main.screen] = true
		match main.screen:
			"fight":
				await _fight_by_touch()
			"map":
				var row: int = main.run.r.row + 1
				await _tap("node%d_%d" % [row, main.run.node().links[0]])
			"reward":
				var data: Dictionary = main.run.r.pending
				if not data.talismans.is_empty():
					await _tap("talisman_" + data.talismans[0])
				elif not data.items.is_empty() and main.run.find_spot(data.items[0]).x >= 0:
					await _tap("take_" + data.items[0])
				else:
					await _tap("skip")
			"story", "result":
				await _tap("go")
			"event":
				var options: Array = Data.EVENTS[main.run.r.pending.id].options
				for i in range(options.size() - 1, -1, -1):
					if main.run.option_enabled(options[i]):
						await _tap("option%d" % i)
						break
			"camp":
				await _tap("rest")
			"trader":
				await _tap("go")
			_:
				break
	check(main.screen == "end" and main.run.r.pending.won, "dotyk: cały kurs do doręczenia (%s)" % ", ".join(seen.keys()))
	await _tap("hub")
	check(main.screen == "hub" and main.run.meta.stamps > 20 and main.run.meta.wins == 1, "znaczki po kursie")
	await _tap("unlocks")
	await _tap("unlock_tokens")
	check(main.run.has_unlock("tokens"), "dotyk: zakup ulepszenia")
	await _tap("back")
	await _tap("letters")
	await _tap("back")

	# aplikacja zamknięta po ostatnim ciosie: po powrocie walka musi się rozliczyć
	main.run.start("listy")
	main.run.r.helped = true
	main.run.enter(1, main.run.node().links[0])
	for enemy in main.run.r.fight.enemies:
		enemy.hp = 0
	main.run.r.fight.result = "won"
	main.route()
	await _frames(20)
	check(main.screen == "reward", "przerwana wygrana walka daje łup")

	# wstrząs w chwili, gdy nowy ekran ma jeszcze zawyżoną wysokość, nie może jej utrwalić
	var tall := Control.new()
	tall.custom_minimum_size = Vector2(0, 4000)
	main.page.add_child(tall)
	await _frames(3)
	main.speed = 1.0
	main.shake(16.0)
	await create_timer(0.4).timeout
	main.show_hub()
	await _frames(5)
	check(main.margin.size.y <= 1281.0, "wstrząs nie psuje układu ekranu")
	quit(1 if failed else 0)


func _fight_by_touch() -> void:
	for enemy in main.run.r.fight.enemies:
		enemy.hp = mini(enemy.hp, 6)
		enemy.bleed = 0
	main.run.r.hp = main.run.r.max_hp
	for turn in 12:
		if main.screen != "fight":
			return
		var view = main.page.get_node("fight")
		var state: Dictionary = main.run.r.fight
		for die in state.dice.size():
			if main.screen != "fight" or state.result != "":
				break
			if die >= state.dice.size() or state.dice[die].used:
				continue
			await _tap("die%d" % die)
			if state.dice[die].dog:
				await _tap("dog_bite")
			else:
				for item in main.run.r.bag:
					if item.id != "paczka" and view.fight.can_use(die, item.uid):
						await _tap("item%d" % item.uid)
						break
			await _settle()
		if main.screen == "fight" and state.result == "":
			await _tap("end")
			await _settle()
	if main.screen == "fight":
		check(false, "walka nie chce się skończyć")


func _settle() -> void:
	for f in 900:
		await process_frame
		if main.screen != "fight":
			return
		var view = main.page.get_node_or_null("fight")
		if view and not view.busy:
			break
	await _frames(2)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _find(node: Node, text: String) -> Button:
	if node.is_queued_for_deletion():
		return null
	if node is Button and node.name == text:
		return node
	for child in node.get_children():
		var found := _find(child, text)
		if found:
			return found
	return null


## Dotknięcie ekranu w środku przycisku, tak jak na telefonie.
func _tap(text: String) -> void:
	await _frames(3)
	var button := _find(main, text)
	if button == null:
		check(false, "brak przycisku %s na ekranie %s" % [text, main.screen])
		return
	var at: Vector2 = root.get_final_transform() * button.get_global_rect().get_center()
	if not Rect2(Vector2.ZERO, Vector2(root.size)).has_point(at):
		check(false, "przycisk %s poza ekranem: %s" % [text, at])
	for pressed in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = at
		touch.pressed = pressed
		Input.parse_input_event(touch)
		Input.flush_buffered_events()
		await _frames(2)

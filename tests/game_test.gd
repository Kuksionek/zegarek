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
	check(run.bag.size() == 9 and run.worn_items().size() == 8 and not run.worn("package").is_empty(), "startowy strój, paczka i zapas w torbie")
	check(run.r.max_hp == 78 and run.r.hp == 78, "zdrowie liczy się ze stroju")
	var bandage: Dictionary = run.spare("gadget")[0]
	var sling: int = run.worn("gadget").uid
	check(run.equip(bandage.uid) and run.worn("gadget").id == "bandaz" and run.spare("gadget").size() == 1, "zmiana gadżetu")
	run.equip(sling)
	var padded := run.add_item("watowane")
	check(run.has_better("pants"), "podpowiedź o lepszych spodniach")
	run.equip(padded)
	check(run.r.max_hp == 88 and run.r.hp == 88, "lepsze spodnie dają zdrowie")
	run.r.hp = 40
	run.equip(run.spare("pants")[0].uid)
	run.equip(padded)
	check(run.r.hp <= 40, "przebieranie nie leczy za darmo")
	run.r.hp = run.r.max_hp
	check(not run.salvage(padded), "nie można rozebrać założonej rzeczy")
	check(Data.TIERS.size() == 11 and run.make_item("lom", 10).aff.size() == 4 and run.make_item("lom", 0).aff.is_empty(), "11 rzadkości, wyższe mają premie")
	check(run.stats(run.make_item("siekiera", 5)).Atak > run.stats(run.make_item("siekiera", 0)).Atak * 1.8, "rzadkość wzmacnia broń")
	check(run.r.map.size() == Run.ROWS and run.r.map[Run.ROWS - 1][0].type == "boss", "mapa kończy się bossem")
	for row in range(1, Run.ROWS):
		for c in run.r.map[row].size():
			if not run.r.map[row - 1].any(func(n): return c in n.links):
				check(false, "nieosiągalne pole mapy")

	run.enter(1, run.node().links[0])
	check(run.r.pending.kind == "fight", "wejście w walkę")
	var fight := Fight.new(run)
	fight.s.dice = [{"v": 2, "dog": false, "used": false}, {"v": 5, "dog": true, "used": false}]
	var lom: int = run.worn("weapon").uid
	var proca: int = run.worn("gadget").uid
	var glany: int = run.worn("boots").uid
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
	check(loaded.r.pending.kind == "fight" and loaded.r.fight.dice.size() == 3 and loaded.bag.size() == run.bag.size()
		and loaded.r.hp == run.r.hp, "zapis w środku walki")

	var wins := 0
	var log_ := {}
	for i in 60:
		var bot_run := Run.new()
		bot_run.rng.seed = 900 + i
		if Bot.play(bot_run, ["leki", "listy", "czarna"][i % 3], log_):
			wins += 1
	print("automat wygrał %d z 60 kursów" % wins)
	check(wins > 12 and wins < 52, "pierwsza strefa nie jest ani za łatwa, ani niemożliwa")

	var forge := Run.new()
	forge.rng.seed = 5
	forge.outfit()
	for i in 3:
		forge.add_item("kask", 1)
	forge.add_item("maska", 1)
	forge.meta.scrap = 100
	var made := forge.forge("hat", 1)
	check(made >= 0 and int(forge.item_by_uid(made).q) == 2, "kuźnia: trzy w jedną lepszą")
	forge.gain_xp(500)
	check(forge.meta.level > 1 and forge.skill_offer().size() == 3 and forge.learn(forge.meta.offer[0]), "awans i wybór umiejętności")
	forge.meta.zone_max = 20
	forge.meta.zone = 20
	check(forge.zone_hp() > 4.0 and forge.roll_tier() >= 2, "dalsze strefy: mocniejsi wrogowie, lepsze łupy")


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
	check(main.screen == "equip", "dotyk: ekwipunek")
	await _tap("slot_gadget")
	check(main.overlay != null, "dotyk: wybór gadżetu z porównaniem")
	await _tap("equip")
	check(main.run.worn("gadget").id == "bandaz" and main.overlay == null, "dotyk: założenie")
	await _tap("slot_gadget")
	await _tap("equip")
	await _tap("slot_hat")
	await _tap("close")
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
				elif not data.items.is_empty():
					await _tap("take0")
					if main.overlay != null:
						await _tap("yes")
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
	check(main.screen == "hub" and main.run.meta.stamps > 20 and main.run.meta.wins == 1 and main.run.meta.zone_max == 2
		and main.run.meta.letters == 1, "nagrody po kursie: znaczki, strefa 2, list")
	main.run.meta.stamps = 500
	await _tap("base")
	await _tap("build_lazaret")
	check(main.run.building("lazaret") == 1, "dotyk: rozbudowa poczty")
	await _tap("back")
	for i in 3:
		main.run.add_item("skorzane", 0)
	main.run.meta.scrap = 100
	await _tap("forge")
	await _tap("forge_pants_0")
	await _tap("no")
	check(main.run.bag.any(func(i): return Data.ITEMS[i.id].slot == "pants" and int(i.q) == 1), "dotyk: kuźnia")
	await _tap("back")
	main.run.gain_xp(400)
	main.show_hub()
	await _tap("skills_new")
	var learned: String = main.run.meta.offer[0]
	await _tap("skill_" + learned)
	check(main.run.meta.skills.get(learned, 0) >= 1, "dotyk: umiejętność")
	await _tap("back")
	await _tap("gear")
	await _tap("slot_pants")
	await _tap("up_worn")
	await _tap("close")
	await _tap("done")
	check(main.screen == "hub", "dotyk: ekwipunek z poczty")
	await _tap("new_run")
	await _tap("zone_less")
	check(main.run.meta.zone == 1, "dotyk: wybór strefy")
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
				for item in main.run.worn_items():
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

## godot --headless -s tests/game_test.gd
## Zasady gry, balans i prawdziwe dotknięcia przycisków.
extends SceneTree

var main
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, what: String) -> void:
	print(("ok   " if condition else "BŁĄD ") + what)
	failed = failed or not condition


## Rozsądny gracz: zasłona przed mocnym ciosem, opatrunek przy małym zdrowiu.
func smart(combat: Combat) -> String:
	var danger := combat.enemies.any(func(e): return e.hp > 0 and e.intent in ["heavy", "shot"] and not e.stun)
	if danger and combat.can_use("guard"):
		return "guard"
	if combat.game.hp < combat.game.max_hp() * 0.4 and combat.can_use("bandage"):
		return "bandage"
	for skill in ["bomb", "bite", "smash"]:
		if skill in combat.available() and combat.can_use(skill):
			return skill
	return "strike"


func rate(kinds: Array, level: int, clever: bool, weakened := false) -> int:
	var wins := 0
	for i in 200:
		var game := Game.new()
		game.rng.seed = 1000 + i
		while game.level < level:
			game.add_xp(game.xp_needed())
		game.hp = game.max_hp()
		var combat := Combat.new(game, kinds, weakened)
		var turns := 0
		while not combat.over() and turns < 60:
			turns += 1
			combat.act(smart(combat) if clever else "strike", combat.first_alive())
		if combat.won():
			wins += 1
	return wins


func _run() -> void:
	var table := {
		"szczury L1": rate(["rat", "rat"], 1, true),
		"pies+szabrownik L1": rate(["dog", "looter"], 1, true),
		"pies+kusznik L2": rate(["dog", "sniper"], 2, true),
		"Poborca L3": rate(["boss"], 3, true),
		"Poborca L3 bez głowy": rate(["boss"], 3, false),
		"słaby Poborca L3": rate(["boss"], 3, true, true),
	}
	print("wygrane z 200: ", table)
	check(table["szczury L1"] > 190, "pierwsza walka jest łatwa")
	check(table["Poborca L3"] > 100, "boss do pokonania z głową")
	check(table["Poborca L3 bez głowy"] < table["Poborca L3"] - 40, "taktyka ma znaczenie")

	var game := Game.new()
	game.tokens = 500
	check(game.buy(0), "zakup")
	game.equip(0)
	check(game.train("strength"), "trening")
	check(game.learn("fist") and not game.learn("bomb"), "talent za punkt")
	check(Story.can_go(game, "depot") and not Story.can_go(game, "mill"), "drogi na mapie")
	game.location = "depot"
	Story.choose(game, "help")
	check(game.flags.depot == "help" and game.bandages == 2, "wybór ma skutek")
	game.location = "bridge"
	check(Story.choose(game, "fight").weakened, "pomoc osłabia bossa")
	var path := "user://test3.json"
	game.save(path)
	var loaded := Game.new()
	loaded.load_from(path)
	check(loaded.location == "bridge" and loaded.flags.depot == "help" and loaded.has("fist")
		and loaded.max_hp() == game.max_hp(), "zapis i odczyt")

	root.size = Vector2i(720, 1280)
	main = load("res://main.tscn").instantiate()
	main.save_path = ""
	main.battle_speed = 20.0
	root.add_child(main)
	await _frames(5)
	await _tap("place_tunnel")
	await _frames(30)
	check(main.screen == "event" and main.game.location == "tunnel", "dotyk: droga do metra")
	await _tap("choice_fight")
	check(main.screen == "combat", "dotyk: walka")
	await _tap("enemy1")
	check(main.target == 1, "dotyk: wybór celu")
	for i in 30:
		if main.screen != "combat":
			break
		await _tap("skill_" + smart(main.combat))
		for f in 600:
			if not main.busy:
				break
			await process_frame
		await _frames(3)
	check(main.screen == "result", "walka skończona dotykiem")
	await _tap("back")
	check(main.screen == "map", "powrót na mapę")
	main.game.backpack = [main.game.make_item()]
	await _tap("nav_hero")
	await _tap("plecak0")
	await _tap("Załóż")
	check(main.game.equipment.size() == 1, "dotyk: założenie przedmiotu")
	await _tap("nav_talents")
	await _tap("learn_bite")
	check(main.game.has("bite"), "dotyk: nauka talentu")
	await _tap("nav_shop")
	main.game.tokens = 100
	main.show_shop()
	await _tap("supply_bandages")
	check(main.game.tokens == 85, "dotyk: zakup opatrunku")
	await _tap("nav_map")
	check(main.screen == "map", "dotyk: mapa z menu")
	quit(1 if failed else 0)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _find(node: Node, text: String) -> Button:
	if node is Button and not node.is_queued_for_deletion() and (node.name == text or node.text.begins_with(text)):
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
		check(false, "brak przycisku " + text)
		return
	var at: Vector2 = root.get_final_transform() * button.get_global_rect().get_center()
	for pressed in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = at
		touch.pressed = pressed
		Input.parse_input_event(touch)
		Input.flush_buffered_events()
		await _frames(2)

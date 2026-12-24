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


func _run() -> void:
	var game := Game.new()
	game.rng.seed = 7
	var wins := [0, 0, 0]
	for i in 200:
		var powers := [0.75, 1.0, 1.3]
		for tier in 3:
			if game.simulate(game.make_enemy("looter", 1, powers[tier])).won:
				wins[tier] += 1
	print("wygrane na poziomie 1 (z 200): ", wins)
	check(wins[0] > 190, "łatwe zlecenie jest łatwe")
	check(wins[2] > 40 and wins[2] < 190, "trudne zlecenie jest ryzykowne, ale możliwe")

	game.tokens = 500
	check(game.buy(0), "zakup")
	game.equip(0)
	check(game.equipment.size() == 1, "założony przedmiot")
	check(game.train("strength"), "trening")
	game.start_quest(1, 1000.0)
	check(game.seconds_left(1000.0) == 15.0 and game.seconds_left(2000.0) == 0.0, "czas trasy")
	game.finish_quest(true)
	check(game.active.is_empty() and game.quests.size() == 3, "koniec zlecenia")
	var path := "user://test2d.json"
	game.save(path)
	var loaded := Game.new()
	loaded.load_from(path)
	check(loaded.tokens == game.tokens and loaded.equipment.size() == 1 and loaded.total("strength") == game.total("strength"), "zapis i odczyt")

	root.size = Vector2i(720, 1280)
	main = load("res://main.tscn").instantiate()
	main.save_path = ""
	main.battle_speed = 20.0
	root.add_child(main)
	await _frames(5)
	await _tap("Zlecenia")
	check(main.screen == "quests", "dotyk: tablica zleceń")
	await _tap("Wyruszam")
	check(main.screen == "travel", "dotyk: wyruszenie")
	main.game.active.ends = 0.0
	await _frames(3)
	check(main.screen == "battle", "walka po dotarciu")
	await _tap("Pomiń")
	await _frames(40)
	await _tap("Dalej")
	check(main.screen == "hub", "powrót na pocztę")
	main.game.backpack = [main.game.make_item()]
	await _tap("Bohater")
	check(main.screen == "hero", "dotyk: bohater")
	await _tap("plecak0")
	await _tap("Załóż")
	check(main.game.equipment.size() == 1 and main.game.backpack.is_empty(), "dotyk: założenie przedmiotu")
	await _tap("Warsztat")
	check(main.screen == "shop", "dotyk: warsztat")
	await _tap("Poczta")
	check(main.screen == "hub", "dotyk: powrót na pocztę z menu")
	await _tap("Złomowisko")
	check(main.screen == "battle", "dotyk: złomowisko")
	quit(1 if failed else 0)


func _frames(count: int) -> void:
	for i in count:
		await process_frame


func _find(node: Node, text: String) -> Button:
	if node is Button and (node.text.begins_with(text) or node.name == text):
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

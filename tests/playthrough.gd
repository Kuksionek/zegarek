## Automatyczne przejście fabuły: godot --headless -s tests/playthrough.gd
extends SceneTree

var game
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func check(condition: bool, what: String) -> void:
	print(("ok   " if condition else "BŁĄD ") + what)
	failed = failed or not condition


func _run() -> void:
	game = load("res://main.tscn").instantiate()
	game.save_path = ""
	root.add_child(game)
	await process_frame
	game.set_process(false)

	_walk(game.NPC_POS)
	game.talk()
	check(game.dialog.visible, "rozmowa z Poczmistrzem")
	game.accept_meds()
	_walk(game.PARCEL_POS)
	check(game.hero.quest == game.Quest.DELIVER_MEDS, "podniesione leki")
	_walk(game.LAMP_POS)
	check(game.hero.quest == game.Quest.REPORT, "leki dostarczone")
	check(game.hero.level > 1, "awans na poziom %d" % game.hero.level)
	_walk(game.NPC_POS)
	game.talk()
	game.accept_sealed()
	_walk(game.SEALED_POS)
	_walk(game.NPC_POS)
	game.talk()
	game.deliver_sealed(true)
	check(game.hero.charm >= 3, "urok po otwarciu paczki")
	game.close_dialog()
	_walk(game.LAMP_POS)
	check(game.hero.quest == game.Quest.FREE, "szabrownik załatwiony")

	_walk(game.NPC_POS)
	game.hero.scrap = 50
	game.talk()
	game.buy("crowbar")
	check(game.hero.crowbar == 2, "ulepszony łom")

	var path := "user://test_save.json"
	game.hero.save(path)
	var loaded := Hero.new()
	loaded.load_from(path)
	check(loaded.level == game.hero.level and loaded.quest == game.hero.quest, "zapis i odczyt")
	quit(1 if failed else 0)


## Idzie do celu, walcząc po drodze i zamykając okna.
func _walk(target: Vector3) -> void:
	for i in 6000:
		if game.dialog.visible:
			game.close_dialog()
		var enemy: Dictionary = game._nearest_enemy(3.0)
		var to: Vector3 = target - game.player.position
		if not enemy.is_empty():
			game.hero.hp = game.hero.max_hp()
			to = enemy.node.position - game.player.position
			game.attack()
		elif to.length() < 1.0:
			return
		game.step(1.0 / 60.0, Vector2(to.x, to.z).normalized())
	check(false, "nie dotarto do %s" % target)

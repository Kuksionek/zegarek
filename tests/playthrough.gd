## Automatyczne przejście misji: godot --headless -s tests/playthrough.gd
extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	game.set_process(false)
	_walk(game, game.PARCEL_POS)
	var picked: bool = game.quest == game.Quest.DELIVER
	_walk(game, Vector3(0, 0, -27))
	# stój i walcz, aż pies padnie
	for i in 1200:
		game.attack_enemy()
		game.step(1.0 / 60.0, Vector2.ZERO)
	_walk(game, game.GOAL_POS)
	_walk(game, game.SEALED_POS)
	_walk(game, game.HOME_POS)
	var asked: bool = game.choice_panel.visible
	game.choose(false)
	var ok: bool = picked and asked and game.quest == game.Quest.DONE and game.tokens == 80 and game.enemy_hp <= 0
	print("paczka=%s misja=%d pies=%d zdrowie=%d" % [picked, game.quest, game.enemy_hp, game.hp])
	# chleb rozwiązuje spotkanie bez walki
	game.quest = game.Quest.PICK_UP
	game.enemy_hp = 3
	game.player.position = game.enemy.position + Vector3(0, 0, 4)
	game.throw_bread()
	ok = ok and game.enemy_hp == 0 and game.bread == 0
	print("OK" if ok else "BŁĄD")
	quit(0 if ok else 1)


func _walk(game, target: Vector3) -> void:
	for i in 3000:
		var to: Vector3 = target - game.player.position
		if to.length() < 1.0:
			return
		game.attack_enemy()
		game.step(1.0 / 60.0, Vector2(to.x, to.z).normalized())

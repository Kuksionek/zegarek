## Prawdziwe zdarzenia dotyku muszą ruszać postacią: godot --headless -s tests/touch.gd
extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	root.add_child(game)
	for i in 3:
		await process_frame
	var start: Vector3 = game.player.position
	var press := InputEventScreenTouch.new()
	press.position = Vector2(250, 500)
	press.pressed = true
	root.push_input(press, true)
	var drag := InputEventScreenDrag.new()
	drag.position = Vector2(250, 380)
	root.push_input(drag, true)
	for i in 60:
		await process_frame
	var moved: float = start.distance_to(game.player.position)
	print("drążek=%s rozmiar=%s przesunięcie=%.2f" % [game.joystick.value, game.joystick.size, moved])
	print("OK" if moved > 0.05 else "BŁĄD")
	quit(0 if moved > 0.05 else 1)

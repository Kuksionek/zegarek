## Prawdziwe zdarzenia dotyku muszą ruszać postacią: godot --headless -s tests/touch.gd
extends SceneTree


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var game = load("res://main.tscn").instantiate()
	game.save_path = ""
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
	# drugi palec po prawej obraca kamerę
	var second := InputEventScreenTouch.new()
	second.index = 1
	second.position = Vector2(900, 300)
	second.pressed = true
	root.push_input(second, true)
	var swipe := InputEventScreenDrag.new()
	swipe.index = 1
	swipe.position = Vector2(1000, 300)
	swipe.relative = Vector2(100, 0)
	root.push_input(swipe, true)
	await process_frame
	print("obrót kamery=%.2f" % game.camera_yaw)
	var ok: bool = moved > 0.05 and absf(game.camera_yaw) > 0.3
	print("OK" if ok else "BŁĄD")
	quit(0 if ok else 1)

## Kość rysowana w kodzie. Burka ma inny kolor i łapę.
class_name Die
extends Button

var value := 1
var dog := false
var used := false
var selected := false
var rolling := 0.0


func _init(value_: int, dog_: bool, used_: bool, selected_: bool) -> void:
	value = value_
	dog = dog_
	used = used_
	selected = selected_
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(96, 96)
	for state in ["normal", "hover", "pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	disabled = used_


func roll(seconds: float) -> void:
	rolling = seconds
	set_process(true)


func _process(delta: float) -> void:
	if rolling <= 0.0:
		set_process(false)
		return
	rolling -= delta
	queue_redraw()


func _draw() -> void:
	var face := value
	var tilt := 0.0
	if rolling > 0.0:
		face = randi() % 6 + 1
		tilt = sin(rolling * 40.0) * 0.3
	var lift := Vector2(0, -8) if selected else Vector2.ZERO
	draw_set_transform(size / 2.0 + lift, tilt, Vector2.ONE)
	var body := Color("c9a25e") if dog else Color("d9d0b4")
	var pip := Color("2a1c10")
	if used:
		body = Color(0.25, 0.23, 0.2, 0.55)
		pip = Color(0.1, 0.1, 0.1, 0.6)
	var half := 40.0
	var box := UI.flat(body, Color("8fe06a") if selected else Color("4a3523"), 6 if selected else 4, 16)
	draw_style_box(box, Rect2(-half, -half, half * 2, half * 2))
	var spots := {1: [Vector2.ZERO], 2: [Vector2(-1, -1), Vector2(1, 1)], 3: [Vector2(-1, -1), Vector2.ZERO, Vector2(1, 1)],
		4: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)],
		5: [Vector2(-1, -1), Vector2(1, -1), Vector2.ZERO, Vector2(-1, 1), Vector2(1, 1)],
		6: [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)]}
	for spot in spots[face]:
		draw_circle(spot * 20.0, 8.0, pip)
	if dog and not used:
		# łapa w rogu
		var at := Vector2(half - 6, -half + 6)
		draw_circle(at, 13.0, Color("4a3523"))
		draw_circle(at + Vector2(0, 3), 5.0, body)
		for toe in [Vector2(-6, -3), Vector2(0, -7), Vector2(6, -3)]:
			draw_circle(at + toe, 2.8, body)

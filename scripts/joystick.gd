## Dotyk: lewa połowa ekranu to drążek, przeciąganie po prawej obraca kamerę.
extends Control

signal looked(relative_x: float)

var blocked: Array = []
var _look_finger := -1

const RADIUS := 90.0

var value := Vector2.ZERO
var _finger := -1
var _origin := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _finger < 0 and event.position.x < size.x * 0.5:
			_finger = event.index
			_origin = event.position
			queue_redraw()
		elif event.pressed and _look_finger < 0 and event.position.x >= size.x * 0.5 and not _on_button(event.position):
			_look_finger = event.index
		elif not event.pressed and event.index == _look_finger:
			_look_finger = -1
		elif not event.pressed and event.index == _finger:
			release()
	elif event is InputEventScreenDrag and event.index == _finger:
		value = ((event.position - _origin) / RADIUS).limit_length(1.0)
		queue_redraw()
	elif event is InputEventScreenDrag and event.index == _look_finger:
		looked.emit(event.relative.x)


func _on_button(point: Vector2) -> bool:
	for button in blocked:
		if button.visible and button.get_global_rect().has_point(point):
			return true
	return false


func release() -> void:
	_look_finger = -1
	_finger = -1
	value = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	if _finger < 0:
		return
	draw_circle(_origin, RADIUS, Color(1, 1, 1, 0.12))
	draw_circle(_origin + value * RADIUS, 36.0, Color(1, 1, 1, 0.45))

## Prototyp 1: ulica, kurier, Burek, dziki pies i pierwsza paczka.
extends Node3D

enum Quest { PICK_UP, DELIVER, FETCH_SEALED, RETURN, DONE }

const Joystick := preload("res://scripts/joystick.gd")
const SPEED := 4.5
const STREET_HALF_WIDTH := 5.5
const PARCEL_POS := Vector3(2.5, 0, -12)
const GOAL_POS := Vector3(-2.0, 0, -52)
const ATTACK_RANGE := 2.0
const ATTACK_COOLDOWN := 0.6
const SEALED_POS := Vector3(3.0, 0, -58)
const HOME_POS := Vector3(0, 0, 4)

var quest := Quest.PICK_UP
var hp := 100
var enemy_hp := 3
var player: Node3D
var burek: Node3D
var enemy: Node3D
var parcel: Node3D
var camera: Camera3D
var joystick: Control
var goal_label: Label
var status_label: Label
var _attack_wait := 0.0
var _bite_wait := 0.0
var bread := 1
var bandages := 1
var tokens := 0
var ending := ""
var bag_panel: PanelContainer
var choice_panel: PanelContainer
var bread_button: Button
var bandage_button: Button
var _phase := 0.0
var _swing := 0.0


func _ready() -> void:
	_build_world()
	_build_actors()
	_build_hud()
	_update_hud()


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("8d9391")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a9aca6")
	env.ambient_light_energy = 0.7
	env.fog_enabled = true
	env.fog_light_color = Color("8d9391")
	env.fog_density = 0.028
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 0.7
	add_child(sun)

	Models.box(self, Vector3(12, 0.2, 90), Vector3(0, -0.1, -30), Color("4b4b49"))
	for x in [-9.0, 9.0]:
		Models.box(self, Vector3(6, 0.3, 90), Vector3(x, -0.1, -30), Models.CONCRETE)

	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var walls := [Models.CONCRETE, Models.RUST, Color("6d6a5c")]
	for i in 11:
		var z := 8.0 - i * 7.0
		for side in [-1.0, 1.0]:
			var h := rng.randf_range(3.0, 9.0)
			Models.box(self, Vector3(4, h, 6), Vector3(side * 9.5, h / 2, z), walls[rng.randi() % 3])
			for floor_i in int(h / 2.0):
				for wz in [-1.6, 1.6]:
					Models.box(self, Vector3(0.1, 1.0, 1.1), Vector3(side * 7.48, 1.3 + floor_i * 2.0, z + wz), Models.DARK)
		# pęknięcia i mech na asfalcie
		for k in 4:
			var patch := Vector3(rng.randf_range(-5, 5), 0.005 + k * 0.001, z + rng.randf_range(-3, 3))
			Models.box(self, Vector3(rng.randf_range(0.3, 1.8), 0.01, rng.randf_range(0.1, 1.2)), patch,
				Models.GREEN if k % 2 == 0 else Models.DARK, Vector3(0, rng.randf() * TAU, 0))

	# wraki
	for p in [Vector3(-3.8, 0, -8), Vector3(3.9, 0, -27), Vector3(-3.5, 0, -41)]:
		Models.box(self, Vector3(1.8, 0.7, 3.8), p + Vector3(0, 0.6, 0), Models.RUST, Vector3(0, 0.15, 0))
		Models.box(self, Vector3(1.6, 0.6, 1.8), p + Vector3(0, 1.2, 0), Models.RUST, Vector3(0, 0.15, 0))


func _build_actors() -> void:
	player = Models.courier()
	add_child(player)
	burek = Models.dog(Models.CREAM, true)
	burek.position = Vector3(1.0, 0, 0.8)
	add_child(burek)
	enemy = Models.dog(Color("4a3a30"), false)
	enemy.scale = Vector3.ONE * 1.3
	enemy.position = Vector3(1.0, 0, -32)
	enemy.rotation.y = PI
	add_child(enemy)

	parcel = Node3D.new()
	parcel.position = PARCEL_POS
	Models.box(parcel, Vector3(0.7, 0.5, 0.5), Vector3(0, 0.25, 0), Models.YELLOW)
	Models.box(parcel, Vector3(0.72, 0.52, 0.08), Vector3(0, 0.25, 0), Models.RUST)
	add_child(parcel)

	# punkt odbioru: latarnia oznacza bezpieczne miejsce
	Models.box(self, Vector3(0.15, 3.0, 0.15), GOAL_POS + Vector3(0, 1.5, 0), Models.DARK)
	Models.box(self, Vector3(0.4, 0.4, 0.4), GOAL_POS + Vector3(0, 3.1, 0), Color("ffd978"))
	var lamp := OmniLight3D.new()
	lamp.position = GOAL_POS + Vector3(0, 3.1, 0.4)
	lamp.light_color = Color("ffd27a")
	lamp.light_energy = 3.0
	lamp.omni_range = 9.0
	add_child(lamp)

	camera = Camera3D.new()
	camera.fov = 65
	add_child(camera)
	_move_camera()


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	joystick = Joystick.new()
	layer.add_child(joystick)

	goal_label = _label(layer, Vector2(32, 24), 30)
	status_label = _label(layer, Vector2(32, 112), 24)
	goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_label.size = Vector2(960, 80)

	var attack := Button.new()
	attack.text = "Łom"
	attack.focus_mode = Control.FOCUS_NONE
	attack.add_theme_font_size_override("font_size", 34)
	attack.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	attack.offset_left = -220
	attack.offset_top = -200
	attack.offset_right = -40
	attack.offset_bottom = -40
	# TouchScreenButton działa także wtedy, gdy drugi palec trzyma drążek
	var touch := TouchScreenButton.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(180, 160)
	touch.shape = shape
	touch.position = Vector2(90, 80)
	touch.pressed.connect(attack_enemy)
	attack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	attack.add_child(touch)
	layer.add_child(attack)

	var bag := Button.new()
	bag.text = "Plecak"
	bag.focus_mode = Control.FOCUS_NONE
	bag.add_theme_font_size_override("font_size", 28)
	bag.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	bag.offset_left = -200
	bag.offset_top = 24
	bag.offset_right = -32
	bag.offset_bottom = 104
	bag.pressed.connect(func(): _open(bag_panel))
	layer.add_child(bag)

	bag_panel = _panel(layer)
	bread_button = _option(bag_panel, "", throw_bread)
	bandage_button = _option(bag_panel, "", use_bandage)
	_option(bag_panel, "Zamknij", close_panels)

	choice_panel = _panel(layer)
	var question := Label.new()
	question.text = "Zapieczętowana paczka cicho tyka. Co robisz?"
	question.add_theme_font_size_override("font_size", 28)
	choice_panel.get_child(0).add_child(question)
	_option(choice_panel, "Oddaj ją z nienaruszoną pieczęcią", choose.bind(false))
	_option(choice_panel, "Zerwij pieczęć i zajrzyj", choose.bind(true))


func _panel(layer: Node) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	panel.add_child(column)
	panel.visible = false
	layer.add_child(panel)
	return panel


func _option(panel: PanelContainer, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(520, 80)
	button.add_theme_font_size_override("font_size", 28)
	button.pressed.connect(action)
	panel.get_child(0).add_child(button)
	return button


func _open(panel: PanelContainer) -> void:
	if choice_panel.visible:
		return
	joystick.release()
	panel.visible = true
	_update_hud()


func close_panels() -> void:
	bag_panel.visible = false


## Chleb odciąga dzikiego psa bez walki.
func throw_bread() -> void:
	if bread <= 0 or enemy_hp <= 0 or player.position.distance_to(enemy.position) > 12.0:
		return
	bread -= 1
	enemy_hp = 0
	enemy.position.x = STREET_HALF_WIDTH
	enemy.rotation.y = -PI / 2
	close_panels()


func use_bandage() -> void:
	if bandages <= 0 or hp >= 100:
		return
	bandages -= 1
	hp = mini(100, hp + 40)
	close_panels()


func choose(opened: bool) -> void:
	if quest != Quest.RETURN:
		return
	quest = Quest.DONE
	choice_panel.visible = false
	if opened:
		ending = "W środku było radio. Ktoś nadaje! Ale nikt już nie ufa Twojej pieczęci."
	else:
		tokens += 50
		ending = "Poczmistrz płaci 50 żetonów. Tajemnica paczki czeka na kolejny kurs."


func _label(parent: Node, pos: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	parent.add_child(l)
	return l


func _process(delta: float) -> void:
	var input := joystick.value as Vector2
	input += Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	step(delta, input.limit_length(1.0))


## Cała logika jednej klatki, osobno po to, by dało się ją testować.
func step(delta: float, input: Vector2) -> void:
	if bag_panel.visible or choice_panel.visible:
		return
	_phase += delta * 10.0
	_swing = maxf(0.0, _swing - delta * 4.0)
	_attack_wait = maxf(0.0, _attack_wait - delta)
	_bite_wait = maxf(0.0, _bite_wait - delta)

	if input.length() > 0.05:
		var move := Vector3(input.x, 0, input.y) * SPEED * delta
		player.position += move
		player.position.x = clampf(player.position.x, -STREET_HALF_WIDTH, STREET_HALF_WIDTH)
		player.position.z = clampf(player.position.z, -60.0, 6.0)
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-input.x, -input.y), 0.2)

	Models.animate(player, _phase, input.length())
	if _swing > 0.0:
		(player.get_node("Arm1") as Node3D).rotation.x = _swing * 2.2

	var side := player.position + Vector3(1.0, 0, 0.6)
	var burek_moves := burek.position.distance_to(side) > 0.3
	Models.animate(burek, _phase * 1.4, 1.0 if burek_moves else 0.0)
	if burek_moves:
		var to := side - burek.position
		burek.position += to.limit_length(SPEED * 1.1 * delta)
		burek.rotation.y = atan2(-to.x, -to.z)

	_update_enemy(delta)
	_update_quest()
	_move_camera()
	_update_hud()


func _update_enemy(delta: float) -> void:
	if enemy_hp <= 0:
		return
	var to := player.position - enemy.position
	var distance := to.length()
	if distance > 10.0:
		return
	enemy.rotation.y = atan2(-to.x, -to.z)
	Models.animate(enemy, _phase * 1.3, 1.0 if distance > 1.3 else 0.0)
	if distance > 1.3:
		enemy.position += to.normalized() * 3.0 * delta
	elif _bite_wait == 0.0:
		_bite_wait = 1.2
		hp -= 15
		if hp <= 0:
			_respawn()


func attack_enemy() -> void:
	if _attack_wait > 0.0 or enemy_hp <= 0 or bag_panel.visible or choice_panel.visible:
		return
	_attack_wait = ATTACK_COOLDOWN
	_swing = 1.0
	if player.position.distance_to(enemy.position) <= ATTACK_RANGE:
		enemy_hp -= 1
		enemy.position += (enemy.position - player.position).normalized() * 1.2
		if enemy_hp <= 0:
			enemy.rotation.z = PI / 2


func _respawn() -> void:
	hp = 100
	player.position = Vector3.ZERO
	burek.position = Vector3(1.0, 0, 0.8)
	enemy.position = Vector3(1.0, 0, -32)
	enemy_hp = 3
	joystick.release()
	# ładunek przepada: paczka wraca na miejsce
	bread = 1
	bandages = 1
	if quest == Quest.DELIVER:
		quest = Quest.PICK_UP
		parcel.visible = true
	elif quest == Quest.RETURN:
		quest = Quest.FETCH_SEALED
		parcel.visible = true


func _update_quest() -> void:
	if quest == Quest.PICK_UP and player.position.distance_to(PARCEL_POS) < 1.4:
		quest = Quest.DELIVER
		parcel.visible = false
	elif quest == Quest.DELIVER and player.position.distance_to(GOAL_POS) < 2.0:
		quest = Quest.FETCH_SEALED
		tokens += 30
		parcel.position = SEALED_POS
		parcel.visible = true
	elif quest == Quest.FETCH_SEALED and player.position.distance_to(SEALED_POS) < 1.4:
		quest = Quest.RETURN
		parcel.visible = false
	elif quest == Quest.RETURN and player.position.distance_to(HOME_POS) < 2.0:
		_open(choice_panel)


func _move_camera() -> void:
	camera.position = player.position + Vector3(0, 3.2, 5.0)
	camera.look_at(player.position + Vector3(0, 1.3, -3.0))


func _update_hud() -> void:
	goal_label.text = [
		"Podnieś paczkę z lekami",
		"Zanieś paczkę pod latarnię",
		"Leki dostarczone. Za latarnią leży zapieczętowana paczka.",
		"Wróć z paczką na początek ulicy",
		ending,
	][quest]
	bread_button.text = "Rzuć chleb psu (%d)" % bread
	bandage_button.text = "Użyj bandaża (%d)" % bandages
	var warning := ""
	if enemy_hp > 0 and player.position.distance_to(enemy.position) < 14.0:
		warning = "   Burek warczy: dziki pies!"
	status_label.text = "Zdrowie: %d   Żetony: %d%s" % [hp, tokens, warning]

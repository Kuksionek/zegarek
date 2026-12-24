## Ostatni kurier: świat, walka, zlecenia i interfejs.
extends Node3D

enum Quest { TALK, PICK_MEDS, DELIVER_MEDS, REPORT, FETCH_SEALED, RETURN_SEALED, LOOTER, FREE }

const Joystick := preload("res://scripts/joystick.gd")
const SPEED := 4.5
const HALF_WIDTH := 5.5
const NPC_POS := Vector3(-3.0, 0, 1.0)
const PARCEL_POS := Vector3(2.5, 0, -14)
const LAMP_POS := Vector3(-2.0, 0, -52)
const SEALED_POS := Vector3(3.0, 0, -58)

var save_path := "user://save.json"
var hero := Hero.new()
var enemies: Array[Dictionary] = []
var player: Node3D
var burek: Node3D
var parcel: Node3D
var marker: MeshInstance3D
var camera: Camera3D
var joystick: Control
var goal_label: Label
var stats_label: Label
var message_label: Label
var hp_bar: ProgressBar
var xp_bar: ProgressBar
var talk_button: Button
var dialog: PanelContainer
var dialog_text: Label
var dialog_options: VBoxContainer
var _attack_wait := 0.0
var _swing := 0.0
var _phase := 0.0
var _message_time := 0.0
var camera_yaw := 0.0


func _ready() -> void:
	hero.load_from(save_path)
	_build_world()
	_build_actors()
	_build_hud()
	spawn_enemies()
	_place_parcel()
	_update_hud()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		hero.save(save_path)


# ---------- świat ----------

func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("a3a9a2")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b5b8ae")
	env.ambient_light_energy = 0.75
	env.fog_enabled = true
	env.fog_light_color = Color("a3a9a2")
	env.fog_density = 0.012
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -40, 0)
	sun.light_color = Color("fff0cf")
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	add_child(sun)

	Models.box(self, Vector3(12, 0.2, 90), Vector3(0, -0.1, -30), Color("4f4f4a"))
	for x in [-9.0, 9.0]:
		Models.box(self, Vector3(6, 0.3, 90), Vector3(x, -0.1, -30), Models.CONCRETE)
	for i in 30:
		Models.box(self, Vector3(0.15, 0.01, 1.4), Vector3(0, 0.02, 8 - i * 2.8), Models.YELLOW)

	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var walls := [Models.CONCRETE, Models.RUST, Color("6d6a5c"), Color("8a7d62")]
	for i in 11:
		var z := 8.0 - i * 7.0
		for side in [-1.0, 1.0]:
			var h := rng.randf_range(3.5, 9.0)
			var color: Color = walls[rng.randi() % walls.size()]
			Models.box(self, Vector3(4, h, 6.4), Vector3(side * 9.5, h / 2, z), color)
			Models.box(self, Vector3(4.4, 0.25, 6.6), Vector3(side * 9.5, h, z), Models.DARK)
			Models.box(self, Vector3(0.12, 1.9, 1.1), Vector3(side * 7.47, 0.95, z), Models.RUST)
			for floor_i in int((h - 2.0) / 2.0):
				for wz in [-1.9, 0.0, 1.9]:
					var lit := rng.randf() < 0.08
					Models.box(self, Vector3(0.1, 1.0, 1.0), Vector3(side * 7.48, 2.8 + floor_i * 2.0, z + wz),
						Color("e8c46a") if lit else Models.DARK)
		for k in 7:
			var pos := Vector3(rng.randf_range(-5.8, 5.8), 0.08, z + rng.randf_range(-3.5, 3.5))
			var size := Vector3(rng.randf_range(0.15, 0.6), rng.randf_range(0.05, 0.25), rng.randf_range(0.15, 0.6))
			Models.box(self, size, pos, Models.GREEN if k < 4 else Models.CONCRETE, Vector3(0, rng.randf() * TAU, 0))

	for p in [Vector3(-3.8, 0, -9), Vector3(3.9, 0, -27), Vector3(-3.5, 0, -41)]:
		var car := Node3D.new()
		car.position = p
		car.rotation.y = 0.15
		add_child(car)
		Models.box(car, Vector3(1.8, 0.7, 3.8), Vector3(0, 0.65, 0), Models.RUST)
		Models.box(car, Vector3(1.6, 0.6, 1.8), Vector3(0, 1.3, 0.2), Models.RUST)
		Models.box(car, Vector3(1.62, 0.4, 1.5), Vector3(0, 1.32, 0.2), Models.DARK)
		for x in [-0.9, 0.9]:
			for z in [-1.2, 1.2]:
				Models.box(car, Vector3(0.25, 0.65, 0.65), Vector3(x, 0.33, z), Models.DARK)

	# latarnia oznacza bezpieczne miejsce
	Models.box(self, Vector3(0.15, 3.0, 0.15), LAMP_POS + Vector3(0, 1.5, 0), Models.DARK)
	Models.box(self, Vector3(0.4, 0.4, 0.4), LAMP_POS + Vector3(0, 3.1, 0), Color("ffd978"))
	var lamp := OmniLight3D.new()
	lamp.position = LAMP_POS + Vector3(0, 3.1, 0.4)
	lamp.light_color = Color("ffd27a")
	lamp.light_energy = 3.0
	lamp.omni_range = 9.0
	add_child(lamp)


func _build_actors() -> void:
	player = Models.courier()
	add_child(player)
	burek = Models.dog(Models.CREAM, true)
	burek.position = Vector3(1.0, 0, 0.8)
	add_child(burek)

	var npc := Models.courier()
	npc.position = NPC_POS
	npc.rotation.y = -2.3
	add_child(npc)
	Models.box(npc, Vector3(0.4, 0.14, 0.4), Vector3(0, 1.85, 0), Models.RUST)
	_tag(npc, "Poczmistrz", 2.3)

	parcel = Node3D.new()
	Models.box(parcel, Vector3(0.7, 0.5, 0.5), Vector3(0, 0.25, 0), Models.YELLOW)
	Models.box(parcel, Vector3(0.72, 0.52, 0.08), Vector3(0, 0.25, 0), Models.RUST)
	add_child(parcel)

	marker = Models.box(self, Vector3(0.35, 0.35, 0.35), Vector3.ZERO, Color("ffcf3f"), Vector3(0.7, 0, 0.7))
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color("ffcf3f")
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.material_override = glow

	camera = Camera3D.new()
	camera.fov = 65
	add_child(camera)
	_move_camera()


func _tag(node: Node3D, text: String, height: float) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 56
	label.pixel_size = 0.005
	label.outline_size = 14
	label.position.y = height
	node.add_child(label)
	return label


# ---------- wrogowie ----------

func spawn_enemies() -> void:
	for enemy in enemies:
		enemy.node.queue_free()
	enemies.clear()
	_add_enemy("Dziki pies", Vector3(1.5, 0, -22), 9, 9, 15)
	_add_enemy("Dziki pies", Vector3(-2.0, 0, -35), 12, 11, 20)
	_add_enemy("Przywódca sfory", Vector3(1.0, 0, -46), 20, 15, 35)
	if hero.quest == Quest.LOOTER:
		_add_looter()


func _add_looter() -> void:
	_add_enemy("Szabrownik", LAMP_POS + Vector3(2.5, 0, 2.0), 30, 18, 70, false)


func _add_enemy(title: String, pos: Vector3, health: int, hit: int, xp: int, is_dog := true) -> void:
	var node: Node3D
	if is_dog:
		node = Models.dog(Color("4a3a30"), false)
		node.scale = Vector3.ONE * (1.5 if xp > 30 else 1.2)
	else:
		node = Models.courier()
		Models.box(node, Vector3(0.3, 0.14, 0.05), Vector3(0, 1.62, -0.15), Color("9c2f25"))
		Models.box(node, Vector3(0.58, 0.3, 0.33), Vector3(0, 1.3, 0), Models.DARK)
	node.position = pos
	node.rotation.y = PI
	add_child(node)
	var tag := _tag(node, "", 1.35 if is_dog else 2.3)
	var enemy := {"title": title, "node": node, "tag": tag, "hp": health, "max": health,
		"hit": hit, "xp": xp, "wait": 0.0, "dog": is_dog, "talked": false}
	enemies.append(enemy)
	_update_tag(enemy)


func _update_tag(enemy: Dictionary) -> void:
	enemy.tag.text = "%s  %d/%d" % [enemy.title, enemy.hp, enemy.max] if enemy.hp > 0 else ""


func _nearest_enemy(max_distance: float) -> Dictionary:
	var best := {}
	var best_distance := max_distance
	for enemy in enemies:
		var d: float = player.position.distance_to(enemy.node.position)
		if enemy.hp > 0 and d <= best_distance:
			best = enemy
			best_distance = d
	return best


func attack() -> void:
	if _attack_wait > 0.0 or dialog.visible:
		return
	_attack_wait = 0.6
	_swing = 1.0
	var enemy := _nearest_enemy(2.2)
	if enemy.is_empty():
		return
	var node: Node3D = enemy.node
	var away := node.position - player.position
	player.rotation.y = atan2(-away.x, -away.z)
	enemy.hp = maxi(0, enemy.hp - hero.damage())
	node.position += away.normalized() * 0.9
	_update_tag(enemy)
	if enemy.hp == 0:
		node.rotation.z = PI / 2
		node.position.y = 0.3
		_defeat(enemy)


func _defeat(enemy: Dictionary) -> void:
	var loot := 2 + int(enemy.xp / 10.0)
	var old_level := hero.level
	hero.scrap += loot
	hero.add_xp(enemy.xp)
	say("%s pokonany. +%d PD, +%d złomu" % [enemy.title, enemy.xp, loot])
	if not enemy.dog and hero.quest == Quest.LOOTER:
		_finish_looter()
	if hero.level > old_level:
		show_level_up()
	hero.save(save_path)


func _finish_looter() -> void:
	hero.quest = Quest.FREE
	hero.tokens += 60


# ---------- pętla ----------

func _process(delta: float) -> void:
	var input := joystick.value as Vector2
	input += Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	# drążek działa względem tego, gdzie patrzy kamera
	step(delta, input.limit_length(1.0).rotated(-camera_yaw))


func step(delta: float, input: Vector2) -> void:
	_message_time = maxf(0.0, _message_time - delta)
	if dialog.visible:
		_update_hud()
		return
	_attack_wait = maxf(0.0, _attack_wait - delta)
	_swing = maxf(0.0, _swing - delta * 4.0)
	_phase += delta * 10.0

	if input.length() > 0.05:
		player.position += Vector3(input.x, 0, input.y) * SPEED * delta
		player.position.x = clampf(player.position.x, -HALF_WIDTH, HALF_WIDTH)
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

	_update_enemies(delta)
	_update_quest()
	marker.rotation.y += delta * 2.0
	_move_camera()
	_update_hud()


func _update_enemies(delta: float) -> void:
	for enemy in enemies:
		if enemy.hp <= 0:
			continue
		var node: Node3D = enemy.node
		enemy.wait = maxf(0.0, enemy.wait - delta)
		var to := player.position - node.position
		var distance := to.length()
		var chasing := distance < 9.0 and distance > 1.4
		Models.animate(node, _phase * 1.2, 1.0 if chasing else 0.0)
		if distance >= 9.0:
			continue
		node.rotation.y = atan2(-to.x, -to.z)
		if not enemy.dog and distance < 5.0 and not enemy.talked:
			enemy.talked = true
			_talk_looter(enemy)
			return
		if chasing:
			node.position += to.normalized() * 2.8 * delta
		elif enemy.wait == 0.0:
			enemy.wait = 1.2
			hero.hp -= enemy.hit
			if hero.hp <= 0:
				_respawn()
				return


func _respawn() -> void:
	hero.hp = hero.max_hp()
	var lost := int(hero.scrap / 2.0)
	hero.scrap -= lost
	if hero.quest == Quest.DELIVER_MEDS:
		hero.quest = Quest.PICK_MEDS
	player.position = Vector3.ZERO
	burek.position = Vector3(1.0, 0, 0.8)
	joystick.release()
	spawn_enemies()
	_place_parcel()
	show_dialog("Padasz z ran. Burek dociąga Cię do poczty.\nTracisz %d złomu." % lost,
		[["Wstań", close_dialog]])


func _update_quest() -> void:
	if hero.quest == Quest.PICK_MEDS and player.position.distance_to(PARCEL_POS) < 1.4:
		_advance(Quest.DELIVER_MEDS, "Masz leki. Zanieś je pod latarnię.")
	elif hero.quest == Quest.DELIVER_MEDS and player.position.distance_to(LAMP_POS) < 2.0:
		hero.tokens += 30
		hero.add_xp(40)
		_advance(Quest.REPORT, "Leki dostarczone: +30 żetonów, +40 PD")
		if hero.points > 0:
			show_level_up()
	elif hero.quest == Quest.FETCH_SEALED and player.position.distance_to(SEALED_POS) < 1.4:
		_advance(Quest.RETURN_SEALED, "Paczka tyka. Wracaj do Poczmistrza.")


func _advance(next: int, text: String) -> void:
	hero.quest = next
	_place_parcel()
	say(text)
	hero.save(save_path)


func _place_parcel() -> void:
	parcel.visible = hero.quest in [Quest.PICK_MEDS, Quest.FETCH_SEALED]
	parcel.position = SEALED_POS if hero.quest == Quest.FETCH_SEALED else PARCEL_POS


func _target() -> Vector3:
	match hero.quest:
		Quest.PICK_MEDS:
			return PARCEL_POS
		Quest.DELIVER_MEDS, Quest.LOOTER:
			return LAMP_POS
		Quest.FETCH_SEALED:
			return SEALED_POS
	return NPC_POS


func _move_camera() -> void:
	var eye := player.position + Vector3(0, 3.4, 5.0).rotated(Vector3.UP, camera_yaw)
	eye.x = clampf(eye.x, -7.2, 7.2)
	camera.look_at_from_position(eye, player.position + Vector3(0, 1.3, -3.0).rotated(Vector3.UP, camera_yaw))


func look(relative_x: float) -> void:
	if dialog.visible:
		return
	camera_yaw = wrapf(camera_yaw - relative_x * 0.006, -PI, PI)
	if joystick.value == Vector2.ZERO:
		player.rotation.y = camera_yaw


# ---------- rozmowy i menu ----------

## Opcja to [tekst, akcja] albo [tekst, akcja, czy_dostępna].
func show_dialog(text: String, options: Array) -> void:
	joystick.release()
	dialog_text.text = text
	for child in dialog_options.get_children():
		dialog_options.remove_child(child)
		child.queue_free()
	for option in options:
		var button := Button.new()
		button.text = option[0]
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(760, 64)
		button.add_theme_font_size_override("font_size", 26)
		button.disabled = option.size() > 2 and not option[2]
		button.pressed.connect(option[1])
		dialog_options.add_child(button)
	dialog.visible = true
	dialog.reset_size()


func close_dialog() -> void:
	dialog.visible = false


func say(text: String) -> void:
	message_label.text = text
	_message_time = 3.5


func talk() -> void:
	if dialog.visible or player.position.distance_to(NPC_POS) > 3.0:
		return
	match hero.quest:
		Quest.TALK:
			show_dialog("Poczmistrz: „Nowa twarz, stara torba. Znałem tę, co ją nosiła. W Młynach gorączka, a leki leżą na ulicy, tam gdzie padł ostatni kurier.”",
				[["Biorę to zlecenie", accept_meds],
				["Co się z nią stało?", show_dialog.bind("Poczmistrz: „Twoja mentorka poszła za tykającą paczką. Najpierw zarób na moje zaufanie.”",
					[["Dobrze. Gdzie te leki?", accept_meds]])]])
		Quest.REPORT:
			show_dialog("Poczmistrz: „Dobra robota. Za latarnią ktoś zostawił zapieczętowaną paczkę. Przynieś ją. I nie otwieraj.”",
				[["Przyniosę", accept_sealed]])
		Quest.RETURN_SEALED:
			show_dialog("Zapieczętowana paczka cicho tyka. Poczmistrz wyciąga rękę.",
				[["Oddaj zamkniętą (+50 żetonów)", deliver_sealed.bind(false)],
				["Zerwij pieczęć i zajrzyj (+2 Urok)", deliver_sealed.bind(true)],
				["Jeszcze nie", close_dialog]])
		_:
			show_shop()


func accept_meds() -> void:
	close_dialog()
	_advance(Quest.PICK_MEDS, "Nowe zlecenie: leki dla Młynów")


func accept_sealed() -> void:
	close_dialog()
	_advance(Quest.FETCH_SEALED, "Nowe zlecenie: zapieczętowana paczka")


func deliver_sealed(opened: bool) -> void:
	if opened:
		hero.charm += 2
	else:
		hero.tokens += 50
	hero.add_xp(60)
	hero.quest = Quest.LOOTER
	_add_looter()
	_place_parcel()
	hero.save(save_path)
	var story := "W środku jest radio. Słychać głos Twojej mentorki!" if opened else "Poczmistrz chowa paczkę. Drżą mu ręce."
	show_dialog(story + "\n„Pod latarnią czeka szabrownik, który ją śledził. Załatw to po swojemu.”",
		[["Idę", _after_story]])


func _after_story() -> void:
	close_dialog()
	if hero.points > 0:
		show_level_up()


func _talk_looter(enemy: Dictionary) -> void:
	show_dialog("Szabrownik: „Kurierzyk! Dawaj żetony albo łom w ruch.”",
		[["[Urok 3] „Za tą paczką idą gorsi od ciebie.”", persuade.bind(enemy), hero.charm >= 3],
		["Zapłać 40 żetonów", pay_looter.bind(enemy), hero.tokens >= 40],
		["Walcz", close_dialog]])


func persuade(enemy: Dictionary) -> void:
	_looter_leaves(enemy, "Szabrownik blednie i znika we mgle.")


func pay_looter(enemy: Dictionary) -> void:
	hero.tokens -= 40
	_looter_leaves(enemy, "Szabrownik liczy żetony i odchodzi.")


func _looter_leaves(enemy: Dictionary, text: String) -> void:
	enemy.hp = 0
	enemy.node.visible = false
	hero.add_xp(enemy.xp)
	_finish_looter()
	hero.save(save_path)
	show_dialog(text + "\n+%d PD, +60 żetonów za zlecenie." % enemy.xp, [["Dalej", _after_story]])


func show_shop() -> void:
	var price := hero.crowbar * 10
	show_dialog("Warsztat poczty. Masz %d żetonów i %d złomu." % [hero.tokens, hero.scrap], [
		["Ulepsz łom do poziomu %d (%d złomu)" % [hero.crowbar + 1, price], buy.bind("crowbar"), hero.scrap >= price],
		["Bandaż (15 żetonów)", buy.bind("bandages"), hero.tokens >= 15],
		["Chleb (8 żetonów)", buy.bind("bread"), hero.tokens >= 8],
		["Nowy kurs: sfora wraca na ulicę", new_round],
		["Wyjdź", close_dialog]])


func buy(item: String) -> void:
	if item == "crowbar":
		var price := hero.crowbar * 10
		if hero.scrap < price:
			return
		hero.scrap -= price
		hero.crowbar += 1
	else:
		var cost := 15 if item == "bandages" else 8
		if hero.tokens < cost:
			return
		hero.tokens -= cost
		hero.set(item, hero.get(item) + 1)
	hero.save(save_path)
	show_shop()


func new_round() -> void:
	close_dialog()
	spawn_enemies()
	say("Sfora wróciła. Czas na złom i doświadczenie.")


func show_hero() -> void:
	if dialog.visible:
		return
	show_dialog("Poziom %d, PD %d/%d. Siła %d, Wytrzymałość %d, Urok %d. Łom: poziom %d, obrażenia %d." % [
		hero.level, hero.xp, hero.xp_needed(), hero.strength, hero.vitality, hero.charm,
		hero.crowbar, hero.damage()], [
		["Użyj bandaża, +40 zdrowia (%d)" % hero.bandages, use_bandage, hero.bandages > 0 and hero.hp < hero.max_hp()],
		["Rzuć chleb dzikiemu psu (%d)" % hero.bread, throw_bread, hero.bread > 0],
		["Rozdaj punkty (%d)" % hero.points, show_level_up, hero.points > 0],
		["Nowa gra", confirm_new_game],
		["Zamknij", close_dialog]])


func confirm_new_game() -> void:
	show_dialog("Skasować postęp i zacząć od nowa?", [["Tak, od nowa", new_game], ["Nie", close_dialog]])


func new_game() -> void:
	hero = Hero.new()
	hero.save(save_path)
	close_dialog()
	player.position = Vector3.ZERO
	spawn_enemies()
	_place_parcel()


func show_level_up() -> void:
	if hero.points <= 0:
		close_dialog()
		return
	show_dialog("Awans! Poziom %d. Punkty do rozdania: %d" % [hero.level, hero.points], [
		["Siła %d: mocniejsze ciosy" % hero.strength, spend.bind("strength")],
		["Wytrzymałość %d: więcej zdrowia" % hero.vitality, spend.bind("vitality")],
		["Urok %d: nowe opcje w rozmowach" % hero.charm, spend.bind("charm")],
		["Później", close_dialog]])


func spend(stat: String) -> void:
	if hero.points <= 0:
		return
	hero.points -= 1
	hero.set(stat, hero.get(stat) + 1)
	if stat == "vitality":
		hero.hp += 10
	hero.save(save_path)
	show_level_up()


func use_bandage() -> void:
	if hero.bandages <= 0 or hero.hp >= hero.max_hp():
		return
	hero.bandages -= 1
	hero.hp = mini(hero.max_hp(), hero.hp + 40)
	close_dialog()


func throw_bread() -> void:
	close_dialog()
	var enemy := _nearest_enemy(12.0)
	if hero.bread <= 0 or enemy.is_empty() or not enemy.dog:
		say("W pobliżu nie ma psa, któremu można rzucić chleb.")
		return
	hero.bread -= 1
	enemy.hp = 0
	enemy.node.position.x = HALF_WIDTH
	_update_tag(enemy)
	hero.add_xp(enemy.xp)
	say("Pies bierze chleb i odchodzi. +%d PD" % enemy.xp)
	hero.save(save_path)
	if hero.points > 0:
		show_level_up()


# ---------- interfejs ----------

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	joystick = Joystick.new()
	layer.add_child(joystick)

	goal_label = _label(layer, Vector2(32, 20), 28)
	hp_bar = _bar(layer, Vector2(32, 66), Color("a8453a"))
	xp_bar = _bar(layer, Vector2(32, 96), Color("b59a4a"))
	stats_label = _label(layer, Vector2(32, 124), 22)
	message_label = _label(layer, Vector2(32, 164), 24)
	message_label.add_theme_color_override("font_color", Color("ffe08a"))

	_hud_button(layer, "Postać", Control.PRESET_TOP_RIGHT, Rect2(-200, 24, 168, 80)).pressed.connect(show_hero)
	talk_button = _hud_button(layer, "Rozmawiaj", Control.PRESET_BOTTOM_RIGHT, Rect2(-480, -130, 230, 90))
	talk_button.pressed.connect(talk)

	var hit := _hud_button(layer, "Łom", Control.PRESET_BOTTOM_RIGHT, Rect2(-220, -200, 180, 160))
	hit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# TouchScreenButton działa także wtedy, gdy drugi palec trzyma drążek
	var touch := TouchScreenButton.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(180, 160)
	touch.shape = shape
	touch.position = Vector2(90, 80)
	touch.pressed.connect(attack)
	hit.add_child(touch)
	joystick.looked.connect(look)
	joystick.blocked = [hit, talk_button]

	dialog = PanelContainer.new()
	dialog.set_anchors_preset(Control.PRESET_CENTER)
	dialog.grow_horizontal = Control.GROW_DIRECTION_BOTH
	dialog.grow_vertical = Control.GROW_DIRECTION_BOTH
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.09, 0.1, 0.09, 0.96)
	style.border_color = Models.YELLOW
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(20)
	dialog.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	dialog.add_child(column)
	dialog_text = Label.new()
	dialog_text.custom_minimum_size = Vector2(760, 0)
	dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_text.add_theme_font_size_override("font_size", 26)
	column.add_child(dialog_text)
	dialog_options = VBoxContainer.new()
	dialog_options.add_theme_constant_override("separation", 8)
	column.add_child(dialog_options)
	dialog.visible = false
	layer.add_child(dialog)


func _hud_button(layer: Node, text: String, preset: int, rect: Rect2) -> Button:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 30)
	button.set_anchors_preset(preset)
	button.offset_left = rect.position.x
	button.offset_top = rect.position.y
	button.offset_right = rect.end.x
	button.offset_bottom = rect.end.y
	layer.add_child(button)
	return button


func _bar(parent: Node, pos: Vector2, color: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = pos
	bar.size = Vector2(320, 22)
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	bar.add_theme_stylebox_override("fill", fill)
	parent.add_child(bar)
	return bar


func _label(parent: Node, pos: Vector2, font_size: int) -> Label:
	var label := Label.new()
	label.position = pos
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	parent.add_child(label)
	return label


func _update_hud() -> void:
	var goal: String = [
		"Porozmawiaj z Poczmistrzem",
		"Znajdź paczkę z lekami",
		"Zanieś leki pod latarnię",
		"Wróć do Poczmistrza",
		"Znajdź zapieczętowaną paczkę za latarnią",
		"Wróć z paczką do Poczmistrza",
		"Rozpraw się z szabrownikiem pod latarnią",
		"Wolne kursy: odwiedź warsztat u Poczmistrza",
	][hero.quest]
	var target := _target()
	goal_label.text = "%s  (%d m)" % [goal, int(player.position.distance_to(target))]
	marker.position = target + Vector3(0, 3.9 if target == LAMP_POS else 2.8, 0)
	hp_bar.max_value = hero.max_hp()
	hp_bar.value = hero.hp
	xp_bar.max_value = hero.xp_needed()
	xp_bar.value = hero.xp
	stats_label.text = "Poz. %d   Zdrowie %d/%d   Żetony %d   Złom %d" % [
		hero.level, hero.hp, hero.max_hp(), hero.tokens, hero.scrap]
	message_label.visible = _message_time > 0.0
	talk_button.visible = not dialog.visible and player.position.distance_to(NPC_POS) <= 3.0

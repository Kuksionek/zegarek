## Interfejs: mapa, wydarzenia, walka turowa, bohater, talenty i warsztat.
extends Control

const GOLD := Color("d9b45a")
const PANEL := Color(0.07, 0.08, 0.07, 0.9)

var save_path := "user://save3.json"
var game := Game.new()
var screen := ""
var battle_speed := 1.0
var background: TextureRect
var shade: ColorRect
var page: VBoxContainer
var combat: Combat
var target := 0
var busy := false
var _popup: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.load_from(save_path)
	theme = _make_theme()
	background = TextureRect.new()
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_fill(background)
	shade = ColorRect.new()
	_fill(shade)
	var margin := MarginContainer.new()
	_fill(margin)
	for side in ["left", "right", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	margin.add_theme_constant_override("margin_top", 56)
	page = VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(page)
	show_map()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		game.save(save_path)


# ---------- wygląd ----------

func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = load("res://art/ui/font.ttf")
	t.default_font_size = 26
	var styles := {"normal": "button", "hover": "button", "pressed": "button_down", "disabled": "button_off"}
	for state in styles:
		t.set_stylebox(state, "Button", _frame(styles[state], 14, 12))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color("f4e6c2"))
	t.set_color("font_pressed_color", "Button", Color("ffd978"))
	t.set_color("font_disabled_color", "Button", Color("8d887a"))
	t.set_color("font_outline_color", "Button", Color.BLACK)
	t.set_constant("outline_size", "Button", 6)
	t.set_color("font_color", "Label", Color("efe2c0"))
	t.set_stylebox("panel", "PanelContainer", _frame("panel", 20, 22))
	t.set_stylebox("background", "ProgressBar", _frame("slot", 12, 0))
	return t


## Ramka z tekstury: rogi zostają, środek się rozciąga.
func _frame(name_: String, edge: int, padding: int) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = load("res://art/ui/%s.png" % name_)
	box.set_texture_margin_all(edge)
	box.set_content_margin_all(padding)
	return box


func _fill(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _open(name_: String, art: String, darkness: float) -> void:
	screen = name_
	background.texture = load("res://art/%s.jpg" % art)
	shade.color = Color(0, 0, 0, darkness)
	_close_popup()
	for child in page.get_children():
		page.remove_child(child)
		child.queue_free()


func _label(text: String, size_ := 28, parent: Node = null, color := Color("efe6cf")) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size_)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 6)
	(parent if parent else page).add_child(label)
	return label


func _button(text: String, action: Callable, enabled := true, parent: Node = null, height := 84) -> Button:
	var button := Button.new()
	button.text = text
	button.disabled = not enabled
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, height)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# odroczone: akcja często usuwa przycisk, który ją wywołał
	button.pressed.connect(action, CONNECT_DEFERRED)
	(parent if parent else page).add_child(button)
	return button


func _card() -> VBoxContainer:
	var panel := PanelContainer.new()
	page.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	return column


func _spacer() -> void:
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(space)


func _bar(value: float, maximum: float, color: Color, parent: Node) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value = maximum
	bar.value = value
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 28)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	fill.border_color = color.lightened(0.45)
	fill.border_width_top = 4
	fill.set_corner_radius_all(6)
	fill.set_expand_margin_all(-3)
	bar.add_theme_stylebox_override("fill", fill)
	parent.add_child(bar)
	return bar


func _picture(name_: String) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = load("res://art/%s.png" % name_)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture


func _header() -> void:
	var panel := PanelContainer.new()
	page.add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	panel.add_child(row)
	var level := _label("Poz. %d" % game.level, 30, row, GOLD)
	level.autowrap_mode = TextServer.AUTOWRAP_OFF
	var xp := _bar(game.xp, game.xp_needed(), Color("5d8a3c"), row)
	xp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var coin := _icon("res://art/ui/coin.png", 44)
	row.add_child(coin)
	var money := _label(str(game.tokens), 30, row, GOLD)
	money.autowrap_mode = TextServer.AUTOWRAP_OFF


func _icon(path: String, side: int) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = load(path)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(side, side)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


func _item_art(item: Dictionary) -> String:
	var index := maxi(0, Game.ITEM_NAMES[item.slot].find(item.name))
	return "res://art/items/%s_%d.png" % [item.slot, index]


func _rarity(item: Dictionary) -> Color:
	if int(item.power) >= 6:
		return Color("d98cff")
	if int(item.power) >= 4:
		return Color("6fb4ff")
	return Color("9ccf6a") if int(item.power) >= 2 else Color("d8d0bc")


## Kwadratowy slot ekwipunku. Pusty pokazuje cień przedmiotu.
func _slot(item: Dictionary, ghost: String, side: int, parent: Node, action: Callable) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(side, side)
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(state, _frame("slot", 12, 0))
	parent.add_child(button)
	var icon := _icon(_item_art(item) if not item.is_empty() else "res://art/items/%s_0.png" % ghost, side - 20)
	button.add_child(icon)
	icon.position = Vector2(10, 10)
	icon.size = Vector2(side - 20, side - 20)
	if item.is_empty():
		icon.modulate = Color(0.5, 0.5, 0.45, 0.25)
		button.disabled = true
	else:
		var power := _label("+%d" % item.power, 24, button, _rarity(item))
		power.autowrap_mode = TextServer.AUTOWRAP_OFF
		power.position = Vector2(side - 54, side - 42)
		button.pressed.connect(action, CONNECT_DEFERRED)
	return button


func _nav(active: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	page.add_child(row)
	var tabs := [["map", "Mapa", "res://art/items/charm_0.png", show_map],
		["hero", "Bohater", "res://art/icon.png", show_hero],
		["talents", "Talenty (%d)" % game.skill_points if game.skill_points > 0 else "Talenty", "res://art/skills/fist.png", show_talents],
		["shop", "Warsztat", "res://art/items/weapon_2.png", show_shop]]
	for tab in tabs:
		var button := _button(tab[1], tab[3], true, row, 112)
		button.name = "nav_" + tab[0]
		button.icon = load(tab[2])
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.add_theme_font_size_override("font_size", 19)
		button.add_theme_stylebox_override("normal", _frame("button_down" if tab[0] == active else "panel", 14, 8))


func _close_popup() -> void:
	if _popup:
		_popup.queue_free()
		_popup = null


## Okno ze szczegółami przedmiotu.
func _show_item(item: Dictionary, index: int) -> void:
	_close_popup()
	_popup = ColorRect.new()
	(_popup as ColorRect).color = Color(0, 0, 0, 0.75)
	add_child(_popup)
	_popup.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	_popup.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(580, 0)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	column.add_child(_icon(_item_art(item), 240))
	_label(item.name, 34, column, _rarity(item))
	_label("%s   +%d %s" % [Game.SLOTS[item.slot], item.power, Game.STAT_NAMES[Game.SLOT_STAT[item.slot]]], 26, column)
	if index >= 0:
		var worn: Dictionary = game.equipment.get(item.slot, {})
		_label("Teraz nosisz: %s" % ("nic" if worn.is_empty() else "%s +%d" % [worn.name, worn.power]), 22, column)
		_button("Załóż", equip.bind(index), true, column)
		_button("Sprzedaj za %d" % int(item.price / 2.0), sell_item.bind(index), true, column)
	_button("Zamknij", _close_popup, true, column)


# ---------- mapa ----------

func show_map() -> void:
	_open("map", "city", 0.8)
	_header()
	_label(Story.goal(game), 22, null, GOLD)
	var area := Control.new()
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(area)
	var map := _icon("res://art/map.jpg", 0)
	map.stretch_mode = TextureRect.STRETCH_SCALE
	area.add_child(map)
	var spots := {}
	for id in Story.PLACES:
		var here: bool = id == game.location
		var open_way := Story.can_go(game, id)
		var spot := _button(Story.PLACES[id].name, travel.bind(id), here or open_way, area, 58)
		spot.name = "place_" + id
		spot.add_theme_font_size_override("font_size", 20)
		if here:
			spot.add_theme_stylebox_override("normal", _frame("paper", 14, 8))
			spot.add_theme_color_override("font_color", Color("ffd978"))
		spots[id] = spot
	var marker := _icon("res://art/courier.png", 0)
	area.add_child(marker)
	var place_all := func():
		var scale_ := minf(area.size.x / 1024.0, area.size.y / 1536.0)
		map.size = Vector2(1024, 1536) * scale_
		map.position = (area.size - map.size) / 2.0
		for id in spots:
			var at: Vector2 = map.position + Story.PLACES[id].pos * map.size
			spots[id].size = Vector2(160, 58)
			spots[id].position = at - Vector2(80, 0)
		marker.size = Vector2(90, 130)
		marker.position = map.position + Story.PLACES[game.location].pos * map.size - Vector2(45, 126)
	area.resized.connect(place_all)
	area.set_meta("marker", marker)
	area.set_meta("map", map)
	area.name = "area"
	_nav("map")


func travel(id: String) -> void:
	if busy:
		return
	if id != game.location:
		if not Story.can_go(game, id):
			return
		busy = true
		var area := page.find_child("area", false, false)
		var marker: Control = area.get_meta("marker")
		var map: Control = area.get_meta("map")
		var tween := create_tween()
		tween.tween_property(marker, "position",
			map.position + Story.PLACES[id].pos * map.size - Vector2(45, 126), 0.8 / battle_speed)
		await tween.finished
		busy = false
		game.location = id
		game.save(save_path)
	show_event()


# ---------- wydarzenia ----------

func show_event(result := "") -> void:
	var event := Story.event(game)
	_open("event", event.art, 0.15)
	_header()
	_label(event.title, 44, null, GOLD)
	_spacer()
	var card := _card()
	_label(result if not result.is_empty() else event.text, 26, card)
	if result.is_empty():
		for choice in event.choices:
			var button := _button(choice.label, choose.bind(choice.id), choice.enabled, card, 78)
			button.name = "choice_" + choice.id
	var back := _button("Na mapę" if result.is_empty() else "Dalej", show_map, true, card, 78)
	back.name = "back"


func choose(id: String) -> void:
	var outcome := Story.choose(game, id)
	if outcome.has("fight"):
		start_fight(outcome.fight, outcome.get("weakened", false))
		return
	game.save(save_path)
	show_event(outcome.text)


# ---------- walka ----------

func start_fight(kinds: Array, weakened := false) -> void:
	combat = Combat.new(game, kinds, weakened)
	target = 0
	busy = false
	show_combat()


func show_combat() -> void:
	_open("combat", Story.PLACES[game.location].art, 0.1)
	_spacer()
	var stage := Control.new()
	stage.name = "stage"
	stage.custom_minimum_size = Vector2(0, 660)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(stage)
	var width := size.x - 48.0
	var actors := {}
	for spec in [["hero", "courier", Vector2(0.0, 190), Vector2(0.4, 420)], ["burek", "burek", Vector2(0.14, 440), Vector2(0.26, 200)]]:
		var picture := _picture(spec[1])
		picture.position = Vector2(width * spec[2].x, spec[2].y)
		picture.size = Vector2(width * spec[3].x, spec[3].y)
		stage.add_child(picture)
		actors[spec[0]] = picture
	var count := combat.enemies.size()
	var slot_width := width * 0.57 / count
	if combat.first_alive() >= 0 and combat.enemies[target].hp <= 0:
		target = combat.first_alive()
	for i in count:
		var enemy: Dictionary = combat.enemies[i]
		var tall: float = {"boss": 450.0, "brute": 440.0, "rat": 220.0, "dog": 240.0}.get(enemy.kind, 370.0)
		var box := Control.new()
		box.position = Vector2(width * 0.43 + slot_width * i, 610 - tall)
		box.size = Vector2(slot_width, tall)
		stage.add_child(box)
		var picture := _picture(enemy.kind)
		picture.size = box.size
		if enemy.kind in ["rat", "dog"]:
			# zwierzęta są szerokie: większy obraz, co drugie stoi głębiej
			picture.size = Vector2(maxf(slot_width, 250.0 if enemy.kind == "rat" else 270.0), tall)
			picture.position = Vector2((slot_width - picture.size.x) / 2.0, -70.0 * (i % 2))
		box.add_child(picture)
		actors[i] = box
		if enemy.hp <= 0:
			box.modulate = Color(0.3, 0.3, 0.3, 0.45)
			continue
		var touch := Button.new()
		touch.name = "enemy%d" % i
		touch.flat = true
		touch.focus_mode = Control.FOCUS_NONE
		for state in ["normal", "hover", "pressed"]:
			touch.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		touch.size = box.size
		touch.pressed.connect(pick.bind(i), CONNECT_DEFERRED)
		box.add_child(touch)
		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 2)
		info.size = Vector2(slot_width, 100)
		info.position = Vector2(0, -108)
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(info)
		var intent: String = {"attack": "Atakuje", "heavy": "MOCNY CIOS!", "aim": "Celuje", "shot": "STRZELA!"}[enemy.intent]
		var warn: bool = enemy.intent in ["heavy", "shot"]
		_label("Ogłuszony" if enemy.stun else intent, 22, info, Color("ff7a55") if warn else Color("d8d0bc"))
		_label(("> %s <" if i == target else "%s") % enemy.name, 20, info, GOLD if i == target else Color("efe2c0"))
		_bar(enemy.hp, enemy.max, Color("a8453a"), info)

	var status := _card()
	var hp_text := _label("Kurier  %d / %d" % [game.hp, game.max_hp()], 24, status)
	hp_text.name = "hp"
	_bar(game.hp, game.max_hp(), Color("7c9a4e"), status)

	if combat.over():
		return
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	page.add_child(grid)
	for skill in combat.available():
		var label: String = Combat.SKILLS[skill].name
		if skill == "bandage":
			label = "Opatrunek x%d" % game.bandages
		elif skill == "bomb":
			label = "Koktajl x%d" % game.bombs
		var wait := int(combat.cooldowns.get(skill, 0))
		if wait > 0:
			label = "Za %d tur" % wait if wait > 1 else "Za 1 turę"
		var button := _button(label, use_skill.bind(skill), combat.can_use(skill), grid, 128)
		button.name = "skill_" + skill
		button.icon = load("res://art/skills/%s.png" % skill)
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		button.add_theme_font_size_override("font_size", 19)
	stage.set_meta("actors", actors)


func pick(index: int) -> void:
	if busy:
		return
	target = index
	show_combat()


func use_skill(skill: String) -> void:
	if busy or screen != "combat":
		return
	var stage: Control = page.find_child("stage", false, false)
	var actors: Dictionary = stage.get_meta("actors")
	var events := combat.act(skill, target)
	if events.is_empty():
		return
	busy = true
	# zapis od razu: zamknięcie aplikacji nie cofnie ruchu ani nagrody
	var summary := Story.after_fight(game, combat) if combat.over() else ""
	game.save(save_path)
	for event in events:
		await _play(event, actors, stage)
	busy = false
	if summary.is_empty():
		show_combat()
	else:
		show_result(summary, combat.won())


func _play(event: Dictionary, actors: Dictionary, stage: Control) -> void:
	var attacker: Control = actors[event.who]
	var victim: Control = actors[event.on]
	var home := attacker.position
	var time := 0.11 / battle_speed
	var lunge := Vector2(-60 if event.who is int else 60, 0) if typeof(event.who) != typeof(event.on) or event.who != event.on else Vector2.ZERO
	var tween := create_tween()
	tween.tween_property(attacker, "position", home + lunge, time)
	await tween.finished
	var hurt := str(event.text).contains("-")
	if hurt:
		victim.modulate = Color(1, 0.4, 0.35)
	var color := Color("ff6a55") if event.who is int else Color("ffd35a")
	var number := _label(event.text, 46 if event.get("crit", false) else 36, stage, color)
	number.autowrap_mode = TextServer.AUTOWRAP_OFF
	number.position = victim.position + Vector2(victim.size.x * 0.15, victim.size.y * 0.2)
	var back := create_tween().set_parallel()
	back.tween_property(attacker, "position", home, time)
	back.tween_property(victim, "modulate", Color.WHITE, time * 2)
	back.tween_property(number, "position:y", number.position.y - 80, time * 4)
	if hurt and event.value > game.max_hp() * 0.15:
		# wstrząs przy mocnym trafieniu
		for offset in [14, -12, 8, -4, 0]:
			back.chain().tween_property(stage, "position:x", float(offset), 0.03)
	await back.finished
	number.queue_free()


func show_result(summary: String, won: bool) -> void:
	_open("result", Story.PLACES[game.location].art, 0.55)
	_header()
	_spacer()
	var card := _card()
	_label("ZWYCIĘSTWO" if won else "PORAŻKA", 46, card, GOLD if won else Color("d0645a"))
	_label(summary, 28, card)
	var button := _button("Dalej", show_map, true, card, 90)
	button.name = "back"
	_spacer()


# ---------- talenty ----------

func show_talents() -> void:
	_open("talents", "city", 0.7)
	_header()
	_label("Talenty  •  wolne punkty: %d" % game.skill_points, 30, null, GOLD)
	var branches := GridContainer.new()
	branches.columns = 3
	branches.add_theme_constant_override("h_separation", 8)
	branches.add_theme_constant_override("v_separation", 8)
	page.add_child(branches)
	for id in ["fist", "shadow", "bite", "bomb", "strike", "whistle"]:
		var talent: Dictionary = Game.TALENTS[id]
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		branches.add_child(panel)
		var column := VBoxContainer.new()
		panel.add_child(column)
		_label(talent.branch, 18, column, Color("a89f86"))
		var icon := _icon("res://art/skills/%s.png" % id, 120)
		icon.modulate = Color.WHITE if game.has(id) else Color(0.55, 0.55, 0.55)
		column.add_child(icon)
		var title := _label(talent.name, 20, column, GOLD)
		title.custom_minimum_size = Vector2(0, 52)
		var text := _label(talent.text, 17, column)
		text.custom_minimum_size = Vector2(0, 90)
		var button := _button("Masz" if game.has(id) else "Ucz się", learn.bind(id), game.can_learn(id), column, 60)
		button.name = "learn_" + id
		button.add_theme_font_size_override("font_size", 20)
	_spacer()
	_nav("talents")


func learn(id: String) -> void:
	game.learn(id)
	game.save(save_path)
	show_talents()


func show_hero() -> void:
	_open("hero", "city", 0.55)
	_header()
	var gear := HBoxContainer.new()
	gear.add_theme_constant_override("separation", 12)
	page.add_child(gear)
	var left := VBoxContainer.new()
	var portrait := PanelContainer.new()
	var right := VBoxContainer.new()
	for side in [left, right]:
		side.alignment = BoxContainer.ALIGNMENT_CENTER
		side.add_theme_constant_override("separation", 24)
	portrait.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	portrait.custom_minimum_size = Vector2(0, 410)
	for node in [left, portrait, right]:
		gear.add_child(node)
	portrait.add_child(_picture("courier"))
	for slot in Game.SLOTS:
		var column: VBoxContainer = left if slot in ["weapon", "charm"] else right
		var holder := VBoxContainer.new()
		column.add_child(holder)
		var item: Dictionary = game.equipment.get(slot, {})
		_slot(item, slot, 148, holder, _show_item.bind(item, -1))
		_label(Game.SLOTS[slot], 20, holder)

	var stats := _card()
	_label("Zdrowie %d/%d    Cios %d    Krytyk %d%%" % [game.hp, game.max_hp(), game.damage(), roundi(game.crit_chance() * 100)], 22, stats, GOLD)
	for stat in Game.STAT_NAMES:
		var row := HBoxContainer.new()
		stats.add_child(row)
		var name_ := _label(Game.STAT_NAMES[stat], 26, row)
		name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var value := _label(str(game.total(stat)), 30, row, GOLD)
		value.autowrap_mode = TextServer.AUTOWRAP_OFF
		value.custom_minimum_size = Vector2(90, 0)
		var plus := _button("+  %d" % game.train_cost(stat), train.bind(stat),
			game.tokens >= game.train_cost(stat), row, 62)
		plus.size_flags_horizontal = Control.SIZE_SHRINK_END
		plus.custom_minimum_size = Vector2(170, 62)
		plus.icon = load("res://art/ui/coin.png")
		plus.expand_icon = true

	var bag := HBoxContainer.new()
	bag.add_theme_constant_override("separation", 7)
	bag.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_child(bag)
	for i in 6:
		var item: Dictionary = game.backpack[i] if i < game.backpack.size() else {}
		var slot_button := _slot(item, "jacket", 105, bag, _show_item.bind(item, i))
		slot_button.name = "plecak%d" % i
		if item.is_empty():
			slot_button.get_child(0).visible = false
	_spacer()
	_nav("hero")


func train(stat: String) -> void:
	game.train(stat)
	game.save(save_path)
	show_hero()


func equip(index: int) -> void:
	game.equip(index)
	game.save(save_path)
	show_hero()


func sell_item(index: int) -> void:
	game.sell(index)
	game.save(save_path)
	show_hero()


func show_shop() -> void:
	_open("shop", "post", 0.6)
	_header()
	_label("Warsztat", 38, null, GOLD)
	for i in game.shop.size():
		var item: Dictionary = game.shop[i]
		var card := _card()
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		card.add_child(row)
		_slot(item, item.slot, 160, row, _show_item.bind(item, -1))
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(column)
		_label(item.name, 26, column, _rarity(item))
		_label("+%d %s" % [item.power, Game.STAT_NAMES[Game.SLOT_STAT[item.slot]]], 22, column)
		var buy_button := _button("Kup  %d" % item.price, buy.bind(i),
			game.tokens >= item.price and game.backpack.size() < 6, column, 68)
		buy_button.icon = load("res://art/ui/coin.png")
		buy_button.expand_icon = true
	var supplies := HBoxContainer.new()
	supplies.add_theme_constant_override("separation", 8)
	page.add_child(supplies)
	for entry in [["bandages", "bandage", "Opatrunek", 15], ["bombs", "bomb", "Koktajl", 25]]:
		var button := _button("%s (%d)\n%d żet." % [entry[2], game.get(entry[0]), entry[3]],
			supply.bind(entry[0]), game.tokens >= entry[3], supplies, 110)
		button.name = "supply_" + entry[0]
		button.icon = load("res://art/skills/%s.png" % entry[1])
		button.expand_icon = true
		button.add_theme_font_size_override("font_size", 21)
	_button("Nowy towar (10)", reroll, game.tokens >= 10, null, 72)
	_spacer()
	_nav("shop")


func supply(kind: String) -> void:
	game.buy_supply(kind)
	game.save(save_path)
	show_shop()


func buy(index: int) -> void:
	game.buy(index)
	game.save(save_path)
	show_shop()


func reroll() -> void:
	if game.tokens >= 10:
		game.tokens -= 10
		game.refresh_shop()
		game.save(save_path)
	show_shop()

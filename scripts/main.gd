## Interfejs: poczta, zlecenia, walka, bohater, warsztat i arena.
extends Control

const GOLD := Color("d9b45a")
const PANEL := Color(0.07, 0.08, 0.07, 0.9)

var save_path := "user://save2d.json"
var game := Game.new()
var screen := ""
var battle_speed := 1.0
var background: TextureRect
var shade: ColorRect
var page: VBoxContainer
var _travel_bar: ProgressBar
var _travel_label: Label
var _skip := false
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
	if game.active.is_empty():
		show_hub()
	else:
		show_travel()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		game.save(save_path)


func _process(_delta: float) -> void:
	if screen != "travel":
		return
	var left := game.seconds_left(Time.get_unix_time_from_system())
	var all := float(game.active.seconds)
	_travel_bar.value = (all - left) / all * 100.0
	_travel_label.text = "Do celu: %d s" % ceili(left)
	if left <= 0.0:
		fight_quest()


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
	var tabs := [["hub", "Poczta", "res://art/items/charm_0.png", show_hub],
		["quests", "Zlecenia", "res://art/items/charm_3.png", show_quests],
		["hero", "Bohater", "res://art/icon.png", show_hero],
		["shop", "Warsztat", "res://art/items/weapon_2.png", show_shop],
		["arena", "Arena", "res://art/items/weapon_1.png", fight_arena]]
	for tab in tabs:
		var button := _button(tab[1], tab[3], true, row, 112)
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


# ---------- ekrany ----------

func show_hub() -> void:
	_open("hub", "post", 0.0)
	_header()
	_label("OSTATNI KURIER", 46, null, GOLD)
	_spacer()
	var yard := _button("Złomowisko  •  piętro %d" % game.floor_no, fight_floor, true, null, 130)
	yard.icon = load("res://art/brute.png")
	yard.expand_icon = true
	_button("Tablica zleceń", show_quests, true, null, 100)
	_nav("hub")


func show_quests() -> void:
	_open("quests", "post", 0.6)
	_header()
	_label("Tablica zleceń", 38, null, GOLD)
	var ink := Color("2b2014")
	for i in game.quests.size():
		var quest: Dictionary = game.quests[i]
		var panel := PanelContainer.new()
		panel.add_theme_stylebox_override("panel", _frame("paper", 18, 18))
		page.add_child(panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		panel.add_child(row)
		row.add_child(_icon("res://art/%s.png" % quest.enemy, 170))
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(column)
		var texts := [_label(quest.title, 28, column, ink),
			_label("Ryzyko: %s, %d s" % [quest.risk.to_lower(), quest.seconds], 20, column, ink),
			_label("%d żetonów, %d PD" % [quest.tokens, quest.xp], 22, column, ink)]
		for text in texts:
			text.add_theme_constant_override("outline_size", 0)
		_button("Wyruszam", start_quest.bind(i), true, column, 68)
	_spacer()
	_nav("quests")


func start_quest(index: int) -> void:
	game.start_quest(index, Time.get_unix_time_from_system())
	game.save(save_path)
	show_travel()


func show_travel() -> void:
	_open("travel", str(game.active.scene), 0.2)
	_header()
	_label(str(game.active.title), 40, null, GOLD)
	_spacer()
	var walkers := HBoxContainer.new()
	walkers.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_child(walkers)
	for entry in [["courier", Vector2(300, 420)], ["burek", Vector2(220, 260)]]:
		var picture := _picture(entry[0])
		picture.custom_minimum_size = entry[1]
		picture.size_flags_vertical = Control.SIZE_SHRINK_END
		walkers.add_child(picture)
	var card := _card()
	_travel_label = _label("", 30, card)
	_travel_bar = _bar(0, 100, GOLD, card)


func fight_quest() -> void:
	var enemy := game.make_enemy(str(game.active.enemy), game.level, float(game.active.power))
	battle(enemy, str(game.active.scene), game.finish_quest)


func fight_arena() -> void:
	var enemy := game.make_enemy("looter", game.level, game.rng.randf_range(0.85, 1.2))
	enemy.name = ["Szczur", "Ruda Zośka", "Gwóźdź", "Niemy Tadek", "Sowa"][game.rng.randi() % 5]
	battle(enemy, "city", game.finish_arena)


func fight_floor() -> void:
	var enemy := game.make_enemy("brute", game.floor_no * 2, 0.9)
	battle(enemy, "yard", game.finish_floor)


func battle(enemy: Dictionary, art: String, finish: Callable) -> void:
	_open("battle", art, 0.05)
	_skip = false
	var result := game.simulate(enemy)
	# wynik zapisujemy od razu, żeby zamknięcie aplikacji nie cofnęło walki
	var summary: String = finish.call(result.won)
	game.save(save_path)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)
	page.add_child(top)
	var bars := []
	for side in [["Kurier", game.max_hp(), Color("7c9a4e")], ["%s (%d)" % [enemy.name, enemy.level], enemy.hp, Color("a8453a")]]:
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(column)
		_label(side[0], 24, column)
		bars.append(_bar(side[1], side[1], side[2], column))

	_spacer()
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(0, 620)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(stage)
	var width := size.x - 48.0
	var actors := {}
	for spec in [["hero", "courier", 0.0, 0.52, 480.0], ["burek", "burek", 0.16, 0.3, 230.0],
			["enemy", str(enemy.kind), 0.45, 0.55, 520.0 if enemy.kind == "brute" else 440.0]]:
		if enemy.kind == "dog" and spec[0] == "enemy":
			spec[4] = 320.0
		var picture := _picture(spec[1])
		picture.size = Vector2(width * spec[3], spec[4])
		picture.position = Vector2(width * spec[2], 600.0 - spec[4])
		stage.add_child(picture)
		if enemy.kind == "brute" and spec[0] == "enemy":
			picture.self_modulate = Color(1.45, 1.4, 1.35)
		actors[spec[0]] = picture

	var skip := _button("Pomiń", func(): _skip = true)
	for event in result.events:
		if _skip or screen != "battle":
			break
		await _play(event, actors, bars, stage)
	if screen != "battle":
		return
	# po pominięciu paski pokazują stan końcowy
	for event in result.events:
		bars[0 if event.who == "enemy" else 1].value = event.hp
	actors["enemy" if result.won else "hero"].modulate = Color(0.35, 0.3, 0.3, 0.7)
	page.remove_child(skip)
	skip.queue_free()
	var card := _card()
	_label("ZWYCIĘSTWO" if result.won else "PORAŻKA", 40, card, GOLD if result.won else Color("d0645a"))
	_label(summary, 26, card)
	_button("Dalej", show_hub, true, card)


func _play(event: Dictionary, actors: Dictionary, bars: Array, stage: Control) -> void:
	var attacker: TextureRect = actors[event.who]
	var target: TextureRect = actors["hero" if event.who == "enemy" else "enemy"]
	var home := attacker.position
	var step_ := Vector2(-70 if event.who == "enemy" else 70, 0)
	var time := 0.14 / battle_speed
	var tween := create_tween()
	tween.tween_property(attacker, "position", home + step_, time)
	await tween.finished
	bars[0 if event.who == "enemy" else 1].value = event.hp
	target.modulate = Color(1, 0.45, 0.4)
	var number := _label(("KRYTYK! " if event.crit else "") + "-%d" % event.hit, 46 if event.crit else 38,
		stage, Color("ffd35a") if event.who != "enemy" else Color("ff6a55"))
	number.autowrap_mode = TextServer.AUTOWRAP_OFF
	number.position = target.position + Vector2(target.size.x * 0.25, target.size.y * 0.15)
	var back := create_tween().set_parallel()
	back.tween_property(attacker, "position", home, time)
	back.tween_property(target, "modulate", Color.WHITE, time * 2)
	back.tween_property(number, "position:y", number.position.y - 80, time * 3)
	await back.finished
	number.queue_free()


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
	_label("Zdrowie %d    Cios %d    Krytyk %d%%" % [game.max_hp(), game.damage(), roundi(game.crit_chance() * 100)], 22, stats, GOLD)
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
	_button("Nowy towar (10)", reroll, game.tokens >= 10, null, 72)
	_spacer()
	_nav("shop")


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

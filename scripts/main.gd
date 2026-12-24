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
	t.default_font_size = 28
	for state in ["normal", "hover", "pressed", "disabled"]:
		var box := _box(Color(0.14, 0.15, 0.12, 0.94), GOLD)
		if state == "pressed":
			box.bg_color = Color(0.36, 0.28, 0.12, 0.96)
		if state == "disabled":
			box.border_color = Color(0.35, 0.33, 0.28)
		t.set_stylebox(state, "Button", box)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color("efe6cf"))
	t.set_color("font_disabled_color", "Button", Color("77746a"))
	t.set_color("font_color", "Label", Color("efe6cf"))
	t.set_stylebox("panel", "PanelContainer", _box(PANEL, Color("5b5138")))
	return t


func _box(color: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(2)
	box.set_corner_radius_all(12)
	box.set_content_margin_all(14)
	return box


func _fill(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _open(name_: String, art: String, darkness: float) -> void:
	screen = name_
	background.texture = load("res://art/%s.jpg" % art)
	shade.color = Color(0, 0, 0, darkness)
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
	bar.custom_minimum_size = Vector2(0, 22)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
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
	var card := _card()
	_label("Poziom %d     Żetony: %d" % [game.level, game.tokens], 30, card, GOLD)
	_bar(game.xp, game.xp_needed(), GOLD, card)


# ---------- ekrany ----------

func show_hub() -> void:
	_open("hub", "post", 0.05)
	_header()
	_label("OSTATNI KURIER", 52, null, GOLD)
	_spacer()
	_button("Zlecenia", show_quests)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	page.add_child(row)
	_button("Bohater", show_hero, true, row)
	_button("Warsztat", show_shop, true, row)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 14)
	page.add_child(row2)
	_button("Arena (#%d)" % game.rank, fight_arena, true, row2)
	_button("Złomowisko %d" % game.floor_no, fight_floor, true, row2)


func show_quests() -> void:
	_open("quests", "post", 0.55)
	_header()
	_label("Tablica zleceń", 40)
	for i in game.quests.size():
		var quest: Dictionary = game.quests[i]
		var card := _card()
		_label(quest.title, 32, card, GOLD)
		_label("Ryzyko: %s  •  trasa %d s\nNagroda: %d żetonów, %d PD" % [
			quest.risk, quest.seconds, quest.tokens, quest.xp], 24, card)
		_button("Wyruszam", start_quest.bind(i), true, card, 72)
	_spacer()
	_button("Wróć", show_hub)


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
	_open("hero", "city", 0.6)
	_header()
	var card := _card()
	var top := HBoxContainer.new()
	card.add_child(top)
	var picture := _picture("courier")
	picture.custom_minimum_size = Vector2(230, 300)
	top.add_child(picture)
	var worn := VBoxContainer.new()
	worn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(worn)
	for slot in Game.SLOTS:
		var item: Dictionary = game.equipment.get(slot, {})
		var text := "%s: %s" % [Game.SLOTS[slot], "brak" if item.is_empty() else "%s +%d" % [item.name, item.power]]
		_label(text, 22, worn)
	_label("Zdrowie %d  •  cios %d  •  krytyk %d%%" % [game.max_hp(), game.damage(), roundi(game.crit_chance() * 100)], 24, card)
	for stat in Game.STAT_NAMES:
		_button("%s %d   (trening: %d żet.)" % [Game.STAT_NAMES[stat], game.total(stat), game.train_cost(stat)],
			train.bind(stat), game.tokens >= game.train_cost(stat), null, 66)
	_label("Plecak %d/6" % game.backpack.size(), 28)
	var list := _scroll()
	for i in game.backpack.size():
		var item: Dictionary = game.backpack[i]
		var row := HBoxContainer.new()
		list.add_child(row)
		_button("Załóż: %s +%d %s" % [item.name, item.power, Game.STAT_NAMES[Game.SLOT_STAT[item.slot]].left(4)],
			equip.bind(i), true, row, 64).add_theme_font_size_override("font_size", 22)
		var sell := _button("Sprzedaj %d" % int(item.price / 2.0), sell_item.bind(i), true, row, 64)
		sell.size_flags_horizontal = Control.SIZE_SHRINK_END
		sell.add_theme_font_size_override("font_size", 22)
	_button("Wróć", show_hub)


func _scroll() -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	return list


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
	_label("Warsztat", 40)
	for i in game.shop.size():
		var item: Dictionary = game.shop[i]
		var card := _card()
		_label(item.name, 30, card, GOLD)
		_label("%s  •  +%d %s" % [Game.SLOTS[item.slot], item.power, Game.STAT_NAMES[Game.SLOT_STAT[item.slot]]], 24, card)
		_button("Kup za %d żet." % item.price, buy.bind(i), game.tokens >= item.price and game.backpack.size() < 6, card, 68)
	_button("Nowy towar (10 żet.)", reroll, game.tokens >= 10)
	_spacer()
	_button("Wróć", show_hub)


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

## Ekrany poza walką: poczta, mapa kursu, łupy, zdarzenia, obóz, handlarz i ekwipunek.
extends Control

var save_path := "user://save6.json"
var equip_from_hub := false
var run := Run.new()
var screen := ""
var speed := 1.0
var sfx: Sfx
var background: TextureRect
var shade: ColorRect
var margin: MarginContainer
var page: VBoxContainer
var overlay: Control

const NODE_LOOK := {"start": ["sign", "Start"], "fight": ["@strike", "Walka"], "elite": ["skull", "Elita"],
	"event": ["sign", "Zdarzenie"], "camp": ["campfire", "Obóz"], "trader": ["sack", "Handlarz"],
	"cache": ["crate", "Skrytka"], "boss": ["skull", "BOSS"]}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	run.load_from(save_path)
	if not save_path.is_empty() and not FileAccess.file_exists(save_path):
		run.load_from("user://save5.json" if FileAccess.file_exists("user://save5.json") else "user://save4.json")
	theme = UI.theme()
	background = TextureRect.new()
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_fill(background)
	shade = ColorRect.new()
	_fill(shade)
	margin = MarginContainer.new()
	_fill(margin)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 18)
	run.outfit()
	sfx = Sfx.new()
	sfx.enabled = run.meta.sound
	add_child(sfx)
	show_hub()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()


func save() -> void:
	run.save(save_path)


func _fill(node: Control) -> void:
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(node)
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _open(name_: String, art: String, darkness: float) -> void:
	screen = name_
	background.texture = load(UI.art(art))
	shade.color = Color(0, 0, 0, darkness)
	close_overlay()
	if page:
		margin.remove_child(page)
		page.queue_free()
	page = VBoxContainer.new()
	page.add_theme_constant_override("separation", 12)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(page)
	page.modulate.a = 0.0
	page.create_tween().tween_property(page, "modulate:a", 1.0, 0.18 / speed)


func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds / speed).timeout


func shake(power: float) -> void:
	var tween := create_tween()
	var last := 0.0
	for offset in [power, -power * 0.8, power * 0.5, -power * 0.3, 0.0]:
		tween.tween_method(_nudge, last, offset, 0.035)
		last = offset


## Przesuwa tylko na boki. Ustawianie position utrwaliłoby chwilowo zbyt dużą wysokość.
func _nudge(x: float) -> void:
	margin.offset_left = x
	margin.offset_right = x


func flash(color: Color) -> void:
	var rect := ColorRect.new()
	rect.color = color
	_fill(rect)
	var tween := create_tween()
	tween.tween_property(rect, "modulate:a", 0.0, 0.5 / speed)
	tween.tween_callback(rect.queue_free)


# ---------- okienka ----------

func close_overlay() -> void:
	if overlay:
		remove_child(overlay)
		overlay.queue_free()
		overlay = null


func window() -> VBoxContainer:
	close_overlay()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.82)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay = dim
	var center := CenterContainer.new()
	dim.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(panel)
	return UI.vbox(panel, 12)


func confirm(text: String, yes: String, action: Callable) -> void:
	var box := window()
	UI.label(text, 26, box)
	UI.button(yes, func():
		close_overlay()
		action.call(), box).name = "yes"
	UI.button("Wróć", close_overlay, box).name = "no"


func pause() -> void:
	var box := window()
	UI.label("Kurs trwa", 34, box, UI.GOLD)
	UI.label(help_text(), 21, box)
	UI.button("Wracam", close_overlay, box).name = "resume"
	UI.button("Dźwięk: %s" % ("włączony" if sfx.enabled else "wyłączony"), func():
		toggle_sound()
		pause(), box).name = "sound"
	UI.button("Na pocztę (kurs poczeka)", show_hub, box).name = "quit"
	UI.button("Porzuć kurs", func(): confirm("Na pewno porzucić ten kurs?", "Porzucam", give_up), box).name = "abandon"


func help_text() -> String:
	return "Dotknij kości, potem rzeczy, którą masz na sobie. Kość Burka (z łapą) daje mu rozkaz. Dotknij wroga, żeby w niego celować. Czerwone zapowiedzi to zagrożenia: zbierz osłonę, spłosz wroga (Warcz) albo zabij go wcześniej."


func toggle_sound() -> void:
	run.meta.sound = not sfx.enabled
	sfx.set_enabled(run.meta.sound)
	save()


func give_up() -> void:
	run.finish(false)
	save()
	route()


# ---------- poczta ----------

func show_hub() -> void:
	_open("hub", "post", 0.3)
	UI.label("OSTATNI KURIER", 46, page, UI.GOLD)
	var card := UI.card(page)
	UI.label("Kurier, poziom %d" % run.meta.level, 26, card, UI.GOLD)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(0, 28)
	card.add_child(bar)
	var fill := UI.bar(run.meta.xp, run.xp_needed(), Color("8b6fa8"), bar, 28)
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var text := UI.label("Doświadczenie %d/%d" % [run.meta.xp, run.xp_needed()], 17, bar)
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UI.label("Znaczki %d  •  Złom %d  •  Najdalsza strefa %d/%d" % [run.meta.stamps, run.meta.scrap, run.meta.zone_max, Data.MAX_ZONE], 19, card)
	if run.meta.choices > 0:
		UI.button("Nowa umiejętność do wyboru! (%d)" % run.meta.choices, show_skills, page, 90).name = "skills_new"
	UI.spacer(page)
	if run.active() and run.r.pending.kind != "end":
		UI.button("Wróć na trasę (strefa %d)" % run.zone(), route, page, 110).name = "resume_run"
		UI.button("Porzuć kurs", func(): confirm("Na pewno porzucić ten kurs?", "Porzucam", give_up), page, 70).name = "abandon"
	else:
		var go := UI.button("Nowy kurs", show_contracts, page, 120)
		go.name = "new_run"
		go.add_theme_font_size_override("font_size", 36)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	page.add_child(grid)
	for entry in [["gear", "Ekwipunek", gear_from_hub], ["forge", "Kuźnia", show_forge], ["base", "Rozbudowa poczty", show_base],
			["skills", "Umiejętności", show_skills], ["letters", "Listy (%d/%d)" % [run.meta.letters, Data.LETTERS.size()], show_letters],
			["help", "Jak grać", show_help]]:
		var button := UI.button(entry[1], entry[2], grid, 86)
		button.name = entry[0]
		button.custom_minimum_size = Vector2(337, 86)
	UI.button("Dźwięk: %s" % ("tak" if sfx.enabled else "nie"), func():
		toggle_sound()
		show_hub(), page, 66).name = "sound"


func gear_from_hub() -> void:
	equip_from_hub = true
	redraw_equip()


func _scroll_list() -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var list := UI.vbox(scroll, 10)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return list


func _side_button(row: Node, text: String, action: Callable, name_: String, enabled: bool) -> Button:
	var button := UI.button(text, action, row, 70, enabled)
	button.name = name_
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.custom_minimum_size = Vector2(150, 70)
	return button


func show_base() -> void:
	_open("base", "post", 0.75)
	UI.label("Rozbudowa poczty", 34, page, UI.GOLD)
	UI.label("Znaczki: %d" % run.meta.stamps, 22, page)
	var list := _scroll_list()
	for id in Data.BUILDINGS:
		var data: Dictionary = Data.BUILDINGS[id]
		var row := UI.hbox(UI.card(list), 10)
		var side := UI.vbox(row, 0)
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UI.label("%s  %d/%d" % [data.name, run.building(id), data.max], 23, side, UI.GOLD)
		UI.label(data.text, 17, side)
		var full: bool = run.building(id) >= data.max
		_side_button(row, "Pełny" if full else "%d zn." % run.building_cost(id), build.bind(id), "build_" + id,
			not full and run.meta.stamps >= run.building_cost(id))
	UI.button("Wróć", show_hub, page).name = "back"


func build(id: String) -> void:
	if run.build(id):
		sfx.play("coin")
		save()
		show_base()


func show_skills() -> void:
	_open("skills", "post", 0.75)
	UI.label("Umiejętności", 36, page, UI.GOLD)
	var list := _scroll_list()
	var offer := run.skill_offer()
	if not offer.is_empty():
		UI.label("Wybierz jedną:", 24, list)
		for id in offer:
			_skill_row(list, id, true)
		UI.label("Masz już:", 20, list, Color("a89f86"))
	else:
		UI.label("Nową wybierzesz po awansie na następny poziom.", 20, list)
	for id in run.meta.skills:
		_skill_row(list, id, false)
	UI.button("Wróć", show_hub, page).name = "back"


func _skill_row(list: Node, id: String, choosing: bool) -> void:
	var data: Dictionary = Data.SKILLS[id]
	var row := UI.hbox(UI.card(list), 10)
	UI.picture("res://art/skills/%s.png" % data.icon, row, Vector2(76, 76))
	var side := UI.vbox(row, 0)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.label("%s  %d/%d" % [data.name, int(run.meta.skills.get(id, 0)), data.max], 22, side, UI.GOLD)
	UI.label(data.text, 17, side)
	if choosing:
		_side_button(row, "Biorę", learn.bind(id), "skill_" + id, true)


func learn(id: String) -> void:
	if run.learn(id):
		sfx.play("win")
		save()
		show_skills()


func show_forge() -> void:
	_open("forge", "depot", 0.75)
	UI.label("Kuźnia  •  złom %d" % run.meta.scrap, 32, page, UI.GOLD)
	UI.label("Trzy rzeczy z tego samego miejsca i o tej samej rzadkości dają jedną o stopień lepszą. Teraz do: %s." % Data.TIERS[run.forge_cap()].name, 19, page)
	var list := _scroll_list()
	var groups := run.forge_groups()
	if groups.is_empty():
		UI.label("Nie masz jeszcze trzech pasujących rzeczy w torbie. Ruszaj w trasę.", 22, list)
	for group in groups:
		var next: Dictionary = Data.TIERS[group.q + 1]
		var card := UI.card(list)
		UI.label("%s: %s (%d)  →  %s" % [Data.SLOTS[group.slot], Data.TIERS[group.q].name, group.count, next.name], 22, card, next.color.lightened(0.2))
		var row := UI.hbox(card, 10)
		for item in group.items:
			var icon := UI.picture(Data.icon_path(run.def(item).icon), row, Vector2(90, 90))
			icon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_side_button(row, "Połącz\n%d złomu" % run.forge_cost(group.q), forge.bind(group.slot, group.q), "forge_%s_%d" % [group.slot, group.q],
			run.meta.scrap >= run.forge_cost(group.q))
	UI.button("Wróć", show_hub, page).name = "back"


func forge(slot: String, q: int) -> void:
	var uid := run.forge(slot, q)
	if uid < 0:
		return
	sfx.play("big")
	flash(Color(1, 0.8, 0.4, 0.6))
	save()
	show_forge()
	var item := run.item_by_uid(uid)
	var box := window()
	UI.label("%s: %s" % [run.tier(item).name, run.def(item).name], 30, box, run.tier(item).color.lightened(0.2))
	var icon := UI.picture(Data.icon_path(run.def(item).icon), box, Vector2(200, 200))
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	UI.label(BagView.describe(run, item), 20, box)
	if not item.on:
		UI.button("Załóż", func():
			run.equip(uid)
			save()
			show_forge(), box).name = "yes"
	UI.button("Dobrze", close_overlay, box).name = "no"


func show_help() -> void:
	var box := window()
	UI.label("Jak grać", 34, box, UI.GOLD)
	UI.label("Zabierasz ładunek i idziesz przez trzy dzielnice. Zdobyty sprzęt i poziom zostają na zawsze, nawet gdy zginiesz. Wygrana otwiera następną, trudniejszą strefę z lepszymi łupami. Trzy słabsze rzeczy połączysz w Kuźni w lepszą.", 22, box)
	UI.label(help_text(), 22, box)
	UI.label("W ekwipunku dotknij miejsca (czapka, broń, obroża...), żeby zmienić rzecz i porównać statystyki. Zielony wykrzyknik: masz coś lepszego. Tykającą paczkę możesz otworzyć tylko raz (kość 6).", 22, box)
	UI.button("Jasne", close_overlay, box).name = "resume"


func show_contracts() -> void:
	_open("contracts", "post", 0.7)
	UI.label("Wybierz zlecenie", 38, page, UI.GOLD)
	var zone_row := UI.hbox(page, 10)
	var less := UI.button("‹", change_zone.bind(-1), zone_row, 70, run.meta.zone > 1)
	less.name = "zone_less"
	var z := UI.label("Strefa %d\nwrogowie x%s, łupy: %s" % [run.meta.zone, String.num(run.zone_hp(), 1).replace(".", ","), Data.TIERS[mini(10, int((run.meta.zone - 1) / 6.5))].name.to_lower()], 21, zone_row, UI.PALE)
	z.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var more := UI.button("›", change_zone.bind(1), zone_row, 70, run.meta.zone < run.meta.zone_max)
	more.name = "zone_more"
	for button in [less, more]:
		button.size_flags_horizontal = Control.SIZE_SHRINK_END
		button.custom_minimum_size = Vector2(90, 70)
	for id in Data.CONTRACTS:
		var contract: Dictionary = Data.CONTRACTS[id]
		var item: Dictionary = Data.ITEMS[contract.item]
		var column := UI.card(page, "paper")
		var row := UI.hbox(column, 14)
		UI.picture(Data.icon_path(item.icon), row, Vector2(150, 150))
		var side := UI.vbox(row, 4)
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for entry in [[contract.name, 28], [contract.text, 20], ["Zapłata: %d znaczków" % contract.pay, 18]]:
			var text := UI.label(entry[0], entry[1], side, UI.INK)
			text.add_theme_constant_override("outline_size", 0)
		UI.button("Biorę", start.bind(id), side, 70).name = "take_" + id
	UI.spacer(page)
	UI.button("Wróć", show_hub, page).name = "back"


func change_zone(step: int) -> void:
	run.meta.zone = clampi(run.meta.zone + step, 1, run.meta.zone_max)
	save()
	show_contracts()


func start(contract: String) -> void:
	run.start(contract)
	save()
	sfx.play("coin")
	story(Data.DISTRICTS[0].intro + "\n\nMentorka zostawiła Ci tykającą paczkę. Masz ją przy sobie. Nie otwieraj jej bez potrzeby.")


func story(text: String) -> void:
	_open("story", Data.DISTRICTS[run.r.district].art[0], 0.35)
	UI.spacer(page)
	var box := UI.card(page)
	UI.label(Data.DISTRICTS[run.r.district].name, 34, box, UI.GOLD)
	UI.label(text, 25, box)
	UI.button("Ruszam", show_map, box, 90).name = "go"


func show_letters() -> void:
	_open("letters", "post", 0.75)
	UI.label("Listy mentorki", 36, page, UI.GOLD)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var list := UI.vbox(scroll, 10)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in mini(run.meta.letters + 1, Data.LETTERS.size()):
		var box := UI.card(list, "paper")
		var text := UI.label(Data.LETTERS[i] if i < run.meta.letters else "List %d: wygraj kurs w strefie %d." % [i + 1, run.meta.zone_max], 21, box, UI.INK)
		text.add_theme_constant_override("outline_size", 0)
	UI.button("Wróć", show_hub, page).name = "back"


# ---------- kurs ----------

## Pokazuje ekran odpowiadający temu, co kurier teraz robi.
func route() -> void:
	if not run.active():
		show_hub()
		return
	match run.r.pending.kind:
		"map":
			show_map()
		"fight":
			show_fight()
		"reward":
			show_reward()
		"event":
			show_event()
		"camp":
			show_camp()
		"trader":
			show_trader()
		"end":
			show_end()


func header() -> void:
	var row := UI.hbox(UI.card(page), 12)
	var hp := Control.new()
	hp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp.custom_minimum_size = Vector2(0, 44)
	row.add_child(hp)
	var fill := UI.bar(run.r.hp, run.r.max_hp, Color("7c9a4e"), hp, 44)
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var text := UI.label("Zdrowie %d/%d" % [run.r.hp, run.r.max_hp], 20, hp)
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UI.picture("res://art/ui/coin.png", row, Vector2(40, 40))
	UI.label(str(run.r.tokens), 28, row, UI.GOLD, false)
	UI.picture("res://art/items/package.png", row, Vector2(46, 46))
	UI.label(str(run.r.ticks) if run.r.sealed else "-", 28, row, UI.RED if run.r.sealed else UI.PALE, false)


func show_map() -> void:
	_open("map", "map", 0.62)
	header()
	UI.label("%s  •  %d/3" % [Data.DISTRICTS[run.r.district].name, run.r.district + 1], 28, page, UI.GOLD)
	if run.r.note != "":
		UI.label(run.r.note, 19, page, Color("ffb080"))
	var area := Control.new()
	area.name = "area"
	area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(area)
	area.draw.connect(_draw_paths.bind(area))
	area.resized.connect(_place_nodes.bind(area))
	var row := UI.hbox(page, 10)
	UI.button("Ekwipunek", show_bag, row, 90).name = "bag"
	UI.button("Menu", pause, row, 90).name = "menu"


func _node_position(area: Control, row: int, col: int) -> Vector2:
	var step_ := area.size.y / Run.ROWS
	return Vector2(area.size.x * run.r.map[row][col].x, area.size.y - step_ * (row + 0.5))


func _place_nodes(area: Control) -> void:
	for child in area.get_children():
		area.remove_child(child)
		child.queue_free()
	var side := minf(108.0, area.size.y / Run.ROWS - 8.0)
	for row in Run.ROWS:
		for col in run.r.map[row].size():
			var node: Dictionary = run.r.map[row][col]
			var look: Array = NODE_LOOK[node.type]
			var here: bool = row == run.r.row and col == run.r.col
			var open_ := run.can_enter(row, col)
			var button := UI.button("", travel.bind(row, col), area, int(side), open_)
			button.name = "node%d_%d" % [row, col]
			button.size = Vector2(side, side)
			button.position = _node_position(area, row, col) - button.size / 2.0
			for state in ["normal", "hover", "pressed", "disabled"]:
				button.add_theme_stylebox_override(state, UI.frame("button_down" if open_ else "slot", 12, 0))
			var path := "res://art/courier.png" if here else Data.icon_path(look[0])
			if node.type == "boss" and not here:
				var boss: String = Data.DISTRICTS[run.r.district].boss[0]
				path = UI.art(Data.ENEMIES[boss].art)
			var icon := UI.picture(path, button)
			icon.position = Vector2(8, 4)
			icon.size = Vector2(side - 16, side - 22)
			if not open_ and not here:
				icon.modulate = Color(0.65, 0.65, 0.65, 0.9 if row > run.r.row else 0.3)
			var caption := UI.label("Tu jesteś" if here else look[1], 15, button, UI.GOLD if open_ or here else UI.PALE, false)
			caption.position = Vector2(0, side - 22)
			caption.size = Vector2(side, 20)
			if open_:
				button.pivot_offset = button.size / 2.0
				var pulse := button.create_tween().set_loops()
				pulse.tween_property(button, "scale", Vector2(1.08, 1.08), 0.55)
				pulse.tween_property(button, "scale", Vector2.ONE, 0.55)
	area.queue_redraw()


func _draw_paths(area: Control) -> void:
	for row in Run.ROWS - 1:
		for col in run.r.map[row].size():
			for next in run.r.map[row][col].links:
				var open_: bool = row == run.r.row and col == run.r.col
				area.draw_dashed_line(_node_position(area, row, col), _node_position(area, row + 1, next),
					Color("ffd35a") if open_ else Color(0.75, 0.66, 0.48, 0.45), 6.0 if open_ else 4.0, 14.0)


func travel(row: int, col: int) -> void:
	if not run.enter(row, col):
		return
	save()
	sfx.play("tick")
	route()


func show_fight() -> void:
	_open("fight", str(run.r.fight.art), 0.12)
	var view := FightView.new(self)
	view.name = "fight"
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(view)
	if run.meta.runs == 1 and not run.r.has("helped"):
		run.r["helped"] = true
		save()
		show_help()


func fight_over(won: bool, type: String, enemy_hp: int) -> void:
	if won:
		sfx.play("win")
		run.win_fight(type, enemy_hp)
	else:
		sfx.play("lose")
		run.finish(false)
	save()
	route()


func show_reward() -> void:
	var data: Dictionary = run.r.pending
	_open("reward", Data.DISTRICTS[run.r.district].art[1], 0.72)
	header()
	UI.label(data.title, 38, page, UI.GOLD)
	if data.tokens > 0:
		UI.label("+%d żetonów  •  +%d doświadczenia" % [data.tokens, data.get("xp", 0)], 22, page)
	if not data.talismans.is_empty():
		UI.label("Wybierz talizman", 26, page)
		for id in data.talismans:
			var talisman: Dictionary = Data.TALISMANS[id]
			var row := UI.hbox(UI.card(page), 12)
			UI.picture("res://art/%s.png" % talisman.icon, row, Vector2(76, 76))
			var side := UI.vbox(row, 0)
			side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			UI.label(talisman.name, 22, side, UI.GOLD)
			UI.label(talisman.text, 18, side)
			var button := UI.button("Biorę", take_talisman.bind(id), row, 70)
			button.name = "talisman_" + id
			button.size_flags_horizontal = Control.SIZE_SHRINK_END
			button.custom_minimum_size = Vector2(130, 70)
	elif not data.items.is_empty():
		UI.label("Wybierz jeden łup", 26, page)
		for i in data.items.size():
			_item_offer(data.items[i], "Biorę", take.bind(i), "take%d" % i)
	UI.spacer(page)
	var row := UI.hbox(page, 10)
	UI.button("Ekwipunek", show_bag, row, 90).name = "bag"
	UI.button("Dalej" if data.items.is_empty() else "Pomiń (+8 żet.)", skip_reward, row, 90,
		data.talismans.is_empty()).name = "skip"


func take_talisman(id: String) -> void:
	run.add_talisman(id)
	run.r.pending.talismans = []
	sfx.play("coin")
	save()
	show_reward()


func _item_offer(item: Dictionary, verb: String, action: Callable, name_: String, enabled := true) -> void:
	var def: Dictionary = run.def(item)
	var tier: Dictionary = run.tier(item)
	var row := UI.hbox(UI.card(page), 12)
	var frame := Control.new()
	frame.custom_minimum_size = Vector2(100, 100)
	row.add_child(frame)
	UI.glow(frame, Rect2(0, 0, 100, 100), tier.color, 0.65)
	var icon := UI.picture(Data.icon_path(def.icon), frame)
	icon.size = Vector2(100, 100)
	var side := UI.vbox(row, 1)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.label(def.name, 22, side, tier.color.lightened(0.25))
	var text := BagView.describe(run, item)
	UI.label(text.trim_prefix(def.name).trim_prefix(":").strip_edges(), 16, side)
	if not item.aff.is_empty():
		var extra: Array = item.aff.keys().map(func(k): return "%s +%d" % [Run.STAT_NAMES[k], item.aff[k]])
		UI.label("Premie: " + ", ".join(extra), 16, side, UI.BLUE)
	var current := run.worn(def.slot)
	var better: bool = current.is_empty() or run.score(item) > run.score(current) + 0.5
	var verdict := "▲ lepsze" if better else ("▼ słabsze" if run.score(item) < run.score(current) - 0.5 else "podobne")
	UI.label("%s (%s)  •  %s" % [Data.SLOTS[def.slot], tier.name.to_lower(), verdict], 17, side, UI.GREEN if better else Color("c9a58a"))
	var button := UI.button(verb, action, row, 70, enabled)
	button.name = name_
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.custom_minimum_size = Vector2(120, 70)


## Po zdobyciu rzeczy: od razu pytamy, czy ją założyć.
func offer_wear(uid: int, after: Callable) -> void:
	var item := run.item_by_uid(uid)
	after.call()
	if item.is_empty() or item.on or run.score(item) <= run.score(run.worn(run.def(item).slot)) + 0.5:
		return
	confirm("%s (%s) jest lepsze niż to, co masz na sobie.\nZałożyć teraz?" % [run.def(item).name, run.tier(item).name.to_lower()], "Zakładam", func():
		run.equip(uid)
		sfx.play("place")
		save()
		after.call())


func take(index: int) -> void:
	var uid := run.take(index)
	sfx.play("coin")
	save()
	offer_wear(uid, show_reward)


func skip_reward() -> void:
	if not run.r.pending.items.is_empty():
		run.r.tokens += 8
	var was_boss: bool = run.r.pending.get("boss", false)
	run.leave_reward()
	save()
	if was_boss and run.r.pending.kind == "map":
		story(Data.DISTRICTS[run.r.district].intro + "\n\n" + run.r.note)
	else:
		route()


func show_event() -> void:
	var event: Dictionary = Data.EVENTS[run.r.pending.id]
	_open("event", event.art, 0.15)
	header()
	UI.spacer(page)
	var box := UI.card(page)
	UI.label(event.text, 26, box)
	for i in event.options.size():
		var option: Dictionary = event.options[i]
		UI.button(option.label, choose.bind(i), box, 80, run.option_enabled(option)).name = "option%d" % i


func choose(index: int) -> void:
	var art: String = Data.EVENTS[run.r.pending.id].art
	var result := run.choose(index)
	save()
	if run.r.pending.kind == "fight":
		show_fight()
		return
	_open("result", art, 0.35)
	header()
	UI.spacer(page)
	var box := UI.card(page)
	UI.label(result if result != "" else "Idziesz dalej.", 26, box)
	UI.button("Dalej", show_map, box, 90).name = "go"


func show_camp() -> void:
	_open("camp", "camp", 0.1)
	header()
	UI.label("Obóz", 40, page, UI.GOLD)
	UI.spacer(page)
	var box := UI.card(page)
	UI.label("Ogień, puszka i chrapiący Burek. Masz czas na jedną rzecz.", 24, box)
	UI.button("Odpocznij (+%d zdrowia)" % run.camp_heal(), rest, box, 90).name = "rest"
	UI.button("Ulepsz przedmiot", show_upgrade, box, 90).name = "upgrade"
	UI.button("Ekwipunek", show_bag, box, 70).name = "bag"


func rest() -> void:
	run.camp_rest()
	sfx.play("heal")
	save()
	show_map()


func show_upgrade() -> void:
	var box := window()
	UI.label("Co ulepszyć za darmo? (+1 poziom)", 28, box, UI.GOLD)
	var grid := GridContainer.new()
	grid.columns = 2
	box.add_child(grid)
	for item in run.worn_items():
		if not run.can_upgrade(item):
			continue
		var button := UI.button("%s +%d" % [run.def(item).name, item.up], upgrade.bind(item.uid), grid, 100)
		button.name = "up_%d" % item.uid
		button.icon = load(Data.icon_path(run.def(item).icon))
		button.expand_icon = true
		button.custom_minimum_size = Vector2(296, 100)
		button.add_theme_font_size_override("font_size", 18)
	UI.button("Wróć", close_overlay, box).name = "no"


func upgrade(uid: int) -> void:
	if run.camp_upgrade(uid):
		sfx.play("block")
		save()
		show_map()


func show_trader() -> void:
	var data: Dictionary = run.r.pending
	_open("trader", "city", 0.72)
	header()
	UI.label("Handlarz", 34, page, UI.GOLD)
	for i in data.items.size():
		var price := run.price(data.items[i])
		_item_offer(data.items[i], str(price), buy.bind(i), "buy%d" % i, run.r.tokens >= price)
	for id in data.talisman:
		var talisman: Dictionary = Data.TALISMANS[id]
		UI.button("Talizman: %s (%s)  •  70" % [talisman.name, talisman.text], buy_talisman, page, 90,
			run.r.tokens >= 70).name = "buy_talisman"
	var row := UI.hbox(page, 10)
	UI.button("Zupa +25 zdr.  •  18", service.bind("heal"), row, 90, run.r.tokens >= 18 and run.r.hp < run.r.max_hp).name = "heal"
	UI.button("Napraw ładunek  •  30", service.bind("cargo"), row, 90, run.r.tokens >= 30 and run.r.cargo_hp in [1, 2]).name = "repair"
	UI.spacer(page)
	var bottom := UI.hbox(page, 10)
	UI.button("Ekwipunek", show_bag, bottom, 90).name = "bag"
	UI.button("Idę dalej", leave_trader, bottom, 90).name = "go"


func leave_trader() -> void:
	run.r.pending = {"kind": "map"}
	save()
	show_map()


func buy_talisman() -> void:
	if run.buy_talisman():
		sfx.play("coin")
		save()
		show_trader()


func buy(index: int) -> void:
	var uid: int = run.meta.uid
	if run.buy_item(index):
		sfx.play("coin")
		save()
		offer_wear(uid, show_trader)


func service(kind: String) -> void:
	if run.buy_service(kind):
		sfx.play("heal")
		save()
		show_trader()


# ---------- ekwipunek ----------

func show_bag() -> void:
	equip_from_hub = false
	redraw_equip()


func redraw_equip() -> void:
	_open("equip", "yard", 0.62)
	page.modulate.a = 1.0
	var view := EquipView.new(self)
	view.name = "equip_view"
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(view)


func leave_equip() -> void:
	if equip_from_hub:
		show_hub()
	else:
		route()


## Wysuwane od dołu okno na cały ekran (wybór rzeczy).
func sheet() -> VBoxContainer:
	close_overlay()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay = dim
	# kontener dosunięty do dołu: wysokość panelu zawsze liczy się od nowa z zawartości
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_END
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.add_child(column)
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 8
	column.offset_right = -8
	column.offset_bottom = -8
	var panel := PanelContainer.new()
	column.add_child(panel)
	return UI.vbox(panel, 10)


# ---------- koniec kursu ----------

func show_end() -> void:
	var data: Dictionary = run.r.pending
	_open("end", "mill" if data.won else "camp", 0.3)
	UI.spacer(page)
	var box := UI.card(page)
	if data.won:
		UI.label("DORĘCZONE", 52, box, UI.GOLD)
		var ending := "Paczka przestaje tykać. Na papierze pojawia się Twoje imię." if data.sealed else "Złamana pieczęć wciąż dymi. Cokolwiek było w środku, pomogło Ci dojść. Teraz idzie za Tobą."
		UI.label(ending, 24, box)
		UI.label("Ładunek: %d/3, zapłata %d znaczków." % [data.cargo_hp, data.pay], 22, box)
		if data.unlocked:
			UI.label("Otwarta strefa %d. Mocniejsi wrogowie, lepsze łupy." % (data.zone + 1), 24, box, UI.GREEN)
		if data.letter >= 0:
			UI.label("Nowy list od mentorki (%d/%d). Przeczytasz go na poczcie." % [data.letter + 1, Data.LETTERS.size()], 21, box, UI.BLUE)
	else:
		UI.label("KURS PRZERWANY", 44, box, UI.RED)
		UI.label("Burek dowlókł Cię na pocztę. Sprzęt i doświadczenie zostają. Ulepsz je i spróbuj jeszcze raz.", 24, box)
	UI.label("+%d znaczków  •  +%d złomu  •  %d nowych rzeczy" % [data.stamps, data.scrap, data.found], 24, box, UI.GOLD)
	UI.button("Na pocztę", leave_end, box, 90).name = "hub"


func leave_end() -> void:
	run.r = {}
	save()
	show_hub()

## Ekrany poza walką: poczta, mapa kursu, łupy, zdarzenia, obóz, handlarz i plecak.
extends Control

var save_path := "user://save4.json"
var run := Run.new()
var screen := ""
var speed := 1.0
var sfx: Sfx
var background: TextureRect
var shade: ColorRect
var margin: MarginContainer
var page: VBoxContainer
var overlay: Control
var picked := -1  # przedmiot zaznaczony w plecaku

const NODE_LOOK := {"start": ["sign", "Start"], "fight": ["@strike", "Walka"], "elite": ["skull", "Elita"],
	"event": ["sign", "Zdarzenie"], "camp": ["campfire", "Obóz"], "trader": ["sack", "Handlarz"],
	"cache": ["crate", "Skrytka"], "boss": ["skull", "BOSS"]}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	run.load_from(save_path)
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
	return "Dotknij kości, potem przedmiotu w plecaku. Kość Burka (z łapą) daje mu rozkaz. Dotknij wroga, żeby w niego celować. Czerwone zapowiedzi to zagrożenia: zbierz osłonę, spłosz wroga (Warcz) albo zabij go wcześniej."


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
	_open("hub", "post", 0.25)
	UI.label("OSTATNI KURIER", 50, page, UI.GOLD)
	UI.label("Znaczki: %d   •   Doręczone kursy: %d" % [run.meta.stamps, run.meta.wins], 22, page)
	UI.spacer(page)
	if run.active() and run.r.pending.kind != "end":
		UI.button("Wróć na trasę (%s)" % Data.DISTRICTS[run.r.district].name, route, page, 110).name = "resume_run"
		UI.button("Porzuć kurs", func(): confirm("Na pewno porzucić ten kurs?", "Porzucam", give_up), page, 70).name = "abandon"
	else:
		var go := UI.button("Nowy kurs", show_contracts, page, 120)
		go.name = "new_run"
		go.add_theme_font_size_override("font_size", 36)
	var row := UI.hbox(page, 10)
	UI.button("Ulepszenia", show_unlocks, row, 90).name = "unlocks"
	UI.button("Listy (%d/%d)" % [run.meta.letters, Data.LETTERS.size()], show_letters, row, 90).name = "letters"
	var row2 := UI.hbox(page, 10)
	UI.button("Jak grać", show_help, row2, 76).name = "help"
	UI.button("Dźwięk: %s" % ("tak" if sfx.enabled else "nie"), func():
		toggle_sound()
		show_hub(), row2, 76).name = "sound"


func show_help() -> void:
	var box := window()
	UI.label("Jak grać", 34, box, UI.GOLD)
	UI.label("Zabierasz ładunek i idziesz przez trzy dzielnice. Zdrowie nie odnawia się samo, więc wybieraj drogę z głową. Śmierć kończy kurs, ale znaczki i listy zostają.", 22, box)
	UI.label(help_text(), 22, box)
	UI.label("Przedmioty zajmują miejsce. Niektóre wzmacniają sąsiadów. Tykającą paczkę możesz otworzyć tylko raz (kość 6).", 22, box)
	UI.button("Jasne", close_overlay, box).name = "resume"


func show_contracts() -> void:
	_open("contracts", "post", 0.7)
	UI.label("Wybierz zlecenie", 38, page, UI.GOLD)
	for id in Data.CONTRACTS:
		var contract: Dictionary = Data.CONTRACTS[id]
		var item: Dictionary = Data.ITEMS[contract.item]
		var column := UI.card(page, "paper")
		var row := UI.hbox(column, 14)
		UI.picture(Data.icon_path(item.icon), row, Vector2(150, 150))
		var side := UI.vbox(row, 4)
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for entry in [[contract.name, 28], [contract.text, 20], ["Zajmuje %d pól  •  zapłata %d znaczków" % [item.w * item.h, contract.pay], 18]]:
			var text := UI.label(entry[0], entry[1], side, UI.INK)
			text.add_theme_constant_override("outline_size", 0)
		UI.button("Biorę", start.bind(id), side, 70).name = "take_" + id
	UI.spacer(page)
	UI.button("Wróć", show_hub, page).name = "back"


func start(contract: String) -> void:
	run.start(contract)
	save()
	sfx.play("coin")
	story(Data.DISTRICTS[0].intro + "\n\nMentorka zostawiła Ci tykającą paczkę. Jest w plecaku. Nie otwieraj jej bez potrzeby.")


func story(text: String) -> void:
	_open("story", Data.DISTRICTS[run.r.district].art[0], 0.35)
	UI.spacer(page)
	var box := UI.card(page)
	UI.label(Data.DISTRICTS[run.r.district].name, 34, box, UI.GOLD)
	UI.label(text, 25, box)
	UI.button("Ruszam", show_map, box, 90).name = "go"


func show_unlocks() -> void:
	_open("unlocks", "post", 0.75)
	UI.label("Ulepszenia  •  znaczki: %d" % run.meta.stamps, 30, page, UI.GOLD)
	for id in Data.UNLOCKS:
		var unlock: Dictionary = Data.UNLOCKS[id]
		var row := UI.hbox(UI.card(page), 10)
		var side := UI.vbox(row, 0)
		side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UI.label(unlock.name, 23, side, UI.GOLD)
		UI.label(unlock.text, 17, side)
		var owned := run.has_unlock(id)
		var button := UI.button("Masz" if owned else str(unlock.cost), buy_unlock.bind(id), row, 66,
			not owned and run.meta.stamps >= unlock.cost)
		button.name = "unlock_" + id
		button.size_flags_horizontal = Control.SIZE_SHRINK_END
		button.custom_minimum_size = Vector2(130, 66)
	UI.spacer(page)
	UI.button("Wróć", show_hub, page).name = "back"


func buy_unlock(id: String) -> void:
	if run.buy_unlock(id):
		sfx.play("coin")
		save()
		show_unlocks()


func show_letters() -> void:
	_open("letters", "post", 0.75)
	UI.label("Listy mentorki", 36, page, UI.GOLD)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var list := UI.vbox(scroll, 10)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in Data.LETTERS.size():
		var box := UI.card(list, "paper")
		var text := UI.label(Data.LETTERS[i] if i < run.meta.letters else "List %d: jeszcze nie znaleziony." % (i + 1), 21, box, UI.INK)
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
	UI.button("Plecak", show_bag, row, 90).name = "bag"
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
		UI.label("+%d żetonów" % data.tokens, 22, page)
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
		for id in data.items:
			_item_offer(id, "Biorę", take.bind(id), "take_" + id)
	UI.spacer(page)
	var row := UI.hbox(page, 10)
	UI.button("Plecak", show_bag, row, 90).name = "bag"
	UI.button("Dalej" if data.items.is_empty() else "Pomiń (+8 żet.)", skip_reward, row, 90,
		data.talismans.is_empty()).name = "skip"


func take_talisman(id: String) -> void:
	run.add_talisman(id)
	run.r.pending.talismans = []
	sfx.play("coin")
	save()
	show_reward()


func _item_offer(id: String, verb: String, action: Callable, name_: String, enabled := true) -> void:
	var item: Dictionary = Data.ITEMS[id]
	var row := UI.hbox(UI.card(page), 12)
	UI.picture(Data.icon_path(item.icon), row, Vector2(100, 100))
	var side := UI.vbox(row, 2)
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var color: Color = [UI.PALE, UI.BLUE, Color("d98cff")][item.rarity]
	UI.label(item.name, 22, side, color)
	var text := BagView.describe(run, {"id": id, "x": -9, "y": -9, "up": 0, "uid": -1})
	UI.label(text.trim_prefix(item.name).trim_prefix(":").strip_edges(), 17, side)
	UI.label("Rozmiar %dx%d" % [item.w, item.h], 15, side, Color("a89f86"))
	var button := UI.button(verb, action, row, 70, enabled)
	button.name = name_
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	button.custom_minimum_size = Vector2(130, 70)


func take(id: String) -> void:
	if run.add_item(id):
		sfx.play("coin")
		run.r.pending.items = []
		save()
		show_reward()
	else:
		var box := window()
		UI.label("Nie ma miejsca na: %s (%dx%d).\nPrzełóż albo sprzedaj coś w plecaku i wybierz jeszcze raz." % [Data.ITEMS[id].name, Data.ITEMS[id].w, Data.ITEMS[id].h], 24, box)
		UI.button("Otwórz plecak", show_bag, box).name = "bag"
		UI.button("Wróć", close_overlay, box).name = "no"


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
	UI.button("Plecak", show_bag, box, 70).name = "bag"


func rest() -> void:
	run.camp_rest()
	sfx.play("heal")
	save()
	show_map()


func show_upgrade() -> void:
	var box := window()
	UI.label("Co ulepszyć? (+3 do działania)", 28, box, UI.GOLD)
	var grid := GridContainer.new()
	grid.columns = 2
	box.add_child(grid)
	for item in run.r.bag:
		if not run.can_upgrade(item):
			continue
		var button := UI.button(run.def(item).name + "+".repeat(int(item.up)), upgrade.bind(item.uid), grid, 100)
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
		var id: String = data.items[i]
		var price: int = Data.PRICES[Data.ITEMS[id].rarity]
		_item_offer(id, str(price), buy.bind(i), "buy%d" % i, run.r.tokens >= price)
	for id in data.talisman:
		var talisman: Dictionary = Data.TALISMANS[id]
		UI.button("Talizman: %s (%s)  •  70" % [talisman.name, talisman.text], buy_talisman, page, 90,
			run.r.tokens >= 70).name = "buy_talisman"
	var row := UI.hbox(page, 10)
	UI.button("Zupa +25 zdr.  •  18", service.bind("heal"), row, 90, run.r.tokens >= 18 and run.r.hp < run.r.max_hp).name = "heal"
	UI.button("Napraw ładunek  •  30", service.bind("cargo"), row, 90, run.r.tokens >= 30 and run.r.cargo_hp in [1, 2]).name = "repair"
	UI.spacer(page)
	var bottom := UI.hbox(page, 10)
	UI.button("Plecak / sprzedaj", show_bag, bottom, 90).name = "bag"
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
	if run.buy_item(index):
		sfx.play("coin")
		save()
		show_trader()
	else:
		var box := window()
		UI.label("Nie ma miejsca w plecaku. Przełóż albo sprzedaj coś.", 24, box)
		UI.button("Wróć", close_overlay, box).name = "no"


func service(kind: String) -> void:
	if run.buy_service(kind):
		sfx.play("heal")
		save()
		show_trader()


# ---------- plecak ----------

func show_bag() -> void:
	picked = -1
	_draw_bag()


func _draw_bag() -> void:
	_open("bag", "camp", 0.7)
	page.modulate.a = 1.0
	header()
	UI.label("Plecak", 34, page, UI.GOLD)
	UI.label("Dotknij przedmiotu, a potem pola, na które chcesz go przełożyć.", 19, page)
	var bag := BagView.new(run, 672, 600)
	bag.name = "grid"
	bag.item_tapped.connect(pick_item)
	bag.cell_tapped.connect(place_item)
	page.add_child(bag)
	var state := {}
	var values := {}
	for item in run.r.bag:
		values[item.uid] = BagView.short_value(run, item)
		if item.uid == picked:
			state[item.uid] = "picked"
	bag.refresh(state, values)
	var item := run.item_by_uid(picked)
	if not item.is_empty():
		var box := UI.card(page)
		UI.label(BagView.describe(run, item), 20, box)
		if not run.def(item).get("cargo", false):
			UI.button("Sprzedaj za %d" % run.sell_value(item), sell.bind(item.uid), box, 70).name = "sell"
	if not run.r.talismans.is_empty():
		var lines: Array = run.r.talismans.map(func(id): return "%s: %s" % [Data.TALISMANS[id].name, Data.TALISMANS[id].text])
		UI.label("\n".join(lines), 17, page, UI.BLUE)
	UI.spacer(page)
	UI.button("Gotowe", route, page, 90).name = "done"


func pick_item(uid: int) -> void:
	picked = -1 if picked == uid else uid
	sfx.play("click")
	_draw_bag()


func place_item(x: int, y: int) -> void:
	var item := run.item_by_uid(picked)
	if item.is_empty():
		return
	var def: Dictionary = run.def(item)
	# szukamy takiego ułożenia, w którym przedmiot przykrywa dotknięte pole
	for dx in def.w:
		for dy in def.h:
			if run.move_item(picked, x - dx, y - dy):
				sfx.play("place")
				picked = -1
				save()
				_draw_bag()
				return


func sell(uid: int) -> void:
	if run.sell(uid):
		sfx.play("coin")
		picked = -1
		save()
		_draw_bag()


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
	else:
		UI.label("KURS PRZERWANY", 44, box, UI.RED)
		UI.label("Burek dowlókł Cię na pocztę. Hieronim kręci głową: „Następnym razem inną drogą.”", 24, box)
	UI.label("+%d znaczków" % data.stamps, 30, box, UI.GOLD)
	UI.button("Na pocztę", leave_end, box, 90).name = "hub"


func leave_end() -> void:
	run.r = {}
	save()
	show_hub()

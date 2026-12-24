## Ekwipunek: kurier ze slotami dookoła, Burek w swoim panelu i okno wyboru z porównaniem.
class_name EquipView
extends VBoxContainer

const LEFT := ["hat", "jacket", "pants", "boots"]
const RIGHT := ["weapon", "amulet", "gadget"]
const DOG := ["collar", "vest"]

var main
var run: Run
var hero_area: Control
var dog_area: Control
var picker: Control
var slot := ""
var chosen := -1


func _init(main_) -> void:
	main = main_
	run = main.run
	add_theme_constant_override("separation", 10)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	var head := UI.card(self)
	UI.label("Ekwipunek  •  złom %d" % run.meta.scrap, 30, head, UI.GOLD)
	var hp := Control.new()
	hp.custom_minimum_size = Vector2(0, 30)
	head.add_child(hp)
	var max_hp: int = run.r.max_hp if run.active() and run.r.has("max_hp") else run.base_hp() + run.passive("hp")
	var now_hp: int = run.r.hp if run.active() and run.r.has("hp") else max_hp
	var fill := UI.bar(now_hp, max_hp, Color("7c9a4e"), hp, 30)
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var text := UI.label("Zdrowie %d/%d" % [now_hp, max_hp], 19, hp)
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	hero_area = Control.new()
	hero_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hero_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hero_area)

	var dog_panel := PanelContainer.new()
	dog_panel.custom_minimum_size = Vector2(0, 236)
	add_child(dog_panel)
	dog_area = Control.new()
	dog_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dog_panel.add_child(dog_area)

	var totals := UI.hbox(UI.card(self), 4)
	_total(totals, "strike", "Atak", _stat("weapon", "Atak"))
	_total(totals, "guard", "Osłona", _stat("jacket", "Osłona") + run.passive("turn_block"))
	_total(totals, "bandage", "Zdrowie", max_hp)
	var done := UI.button("Gotowe", main.leave_equip, self, 90)
	done.name = "done"

	hero_area.resized.connect(_hero)
	dog_area.resized.connect(_dog)
	_embers()


func _stat(where: String, key: String) -> int:
	var item := run.worn(where)
	return 0 if item.is_empty() else int(run.stats(item).get(key, 0))


func _total(row: Node, icon: String, name_: String, value: int) -> void:
	var box := UI.hbox(row, 6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	UI.picture("res://art/skills/%s.png" % icon, box, Vector2(62, 62))
	var column := UI.vbox(box, -4)
	UI.label(name_, 17, column, Color("a89f86"), false)
	UI.label(str(value), 30, column, UI.PALE, false)


func _clear(node: Control) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


func _hero() -> void:
	_clear(hero_area)
	var area := hero_area.size
	var side := minf(146.0, (area.y - 30.0) / 4.0)
	UI.glow(hero_area, Rect2(area.x * 0.12, -area.y * 0.1, area.x * 0.76, area.y * 1.15), Color("d6b26c"), 0.42)
	UI.glow(hero_area, Rect2(area.x * 0.22, area.y - 60, area.x * 0.56, 70), Color.BLACK, 0.85)
	var courier := UI.picture("res://art/courier.png", hero_area)
	courier.position = Vector2(side * 0.75, 0)
	courier.size = Vector2(area.x - side * 1.5, area.y - 6)
	var gap := (area.y - side * 4.0) / 3.0
	for i in LEFT.size():
		_slot(hero_area, LEFT[i], Vector2(4, i * (side + gap)), side)
	for i in RIGHT.size():
		_slot(hero_area, RIGHT[i], Vector2(area.x - side - 4, i * (side + gap)), side)


func _dog() -> void:
	_clear(dog_area)
	var area := dog_area.size
	UI.glow(dog_area, Rect2(0, -20, area.x * 0.55, area.y + 40), Color("d6b26c"), 0.35)
	UI.glow(dog_area, Rect2(area.x * 0.08, area.y - 42, area.x * 0.34, 46), Color.BLACK, 0.85)
	var dog := UI.picture("res://art/burek.png", dog_area)
	dog.position = Vector2(12, 0)
	dog.size = Vector2(area.x * 0.44, area.y)
	var title := UI.label("Burek", 34, dog_area, UI.GOLD, false)
	title.position = Vector2(area.x * 0.48, 0)
	title.size = Vector2(area.x * 0.52, 44)
	var side := minf(146.0, area.y - 52.0)
	for i in DOG.size():
		_slot(dog_area, DOG[i], Vector2(area.x - (DOG.size() - i) * (side + 10), area.y - side), side)


## Kwadratowe pole z ikoną, ramką w kolorze rzadkości i znakiem „masz coś lepszego”.
func _box(parent: Node, item: Dictionary, at: Vector2, side: float, edge_color = null, edge := 3) -> Button:
	var box := Button.new()
	box.focus_mode = Control.FOCUS_NONE
	box.position = at
	box.size = Vector2(side, side)
	for state in ["normal", "hover", "pressed", "disabled"]:
		box.add_theme_stylebox_override(state, UI.frame("slot", 18, 0))
	parent.add_child(box)
	var color := Color("4d3b29")
	if not item.is_empty():
		var def: Dictionary = run.def(item)
		color = run.tier(item).color
		UI.glow(box, Rect2(Vector2.ONE * side * 0.08, Vector2.ONE * side * 0.84), color, 0.5)
		var icon := UI.picture(Data.icon_path(def.icon), box)
		icon.position = Vector2(side * 0.13, side * 0.08)
		icon.size = Vector2(side * 0.74, side * 0.68)
	var frame := Panel.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_theme_stylebox_override("panel", UI.flat(Color.TRANSPARENT, edge_color if edge_color != null else color, edge, 10))
	frame.position = Vector2(3, 3)
	frame.size = box.size - Vector2(6, 6)
	box.add_child(frame)
	return box


func _slot(parent: Node, id: String, at: Vector2, side: float) -> void:
	var item := run.worn(id)
	var box := _box(parent, item, at, side)
	box.name = "slot_" + id
	box.pressed.connect(open.bind(id), CONNECT_DEFERRED)
	var caption := UI.label(Data.SLOTS[id], 18, box, UI.PALE, false)
	caption.position = Vector2(0, side - 32)
	caption.size = Vector2(side, 24)
	if run.has_better(id):
		var badge := Panel.new()
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_theme_stylebox_override("panel", UI.flat(Color("4e8034"), Color("10140a"), 3, 20))
		badge.position = Vector2(side - 28, -8)
		badge.size = Vector2(38, 38)
		box.add_child(badge)
		var mark := UI.label("!", 24, badge, Color("f0fadc"), false)
		mark.size = badge.size
		mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _embers() -> void:
	var embers := CPUParticles2D.new()
	embers.amount = 36
	embers.lifetime = 6.0
	embers.preprocess = 6.0
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(240, 260)
	embers.position = Vector2(342, 520)
	embers.direction = Vector2.UP
	embers.spread = 25.0
	embers.gravity = Vector2(0, -6)
	embers.initial_velocity_min = 8.0
	embers.initial_velocity_max = 26.0
	embers.scale_amount_min = 2.0
	embers.scale_amount_max = 4.5
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.72, 0.3, 0.0))
	fade.add_point(0.3, Color(1.0, 0.72, 0.3, 0.8))
	fade.set_color(fade.get_point_count() - 1, Color(1.0, 0.45, 0.2, 0.0))
	embers.color_ramp = fade
	embers.top_level = false
	var holder := Node.new()
	add_child(holder)
	holder.add_child(embers)


# ---------- wybór i porównanie ----------

func open(id: String) -> void:
	slot = id
	var rest := run.spare(id)
	rest.sort_custom(func(a, b): return run.score(a) > run.score(b))
	chosen = -1 if rest.is_empty() else rest[0].uid
	main.sfx.play("click")
	_picker()


func pick(uid: int) -> void:
	chosen = uid
	main.sfx.play("click")
	_picker()


func equip() -> void:
	if not run.equip(chosen):
		return
	main.sfx.play("place")
	main.save()
	main.redraw_equip()


func salvage() -> void:
	if not run.salvage(chosen):
		return
	main.sfx.play("coin")
	_after_change()


func salvage_all() -> void:
	if run.salvage_worse() == 0:
		return
	main.sfx.play("coin")
	_after_change()


func improve(uid: int) -> void:
	if not run.improve(uid):
		return
	main.sfx.play("block")
	main.save()
	_picker()


func _after_change() -> void:
	main.save()
	var rest := run.spare(slot)
	rest.sort_custom(func(a, b): return run.score(a) > run.score(b))
	chosen = -1 if rest.is_empty() else rest[0].uid
	_picker()


func _upgrade_button(row: Node, item: Dictionary, name_: String, label: String) -> void:
	if run.def(item).get("cargo", false):
		return
	var full := not run.can_upgrade(item)
	var text := "%s: maks." % label if full else "%s (%d złomu)" % [label, run.upgrade_cost(item)]
	var button := UI.button(text, improve.bind(item.uid), row, 70, not full and run.meta.scrap >= run.upgrade_cost(item))
	button.name = name_
	button.add_theme_font_size_override("font_size", 18)


func close() -> void:
	main.redraw_equip()


func _picker() -> void:
	var box: VBoxContainer = main.sheet()
	UI.label("%s" % Data.SLOTS[slot], 36, box, UI.GOLD)
	var current := run.worn(slot)
	var other := run.item_by_uid(chosen)
	var cards := UI.hbox(box, 16)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	_card(cards, current, "Na sobie", Color("a89f86"))
	if not other.is_empty():
		_card(cards, other, "W torbie", UI.GOLD)
	_compare(box, current, other)

	var rest := run.spare(slot)
	var tools := UI.hbox(box, 10)
	if not current.is_empty():
		_upgrade_button(tools, current, "up_worn", "Ulepsz noszone")
	if not other.is_empty():
		_upgrade_button(tools, other, "up_new", "Ulepsz nowe")
	if rest.is_empty():
		if slot != "package":
			UI.label("Nic więcej do tego miejsca. Szukaj po walkach, w skrytkach i u handlarzy.", 20, box, Color("a89f86"))
	else:
		rest.sort_custom(func(a, b): return run.score(a) > run.score(b))
		var scroll := ScrollContainer.new()
		scroll.custom_minimum_size = Vector2(0, 124)
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		box.add_child(scroll)
		var strip := UI.hbox(scroll, 12)
		for item in rest:
			var holder := Control.new()
			holder.custom_minimum_size = Vector2(116, 116)
			strip.add_child(holder)
			var button := _box(holder, item, Vector2.ZERO, 116, Color("ffd35a") if item.uid == chosen else null,
				6 if item.uid == chosen else 3)
			button.name = "pick%d" % item.uid
			button.pressed.connect(pick.bind(item.uid), CONNECT_DEFERRED)
			var better: bool = current.is_empty() or run.score(item) > run.score(current) + 0.5
			var arrow := UI.label("▲" if better else "▼", 24, button, UI.GREEN if better else UI.RED, false)
			arrow.position = Vector2(84, 6)

	if not other.is_empty():
		var row := UI.hbox(box, 10)
		var wear := UI.button("Załóż", equip, row, 90)
		wear.name = "equip"
		wear.size_flags_stretch_ratio = 2.0
		var sale := UI.button("Na złom +%d" % run.salvage_value(other), salvage, row, 90)
		sale.name = "salvage"
	if not rest.is_empty():
		UI.button("Rozbierz wszystkie słabsze", salvage_all, box, 66).name = "salvage_all"
	var back := UI.button("Zamknij", close, box, 76)
	back.name = "close"


func _card(row: Node, item: Dictionary, tag: String, color: Color) -> void:
	var column := UI.vbox(row, 2)
	UI.label(tag, 19, column, color, false)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(230, 230)
	column.add_child(holder)
	_box(holder, item, Vector2(20, 0), 210)
	var name_ := "nic"
	if not item.is_empty():
		name_ = run.def(item).name + (" +%d" % item.up if int(item.up) > 0 else "")
	var label := UI.label(name_, 21, column, UI.PALE)
	label.custom_minimum_size = Vector2(250, 0)
	if not item.is_empty():
		var tier: Dictionary = run.tier(item)
		var grade := UI.label(tier.name, 19, column, tier.color.lightened(0.2))
		grade.custom_minimum_size = Vector2(250, 0)


## Tabelka na papierze: masz / cecha / nowe, zielone lepsze, czerwone gorsze.
func _compare(parent: Node, current: Dictionary, other: Dictionary) -> void:
	var mine := {} if current.is_empty() else run.stats(current)
	var theirs := {} if other.is_empty() else run.stats(other)
	var keys: Array = mine.keys()
	for key in theirs:
		if not key in keys:
			keys.append(key)
	var sheet := UI.card(parent, "paper")
	sheet.add_theme_constant_override("separation", 2)
	for key in keys:
		var a := int(mine.get(key, 0))
		var b := int(theirs.get(key, 0))
		if other.is_empty():
			_line(sheet, "", key, str(a), UI.INK)
		else:
			var color := UI.INK
			var mark := ""
			if b > a:
				color = Color("2f6e1c")
				mark = " ▲"
			elif b < a:
				color = Color("a12a1c")
				mark = " ▼"
			_line(sheet, str(a), key, str(b) + mark, color)
	for pair in [[current, "Na sobie"], [other, "Nowe"]]:
		var item: Dictionary = pair[0]
		if item.is_empty() or not run.def(item).has("fx"):
			continue
		var note: String = BagView.describe(run, item)
		if other.is_empty() or pair[1] == "Nowe":
			var label := UI.label(note, 18, sheet, UI.INK)
			label.add_theme_constant_override("outline_size", 0)
		else:
			var old := UI.label(note, 18, sheet, Color("6b5638"))
			old.add_theme_constant_override("outline_size", 0)


func _line(parent: Node, left: String, name_: String, right: String, color: Color) -> void:
	var row := UI.hbox(parent, 4)
	var cells := [[left, 110, UI.INK, 26], [name_, 0, UI.INK, 21], [right, 110, color, 28]]
	for entry in cells:
		var label := UI.label(entry[0], entry[3], row, entry[2], false)
		label.add_theme_constant_override("outline_size", 0)
		label.custom_minimum_size = Vector2(entry[1], 0)
		if entry[1] == 0:
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL

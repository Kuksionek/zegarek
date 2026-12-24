## Plecak w kratkę. Używany w walce i przy porządkowaniu.
class_name BagView
extends Control

signal item_tapped(uid: int)
signal cell_tapped(x: int, y: int)

var run: Run
var cell := Vector2(100, 100)


func _init(run_: Run, width: float, height: float) -> void:
	run = run_
	var w: int = run.r.bag_w
	var h: int = run.r.bag_h
	cell = Vector2(floorf(width / w), floorf(height / h))
	cell.x = minf(cell.x, cell.y * 1.35)
	custom_minimum_size = Vector2(cell.x * w, cell.y * h)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER


## state: {uid: "ready" | "off" | "locked" | "threat" | "picked"}; values: {uid: tekst}
func refresh(state := {}, values := {}) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	for y in run.r.bag_h:
		for x in run.r.bag_w:
			if run.item_at(x, y).is_empty():
				var slot := _box(Vector2(x, y), Vector2.ONE, UI.flat(Color(0.05, 0.045, 0.035, 0.85), Color("4d3b29"), 2, 8))
				slot.name = "cell%d_%d" % [x, y]
				slot.pressed.connect(cell_tapped.emit.bind(x, y), CONNECT_DEFERRED)
	for item in run.r.bag:
		_item(item, state.get(item.uid, ""), values.get(item.uid, ""))


func _box(at: Vector2, span: Vector2, style: StyleBox) -> Button:
	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.position = at * cell + Vector2(3, 3)
	button.size = span * cell - Vector2(6, 6)
	for name_ in ["normal", "hover", "pressed", "disabled"]:
		button.add_theme_stylebox_override(name_, style)
	add_child(button)
	return button


func _item(item: Dictionary, state: String, value: String) -> void:
	var def: Dictionary = run.def(item)
	var border := Color("8a6a42")
	var fill := Color(0.16, 0.13, 0.09, 0.96)
	if def.get("cargo", false):
		fill = Color(0.19, 0.17, 0.08, 0.96)
		border = Color("b89b45")
	var width := 3
	match state:
		"ready":
			border = Color("ffd35a")
			fill = fill.lightened(0.12)
			width = 5
		"picked":
			border = Color("8fe06a")
			width = 6
		"locked", "threat":
			border = Color("e0503c")
			width = 5
	var box := _box(Vector2(item.x, item.y), Vector2(def.w, def.h), UI.flat(fill, border, width, 10))
	box.name = "item%d" % item.uid
	box.pressed.connect(item_tapped.emit.bind(item.uid), CONNECT_DEFERRED)
	var icon := UI.picture(Data.icon_path(def.icon), box)
	icon.position = Vector2(6, 6)
	icon.size = box.size - Vector2(12, 18)
	if state in ["off", "locked"]:
		icon.modulate = Color(0.4, 0.4, 0.4, 0.8)
	if def.req != "":
		var req := UI.label(Data.REQ_TEXT[def.req], 15, box, UI.PALE, false)
		req.position = Vector2(6, 1)
	if value != "":
		var text := UI.label(value, 16, box, UI.GOLD, false)
		text.position = Vector2(0, box.size.y - 26)
		text.size = Vector2(box.size.x, 24)
	if int(item.up) > 0:
		var plus := UI.label("+".repeat(int(item.up)), 24, box, UI.GREEN, false)
		plus.position = Vector2(box.size.x - 16 * int(item.up) - 8, 0)
	if state == "locked":
		var cross := UI.label("CHWYT", 20, box, UI.RED, false)
		cross.position = Vector2(0, box.size.y / 2.0 - 16)
		cross.size = Vector2(box.size.x, 28)


## Opis przedmiotu dla gracza.
static func describe(run_: Run, item: Dictionary) -> String:
	var def: Dictionary = run_.def(item)
	if def.has("text"):
		return "%s: %s" % [def.name, def.text]
	var parts: Array = []
	var extra := run_.bonus(item)
	for effect in def.fx:
		var formula := ""
		if effect[1] > 0:
			formula = ("kość" if effect[1] == 1 else "%dx kość" % effect[1])
		var add: int = effect[2] + (extra if effect[0] in ["dmg", "aoe", "block", "heal", "bleed"] else 0)
		if add > 0:
			formula += ("+" if formula != "" else "") + str(add)
		match effect[0]:
			"dmg":
				parts.append("obrażenia " + formula)
			"aoe":
				parts.append("wszystkim " + formula)
			"block":
				parts.append("osłona " + formula)
			"heal":
				parts.append("leczy " + formula)
			"bleed":
				parts.append("krwawienie " + formula)
			"thorns":
				parts.append("kolce " + formula)
			"plus":
				parts.append("kość wraca o %d większa" % effect[2])
			"split":
				parts.append("dzieli kość na dwie")
			"flip":
				parts.append("odwraca kość (1-6, 2-5, 3-4)")
			"newdie":
				parts.append("daje nową kość: stara+%d" % effect[2])
			"reroll":
				parts.append("+1 przerzut")
			"dogdie":
				parts.append("daje Burkowi taką samą kość")
	var limit := ""
	if def.has("per_fight"):
		limit = " (%d na walkę)" % def.per_fight
	elif def.has("uses"):
		limit = " (%d na turę)" % def.uses
	if def.get("consume", false):
		limit = " (jednorazowy)"
	return "%s [%s]: %s%s" % [def.name, Data.REQ_TEXT[def.req], ", ".join(parts), limit]


## Krótki napis na polu.
static func short_value(run_: Run, item: Dictionary) -> String:
	var def: Dictionary = run_.def(item)
	if not def.has("fx") or item.id == "paczka":
		return ""
	var effect: Array = def.fx[0]
	var names := {"dmg": "atak", "aoe": "obszar", "block": "osłona", "heal": "leki", "bleed": "krew",
		"plus": "kość+", "split": "podział", "flip": "odwróć", "newdie": "kość", "dogdie": "Burek"}
	var text: String = names.get(effect[0], "")
	if effect[0] in ["dmg", "aoe", "block", "heal", "bleed"]:
		var add: int = effect[2] + run_.bonus(item)
		var dice := "k" if effect[1] == 1 else ("%dk" % effect[1] if effect[1] > 1 else "")
		text += " " + dice + ("+" if dice != "" and add > 0 else "") + (str(add) if add > 0 else "")
	return text

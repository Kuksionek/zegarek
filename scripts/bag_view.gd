## Karty założonych rzeczy, na które w walce kładzie się kości.
class_name BagView
extends Control

signal item_tapped(uid: int)

const COLUMNS := 3

var run: Run
var cell := Vector2(224, 220)


func _init(run_: Run, width: float, height: float) -> void:
	run = run_
	cell = Vector2(floorf(width / COLUMNS), floorf(height / 2.0))
	custom_minimum_size = Vector2(cell.x * COLUMNS, cell.y * 2)
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func usable() -> Array:
	var list: Array = []
	for slot in ["weapon", "jacket", "boots", "gadget", "package", "hat", "pants", "amulet"]:
		var item := run.worn(slot)
		if not item.is_empty() and run.def(item).req != "":
			list.append(item)
	return list


## state: {uid: "ready" | "off" | "locked" | "threat"}; values: {uid: tekst}
func refresh(state := {}, values := {}) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var list := usable()
	for i in list.size():
		var item: Dictionary = list[i]
		_card(item, Vector2(i % COLUMNS, i / COLUMNS), state.get(item.uid, ""), values.get(item.uid, ""))


func _card(item: Dictionary, at: Vector2, state: String, value: String) -> void:
	var def: Dictionary = run.def(item)
	var box := Button.new()
	box.name = "item%d" % item.uid
	box.focus_mode = Control.FOCUS_NONE
	box.position = at * cell + Vector2(4, 4)
	box.size = cell - Vector2(8, 8)
	for name_ in ["normal", "hover", "pressed", "disabled"]:
		box.add_theme_stylebox_override(name_, UI.frame("slot", 18, 0))
	box.pressed.connect(item_tapped.emit.bind(item.uid), CONNECT_DEFERRED)
	add_child(box)
	UI.glow(box, Rect2(box.size * 0.1, box.size * 0.8), UI.RARITY[def.rarity], 0.45)
	var icon := UI.picture(Data.icon_path(def.icon), box)
	icon.position = Vector2(18, 34)
	icon.size = box.size - Vector2(36, 72)
	if state in ["off", "locked"]:
		icon.modulate = Color(0.4, 0.4, 0.4, 0.8)
	var border: Color = UI.RARITY[def.rarity]
	var width := 3
	if state == "ready":
		border = Color("ffd35a")
		width = 7
	elif state in ["locked", "threat"]:
		border = Color("e0503c")
		width = 6
	var edge := Panel.new()
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.add_theme_stylebox_override("panel", UI.flat(Color.TRANSPARENT, border, width, 10))
	edge.position = Vector2(3, 3)
	edge.size = box.size - Vector2(6, 6)
	box.add_child(edge)
	var req := UI.label("kość " + Data.REQ_TEXT[def.req], 17, box, UI.PALE, false)
	req.position = Vector2(0, 8)
	req.size = Vector2(box.size.x, 24)
	var text := UI.label(value if value != "" else def.name, 20, box, UI.GOLD, false)
	text.position = Vector2(0, box.size.y - 36)
	text.size = Vector2(box.size.x, 28)
	if int(item.up) > 0:
		var plus := UI.label("+".repeat(int(item.up)), 26, box, UI.GREEN, false)
		plus.position = Vector2(box.size.x - 18 * int(item.up) - 12, 26)
	if state == "locked":
		var cross := UI.label("CHWYT", 30, box, UI.RED, false)
		cross.position = Vector2(0, box.size.y / 2.0 - 20)
		cross.size = Vector2(box.size.x, 40)


## Opis przedmiotu dla gracza.
static func describe(run_: Run, item: Dictionary) -> String:
	var def: Dictionary = run_.def(item)
	if def.has("text"):
		return "%s: %s" % [def.name, def.text]
	if not def.has("fx"):
		var lines: Array = []
		var own := run_.stats(item)
		for key in own:
			lines.append("%s +%d" % [key, own[key]])
		return "%s: %s" % [def.name, ", ".join(lines)]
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

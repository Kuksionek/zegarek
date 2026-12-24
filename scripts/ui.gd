## Wspólne klocki interfejsu: ramy, napisy, przyciski, paski.
class_name UI
extends RefCounted

const GOLD := Color("d9b45a")
const PALE := Color("efe2c0")
const RED := Color("e0705c")
const GREEN := Color("9ccf6a")
const BLUE := Color("8fc3e0")
const INK := Color("2b2014")
const RARITY := [Color("8a8a78"), Color("84a45a"), Color("e0ac4a")]


## Ramka z tekstury: rogi zostają, środek się rozciąga.
static func frame(name_: String, edge: int, padding: int) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = load("res://art/ui/%s.png" % name_)
	box.set_texture_margin_all(edge)
	box.set_content_margin_all(padding)
	return box


static func flat(color: Color, border := Color.TRANSPARENT, width := 0, radius := 8) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(radius)
	return box


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = load("res://art/ui/font.ttf")
	t.default_font_size = 24
	var styles := {"normal": "button", "hover": "button", "pressed": "button_down", "disabled": "button_off"}
	for state in styles:
		t.set_stylebox(state, "Button", frame(styles[state], 14, 10))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Color("f4e6c2"))
	t.set_color("font_hover_color", "Button", Color("f4e6c2"))
	t.set_color("font_pressed_color", "Button", Color("ffd978"))
	t.set_color("font_disabled_color", "Button", Color("8d887a"))
	t.set_color("font_outline_color", "Button", Color.BLACK)
	t.set_constant("outline_size", "Button", 6)
	t.set_color("font_color", "Label", PALE)
	t.set_color("font_outline_color", "Label", Color.BLACK)
	t.set_constant("outline_size", "Label", 6)
	t.set_stylebox("panel", "PanelContainer", frame("panel", 20, 18))
	return t


static func label(text: String, size_ := 24, parent: Node = null, color := PALE, wrap := true) -> Label:
	var node := Label.new()
	node.text = text
	if wrap:
		node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.add_theme_font_size_override("font_size", size_)
	node.add_theme_color_override("font_color", color)
	if parent:
		parent.add_child(node)
	return node


static func button(text: String, action: Callable, parent: Node = null, height := 80, enabled := true) -> Button:
	var node := Button.new()
	node.text = text
	node.disabled = not enabled
	node.focus_mode = Control.FOCUS_NONE
	node.custom_minimum_size = Vector2(0, height)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# odroczone: akcja często usuwa przycisk, który ją wywołał
	node.pressed.connect(action, CONNECT_DEFERRED)
	if parent:
		parent.add_child(node)
	return node


static func picture(path: String, parent: Node = null, min_size := Vector2.ZERO) -> TextureRect:
	var node := TextureRect.new()
	node.texture = load(path)
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	node.custom_minimum_size = min_size
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent:
		parent.add_child(node)
	return node


static func art(name_: String) -> String:
	for ext in ["png", "jpg"]:
		var path := "res://art/%s.%s" % [name_, ext]
		if ResourceLoader.exists(path):
			return path
	return "res://art/icon.png"


static func bar(value: float, maximum: float, color: Color, parent: Node, height := 26) -> ProgressBar:
	var node := ProgressBar.new()
	node.max_value = maximum
	node.value = value
	node.show_percentage = false
	node.custom_minimum_size = Vector2(0, height)
	node.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_theme_stylebox_override("background", flat(Color(0.04, 0.03, 0.02, 0.92), Color("5a4430"), 2, 6))
	var fill := flat(color, color.lightened(0.45), 0, 5)
	fill.border_width_top = 4
	fill.set_expand_margin_all(-2)
	node.add_theme_stylebox_override("fill", fill)
	parent.add_child(node)
	return node


static func hbox(parent: Node, gap := 10) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(row)
	return row


static func vbox(parent: Node, gap := 10) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", gap)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(column)
	return column


static func card(parent: Node, style := "panel") -> VBoxContainer:
	var panel := PanelContainer.new()
	if style == "paper":
		panel.add_theme_stylebox_override("panel", frame("paper", 18, 18))
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(panel)
	return vbox(panel, 8)


static func spacer(parent: Node) -> Control:
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(space)
	return space


## Miękka plama światła (albo cienia) pod postacią i przedmiotami.
static func glow(parent: Node, rect: Rect2, color: Color, alpha := 0.5) -> TextureRect:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(color, alpha))
	gradient.set_color(1, Color(color, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 128
	texture.height = 128
	var node := TextureRect.new()
	node.texture = texture
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.position = rect.position
	node.size = rect.size
	parent.add_child(node)
	return node

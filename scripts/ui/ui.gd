class_name UI
## Shared look: colours, fonts and small builders for menus.

const INK := Color("0e1b22")
const PANEL := Color("13262e")
const CARD := Color("1b343e")
const LINE := Color("35525c")
const TEXT := Color("f6ecd6")
const DIM := Color("a9b8b6")
const GOLD := Color("ffb43a")
const GOOD := Color("8df59a")
const BAD := Color("ff6b5e")
const BLUE := Color("7fe9ff")

static var display: Font
static var body: Font
static var heavy: Font
static var theme: Theme


static func setup() -> void:
	display = load("res://assets/fonts/Almendra-Bold.ttf")
	body = load("res://assets/fonts/AlegreyaSans-Bold.ttf")
	heavy = load("res://assets/fonts/AlegreyaSans-ExtraBold.ttf")
	# Lining figures, so numbers sit level in counters and prices.
	var tag := TextServerManager.get_primary_interface().name_to_tag("lnum")
	var fonts := []
	for f in [display, body, heavy]:
		var v := FontVariation.new()
		v.base_font = f
		v.opentype_features = {tag: 1}
		fonts.append(v)
	display = fonts[0]
	body = fonts[1]
	heavy = fonts[2]
	theme = Theme.new()
	theme.default_font = body
	theme.default_font_size = 22
	theme.set_color("font_color", "Label", TEXT)
	for s in [["normal", CARD, LINE], ["hover", CARD.lightened(0.06), LINE.lightened(0.2)], ["pressed", CARD.darkened(0.2), GOLD], ["disabled", CARD.darkened(0.25), CARD]]:
		theme.set_stylebox(s[0], "Button", box(s[1], s[2], 10, 2, 16, 10))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_color("font_color", "Button", TEXT)
	theme.set_color("font_hover_color", "Button", TEXT)
	theme.set_color("font_pressed_color", "Button", GOLD)
	theme.set_color("font_disabled_color", "Button", Color("6f8488"))
	theme.set_font("font", "Button", heavy)
	theme.set_font_size("font_size", "Button", 23)
	theme.set_stylebox("panel", "PanelContainer", box(CARD, LINE, 12, 0, 16, 12))
	theme.set_constant("separation", "VBoxContainer", 10)
	theme.set_constant("separation", "HBoxContainer", 12)
	theme.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	var g := box(LINE, LINE, 4, 0, 3, 3)
	for k in ["grabber", "grabber_highlight", "grabber_pressed"]:
		theme.set_stylebox(k, "VScrollBar", g)


static func box(bg: Color, border: Color, r := 10, w := 2, px := 14, py := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(w)
	s.set_corner_radius_all(r)
	s.content_margin_left = px
	s.content_margin_right = px
	s.content_margin_top = py
	s.content_margin_bottom = py
	return s


static func label(t: String, size := 22, col := TEXT, f: Font = null, wrap := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if f:
		l.add_theme_font_override("font", f)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func button(t: String, f: Callable, primary := false, minw := 0.0) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(minw, 54)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.focus_mode = Control.FOCUS_NONE
	if primary:
		b.add_theme_stylebox_override("normal", box(GOLD, GOLD, 10, 0, 20, 10))
		b.add_theme_stylebox_override("hover", box(GOLD.lightened(0.15), GOLD, 10, 0, 20, 10))
		b.add_theme_stylebox_override("pressed", box(GOLD.darkened(0.2), GOLD, 10, 0, 20, 10))
		for c in ["font_color", "font_hover_color", "font_pressed_color"]:
			b.add_theme_color_override(c, INK)
	b.pressed.connect(func():
		Sfx.play("click")
		f.call())
	return b


static func card(bg := CARD, border := LINE, w := 0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(bg, border, 12, w, 16, 12))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p


static func vbox(sep := 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_PASS
	return v


static func hbox(sep := 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_PASS
	return h


static func scroll(child: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(child)
	return s


static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Draws a sigil inside a circle of radius r.
static func sigil(ci: CanvasItem, id: String, c: Vector2, r: float, col: Color, w := 3.0) -> void:
	var pts := PackedVector2Array()
	for p in Recognizer.shape(id):
		pts.append(c + p * r)
	ci.draw_polyline(pts, col, w, true)


static func relic(ci: CanvasItem, id: String, c: Vector2, r: float) -> void:
	var d: Dictionary = DB.RELICS[id]
	var n: int = d.n
	var pts := PackedVector2Array()
	var inner := PackedVector2Array()
	for i in n * 2:
		var a := i * PI / n - PI / 2
		var k := 1.0 if i % 2 == 0 else (0.62 if n > 4 else 0.74)
		pts.append(c + Vector2(cos(a), sin(a)) * r * k)
		inner.append(c + Vector2(cos(a), sin(a)) * r * k * 0.55)
	ci.draw_colored_polygon(pts, d.col.darkened(0.35))
	ci.draw_colored_polygon(inner, d.col)
	pts.append(pts[0])
	ci.draw_polyline(pts, d.col.lightened(0.3), 2.0, true)

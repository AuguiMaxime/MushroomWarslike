class_name UiTheme
extends RefCounted
## Shared futuristic look for every menu and the in-game HUD: chamfered holographic
## panels and buttons (HoloStyle), animated buttons (HoloButton) and helpers.

const ACCENT := Color(0.15, 0.90, 1.00)
const ACCENT_2 := Color(0.62, 0.38, 1.00)
const WARN := Color(1.00, 0.72, 0.22)
const DANGER := Color(1.00, 0.35, 0.45)
const BG := Color(0.01, 0.015, 0.04)
const TEXT := Color(0.90, 0.97, 1.00)
const TEXT_DIM := Color(0.70, 0.82, 0.92, 0.75)


## Chamfered "hologram" box: gradient glass fill, glowing edge, corner brackets, an
## optional scan line and a light sweep. Animated parts read the clock, so the owner
## redraws every frame (HoloButton and HoloPanel do).
class HoloStyle extends StyleBox:
	var fill_top := Color(0.05, 0.10, 0.20, 0.88)
	var fill_bottom := Color(0.02, 0.04, 0.10, 0.92)
	var border := Color(ACCENT, 0.75)
	var border_width := 2.0
	var glow := Color(ACCENT, 0.16)
	var glow_size := 8.0
	var cut := 14.0
	var brackets := true
	var bracket_color := ACCENT
	var scan := false
	var sweep := false
	var grid := false

	func _get_minimum_size() -> Vector2:
		return Vector2(cut * 2.0, cut * 2.0)

	func shape(r: Rect2) -> PackedVector2Array:
		var c := minf(cut, minf(r.size.x, r.size.y) * 0.45)
		var a := r.position
		var b := r.end
		return PackedVector2Array([
			Vector2(a.x + c, a.y), Vector2(b.x, a.y), Vector2(b.x, b.y - c),
			Vector2(b.x - c, b.y), Vector2(a.x, b.y), Vector2(a.x, a.y + c),
		])

	func _draw(ci: RID, r: Rect2) -> void:
		var rs := RenderingServer
		var pts := shape(r)
		var closed := pts.duplicate()
		closed.append(pts[0])
		var t := Time.get_ticks_msec() / 1000.0
		# Outer glow: a few widening, fading outlines.
		if glow.a > 0.0 and glow_size > 0.0:
			for i in 3:
				var w := glow_size * (1.0 + i) / 1.5
				rs.canvas_item_add_polyline(ci, closed, PackedColorArray([Color(glow, glow.a * (0.9 - i * 0.28))]), w, true)
		# Glass fill, lighter at the top.
		var cols := PackedColorArray()
		for p in pts:
			cols.append(fill_top.lerp(fill_bottom, clampf((p.y - r.position.y) / maxf(1.0, r.size.y), 0.0, 1.0)))
		rs.canvas_item_add_polygon(ci, pts, cols)
		var inner := r.grow(-3.0)
		if grid:
			var step := 22.0
			var gc := Color(border, 0.05)
			var x := inner.position.x + fmod(t * 6.0, step)
			while x < inner.end.x:
				rs.canvas_item_add_line(ci, Vector2(x, inner.position.y + cut), Vector2(x, inner.end.y - cut), gc, 1.0)
				x += step
		if scan and inner.size.y > 20.0:
			var k := fmod(t * 0.35, 1.0)
			var y := inner.position.y + cut * 0.5 + k * (inner.size.y - cut)
			var sa := sin(k * PI) * 0.22
			rs.canvas_item_add_rect(ci, Rect2(inner.position.x + cut * 0.6, y - 10.0, inner.size.x - cut * 1.2, 20.0), Color(border, sa * 0.15))
			rs.canvas_item_add_line(ci, Vector2(inner.position.x + cut * 0.6, y), Vector2(inner.end.x - cut * 0.6, y), Color(border, sa), 1.0)
		if sweep:
			var period := 3.2
			var k := fmod(t, period) / period
			var span := inner.size.x + inner.size.y + 80.0
			var x0 := inner.position.x - inner.size.y - 40.0 + k * span * 1.3
			var w := 26.0
			var lo := inner.position.x + cut * 0.5
			var hi := inner.end.x - cut * 0.5
			var top := inner.position.y + 2.0
			var bot := inner.end.y - 2.0
			var h := bot - top
			var poly := PackedVector2Array([
				Vector2(clampf(x0 + h, lo, hi), top), Vector2(clampf(x0 + h + w, lo, hi), top),
				Vector2(clampf(x0 + w, lo, hi), bot), Vector2(clampf(x0, lo, hi), bot),
			])
			if poly[1].x - poly[0].x > 0.5 or poly[2].x - poly[3].x > 0.5:
				rs.canvas_item_add_polygon(ci, poly, PackedColorArray([Color(1, 1, 1, 0.07)]))
		# Top inner highlight and the edge itself.
		rs.canvas_item_add_line(ci, pts[0] + Vector2(2, 2), pts[1] + Vector2(-2, 2), Color(1, 1, 1, 0.10), 1.0)
		if border.a > 0.0:
			rs.canvas_item_add_polyline(ci, closed, PackedColorArray([border]), border_width, true)
		if brackets:
			var L := minf(22.0, minf(r.size.x, r.size.y) * 0.3)
			var bc := bracket_color
			var o := 4.0
			# Top-right and bottom-left corners (the square ones) get bright brackets.
			var tr := Vector2(r.end.x + o, r.position.y - o)
			rs.canvas_item_add_polyline(ci, PackedVector2Array([tr + Vector2(-L, 0), tr, tr + Vector2(0, L)]), PackedColorArray([bc]), 2.0, true)
			var bl := Vector2(r.position.x - o, r.end.y + o)
			rs.canvas_item_add_polyline(ci, PackedVector2Array([bl + Vector2(L, 0), bl, bl + Vector2(0, -L)]), PackedColorArray([bc]), 2.0, true)
			# Small ticks along the chamfers.
			var c := minf(cut, minf(r.size.x, r.size.y) * 0.45)
			rs.canvas_item_add_line(ci, Vector2(r.position.x - o, r.position.y + c - o * 0.2), Vector2(r.position.x + c - o * 0.2, r.position.y - o), Color(bc, 0.55), 1.5, true)
			rs.canvas_item_add_line(ci, Vector2(r.end.x - c + o * 0.2, r.end.y + o), Vector2(r.end.x + o, r.end.y - c + o * 0.2), Color(bc, 0.55), 1.5, true)


## Button that keeps its hologram animated and squashes a little when pressed.
class HoloButton extends Button:
	var _press := 0.0
	var _hover := 0.0

	func _ready() -> void:
		button_down.connect(func() -> void: _press = 1.0)
		resized.connect(func() -> void: pivot_offset = size / 2.0)
		pivot_offset = size / 2.0

	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			return
		_press = maxf(0.0, _press - delta * 5.0)
		var target := 1.0 if is_hovered() and not disabled else 0.0
		_hover = move_toward(_hover, target, delta * 6.0)
		var s := 1.0 - 0.06 * sin(_press * PI) + 0.02 * _hover
		scale = Vector2(s, s)
		queue_redraw()


## PanelContainer that redraws every frame (for the animated hologram style) and pops
## in with a short scale + fade when shown.
class HoloPanel extends PanelContainer:
	var _appear := 1.0

	func _ready() -> void:
		visibility_changed.connect(_on_visibility)
		resized.connect(func() -> void: pivot_offset = size / 2.0)

	func _on_visibility() -> void:
		if visible:
			_appear = 0.0

	func _process(delta: float) -> void:
		if not visible:
			return
		_appear = minf(1.0, _appear + delta * 5.0)
		var e := 1.0 - pow(1.0 - _appear, 3.0)
		scale = Vector2(0.92 + 0.08 * e, 0.92 + 0.08 * e)
		modulate.a = e
		queue_redraw()


static func holo(fill_alpha := 0.88, accent := ACCENT) -> HoloStyle:
	var s := HoloStyle.new()
	s.fill_top = Color(0.05, 0.10, 0.20, fill_alpha)
	s.fill_bottom = Color(0.015, 0.03, 0.08, minf(1.0, fill_alpha + 0.05))
	s.border = Color(accent, 0.75)
	s.glow = Color(accent, 0.14)
	s.bracket_color = accent
	return s


static func button_styles(accent := ACCENT) -> Dictionary:
	var normal := holo(0.82, accent)
	normal.cut = 12.0
	normal.sweep = true
	normal.brackets = false
	normal.set_content_margin_all(12)
	normal.content_margin_left = 24
	normal.content_margin_right = 24
	var hover := holo(0.9, accent)
	hover.cut = 12.0
	hover.sweep = true
	hover.brackets = true
	hover.border = accent
	hover.glow = Color(accent, 0.3)
	hover.fill_top = Color(0.08, 0.18, 0.32, 0.92)
	var pressed := holo(0.95, accent)
	pressed.cut = 12.0
	pressed.brackets = true
	pressed.border = Color(1, 1, 1, 0.95)
	pressed.fill_top = Color(accent, 0.55)
	pressed.fill_bottom = Color(accent.darkened(0.5), 0.75)
	pressed.glow = Color(accent, 0.5)
	pressed.glow_size = 12.0
	var disabled := holo(0.55, accent)
	disabled.cut = 12.0
	disabled.brackets = false
	disabled.border = Color(1, 1, 1, 0.14)
	disabled.glow = Color(0, 0, 0, 0)
	disabled.fill_top = Color(0.05, 0.06, 0.1, 0.6)
	disabled.fill_bottom = Color(0.03, 0.04, 0.07, 0.6)
	for s: HoloStyle in [hover, pressed, disabled]:
		s.content_margin_left = normal.content_margin_left
		s.content_margin_right = normal.content_margin_right
		s.content_margin_top = normal.content_margin_top
		s.content_margin_bottom = normal.content_margin_bottom
	return {"normal": normal, "hover": hover, "pressed": pressed, "hover_pressed": pressed, "disabled": disabled}


static func make() -> Theme:
	var th := Theme.new()
	th.default_font = SpaceArt.bold_font()
	th.default_font_size = 24
	var bs := button_styles()
	for k: String in bs:
		th.set_stylebox(k, "Button", bs[k])
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", TEXT)
	th.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.3))
	th.set_color("font_pressed_color", "Button", Color.WHITE)
	th.set_color("font_hover_color", "Button", Color.WHITE)
	th.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	th.set_color("font_outline_color", "Button", Color(0, 0.05, 0.1, 0.8))
	th.set_constant("outline_size", "Button", 4)
	var panel := holo(0.97)
	panel.fill_top = Color(0.04, 0.08, 0.17, 0.97)
	panel.fill_bottom = Color(0.012, 0.025, 0.07, 0.98)
	panel.cut = 22.0
	panel.scan = true
	panel.grid = true
	panel.glow_size = 14.0
	panel.glow = Color(ACCENT, 0.10)
	panel.set_content_margin_all(28)
	th.set_stylebox("panel", "PanelContainer", panel)
	th.set_color("font_color", "Label", TEXT)
	th.set_color("font_color", "CheckButton", TEXT)
	th.set_color("font_hover_color", "CheckButton", Color.WHITE)
	th.set_color("font_pressed_color", "CheckButton", TEXT)
	return th


static func button(text: String, min_size := Vector2(260, 68)) -> Button:
	var b := HoloButton.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.pressed.connect(func() -> void: Audio.play("click"))
	return b


## Same button with another accent colour (e.g. orange for a risky action).
static func accent_button(text: String, accent: Color, min_size := Vector2(260, 68)) -> Button:
	var b := button(text, min_size)
	var bs := button_styles(accent)
	for k: String in bs:
		b.add_theme_stylebox_override(k, bs[k])
	return b


static func panel() -> PanelContainer:
	return HoloPanel.new()


static func label(text: String, size := 24, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Title label in the futuristic display font (Orbitron).
static func title(text: String, size := 40, color := ACCENT) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", SpaceArt.display_font())
	l.add_theme_constant_override("outline_size", 3)
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.03, 0.08, 0.9))
	return l


static func star_polygon(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + i * PI / 5.0
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	return pts


## Regular hexagon (flat top) for HUD icons.
static func hexagon(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 6:
		var a := i * PI / 3.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts

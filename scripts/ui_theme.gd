class_name UiTheme
extends RefCounted
## Shared look for every menu and the in-game HUD.

const ACCENT := Color(0.15, 0.90, 1.00)
const BG := Color(0.01, 0.015, 0.04)


static func make() -> Theme:
	var th := Theme.new()
	th.default_font = SpaceArt.bold_font()
	th.default_font_size = 24
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.05, 0.07, 0.16, 0.82)
	normal.border_color = Color(ACCENT, 0.75)
	normal.border_width_left = 2
	normal.border_width_top = 2
	normal.border_width_right = 2
	normal.border_width_bottom = 4
	normal.set_corner_radius_all(10)
	normal.set_content_margin_all(12)
	normal.content_margin_left = 22
	normal.content_margin_right = 22
	normal.skew = Vector2(0.18, 0.0)
	normal.shadow_color = Color(ACCENT, 0.18)
	normal.shadow_size = 10
	var hover := normal.duplicate() as StyleBoxFlat
	hover.border_color = ACCENT
	hover.bg_color = Color(0.08, 0.12, 0.24, 0.9)
	hover.shadow_color = Color(ACCENT, 0.35)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(ACCENT, 0.4)
	pressed.shadow_color = Color(ACCENT, 0.5)
	pressed.shadow_size = 16
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.border_color = Color(1, 1, 1, 0.15)
	disabled.bg_color = Color(0.05, 0.06, 0.1, 0.6)
	disabled.shadow_size = 0
	th.set_stylebox("normal", "Button", normal)
	th.set_stylebox("hover", "Button", hover)
	th.set_stylebox("pressed", "Button", pressed)
	th.set_stylebox("hover_pressed", "Button", pressed)
	th.set_stylebox("disabled", "Button", disabled)
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", Color(0.9, 0.97, 1.0))
	th.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.3))
	th.set_color("font_pressed_color", "Button", Color.WHITE)
	th.set_color("font_hover_color", "Button", Color.WHITE)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.025, 0.035, 0.09, 0.86)
	panel.border_color = Color(ACCENT, 0.35)
	panel.set_border_width_all(1)
	panel.border_width_top = 3
	panel.set_content_margin_all(24)
	panel.set_corner_radius_all(18)
	panel.shadow_color = Color(0.35, 0.15, 0.8, 0.25)
	panel.shadow_size = 30
	th.set_stylebox("panel", "PanelContainer", panel)
	th.set_color("font_color", "Label", Color(0.92, 0.97, 1.0))
	th.set_color("font_color", "CheckButton", Color(0.92, 0.97, 1.0))
	return th


static func button(text: String, min_size := Vector2(260, 68)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.pressed.connect(func() -> void: Audio.play("click"))
	return b


static func label(text: String, size := 24, color := Color(0.92, 0.97, 1.0)) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


static func star_polygon(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + i * PI / 5.0
		var rr := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	return pts

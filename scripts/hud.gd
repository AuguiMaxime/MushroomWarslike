class_name Hud
extends CanvasLayer
## Touch HUD: send-ratio button, power bar, morale, building popup, end screen.

const RATIOS := [0.25, 0.5, 0.75, 1.0]

var game: Game
var popup_building: Building

var _ratio_index := 1
var _ratio_button: Button
var _bar: PowerBar
var _popup: PanelContainer
var _popup_title: Label
var _upgrade_button: Button
var _convert_buttons: Array[Button] = []
var _end_panel: PanelContainer
var _end_label: Label


class PowerBar extends Control:
	var game: Game

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if game == null:
			return
		var teams: Array[int] = []
		var totals: Array[int] = []
		var sum := 0
		for t: int in game.morale.keys():
			if t == Game.NEUTRAL:
				continue
			var n := game.team_total_units(t)
			teams.append(t)
			totals.append(n)
			sum += n
		draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45))
		if sum <= 0:
			return
		var x := 0.0
		for i in teams.size():
			var w := size.x * totals[i] / sum
			draw_rect(Rect2(x, 0, w, size.y), Color(Game.team_color(teams[i]), 0.85))
			x += w
		# Player morale stars under the bar.
		var stars := game.stars(Game.PLAYER)
		for i in int(Game.MORALE_MAX):
			var c := Vector2(size.x / 2.0 + (i - 2) * 22.0, size.y + 16.0)
			var col := Game.team_color(Game.PLAYER) if i < stars else Color(1, 1, 1, 0.18)
			draw_colored_polygon(_star(c, 8.0), col)

	func _star(c: Vector2, r: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in 10:
			var a := -PI / 2.0 + i * PI / 5.0
			var rr := r if i % 2 == 0 else r * 0.45
			pts.append(c + Vector2(cos(a), sin(a)) * rr)
		return pts


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = _make_theme()
	add_child(root)

	_ratio_button = Button.new()
	_ratio_button.position = Vector2(16, 16)
	_ratio_button.custom_minimum_size = Vector2(150, 64)
	_ratio_button.pressed.connect(_cycle_ratio)
	root.add_child(_ratio_button)

	_bar = PowerBar.new()
	_bar.game = game
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_bar.offset_left = -220
	_bar.offset_right = 220
	_bar.offset_top = 18
	_bar.offset_bottom = 30
	root.add_child(_bar)

	_popup = PanelContainer.new()
	_popup.visible = false
	root.add_child(_popup)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_popup.add_child(vb)
	_popup_title = Label.new()
	_popup_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_popup_title)
	_upgrade_button = _popup_button(vb)
	_upgrade_button.pressed.connect(_on_upgrade)
	for t in Building.Type.values():
		var b := _popup_button(vb)
		b.pressed.connect(_on_convert.bind(t))
		_convert_buttons.append(b)

	_end_panel = PanelContainer.new()
	_end_panel.visible = false
	_end_panel.set_anchors_preset(Control.PRESET_CENTER)
	root.add_child(_end_panel)
	var evb := VBoxContainer.new()
	evb.add_theme_constant_override("separation", 16)
	_end_panel.add_child(evb)
	_end_label = Label.new()
	_end_label.add_theme_font_size_override("font_size", 48)
	_end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	evb.add_child(_end_label)
	var replay := Button.new()
	replay.text = "Rejouer"
	replay.custom_minimum_size = Vector2(260, 72)
	replay.pressed.connect(func() -> void: game.start_match())
	evb.add_child(replay)

	_update_ratio_label()


func _popup_button(parent: Control) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(230, 58)
	parent.add_child(b)
	return b


func _make_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 24
	var accent := Game.team_color(Game.PLAYER)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.06, 0.08, 0.15, 0.85)
	normal.border_color = Color(accent, 0.7)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(14)
	normal.set_content_margin_all(12)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(accent, 0.35)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.border_color = Color(1, 1, 1, 0.15)
	th.set_stylebox("normal", "Button", normal)
	th.set_stylebox("hover", "Button", normal)
	th.set_stylebox("pressed", "Button", pressed)
	th.set_stylebox("disabled", "Button", disabled)
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.3))
	var panel := normal.duplicate() as StyleBoxFlat
	panel.bg_color = Color(0.03, 0.04, 0.09, 0.92)
	panel.set_content_margin_all(18)
	th.set_stylebox("panel", "PanelContainer", panel)
	return th


func on_match_started() -> void:
	close_popup()
	if _end_panel:
		_end_panel.visible = false


func _cycle_ratio() -> void:
	_ratio_index = (_ratio_index + 1) % RATIOS.size()
	_update_ratio_label()


func _update_ratio_label() -> void:
	game.send_ratio = RATIOS[_ratio_index]
	_ratio_button.text = "Envoi %d%%" % int(RATIOS[_ratio_index] * 100)


func open_popup(b: Building) -> void:
	popup_building = b
	_popup.visible = true
	_refresh_popup()


func close_popup() -> void:
	popup_building = null
	if _popup:
		_popup.visible = false


func _process(_delta: float) -> void:
	if popup_building:
		if not is_instance_valid(popup_building) or popup_building.team != Game.PLAYER:
			close_popup()
		else:
			_refresh_popup()


func _refresh_popup() -> void:
	var b := popup_building
	var type_name: String = Building.TYPE_NAMES[b.type]
	_popup_title.text = "%s  niv. %d" % [type_name, b.level] if b.type != Building.Type.PRISM else type_name
	if b.can_upgrade():
		_upgrade_button.text = "Améliorer (%d)" % b.upgrade_cost()
		_upgrade_button.disabled = b.units < b.upgrade_cost()
		_upgrade_button.visible = true
	else:
		_upgrade_button.visible = false
	for t in _convert_buttons.size():
		var btn := _convert_buttons[t]
		btn.visible = t != b.type
		btn.text = "→ %s (%d)" % [Building.TYPE_NAMES[t], Building.CONVERT_COST]
		btn.disabled = b.units < Building.CONVERT_COST
	# Place next to the building, kept on screen.
	_popup.reset_size()
	var view := get_viewport().get_visible_rect().size
	var anchor := game.position + b.position
	var pos := anchor + Vector2(Building.RADIUS + 24, -_popup.size.y / 2.0)
	if pos.x + _popup.size.x > view.x - 8:
		pos.x = anchor.x - Building.RADIUS - 24 - _popup.size.x
	pos.y = clampf(pos.y, 8, view.y - _popup.size.y - 8)
	_popup.position = pos


func _on_upgrade() -> void:
	if popup_building:
		popup_building.try_upgrade()


func _on_convert(t: int) -> void:
	if popup_building:
		popup_building.try_convert(t)


func show_end(victory: bool) -> void:
	close_popup()
	_end_label.text = "Victoire !" if victory else "Défaite"
	_end_label.add_theme_color_override("font_color", Game.team_color(Game.PLAYER) if victory else Color(1, 0.4, 0.45))
	_end_panel.visible = true
	_end_panel.reset_size()
	_end_panel.position = (get_viewport().get_visible_rect().size - _end_panel.size) / 2.0


## True if a screen point lies on an interactive HUD element. Touch events reach the
## game even when a button handles the emulated mouse event, so the game asks first.
func is_over_ui(screen_pos: Vector2) -> bool:
	for c: Control in [_ratio_button, _popup, _end_panel]:
		if c.visible and c.get_global_rect().has_point(screen_pos):
			return true
	return false

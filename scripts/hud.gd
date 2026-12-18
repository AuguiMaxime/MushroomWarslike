class_name Hud
extends CanvasLayer
## In-game touch HUD: pause, send ratio, speed, power bar, morale, timer, level hint,
## building popup, pause menu and end screen.

const RATIOS := [0.25, 0.5, 0.75, 1.0]

var game: Game
var popup_building: Building

var _root: Control
var _ratio_index := 1
var _ratio_button: Button
var _pause_button: Button
var _speed_button: Button
var _bar: PowerBar
var _timer_label: Label
var _intro_panel: PanelContainer
var _intro_title: Label
var _intro_text: Label
var _popup: PanelContainer
var _popup_title: Label
var _upgrade_button: Button
var _convert_buttons: Array[Button] = []
var _pause_panel: PanelContainer
var _end_panel: PanelContainer
var _end_label: Label
var _end_info: Label
var _end_stars: StarRow
var _next_button: Button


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
		draw_rect(Rect2(Vector2(-3, -3), size + Vector2(6, 6)), Color(0, 0, 0, 0.5))
		if sum > 0:
			var x := 0.0
			for i in teams.size():
				var w := size.x * totals[i] / sum
				var c := Game.team_color(teams[i])
				draw_rect(Rect2(x, 0, w, size.y), Color(c, 0.9))
				draw_rect(Rect2(x, 0, w, size.y * 0.4), Color(c.lightened(0.5), 0.5))
				x += w
		draw_rect(Rect2(Vector2(-3, -3), size + Vector2(6, 6)), Color(UiTheme.ACCENT, 0.35), false, 1.5)
		var stars := game.stars(Game.PLAYER)
		for i in int(Game.MORALE_MAX):
			var c := Vector2(size.x / 2.0 + (i - 2) * 22.0, size.y + 16.0)
			var col := Game.team_color(Game.PLAYER) if i < stars else Color(1, 1, 1, 0.18)
			draw_colored_polygon(UiTheme.star_polygon(c, 8.0), col)


class StarRow extends Control:
	var count := 0
	var radius := 26.0
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		for i in 3:
			var c := Vector2(size.x / 2.0 + (i - 1) * radius * 2.6, size.y / 2.0)
			var lit := i < count and _t > 0.3 + i * 0.35
			var col := UiTheme.ACCENT if lit else Color(1, 1, 1, 0.15)
			if lit:
				draw_circle(c, radius * 1.3, Color(UiTheme.ACCENT, 0.15))
			draw_colored_polygon(UiTheme.star_polygon(c, radius), col)

	func restart() -> void:
		_t = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiTheme.make()
	add_child(_root)

	_pause_button = UiTheme.button("II", Vector2(64, 64))
	_pause_button.position = Vector2(16, 16)
	_pause_button.pressed.connect(_pause)
	_root.add_child(_pause_button)

	_ratio_button = UiTheme.button("", Vector2(150, 64))
	_ratio_button.position = Vector2(92, 16)
	_ratio_button.pressed.connect(_cycle_ratio)
	_root.add_child(_ratio_button)

	_speed_button = UiTheme.button("x1", Vector2(76, 64))
	_speed_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_speed_button.offset_left = -92
	_speed_button.offset_right = -16
	_speed_button.offset_top = 16
	_speed_button.offset_bottom = 80
	_speed_button.pressed.connect(_toggle_speed)
	_root.add_child(_speed_button)

	_bar = PowerBar.new()
	_bar.game = game
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_bar.offset_left = -220
	_bar.offset_right = 220
	_bar.offset_top = 18
	_bar.offset_bottom = 30
	_root.add_child(_bar)

	_timer_label = UiTheme.label("0:00", 20, Color(1, 1, 1, 0.6))
	_timer_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_timer_label.offset_left = 230
	_timer_label.offset_right = 330
	_timer_label.offset_top = 10
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_root.add_child(_timer_label)

	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)
	_build_intro()
	_build_popup()
	_build_pause()
	_build_end()
	_update_ratio_label()


func _build_intro() -> void:
	_intro_panel = _center_panel()
	var vb := _intro_panel.get_child(0)
	_intro_title = UiTheme.label("", 40, UiTheme.ACCENT)
	vb.add_child(_intro_title)
	_intro_text = UiTheme.label("", 22)
	_intro_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_intro_text.custom_minimum_size = Vector2(620, 0)
	vb.add_child(_intro_text)
	var go := UiTheme.button("C'est parti !")
	go.pressed.connect(func() -> void:
		_intro_panel.visible = false
		get_tree().paused = false)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(go)
	vb.add_child(row)


func _build_popup() -> void:
	_popup = PanelContainer.new()
	_popup.visible = false
	_root.add_child(_popup)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_popup.add_child(vb)
	_popup_title = Label.new()
	_popup_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_popup_title)
	_upgrade_button = UiTheme.button("", Vector2(300, 58))
	_upgrade_button.pressed.connect(_on_upgrade)
	vb.add_child(_upgrade_button)
	for t in Building.Type.values():
		var b := UiTheme.button("", Vector2(300, 58))
		b.pressed.connect(_on_convert.bind(t))
		vb.add_child(b)
		_convert_buttons.append(b)


func _build_pause() -> void:
	_pause_panel = _center_panel()
	var vb := _pause_panel.get_child(0)
	vb.add_child(UiTheme.label("Pause", 40, UiTheme.ACCENT))
	var resume := UiTheme.button("Reprendre")
	resume.pressed.connect(_resume)
	vb.add_child(resume)
	var restart := UiTheme.button("Recommencer")
	restart.pressed.connect(func() -> void: App.restart())
	vb.add_child(restart)
	var ranges := CheckButton.new()
	ranges.text = "Portée des tourelles"
	ranges.button_pressed = game.show_ranges
	ranges.toggled.connect(func(on: bool) -> void: game.show_ranges = on)
	vb.add_child(ranges)
	var quit := UiTheme.button("Quitter")
	quit.pressed.connect(_quit)
	vb.add_child(quit)


func _build_end() -> void:
	_end_panel = _center_panel()
	var vb := _end_panel.get_child(0)
	_end_label = UiTheme.label("", 48)
	vb.add_child(_end_label)
	_end_stars = StarRow.new()
	_end_stars.custom_minimum_size = Vector2(300, 80)
	vb.add_child(_end_stars)
	_end_info = UiTheme.label("", 20, Color(1, 1, 1, 0.75))
	vb.add_child(_end_info)
	_next_button = UiTheme.button("Niveau suivant")
	_next_button.pressed.connect(func() -> void: App.start_next_level())
	vb.add_child(_next_button)
	var replay := UiTheme.button("Rejouer")
	replay.pressed.connect(func() -> void: App.restart())
	vb.add_child(replay)
	var menu := UiTheme.button("Menu")
	menu.pressed.connect(_quit)
	vb.add_child(menu)


func _center_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.visible = false
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	_root.add_child(p)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	p.add_child(vb)
	return p


func on_match_started() -> void:
	close_popup()
	if _end_panel == null:
		return
	_end_panel.visible = false
	_pause_panel.visible = false
	_speed_button.text = "x1"
	_intro_title.text = game.config.get("name", "")
	var hint: String = game.config.get("hint", "")
	var goal := "Objectif : détruis tes adversaires ou prends toutes les planètes."
	_intro_text.text = goal if hint == "" else hint + "\n\n" + goal
	_intro_panel.visible = true
	_intro_panel.reset_size()
	get_tree().paused = true


func _cycle_ratio() -> void:
	_ratio_index = (_ratio_index + 1) % RATIOS.size()
	_update_ratio_label()


func _update_ratio_label() -> void:
	game.send_ratio = RATIOS[_ratio_index]
	_ratio_button.text = "Envoi %d%%" % int(RATIOS[_ratio_index] * 100)


func _toggle_speed() -> void:
	Engine.time_scale = 2.0 if Engine.time_scale < 1.5 else 1.0
	_speed_button.text = "x%d" % int(Engine.time_scale)


func _pause() -> void:
	if game.over or _intro_panel.visible:
		return
	close_popup()
	get_tree().paused = true
	_pause_panel.visible = true
	_pause_panel.reset_size()


func _resume() -> void:
	get_tree().paused = false
	_pause_panel.visible = false


func _quit() -> void:
	Engine.time_scale = 1.0
	if game.config.get("campaign_index", -1) >= 0:
		App.goto_campaign()
	else:
		App.goto_menu()


func _notification(what: int) -> void:
	# Android back button / app sent to background.
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _pause_panel and _pause_panel.visible:
			_resume()
		else:
			_pause()
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_pause()


func open_popup(b: Building) -> void:
	popup_building = b
	_popup.visible = true
	_refresh_popup()


func close_popup() -> void:
	popup_building = null
	if _popup:
		_popup.visible = false


func _process(_delta: float) -> void:
	if game == null:
		return
	var secs := int(game.elapsed)
	_timer_label.text = "%d:%02d" % [secs / 60, secs % 60]
	if popup_building:
		if not is_instance_valid(popup_building) or popup_building.team != Game.PLAYER:
			close_popup()
		else:
			_refresh_popup()


func _refresh_popup() -> void:
	var b := popup_building
	var type_name: String = Building.TYPE_NAMES[b.type]
	_popup_title.text = ("%s  niv. %d" % [type_name, b.level] if b.type != Building.Type.PRISM else type_name) + "\n" + Building.TYPE_ROLES[b.type]
	if b.can_upgrade():
		_upgrade_button.text = "Améliorer (%d)" % b.upgrade_cost()
		_upgrade_button.disabled = b.units < b.upgrade_cost()
		_upgrade_button.visible = true
	else:
		_upgrade_button.visible = false
	for t in _convert_buttons.size():
		var btn := _convert_buttons[t]
		btn.visible = t != b.type
		btn.text = "Transformer en %s (%d)" % [Building.TYPE_NAMES[t], Building.CONVERT_COST]
		btn.disabled = b.units < Building.CONVERT_COST
	_popup.reset_size()
	var view := get_viewport().get_visible_rect().size
	var anchor := game.position + b.position * game.scale
	var r := (b.visual_radius() + 14.0) * game.scale.x
	var pos := anchor + Vector2(r + 24, -_popup.size.y / 2.0)
	if pos.x + _popup.size.x > view.x - 8:
		pos.x = anchor.x - r - 24 - _popup.size.x
	pos.y = clampf(pos.y, 8, view.y - _popup.size.y - 8)
	_popup.position = pos


func _on_upgrade() -> void:
	if popup_building:
		popup_building.try_upgrade()


func _on_convert(t: int) -> void:
	if popup_building:
		popup_building.try_convert(t)


func show_end(victory: bool, stars: int, time: float, new_best: bool) -> void:
	close_popup()
	_intro_panel.visible = false
	_pause_panel.visible = false
	_end_label.text = "Victoire !" if victory else "Défaite"
	_end_label.add_theme_color_override("font_color", UiTheme.ACCENT if victory else Color(1, 0.4, 0.45))
	_end_stars.visible = victory
	_end_stars.count = stars
	_end_stars.restart()
	var secs := int(time)
	var info := "Temps : %d:%02d" % [secs / 60, secs % 60]
	if victory:
		var par: Array = game.config.get("par", [0, 0])
		info += "\n3 étoiles en moins de %d:%02d" % [int(par[0]) / 60, int(par[0]) % 60]
		if new_best:
			info += "\nNouveau record !"
	_end_info.text = info
	_next_button.visible = victory and App.has_next_level()
	_end_panel.visible = true
	_end_panel.reset_size()


## True if a screen point lies on an interactive HUD element. Touch events reach the
## game even when a button handles the emulated mouse event, so the game asks first.
func is_over_ui(screen_pos: Vector2) -> bool:
	for c: Control in [_pause_button, _ratio_button, _speed_button, _popup, _end_panel, _pause_panel, _intro_panel]:
		if c.visible and c.get_global_rect().has_point(screen_pos):
			return true
	return false


## Keeps HUD buttons clear of notches and rounded corners on phones.
func _apply_safe_area() -> void:
	if not OS.has_feature("mobile"):
		return
	var win := Vector2(DisplayServer.window_get_size())
	if win.x <= 0 or win.y <= 0:
		return
	var safe := Rect2(DisplayServer.get_display_safe_area())
	var vp := get_viewport().get_visible_rect().size
	var k := vp / win
	_root.offset_left = safe.position.x * k.x
	_root.offset_top = safe.position.y * k.y
	_root.offset_right = -maxf(0.0, win.x - safe.end.x) * k.x
	_root.offset_bottom = -maxf(0.0, win.y - safe.end.y) * k.y

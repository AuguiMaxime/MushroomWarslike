extends Control
## Main menu with skirmish setup and settings panels.

var _main: VBoxContainer
var _skirmish: VBoxContainer
var _settings: VBoxContainer
var _opp_button: Button
var _diff_button: Button
var _teams_button: CheckButton
var _reset_button: Button
var _reset_armed := false
## Set before a language change reloads the menu, to come back to the settings.
static var _reopen_settings := false


func _ready() -> void:
	theme = UiTheme.make()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(MenuBackground.new())
	_main = _panel()
	_skirmish = _panel()
	_settings = _panel()
	_build_main()
	_build_skirmish()
	_build_settings()
	_show(_settings if _reopen_settings else _main)
	_reopen_settings = false


func _panel() -> VBoxContainer:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	center.add_child(vb)
	return vb


func _show(panel: VBoxContainer) -> void:
	for p in [_main, _skirmish, _settings]:
		p.get_parent().visible = p == panel


func _build_main() -> void:
	var title := UiTheme.title("UNIVERSE ATTACK", 58, Color(0.88, 0.98, 1.0))
	title.add_theme_constant_override("outline_size", 4)
	title.add_theme_color_override("font_outline_color", Color(UiTheme.ACCENT, 0.6))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 0)
	title.add_theme_constant_override("shadow_outline_size", 12)
	title.add_theme_color_override("font_shadow_color", Color(0.45, 0.3, 1.0, 0.16))
	_main.add_child(title)
	var sub := UiTheme.label("CONQUIERS LA GALAXIE, UNE PLANÈTE À LA FOIS", 17, Color(UiTheme.ACCENT, 0.8))
	sub.add_theme_constant_override("outline_size", 0)
	_main.add_child(sub)
	_main.add_child(_spacer(20))
	var stars := App.total_stars()
	var campaign := UiTheme.button(tr("Campagne   ★ %d / %d") % [stars, Levels.count() * 3], Vector2(380, 76))
	campaign.pressed.connect(func() -> void: App.goto_campaign())
	_main.add_child(campaign)
	var sk := UiTheme.button("Escarmouche", Vector2(380, 76))
	sk.pressed.connect(func() -> void: _show(_skirmish))
	_main.add_child(sk)
	var st := UiTheme.button("Réglages", Vector2(380, 76))
	st.pressed.connect(func() -> void: _show(_settings))
	_main.add_child(st)


func _build_skirmish() -> void:
	_skirmish.add_child(UiTheme.title("ESCARMOUCHE", 40))
	_skirmish.add_child(UiTheme.label("Carte générée au hasard", 20, Color(1, 1, 1, 0.6)))
	_opp_button = UiTheme.button("", Vector2(380, 68))
	_opp_button.pressed.connect(func() -> void:
		App.skirmish["opponents"] = App.skirmish["opponents"] % 3 + 1
		_refresh_skirmish())
	_skirmish.add_child(_opp_button)
	_diff_button = UiTheme.button("", Vector2(380, 68))
	_diff_button.pressed.connect(func() -> void:
		App.skirmish["difficulty"] = (App.skirmish["difficulty"] + 1) % AIController.PROFILES.size()
		_refresh_skirmish())
	_skirmish.add_child(_diff_button)
	_teams_button = CheckButton.new()
	_teams_button.text = "2 contre 2 (vert est ton allié)"
	_teams_button.toggled.connect(func(on: bool) -> void: App.skirmish["teams"] = on)
	_skirmish.add_child(_teams_button)
	var play := UiTheme.button("Jouer", Vector2(380, 76))
	play.pressed.connect(func() -> void:
		App.save()
		App.start_skirmish())
	_skirmish.add_child(play)
	var back := UiTheme.button("Retour", Vector2(380, 60))
	back.pressed.connect(func() -> void: _show(_main))
	_skirmish.add_child(back)
	_refresh_skirmish()


func _refresh_skirmish() -> void:
	var n: int = App.skirmish["opponents"]
	_opp_button.text = tr("Adversaires : %d") % n
	_diff_button.text = tr("Difficulté : %s") % tr(AIController.PROFILES[App.skirmish["difficulty"]]["name"])
	_teams_button.visible = n == 3
	_teams_button.set_pressed_no_signal(App.skirmish["teams"])


func _build_settings() -> void:
	_settings.add_child(UiTheme.title("RÉGLAGES", 40))
	for pair in [["sfx", "Effets sonores"], ["music", "Musique"], ["vibration", "Vibrations"]]:
		# Sound settings only show once sounds have been added to the project.
		if (pair[0] == "sfx" and not Audio.has_sfx()) or (pair[0] == "music" and not Audio.has_music()):
			continue
		var cb := CheckButton.new()
		cb.text = pair[1]
		cb.button_pressed = App.settings[pair[0]]
		cb.custom_minimum_size = Vector2(380, 56)
		cb.toggled.connect(func(on: bool) -> void: App.set_setting(pair[0], on))
		_settings.add_child(cb)
	var lang := UiTheme.button(tr("Langue : %s") % Lang.NAMES[Lang.current()], Vector2(380, 60))
	lang.pressed.connect(_on_language)
	_settings.add_child(lang)
	_reset_button = UiTheme.button("Effacer la progression", Vector2(380, 60))
	_reset_button.pressed.connect(_on_reset)
	_settings.add_child(_reset_button)
	_settings.add_child(UiTheme.label(tr("Version %s") % ProjectSettings.get_setting("application/config/version", "0.2.0"), 18, Color(1, 1, 1, 0.4)))
	var back := UiTheme.button("Retour", Vector2(380, 60))
	back.pressed.connect(func() -> void:
		_reset_armed = false
		_reset_button.text = "Effacer la progression"
		_show(_main))
	_settings.add_child(back)


func _on_language() -> void:
	var codes := Lang.NAMES.keys()
	App.set_language(codes[(codes.find(Lang.current()) + 1) % codes.size()])
	_reopen_settings = true
	get_tree().reload_current_scene()


func _on_reset() -> void:
	if not _reset_armed:
		_reset_armed = true
		_reset_button.text = "Sûr ? Touche encore"
		return
	App.reset_progress()
	get_tree().reload_current_scene()


func _spacer(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _main.get_parent().visible:
			get_tree().quit()
		else:
			_show(_main)

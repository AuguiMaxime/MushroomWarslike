extends Control
## Campaign level select: one page per chapter, 5 levels each, stars and locks.

var _chapter := 0
var _title: Label
var _subtitle: Label
var _grid: HBoxContainer
var _prev: Button
var _next: Button


func _ready() -> void:
	theme = UiTheme.make()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(MenuBackground.new())
	_chapter = mini(Levels.chapter_of(App.unlocked_count() - 1), Levels.CHAPTERS.size() - 1)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 18)
	center.add_child(vb)
	_title = UiTheme.title("", 36)
	vb.add_child(_title)
	_subtitle = UiTheme.label("", 20, Color(1, 1, 1, 0.6))
	vb.add_child(_subtitle)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	vb.add_child(row)
	_prev = UiTheme.button("<", Vector2(64, 150))
	_prev.pressed.connect(func() -> void: _set_chapter(_chapter - 1))
	row.add_child(_prev)
	_grid = HBoxContainer.new()
	_grid.add_theme_constant_override("separation", 14)
	row.add_child(_grid)
	_next = UiTheme.button(">", Vector2(64, 150))
	_next.pressed.connect(func() -> void: _set_chapter(_chapter + 1))
	row.add_child(_next)
	var back := UiTheme.button("Menu", Vector2(240, 60))
	back.pressed.connect(func() -> void: App.goto_menu())
	var back_row := HBoxContainer.new()
	back_row.alignment = BoxContainer.ALIGNMENT_CENTER
	back_row.add_child(back)
	vb.add_child(back_row)
	_set_chapter(_chapter)


func _set_chapter(c: int) -> void:
	_chapter = clampi(c, 0, Levels.CHAPTERS.size() - 1)
	var ch: Dictionary = Levels.CHAPTERS[_chapter]
	_title.text = tr("Chapitre %d : %s") % [_chapter + 1, tr(ch["name"])]
	_subtitle.text = tr(ch["subtitle"])
	_prev.disabled = _chapter == 0
	_next.disabled = _chapter == Levels.CHAPTERS.size() - 1
	for child in _grid.get_children():
		child.queue_free()
	var unlocked := App.unlocked_count()
	for i in range(_chapter * 5, mini(_chapter * 5 + 5, Levels.count())):
		var card := LevelCard.new()
		card.index = i
		card.locked = i >= unlocked
		card.stars = App.level_stars(i)
		card.custom_minimum_size = Vector2(170, 150)
		card.pressed.connect(_on_level.bind(i))
		card.disabled = card.locked
		_grid.add_child(card)


func _on_level(i: int) -> void:
	App.start_campaign_level(i)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		App.goto_menu()


class LevelCard extends Button:
	var index := 0
	var locked := false
	var stars := 0

	func _ready() -> void:
		pressed.connect(func() -> void: Audio.play("click"))
		text = ""

	func _draw() -> void:
		var font := get_theme_default_font()
		var col := Color(1, 1, 1, 0.3) if locked else Color.WHITE
		var num := "%d" % (index + 1)
		draw_string(font, Vector2(0, 52), num, HORIZONTAL_ALIGNMENT_CENTER, size.x, 40, col)
		var name: String = tr(Levels.LEVELS[index]["name"])
		if locked:
			name = tr("Verrouillé")
		var fs := 18
		while fs > 12 and font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x - 16:
			fs -= 1
		draw_string(font, Vector2(4, 88), name, HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, fs, Color(col, 0.75))
		for s in 3:
			var c := Vector2(size.x / 2.0 + (s - 1) * 30.0, 120)
			var sc := UiTheme.ACCENT if s < stars else Color(1, 1, 1, 0.15)
			draw_colored_polygon(UiTheme.star_polygon(c, 11.0), sc)

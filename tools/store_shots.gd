extends Node
## Captures the Play Store screenshots: the main menu, then an AI playing the
## player's side on a few levels (one shot with the planet card open).
## Usage: xvfb-run godot --rendering-driver opengl3 --fixed-fps 30 --resolution 1920x1080 res://tools/store_shots.tscn -- <out_dir> [fr|en]
## Each shot: [level index (-1 = main menu), minimum seconds of play, open the planet card, zoom factor]
const SHOTS := [
	[-1, 1.5, false, 1.0],
	[12, 24.0, false, 1.15],
	[7, 20.0, true, 1.2],
	[19, 30.0, false, 1.0],
	[16, 22.0, false, 1.1],
	[13, 26.0, false, 1.15],
]
var game: Game
var menu: Control
var bot: AIController
var idx := 0
var t := 0.0
var card_done := false
var out := "/tmp"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	if args.size() > 1:
		Lang.apply(args[1])
	App.settings["music"] = false
	App.settings["sfx"] = false
	Audio.apply_settings()
	_load()


func _load() -> void:
	if game:
		game.queue_free()
		game = null
	if menu:
		menu.queue_free()
		menu = null
	t = 0.0
	card_done = false
	get_tree().paused = false
	var lvl: int = SHOTS[idx][0]
	if lvl < 0:
		menu = load("res://scenes/menu.tscn").instantiate()
		add_child(menu)
		return
	App.current = Levels.build(lvl)
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	game._hud._intro_panel.visible = false
	game._hud._update_dim()
	get_tree().paused = false
	game._zoom = game._zoom * SHOTS[idx][3]
	game._apply_camera()
	bot = AIController.new(game, Game.PLAYER, 3)


func _process(delta: float) -> void:
	t += delta
	var shot: Array = SHOTS[idx]
	# Only draw around the capture: the match itself is simulated without rendering.
	RenderingServer.render_loop_enabled = t >= shot[1] - 1.0
	if game and not get_tree().paused:
		bot.update(delta)
	if game and shot[2] and not card_done and t >= shot[1] - 0.8:
		card_done = true
		var best: Building = null
		for b in game.buildings:
			if b.team == Game.PLAYER and (best == null or b.units > best.units):
				best = b
		if best:
			game._hud.open_popup(best)
	# Wait for a lively moment: several swarms in flight (or give up after 10 s).
	var lively: bool = game == null or shot[2] or game._swarms_root.get_child_count() >= 7
	if t >= shot[1] and (lively or t >= shot[1] + 10.0):
		get_viewport().get_texture().get_image().save_png("%s/shot_%d.png" % [out, idx + 1])
		idx += 1
		if idx >= SHOTS.size():
			get_tree().quit()
			return
		_load()

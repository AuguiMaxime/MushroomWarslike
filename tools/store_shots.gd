extends Node
## Captures store screenshots: an AI plays the player's side on a few levels.
## Usage: xvfb-run godot --rendering-driver opengl3 --resolution 1920x1080 res://tools/store_shots.tscn -- <out_dir>
const SHOTS := [[0, 2.0], [12, 22.0], [19, 26.0], [8, 18.0], [15, 24.0]]
var game: Game
var bot: AIController
var idx := 0
var t := 0.0
var out := "/tmp"


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out = args[0]
	App.settings["music"] = false
	App.settings["sfx"] = false
	Audio.apply_settings()
	_load()


func _load() -> void:
	if game:
		game.queue_free()
	App.current = Levels.build(SHOTS[idx][0])
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	get_tree().paused = false
	for c in game.find_children("*", "PanelContainer", true, false):
		c.visible = false
	bot = AIController.new(game, Game.PLAYER, 3)
	t = 0.0


func _process(delta: float) -> void:
	t += delta
	bot.update(delta)
	if t >= SHOTS[idx][1]:
		get_viewport().get_texture().get_image().save_png("%s/shot_%d.png" % [out, idx + 1])
		idx += 1
		if idx >= SHOTS.size():
			get_tree().quit()
			return
		_load()

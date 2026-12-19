extends Node
## Balance simulator. The player is driven by an AI of a given difficulty.
## Usage: godot --headless --fixed-fps 30 --disable-vsync res://tools/balance_sim.tscn -- <level> <runs> <bot_difficulty>
var game: Game
var bot: AIController
var level := 0
var runs := 3
var bot_diff := 1
var run := 0
var results := []
var t := 0.0


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 3:
		level = int(args[0])
		runs = int(args[1])
		bot_diff = int(args[2])
	App.settings["sfx"] = false
	App.settings["music"] = false
	App.settings["vibration"] = false
	Audio.apply_settings()
	_start()


func _start() -> void:
	if game:
		game.queue_free()
	App.current = Levels.build(level)
	game = load("res://scenes/game.tscn").instantiate()
	add_child(game)
	get_tree().paused = false
	bot = AIController.new(game, Game.PLAYER, bot_diff)
	# Fixed player bot (a decent human): one move every ~1.5 s, up to 5 planets per send (a drag through several planets).
	bot.profile = {"name": "Bot", "think": 1.5, "margin": 1.25, "keep": 0.18, "upgrade": 0.5, "blind": 0.15,
		"convert": 0.15, "grace": 18.0, "sources": 5, "max_level": 5}
	t = 0.0


func _process(delta: float) -> void:
	t += delta
	bot.update(delta)
	if int(t) % 120 == 0 and int(t - delta) % 120 != 0:
		var counts := {}
		for b in game.buildings:
			counts[b.team] = counts.get(b.team, 0) + 1
		var units := {}
		for tm: int in game.morale.keys():
			units[tm] = game.team_total_units(tm)
		var kinds := {}
		for b in game.buildings:
			if b.team != 0:
				var key := "%d:%s" % [b.team, "NBPS"[b.type]]
				kinds[key] = kinds.get(key, []) + [b.level]
		print("  t=%d planets %s units %s %s" % [int(t), str(counts), str(units), str(kinds)])
	if game.over or t > 900:
		results.append([game.over and game.playing_teams().has(Game.PLAYER), int(t)])
		run += 1
		if run >= runs:
			var wins := 0
			var times := []
			for r in results:
				if r[0]:
					wins += 1
				times.append(r[1])
			var cfg: Dictionary = App.current
			print("LVL %2d %-22s b=%2d wins %d/%d times %s par %s" % [level + 1, cfg["name"], cfg["buildings"].size(), wins, runs, str(times), str(cfg["par"].map(func(x): return int(x)))])
			get_tree().quit()
			return
		_start()

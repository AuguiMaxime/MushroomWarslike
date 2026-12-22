extends Node
## Autoload "App": save data, settings and scene flow.

const SAVE_PATH := "user://save.json"
const MENU_SCENE := "res://scenes/menu.tscn"
const CAMPAIGN_SCENE := "res://scenes/campaign.tscn"
const GAME_SCENE := "res://scenes/game.tscn"
const SKIRMISH_SCALE := 1.85

## Best stars per campaign level, keyed by level index as a string.
var stars := {}
## Chosen language ("fr" or "en"), empty to follow the device.
var language := ""
var settings := {"sfx": true, "music": true, "vibration": true}
var skirmish := {"opponents": 1, "difficulty": 1, "teams": false, "seed": 0}
## Config of the match being played (see Levels.build / skirmish_config).
var current: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_save()
	Lang.setup()
	Lang.apply(language)


func unlocked_count() -> int:
	var n := 1
	while n < Levels.count() and stars.has(str(n - 1)):
		n += 1
	return n


func total_stars() -> int:
	var t := 0
	for k in stars:
		t += int(stars[k])
	return t


func level_stars(index: int) -> int:
	return int(stars.get(str(index), 0))


func start_campaign_level(index: int) -> void:
	current = Levels.build(index)
	get_tree().paused = false
	get_tree().change_scene_to_file(GAME_SCENE)


func start_skirmish() -> void:
	current = skirmish_config()
	get_tree().paused = false
	get_tree().change_scene_to_file(GAME_SCENE)


func skirmish_config() -> Dictionary:
	var opponents: int = skirmish["opponents"]
	var diff: int = skirmish["difficulty"]
	var ai := {}
	for i in opponents:
		ai[2 + i] = diff
	var allies := {}
	if skirmish["teams"] and opponents == 3:
		allies = {1: 1, 4: 1, 2: 2, 3: 2}
	var teams: Array = [Game.PLAYER]
	teams.append_array(ai.keys())
	var seed := randi()
	var scale := SKIRMISH_SCALE
	var pairs := Levels.pairs_for([0, 6, 5, 3][opponents], scale)
	var extras := {"richness": randf_range(0.8, 1.3), "scale": scale, "sentinels": randi_range(0, 2)}
	var roll := randf()
	if roll < 0.25:
		extras["fortress"] = true
	elif roll < 0.45:
		extras["center_sentinel"] = true
	var rows := MapGen.generate(seed, teams, pairs, extras)
	return {
		"name": tr("Escarmouche"),
		"hint": "",
		"buildings": rows,
		"size": MapGen.map_size(scale),
		"ai": ai,
		"allies": allies,
		"par": Levels.par_times(rows.size(), ai.size(), scale),
		"campaign_index": -1,
	}


func restart() -> void:
	get_tree().paused = false
	if current.get("campaign_index", -1) >= 0:
		start_campaign_level(current["campaign_index"])
	else:
		start_skirmish()


func goto_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MENU_SCENE)


func goto_campaign() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(CAMPAIGN_SCENE)


func has_next_level() -> bool:
	var i: int = current.get("campaign_index", -1)
	return i >= 0 and i + 1 < Levels.count()


func start_next_level() -> void:
	start_campaign_level(int(current["campaign_index"]) + 1)


## Records a campaign result. Returns true if it is a new best.
func record_result(won: bool, earned_stars: int) -> bool:
	var i: int = current.get("campaign_index", -1)
	if i < 0 or not won:
		return false
	var key := str(i)
	var best := level_stars(i)
	if earned_stars > best or not stars.has(key):
		stars[key] = maxi(earned_stars, best)
		save()
		return earned_stars > best
	return false


func set_setting(key: String, value: bool) -> void:
	settings[key] = value
	save()
	Audio.apply_settings()


func set_language(code: String) -> void:
	language = code
	save()
	Lang.apply(code)


func vibrate(ms: int) -> void:
	if settings["vibration"]:
		Input.vibrate_handheld(ms)


func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify({"version": 1, "stars": stars, "settings": settings, "language": language, "skirmish": skirmish}))


func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var data = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(data) != TYPE_DICTIONARY:
		return
	stars = data.get("stars", {})
	language = str(data.get("language", ""))
	var s: Dictionary = data.get("settings", {})
	for k in settings:
		if s.has(k):
			settings[k] = bool(s[k])
	var sk: Dictionary = data.get("skirmish", {})
	for k in skirmish:
		if sk.has(k):
			skirmish[k] = int(sk[k]) if k != "teams" else bool(sk[k])


func reset_progress() -> void:
	stars.clear()
	save()

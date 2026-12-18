extends Node
## Autoload "Audio": the game is silent for now. To add sounds later, drop files in
## res://assets/sfx/<name>.wav (names in SFX) and res://assets/music/ambient.wav (or .ogg):
## they are picked up automatically, and the sound settings appear in the menu.

const SFX := ["click", "send", "shot", "capture", "lost", "upgrade", "victory", "defeat"]
const POOL_SIZE := 8

var _streams := {}
var _pool: Array[AudioStreamPlayer] = []
var _next := 0
var _music: AudioStreamPlayer
var _last_played := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for name in SFX:
		var path := "res://assets/sfx/%s.wav" % name
		if ResourceLoader.exists(path):
			_streams[name] = load(path)
	for i in POOL_SIZE if not _streams.is_empty() else 0:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	for path in ["res://assets/music/ambient.ogg", "res://assets/music/ambient.wav"]:
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path)
			if stream is AudioStreamWAV:
				stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
				stream.loop_end = int(stream.get_length() * stream.mix_rate)
			elif "loop" in stream:
				stream.loop = true
			_music = AudioStreamPlayer.new()
			_music.stream = stream
			_music.volume_db = -8.0
			add_child(_music)
			break
	apply_settings()


func has_sfx() -> bool:
	return not _streams.is_empty()


func has_music() -> bool:
	return _music != null


func apply_settings() -> void:
	if _music == null:
		return
	if App.settings["music"]:
		if not _music.playing:
			_music.play()
	else:
		_music.stop()


## Plays a sound if it exists; the same sound is rate-limited.
func play(name: String, volume_db := 0.0, min_gap := 0.05) -> void:
	if not App.settings["sfx"] or not _streams.has(name):
		return
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_played.get(name, -1.0) < min_gap:
		return
	_last_played[name] = now
	var p := _pool[_next]
	_next = (_next + 1) % POOL_SIZE
	p.stream = _streams[name]
	p.volume_db = volume_db
	p.pitch_scale = randf_range(0.95, 1.05)
	p.play()

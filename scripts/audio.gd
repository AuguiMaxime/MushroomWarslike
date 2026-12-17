extends Node
## Autoload "Audio": sound effects pool and looping ambient music.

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
		_streams[name] = load("res://assets/sfx/%s.wav" % name)
	for i in POOL_SIZE:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_pool.append(p)
	_music = AudioStreamPlayer.new()
	var stream: AudioStreamWAV = load("res://assets/music/ambient.wav")
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = stream.get_length() * stream.mix_rate
	_music.stream = stream
	_music.volume_db = -8.0
	add_child(_music)
	apply_settings()


func apply_settings() -> void:
	if App.settings["music"]:
		if not _music.playing:
			_music.play()
	else:
		_music.stop()


## Plays a sound; the same sound is rate-limited so swarms of events stay pleasant.
func play(name: String, volume_db := 0.0, min_gap := 0.05) -> void:
	if not App.settings["sfx"]:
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

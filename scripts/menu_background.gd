class_name MenuBackground
extends Control
## Animated space backdrop for every menu: drifting nebulae, stars and a few planets.

var _space: SpaceBackground
var _planets: Array[Dictionary] = []
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_space = SpaceBackground.new()
	_space.drift = Vector2(14, 4)
	add_child(_space)
	# kind, position (fraction of the screen), radius (fraction of height), team colour
	var defs := [
		[1, Vector2(0.86, 0.78), 0.30, Game.TEAM_COLORS[3]],
		[0, Vector2(0.12, 0.22), 0.13, Game.TEAM_COLORS[1]],
		[2, Vector2(0.20, 0.86), 0.07, Game.TEAM_COLORS[2]],
		[0, Vector2(0.78, 0.12), 0.05, Game.TEAM_COLORS[0]],
	]
	for i in defs.size():
		var d: Array = defs[i]
		var s := Sprite2D.new()
		s.texture = SpaceArt.white()
		var m := SpaceArt.planet_material(d[0], 3.7 + i * 2.3)
		m.set_shader_parameter("team_color", d[3])
		m.set_shader_parameter("owned", 0.0 if i == 3 else 1.0)
		s.material = m
		add_child(s)
		_planets.append({"node": s, "mat": m, "p": d[1], "r": d[2], "ph": randf() * TAU})


func _process(delta: float) -> void:
	_t += delta
	var h := size.y
	for pl in _planets:
		var s: Sprite2D = pl["node"]
		var bob := Vector2(sin(_t * 0.2 + pl["ph"]), cos(_t * 0.17 + pl["ph"])) * h * 0.008
		s.position = pl["p"] * size + bob
		s.scale = Vector2.ONE * (pl["r"] * h * SpaceArt.PLANET_EXT * 2.0 / 4.0)
		pl["mat"].set_shader_parameter("spin", _t * 0.06 + pl["ph"])

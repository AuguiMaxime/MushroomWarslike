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
	# kind, anchor side (0 left edge, 1 right edge), position from that edge (x in
	# screen heights, y as a fraction of the height), radius (fraction of the height),
	# team colour. Planets are placed from the edges so they stay clear of the centred
	# buttons whatever the screen ratio.
	var defs := [
		[1, 1, Vector2(-0.06, 0.97), 0.27, Game.TEAM_COLORS[3]],
		[0, 0, Vector2(0.26, 0.24), 0.13, Game.TEAM_COLORS[1]],
		[2, 0, Vector2(0.34, 0.84), 0.07, Game.TEAM_COLORS[2]],
		[0, 1, Vector2(-0.36, 0.13), 0.05, Game.TEAM_COLORS[0]],
	]
	for i in defs.size():
		var d: Array = defs[i]
		var s := Sprite2D.new()
		s.texture = SpaceArt.white()
		var m := SpaceArt.planet_material(d[0], 3.7 + i * 2.3)
		m.set_shader_parameter("team_color", d[4])
		m.set_shader_parameter("owned", 0.0 if i == 3 else 1.0)
		s.material = m
		add_child(s)
		_planets.append({"node": s, "mat": m, "side": d[1], "p": d[2], "r": d[3], "ph": randf() * TAU})


func _process(delta: float) -> void:
	_t += delta
	var h := size.y
	for pl in _planets:
		var s: Sprite2D = pl["node"]
		var bob := Vector2(sin(_t * 0.2 + pl["ph"]), cos(_t * 0.17 + pl["ph"])) * h * 0.008
		var off: Vector2 = pl["p"]
		var x: float = off.x * h + (size.x if pl["side"] == 1 else 0.0)
		s.position = Vector2(x, off.y * h) + bob
		# Narrow screens (tablets) shrink the planets a little.
		var k := clampf(size.x / h / 1.78, 0.75, 1.0)
		s.scale = Vector2.ONE * (pl["r"] * k * h * SpaceArt.PLANET_EXT * 2.0 / 4.0)
		pl["mat"].set_shader_parameter("spin", _t * 0.06 + pl["ph"])

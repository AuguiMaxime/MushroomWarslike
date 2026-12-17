class_name MenuBackground
extends Control
## Animated night background with drifting fireflies, shared by every menu.

var _flies: Array[Dictionary] = []
var _t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colors := [Game.TEAM_COLORS[1], Game.TEAM_COLORS[2], Game.TEAM_COLORS[3], Game.TEAM_COLORS[4]]
	for i in 70:
		_flies.append({
			"p": Vector2(randf(), randf()),
			"v": Vector2(randf_range(-0.01, 0.01), randf_range(-0.02, -0.004)),
			"c": colors[i % colors.size()],
			"ph": randf() * TAU,
			"r": randf_range(1.5, 3.5),
		})


func _process(delta: float) -> void:
	_t += delta
	for f in _flies:
		f["p"] += f["v"] * delta
		if f["p"].y < -0.05:
			f["p"] = Vector2(randf(), 1.05)
		f["p"].x = wrapf(f["p"].x, -0.05, 1.05)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UiTheme.BG)
	draw_circle(size / 2.0, size.length() * 0.45, Color(0.10, 0.12, 0.22, 0.35))
	for f in _flies:
		var p: Vector2 = f["p"] * size + Vector2(sin(_t + f["ph"]) * 12.0, 0)
		var a := 0.35 + 0.35 * sin(_t * 2.0 + f["ph"])
		var c: Color = f["c"]
		draw_circle(p, f["r"] * 3.5, Color(c, a * 0.15))
		draw_circle(p, f["r"], Color(c.lightened(0.4), a))

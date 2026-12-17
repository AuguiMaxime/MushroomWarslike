class_name GameFx
extends Node2D
## Lightweight effects layer: capture rings, beacon shots, sparks and the drag preview.

var game: Game
var _items: Array[Dictionary] = []


func ring(p: Vector2, col: Color, radius: float) -> void:
	_items.append({"kind": 0, "p": p, "col": col, "r": radius, "t": 0.0, "life": 0.6})


func shot(a: Vector2, b: Vector2, col: Color) -> void:
	_items.append({"kind": 1, "p": a, "q": b, "col": col, "t": 0.0, "life": 0.18})


func spark(p: Vector2, col: Color) -> void:
	_items.append({"kind": 2, "p": p, "col": col, "t": 0.0, "life": 0.3})


## Radial burst of glowing particles.
func burst(p: Vector2, col: Color, n := 18, speed := 160.0) -> void:
	for i in n:
		var a := randf() * TAU
		var v := Vector2(cos(a), sin(a)) * speed * randf_range(0.4, 1.0)
		_items.append({"kind": 3, "p": p, "v": v, "col": col, "t": 0.0, "life": randf_range(0.4, 0.75)})


## Floating label that rises and fades.
func text(p: Vector2, s: String, col: Color) -> void:
	_items.append({"kind": 4, "p": p, "s": s, "col": col, "t": 0.0, "life": 1.1})


func _process(delta: float) -> void:
	for i in range(_items.size() - 1, -1, -1):
		_items[i]["t"] += delta
		if _items[i]["kind"] == 3:
			_items[i]["p"] += _items[i]["v"] * delta
			_items[i]["v"] *= 1.0 - minf(1.0, delta * 3.0)
		if _items[i]["t"] >= _items[i]["life"]:
			_items.remove_at(i)
	queue_redraw()


func _draw() -> void:
	for it in _items:
		var k: float = it["t"] / it["life"]
		var col: Color = it["col"]
		match it["kind"]:
			0:
				draw_arc(it["p"], it["r"] * (0.4 + 0.6 * k), 0, TAU, 48, Color(col, 1.0 - k), 4.0 * (1.0 - k) + 1.0, true)
			1:
				draw_line(it["p"], it["q"], Color(col.lightened(0.5), 1.0 - k), 2.5, true)
			2:
				draw_circle(it["p"], 4.0 + 10.0 * k, Color(1, 1, 1, 0.6 * (1.0 - k)))
			3:
				draw_circle(it["p"], 6.0 * (1.0 - k) + 1.0, Color(col, 0.25 * (1.0 - k)))
				draw_circle(it["p"], 2.5 * (1.0 - k) + 0.8, Color(col.lightened(0.5), 1.0 - k))
			4:
				var font := ThemeDB.fallback_font
				var pos: Vector2 = it["p"] + Vector2(-100, -30.0 * k)
				draw_string(font, pos + Vector2(1.5, 1.5), it["s"], HORIZONTAL_ALIGNMENT_CENTER, 200, 20, Color(0, 0, 0, 0.6 * (1.0 - k)))
				draw_string(font, pos, it["s"], HORIZONTAL_ALIGNMENT_CENTER, 200, 20, Color(col.lightened(0.4), 1.0 - k * k))

	if game and game.tutorial != "" and not game.over:
		_draw_tutorial()

	if game and game.is_dragging():
		var col := Game.team_color(Game.PLAYER)
		var end := game.drag_pos()
		var target := game.building_at(end)
		if target:
			end = target.position
		for s in game.drag_sources():
			if s == target:
				continue
			var dir := end - s.position
			if dir.length() < Building.RADIUS:
				continue
			var a := s.position + dir.normalized() * Building.RADIUS
			draw_line(a, end, Color(col, 0.25), 9.0, true)
			draw_line(a, end, Color(col, 0.9), 3.0, true)
		draw_circle(end, 7.0, Color(col, 0.9))


func _draw_tutorial() -> void:
	var src: Building = null
	for b in game.buildings:
		if b.team == Game.PLAYER:
			src = b
			break
	if src == null:
		return
	var t := fmod(Time.get_ticks_msec() / 1000.0, 2.0)
	var col := Color(1, 1, 1)
	var font := ThemeDB.fallback_font
	if game.tutorial == "tap":
		var k := fmod(t, 1.0)
		draw_arc(src.position, Building.RADIUS + 10.0 + 22.0 * k, 0, TAU, 48, Color(col, 0.8 * (1.0 - k)), 3.0, true)
		_finger(src.position + Vector2(10, 14), 0.9 + 0.1 * sin(t * TAU))
		draw_string(font, src.position + Vector2(-120, Building.RADIUS + 46), "Touche ton Nid", HORIZONTAL_ALIGNMENT_CENTER, 240, 22, col)
		return
	# Drag: closest neutral building.
	var dst: Building = null
	for b in game.buildings:
		if b.team == Game.NEUTRAL and (dst == null or b.position.distance_to(src.position) < dst.position.distance_to(src.position)):
			dst = b
	if dst == null:
		return
	var k := clampf((t - 0.3) / 1.2, 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	var p := src.position.lerp(dst.position, k)
	if t > 0.3:
		draw_line(src.position, p, Color(Game.team_color(Game.PLAYER), 0.6), 4.0, true)
	_finger(p + Vector2(10, 14), 1.0 if t < 1.6 else 1.0 - (t - 1.6) / 0.4)
	var mid := (src.position + dst.position) / 2.0
	draw_string(font, mid + Vector2(-140, -30), "Glisse pour attaquer", HORIZONTAL_ALIGNMENT_CENTER, 280, 22, col)


func _finger(p: Vector2, a: float) -> void:
	# Stylized fingertip: soft halo plus a rounded capsule pointing up-left.
	draw_circle(p, 22.0, Color(1, 1, 1, 0.12 * a))
	var tip := p + Vector2(-6, -8)
	draw_line(tip, tip + Vector2(14, 30), Color(1, 1, 1, 0.9 * a), 16.0, true)
	draw_circle(tip, 8.0, Color(1, 1, 1, 0.95 * a))
	draw_circle(tip + Vector2(14, 30), 8.0, Color(1, 1, 1, 0.9 * a))

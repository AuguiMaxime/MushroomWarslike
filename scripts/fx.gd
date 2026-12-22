class_name GameFx
extends Node2D
## Effects layer, drawn additively: shockwaves, turret lasers, impacts, particle bursts,
## transformation implosions. Floating labels, the drag preview and the tutorial hand
## go on a normal-blend overlay child.

var game: Game
var _items: Array[Dictionary] = []
var _overlay: Node2D


func _ready() -> void:
	material = SpaceArt.additive()
	_overlay = Node2D.new()
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)


func ring(p: Vector2, col: Color, radius: float) -> void:
	_items.append({"kind": 0, "p": p, "col": col, "r": radius, "t": 0.0, "life": 0.7})


func shot(a: Vector2, b: Vector2, col: Color) -> void:
	_items.append({"kind": 1, "p": a, "q": b, "col": col, "t": 0.0, "life": 0.22})
	_items.append({"kind": 2, "p": b, "col": col, "t": 0.0, "life": 0.3})


func spark(p: Vector2, col: Color) -> void:
	_items.append({"kind": 2, "p": p, "col": col, "t": 0.0, "life": 0.3})


## Radial burst of glowing particles.
func burst(p: Vector2, col: Color, n := 18, speed := 160.0) -> void:
	for i in n:
		var a := randf() * TAU
		var v := Vector2(cos(a), sin(a)) * speed * randf_range(0.4, 1.0)
		_items.append({"kind": 3, "p": p, "v": v, "col": col, "t": 0.0, "life": randf_range(0.45, 0.85)})


## Particles spiralling into a planet (start of a transformation).
func implode(p: Vector2, col: Color, radius: float) -> void:
	for i in 30:
		_items.append({"kind": 5, "c": p, "a": randf() * TAU, "r": radius * randf_range(0.7, 1.2), "col": col, "t": 0.0, "life": randf_range(0.7, 1.2)})
	_items.append({"kind": 6, "p": p, "col": col, "r": radius, "t": 0.0, "life": 0.8})


## Orbs hitting a planet: a small flash, and debris when it is an attack.
func impact(p: Vector2, col: Color, n: int, friendly: bool) -> void:
	_items.append({"kind": 2, "p": p, "col": col, "t": 0.0, "life": 0.35})
	if not friendly:
		for i in mini(n, 5):
			var a := randf() * TAU
			_items.append({"kind": 3, "p": p, "v": Vector2(cos(a), sin(a)) * randf_range(50, 120), "col": col, "t": 0.0, "life": randf_range(0.25, 0.45)})


## Floating label that rises and fades.
func text(p: Vector2, s: String, col: Color) -> void:
	_items.append({"kind": 4, "p": p, "s": s, "col": col, "t": 0.0, "life": 1.2})


func _process(delta: float) -> void:
	for i in range(_items.size() - 1, -1, -1):
		var it: Dictionary = _items[i]
		it["t"] += delta
		if it["kind"] == 3:
			it["p"] += it["v"] * delta
			it["v"] *= 1.0 - minf(1.0, delta * 2.5)
		if it["t"] >= it["life"]:
			_items.remove_at(i)
	queue_redraw()
	_overlay.queue_redraw()


func _draw() -> void:
	for it in _items:
		var k: float = it["t"] / it["life"]
		var col: Color = it["col"]
		match it["kind"]:
			0:
				var e := 1.0 - pow(1.0 - k, 3.0)
				var r: float = it["r"] * (0.3 + 0.7 * e)
				draw_arc(it["p"], r, 0, TAU, 64, Color(col, 0.25 * (1.0 - k)), 14.0 * (1.0 - k) + 2.0, true)
				draw_arc(it["p"], r, 0, TAU, 64, Color(col.lightened(0.5), 0.9 * (1.0 - k)), 3.0 * (1.0 - k) + 1.0, true)
				if k < 0.3:
					SpaceArt.draw_glow(self, it["p"], it["r"] * 0.9, Color(col, 0.6 * (1.0 - k / 0.3)))
			1:
				var a := 1.0 - k
				draw_line(it["p"], it["q"], Color(col, 0.35 * a), 9.0 * a + 2.0)
				draw_line(it["p"], it["q"], Color(col.lightened(0.7), a), 2.5 * a + 0.5)
				SpaceArt.draw_glow(self, it["p"], 14.0, Color(col, a))
			2:
				SpaceArt.draw_glow(self, it["p"], 10.0 + 22.0 * k, Color(col.lightened(0.4), 0.9 * (1.0 - k)))
			3:
				SpaceArt.draw_glow(self, it["p"], 9.0 * (1.0 - k) + 3.0, Color(col, 0.7 * (1.0 - k)))
				draw_circle(it["p"], 1.8 * (1.0 - k) + 0.6, Color(col.lightened(0.6), 1.0 - k))
			5:
				var e := k * k
				var ang: float = it["a"] + e * 4.0
				var r: float = it["r"] * (1.0 - e)
				var p: Vector2 = it["c"] + Vector2(cos(ang), sin(ang)) * r
				var prev: Vector2 = it["c"] + Vector2(cos(ang - 0.35), sin(ang - 0.35)) * (r + 10.0)
				draw_line(prev, p, Color(col, 0.5 * sin(k * PI)), 2.0)
				SpaceArt.draw_glow(self, p, 6.0, Color(col.lightened(0.4), sin(k * PI)))
			6:
				var r: float = it["r"] * (1.0 - k)
				draw_arc(it["p"], r, 0, TAU, 64, Color(col, 0.5 * sin(k * PI)), 2.0, true)


func _draw_overlay() -> void:
	var ci := _overlay
	var font := SpaceArt.bold_font()
	for it in _items:
		if it["kind"] != 4:
			continue
		var k: float = it["t"] / it["life"]
		var col: Color = it["col"]
		var pos: Vector2 = it["p"] + Vector2(-100, -34.0 * (1.0 - pow(1.0 - k, 2.0)))
		var a := 1.0 - k * k
		ci.draw_string_outline(font, pos, it["s"], HORIZONTAL_ALIGNMENT_CENTER, 200, 20, 6, Color(0, 0, 0, 0.6 * a))
		ci.draw_string(font, pos, it["s"], HORIZONTAL_ALIGNMENT_CENTER, 200, 20, Color(col.lightened(0.45), a))

	if game and game.tutorial != "" and not game.over:
		_draw_tutorial()

	if game and game.is_dragging():
		var col := Game.team_color(Game.PLAYER)
		var end := game.drag_pos()
		var target := game.building_at(end)
		if target:
			end = target.position
		var t := Time.get_ticks_msec() / 1000.0
		for s in game.drag_sources():
			if s == target:
				continue
			var dir := end - s.position
			if dir.length() < Building.RADIUS:
				continue
			var a := s.position + dir.normalized() * Building.RADIUS
			ci.draw_line(a, end, Color(col, 0.18), 10.0, true)
			# Marching chevrons toward the target.
			var seg_len := a.distance_to(end)
			var u := dir.normalized()
			var step := 26.0
			var off := fmod(t * 60.0, step)
			var d := off
			while d < seg_len - 6.0:
				var c := a + u * d
				var side := u.orthogonal() * 6.0
				ci.draw_polyline(PackedVector2Array([c - u * 5.0 + side, c, c - u * 5.0 - side]), Color(col.lightened(0.3), 0.9), 2.5, true)
				d += step
		if target and target.team != Game.PLAYER:
			ci.draw_arc(end, Building.RADIUS + 18.0, 0, TAU, 48, Color(1, 0.45, 0.5, 0.8), 2.5, true)
		ci.draw_circle(end, 6.0, Color(col, 0.9))


func _draw_tutorial() -> void:
	var ci := _overlay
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
		ci.draw_arc(src.position, Building.RADIUS + 10.0 + 22.0 * k, 0, TAU, 48, Color(col, 0.8 * (1.0 - k)), 3.0, true)
		_finger(src.position + Vector2(10, 14), 0.9 + 0.1 * sin(t * TAU))
		ci.draw_string(font, src.position + Vector2(-120, Building.RADIUS + 46), tr("Touche ta planète"), HORIZONTAL_ALIGNMENT_CENTER, 240, 22, col)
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
		ci.draw_line(src.position, p, Color(Game.team_color(Game.PLAYER), 0.6), 4.0, true)
	_finger(p + Vector2(10, 14), 1.0 if t < 1.6 else 1.0 - (t - 1.6) / 0.4)
	var mid := (src.position + dst.position) / 2.0
	ci.draw_string(font, mid + Vector2(-140, -30), tr("Glisse pour attaquer"), HORIZONTAL_ALIGNMENT_CENTER, 280, 22, col)


func _finger(p: Vector2, a: float) -> void:
	var ci := _overlay
	# Stylized fingertip: soft halo plus a rounded capsule pointing up-left.
	ci.draw_circle(p, 22.0, Color(1, 1, 1, 0.12 * a))
	var tip := p + Vector2(-6, -8)
	ci.draw_line(tip, tip + Vector2(14, 30), Color(1, 1, 1, 0.9 * a), 16.0, true)
	ci.draw_circle(tip, 8.0, Color(1, 1, 1, 0.95 * a))
	ci.draw_circle(tip + Vector2(14, 30), 8.0, Color(1, 1, 1, 0.9 * a))

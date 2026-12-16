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


func _process(delta: float) -> void:
	for i in range(_items.size() - 1, -1, -1):
		_items[i]["t"] += delta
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

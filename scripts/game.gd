class_name Game
extends Node2D
## Match controller: map, input, unit streams, morale, effects and win/lose.

const NEUTRAL := 0
const PLAYER := 1
const MAP_SIZE := Vector2(1280, 720)

const TEAM_COLORS := [
	Color(0.62, 0.65, 0.72),  # neutral
	Color(0.15, 0.90, 1.00),  # player
	Color(1.00, 0.28, 0.72),  # AI 1
	Color(1.00, 0.68, 0.15),  # AI 2
	Color(0.55, 1.00, 0.25),  # AI 3
]

# Morale: 0..5 stars. Each star: +25% defense, +5% attack, +10% speed.
const MORALE_MAX := 5.0
const MORALE_DEF_PER_STAR := 0.25
const MORALE_ATK_PER_STAR := 0.05
const MORALE_SPEED_PER_STAR := 0.10
const MORALE_CAPTURE := 0.25
const MORALE_LOSS := -0.35
const MORALE_UPGRADE := 0.15
const MORALE_BEACON_KILL := 0.01

const PRISM_BONUS := 0.15
const PRISM_MAX_COUNTED := 2

const STREAM_CHUNK := 6
const STREAM_INTERVAL := 0.1

# Map: position, team, type, level, starting units.
const LEVEL := [
	[Vector2(130, 360), 1, Building.Type.NEST, 2, 25],
	[Vector2(1150, 140), 2, Building.Type.NEST, 2, 25],
	[Vector2(1150, 580), 3, Building.Type.NEST, 2, 25],
	[Vector2(290, 170), 0, Building.Type.NEST, 1, 6],
	[Vector2(290, 550), 0, Building.Type.NEST, 1, 6],
	[Vector2(450, 360), 0, Building.Type.BEACON, 1, 14],
	[Vector2(620, 130), 0, Building.Type.NEST, 1, 12],
	[Vector2(620, 590), 0, Building.Type.NEST, 1, 12],
	[Vector2(660, 360), 0, Building.Type.PRISM, 1, 22],
	[Vector2(850, 250), 0, Building.Type.NEST, 1, 10],
	[Vector2(850, 470), 0, Building.Type.NEST, 1, 10],
	[Vector2(990, 360), 0, Building.Type.BEACON, 1, 14],
	[Vector2(1000, 60), 0, Building.Type.NEST, 1, 6],
	[Vector2(1000, 660), 0, Building.Type.NEST, 1, 6],
]

var buildings: Array[Building] = []
var send_ratio := 0.5
var morale := {}
var over := false

var _buildings_root: Node2D
var _swarms_root: Node2D
var _fx: GameFx
var _hud: Hud
var _ais: Array[AIController] = []
var _streams: Array[Dictionary] = []
var _stream_timer := 0.0
var _check_timer := 0.0
var _time := 0.0
var _stars: Array[Vector3] = []

# Touch state.
var _dragging := false
var _drag_sources: Array[Building] = []
var _drag_pos := Vector2.ZERO
var _press_pos := Vector2.ZERO


static func team_color(team: int) -> Color:
	return TEAM_COLORS[team]


func _ready() -> void:
	randomize()
	_buildings_root = Node2D.new()
	add_child(_buildings_root)
	_swarms_root = Node2D.new()
	add_child(_swarms_root)
	_fx = GameFx.new()
	_fx.game = self
	add_child(_fx)
	_hud = Hud.new()
	_hud.game = self
	add_child(_hud)
	for i in 90:
		_stars.append(Vector3(randf_range(-400, MAP_SIZE.x + 400), randf_range(-300, MAP_SIZE.y + 300), randf() * TAU))
	get_viewport().size_changed.connect(_center_map)
	_center_map()
	start_match()


func start_match() -> void:
	over = false
	for b in buildings:
		b.queue_free()
	buildings.clear()
	for s in _swarms_root.get_children():
		s.queue_free()
	_streams.clear()
	_cancel_drag()
	morale.clear()
	var teams := {}
	for row in LEVEL:
		var b := Building.new()
		b.position = row[0]
		b.setup(self, row[1], row[2], row[3], row[4])
		_buildings_root.add_child(b)
		buildings.append(b)
		teams[row[1]] = true
	_ais.clear()
	for t: int in teams.keys():
		morale[t] = 0.0
		if t != NEUTRAL and t != PLAYER:
			_ais.append(AIController.new(self, t))
	_hud.on_match_started()


func _center_map() -> void:
	var view := get_viewport_rect().size
	position = ((view - MAP_SIZE) / 2.0).floor()


# --- Rules -----------------------------------------------------------------

func defense_mult(team: int) -> float:
	if team == NEUTRAL:
		return 1.0
	return 1.0 + MORALE_DEF_PER_STAR * stars(team)


func attack_mult(team: int) -> float:
	var prisms := 0
	for b in buildings:
		if b.team == team and b.type == Building.Type.PRISM:
			prisms += 1
	return 1.0 + PRISM_BONUS * mini(prisms, PRISM_MAX_COUNTED) + MORALE_ATK_PER_STAR * stars(team)


func speed_mult(team: int) -> float:
	return 1.0 + MORALE_SPEED_PER_STAR * stars(team)


func stars(team: int) -> int:
	return int(floor(morale.get(team, 0.0)))


func add_morale(team: int, amount: float) -> void:
	if team == NEUTRAL or over:
		return
	morale[team] = clampf(morale.get(team, 0.0) + amount, 0.0, MORALE_MAX)


func on_captured(b: Building, old_team: int) -> void:
	add_morale(b.team, MORALE_CAPTURE)
	add_morale(old_team, MORALE_LOSS)
	fx_ring(b.position, team_color(b.team), Building.RADIUS * 3.0)
	if _hud.popup_building == b:
		_hud.close_popup()


## Sends `count` units from `from` to `to` as a stream of small swarms.
func send_units(from: Building, to: Building, count: int) -> void:
	count = mini(count, int(floor(from.units)))
	if count <= 0 or from == to:
		return
	from.units -= count
	_streams.append({"from": from.position, "to": to, "team": from.team, "left": count, "lane": 0})


func send_ratio_from(from: Building, to: Building) -> void:
	send_units(from, to, maxi(1, int(floor(from.units * send_ratio))) if from.units >= 1.0 else 0)


func find_enemy_swarm_in_range(b: Building, radius: float) -> Swarm:
	var best: Swarm = null
	var best_d := radius * radius
	for s: Swarm in _swarms_root.get_children():
		if s.team == b.team or s.is_queued_for_deletion():
			continue
		var d := s.position.distance_squared_to(b.position)
		if d <= best_d:
			best_d = d
			best = s
	return best


func incoming_enemy_units(b: Building) -> int:
	var n := 0
	for s: Swarm in _swarms_root.get_children():
		if s.target == b and s.team != b.team:
			n += s.count
	for st in _streams:
		if st["to"] == b and st["team"] != b.team:
			n += st["left"]
	return n


func team_total_units(team: int) -> int:
	var n := 0.0
	for b in buildings:
		if b.team == team:
			n += b.units
	for s: Swarm in _swarms_root.get_children():
		if s.team == team:
			n += s.count
	for st in _streams:
		if st["team"] == team:
			n += st["left"]
	return int(n)


func playing_teams() -> Array[int]:
	var res: Array[int] = []
	for t: int in morale.keys():
		if t != NEUTRAL and _is_alive(t):
			res.append(t)
	return res


func _is_alive(team: int) -> bool:
	for b in buildings:
		if b.team == team:
			return true
	for s: Swarm in _swarms_root.get_children():
		if s.team == team:
			return true
	for st in _streams:
		if st["team"] == team:
			return true
	return false


# --- Loop ------------------------------------------------------------------

func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	if over:
		return
	_stream_timer -= delta
	if _stream_timer <= 0.0:
		_stream_timer = STREAM_INTERVAL
		_emit_streams()
	for ai in _ais:
		ai.update(delta)
	_check_timer -= delta
	if _check_timer <= 0.0:
		_check_timer = 0.5
		_check_end()


func _emit_streams() -> void:
	for i in range(_streams.size() - 1, -1, -1):
		var st: Dictionary = _streams[i]
		var to: Building = st["to"]
		if not is_instance_valid(to):
			_streams.remove_at(i)
			continue
		var n := mini(STREAM_CHUNK, st["left"])
		st["left"] -= n
		var lane: int = st["lane"]
		st["lane"] = lane + 1
		var lateral: float = [0.0, -10.0, 10.0][lane % 3]
		var s := Swarm.new()
		s.setup(self, st["team"], n, st["from"], to, lateral)
		_swarms_root.add_child(s)
		if st["left"] <= 0:
			_streams.remove_at(i)


func _check_end() -> void:
	var alive := playing_teams()
	if not alive.has(PLAYER):
		over = true
		_hud.show_end(false)
	elif alive.size() == 1:
		over = true
		_hud.show_end(true)


# --- Input -----------------------------------------------------------------

func building_at(p: Vector2, slack := 14.0) -> Building:
	var best: Building = null
	var best_d := INF
	for b in buildings:
		var d := b.position.distance_to(p)
		if d <= Building.RADIUS + slack and d < best_d:
			best_d = d
			best = b
	return best


func _unhandled_input(event: InputEvent) -> void:
	if over:
		return
	if event is InputEventScreenTouch:
		if event.index != 0:
			return
		if event.pressed and _hud.is_over_ui(event.position):
			return
		var p := to_local(get_canvas_transform().affine_inverse() * event.position)
		if event.pressed:
			_on_press(p)
		else:
			_on_release(p)
	elif event is InputEventScreenDrag:
		if event.index != 0 or not _dragging:
			return
		_on_drag(to_local(get_canvas_transform().affine_inverse() * event.position))


func _on_press(p: Vector2) -> void:
	_hud.close_popup()
	var b := building_at(p)
	if b and b.team == PLAYER:
		_dragging = true
		_drag_sources = [b]
		b.selected = true
		_drag_pos = p
		_press_pos = p


func _on_drag(p: Vector2) -> void:
	_drag_pos = p
	for b in buildings:
		b.highlighted = false
	var b := building_at(p)
	if b == null:
		return
	if b.team == PLAYER and not _drag_sources.has(b):
		_drag_sources.append(b)
		b.selected = true
	elif not _drag_sources.has(b):
		b.highlighted = true


func _on_release(p: Vector2) -> void:
	if not _dragging:
		return
	var target := building_at(p)
	var is_tap := p.distance_to(_press_pos) < 18.0 and _drag_sources.size() == 1 and target == _drag_sources[0]
	if is_tap:
		_hud.open_popup(target)
	elif target:
		for s in _drag_sources:
			if s != target and s.team == PLAYER:
				send_ratio_from(s, target)
	_cancel_drag()


func _cancel_drag() -> void:
	_dragging = false
	for b in buildings:
		b.selected = false
		b.highlighted = false
	_drag_sources.clear()


func is_dragging() -> bool:
	return _dragging


func drag_sources() -> Array[Building]:
	return _drag_sources


func drag_pos() -> Vector2:
	return _drag_pos


# --- Effects ---------------------------------------------------------------

func fx_ring(p: Vector2, col: Color, radius: float) -> void:
	_fx.ring(p, col, radius)


func fx_shot(a: Vector2, b: Vector2, col: Color) -> void:
	_fx.shot(a, b, col)


func fx_spark(p: Vector2, col: Color) -> void:
	_fx.spark(p, col)


func _draw() -> void:
	var view := get_viewport_rect().size
	draw_rect(Rect2(-position, view), Color(0.03, 0.04, 0.08))
	# Faint map vignette.
	draw_circle(MAP_SIZE / 2.0, 620.0, Color(0.10, 0.12, 0.22, 0.35))
	draw_circle(MAP_SIZE / 2.0, 420.0, Color(0.12, 0.14, 0.26, 0.25))
	for s in _stars:
		var a := 0.15 + 0.25 * (0.5 + 0.5 * sin(_time * 1.3 + s.z))
		draw_circle(Vector2(s.x, s.y), 1.6, Color(0.8, 0.95, 1.0, a))

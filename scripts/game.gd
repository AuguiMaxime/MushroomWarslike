class_name Game
extends Node2D
## Match controller: map, camera, input, orb streams, morale, alliances, effects and
## win/lose. The match comes from App.current (a campaign level or a skirmish).
## Win: destroy every enemy (owning the whole map does it too).

signal ended(victory: bool, stars: int, time: float)

const NEUTRAL := 0
const PLAYER := 1
## Default map size; generated maps are bigger (config "size").
const MAP_SIZE := Vector2(1280, 720)
## Map height shown at the comfortable zoom (what the hand-made levels fit in).
const VIEW_HEIGHT := 720.0
const MAX_ZOOM_FACTOR := 1.7
const EDGE_SCROLL := 70.0

const TEAM_COLORS := [
	Color(0.62, 0.65, 0.72),  # neutral
	Color(0.15, 0.90, 1.00),  # player
	Color(1.00, 0.28, 0.72),  # AI 2
	Color(1.00, 0.68, 0.15),  # AI 3
	Color(0.55, 1.00, 0.25),  # AI 4
]

# Morale: 0..5 stars. Each star: +12% defense, +5% attack, +10% speed.
const MORALE_MAX := 5.0
const MORALE_DEF_PER_STAR := 0.12
const MORALE_ATK_PER_STAR := 0.05
const MORALE_SPEED_PER_STAR := 0.10
const MORALE_CAPTURE := 0.25
const MORALE_LOSS := -0.35
const MORALE_UPGRADE := 0.15
const MORALE_BEACON_KILL := 0.01

## The two best Mars planets of a team boost all its orbs (see Building.PRISM_*).
const PRISM_MAX_COUNTED := 2

const STREAM_CHUNK := 6
const STREAM_INTERVAL := 0.1

var config: Dictionary
var buildings: Array[Building] = []
var send_ratio := 0.5
var morale := {}
var alliance := {}
var over := false
var elapsed := 0.0
var show_ranges := true
## Active tutorial gesture: "drag", "tap" or "" once done.
var tutorial := ""
var map_size := MAP_SIZE

var _buildings_root: Node2D
var _swarms_root: Node2D
var _fx: GameFx
var _hud: Hud
var _ais: Array[AIController] = []
var _streams: Array[Dictionary] = []
var _stream_timer := 0.0
var _check_timer := 0.0
var _time := 0.0
var _space: SpaceBackground
var _base_pos := Vector2.ZERO
var _shake := 0.0

# Camera: map point at the screen centre, and zoom (screen px per map unit).
var _cam := MAP_SIZE / 2.0
var _zoom := 1.0
var _cam_target := Vector2.ZERO
var _cam_intro := 0.0

# Touch state.
var _dragging := false
var _drag_sources: Array[Building] = []
var _drag_pos := Vector2.ZERO
var _press_pos := Vector2.ZERO
var _drag_screen := Vector2.ZERO
var _touches := {}
var _panning := false
var _pinch_dist := 0.0
var _pinch_zoom := 1.0


static func team_color(team: int) -> Color:
	return TEAM_COLORS[team]


func _ready() -> void:
	randomize()
	_space = SpaceBackground.new()
	_space.intensity = 0.8
	add_child(_space)
	_buildings_root = Node2D.new()
	add_child(_buildings_root)
	_swarms_root = Node2D.new()
	_swarms_root.material = SpaceArt.additive()
	add_child(_swarms_root)
	_fx = GameFx.new()
	_fx.game = self
	add_child(_fx)
	_hud = Hud.new()
	_hud.game = self
	add_child(_hud)
	get_viewport().size_changed.connect(_apply_camera)
	var cfg: Dictionary = App.current
	if cfg.is_empty():
		cfg = Levels.build(0)
		App.current = cfg
	start_match(cfg)


func start_match(cfg: Dictionary) -> void:
	config = cfg
	over = false
	tutorial = cfg.get("tutorial", "")
	map_size = cfg.get("size", MAP_SIZE)
	elapsed = 0.0
	Engine.time_scale = 1.0
	for b in buildings:
		b.queue_free()
	buildings.clear()
	for s in _swarms_root.get_children():
		s.queue_free()
	_streams.clear()
	_cancel_drag()
	morale.clear()
	alliance.clear()
	var teams := {}
	for row in cfg["buildings"]:
		var b := Building.new()
		b.position = row[0]
		b.setup(self, row[1], row[2], row[3], row[4])
		_buildings_root.add_child(b)
		buildings.append(b)
		teams[row[1]] = true
	var allies: Dictionary = cfg.get("allies", {})
	_ais.clear()
	for t: int in teams.keys():
		morale[t] = 0.0
		alliance[t] = allies.get(t, 100 + t)
	var ai: Dictionary = cfg.get("ai", {})
	for t: int in ai.keys():
		if teams.has(t):
			_ais.append(AIController.new(self, t, ai[t]))
	_reset_camera()
	_hud.on_match_started()


# --- Camera ----------------------------------------------------------------

func _comfort_zoom() -> float:
	return get_viewport_rect().size.y / VIEW_HEIGHT


func _fit_zoom() -> float:
	var view := get_viewport_rect().size
	return minf(view.x / map_size.x, view.y / map_size.y)


func _min_zoom() -> float:
	return minf(_fit_zoom(), _comfort_zoom())


func _max_zoom() -> float:
	return _comfort_zoom() * MAX_ZOOM_FACTOR


## Starts on the player's home planet, then glides to the match view.
func _reset_camera() -> void:
	_zoom = maxf(_fit_zoom(), _comfort_zoom() * 0.8)
	_zoom = minf(_zoom, _max_zoom())
	var home := map_size / 2.0
	for b in buildings:
		if b.team == PLAYER:
			home = b.position
			break
	_cam_target = _clamped_cam(home.lerp(map_size / 2.0, 0.35), _zoom)
	_cam = _clamped_cam(home, _zoom * 1.25)
	_cam_intro = 1.0
	_apply_camera()


func _clamped_cam(c: Vector2, z: float) -> Vector2:
	var half := get_viewport_rect().size / z / 2.0
	var margin := 90.0
	var res := c
	for axis in 2:
		var lo: float = half[axis] - margin
		var hi: float = map_size[axis] - half[axis] + margin
		res[axis] = map_size[axis] / 2.0 if lo > hi else clampf(c[axis], lo, hi)
	return res


func _apply_camera() -> void:
	_zoom = clampf(_zoom, _min_zoom(), _max_zoom())
	_cam = _clamped_cam(_cam, _zoom)
	var view := get_viewport_rect().size
	scale = Vector2(_zoom, _zoom)
	_base_pos = view / 2.0 - _cam * _zoom
	position = _base_pos
	if _space:
		_space.cam = _cam
		_space.zoom = _zoom / _comfort_zoom()


## Zooms keeping the map point under `screen` fixed.
func _zoom_at(screen: Vector2, new_zoom: float) -> void:
	var before := _to_map(screen)
	_zoom = clampf(new_zoom, _min_zoom(), _max_zoom())
	var view := get_viewport_rect().size
	_cam = before - (screen - view / 2.0) / _zoom
	_cam_intro = 0.0
	_apply_camera()


func _update_camera(delta: float) -> void:
	if _cam_intro > 0.0:
		_cam_intro = maxf(0.0, _cam_intro - delta * 0.8)
		_cam = _cam.lerp(_cam_target, minf(1.0, delta * 2.5))
	# Dragging toward a screen edge scrolls the map.
	if _dragging:
		var view := get_viewport_rect().size
		var push := Vector2.ZERO
		for axis in 2:
			if _drag_screen[axis] < EDGE_SCROLL:
				push[axis] = -(1.0 - _drag_screen[axis] / EDGE_SCROLL)
			elif _drag_screen[axis] > view[axis] - EDGE_SCROLL:
				push[axis] = 1.0 - (view[axis] - _drag_screen[axis]) / EDGE_SCROLL
		if push != Vector2.ZERO:
			_cam += push * 700.0 * delta / _zoom
			_apply_camera()
			_on_drag(_to_map(_drag_screen))
	_apply_camera()


# --- Rules -----------------------------------------------------------------

func are_allies(a: int, b: int) -> bool:
	if a == NEUTRAL or b == NEUTRAL:
		return false
	return a == b or alliance.get(a, a) == alliance.get(b, b)


func are_enemies(a: int, b: int) -> bool:
	return not are_allies(a, b)


func defense_mult(team: int) -> float:
	if team == NEUTRAL:
		return 1.0
	return 1.0 + _prism_bonus(team, false) + MORALE_DEF_PER_STAR * stars(team)


func attack_mult(team: int) -> float:
	return 1.0 + _prism_bonus(team, true) + MORALE_ATK_PER_STAR * stars(team)


## Orbs of a team with Mars planets shrug off part of the turret fire.
func armor_mult(team: int) -> float:
	if team == NEUTRAL:
		return 1.0
	return 1.0 + _prism_bonus(team, true)


## Sum of the bonuses of the team's best Mars planets (PRISM_MAX_COUNTED of them).
## Upgrading a Mars raises its bonus without limit.
func _prism_bonus(team: int, attack: bool) -> float:
	var vals: Array[float] = []
	for b in buildings:
		if b.team == team and b.type == Building.Type.PRISM:
			vals.append(b.prism_attack_at(b.level) if attack else b.prism_defense_at(b.level))
	vals.sort()
	vals.reverse()
	var total := 0.0
	for i in mini(vals.size(), PRISM_MAX_COUNTED):
		total += vals[i]
	return total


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
	_fx.burst(b.position, team_color(b.team), 24, 190.0)
	if b.team == PLAYER:
		Audio.play("capture")
	elif old_team == PLAYER:
		Audio.play("lost")
		App.vibrate(40)
		_shake = maxf(_shake, 0.35)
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
	if from.units < 1.0:
		return
	send_units(from, to, maxi(1, int(floor(from.units * send_ratio))))


func find_enemy_swarm_in_range(b: Building, radius: float) -> Swarm:
	var best: Swarm = null
	var best_d := radius * radius
	for s: Swarm in _swarms_root.get_children():
		if not are_enemies(s.team, b.team) or s.is_queued_for_deletion():
			continue
		var d := s.position.distance_squared_to(b.position)
		if d <= best_d:
			best_d = d
			best = s
	return best


func incoming_enemy_units(b: Building) -> int:
	var n := 0
	for s: Swarm in _swarms_root.get_children():
		if s.target == b and are_enemies(s.team, b.team):
			n += s.count
	for st in _streams:
		if st["to"] == b and are_enemies(st["team"], b.team):
			n += st["left"]
	return n


func incoming_units_from(b: Building, team: int) -> int:
	var n := 0
	for s: Swarm in _swarms_root.get_children():
		if s.target == b and s.team == team:
			n += s.count
	for st in _streams:
		if st["to"] == b and st["team"] == team:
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
	_update_camera(delta)
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta)
		var amp := 10.0 * _shake * _shake
		position = _base_pos + Vector2(randf_range(-amp, amp), randf_range(-amp, amp))
	else:
		position = _base_pos
	if over:
		return
	elapsed += delta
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
		var lateral: float = [0.0, -14.0, 14.0][lane % 3]
		var s := Swarm.new()
		s.setup(self, st["team"], n, st["from"], to, lateral)
		_swarms_root.add_child(s)
		if st["left"] <= 0:
			_streams.remove_at(i)


func _check_end() -> void:
	var alive := playing_teams()
	if not alive.has(PLAYER):
		_finish(false)
		return
	for t in alive:
		if are_enemies(t, PLAYER):
			return
	_finish(true)


func _finish(victory: bool) -> void:
	over = true
	Engine.time_scale = 1.0
	_cancel_drag()
	var earned := 0
	if victory:
		var par: Array = config.get("par", [INF, INF])
		earned = 1
		if elapsed <= par[1]:
			earned = 2
		if elapsed <= par[0]:
			earned = 3
	var best := App.record_result(victory, earned)
	Audio.play("victory" if victory else "defeat")
	App.vibrate(120 if victory else 250)
	_hud.show_end(victory, earned, elapsed, best)
	ended.emit(victory, earned, elapsed)


# --- Input -----------------------------------------------------------------

func building_at(p: Vector2, slack := 18.0) -> Building:
	var best: Building = null
	var best_d := INF
	for b in buildings:
		var d := b.position.distance_to(p)
		if d <= Building.RADIUS + slack and d < best_d:
			best_d = d
			best = b
	return best


func _to_map(screen: Vector2) -> Vector2:
	return (get_canvas_transform() * get_global_transform()).affine_inverse() * screen


func _unhandled_input(event: InputEvent) -> void:
	if over or get_tree().paused:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_at(event.position, _zoom * 1.1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_at(event.position, _zoom / 1.1)
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _touches.is_empty() and _hud.is_over_ui(event.position):
				return
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		if _touches.size() >= 2:
			_start_pinch()
			return
		if _pinch_dist > 0.0:
			# Lifting one finger of a pinch ends it without sending anything.
			if _touches.is_empty():
				_pinch_dist = 0.0
			return
		var p := _to_map(event.position)
		_drag_screen = event.position
		if event.pressed:
			_on_press(p)
		else:
			_panning = false
			_on_release(p)
	elif event is InputEventScreenDrag:
		if not _touches.has(event.index):
			return
		_touches[event.index] = event.position
		if _pinch_dist > 0.0:
			_update_pinch()
			return
		if _panning:
			_cam -= event.relative / _zoom
			_cam_intro = 0.0
			_apply_camera()
			return
		if not _dragging:
			return
		_drag_screen = event.position
		_on_drag(_to_map(event.position))


func _start_pinch() -> void:
	_cancel_drag()
	_panning = false
	var pts: Array = _touches.values()
	_pinch_dist = maxf(1.0, (pts[0] as Vector2).distance_to(pts[1]))
	_pinch_zoom = _zoom


func _update_pinch() -> void:
	var pts: Array = _touches.values()
	if pts.size() < 2:
		return
	var a: Vector2 = pts[0]
	var b: Vector2 = pts[1]
	_zoom_at((a + b) / 2.0, _pinch_zoom * a.distance_to(b) / _pinch_dist)


func _on_press(p: Vector2) -> void:
	_hud.close_popup()
	var b := building_at(p)
	if b and b.team == PLAYER:
		_dragging = true
		_drag_sources = [b]
		b.selected = true
		_drag_pos = p
		_press_pos = p
	else:
		# Empty space or someone else's planet: one finger pans the map.
		_panning = true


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
		Audio.play("click")
		if tutorial == "tap":
			tutorial = ""
	elif target and target.is_capturable():
		var sent := false
		# The last building of the drag path is the target, even if it is ours.
		for s in _drag_sources:
			if s != target and s.team == PLAYER and s.units >= 1.0:
				send_ratio_from(s, target)
				sent = true
		if sent:
			if tutorial == "drag":
				tutorial = ""
			Audio.play("send")
			App.vibrate(15)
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


func fx_text(p: Vector2, text: String, col: Color) -> void:
	_fx.text(p, text, col)


func fx_burst(p: Vector2, col: Color, n := 18, speed := 160.0) -> void:
	_fx.burst(p, col, n, speed)


func fx_implode(p: Vector2, col: Color, radius: float) -> void:
	_fx.implode(p, col, radius)


func fx_impact(p: Vector2, col: Color, n: int, friendly: bool) -> void:
	_fx.impact(p, col, n, friendly)

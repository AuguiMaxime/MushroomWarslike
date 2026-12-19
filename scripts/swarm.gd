class_name Swarm
extends Node2D
## A small group of glowing orbs flying from one planet to another along a curved
## path, leaving a comet trail. Drawn additively (its parent has an additive material).

const SPEED := 115.0
const TRAIL_POINTS := 14
const TRAIL_STEP := 0.025

var game: Game
var team: int = 0
var count: int = 0
var target: Building

var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _length := 1.0
var _travel := 0.0
var _bulge := 0.0
var _perp := Vector2.ZERO
var _orbs: Array[Vector3] = []
var _trail := PackedVector2Array()
var _trail_timer := 0.0
var _time := 0.0
var _dir := Vector2.RIGHT


func setup(p_game: Game, p_team: int, p_count: int, from: Vector2, p_target: Building, lateral: float) -> void:
	game = p_game
	team = p_team
	count = p_count
	target = p_target
	use_parent_material = true
	var dir := (p_target.position - from).normalized()
	_from = from + dir * Building.RADIUS * 0.8
	_to = p_target.position
	_length = maxf(1.0, _from.distance_to(_to))
	_perp = dir.orthogonal()
	# Streams fan out in arcs, longer trips arc wider.
	_bulge = lateral * (1.0 + _length / 260.0) + randf_range(-6.0, 6.0)
	_dir = dir
	position = _from
	for i in count:
		# x, y: resting offset; z: phase of the orb's own little orbit.
		_orbs.append(Vector3(randf_range(-7, 7), randf_range(-7, 7), randf() * TAU))
	_trail.append(position)


var _armor_left := 0.0


## Takes `n` points of turret damage. Mars planets armour their owner's orbs: the
## damage is divided by the team's Mars bonus (fractions carry over between hits).
func hit(n: int) -> void:
	_armor_left += n / game.armor_mult(team)
	var lost := int(floor(_armor_left))
	_armor_left -= lost
	count -= lost
	game.fx_spark(position, Game.team_color(team))
	if count <= 0:
		queue_free()
	elif _orbs.size() > count:
		_orbs.resize(count)


func _path(k: float) -> Vector2:
	return _from.lerp(_to, k) + _perp * _bulge * sin(PI * k)


func _process(delta: float) -> void:
	_time += delta
	if not is_instance_valid(target):
		queue_free()
		return
	_travel += SPEED * game.speed_mult(team) * delta
	if _travel >= _length - Building.RADIUS * 0.6:
		var col := Game.team_color(team)
		game.fx_impact(position, col, count, game.are_allies(team, target.team) and target.team == team)
		target.receive(team, count, game.attack_mult(team))
		queue_free()
		return
	var k := _travel / _length
	var p := _path(k)
	var d := p - position
	if d.length_squared() > 0.0001:
		_dir = d.normalized()
	position = p
	_trail_timer -= delta
	if _trail_timer <= 0.0:
		_trail_timer = TRAIL_STEP
		_trail.insert(0, position)
		if _trail.size() > TRAIL_POINTS:
			_trail.resize(TRAIL_POINTS)
	else:
		_trail[0] = position
	queue_redraw()


func _draw() -> void:
	var col := Game.team_color(team)
	var hot := col.lightened(0.55)
	var n := _trail.size()
	# Comet tail of the whole group: fading, tapering segments.
	if n >= 2:
		var w := 5.0 + 1.2 * mini(count, 6)
		for i in n - 1:
			var a := 1.0 - float(i) / (n - 1)
			var p0 := _trail[i] - position
			var p1 := _trail[i + 1] - position
			draw_line(p0, p1, Color(col, 0.16 * a), w * a + 1.0)
			draw_line(p0, p1, Color(hot, 0.35 * a * a), 2.0 * a + 0.5)
	SpaceArt.draw_glow(self, Vector2.ZERO, 16.0 + 2.0 * mini(count, 6), Color(col, 0.45))
	for i in _orbs.size():
		var o: Vector3 = _orbs[i]
		var swirl := Vector2(cos(_time * 6.0 + o.z), sin(_time * 6.0 + o.z)) * 3.0
		var p := Vector2(o.x, o.y) + swirl
		draw_line(p, p - _dir * 12.0, Color(col, 0.35), 3.0)
		SpaceArt.draw_glow(self, p, 11.0, Color(col, 0.95))
		draw_circle(p, 2.8, hot)

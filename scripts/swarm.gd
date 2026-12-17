class_name Swarm
extends Node2D
## A small group of fireflies flying from one building to another.

const SPEED := 115.0

var game: Game
var team: int = 0
var count: int = 0
var target: Building
var _offsets: Array[Vector2] = []
var _time := 0.0
var _lateral := Vector2.ZERO
var _dir := Vector2.RIGHT


func setup(p_game: Game, p_team: int, p_count: int, from: Vector2, p_target: Building, lateral: float) -> void:
	game = p_game
	team = p_team
	count = p_count
	target = p_target
	var dir := (p_target.position - from).normalized()
	_lateral = dir.orthogonal() * lateral
	position = from + dir * Building.RADIUS + _lateral
	for i in count:
		_offsets.append(Vector2(randf_range(-9, 9), randf_range(-9, 9)))


func hit(n: int) -> void:
	count -= n
	game.fx_spark(position, Game.team_color(team))
	if count <= 0:
		queue_free()
	elif _offsets.size() > count:
		_offsets.resize(count)


func _process(delta: float) -> void:
	_time += delta
	if not is_instance_valid(target):
		queue_free()
		return
	# Lateral offset fades out as the swarm approaches, so streams converge on the target.
	var to_target := target.position - position
	var dist := to_target.length()
	var step := SPEED * game.speed_mult(team) * delta
	if dist <= Building.RADIUS * 0.6 + step:
		target.receive(team, count, game.attack_mult(team))
		queue_free()
		return
	_dir = to_target / dist
	position += _dir * step
	queue_redraw()


func _draw() -> void:
	var col := Game.team_color(team)
	for i in _offsets.size():
		var o: Vector2 = _offsets[i]
		var wobble := Vector2(sin(_time * 9.0 + i), cos(_time * 7.0 + i * 1.7)) * 1.5
		var p := o + wobble
		draw_line(p, p - _dir * 11.0, Color(col, 0.25), 3.0, true)
		draw_circle(p, 6.0, Color(col, 0.2))
		draw_circle(p, 3.0, col.lightened(0.45))

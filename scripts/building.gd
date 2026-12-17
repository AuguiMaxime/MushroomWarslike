class_name Building
extends Node2D
## A capturable structure: Nest (produces), Beacon (shoots), Prism (global attack bonus).

enum Type { NEST, BEACON, PRISM }

const RADIUS := 34.0
const TYPE_NAMES := ["Nid", "Phare", "Prisme"]

const MAX_LEVEL := 4
const NEST_CAPACITY := [30, 50, 80, 120]
const NEST_PRODUCTION := [1.0, 1.5, 2.0, 2.5]
const NEST_DEFENSE := [1.0, 1.1, 1.2, 1.3]
const BEACON_CAPACITY := [20, 35, 50, 70]
const BEACON_DEFENSE := [1.5, 1.75, 2.0, 2.25]
const BEACON_RANGE := [150.0, 190.0, 230.0, 270.0]
const BEACON_INTERVAL := [0.9, 0.65, 0.45, 0.35]
const PRISM_CAPACITY := 20
## Cost to go from level N to N+1: each upgrade costs more.
const UPGRADE_COST := [10, 20, 30]
const CONVERT_COST := 15
const OVERFLOW_DECAY := 2.0

var game: Game
var team: int = 0
var type: int = Type.NEST
var level: int = 1
var units: float = 10.0
var selected := false
var highlighted := false

var _fire_cd := 0.0
var _time := 0.0
var _flash := 0.0
var _pop := 0.0
var _prev_col := Color.WHITE
var _col_t := 1.0
var _shown_units := 0.0
var _seed := randf() * TAU


func setup(p_game: Game, p_team: int, p_type: int, p_level: int, p_units: float) -> void:
	game = p_game
	team = p_team
	type = p_type
	level = p_level
	units = p_units
	_shown_units = p_units


func capacity() -> int:
	match type:
		Type.NEST:
			return NEST_CAPACITY[level - 1]
		Type.BEACON:
			return BEACON_CAPACITY[level - 1]
	return PRISM_CAPACITY


func production() -> float:
	if team == Game.NEUTRAL or type != Type.NEST:
		return 0.0
	return NEST_PRODUCTION[level - 1]


func defense() -> float:
	match type:
		Type.NEST:
			return NEST_DEFENSE[level - 1]
		Type.BEACON:
			return BEACON_DEFENSE[level - 1]
	return 1.0


func beacon_range() -> float:
	return BEACON_RANGE[level - 1]


func can_upgrade() -> bool:
	return type != Type.PRISM and level < MAX_LEVEL


func upgrade_cost() -> int:
	return UPGRADE_COST[level - 1] if level < MAX_LEVEL else 0


func try_upgrade() -> bool:
	if not can_upgrade() or units < upgrade_cost():
		return false
	units -= upgrade_cost()
	level += 1
	_flash = 1.0
	_pop = 1.0
	game.fx_text(position + Vector2(0, -RADIUS - 18), "Niveau %d" % level, Game.team_color(team))
	if team == Game.PLAYER:
		Audio.play("upgrade")
	game.add_morale(team, Game.MORALE_UPGRADE)
	game.fx_ring(position, Game.team_color(team), RADIUS * 2.2)
	return true


func try_convert(new_type: int) -> bool:
	if new_type == type or units < CONVERT_COST:
		return false
	units -= CONVERT_COST
	type = new_type
	level = 1
	_flash = 1.0
	_pop = 1.0
	game.fx_text(position + Vector2(0, -RADIUS - 18), TYPE_NAMES[type], Game.team_color(team))
	if team == Game.PLAYER:
		Audio.play("upgrade")
	game.fx_ring(position, Game.team_color(team), RADIUS * 2.2)
	return true


## Resolves units arriving at this building.
func receive(from_team: int, count: int, attack_mult: float) -> void:
	if from_team == team or game.are_allies(from_team, team):
		units += count
		return
	var attack := count * attack_mult
	var def_mult := defense() * game.defense_mult(team)
	var def := units * def_mult
	if attack > def:
		var old_team := team
		_prev_col = Game.team_color(old_team)
		_col_t = 0.0
		_pop = 1.0
		team = from_team
		units = (attack - def) / attack_mult
		_flash = 1.0
		game.on_captured(self, old_team)
	else:
		units = (def - attack) / def_mult
		_flash = maxf(_flash, 0.35)
		_pop = maxf(_pop, 0.35)


func _process(delta: float) -> void:
	_time += delta
	_flash = maxf(0.0, _flash - delta * 2.5)
	_pop = maxf(0.0, _pop - delta * 2.2)
	_col_t = minf(1.0, _col_t + delta * 3.0)
	# Displayed count eases toward the real one so big changes roll visibly.
	_shown_units = lerpf(_shown_units, units, minf(1.0, delta * 12.0))
	if absf(_shown_units - units) < 0.5:
		_shown_units = units
	var cap := capacity()
	if units < cap:
		units = minf(cap, units + production() * delta)
	elif units > cap:
		units = maxf(cap, units - OVERFLOW_DECAY * delta)

	if type == Type.BEACON and team != Game.NEUTRAL:
		_fire_cd -= delta
		if _fire_cd <= 0.0:
			var target := game.find_enemy_swarm_in_range(self, beacon_range())
			if target:
				_fire_cd = BEACON_INTERVAL[level - 1]
				game.fx_shot(position, target.position, Game.team_color(team))
				if team == Game.PLAYER:
					Audio.play("shot", -10.0, 0.12)
				target.hit(1)
				game.add_morale(team, Game.MORALE_BEACON_KILL)
			else:
				_fire_cd = 0.1
	queue_redraw()


func _draw() -> void:
	var col := _prev_col.lerp(Game.team_color(team), _col_t)
	var pulse := 0.5 + 0.5 * sin(_time * 2.2 + _seed)
	var bounce := 1.0 + 0.22 * _pop * sin(_pop * 9.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(bounce, bounce))

	# Soft glow halo (stacked translucent circles).
	var glow := 0.10 + 0.05 * pulse + 0.35 * _flash
	for i in 6:
		var r := RADIUS * (2.1 - i * 0.18)
		draw_circle(Vector2.ZERO, r, Color(col, glow * (0.25 + i * 0.12)))

	if type == Type.BEACON and team == Game.PLAYER and game.show_ranges:
		draw_arc(Vector2.ZERO, beacon_range(), 0, TAU, 64, Color(col, 0.12), 1.5, true)

	var body := col.darkened(0.65)
	var edge := col.lightened(0.25 + 0.5 * _flash)
	match type:
		Type.NEST:
			var pts := _poly(6, RADIUS, PI / 6.0)
			draw_colored_polygon(pts, body)
			draw_polyline(_closed(pts), edge, 3.0, true)
		Type.BEACON:
			var pts := _poly(4, RADIUS * 1.12, 0.0)
			draw_colored_polygon(pts, body)
			draw_polyline(_closed(pts), edge, 3.0, true)
			draw_circle(Vector2(0, -RADIUS * 1.12), 4.0 + 2.0 * pulse, Color(col.lightened(0.6), 0.9))
		Type.PRISM:
			var spin := _time * 0.6
			var outer := _poly(3, RADIUS * 1.1, spin)
			var inner := _poly(3, RADIUS * 0.75, -spin + PI)
			draw_colored_polygon(outer, body)
			draw_polyline(_closed(outer), edge, 3.0, true)
			draw_polyline(_closed(inner), Color(edge, 0.7), 2.0, true)

	# Fill gauge: garrison compared to capacity.
	if team != Game.NEUTRAL:
		var fill := clampf(units / float(capacity()), 0.0, 1.0)
		draw_arc(Vector2.ZERO, RADIUS + 5.0, -PI / 2.0, -PI / 2.0 + TAU, 48, Color(col, 0.12), 3.0, true)
		if fill > 0.01:
			draw_arc(Vector2.ZERO, RADIUS + 5.0, -PI / 2.0, -PI / 2.0 + TAU * fill, 48, Color(col, 0.55 if fill < 1.0 else 0.9), 3.0, true)

	# Level pips.
	if type != Type.PRISM:
		for i in level:
			var x := (i - (level - 1) / 2.0) * 11.0
			draw_circle(Vector2(x, RADIUS + 12.0), 3.5, edge)

	if selected or highlighted:
		var ring := Color(1, 1, 1, 0.85 if selected else 0.45)
		draw_arc(Vector2.ZERO, RADIUS + 9.0 + 2.0 * pulse, 0, TAU, 48, ring, 2.5, true)

	var font := ThemeDB.fallback_font
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var text := str(int(floor(_shown_units)))
	var size := 22
	var w := 80.0
	draw_string(font, Vector2(-w / 2.0 + 1.5, 9.5), text, HORIZONTAL_ALIGNMENT_CENTER, w, size, Color(0, 0, 0, 0.6))
	draw_string(font, Vector2(-w / 2.0, 8.0), text, HORIZONTAL_ALIGNMENT_CENTER, w, size, Color.WHITE)


func _poly(sides: int, r: float, rot: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in sides:
		var a := rot + TAU * i / sides - PI / 2.0
		pts.append(Vector2(cos(a), sin(a)) * r)
	return pts


func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var c := pts.duplicate()
	c.append(pts[0])
	return c

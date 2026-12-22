class_name Building
extends Node2D
## A capturable planet. Earth-like (NEST) produces orbs, Jupiter-like (BEACON) is a
## turret, Mars-like (PRISM) boosts the attack and defence of the owner's orbs.
## SENTINEL is a hostile neutral planet that can never be captured: it shoots every
## orb that flies within its range and swallows the orbs sent at it.

enum Type { NEST, BEACON, PRISM, SENTINEL }
## Types a player can own or transform into.
const PLAYABLE_TYPES := [Type.NEST, Type.BEACON, Type.PRISM]

## Gameplay radius (touch, arrivals). The drawn size varies with type and level.
const RADIUS := 34.0
const TYPE_NAMES := ["Terre", "Jupiter", "Mars", "Sentinelle"]
const TYPE_ROLES := ["produit des orbes", "tourelle", "renforce l'armée", "hostile, imprenable"]
const TYPE_DESCRIPTIONS := [
	"Planète habitée : produit des orbes en continu. Chaque amélioration augmente la production, la capacité et la défense.",
	"Géante gazeuse : ses lunes tirent sur les orbes ennemis à portée. Chaque amélioration ajoute une lune et des tirs plus puissants : très chère à prendre une fois bien améliorée. Ne produit rien.",
	"Planète guerrière : ne produit rien, mais renforce l'attaque de tous tes orbes et les blinde contre les tirs des Jupiter et des Sentinelles (+15 %, puis +12 % par niveau, sans limite). L'arme pour percer une Jupiter. Les 2 meilleures Mars comptent.",
	"Planète hostile imprenable : elle tire sur tous les orbes qui passent à sa portée et détruit ceux qu'on lui envoie.",
]
const SENTINEL_COLOR := Color(1.0, 0.22, 0.30)
const SENTINEL_DAMAGE := 2
const SENTINEL_INTERVAL := 0.35
const SENTINEL_RANGE := [170.0, 210.0, 250.0]
## Mars bonuses to all the owner's orbs, per level.
const PRISM_ATTACK := [0.15, 0.27, 0.39, 0.51]
const PRISM_DEFENSE := [0.15, 0.19, 0.23, 0.27]
const PRISM_CAPACITY_TABLE := [20, 35, 50, 65]
const MORPH_TIME := 1.4

## Levels are unlimited: the tables give levels 1-4, later levels keep the last step.
const NEST_CAPACITY := [30, 50, 80, 120]
const NEST_PRODUCTION := [1.0, 1.5, 2.0, 2.5]
const NEST_DEFENSE := [1.0, 1.1, 1.2, 1.3]
const BEACON_CAPACITY := [20, 35, 50, 70]
const BEACON_DEFENSE := [1.5, 1.8, 2.2, 2.7]
const BEACON_RANGE := [150.0, 190.0, 230.0, 270.0]
const BEACON_MAX_RANGE := 420.0
const BEACON_INTERVAL := [0.9, 0.65, 0.45, 0.35]
const BEACON_MIN_INTERVAL := 0.2
const PRISM_CAPACITY := 20
const CONVERT_COST := 15
## Moons and level pips drawn at most (the level number is shown beyond).
const MAX_MOONS := 6
const MAX_PIPS := 5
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
var _seed := randf() * 10.0
var _spin := randf() * TAU
var _spin_speed := randf_range(0.10, 0.18)
var _vis_radius := RADIUS
var _morph := 1.0
var _morph_from := 0
var _morph_done := true
var _planet: Sprite2D
var _mat: ShaderMaterial
var _over: Node2D
var _moon_fire := -1


func setup(p_game: Game, p_team: int, p_type: int, p_level: int, p_units: float) -> void:
	game = p_game
	team = p_team
	type = p_type
	level = p_level
	units = p_units
	_shown_units = p_units
	_mat = SpaceArt.planet_material(type, _seed)
	_planet = Sprite2D.new()
	_planet.texture = SpaceArt.white()
	_planet.material = _mat
	add_child(_planet)
	_over = Node2D.new()
	_over.draw.connect(_draw_over)
	add_child(_over)
	_vis_radius = target_radius()
	_prev_col = Game.team_color(team)


## Value of a per-level table at level `lv` (1-based); past the table it keeps growing
## by the table's last step.
static func table_value(table: Array, lv: int) -> float:
	var n := table.size()
	if lv <= n:
		return table[lv - 1]
	return table[n - 1] + (table[n - 1] - table[n - 2]) * (lv - n)


func capacity_at(lv: int) -> int:
	match type:
		Type.NEST:
			return int(table_value(NEST_CAPACITY, lv))
		Type.BEACON:
			return int(table_value(BEACON_CAPACITY, lv))
		Type.PRISM:
			return int(table_value(PRISM_CAPACITY_TABLE, lv))
	return 0


func capacity() -> int:
	return capacity_at(level)


func production_at(lv: int) -> float:
	return table_value(NEST_PRODUCTION, lv) if type == Type.NEST else 0.0


func production() -> float:
	if team == Game.NEUTRAL:
		return 0.0
	return production_at(level)


func defense_at(lv: int) -> float:
	match type:
		Type.NEST:
			return table_value(NEST_DEFENSE, lv)
		Type.BEACON:
			return table_value(BEACON_DEFENSE, lv)
	return 1.0


func defense() -> float:
	return defense_at(level)


func is_capturable() -> bool:
	return type != Type.SENTINEL


## Attack / defence bonus this Mars gives to all its owner's orbs.
func prism_attack_at(lv: int) -> float:
	return table_value(PRISM_ATTACK, lv)


func prism_defense_at(lv: int) -> float:
	return table_value(PRISM_DEFENSE, lv)


func range_at(lv: int) -> float:
	if type == Type.SENTINEL:
		return SENTINEL_RANGE[clampi(lv, 1, SENTINEL_RANGE.size()) - 1]
	return minf(BEACON_MAX_RANGE, table_value(BEACON_RANGE, lv))


func beacon_range() -> float:
	return range_at(level)


## Orbs destroyed by each moon's shot: 1, 1, 2, 2, 3, 3, 4...
func shot_damage_at(lv: int) -> int:
	return 1 + int((lv - 1) / 2.0)


## Orbs per second a Jupiter can destroy (all moons firing).
func firepower_at(lv: int) -> float:
	return mini(lv, MAX_MOONS) * shot_damage_at(lv) / fire_interval_at(lv)


func fire_interval_at(lv: int) -> float:
	return maxf(BEACON_MIN_INTERVAL, table_value(BEACON_INTERVAL, lv))


## Drawn planet radius: Jupiters are big, Mars small, Earths grow with their level.
func target_radius() -> float:
	var lv := mini(level, 6)
	match type:
		Type.BEACON:
			return RADIUS * (0.98 + 0.07 * lv)
		Type.PRISM:
			return RADIUS * (0.80 + 0.05 * lv)
		Type.SENTINEL:
			return RADIUS * 1.05
	return RADIUS * (0.84 + 0.08 * lv)


func visual_radius() -> float:
	return _vis_radius


## Earths, Jupiters and Mars have no level cap.
func can_upgrade() -> bool:
	return type != Type.SENTINEL


## Cost to go from level `lv` to lv + 1: 10, 20, 30, then it climbs faster
## (50, 80, 120, 170...). It always stays below the planet's capacity.
static func upgrade_cost_from(lv: int) -> int:
	return 10 * lv + 5 * maxi(0, lv - 3) * (lv - 2)


func upgrade_cost() -> int:
	return upgrade_cost_from(level)


func try_upgrade() -> bool:
	if not can_upgrade() or units < upgrade_cost() or not _morph_done:
		return false
	units -= upgrade_cost()
	level += 1
	_flash = 1.0
	_pop = 1.0
	game.fx_text(position + Vector2(0, -RADIUS - 22), tr("Niveau %d") % level, Game.team_color(team))
	game.add_morale(team, Game.MORALE_UPGRADE)
	if team == Game.PLAYER:
		Audio.play("upgrade")
	game.fx_ring(position, Game.team_color(team), RADIUS * 2.2)
	game.fx_burst(position, Game.team_color(team), 14, 120.0)
	return true


func try_convert(new_type: int) -> bool:
	if new_type == type or units < CONVERT_COST or not _morph_done or not is_capturable() or new_type == Type.SENTINEL:
		return false
	units -= CONVERT_COST
	# Gameplay switches at once; the planet morphs from the old look to the new one.
	_morph_from = type if _morph >= 1.0 else (_morph_from if _morph < 0.5 else type)
	type = new_type
	level = 1
	_morph = 0.0
	_morph_done = false
	_mat.set_shader_parameter("kind_a", _morph_from)
	_mat.set_shader_parameter("kind_b", type)
	game.fx_implode(position, Game.team_color(team), RADIUS * 3.2)
	game.fx_text(position + Vector2(0, -RADIUS - 22), tr(TYPE_NAMES[type]), Game.team_color(team))
	if team == Game.PLAYER:
		Audio.play("upgrade")
	return true


## Resolves units arriving at this building.
func receive(from_team: int, count: int, attack_mult: float) -> void:
	if not is_capturable():
		# Sentinels swallow every orb sent at them.
		_flash = maxf(_flash, 0.35)
		_pop = maxf(_pop, 0.2)
		return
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
		_pop = maxf(_pop, 0.2)


func _process(delta: float) -> void:
	_time += delta
	_flash = maxf(0.0, _flash - delta * 2.5)
	_pop = maxf(0.0, _pop - delta * 2.2)
	_col_t = minf(1.0, _col_t + delta * 2.5)
	# Displayed count eases toward the real one so big changes roll visibly.
	_shown_units = lerpf(_shown_units, units, minf(1.0, delta * 12.0))
	if absf(_shown_units - units) < 0.5:
		_shown_units = units
	var cap := capacity()
	if units < cap:
		units = minf(cap, units + production() * delta)
	elif units > cap:
		units = maxf(cap, units - OVERFLOW_DECAY * delta)

	if type == Type.BEACON or type == Type.SENTINEL:
		_fire_cd -= delta
		if _fire_cd <= 0.0:
			var target := game.find_enemy_swarm_in_range(self, beacon_range())
			if target:
				_fire_cd = fire_interval_at(level)
				# Every moon fires in the same volley; each shot takes the nearest
				# swarm still alive, so a big Jupiter shreds whole waves.
				var dmg := shot_damage_at(level)
				var shots := moon_count()
				if type == Type.SENTINEL:
					_fire_cd = SENTINEL_INTERVAL
					dmg = SENTINEL_DAMAGE
					shots = 1
				for i in shots:
					if target == null:
						break
					var moon := position + (_moon_pos(i) if type == Type.BEACON else (target.position - position).normalized() * _vis_radius)
					game.fx_shot(moon, target.position, _team_col())
					target.hit(dmg)
					game.add_morale(team, Game.MORALE_BEACON_KILL)
					target = game.find_enemy_swarm_in_range(self, beacon_range())
				if team == Game.PLAYER:
					Audio.play("shot", -10.0, 0.12)
			else:
				_fire_cd = 0.1
	_update_visuals(delta)


func _update_visuals(delta: float) -> void:
	if not _morph_done:
		_morph = minf(1.0, _morph + delta / MORPH_TIME)
		if _morph >= 1.0:
			_morph_done = true
			_flash = 1.0
			_pop = 1.0
			game.fx_ring(position, Game.team_color(team), RADIUS * 2.6)
			game.fx_burst(position, Game.team_color(team), 26, 200.0)
	_vis_radius = lerpf(_vis_radius, target_radius(), minf(1.0, delta * 4.0))
	# Planets spin faster while transforming.
	var morph_boost := 0.0 if _morph >= 1.0 else sin(_morph * PI) * 3.0
	_spin += delta * (_spin_speed + morph_boost)
	var col := _team_col()
	var k := _morph * _morph * (3.0 - 2.0 * _morph)
	_mat.set_shader_parameter("morph", k)
	_mat.set_shader_parameter("spin", _spin)
	_mat.set_shader_parameter("team_color", col)
	_mat.set_shader_parameter("owned", 0.0 if team == Game.NEUTRAL and is_capturable() else 1.0)
	_mat.set_shader_parameter("flash", _flash)
	var bounce := 1.0 + 0.16 * _pop * sin(_pop * 9.0)
	var squash := 1.0 - 0.12 * sin(_morph * PI)
	_planet.scale = Vector2.ONE * (_vis_radius * SpaceArt.PLANET_EXT * 2.0 / 4.0) * bounce * squash
	queue_redraw()
	_over.queue_redraw()


func _team_col() -> Color:
	if type == Type.SENTINEL:
		return SENTINEL_COLOR
	return _prev_col.lerp(Game.team_color(team), _col_t)


func moon_count() -> int:
	return mini(level, MAX_MOONS)


## Moons orbit Jupiter planets, one per level. Returns the offset of moon i.
func _moon_pos(i: int) -> Vector2:
	var a := _time * (0.9 - i * 0.12) + i * TAU / maxf(1.0, moon_count()) + _seed
	var r := _vis_radius * (1.45 + 0.16 * i)
	return Vector2(cos(a) * r, sin(a) * r * 0.38).rotated(-0.35)


func _moon_behind(i: int) -> bool:
	var a := _time * (0.9 - i * 0.12) + i * TAU / maxf(1.0, moon_count()) + _seed
	return sin(a) < 0.0


func _draw_moon(ci: CanvasItem, i: int) -> void:
	var p := _moon_pos(i)
	var col := _team_col()
	var r := 4.5
	if team != Game.NEUTRAL:
		ci.draw_circle(p, r * 2.2, Color(col, 0.18))
	ci.draw_circle(p, r, Color(0.55, 0.52, 0.5))
	ci.draw_circle(p + Vector2(-1.2, -1.2), r * 0.62, Color(0.85, 0.83, 0.8))
	if team != Game.NEUTRAL:
		ci.draw_circle(p, 1.6, col.lightened(0.5))


## Under the planet: turret range, Mars aura, moons behind the planet.
func _draw() -> void:
	var col := _team_col()
	var pulse := 0.5 + 0.5 * sin(_time * 2.2 + _seed)
	if type == Type.SENTINEL:
		# Danger zone: pulsing red range and a slowly turning spiked ring.
		var rr := beacon_range()
		draw_circle(Vector2.ZERO, rr, Color(col, 0.035 + 0.02 * pulse))
		var dashes := 40
		for i in dashes:
			if i % 2 == 0:
				var a0 := TAU * i / dashes - _time * 0.2
				draw_arc(Vector2.ZERO, rr, a0, a0 + TAU / dashes, 4, Color(col, 0.45), 2.0, true)
		var r2 := _vis_radius * 1.45
		for i in 8:
			var a := i * TAU / 8.0 + _time * 0.6
			var d := Vector2(cos(a), sin(a))
			draw_line(d * r2, d * (r2 + 9.0), Color(col, 0.85), 3.0, true)
		draw_arc(Vector2.ZERO, r2, 0, TAU, 48, Color(col, 0.5), 1.5, true)
	if type == Type.BEACON and (team == Game.PLAYER and game.show_ranges or team == Game.NEUTRAL):
		var rr := beacon_range()
		var dashes := 48
		for i in dashes:
			if i % 2 == 0:
				var a0 := TAU * i / dashes + _time * 0.15
				draw_arc(Vector2.ZERO, rr, a0, a0 + TAU / dashes, 4, Color(col, 0.22 if team == Game.PLAYER else 0.12), 1.5, true)
	if type == Type.PRISM and team != Game.NEUTRAL and _morph >= 1.0:
		# Mars radiates a slow pulse: it boosts every orb of its owner.
		for i in 2:
			var k := fmod(_time * 0.45 + i * 0.5, 1.0)
			draw_arc(Vector2.ZERO, _vis_radius * (1.2 + 1.4 * k), 0, TAU, 48, Color(col, 0.35 * (1.0 - k)), 2.0, true)
	if type == Type.BEACON and _morph >= 0.5:
		for i in moon_count():
			if _moon_behind(i):
				_draw_moon(self, i)
	if selected or highlighted:
		draw_circle(Vector2.ZERO, _vis_radius * 1.55, Color(1, 1, 1, 0.05 + 0.04 * pulse))


## Over the planet: transformation rings, garrison gauge, level pips, moons, count.
func _draw_over() -> void:
	var ci := _over
	var col := _team_col()
	var pulse := 0.5 + 0.5 * sin(_time * 2.2 + _seed)
	var vr := _vis_radius
	if type == Type.BEACON and _morph >= 0.5:
		for i in moon_count():
			if not _moon_behind(i):
				_draw_moon(ci, i)

	if _morph < 1.0:
		var k := sin(_morph * PI)
		for i in 3:
			var r := vr * (1.25 + 0.22 * i)
			var a0 := _time * (4.0 - i * 1.3) * (1.0 if i % 2 == 0 else -1.0)
			ci.draw_arc(Vector2.ZERO, r, a0, a0 + PI * 0.9, 24, Color(col.lightened(0.4), 0.8 * k), 3.0 - i * 0.6, true)
			ci.draw_arc(Vector2.ZERO, r, a0 + PI, a0 + PI * 1.9, 24, Color(col, 0.45 * k), 2.0, true)

	var gr := vr + 9.0
	if type == Type.SENTINEL:
		# No garrison: a hazard triangle instead of a number.
		var tri := PackedVector2Array([Vector2(0, -11), Vector2(12, 9), Vector2(-12, 9)])
		ci.draw_colored_polygon(tri, Color(0, 0, 0, 0.55))
		ci.draw_polyline(tri + PackedVector2Array([tri[0]]), Color(col.lightened(0.3), 0.6 + 0.4 * pulse), 2.5, true)
		ci.draw_line(Vector2(0, -4), Vector2(0, 2), Color.WHITE, 2.5)
		ci.draw_circle(Vector2(0, 5.5), 1.5, Color.WHITE)
		return
	if team != Game.NEUTRAL:
		var fill := clampf(units / float(capacity()), 0.0, 1.0)
		ci.draw_arc(Vector2.ZERO, gr, 0, TAU, 64, Color(col, 0.14), 3.0, true)
		if fill > 0.01:
			var a0 := -PI / 2.0
			ci.draw_arc(Vector2.ZERO, gr, a0, a0 + TAU * fill, 64, Color(col, 0.35), 7.0, true)
			ci.draw_arc(Vector2.ZERO, gr, a0, a0 + TAU * fill, 64, Color(col.lightened(0.35), 0.95 if fill >= 1.0 else 0.75), 2.5, true)
	else:
		ci.draw_arc(Vector2.ZERO, gr, 0, TAU, 64, Color(1, 1, 1, 0.08), 1.5, true)

	if is_capturable():
		var pip_col := col.lightened(0.3) if team != Game.NEUTRAL else Color(1, 1, 1, 0.5)
		if level <= MAX_PIPS:
			for i in level:
				var x := (i - (level - 1) / 2.0) * 10.0
				var p := Vector2(x, gr + 9.0)
				ci.draw_circle(p, 3.6, Color(0, 0, 0, 0.5))
				ci.draw_circle(p, 2.6, pip_col)
		else:
			# High levels: a chevron badge with the level number.
			var font := SpaceArt.display_font()
			var c := Vector2(0, gr + 11.0)
			var badge := PackedVector2Array([c + Vector2(-18, -7), c + Vector2(18, -7), c + Vector2(14, 7), c + Vector2(-14, 7)])
			ci.draw_colored_polygon(badge, Color(0, 0, 0, 0.6))
			ci.draw_polyline(badge + PackedVector2Array([badge[0]]), Color(pip_col, 0.9), 1.5, true)
			ci.draw_string(font, c + Vector2(-18, 5), tr("N%d") % level, HORIZONTAL_ALIGNMENT_CENTER, 36, 13, pip_col)

	# Upgrade progress under the player's planets: "orbs / cost", lit once affordable.
	if team == Game.PLAYER and can_upgrade() and _morph_done:
		var cost := upgrade_cost()
		var ready := units >= cost
		var font := SpaceArt.bold_font()
		var y := gr + (30.0 if level > MAX_PIPS else 27.0)
		var txt := "%d/%d" % [mini(int(units), cost), cost]
		var tcol := col.lightened(0.45) if ready else Color(1, 1, 1, 0.55)
		ci.draw_string_outline(font, Vector2(-40, y), txt, HORIZONTAL_ALIGNMENT_CENTER, 80, 13, 4, Color(0, 0, 0, 0.6))
		ci.draw_string(font, Vector2(-40, y), txt, HORIZONTAL_ALIGNMENT_CENTER, 80, 13, tcol)
		if ready:
			# Small pulsing chevron: this planet can be upgraded now.
			var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			var c := Vector2(w / 2.0 + 8.0, y - 5.0 - 1.5 * pulse)
			ci.draw_polyline(PackedVector2Array([c + Vector2(-4, 2.5), c + Vector2(0, -1.5), c + Vector2(4, 2.5)]), tcol, 2.0, true)

	if selected or highlighted:
		var ring := Color(1, 1, 1, 0.9 if selected else 0.5)
		var r := gr + 7.0 + 2.0 * pulse
		var segs := 4
		for i in segs:
			var a0 := TAU * i / segs + _time * 1.2
			ci.draw_arc(Vector2.ZERO, r, a0, a0 + TAU / segs * 0.6, 16, ring, 2.5, true)

	var font := SpaceArt.display_font()
	var text := str(int(floor(_shown_units)))
	var size := 22
	var w := 90.0
	var pos := Vector2(-w / 2.0, 8.0)
	ci.draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, w, size, 7, Color(0, 0, 0, 0.75))
	ci.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_CENTER, w, size, Color.WHITE)

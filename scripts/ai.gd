class_name AIController
extends RefCounted
## Opponent brain: expands to cheap targets, defends threatened buildings, upgrades,
## converts front buildings to Beacons, and helps allies. Difficulty is a profile.

## think: seconds between decisions; margin: attack only with this much more than needed;
## keep: share of a garrison kept home; upgrade: chance to upgrade when rich;
## blind: error on the enemy garrison estimate (easy AIs misjudge);
## grace: seconds at match start during which only neutrals are attacked;
## sources: most planets sending orbs in one move (a player has only a few fingers);
## max_level: the AI stops upgrading a planet past this level.
## The AI makes one move per decision, like a player's single gesture.
const PROFILES := [
	{"name": "Facile", "think": 3.2, "margin": 1.6, "keep": 0.35, "upgrade": 0.2, "blind": 0.4, "convert": 0.0, "grace": 30.0, "sources": 1, "max_level": 3},
	{"name": "Normal", "think": 2.2, "margin": 1.35, "keep": 0.22, "upgrade": 0.4, "blind": 0.2, "convert": 0.12, "grace": 22.0, "sources": 2, "max_level": 4},
	{"name": "Difficile", "think": 1.5, "margin": 1.2, "keep": 0.14, "upgrade": 0.6, "blind": 0.05, "convert": 0.25, "grace": 15.0, "sources": 2, "max_level": 5},
	{"name": "Expert", "think": 1.0, "margin": 1.1, "keep": 0.08, "upgrade": 0.75, "blind": 0.0, "convert": 0.35, "grace": 10.0, "sources": 3, "max_level": 6},
]

var game: Game
var team: int
var profile: Dictionary

var _timer := 2.0


func _init(p_game: Game, p_team: int, difficulty := 1) -> void:
	game = p_game
	team = p_team
	profile = PROFILES[clampi(difficulty, 0, PROFILES.size() - 1)]
	_timer = randf_range(1.2, 2.2) + profile["think"] * 0.5


func update(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = profile["think"] * randf_range(0.8, 1.25)
	var mine: Array[Building] = []
	for b in game.buildings:
		if b.team == team:
			mine.append(b)
	if mine.is_empty():
		return
	if _defend(mine):
		return
	if _upgrade(mine):
		return
	if _attack(mine):
		return
	_consolidate(mine)


func _threat(b: Building) -> float:
	return game.incoming_enemy_units(b) * 1.1 - b.units * b.defense() * game.defense_mult(b.team)


func _defend(mine: Array[Building]) -> bool:
	var to_protect: Array[Building] = mine.duplicate()
	for b in game.buildings:
		if b.team != team and b.team != Game.NEUTRAL and game.are_allies(b.team, team):
			to_protect.append(b)
	for b in to_protect:
		var missing := _threat(b)
		if missing <= 0.0:
			continue
		var helpers := mine.duplicate()
		helpers.sort_custom(func(x: Building, y: Building) -> bool:
			return x.position.distance_to(b.position) < y.position.distance_to(b.position))
		var used := 0
		for h: Building in helpers:
			if h == b or _threat(h) > -5.0 or h.position.distance_to(b.position) > 650.0:
				continue
			var n := int(h.units * 0.6)
			if n < 3:
				continue
			game.send_units(h, b, n)
			used += 1
			if n >= missing or used >= int(profile["sources"]):
				return true
			missing -= n
		if used > 0:
			return true
	return false


func _upgrade(mine: Array[Building]) -> bool:
	if _counter_jupiters(mine):
		return true
	for b in mine:
		if _threat(b) > -10.0:
			continue
		var front := _is_front(b)
		# Convert a rich front-line nest into a Beacon now and then.
		if front and b.type == Building.Type.NEST and b.level == 1 and b.units >= Building.CONVERT_COST + 15 \
				and randf() < profile["convert"] * 0.3 and _nest_count(mine) > 2:
			return b.try_convert(Building.Type.BEACON)
		if not b.can_upgrade() or b.level >= int(profile["max_level"]):
			continue
		var want := b.type == Building.Type.NEST or (b.type == Building.Type.BEACON and front) \
				or (b.type == Building.Type.PRISM and randf() < 0.5)
		if want and b.units >= b.upgrade_cost() + 10 and randf() < profile["upgrade"]:
			return b.try_upgrade()
	return false


## Facing strong enemy Jupiters, build up Mars: convert a rear Earth if we have
## fewer than two Mars, otherwise upgrade the weakest of our two best Mars.
func _counter_jupiters(mine: Array[Building]) -> bool:
	var threat := 0
	for o in game.buildings:
		if o.type == Building.Type.BEACON and o.team != Game.NEUTRAL and game.are_enemies(o.team, team):
			threat = maxi(threat, o.level)
	if threat < 3 or randf() > profile["upgrade"]:
		return false
	var mars: Array[Building] = []
	for b in mine:
		if b.type == Building.Type.PRISM:
			mars.append(b)
	if mars.size() < Game.PRISM_MAX_COUNTED:
		for b in mine:
			if b.type == Building.Type.NEST and b.level <= 2 and not _is_front(b) and _nest_count(mine) > 3 \
					and b.units >= Building.CONVERT_COST + 5 and _threat(b) < -10.0:
				return b.try_convert(Building.Type.PRISM)
		return false
	mars.sort_custom(func(x: Building, y: Building) -> bool: return x.level > y.level)
	var m := mars[1] if mars[1].level < mars[0].level else mars[0]
	if m.level < int(profile["max_level"]) + 1 and m.units >= m.upgrade_cost():
		return m.try_upgrade()
	if m.units < m.upgrade_cost():
		# Feed the Mars from the richest rear planet.
		var best: Building = null
		for b in mine:
			if b != m and not _is_front(b) and b.units > 25.0 and (best == null or b.units > best.units):
				best = b
		if best:
			game.send_units(best, m, int(best.units * 0.6))
			return true
	return false


func _nest_count(mine: Array[Building]) -> int:
	var n := 0
	for b in mine:
		if b.type == Building.Type.NEST:
			n += 1
	return n


func _is_front(b: Building) -> bool:
	for o in game.buildings:
		if o.team != Game.NEUTRAL and game.are_enemies(o.team, team) and o.position.distance_to(b.position) < 360.0:
			return true
	return false


## No attack possible: move orbs from a rich rear planet to the nearest front planet,
## so a big stack builds up where it can strike (like a player gathering forces).
func _consolidate(mine: Array[Building]) -> bool:
	# Front = our planets nearly as close to an enemy as our closest one.
	var dists := {}
	var min_d := INF
	for b in mine:
		var d := INF
		for o in game.buildings:
			if o.team != Game.NEUTRAL and game.are_enemies(o.team, team):
				d = minf(d, o.position.distance_to(b.position))
		dists[b] = d
		min_d = minf(min_d, d)
	if min_d == INF:
		return false
	var fronts: Array[Building] = []
	for b in mine:
		if dists[b] <= min_d * 1.25 + 60.0:
			fronts.append(b)
	var best: Building = null
	for b in mine:
		if fronts.has(b) or _threat(b) > -5.0:
			continue
		if b.units >= maxf(15.0, b.capacity() * 0.5) and (best == null or b.units > best.units):
			best = b
	if best == null:
		return false
	var dest := fronts[0]
	for f in fronts:
		if f.position.distance_to(best.position) < dest.position.distance_to(best.position):
			dest = f
	game.send_units(best, dest, int(best.units * 0.7))
	return true


func _attack(mine: Array[Building]) -> bool:
	var atk := game.attack_mult(team)
	var margin: float = profile["margin"]
	var keep: float = profile["keep"]
	var max_sources := int(profile["sources"])
	# Full planets waste production: when most are full, strike harder.
	var full := 0
	for b in mine:
		if b.units >= b.capacity() * 0.9:
			full += 1
	if full * 2 > mine.size():
		margin = 1.0 + (margin - 1.0) * 0.4
		keep *= 0.4
		max_sources += 1
	var best_score := 0.0
	var best_target: Building = null
	var best_sources: Array = []
	var best_need := 0.0
	for target in game.buildings:
		if target.team == team or (target.team != Game.NEUTRAL and game.are_allies(target.team, team)):
			continue
		if not target.is_capturable():
			continue
		if target.team != Game.NEUTRAL and game.elapsed < profile["grace"]:
			continue
		var sources := mine.duplicate()
		sources.sort_custom(func(x: Building, y: Building) -> bool:
			return x.position.distance_to(target.position) < y.position.distance_to(target.position))
		var avail := 0.0
		var used: Array = []
		var dist := 0.0
		var need := 0.0
		for s: Building in sources:
			var spare := floorf(s.units * (1.0 - keep))
			if spare < 2.0 or _threat(s) > -3.0:
				continue
			if used.size() >= max_sources:
				break
			used.append([s, int(spare)])
			avail += spare
			dist = maxf(dist, s.position.distance_to(target.position))
			need = _needed(target, dist, atk) + _path_losses(s.position, target)
			if avail >= need * margin:
				break
		if used.is_empty() or avail < need * margin:
			continue
		var value := 1.0
		match target.type:
			Building.Type.NEST:
				value = 2.0 + target.level * 0.5
			Building.Type.BEACON:
				value = 1.5
			Building.Type.PRISM:
				value = 1.4
		if target.team == Game.NEUTRAL:
			value *= 1.2
		# Already being taken by us: don't pile on.
		if game.incoming_units_from(target, team) > 0:
			value *= 0.3
		var score := value / (need + 5.0 + dist / 60.0)
		if score > best_score:
			best_score = score
			best_target = target
			best_sources = used
			best_need = need
	if best_target == null:
		return false
	var remaining := best_need * margin
	for pair in best_sources:
		var n := mini(pair[1], int(ceil(remaining)) + 2)
		game.send_units(pair[0], best_target, n)
		remaining -= n
		if remaining <= 0.0:
			break
	return true


## Orbs likely shot down on the way by hostile turrets (Jupiters, Sentinels) whose
## range the path crosses. The target's own fire is counted in _needed.
func _path_losses(from: Vector2, target: Building) -> float:
	var loss := 0.0
	var armor := game.armor_mult(team)
	for t in game.buildings:
		if t == target or (t.type != Building.Type.BEACON and t.type != Building.Type.SENTINEL):
			continue
		if t.team == team or (t.team != Game.NEUTRAL and game.are_allies(t.team, team)):
			continue
		var r := t.beacon_range()
		var d := _dist_to_segment(t.position, from, target.position)
		if d >= r:
			continue
		var chord := 2.0 * sqrt(r * r - d * d)
		var rate := t.firepower_at(t.level) if t.type == Building.Type.BEACON else Building.SENTINEL_DAMAGE / Building.SENTINEL_INTERVAL
		loss += rate * chord / Swarm.SPEED * 0.6 / armor
	return loss


static func _dist_to_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var k := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return p.distance_to(a + ab * k)


## Estimated units needed to take `target`, accounting for travel-time production.
func _needed(target: Building, dist: float, atk: float) -> float:
	var travel := dist / Swarm.SPEED
	var garrison := target.units + target.production() * travel
	garrison *= 1.0 + randf_range(-1.0, 1.0) * profile["blind"]
	var need := garrison * target.defense() * game.defense_mult(target.team) / atk + 1.0
	# Jupiters shoot the wave down while it crosses their range.
	if target.type == Building.Type.BEACON:
		need += target.firepower_at(target.level) * target.beacon_range() / Swarm.SPEED * 0.6 / game.armor_mult(team)
	return need

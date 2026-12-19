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
	_attack(mine)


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
		var want := b.type == Building.Type.NEST or (b.type == Building.Type.BEACON and front)
		if want and b.units >= b.upgrade_cost() + 10 and randf() < profile["upgrade"]:
			return b.try_upgrade()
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


func _attack(mine: Array[Building]) -> void:
	var atk := game.attack_mult(team)
	var margin: float = profile["margin"]
	var keep: float = profile["keep"]
	var best_score := 0.0
	var best_target: Building = null
	var best_sources: Array = []
	var best_need := 0.0
	for target in game.buildings:
		if target.team == team or (target.team != Game.NEUTRAL and game.are_allies(target.team, team)):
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
			if used.size() >= int(profile["sources"]):
				break
			used.append([s, int(spare)])
			avail += spare
			dist = maxf(dist, s.position.distance_to(target.position))
			need = _needed(target, dist, atk)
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
		return
	var remaining := best_need * margin
	for pair in best_sources:
		var n := mini(pair[1], int(ceil(remaining)) + 2)
		game.send_units(pair[0], best_target, n)
		remaining -= n
		if remaining <= 0.0:
			break


## Estimated units needed to take `target`, accounting for travel-time production.
func _needed(target: Building, dist: float, atk: float) -> float:
	var travel := dist / Swarm.SPEED
	var garrison := target.units + target.production() * travel
	garrison *= 1.0 + randf_range(-1.0, 1.0) * profile["blind"]
	return garrison * target.defense() * game.defense_mult(target.team) / atk + 1.0

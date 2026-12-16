class_name AIController
extends RefCounted
## Simple opponent: expands to cheap targets, defends threatened buildings, upgrades nests.

var game: Game
var team: int
var think_interval := 1.3
var safety_margin := 1.2   # attacks only with this much more strength than needed
var keep_ratio := 0.15     # share of a garrison kept home when attacking

var _timer := 2.0


func _init(p_game: Game, p_team: int) -> void:
	game = p_game
	team = p_team
	_timer = randf_range(1.5, 2.5)


func update(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = think_interval * randf_range(0.8, 1.25)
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
	return game.incoming_enemy_units(b) * 1.1 - b.units * b.defense() * game.defense_mult(team)


func _defend(mine: Array[Building]) -> bool:
	for b in mine:
		var missing := _threat(b)
		if missing <= 0.0:
			continue
		var helpers := mine.duplicate()
		helpers.sort_custom(func(x: Building, y: Building) -> bool:
			return x.position.distance_to(b.position) < y.position.distance_to(b.position))
		var sent := 0.0
		for h: Building in helpers:
			if h == b or _threat(h) > -5.0:
				continue
			var n := int(h.units * 0.6)
			if n < 3:
				continue
			game.send_units(h, b, n)
			sent += n
			if sent >= missing:
				return true
		return sent > 0.0
	return false


func _upgrade(mine: Array[Building]) -> bool:
	for b in mine:
		if not b.can_upgrade() or _threat(b) > -10.0:
			continue
		var want := b.type == Building.Type.NEST or (b.type == Building.Type.BEACON and _is_front(b))
		if want and b.units >= b.upgrade_cost() + 12 and randf() < 0.6:
			return b.try_upgrade()
	return false


func _is_front(b: Building) -> bool:
	for o in game.buildings:
		if o.team != team and o.team != Game.NEUTRAL and o.position.distance_to(b.position) < 360.0:
			return true
	return false


func _attack(mine: Array[Building]) -> void:
	var atk := game.attack_mult(team)
	var best_score := 0.0
	var best_target: Building = null
	var best_sources: Array = []
	var best_need := 0.0
	for target in game.buildings:
		if target.team == team:
			continue
		var sources := mine.duplicate()
		sources.sort_custom(func(x: Building, y: Building) -> bool:
			return x.position.distance_to(target.position) < y.position.distance_to(target.position))
		var avail := 0.0
		var used: Array = []
		var dist := 0.0
		var need := 0.0
		for s: Building in sources:
			var spare := floorf(s.units * (1.0 - keep_ratio))
			if spare < 2.0:
				continue
			used.append([s, int(spare)])
			avail += spare
			dist = maxf(dist, s.position.distance_to(target.position))
			need = _needed(target, dist, atk)
			if avail >= need * safety_margin:
				break
		if used.is_empty() or avail < need * safety_margin:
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
		var score := value / (need + 5.0 + dist / 60.0)
		if score > best_score:
			best_score = score
			best_target = target
			best_sources = used
			best_need = need
	if best_target == null:
		return
	var remaining := best_need * safety_margin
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
	return garrison * target.defense() * game.defense_mult(target.team) / atk + 1.0

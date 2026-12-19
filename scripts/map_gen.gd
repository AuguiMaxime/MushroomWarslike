class_name MapGen
extends RefCounted
## Deterministic, fair map generator. Neutral layouts are mirrored so that every
## start has the same surroundings (point symmetry for 2 players, axis symmetry
## for 3, both axes for 4). Option "scale" makes a bigger map (size = BASE * scale):
## planets keep their spacing, so a bigger map holds more of them.

const BASE := Vector2(1280, 720)
const MIN_DIST := 125.0

const STARTS := {
	2: [Vector2(140, 435), Vector2(1140, 355)],
	3: [Vector2(130, 395), Vector2(895, 174), Vector2(895, 616)],
	4: [Vector2(150, 180), Vector2(1130, 610), Vector2(1130, 180), Vector2(150, 610)],
}


## Returns building rows: [position, team, type, level, units].
## `teams` lists the team id of each start, player first.
static var MAP := BASE
static var MIN_X := 80.0
static var MAX_X := 1200.0
static var MIN_Y := 120.0
static var MAX_Y := 670.0
static var CY := 395.0
static var RX := 560.0
static var RY := 275.0


static func map_size(scale: float) -> Vector2:
	return (BASE * scale).round()


static func _set_scale(k: float) -> void:
	MAP = map_size(k)
	MIN_X = 80.0 * k
	MAX_X = MAP.x - 80.0 * k
	MIN_Y = 120.0 * k
	MAX_Y = MAP.y - 50.0 * k
	CY = (MIN_Y + MAX_Y) / 2.0
	RX = (MAX_X - MIN_X) / 2.0
	RY = (MAX_Y - MIN_Y) / 2.0


static func generate(seed: int, teams: Array, neutral_pairs: int, opts := {}) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var k: float = opts.get("scale", 1.0)
	_set_scale(k)
	var players := teams.size()
	var starts: Array = []
	for p: Vector2 in STARTS[players]:
		starts.append(p * k)
	var start_level: int = opts.get("start_level", 2)
	var start_units: int = opts.get("start_units", 25)
	var richness: float = opts.get("richness", 1.0)
	var beacon_share: float = opts.get("beacon_share", 0.2)
	var prism_share: float = opts.get("prism_share", 0.1)
	var upgraded_share: float = opts.get("upgraded_share", 0.15)

	var rows: Array = []
	var taken: Array[Vector2] = []
	for i in players:
		var lv := start_level
		var un := start_units
		if i == 0:
			lv = opts.get("player_level", start_level)
			un = opts.get("player_units", start_units)
		rows.append([starts[i], teams[i], Building.Type.NEST, lv, un])
		taken.append(starts[i])

	var center := Vector2(MAP.x / 2.0, CY)
	if opts.get("fortress", false):
		# Hostile neutral fortress: a big Jupiter that shoots everyone, with a rich ring.
		rows.append([center, 0, Building.Type.BEACON, 4, int(70 * richness)])
		taken.append(center)
	elif opts.get("center_sentinel", false):
		rows.append([center, 0, Building.Type.SENTINEL, 3, 0])
		taken.append(center)
	elif opts.get("center", true):
		var ctype := Building.Type.PRISM if rng.randf() < 0.5 else Building.Type.BEACON
		rows.append([center, 0, ctype, 1, int(rng.randi_range(18, 26) * richness)])
		taken.append(center)

	# Sentinels: hostile planets nobody can take, kept away from the starts.
	var sentinels: int = opts.get("sentinels", 0)
	var s_placed := 0
	var s_attempts := 0
	while s_placed < sentinels and s_attempts < 3000:
		s_attempts += 1
		var p := _sample(rng, players)
		var group := _mirror(p, players)
		var ok := true
		for q in group:
			if q.x < MIN_X or q.x > MAX_X or q.y < MIN_Y or q.y > MAX_Y:
				ok = false
			for st: Vector2 in starts:
				if st.distance_to(q) < 420.0 * k:
					ok = false
			for t in taken:
				if t.distance_to(q) < 260.0:
					ok = false
		for a in group.size():
			for b in range(a + 1, group.size()):
				if group[a].distance_to(group[b]) < 300.0:
					ok = false
		if not ok:
			continue
		var lv := rng.randi_range(1, 3)
		for q in group:
			rows.append([q, 0, Building.Type.SENTINEL, lv, 0])
			taken.append(q)
		s_placed += 1

	var placed := 0
	var attempts := 0
	while placed < neutral_pairs and attempts < 6000:
		attempts += 1
		var p := _sample(rng, players)
		var group := _mirror(p, players)
		var ok := true
		for q in group:
			if q.x < MIN_X or q.x > MAX_X or q.y < MIN_Y or q.y > MAX_Y:
				ok = false
				break
			for t in taken:
				if t.distance_to(q) < MIN_DIST:
					ok = false
					break
			if not ok:
				break
		# Mirrored copies must not overlap each other.
		for a in group.size():
			for b in range(a + 1, group.size()):
				if group[a].distance_to(group[b]) < MIN_DIST:
					ok = false
		if not ok:
			continue
		var roll := rng.randf()
		var type := Building.Type.NEST
		if roll < prism_share:
			type = Building.Type.PRISM
		elif roll < prism_share + beacon_share:
			type = Building.Type.BEACON
		var level := 2 if rng.randf() < upgraded_share else 1
		# Buildings near a start are cheaper, the ones far away are richer.
		var near: float = starts[0].distance_to(p) / (1100.0 * k)
		var units := int(round((4.0 + rng.randf_range(0.0, 8.0) + near * 14.0) * richness))
		if type == Building.Type.BEACON:
			units += 4
		# Planets right next to a sentinel or the fortress hold more: a risky prize.
		for row: Array in rows:
			if row[0] is Vector2 and row[1] == 0 and (row[2] == Building.Type.SENTINEL or (row[2] == Building.Type.BEACON and row[3] >= 4)) \
					and (row[0] as Vector2).distance_to(p) < 300.0:
				units = int(units * 1.6) + 6
				break
		for q in group:
			rows.append([q, 0, type, level, units])
			taken.append(q)
		placed += 1
	return rows


static func _sample(rng: RandomNumberGenerator, players: int) -> Vector2:
	match players:
		2:
			return Vector2(rng.randf_range(MIN_X, MAP.x / 2.0 + 60.0), rng.randf_range(MIN_Y, MAX_Y))
		3:
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf()) * 0.95
			return Vector2(MAP.x / 2.0 + cos(a) * r * RX, CY + sin(a) * r * RY)
	return Vector2(rng.randf_range(MIN_X, MAP.x / 2.0), rng.randf_range(MIN_Y, CY))


static func _mirror(p: Vector2, players: int) -> Array[Vector2]:
	var res: Array[Vector2] = [p]
	match players:
		2:
			res.append(Vector2(MAP.x - p.x, 2.0 * CY - p.y))
		3:
			# 120° rotations in the map's normalized ellipse.
			var q := Vector2((p.x - MAP.x / 2.0) / RX, (p.y - CY) / RY)
			for k in [1, 2]:
				var rq := q.rotated(TAU * k / 3.0)
				res.append(Vector2(MAP.x / 2.0 + rq.x * RX, CY + rq.y * RY))
		4:
			res.append(Vector2(MAP.x - p.x, 2.0 * CY - p.y))
			res.append(Vector2(MAP.x - p.x, p.y))
			res.append(Vector2(p.x, 2.0 * CY - p.y))
	return res

class_name Levels
extends RefCounted
## Campaign definition: 4 chapters of 5 levels.
## Difficulty: 0 easy, 1 normal, 2 hard, 3 expert (see AIController.PROFILES).
## Planets: N = Terre (produces orbs), B = Jupiter (turret), P = Mars (+attack/defence).

const N := Building.Type.NEST
const B := Building.Type.BEACON
const P := Building.Type.PRISM

const CHAPTERS := [
	{"name": "Premier contact", "subtitle": "Apprendre les bases"},
	{"name": "Duel", "subtitle": "Un adversaire de plus en plus coriace"},
	{"name": "Mêlée", "subtitle": "Chacun pour soi"},
	{"name": "Alliances", "subtitle": "Équipes et coalitions"},
]
## Map scale of generated levels, per chapter (1 = 1280x720).
const CHAPTER_SCALE := [1.5, 1.7, 1.9, 2.0]

const LEVELS := [
	# --- Chapter 1: tutorial -------------------------------------------------
	{
		"name": "Décollage",
		"hint": "Glisse ton doigt de ta planète cyan vers une planète grise pour envoyer tes orbes et la capturer. Le plus grand nombre gagne !",
		"tutorial": "drag",
		"ai": {2: 0},
		"buildings": [
			[Vector2(180, 400), 1, N, 1, 15],
			[Vector2(390, 250), 0, N, 1, 5],
			[Vector2(390, 550), 0, N, 1, 5],
			[Vector2(630, 400), 0, N, 1, 9],
			[Vector2(860, 250), 0, N, 1, 6],
			[Vector2(860, 550), 0, N, 1, 6],
			[Vector2(1100, 400), 2, N, 1, 8],
		],
	},
	{
		"name": "Croissance",
		"hint": "Touche une de tes Terres : le jeu se met en pause et sa fiche s'ouvre. Améliorer augmente sa production et sa capacité, sans limite de niveau, mais chaque amélioration coûte plus cher.",
		"tutorial": "tap",
		"ai": {2: 0},
		"buildings": [
			[Vector2(160, 395), 1, N, 1, 20],
			[Vector2(340, 220), 0, N, 1, 6],
			[Vector2(340, 570), 0, N, 1, 6],
			[Vector2(570, 395), 0, N, 2, 12],
			[Vector2(770, 220), 0, N, 1, 10],
			[Vector2(770, 570), 0, N, 1, 10],
			[Vector2(970, 395), 0, N, 1, 12],
			[Vector2(1140, 395), 2, N, 1, 12],
		],
	},
	{
		"name": "Géantes",
		"hint": "Les planètes Jupiter sont des tourelles : leurs lunes tirent sur les orbes ennemis proches, et elles défendent mieux. Touche une de tes planètes puis « Transformer » pour voir les autres types de planètes.",
		"ai": {2: 0},
		"buildings": [
			[Vector2(150, 395), 1, N, 2, 20],
			[Vector2(320, 210), 0, N, 1, 6],
			[Vector2(320, 580), 0, N, 1, 6],
			[Vector2(460, 395), 0, B, 1, 12],
			[Vector2(640, 240), 0, N, 1, 10],
			[Vector2(640, 550), 0, N, 1, 10],
			[Vector2(820, 395), 0, B, 1, 12],
			[Vector2(960, 210), 0, N, 1, 8],
			[Vector2(960, 580), 0, N, 1, 8],
			[Vector2(1140, 395), 2, N, 2, 18],
		],
	},
	{
		"name": "Planète rouge",
		"hint": "Les planètes Mars renforcent l'attaque de tous tes orbes, et chaque amélioration augmente ce bonus sans limite (les 2 meilleures comptent). Parfait pour percer une Jupiter très améliorée.",
		"ai": {2: 0},
		"buildings": [
			[Vector2(150, 395), 1, N, 2, 22],
			[Vector2(300, 200), 0, P, 1, 10],
			[Vector2(330, 590), 0, N, 1, 6],
			[Vector2(470, 330), 0, N, 1, 8],
			[Vector2(640, 160), 0, N, 1, 12],
			[Vector2(640, 395), 0, B, 1, 16],
			[Vector2(640, 630), 0, N, 1, 12],
			[Vector2(810, 460), 0, N, 1, 8],
			[Vector2(950, 200), 0, N, 1, 6],
			[Vector2(980, 590), 0, P, 1, 10],
			[Vector2(1130, 395), 2, N, 2, 22],
		],
	},
	{
		"name": "Moral",
		"hint": "Capturer et améliorer fait monter ton moral (étoiles en haut) : plus de défense, d'attaque et de vitesse. Perdre une planète le fait baisser. La carte est grande : glisse dans le vide pour la parcourir, pince pour zoomer.",
		"ai": {2: 1},
		"gen": [105, 5, {"richness": 0.9, "player_units": 35}],
	},
	# --- Chapter 2: duels ----------------------------------------------------
	{
		"name": "Vagues",
		"hint": "Le sélecteur Envoi (en haut à gauche) règle la part des orbes envoyés. À 25 %, tu envoies des vagues successives sans vider tes planètes. Les Sentinelles rouges sont imprenables et tirent sur tout ce qui passe : contourne-les.",
		"ai": {2: 1},
		"gen": [206, 5, {"sentinels": 1}],
	},
	{
		"name": "Carrefour",
		"hint": "Beaucoup de Jupiter neutres, et elles sont hostiles : elles tirent sur les orbes de tout le monde. Prends-les avec assez d'orbes, puis elles tireront pour toi.",
		"ai": {2: 1},
		"gen": [207, 6, {"beacon_share": 0.35}],
	},
	{
		"name": "Forteresse",
		"hint": "Une forteresse neutre garde le centre : une Jupiter de niveau 4 très défendue. Glisse en passant par plusieurs de tes planètes pour l'attaquer d'un coup, et pense aux Mars.",
		"ai": {2: 1},
		"gen": [208, 5, {"upgraded_share": 0.5, "richness": 1.3, "fortress": true}],
	},
	{
		"name": "Course",
		"hint": "Planètes neutres faibles et adversaire rapide : étends-toi vite !",
		"ai": {2: 2},
		"gen": [209, 7, {"richness": 0.6, "sentinels": 2}],
	},
	{
		"name": "Maître du duel",
		"hint": "",
		"ai": {2: 2},
		"gen": [210, 6, {"prism_share": 0.2, "center_sentinel": true, "sentinels": 1}],
	},
	# --- Chapter 3: free-for-all ---------------------------------------------
	{
		"name": "Trois empires",
		"hint": "Tes adversaires se battent aussi entre eux. Laisse-les s'affaiblir, puis frappe.",
		"ai": {2: 0, 3: 1},
		"gen": [311, 4, {"player_units": 35}],
	},
	{
		"name": "Triangle",
		"hint": "",
		"ai": {2: 1, 3: 1},
		"gen": [312, 5, {"beacon_share": 0.3, "player_level": 3, "player_units": 35, "center_sentinel": true}],
	},
	{
		"name": "Quatre coins",
		"hint": "Quatre empires, un seul survivra.",
		"ai": {2: 1, 3: 1, 4: 1},
		"gen": [413, 3, {"player_level": 3}],
	},
	{
		"name": "Ceinture d'astéroïdes",
		"hint": "",
		"ai": {2: 2, 3: 2},
		"gen": [314, 5, {"beacon_share": 0.25, "richness": 1.2, "player_level": 3, "sentinels": 2}],
	},
	{
		"name": "Chaos",
		"hint": "",
		"ai": {2: 2, 3: 2, 4: 2},
		"gen": [415, 3, {"richness": 0.8, "player_level": 3, "fortress": true}],
	},
	# --- Chapter 4: alliances ------------------------------------------------
	{
		"name": "Renfort",
		"hint": "Le vert est ton allié. Vous partagez la victoire, et tu peux lui envoyer des renforts.",
		"ai": {2: 1, 3: 1, 4: 1},
		"allies": {1: 1, 4: 1, 2: 2, 3: 2},
		"gen": [416, 3, {}],
	},
	{
		"name": "Coalition",
		"hint": "Les deux adversaires se sont alliés contre toi. Défends-toi avec des Jupiter.",
		"ai": {2: 0, 3: 0},
		"allies": {2: 2, 3: 2},
		"gen": [317, 5, {"beacon_share": 0.3, "player_level": 3, "player_units": 60}],
	},
	{
		"name": "Deux contre deux",
		"hint": "",
		"ai": {2: 2, 3: 2, 4: 2},
		"allies": {1: 1, 4: 1, 2: 2, 3: 2},
		"gen": [418, 4, {"sentinels": 1}],
	},
	{
		"name": "Encerclé",
		"hint": "",
		"ai": {2: 0, 3: 1},
		"allies": {2: 2, 3: 2},
		"gen": [321, 6, {"richness": 0.7, "player_level": 3, "player_units": 60, "sentinels": 1}],
	},
	{
		"name": "Supernova",
		"hint": "Dernière bataille : trois adversaires redoutables.",
		"ai": {2: 2, 3: 2, 4: 2},
		"gen": [420, 4, {"richness": 1.1, "player_level": 3, "fortress": true, "sentinels": 1}],
	},
]


static func count() -> int:
	return LEVELS.size()


static func chapter_of(index: int) -> int:
	return index / 5


## Builds a match config for a campaign level.
static func build(index: int) -> Dictionary:
	var def: Dictionary = LEVELS[index]
	var ai: Dictionary = def["ai"]
	var rows: Array
	var size := Game.MAP_SIZE
	var scale := 1.0
	if def.has("buildings"):
		rows = def["buildings"]
	else:
		var teams: Array = [Game.PLAYER]
		teams.append_array(ai.keys())
		var gen: Array = def["gen"]
		scale = CHAPTER_SCALE[chapter_of(index)]
		var opts: Dictionary = gen[2].duplicate()
		opts["scale"] = scale
		rows = MapGen.generate(gen[0], teams, pairs_for(gen[1], scale), opts)
		size = MapGen.map_size(scale)
	var par := par_times(rows.size(), ai.size(), scale)
	return {
		"name": "%d. %s" % [index + 1, TranslationServer.translate(def["name"])],
		"hint": TranslationServer.translate(def["hint"]) if def["hint"] != "" else "",
		"tutorial": def.get("tutorial", ""),
		"buildings": rows,
		"size": size,
		"ai": ai,
		"allies": def.get("allies", {}),
		"par": par,
		"campaign_index": index,
	}


## Neutral planet groups for a map scale: more room, more planets.
static func pairs_for(base_pairs: int, scale: float) -> int:
	return int(round(base_pairs * scale * scale * 0.9))


## Time limits for 3 and 2 stars.
static func par_times(building_count: int, ai_count: int, scale := 1.0) -> Array:
	var p3 := (30.0 + building_count * 3.0 + ai_count * 18.0) * (0.6 + 0.4 * scale)
	return [p3, p3 * 1.8]

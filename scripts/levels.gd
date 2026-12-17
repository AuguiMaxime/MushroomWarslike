class_name Levels
extends RefCounted
## Campaign definition: 4 chapters of 5 levels.
## Difficulty: 0 easy, 1 normal, 2 hard, 3 expert (see AIController.PROFILES).

const N := Building.Type.NEST
const B := Building.Type.BEACON
const P := Building.Type.PRISM

const CHAPTERS := [
	{"name": "Premières lueurs", "subtitle": "Apprendre les bases"},
	{"name": "Duel", "subtitle": "Un adversaire de plus en plus coriace"},
	{"name": "Mêlée", "subtitle": "Chacun pour soi"},
	{"name": "Alliances", "subtitle": "Équipes et coalitions"},
]

const LEVELS := [
	# --- Chapter 1: tutorial -------------------------------------------------
	{
		"name": "Éveil",
		"hint": "Glisse ton doigt de ton Nid cyan vers un bâtiment gris pour le capturer. Le plus grand nombre gagne !",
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
		"hint": "Touche un de tes Nids pour l'améliorer : il produira plus vite et stockera plus. Chaque amélioration coûte plus cher.",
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
		"name": "Phares",
		"hint": "Les Phares (losanges) tirent sur les ennemis proches et défendent mieux. Touche un de tes bâtiments pour le transformer.",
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
		"name": "Prismes",
		"hint": "Chaque Prisme (triangle) donne +15 % d'attaque à toute ton armée (2 au maximum). Garde-les à l'arrière.",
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
		"hint": "Capturer et améliorer fait monter ton moral (étoiles en haut) : plus de défense, d'attaque et de vitesse. Perdre un bâtiment le fait baisser.",
		"ai": {2: 1},
		"gen": [105, 5, {"richness": 0.9, "player_units": 35}],
	},
	# --- Chapter 2: duels ----------------------------------------------------
	{
		"name": "Vagues",
		"hint": "Le bouton Envoi règle la part des unités envoyées. À 25 %, tu envoies des vagues successives sans vider tes bâtiments.",
		"ai": {2: 1},
		"gen": [206, 5, {}],
	},
	{
		"name": "Carrefour",
		"hint": "Beaucoup de Phares ici. Attaque-les avec assez d'unités : ils défendent ×1,5 et plus.",
		"ai": {2: 1},
		"gen": [207, 6, {"beacon_share": 0.35}],
	},
	{
		"name": "Forteresse",
		"hint": "Glisse en passant par plusieurs de tes bâtiments : ils attaquent tous la cible finale en même temps.",
		"ai": {2: 1},
		"gen": [208, 5, {"upgraded_share": 0.5, "richness": 1.4}],
	},
	{
		"name": "Course",
		"hint": "Neutres faibles et adversaire rapide : étends-toi vite !",
		"ai": {2: 2},
		"gen": [209, 7, {"richness": 0.6}],
	},
	{
		"name": "Maître du duel",
		"hint": "",
		"ai": {2: 2},
		"gen": [210, 6, {"prism_share": 0.2}],
	},
	# --- Chapter 3: free-for-all ---------------------------------------------
	{
		"name": "Trois lueurs",
		"hint": "Tes adversaires se battent aussi entre eux. Laisse-les s'affaiblir, puis frappe.",
		"ai": {2: 0, 3: 1},
		"gen": [311, 4, {"player_units": 35}],
	},
	{
		"name": "Triangle",
		"hint": "",
		"ai": {2: 1, 3: 1},
		"gen": [312, 5, {"beacon_share": 0.3, "player_level": 3, "player_units": 35}],
	},
	{
		"name": "Quatre coins",
		"hint": "Quatre colonies, une seule survivra.",
		"ai": {2: 1, 3: 1, 4: 1},
		"gen": [413, 3, {"player_level": 3}],
	},
	{
		"name": "Nuit blanche",
		"hint": "",
		"ai": {2: 2, 3: 2},
		"gen": [314, 5, {"beacon_share": 0.35, "richness": 1.2, "player_level": 3}],
	},
	{
		"name": "Chaos",
		"hint": "",
		"ai": {2: 2, 3: 2, 4: 2},
		"gen": [415, 3, {"richness": 0.8, "player_level": 3}],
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
		"hint": "Les deux adversaires se sont alliés contre toi. Défends-toi avec des Phares.",
		"ai": {2: 0, 3: 0},
		"allies": {2: 2, 3: 2},
		"gen": [317, 5, {"beacon_share": 0.3, "player_level": 3, "player_units": 60}],
	},
	{
		"name": "Deux contre deux",
		"hint": "",
		"ai": {2: 2, 3: 2, 4: 2},
		"allies": {1: 1, 4: 1, 2: 2, 3: 2},
		"gen": [418, 4, {}],
	},
	{
		"name": "Encerclé",
		"hint": "",
		"ai": {2: 0, 3: 1},
		"allies": {2: 2, 3: 2},
		"gen": [321, 6, {"richness": 0.7, "player_level": 3, "player_units": 60}],
	},
	{
		"name": "Aube",
		"hint": "Dernière bataille : trois adversaires redoutables.",
		"ai": {2: 2, 3: 2, 4: 2},
		"gen": [420, 4, {"richness": 1.1, "player_level": 3}],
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
	if def.has("buildings"):
		rows = def["buildings"]
	else:
		var teams: Array = [Game.PLAYER]
		teams.append_array(ai.keys())
		var gen: Array = def["gen"]
		rows = MapGen.generate(gen[0], teams, gen[1], gen[2])
	var par := par_times(rows.size(), ai.size())
	return {
		"name": "%d. %s" % [index + 1, def["name"]],
		"hint": def["hint"],
		"tutorial": def.get("tutorial", ""),
		"buildings": rows,
		"ai": ai,
		"allies": def.get("allies", {}),
		"par": par,
		"campaign_index": index,
	}


## Time limits for 3 and 2 stars.
static func par_times(building_count: int, ai_count: int) -> Array:
	var p3 := 25.0 + building_count * 3.0 + ai_count * 15.0
	return [p3, p3 * 1.8]

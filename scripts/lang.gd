class_name Lang
extends RefCounted
## Game languages. The French text written in the code is the translation key and EN
## holds the English version. Any new visible text needs tr("...") and a line in EN.

const NAMES := {"fr": "Français", "en": "English"}

const EN := {
	# Menus
	"CONQUIERS LA GALAXIE, UNE PLANÈTE À LA FOIS": "CONQUER THE GALAXY, ONE PLANET AT A TIME",
	"Campagne   ★ %d / %d": "Campaign   ★ %d / %d",
	"Escarmouche": "Skirmish",
	"Réglages": "Settings",
	"ESCARMOUCHE": "SKIRMISH",
	"Carte générée au hasard": "Randomly generated map",
	"Adversaires : %d": "Opponents: %d",
	"Difficulté : %s": "Difficulty: %s",
	"Facile": "Easy",
	"Normal": "Normal",
	"Difficile": "Hard",
	"Expert": "Expert",
	"2 contre 2 (vert est ton allié)": "2 vs 2 (green is your ally)",
	"Jouer": "Play",
	"Retour": "Back",
	"RÉGLAGES": "SETTINGS",
	"Langue : %s": "Language: %s",
	"Effets sonores": "Sound effects",
	"Musique": "Music",
	"Vibrations": "Vibration",
	"Effacer la progression": "Erase progress",
	"Sûr ? Touche encore": "Sure? Tap again",
	"Version %s": "Version %s",
	"Menu": "Menu",
	"Chapitre %d : %s": "Chapter %d: %s",
	"Verrouillé": "Locked",
	# In-game HUD
	"ENVOI": "SEND",
	"MORAL": "MORALE",
	"PLANÈTES %d   PROD %.1f/s": "PLANETS %d   PROD %.1f/s",
	"MISSION": "MISSION",
	"C'est parti !": "Let's go!",
	"Objectif : détruis tes adversaires ou prends toutes les planètes.": "Goal: destroy your opponents or take every planet.",
	"PAUSE": "PAUSED",
	"Reprendre": "Resume",
	"Recommencer": "Restart",
	"Portée des tourelles": "Turret range",
	"Quitter": "Quit",
	"VICTOIRE": "VICTORY",
	"DÉFAITE": "DEFEAT",
	"Temps : %d:%02d": "Time: %d:%02d",
	"3 étoiles en moins de %d:%02d": "3 stars in under %d:%02d",
	"Nouveau record !": "New record!",
	"Niveau suivant": "Next level",
	"Rejouer": "Play again",
	"Touche ta planète": "Tap your planet",
	"Glisse pour attaquer": "Swipe to attack",
	"Niveau %d": "Level %d",
	"N%d": "L%d",
	# Planet card
	"NIV. %d": "LV. %d",
	"Orbes stationnés : %d / %d": "Stationed orbs: %d / %d",
	"Production": "Production",
	"Capacité": "Capacity",
	"Défense": "Defense",
	"Portée": "Range",
	"Puissance": "Firepower",
	"%d orbes/s": "%d orbs/s",
	"Attaque orbes": "Orb attack",
	"Défense orbes": "Orb defense",
	"Blindage tirs": "Shot armor",
	"+%d %%": "+%d%%",
	"Améliorer\n%d orbes": "Upgrade\n%d orbs",
	"Améliorer\n%d / %d orbes": "Upgrade\n%d / %d orbs",
	"Niveau\nunique": "Single\nlevel",
	"Transformation\nen cours": "Transforming\n...",
	"Transformer": "Transform",
	"Transformer (%d)": "Transform (%d)",
	"%d\norbes": "%d\norbs",
	"ATTENTION": "WARNING",
	"Annuler": "Cancel",
	"Cette planète a été améliorée %d fois (niveau %d). La transformer la remet au niveau 1.": "This planet has been upgraded (x%d, level %d). Transforming it resets it to level 1.",
	"Ta %s a déjà été améliorée %d fois (niveau %d).\nLa transformer en %s la ramène au niveau 1 : ces améliorations seront perdues.": "Your %s is already upgraded (x%d, level %d).\nTransforming it into %s resets it to level 1: those upgrades will be lost.",
	# Planets
	"Terre": "Earth",
	"Jupiter": "Jupiter",
	"Mars": "Mars",
	"Sentinelle": "Sentinel",
	"produit des orbes": "produces orbs",
	"tourelle": "turret",
	"renforce l'armée": "boosts your army",
	"hostile, imprenable": "hostile, cannot be captured",
	"Planète habitée : produit des orbes en continu. Chaque amélioration augmente la production, la capacité et la défense.": "Inhabited planet: produces orbs continuously. Each upgrade increases production, capacity and defense.",
	"Géante gazeuse : ses lunes tirent sur les orbes ennemis à portée. Chaque amélioration ajoute une lune et des tirs plus puissants : très chère à prendre une fois bien améliorée. Ne produit rien.": "Gas giant: its moons fire at enemy orbs in range. Each upgrade adds a moon and stronger shots, so a well-upgraded one is very costly to capture. Produces nothing.",
	"Planète guerrière : ne produit rien, mais renforce l'attaque de tous tes orbes et les blinde contre les tirs des Jupiter et des Sentinelles (+15 %, puis +12 % par niveau, sans limite). L'arme pour percer une Jupiter. Les 2 meilleures Mars comptent.": "Warrior planet: produces nothing, but boosts the attack of all your orbs and armors them against Jupiter and Sentinel fire (+15%, then +12% per level, no limit). The weapon to break a Jupiter. Your 2 best Mars planets count.",
	"Planète hostile imprenable : elle tire sur tous les orbes qui passent à sa portée et détruit ceux qu'on lui envoie.": "Hostile planet that cannot be captured: it fires at every orb in range and destroys any sent to it.",
	# Chapters
	"Premier contact": "First Contact",
	"Apprendre les bases": "Learn the basics",
	"Duel": "Duel",
	"Un adversaire de plus en plus coriace": "One opponent, tougher every time",
	"Mêlée": "Free-for-All",
	"Chacun pour soi": "Every empire for itself",
	"Alliances": "Alliances",
	"Équipes et coalitions": "Teams and coalitions",
	# Levels
	"Décollage": "Liftoff",
	"Glisse ton doigt de ta planète cyan vers une planète grise pour envoyer tes orbes et la capturer. Le plus grand nombre gagne !": "Swipe from your cyan planet to a gray planet to send your orbs and capture it. The bigger number wins!",
	"Croissance": "Growth",
	"Touche une de tes Terres : le jeu se met en pause et sa fiche s'ouvre. Améliorer augmente sa production et sa capacité, sans limite de niveau, mais chaque amélioration coûte plus cher.": "Tap one of your Earths: the game pauses and its card opens. Upgrading increases its production and capacity, with no level limit, but each upgrade costs more.",
	"Géantes": "Giants",
	"Les planètes Jupiter sont des tourelles : leurs lunes tirent sur les orbes ennemis proches, et elles défendent mieux. Touche une de tes planètes puis « Transformer » pour voir les autres types de planètes.": "Jupiter planets are turrets: their moons fire at nearby enemy orbs, and they defend better. Tap one of your planets, then \"Transform\", to see the other planet types.",
	"Planète rouge": "Red Planet",
	"Les planètes Mars renforcent l'attaque de tous tes orbes, et chaque amélioration augmente ce bonus sans limite (les 2 meilleures comptent). Parfait pour percer une Jupiter très améliorée.": "Mars planets boost the attack of all your orbs, and each upgrade raises that bonus without limit (your 2 best count). Perfect for breaking a highly upgraded Jupiter.",
	"Moral": "Morale",
	"Capturer et améliorer fait monter ton moral (étoiles en haut) : plus de défense, d'attaque et de vitesse. Perdre une planète le fait baisser. La carte est grande : glisse dans le vide pour la parcourir, pince pour zoomer.": "Capturing and upgrading raise your morale (stars at the top): more defense, attack and speed. Losing a planet lowers it. The map is large: swipe on empty space to move around, pinch to zoom.",
	"Vagues": "Waves",
	"Le sélecteur Envoi (en haut à gauche) règle la part des orbes envoyés. À 25 %, tu envoies des vagues successives sans vider tes planètes. Les Sentinelles rouges sont imprenables et tirent sur tout ce qui passe : contourne-les.": "The Send selector (top left) sets the share of orbs you send. At 25%, you send wave after wave without emptying your planets. Red Sentinels cannot be captured and fire at everything that passes: go around them.",
	"Carrefour": "Crossroads",
	"Beaucoup de Jupiter neutres, et elles sont hostiles : elles tirent sur les orbes de tout le monde. Prends-les avec assez d'orbes, puis elles tireront pour toi.": "Lots of neutral Jupiters, and they are hostile: they fire at everyone's orbs. Capture them with enough orbs and they will fire for you.",
	"Forteresse": "Fortress",
	"Une forteresse neutre garde le centre : une Jupiter de niveau 4 très défendue. Glisse en passant par plusieurs de tes planètes pour l'attaquer d'un coup, et pense aux Mars.": "A neutral fortress guards the center: a heavily defended level 4 Jupiter. Swipe across several of your planets to attack it all at once, and remember Mars.",
	"Course": "Race",
	"Planètes neutres faibles et adversaire rapide : étends-toi vite !": "Weak neutral planets and a fast opponent: expand quickly!",
	"Maître du duel": "Duel Master",
	"Trois empires": "Three Empires",
	"Tes adversaires se battent aussi entre eux. Laisse-les s'affaiblir, puis frappe.": "Your opponents fight each other too. Let them wear each other down, then strike.",
	"Triangle": "Triangle",
	"Quatre coins": "Four Corners",
	"Quatre empires, un seul survivra.": "Four empires, only one will survive.",
	"Ceinture d'astéroïdes": "Asteroid Belt",
	"Chaos": "Chaos",
	"Renfort": "Backup",
	"Le vert est ton allié. Vous partagez la victoire, et tu peux lui envoyer des renforts.": "Green is your ally. You share the victory, and you can send them reinforcements.",
	"Coalition": "Coalition",
	"Les deux adversaires se sont alliés contre toi. Défends-toi avec des Jupiter.": "Both opponents have teamed up against you. Defend yourself with Jupiters.",
	"Deux contre deux": "Two vs Two",
	"Encerclé": "Surrounded",
	"Supernova": "Supernova",
	"Dernière bataille : trois adversaires redoutables.": "Final battle: three formidable opponents.",
}


## Registers both languages. French is registered too, otherwise Godot would fall
## back to English when the locale is French.
static func setup() -> void:
	var fr := Translation.new()
	fr.locale = "fr"
	var en := Translation.new()
	en.locale = "en"
	for key: String in EN:
		fr.add_message(key, key)
		en.add_message(key, EN[key])
	TranslationServer.add_translation(fr)
	TranslationServer.add_translation(en)


## Applies a language code, or the device language when it is empty: French on a
## French device, English everywhere else.
static func apply(code: String) -> void:
	if not NAMES.has(code):
		code = "fr" if OS.get_locale_language() == "fr" else "en"
	TranslationServer.set_locale(code)


static func current() -> String:
	return TranslationServer.get_locale().left(2)

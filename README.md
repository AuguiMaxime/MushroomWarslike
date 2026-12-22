# Universe Attack

Jeu mobile de stratégie temps réel « tap & send » dans l'espace : envoie tes orbes
capturer des planètes. Boucle de jeu inspirée de Mushroom Wars 2.
Godot **4.7.2**, cible Android / Google Play. Le design est dans [docs/GDD.md](docs/GDD.md).

## Lancer le jeu
1. Cloner le repo (par exemple dans `D:\Mushroom wars`).
2. Ouvrir Godot 4.7.2, faire **Importer**, choisir `project.godot`, puis appuyer sur **F5**.
3. La souris simule le tactile.

## Contenu
- **Campagne** : 20 niveaux en 4 chapitres (bases, duels, mêlées à 3-4, alliances).
  1 à 3 étoiles selon le temps, niveaux débloqués un par un, progression sauvegardée.
- **Escarmouche** : carte générée, 1 à 3 adversaires, 4 difficultés, option 2 contre 2.
- **Réglages** : vibrations, effacer la progression (sons et musique apparaissent dès qu'on en ajoute).
- En partie : pause (et bouton retour Android), vitesse x1/x2, chrono, moral, écran de fin.

## Contrôles
- **Glisser** d'une de tes planètes (cyan) vers une autre : tu envoies le % d'orbes affiché en haut à gauche.
- **Glisser en passant par plusieurs** de tes planètes : elles envoient toutes vers la cible finale.
- **Toucher** une de tes planètes : le jeu se met en pause et sa fiche s'ouvre (Améliorer / Transformer, coût payé en orbes).
- **Glisser dans le vide** : déplacer la carte. **Pincer** (ou molette) : zoomer.
  En glissant une attaque vers le bord de l'écran, la carte défile.
- Bouton **Envoi %** : 25 / 50 / 75 / 100.

## But
Détruire tous les adversaires (ou posséder toute la carte). Tu commences avec une seule Terre.

## Planètes
| Style | Type | Rôle |
|---|---|---|
| Terre (océans, nuages) | Terre | Produit des orbes (niveaux illimités, coût croissant, grossit avec le niveau) |
| Jupiter (bandes, lunes) | Jupiter | Tourelle : toutes ses lunes tirent à chaque salve, dégâts et défense qui montent fort avec le niveau (illimité). Neutre, elle tire sur tout le monde |
| Mars (rouge) | Mars | Attaque et blindage contre les tirs de tous tes orbes : +15 %, puis +12 % par niveau (illimité), un peu de défense. Les 2 meilleures comptent |
| Sentinelle (obsidienne, failles rouges) | Sentinelle | Neutre, imprenable : tire sur tous les orbes à portée et détruit ceux qu'on lui envoie |

Transformer une planète coûte 15 orbes et joue une animation de transformation.
Les points sous une planète indiquent son niveau, l'anneau autour sa garnison. Les étoiles sous la barre du haut montrent ton moral.

## Sons
Le jeu est muet pour l'instant. Pour en ajouter, dépose des `.wav` dans `assets/sfx/`
(`click`, `send`, `shot`, `capture`, `lost`, `upgrade`, `victory`, `defeat`) et une musique
`assets/music/ambient.ogg` (ou `.wav`) : ils sont branchés automatiquement.

## Code
- `scripts/app.gd` (autoload `App`) : sauvegarde, réglages, navigation entre écrans.
- `scripts/lang.gd` : les langues (français et anglais). Tout nouveau texte affiché passe par `tr("texte français")` et reçoit sa ligne anglaise dans `EN`.
- `scripts/audio.gd` (autoload `Audio`) : sons et musique, si les fichiers existent.
- `shaders/planet.gdshader` : les planètes procédurales (Terre, Jupiter, Mars, transformation).
- `shaders/space.gdshader`, `scripts/space_background.gd` : le fond spatial (nébuleuses, étoiles, parallaxe).
- `scripts/space_art.gd` : ressources graphiques partagées (matériaux, halo, police grasse).
- `scripts/levels.gd` : la campagne (chapitres, niveaux, indices, difficulté, alliances).
- `scripts/map_gen.gd` : générateur de cartes symétriques (équitables).
- `scripts/menu.gd`, `scripts/campaign_menu.gd` : menus.
- `scripts/game.gd` : la partie (carte, règles, moral, alliances, tactile, victoire).
- `scripts/building.gd` : les planètes (stats et équilibrage en constantes en haut du fichier).
- `scripts/swarm.gd` : les groupes d'orbes en vol (trajectoire courbe, traînée).
- `scripts/ai.gd` : l'IA (expansion, défense, amélioration).
- `scripts/hud.gd` : l'interface.
- `scripts/fx.gd` : les effets visuels.
- `tools/balance_sim.tscn` : simulateur d'équilibrage, une IA joue à ta place :
  `godot --headless --fixed-fps 30 res://tools/balance_sim.tscn -- <niveau> <parties> <difficulté>`.

## Export Android
Le guide complet est dans [docs/PLAY_STORE.md](docs/PLAY_STORE.md). Deux presets sont fournis dans `export_presets.cfg` : **APK (test)** pour installer sur ton
téléphone, et **AAB (Play Store)** pour la Play Console. Avant le premier export :
1. Dans l'éditeur, faire **Éditeur, puis Gérer les modèles d'export**, et télécharger ceux de la 4.7.2.
2. Installer le SDK Android (via Android Studio) et un JDK 17, puis renseigner leurs chemins dans
   **Éditeur, puis Paramètres de l'éditeur, puis Export, puis Android**.
3. Créer un keystore de release (garde-le précieusement et ne le commite jamais) et le renseigner
   dans le preset.
4. Pour l'AAB : **Projet, puis Installer le modèle de build Android**. Le preset AAB utilise le build Gradle.

# Glowfront (titre de travail)

Jeu mobile de stratégie temps réel « tap & send » inspiré de la boucle de Mushroom Wars 2.
Godot **4.7.2**, cible Android / Google Play. Le design est dans [docs/GDD.md](docs/GDD.md).

## Lancer le jeu
1. Cloner le repo (par exemple dans `D:\Mushroom wars`).
2. Ouvrir Godot 4.7.2, faire **Importer**, choisir `project.godot`, puis appuyer sur **F5**.
3. La souris simule le tactile.

## Contenu
- **Campagne** : 20 niveaux en 4 chapitres (bases, duels, mêlées à 3-4, alliances).
  1 à 3 étoiles selon le temps, niveaux débloqués un par un, progression sauvegardée.
- **Escarmouche** : carte générée, 1 à 3 adversaires, 4 difficultés, option 2 contre 2.
- **Réglages** : sons, musique, vibrations, effacer la progression.
- En partie : pause (et bouton retour Android), vitesse x1/x2, chrono, moral, écran de fin.

## Contrôles
- **Glisser** d'un de tes bâtiments (cyan) vers un autre : tu envoies le % affiché en haut à gauche.
- **Glisser en passant par plusieurs** de tes bâtiments : ils envoient tous vers la cible finale.
- **Toucher** un de tes bâtiments : panneau Améliorer / Convertir (le coût est payé en unités).
- Bouton **Envoi %** : 25 / 50 / 75 / 100.

## Bâtiments
| Forme | Type | Rôle |
|---|---|---|
| Hexagone | Nid | Produit des unités (4 niveaux) |
| Losange | Phare | Tire sur les ennemis à portée, grosse défense (4 niveaux) |
| Triangle | Prisme | +15 % d'attaque globale (2 Prismes max comptés) |

Les points sous un bâtiment indiquent son niveau. Les étoiles sous la barre du haut montrent ton moral.

## Code
- `scripts/app.gd` (autoload `App`) : sauvegarde, réglages, navigation entre écrans.
- `scripts/audio.gd` (autoload `Audio`) : sons et musique.
- `scripts/levels.gd` : la campagne (chapitres, niveaux, indices, difficulté, alliances).
- `scripts/map_gen.gd` : générateur de cartes symétriques (équitables).
- `scripts/menu.gd`, `scripts/campaign_menu.gd` : menus.
- `scripts/game.gd` : la partie (carte, règles, moral, alliances, tactile, victoire).
- `scripts/building.gd` : les bâtiments (stats et équilibrage en constantes en haut du fichier).
- `scripts/swarm.gd` : les groupes d'unités en vol.
- `scripts/ai.gd` : l'IA (expansion, défense, amélioration).
- `scripts/hud.gd` : l'interface.
- `scripts/fx.gd` : les effets visuels.
- `tools/gen_audio.py` : génère les sons et la musique (originaux, `python3 tools/gen_audio.py`).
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

# Glowfront : Game Design Document (v0.1)

> Titre de travail. Jeu mobile de stratégie temps réel « tap & send », inspiré de la boucle de
> gameplay de Mushroom Wars 2, avec un univers, un style et des mécaniques originales.
> **Étape 1 (décision de Max) :** reproduire fidèlement les mécaniques pour tester, avec des visuels
> neutres provisoires, puis customiser. Le thème et les idées du §4 viennent après.
> Moteur : **Godot 4.7.2**. Cible : **Android (Google Play)**, puis éventuellement iOS.

---

## 1. Ce qu'on retient de Mushroom Wars 2 (recherche)

| Élément | Dans MW2 | Ce qu'on en fait |
|---|---|---|
| **Boucle** | On envoie ses troupes d'un bâtiment à un autre d'un glissé de doigt. Le plus gros nombre gagne. | Identique : c'est le cœur du genre. |
| **Village** | Produit des unités jusqu'à un plafond. 3 améliorations (capacité et vitesse de production), petit bonus de défense. | **Nid** : même rôle. |
| **Tour** | Ne produit rien, stocke des troupes, tire sur les ennemis à portée. Gros bonus de défense. L'amélioration augmente la portée et la cadence. | **Phare** : même rôle. |
| **Forge** | Ne produit rien, pas de bonus de défense, donne un bonus d'attaque global. Pas d'amélioration. | **Prisme** : bonus d'attaque global (dégressif à partir de 2). |
| **Conversion** | On peut changer le type d'un bâtiment contre des troupes. | Gardé. |
| **Amélioration** | Coûte des troupes du bâtiment. | Gardé. |
| **Envoi en %** | Curseur 25/50/75/100 %. Le 25 % sert à envoyer des vagues répétées. | Bouton cyclique 25/50/75/100 %. |
| **Moral** | 0 à 5 étoiles, chaque étoile donne +25 % de défense, +5 % d'attaque et +10 % de vitesse. Il monte avec les victoires, les améliorations et les kills de tours. | **Élan** : version simplifiée (voir §3). |
| **Héros** | 2 héros par tribu, 4 compétences chacun, chargées par les « âmes » des unités tombées. | **Commandants** à 3 pouvoirs (v2). |
| **Modes** | Campagne de 4 × 50 missions, escarmouche contre l'IA, PvP 1v1 et 2v2, ligues. | Campagne et escarmouche d'abord, PvP plus tard. |
| **Monétisation** | F2P : coffres, cartes de compétences, or, pubs pour accélérer les coffres, événements. | F2P « fair », voir §7. |

Conseils de joueurs relevés (utiles pour l'IA et l'équilibrage) : prendre d'abord les neutres
proches et peu défendus, garder les tours au front et les forges à l'arrière, améliorer
l'arrière avant le front, envoyer des renforts qui traversent le front au moment de l'attaque.

Sources : [Wikipedia – Mushroom Wars 2](https://en.wikipedia.org/wiki/Mushroom_Wars_2),
[LevelWinner – guide débutant](https://www.levelwinner.com/mushroom-wars-2-beginners-guide-tips-tricks-strategies/),
[BlueStacks – tips](https://www.bluestacks.com/blog/game-guides/mushroom-wars-2-ultimate-tower-defense-rts/mw2-tips-tricks-en.html).

---

## 2. Notre univers (proposition, à valider)

**Pitch :** des colonies de lucioles se disputent une forêt nocturne. Chaque camp a sa couleur
de lumière. Capturer un bâtiment, c'est l'**allumer** à sa couleur. La carte finit littéralement
illuminée par le vainqueur.

- **Direction artistique :** fond sombre, formes géométriques épurées, néons et halos
  (bioluminescence), animations « juicy » (pulsations, particules, secousses légères).
  Lisible en un coup d'œil sur un petit écran.
- **Unités :** des lucioles (points lumineux en essaim), ce qui est léger à afficher, même à des centaines.
- **Factions (couleurs) :** Cyan (joueur), Magenta, Ambre, Vert acide. Neutres en gris.
- **Orientation :** paysage (meilleure lisibilité des cartes, comme dans le genre).

---

## 3. Règles de base (implémentées dans le prototype)

### Bâtiments
| Type | Produit | Capacité (niv. 1/2/3/4) | Défense | Spécial |
|---|---|---|---|---|
| **Nid** | 1 / 1,5 / 2 / 2,5 u/s | 30 / 50 / 80 / 120 | ×1,0 / 1,1 / 1,2 / 1,3 | Seul producteur |
| **Phare** | — | 20 / 35 / 50 / 70 | ×1,5 / 1,75 / 2,0 / 2,25 | Tire sur les ennemis à portée (portée et cadence par niveau) |
| **Prisme** | — | 20 | ×1,0 | +15 % d'attaque globale par Prisme (max 2 comptés) |

- **Améliorer :** 3 améliorations, de plus en plus chères : 10, puis 20, puis 30 unités du bâtiment (niv. 1 → 2 → 3 → 4). Seuls le Nid et le Phare s'améliorent.
- **Convertir :** coûte 15 unités. Le niveau revient à 1.
- **Neutres :** garnison fixe, pas de production.
- Au-dessus de la capacité, il n'y a plus de production, et les unités en trop retombent lentement.

### Combat
- Unités entrantes amies : on les ajoute à la garnison.
- Unités ennemies : `force_attaque = n × bonus_attaque_attaquant`,
  `force_défense = garnison × défense_bâtiment`. Si l'attaque dépasse la défense, le bâtiment
  est capturé avec le reste, sinon la garnison est réduite d'autant.
- Deux essaims ennemis qui se croisent ne se battent pas (v1). À tester en v2.

### Moral (implémenté, valeurs du genre)
De 0 à 5 étoiles par joueur. Chaque étoile donne **+25 % de défense, +5 % d'attaque et +10 % de vitesse**.
Gains : capture +0,25, amélioration +0,15, ennemi abattu par un Phare +0,01. Perte : bâtiment
perdu −0,35. Les étoiles du joueur s'affichent sous la barre de puissance.

### Contrôles tactiles
- **Glisser** d'un de ses bâtiments vers une cible : on envoie le % choisi.
- **Glisser en passant sur plusieurs** de ses bâtiments : multi-sélection, tous envoient.
- **Appui** sur un de ses bâtiments : panneau Améliorer / Convertir.
- Bouton **%** : 25 / 50 / 75 / 100.

### Victoire
Un camp est éliminé quand il n'a plus de bâtiment ni d'unité en vol. Le dernier camp en jeu gagne.

---

## 4. Notre sauce (idées originales, à trier avec toi)

1. **Cycle jour / nuit en cours de partie :** la nuit, les Phares voient plus loin mais les Nids
   produisent moins. Ça crée des fenêtres d'attaque qu'on voit venir.
2. **Commandants** (au lieu des héros) avec 3 pouvoirs chargés par les lucioles tombées, par exemple
   *Éclipse* (aveugle un Phare 5 s), *Essaim* (+30 % de vitesse sur un envoi) ou *Aurore*
   (double la production d'un Nid 10 s).
3. **Bâtiment 4, le Sanctuaire :** sur certaines cartes seulement. Celui qui le tient charge ses
   pouvoirs plus vite. C'est un point chaud au centre.
4. **Campagne en mode « roguelite léger » :** une carte de route avec des embranchements. Entre les
   batailles, on choisit des **reliques** (par exemple « les Prismes comptent jusqu'à 3 »), ce
   qui rend chaque run différent et donne de la rejouabilité sans pay-to-win.
5. **Terrain :** rivières, avec des ponts qui forcent les trajets, et brouillard. Variantes de cartes.
6. **Défis quotidiens** sur une carte fixe avec un classement mondial au temps de victoire.

---

## 5. IA

- **v1 (prototype) :** toutes les 1 à 2 s, chaque bâtiment IA évalue les cibles par
  `score = gain / (coût_estimé × distance)`. Il attaque si ses unités dépassent la défense estimée
  avec une marge, renforce un allié menacé, et améliore ses Nids quand il est riche.
- **v2 (fait) :** 4 profils (Facile, Normal, Difficile, Expert) : temps de réaction, marge de sécurité,
  part gardée en défense, erreur d'estimation des garnisons, conversions en Phare au front, aide aux alliés.

---

## 6. Modes et progression (feuille de route)

| Étape | Contenu |
|---|---|
| **M0, prototype** | ✓ 1 carte, 1 joueur contre 2 IA, 3 bâtiments, amélioration et conversion |
| **M0.5, jeu complet** (ce repo) | ✓ Menus, campagne de 20 niveaux, étoiles, sauvegarde, escarmouche, 4 difficultés d'IA, alliances, sons et musique |
| **M1, vertical slice** | DA finale, sons, 10 cartes de campagne, menu, sauvegarde, réglages |
| **M2, contenu** | Commandants et pouvoirs, Élan, 40+ cartes, escarmouche configurable |
| **M3, publication** | Monétisation, analytics, Play Console (test interne, puis fermé, puis production) |
| **M4, live** | Défis quotidiens, événements, PvP asynchrone ou temps réel |

---

## 7. Monétisation (normes du genre, version « fair »)

- **Gratuit** avec **pubs récompensées uniquement** (pas d'interstitiels forcés) : doubler une
  récompense, retenter un niveau, obtenir une relique bonus.
- **Cosmétiques :** couleurs et effets de lumière, skins de bâtiments et de commandants.
- **Passe saisonnier** (gratuit et premium) avec des cosmétiques.
- **« Supprimer les pubs »** en achat unique.
- Pas de pay-to-win en PvP : les commandants se débloquent en jouant.

Pour le Play Store, il faudra Google Play Billing et AdMob (plugins Godot Android), une
politique de confidentialité, le questionnaire de classification du contenu et le formulaire
« sécurité des données ».

---

## 8. Technique

- Godot 4.7.2, rendu **Compatibility** (meilleure couverture Android), résolution de base
  1280×720 en paysage, étirement `canvas_items` / `expand`.
- Tout est dessiné en code pour le prototype (`_draw`) : aucun asset à gérer pour l'instant.
- Export Android : preset dans `export_presets.cfg` (arm64-v8a, `com.auguimaxime.ultimatefart2027`).
  Pour l'export, il faut installer les templates d'export et configurer le SDK Android et un
  keystore dans l'éditeur, puis produire un **AAB** pour la Play Console.

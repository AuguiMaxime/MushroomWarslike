# Publier sur le Google Play Store

## 1. Une fois : préparer l'éditeur
1. Dans Godot 4.7.2, faire **Éditeur, puis Gérer les modèles d'export**, et télécharger ceux de la 4.7.2.
2. Installer **Android Studio** (il apporte le SDK Android) et un **JDK 17**.
3. Dans **Éditeur, puis Paramètres de l'éditeur, puis Export, puis Android**, renseigner le chemin du SDK
   et celui du JDK.
4. Faire **Projet, puis Installer le modèle de build Android** (nécessaire pour l'AAB).

## 2. Une fois : la clé de signature (upload key)
En ligne de commande (keytool est fourni avec le JDK) :
```
keytool -genkeypair -v -keystore glowfront-upload.keystore -alias glowfront -keyalg RSA -keysize 2048 -validity 10000
```
Garde ce fichier et son mot de passe **en lieu sûr, hors du repo** (le `.gitignore` bloque déjà les `.keystore`).
Dans le preset **Android AAB (Play Store)**, renseigner Release keystore, utilisateur (`glowfront`) et mot de passe.
Ils sont stockés dans `.godot/export_credentials.cfg`, qui n'est pas commité.

## 3. Tester sur ton téléphone
Active le mode développeur et le débogage USB, branche le téléphone, puis clique sur l'icône Android
en haut à droite de l'éditeur (déploiement en un clic). Tu peux aussi exporter le preset **APK (test)**.

## 4. Construire l'AAB
**Projet, puis Exporter**, choisir **Android AAB (Play Store)**, puis **Exporter le projet**
(décocher « Exporter avec débogage »). À chaque nouvelle version, augmenter `version/code` dans le preset.

## 5. Play Console
1. Créer un compte développeur (frais uniques de 25 $), puis **Créer une application**.
2. Remplir la fiche avec le contenu de `store/LISTING.md` et les images de `store/`.
3. Héberger `store/privacy-policy.md` en ligne (une page GitHub Pages ou Google Sites suffit) et coller l'URL.
4. Remplir la classification du contenu, la sécurité des données (« aucune donnée collectée ») et le public cible.
5. Envoyer l'AAB en **test interne**, puis en **test fermé**.
   Les comptes développeur personnels récents doivent faire un test fermé avec au moins 12 testeurs
   pendant 14 jours avant de pouvoir passer en production. Vérifie la règle à jour dans la Play Console.
6. Vérifier que le **niveau d'API cible** respecte l'exigence actuelle de Google Play (la Play Console
   affiche un avertissement sinon). On peut le forcer dans le preset (`gradle_build/target_sdk`).

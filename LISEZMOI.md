# mod-turtle-content (français)

Contenu Turtle WoW pour AzerothCore 3.3.5a : **nouvelles zones, PNJ, quêtes, objets, butin, donjons et deux nouvelles races jouables, le Goblin (Horde) et le Haut-elfe (Alliance)**, dans un seul module complet (SQL et C++ du serveur, patchs client, cartes, outils, docs).

**Testé avec :** le client WoW 3.3.5a **HD 32 bits venant de ChromieCraft** (recommandé pour les meilleurs résultats). Un autre client 3.3.5a peut marcher, avec des différences possibles. Serveur : AzerothCore `b4bbae96` avec mod-playerbots, `Expansion = 1`, MySQL en **mode strict** (tous les SQL testés deux fois en mode strict).

## 🧒 Explication pour un enfant de 5 ans
Ton jeu est une maison de Lego. Ce module est une grande boîte de Lego avec de nouvelles terres et deux nouveaux héros : le **Goblin** et le **Haut-elfe**.
1. **La cuisine (le serveur)** reçoit le module et les fichiers de cartes.
2. **La chambre de chaque joueur (le client)** reçoit 3 petits fichiers (`patch-y`, `patch-z`, `patch-r`).
3. **Le petit magicien** (`PATCHER_WowTurtle.bat`) fait une **copie** du jeu, `WowTurtle.exe`, qui sait montrer le Haut-elfe sans planter. **Ton vrai jeu n'est jamais abîmé.** Pas content ? Tu jettes la copie. 🗑️

## Installation (dans cet ordre)

### 1. Chaque joueur — le client
1. Copie `client\patch-y.mpq`, `patch-z.mpq` et `patch-r.mpq` dans le dossier **`Data`** du client (remplace les anciens, garde une copie avant). **Ne les renomme pas** : le jeu charge les patchs par ordre alphabétique. Si ton client a déjà un `patch-x.mpq` (ciels HD, environ 90 Mo), prends plutôt le `patch-z.mpq` de `client\OPTION-CLIENT-HD`.
2. Supprime le dossier **`Cache`** du client.
3. Copie `client\WowTurtle_patcher\PATCHER_WowTurtle.bat` et `TurtlePatcher.ps1` **à côté de `Wow.exe`** (dossier du jeu, pas `Data`), puis double-clique sur le `.bat`. Tu dois voir un message vert **« OK : WowTurtle.exe créé »**. Lance le jeu avec **`WowTurtle.exe`**.
4. Facultatif : `client\CHECK_CLIENT.bat` (ne change rien, signale les différences).

**Comment marche le patcher ?** Le `Wow.exe` d'origine a un petit tiroir qui ne contient que 22 races. Le Haut-elfe est le numéro 23 : plus de place, le jeu plante à la création du personnage. Le patcher fabrique `WowTurtle.exe`, une copie avec un plus grand tiroir (64 races). Il vérifie chaque octet avant ; si ton `Wow.exe` n'est pas le bon (3.3.5a build 12340, 32 bits) il s'arrête sans rien changer. `Wow.exe` n'est **jamais** modifié ; pour tout enlever, supprime `WowTurtle.exe`. Seule la **création** d'un Haut-elfe demande `WowTurtle.exe`. Le client 64 bits n'est pas patché.

### 2. Le serveur — données de cartes (worldserver arrêté)
Les cartes sont **toutes faites** : rien à reconstruire. Il faut environ 3 Go libres, plus la place de la sauvegarde.
1. Double-clique sur `server-data\INSTALLER-CARTES.bat`. Il cherche le dossier `Data` de ton serveur (celui qui contient `maps`, `vmaps`, `mmaps`, `dbc`) ; s'il ne le trouve pas, colle-le. Il sauvegarde chaque fichier remplacé, puis copie les cartes.
2. Pour revenir en arrière : `server-data\ANNULER-CARTES.bat`.
3. Linux : sauvegarde ton `Data`, puis copie `server-data/maps`, `vmaps` et `mmaps` par-dessus.

Ces cartes sont faites pour les données d'AzerothCore 3.3.5a de décembre 2026 (vmaps 4.8). Si ton serveur dit au démarrage que les vmaps ou mmaps ont la mauvaise version, ton AzerothCore est trop vieux ou trop récent pour elles.

### 3. Le serveur — le module
1. Copie ce dossier dans `azerothcore-wotlk\modules\mod-turtle-content`.
2. **Relance CMake et recompile** (le module contient du C++, dont `mod_turtle_content_races.cpp`).
3. Copie `conf\mod_turtle_content.conf.dist` avec tes autres configs de modules (facultatif).
4. **Sauvegarde `acore_world`**, puis démarre le worldserver : les SQL de `data\sql\db-world\` s'appliquent tout seuls.
5. Dans `Server.log` : les mises à jour `mod_turtle_…` appliquées, puis `mod-turtle-content: … creatures and … gameobjects from Turtle WoW are loaded`.

**Retour en arrière :** restaure ta sauvegarde de base, retire le dossier du module, remets les `Data` sauvegardés et les anciens `patch-*.mpq`. Des fichiers d'annulation sont dans `sql_rollback\`.

## 🧝 Les deux races
| Race | Camp | Zone de départ |
|---|---|---|
| **Goblin** | Horde | Blackstone Island |
| **Haut-elfe** | Alliance | Thalassian Highlands + Alah'Thalas |

Options (`mod_turtle_content.conf`, `1` par défaut) : `TurtleContent.Races.Enable` (création des races), `TurtleContent.Races.DeathKnight` (chevaliers de la mort goblin / haut-elfe), `TurtleContent.Races.TurtleRacials` (sorts de race Turtle).

## ⚠️ Limites connues
- **Vérifié sur un serveur d'essai avec des robots** : installation sur une base vide, création des deux races, quêtes acceptées et rendues par commandes, combats de boss, montures, bateaux. Tout n'a pas été vu à l'écran par un vrai joueur : signale ce qui cloche.
- AzerothCore : le SQL des races marche avec l'ancien et le nouveau format (`raceMask`, mise à jour `2026_12_08_04`). Le **C++ n'a été compilé que sur `b4bbae96`**.
- Certaines créatures Turtle sont trop grandes ou trop petites (corrigé dans une prochaine version). Quelques-unes, trop grandes sous un plafond, se battent mal.
- **Pas dans cette version** : les raids de Karazhan, Black Morass, Timbermaw Hold, Scarlet Citadel, les talents et les règles de combat de Turtle.
- Yeux des Haut-elfes **verts** (modèle Elfe de sang), pas bleus.
- Chevalier de la mort refusé pour **toutes** les races si `Expansion = 1` (règle du serveur).
- Carte du monde : l'île de Blackstone est dessinée sur Kalimdor. Sur Azeroth, Thalassian Highlands et Alah'Thalas sont cliquables mais gardent le dessin WotLK.
- Quêtes 39980 / 39981 sans donneur ; 80115 à 80119 anciennes lettres sans donneur (mortes aussi chez Turtle) ; 80388 : hardcore, niveau 1 seulement.
- Certaines quêtes demandent Joaillerie 200, des objets d'ingénieur ou du minerai.
- Playerbots avec les nouvelles races : non testé en entier. Création de personnage vérifiée en 1024×768 et 1280×1024 seulement.
- Le patcher a été testé avec Warden actif (aucune détection) et sur un vrai Windows.

Détails techniques (zones, IDs, outils) : voir `README.md` (anglais) et `docs\`.

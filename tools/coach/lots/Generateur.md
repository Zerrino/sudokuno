# Générateur par technique

**Statut : fini côté Swift.** 01/01/2027. Les 124 techniques ont des exercices vérifiés (3 707 en tout). Restent au superviseur : poser le fichier de données dans les deux apps, portage Kotlin de `PracticeBank.swift`, écrans.

## Ce que c'est

| Fichier | Rôle |
|---|---|
| `tools/coach/banque/practice-bank.txt` | la banque, 672 Ko (environ 300 Ko compressée) |
| `…/Coach/PracticeBank.swift` | lecture, tirage déterministe, variante, vérification |
| `…/PracticeBankTests.swift` | chaque exercice rejoué depuis ses départs, tirages, fautes |
| `tools/coach/forge/` | l'outil qui fabrique la banque, jamais livré dans l'app |

```swift
let bank = PracticeBank(text: texte)
let d = bank.draw(.skyscraper, seed: 42)   // exercise, solution, step (coup expliqué), index, isVariant
```

- À appeler hors de l'écran. Tirage : 20 ms ou moins en moyenne pour la plupart ; les pires mesures sont sous 0,3 s (Mac). Non mesuré sur téléphone.
- `draw` essaie six variantes, puis rend la grille de la banque, puis passe à l'exercice suivant. `nil` plutôt qu'une grille sans la technique.
- Rien n'appelle `Generator`, `Grader` ni `Scoring`. Un code partagé ne doit pas dépendre du tirage : mettre la grille dans le code.
- Une règle d'écran : utiliser `Draw.step`, et demander la technique par son nom quand l'usage est `present`.

## Les trois usages

- **`necessary`** : depuis le départ, le Coach arrive à cet état avec les seules techniques qui précèdent, et aucune ne trouve plus rien. Ordre : `Tactic.searchOrder` (celui des étapes, pas celui du catalogue). Une exception : une chaîne de gardiens trop longue, que le Coach refuse de jouer (`longestGuardian`).
- **`used`** : le Coach la joue ici, mais une technique plus avancée a servi avant.
- **`present`** : le coup existe, le Coach peut en choisir un autre. `simpler` nomme la technique plus simple disponible.

Une variante de la dernière étape (fleurs, krakens, chaînes forcées) est toujours rendue `present` : à longueur égale, la place des cases décide de la gagnante. `krakenFish` n'était encore choisi que dans 4 variantes sur 20.

## Statuts

- `NOUVELLES` (113) : 30 exercices, au moins 10 solutions qui n'ont pas, deux à deux, plus de la moitié de leurs cases en commun, et au moins 10 solutions où le Coach joue la technique (ou rien de plus simple ne reste).
- `VARIANTES` (3) : 30 exercices, mais des solutions cousines. `hiddenQuad` (4 solutions éloignées), `tridagon` (4), `tridagonChain` (7).
- `LIMITE` (8), presque toujours devancées ou trop rares :

| Technique | Raison |
|---|---|
| `remotePair` | jamais jouée : une technique plus simple était toujours possible (78 060 grilles au hasard, environ 22 000 voisines) |
| `setEquivalence`, `contradictionChain`, `regionForcingNet` | jamais jouées non plus. Pour la première, c'est voulu : gabarits et poissons passent avant |
| `krakenJellyfish` | une seule fois sans plus simple |
| `cellForcingNet` | deux fois |
| `doubleExocet` | trois fois : un Exocet simple conclut avant. Décidé : il reste après `exocet`, et l'exercice le demande par son nom |
| `forcingNet` | 17 exercices, 11 solutions dont 3 éloignées, 2 grilles de départ. Il faut des grilles extrêmes |

Pour ces huit-là, un exercice donne l'état et demande la technique. Ne jamais promettre que le joueur en aura besoin.

## Graines existantes : usages recalculés

675 lignes de `grilles/` : 128 usages changent, dans 34 fichiers (`integre.py` les corrige). Désormais : 369 `necessaire`, 71 `utilisee`, 221 `presente` et 14 `absente` (valeur nouvelle : la technique n'existe plus à aucun état de la résolution). Les 18 `doubleExocet` « nécessaires » deviennent `presente`.

## Origine des grilles

- 2 671 tirées au hasard par l'outil, 253 construites (symétries, bandes à deux indices, matrice unique), 783 voisines. **Aucune graine publiée n'est livrée telle quelle.**
- Une voisine retire un à trois indices, choisit une AUTRE solution, puis rajoute des indices. Elle descend d'une graine du dépôt, donc parfois d'une grille publiée.
- `coachbench/rnd.txt` : tiré par notre banc (commande `dumprandom`). Non utilisé, l'outil tire les siennes.
- `coachbench/dl/hard.txt` : ni licence ni source notée. Rien n'en est livré : `forge absent` compare les solutions, à transformation près, aux 48 766 grilles du recueil, 0 en commun. Un premier contrôle en avait trouvé 28, arrivées par des voisines de graines du dépôt ; elles sont écartées.

## Où mettre le fichier

Un seul fichier pour les deux apps, sans copie (proposition, **non compilée**) :

- iOS, `project.yml`, sous `sources` : `- path: ../tools/coach/banque/practice-bank.txt` avec `buildPhase: resources`, puis `Bundle.main`.
- Android, `app/build.gradle.kts`, dans `android { }` : `sourceSets["main"].assets.srcDir(rootProject.file("../tools/coach/banque"))`. Le dossier ne doit contenir que ce fichier.

## Refaire ou agrandir la banque

Après tout changement du moteur : `PracticeBankTests`. S'il échoue, les usages ou les coups ont bougé.

```sh
cd tools/coach/forge && swift build -c release
.build/release/forge graines   <pool> ../ <sortie>      # 8 min
.build/release/forge hasard    <pool> 560               # 80 à 90 grilles par seconde
.build/release/forge construit <pool> 150
.build/release/forge matrice   <pool> 300
.build/release/forge voisines  <pool> ../ 560 [techniques]
.build/release/forge exclure   <pool> <recueil>
.build/release/forge banque    <pool> ../banque/practice-bank.txt
.build/release/forge tableau   ../banque/practice-bank.txt <pool>
```

Chaque commande reprend la réserve `<pool>` et s'arrête au temps demandé. La banque livrée a demandé environ 105 minutes. Garder la réserve (22 000 exercices) évite de tout refaire ; sans elle, l'outil repart de zéro. Après un changement du moteur, il faut une réserve neuve : les lignes déjà rangées ne sont pas revérifiées par l'outil, seulement par les tests.

## À savoir pour le moteur

- `step(using:)` n'est pas toujours insensible aux transformations : `crane` a été manquée dans 1 variante sur 20 et `threeDigitPattern` dans 1 ou 2 sur 20, alors que le motif y est forcément. Le tirage essaie la variante suivante. Cause non cherchée en détail.
- Aucun coup contraire à la solution pendant toute la fabrication.

## Fautes volontaires

10 dans le code et 11 dans les données, toutes détectées, avec un témoin qui passe. L'une (« usage non abaissé ») passait d'abord : test ajouté.

## Tableau

« Familles » : grilles de départ différentes. « Solutions éloignées » : au plus 40 cases sur 81 en commun, deux à deux. « Variantes » : la technique y sort encore ; « même usage » : le Coach la joue encore.

| Technique | Statut | Exercices | Solutions | Familles | Solutions éloignées | Formes | n / u / p (plus simple) | Origines h/c/v/g | Variantes sur 20 | dont même usage | Tirage moyen / pire | Rendues telles quelles sur 20 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| `fullHouse` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 0 / 30 / 0 (0) | 30/0/0/0 | 20 | 20 | 0 / 0 ms | 0 |
| `hiddenSingleBox` | NOUVELLES | 30 | 30 | 30 | 30 | 5 | 8 / 22 / 0 (0) | 30/0/0/0 | 20 | 20 | 0 / 0 ms | 0 |
| `hiddenSingleLine` | NOUVELLES | 30 | 30 | 30 | 30 | 6 | 18 / 12 / 0 (0) | 30/0/0/0 | 20 | 20 | 0 / 0 ms | 0 |
| `nakedSingle` | NOUVELLES | 30 | 30 | 30 | 30 | 4 | 8 / 22 / 0 (0) | 30/0/0/0 | 20 | 20 | 0 / 0 ms | 0 |
| `pointing` | NOUVELLES | 30 | 30 | 30 | 30 | 2 | 20 / 10 / 0 (0) | 30/0/0/0 | 20 | 20 | 0 / 1 ms | 0 |
| `claiming` | NOUVELLES | 30 | 30 | 30 | 30 | 2 | 17 / 13 / 0 (0) | 30/0/0/0 | 20 | 20 | 0 / 1 ms | 0 |
| `lockedPair` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 17 / 13 / 0 (0) | 30/0/0/0 | 20 | 20 | 0 / 0 ms | 0 |
| `nakedPair` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 13 / 17 / 0 (0) | 30/0/0/0 | 20 | 20 | 0 / 0 ms | 0 |
| `hiddenPair` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 18 / 12 / 0 (0) | 30/0/0/0 | 20 | 20 | 0 / 0 ms | 0 |
| `lockedTriple` | NOUVELLES | 30 | 30 | 30 | 30 | 2 | 23 / 7 / 0 (0) | 19/11/0/0 | 20 | 20 | 0 / 0 ms | 0 |
| `nakedTriple` | NOUVELLES | 30 | 30 | 30 | 30 | 2 | 16 / 14 / 0 (0) | 30/0/0/0 | 20 | 20 | 0 / 1 ms | 0 |
| `hiddenTriple` | NOUVELLES | 30 | 30 | 30 | 30 | 2 | 16 / 14 / 0 (0) | 30/0/0/0 | 20 | 20 | 0 / 0 ms | 0 |
| `almostLockedPair` | NOUVELLES | 30 | 30 | 30 | 30 | 2 | 21 / 9 / 0 (0) | 30/0/0/0 | 20 | 20 | 0 / 0 ms | 0 |
| `almostLockedTriple` | NOUVELLES | 30 | 30 | 30 | 30 | 2 | 12 / 18 / 0 (0) | 30/0/0/0 | 20 | 20 | 0 / 0 ms | 0 |
| `clueCover` | NOUVELLES | 30 | 30 | 30 | 30 | 2 | 30 / 0 / 0 (0) | 0/30/0/0 | 20 | 20 | 0 / 0 ms | 0 |
| `gurthSymmetry` | NOUVELLES | 30 | 30 | 30 | 30 | 27 | 30 / 0 / 0 (0) | 0/30/0/0 | 20 | 20 | 0 / 0 ms | 0 |
| `antiGurth` | NOUVELLES | 30 | 30 | 30 | 30 | 24 | 29 / 1 / 0 (0) | 0/30/0/0 | 20 | 20 | 0 / 1 ms | 0 |
| `xWing` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 14 / 16 / 0 (0) | 30/0/0/0 | 20 | 20 | 0 / 1 ms | 0 |
| `skyscraper` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 25 / 5 / 0 (0) | 30/0/0/0 | 20 | 20 | 0 / 0 ms | 0 |
| `twoStringKite` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 20 / 10 / 0 (0) | 30/0/0/0 | 20 | 20 | 0 / 1 ms | 0 |
| `crane` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 14 / 16 / 0 (0) | 30/0/0/0 | 19 | 16 | 0 / 1 ms | 0 |
| `emptyRectangle` | NOUVELLES | 30 | 30 | 30 | 30 | 2 | 18 / 12 / 0 (0) | 30/0/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `xyWing` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 18 / 12 / 0 (0) | 30/0/0/0 | 20 | 20 | 0 / 1 ms | 0 |
| `wWing` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 16 / 14 / 0 (0) | 30/0/0/0 | 20 | 20 | 0 / 1 ms | 0 |
| `chuteRemotePair` | NOUVELLES | 30 | 30 | 30 | 30 | 5 | 15 / 15 / 0 (0) | 30/0/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `erip` | NOUVELLES | 30 | 30 | 30 | 30 | 6 | 19 / 11 / 0 (0) | 30/0/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `xyzWing` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 18 / 12 / 0 (0) | 30/0/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `xyzRing` | NOUVELLES | 30 | 30 | 30 | 30 | 7 | 14 / 16 / 0 (0) | 30/0/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `swordfish` | NOUVELLES | 30 | 30 | 30 | 30 | 3 | 14 / 16 / 0 (0) | 30/0/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `nakedQuad` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 14 / 16 / 0 (0) | 25/5/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `simpleColoring` | NOUVELLES | 30 | 30 | 30 | 30 | 10 | 18 / 12 / 0 (0) | 30/0/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `remotePair` | LIMITE | 30 | 30 | 20 | 27 | 3 | 0 / 0 / 30 (30) | 2/0/28/0 | 20 | 20 | 0 / 0 ms | 0 |
| `uniqueRectangle1` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 21 / 9 / 0 (0) | 30/0/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `uniqueRectangle2` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 24 / 6 / 0 (0) | 30/0/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `uniqueRectangle4` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 24 / 6 / 0 (0) | 30/0/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `uniqueRectangle5` | NOUVELLES | 30 | 30 | 9 | 12 | 1 | 15 / 13 / 2 (2) | 3/1/26/0 | 20 | 20 | 1 / 1 ms | 0 |
| `uniqueRectangle6` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 23 / 7 / 0 (0) | 30/0/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `uniqueRectangle3` | NOUVELLES | 30 | 30 | 30 | 30 | 4 | 21 / 9 / 0 (0) | 30/0/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `hiddenRectangle` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 13 / 17 / 0 (0) | 30/0/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `avoidableRectangle` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 14 / 16 / 0 (0) | 24/6/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `bugPlusOne` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 15 / 15 / 0 (0) | 30/0/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `extendedRectangle` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 24 / 6 / 0 (0) | 28/2/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `incompleteRectangle` | NOUVELLES | 30 | 30 | 30 | 30 | 5 | 18 / 12 / 0 (0) | 30/0/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `avoidableRectangle2` | NOUVELLES | 30 | 30 | 14 | 14 | 3 | 19 / 7 / 4 (4) | 8/2/20/0 | 20 | 20 | 1 / 1 ms | 0 |
| `avoidableRectangle3` | NOUVELLES | 30 | 30 | 14 | 16 | 4 | 21 / 5 / 4 (4) | 11/1/18/0 | 20 | 20 | 1 / 1 ms | 0 |
| `extendedRectangle4` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 21 / 9 / 0 (0) | 25/5/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `extendedRectangle3` | NOUVELLES | 30 | 30 | 30 | 30 | 4 | 22 / 8 / 0 (0) | 16/14/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `largeRectangle` | NOUVELLES | 30 | 30 | 30 | 30 | 6 | 24 / 6 / 0 (0) | 18/12/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `uniqueLoop` | NOUVELLES | 30 | 30 | 30 | 30 | 5 | 22 / 8 / 0 (0) | 27/3/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `bugPlusN` | NOUVELLES | 30 | 30 | 30 | 30 | 7 | 16 / 14 / 0 (0) | 30/0/0/0 | 20 | 20 | 1 / 1 ms | 0 |
| `bugLite` | NOUVELLES | 30 | 30 | 30 | 30 | 14 | 21 / 9 / 0 (0) | 22/8/0/0 | 20 | 20 | 1 / 2 ms | 0 |
| `reverseBugLite` | NOUVELLES | 30 | 30 | 30 | 30 | 14 | 22 / 8 / 0 (0) | 25/5/0/0 | 20 | 20 | 1 / 3 ms | 0 |
| `reverseBug` | NOUVELLES | 30 | 30 | 30 | 30 | 16 | 24 / 6 / 0 (0) | 30/0/0/0 | 20 | 20 | 1 / 2 ms | 0 |
| `brokenWing` | NOUVELLES | 30 | 30 | 30 | 30 | 8 | 14 / 16 / 0 (0) | 30/0/0/0 | 20 | 20 | 2 / 3 ms | 0 |
| `hiddenQuad` | VARIANTES | 30 | 30 | 4 | 4 | 1 | 26 / 1 / 3 (3) | 0/1/29/0 | 20 | 20 | 3 / 5 ms | 0 |
| `finnedXWing` | NOUVELLES | 30 | 30 | 30 | 30 | 2 | 16 / 14 / 0 (0) | 30/0/0/0 | 20 | 20 | 3 / 4 ms | 0 |
| `sashimiXWing` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 23 / 7 / 0 (0) | 30/0/0/0 | 20 | 20 | 3 / 3 ms | 0 |
| `jellyfish` | NOUVELLES | 30 | 30 | 26 | 27 | 7 | 15 / 12 / 3 (3) | 17/6/7/0 | 20 | 20 | 3 / 7 ms | 0 |
| `finnedSwordfish` | NOUVELLES | 30 | 30 | 30 | 30 | 9 | 20 / 10 / 0 (0) | 30/0/0/0 | 20 | 20 | 3 / 5 ms | 0 |
| `sashimiSwordfish` | NOUVELLES | 30 | 30 | 30 | 30 | 8 | 19 / 11 / 0 (0) | 30/0/0/0 | 20 | 20 | 3 / 4 ms | 0 |
| `finnedJellyfish` | NOUVELLES | 30 | 30 | 30 | 30 | 17 | 11 / 19 / 0 (0) | 27/3/0/0 | 20 | 20 | 4 / 4 ms | 0 |
| `sashimiJellyfish` | NOUVELLES | 30 | 30 | 23 | 24 | 13 | 12 / 16 / 2 (2) | 13/4/13/0 | 20 | 20 | 4 / 6 ms | 0 |
| `wxyzWing` | NOUVELLES | 30 | 30 | 30 | 30 | 5 | 18 / 12 / 0 (0) | 30/0/0/0 | 20 | 20 | 3 / 6 ms | 0 |
| `alsXZ` | NOUVELLES | 30 | 30 | 30 | 30 | 7 | 19 / 11 / 0 (0) | 30/0/0/0 | 20 | 20 | 5 / 13 ms | 0 |
| `sueDeCoq` | NOUVELLES | 30 | 30 | 30 | 30 | 7 | 11 / 19 / 0 (0) | 30/0/0/0 | 20 | 20 | 4 / 5 ms | 0 |
| `disjointSubset` | NOUVELLES | 30 | 30 | 30 | 30 | 8 | 13 / 17 / 0 (0) | 30/0/0/0 | 20 | 20 | 4 / 6 ms | 0 |
| `subsetCount` | NOUVELLES | 30 | 30 | 30 | 30 | 6 | 13 / 17 / 0 (0) | 30/0/0/0 | 20 | 20 | 7 / 20 ms | 0 |
| `fatRing` | NOUVELLES | 30 | 30 | 30 | 30 | 19 | 16 / 14 / 0 (0) | 30/0/0/0 | 20 | 20 | 6 / 19 ms | 0 |
| `fireworkTriple` | NOUVELLES | 30 | 30 | 25 | 25 | 1 | 23 / 6 / 1 (1) | 14/7/9/0 | 20 | 20 | 7 / 10 ms | 0 |
| `fireworkQuad` | NOUVELLES | 30 | 30 | 9 | 11 | 1 | 22 / 3 / 5 (5) | 7/1/22/0 | 20 | 20 | 6 / 12 ms | 0 |
| `borescoper` | NOUVELLES | 30 | 30 | 30 | 30 | 8 | 27 / 3 / 0 (0) | 21/8/1/0 | 20 | 20 | 5 / 9 ms | 0 |
| `uniqueMatrix` | NOUVELLES | 30 | 30 | 30 | 28 | 5 | 7 / 3 / 20 (20) | 2/25/3/0 | 20 | 20 | 2 / 9 ms | 0 |
| `rotatingPattern` | NOUVELLES | 30 | 30 | 30 | 29 | 4 | 15 / 14 / 1 (1) | 12/12/6/0 | 20 | 20 | 6 / 10 ms | 0 |
| `qiuPattern` | NOUVELLES | 30 | 30 | 30 | 30 | 8 | 27 / 3 / 0 (0) | 19/9/2/0 | 20 | 20 | 9 / 17 ms | 0 |
| `alignedPair` | NOUVELLES | 30 | 30 | 30 | 30 | 8 | 27 / 3 / 0 (0) | 30/0/0/0 | 20 | 20 | 6 / 10 ms | 0 |
| `braidAnalysis` | NOUVELLES | 30 | 30 | 30 | 30 | 3 | 24 / 6 / 0 (0) | 30/0/0/0 | 20 | 20 | 8 / 12 ms | 0 |
| `bivalueOddagon` | NOUVELLES | 30 | 30 | 5 | 10 | 2 | 21 / 4 / 5 (5) | 2/0/28/0 | 20 | 20 | 9 / 12 ms | 0 |
| `xChain` | NOUVELLES | 30 | 30 | 30 | 30 | 5 | 25 / 5 / 0 (0) | 28/2/0/0 | 20 | 20 | 8 / 12 ms | 0 |
| `groupedXChain` | NOUVELLES | 30 | 30 | 30 | 30 | 19 | 19 / 11 / 0 (0) | 30/0/0/0 | 20 | 20 | 8 / 10 ms | 0 |
| `xyChain` | NOUVELLES | 30 | 30 | 30 | 30 | 9 | 26 / 4 / 0 (0) | 30/0/0/0 | 20 | 20 | 7 / 11 ms | 0 |
| `medusa` | NOUVELLES | 30 | 30 | 30 | 30 | 21 | 18 / 12 / 0 (0) | 30/0/0/0 | 20 | 20 | 7 / 10 ms | 0 |
| `mWing` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 22 / 8 / 0 (0) | 30/0/0/0 | 20 | 16 | 15 / 55 ms | 1 |
| `sWing` | NOUVELLES | 30 | 30 | 30 | 30 | 1 | 20 / 10 / 0 (0) | 30/0/0/0 | 20 | 18 | 11 / 43 ms | 0 |
| `hWing` | NOUVELLES | 30 | 30 | 30 | 30 | 2 | 18 / 12 / 0 (0) | 30/0/0/0 | 20 | 14 | 10 / 13 ms | 0 |
| `lWing` | NOUVELLES | 30 | 30 | 30 | 30 | 2 | 13 / 17 / 0 (0) | 30/0/0/0 | 20 | 14 | 17 / 61 ms | 1 |
| `aic` | NOUVELLES | 30 | 30 | 30 | 30 | 13 | 23 / 7 / 0 (0) | 30/0/0/0 | 20 | 20 | 11 / 29 ms | 0 |
| `groupedAIC` | NOUVELLES | 30 | 30 | 30 | 30 | 21 | 21 / 9 / 0 (0) | 30/0/0/0 | 20 | 20 | 12 / 27 ms | 0 |
| `alsXYWing` | NOUVELLES | 30 | 30 | 30 | 30 | 29 | 24 / 6 / 0 (0) | 30/0/0/0 | 20 | 20 | 16 / 23 ms | 0 |
| `alignedTriple` | NOUVELLES | 30 | 30 | 30 | 30 | 18 | 27 / 3 / 0 (0) | 30/0/0/0 | 20 | 20 | 18 / 24 ms | 0 |
| `alsChain` | NOUVELLES | 30 | 30 | 30 | 30 | 30 | 24 / 6 / 0 (0) | 30/0/0/0 | 20 | 20 | 20 / 29 ms | 0 |
| `alsWWing` | NOUVELLES | 30 | 30 | 30 | 30 | 23 | 18 / 12 / 0 (0) | 21/2/7/0 | 20 | 20 | 28 / 36 ms | 0 |
| `alsAIC` | NOUVELLES | 30 | 30 | 30 | 30 | 29 | 19 / 11 / 0 (0) | 30/0/0/0 | 20 | 20 | 26 / 34 ms | 0 |
| `rectangleAIC` | NOUVELLES | 30 | 30 | 30 | 30 | 17 | 22 / 8 / 0 (0) | 30/0/0/0 | 20 | 20 | 28 / 38 ms | 0 |
| `frankenSwordfish` | NOUVELLES | 30 | 30 | 28 | 29 | 16 | 20 / 4 / 6 (6) | 22/0/8/0 | 20 | 20 | 27 / 43 ms | 0 |
| `mutantFish` | NOUVELLES | 30 | 30 | 22 | 23 | 14 | 10 / 4 / 16 (16) | 2/0/28/0 | 20 | 20 | 19 / 58 ms | 0 |
| `frankenJellyfish` | NOUVELLES | 30 | 30 | 30 | 30 | 10 | 26 / 4 / 0 (0) | 29/1/0/0 | 20 | 20 | 62 / 115 ms | 0 |
| `mutantJellyfish` | NOUVELLES | 30 | 30 | 22 | 25 | 18 | 17 / 0 / 13 (9) | 13/1/16/0 | 20 | 20 | 0 / 1 ms | 0 |
| `digitTemplates` | NOUVELLES | 30 | 30 | 30 | 30 | 2 | 19 / 5 / 6 (6) | 26/1/3/0 | 20 | 20 | 47 / 73 ms | 0 |
| `tridagon` | VARIANTES | 30 | 30 | 2 | 4 | 1 | 22 / 1 / 7 (7) | 0/0/30/0 | 20 | 20 | 46 / 65 ms | 0 |
| `threeDigitPattern` | NOUVELLES | 30 | 30 | 24 | 19 | 9 | 12 / 1 / 17 (17) | 14/0/16/0 | 19 | 19 | 26 / 74 ms | 0 |
| `skLoop` | NOUVELLES | 30 | 30 | 4 | 13 | 6 | 24 / 0 / 6 (6) | 0/0/30/0 | 20 | 20 | 52 / 76 ms | 0 |
| `exocet` | NOUVELLES | 30 | 30 | 14 | 16 | 3 | 21 / 0 / 9 (9) | 3/0/27/0 | 20 | 20 | 47 / 112 ms | 0 |
| `alignedExocet` | NOUVELLES | 30 | 30 | 20 | 23 | 4 | 16 / 0 / 14 (14) | 6/0/24/0 | 20 | 20 | 38 / 85 ms | 0 |
| `singleTargetExocet` | NOUVELLES | 30 | 30 | 15 | 15 | 6 | 16 / 0 / 14 (14) | 5/0/25/0 | 20 | 20 | 32 / 79 ms | 0 |
| `seniorExocet` | NOUVELLES | 30 | 30 | 15 | 12 | 4 | 13 / 4 / 13 (13) | 4/0/26/0 | 20 | 20 | 48 / 84 ms | 0 |
| `doubleExocet` | LIMITE | 30 | 30 | 16 | 21 | 1 | 3 / 0 / 27 (27) | 0/0/30/0 | 20 | 20 | 4 / 75 ms | 0 |
| `multiSector` | NOUVELLES | 30 | 30 | 22 | 28 | 20 | 17 / 0 / 13 (13) | 12/0/18/0 | 20 | 20 | 61 / 117 ms | 0 |
| `setEquivalence` | LIMITE | 30 | 30 | 29 | 30 | 3 | 0 / 0 / 30 (30) | 0/0/30/0 | 20 | 20 | 0 / 0 ms | 0 |
| `fourDigitPattern` | NOUVELLES | 30 | 30 | 29 | 29 | 11 | 22 / 3 / 5 (5) | 25/1/4/0 | 20 | 20 | 102 / 124 ms | 0 |
| `blossomLoop` | NOUVELLES | 30 | 30 | 24 | 27 | 12 | 19 / 0 / 11 (1) | 10/0/20/0 | 20 | 20 | 3 / 4 ms | 0 |
| `deathBlossom` | NOUVELLES | 30 | 30 | 23 | 29 | 4 | 12 / 8 / 10 (9) | 11/0/19/0 | 20 | 16 | 3 / 4 ms | 0 |
| `krakenFish` | NOUVELLES | 30 | 30 | 30 | 30 | 12 | 28 / 2 / 0 (0) | 30/0/0/0 | 20 | 4 | 3 / 4 ms | 0 |
| `krakenJellyfish` | LIMITE | 30 | 30 | 30 | 30 | 14 | 1 / 0 / 29 (29) | 13/0/17/0 | 20 | 19 | 4 / 8 ms | 0 |
| `tridagonChain` | VARIANTES | 30 | 30 | 2 | 7 | 3 | 6 / 22 / 2 (2) | 0/0/30/0 | 20 | 20 | 2 / 3 ms | 0 |
| `deadlyPatternChain` | NOUVELLES | 30 | 30 | 30 | 30 | 10 | 13 / 17 / 0 (0) | 27/3/0/0 | 20 | 15 | 2 / 2 ms | 0 |
| `impossiblePatternChain` | NOUVELLES | 30 | 30 | 27 | 28 | 12 | 6 / 15 / 9 (4) | 19/0/11/0 | 20 | 16 | 3 / 4 ms | 0 |
| `almostExocet` | NOUVELLES | 30 | 30 | 22 | 24 | 14 | 5 / 18 / 7 (7) | 3/0/27/0 | 20 | 19 | 3 / 6 ms | 0 |
| `cellForcingChain` | NOUVELLES | 30 | 30 | 30 | 30 | 4 | 1 / 29 / 0 (0) | 29/1/0/0 | 20 | 19 | 2 / 3 ms | 0 |
| `unitForcingChain` | NOUVELLES | 30 | 30 | 30 | 30 | 4 | 2 / 28 / 0 (0) | 30/0/0/0 | 20 | 20 | 3 / 6 ms | 0 |
| `contradictionChain` | LIMITE | 30 | 30 | 29 | 30 | 1 | 0 / 0 / 30 (30) | 3/0/27/0 | 20 | 20 | 2 / 3 ms | 0 |
| `forcingChain` | NOUVELLES | 30 | 30 | 15 | 23 | 1 | 23 / 0 / 7 (7) | 9/0/21/0 | 20 | 20 | 84 / 139 ms | 0 |
| `cellForcingNet` | LIMITE | 30 | 30 | 7 | 29 | 1 | 2 / 0 / 28 (28) | 0/0/30/0 | 20 | 20 | 7 / 120 ms | 0 |
| `regionForcingNet` | LIMITE | 30 | 30 | 4 | 24 | 3 | 0 / 0 / 30 (30) | 0/0/30/0 | 20 | 20 | 1 / 2 ms | 0 |
| `forcingNet` | LIMITE | 17 | 11 | 2 | 3 | 1 | 14 / 0 / 3 (3) | 0/0/17/0 | 20 | 20 | 134 / 196 ms | 0 |

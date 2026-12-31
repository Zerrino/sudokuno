# Lot Symetrie (L5 + L6) : note de passation

**Statut : fini côté moteur.** 31/12/2026. Chapitres A11, A12, A14, B1, B2. Écrit sur d958c8d, intégration essayée sur une copie de 188f342 : `CoachTests` et `SymetrieTests` verts. Reste au superviseur : fichiers partagés, corpus, traductions, Kotlin, app iOS (non compilée avec ces cas).

## Techniques

| Valeur brute | Nom proposé | Ce que le joueur voit |
|---|---|---|
| `clueCover` | Deux indices dans une bande | trois lignes ou colonnes avec deux départs seulement : deux cases connues |
| `gurthSymmetry` | Symétrie de Gurth | départs symétriques : les cases fixes, puis chaque case et sa jumelle |
| `antiGurth` | Symétrie impossible | départs symétriques sauf une case : le chiffre qui la compléterait est faux |
| `reverseBugLite` | BUG inversé léger | deux rangées qui auraient les mêmes chiffres posés aux mêmes places |
| `reverseBug` | BUG inversé | deux chiffres posés qui formeraient un groupe fermé |

Toutes : `givens` à `nil` ou `uniqueness` coupé, aucun résultat. Un chiffre posé en jouant n'est jamais un départ.

## Lignes à recopier

`Tactic.swift`, sous `case uniqueLoop, bugPlusN, bugLite` :

```swift
    case clueCover, gurthSymmetry, antiGurth, reverseBugLite, reverseBug
```

`family` : ces cinq cas dans `.uniqueness` (donc `needsUniqueness`). `level` : `case ...(.bugLite): .expert` devient `case ...(.reverseBug): .expert`.

`CoachSolver.swift`, juste **avant** l'étape `xWing` :

```swift
        // Elles se voient sur les chiffres de départ, avant toute recherche fine : on les regarde dès que les bases ne suffisent plus.
        Stage(tactics: [.clueCover]) { b, _ in b.clueCover() },
        Stage(tactics: [.gurthSymmetry]) { b, _ in b.gurthSymmetry() },
        Stage(tactics: [.antiGurth]) { b, _ in b.antiGurth() },
```

et juste après l'étape `bugLite` :

```swift
        Stage(tactics: [.reverseBugLite]) { b, _ in b.reverseBugLite() },
        Stage(tactics: [.reverseBug]) { b, _ in b.reverseBug() },
```

`CoachText.swift` :

```swift
        case .clueCover: L("Deux indices dans une bande")
        case .gurthSymmetry: L("Symétrie de Gurth")
        case .antiGurth: L("Symétrie impossible")
        case .reverseBugLite: L("BUG inversé léger")
        case .reverseBug: L("BUG inversé")
```

`lots/Symetrie/Symetrie.swift` et `SymetrieGenerateur.swift` vont dans `Sources/SudokuKit/Coach/Patterns/`, `SymetrieTests.swift` dans `Tests/SudokuKitTests/Patterns/`. Puis `python3 tools/coach/fiches.py`. Le commentaire de `CoachSolver.givens` (« nécessaires au seul rectangle évitable ») n'est plus vrai.

`coach-corpus.txt` : ajouter, puis réenregistrer.

```
.................2.....1.....1.3..4...56.73...3..2...8..2.6.5..65...89.49..4....7
.....1..2..3....4..5..6.7.....8...7...7..38..9...5...1..6.8.2...4.6....72....9.6.
......6.5...3...9..8...4..1.4..2.97...........31.8..6.9..6...2..1...7...5.4......
57.8....3..2..54.6.4.....5..2..5...7...2.3...9...1..3..1.....4.8.41..3..2....6.91
51.64......95.3.4..3.........1....3..2......43.71...56...7.1.9..8..2.3..1..3....5
.13.....2......95.5......3..2.63.....8..29......5.7...3.......9....42..1..97..5..
...7.9..4........53..14.9....1..3..........8.9..5..372....74.2.81.6.....4..39....
....5..3.75.......1.....8...43.17......8..69.58....3......81.5.........86...9....
...893.5..3.4....96........1.......2.....853.3..2.5.4......4.2.7.6.1.4....2.....5
3....84....7..46.8....1..7.9....352...1...7...341....6.1..9....6.35..2....24....7
```

Changements parmi les 84 grilles de 188f342 (les mêmes que sur d958c8d) :

- résolution : `6.2.8.....3.6.7…` ;
- techniques isolées : `...2..495…` et `.....471...1..9.43…`.

Tous viennent des deux BUG inversés : aucune grille du corpus n'était symétrique.

## Preuves

Écrites en commentaire dans `Symetrie.swift`.

**Mouvements admis**, et eux seuls. Un test vérifie que chacun envoie les 27 zones sur les 27 zones.

| Mouvement | Case (r, c) vers | Cases fixes | Chiffres qui vont avec eux-mêmes |
|---|---|---|---|
| demi-tour | (8−r, 8−c) | le centre | exactement 1 : on le pose au centre |
| diagonale | (c, r) | 9 cases | exactement 3 : les 9 cases perdent les autres |
| antidiagonale | (8−c, 8−r) | 9 cases | exactement 3 |
| quart de tour | (c, 8−r) | le centre | exactement 1 |

- Le quart de tour vers la gauche est l'inverse du droit : mêmes départs, inutile de le chercher. Les miroirs gauche-droite et haut-bas n'ont aucune solution symétrique (preuve en commentaire). Les échanges de lignes ou de bandes sont justes mais invisibles pour le joueur : non cherchés.
- **Un seul chiffre absent des départs** : ses huit collègues s'échangent entre eux, il va donc avec lui-même. Deux absents : rien.
- Après les cases fixes, la technique copie un chiffre posé, puis un candidat retiré, vers la case jumelle.
- La conclusion 3 du chapitre B1 (cases jumelles qui se voient) n'est pas codée : le triplet verrouillé la donne déjà.

**`antiGurth`.** Prouvé avec les chiffres de départ seulement, pas avec toutes les cases remplies comme dans le chapitre. Le chapitre donne trois raisons ; elles sont justes, et la troisième est un cas particulier d'une règle codée ici : deux cases jumelles dont aucun couple de candidats ne se répond. Une symétrie presque complète sans raison ne donne rien.

**`reverseBug`.** Le groupe part des départs et ne prend que ce que la règle réclame. Un chiffre posé en jouant et resté dehors ne gêne pas : le chapitre voulait toutes les cases remplies, c'est plus strict que nécessaire. Ajout démontré : la paire à distance, nécessaire pour retrouver le retrait publié par RW.

**`clueCover`.** Énumération refaite en entier dans le test (15 s en release) : 2 177 280 bandes, 24 sans autre rangement, 0 contraire à la règle. En Debug, une bande sur 500.

## Mesures (release, charge 14 à 16)

| Technique | Prouvée | Sorties, états de résolution | Parties en cours | Pire temps | Moyenne | Utilisée pour 1 000 grilles au hasard |
|---|---|---|---|---|---|---|
| `clueCover` | oui, par énumération | 26 sur 200 grilles construites | 0 | 18,8 ms | 0,01 ms | 0 |
| `gurthSymmetry` | oui | 1 592 | 22 560 | 7,5 ms | 0,01 ms | 0 |
| `antiGurth` | oui | 504 | 666 | 10,2 ms | 0,01 ms | 0 |
| `reverseBugLite` | oui | 1 691 | 3 773 | 18,5 ms | 0,2 ms | 1,1 |
| `reverseBug` | oui | 1 344 | 6 834 | 114 ms | 0,8 ms | 2,9 |

- **0 conclusion fausse** sur environ 71 600 états : 11 000 grilles au hasard (58 957 états), 100 extrêmes (3 308), 2 222 construites (9 335). Plus 24 260 parties en cours, sur des grilles au hasard et construites.
- 600 grilles symétriques : `gurthSymmetry` est présente dans 295 et utilisée dans 235. Les autres se résolvent avec les singletons.
- 600 presque symétriques avec un indice juste en trop : `gurthSymmetry` et `antiGurth` ne sortent jamais. 562 presque symétriques à solution non symétrique : `gurthSymmetry` ne sort jamais.
- 114 ms vu une fois ; les autres séries donnaient 41 ms au pire. Sans doute la charge, non vérifié au repos.
- Exemples publiés retrouvés : deux `clueCover`, quatre retraits de RW pour `reverseBug`, l'exemple de Sudopedia pour `reverseBugLite`. Pour `gurthSymmetry`, le centre de « Riddle of Sho », et une diagonale dont les retraits sont recalculés par le test (le site les montre en image). **Aucun exemple publié pour `antiGurth`.**

## Place de la symétrie

Coups de `gurthSymmetry` sur les mêmes 600 grilles symétriques, selon l'étape avant laquelle on la cherche :

| Avant | Grilles qui l'utilisent | Coups |
|---|---|---|
| `pointing` | 295 | 765 |
| **`xWing` (retenu)** | **235** | **382** |
| `uniqueRectangle1` | 147 | 231 |
| `hiddenQuad` | 131 | 206 |

Avant `pointing`, elle recopie chaque petit retrait : le joueur verrait surtout des copies. Avant `xWing`, elle remplace le premier vrai obstacle. Son rang dans `Tactic` reste dans l'unicité.

## Fautes volontaires

26 fautes, 23 détectées. Trois survivaient, toutes sans effet :

- « deux chiffres pour un même partenaire » : impossible dès que le mouvement est répété. Condition retirée du code, preuve ajoutée, remplacée par une autre faute, détectée ;
- « plusieurs cases manquantes » : compléter une seule case ne rend alors jamais les départs symétriques ; la condition ne fait que gagner du temps ;
- « même bloc admis » pour `clueCover` : les candidats refusent déjà ces cases.

## Générateur : `SymetrieGenerateur.swift`

Les cinq sont `NOUVELLES`. Fonctions publiques, déterministes, à appeler depuis `TechniqueGenerator` :

| Fonction | Donne |
|---|---|
| `SymmetricPuzzles.symmetric(s, rng:)` | départs symétriques, solution unique : solution symétrique tirée au hasard, puis groupes de cases retirés |
| `broken(s, rng:)` | presque symétrique, solution non symétrique |
| `impossible(s, partners:, rng:)` | presque symétrique, avec un mauvais compte de chiffres : le meilleur terrain de `antiGurth` |
| `withExtraClue(s, rng:)` | un indice juste en trop : rien ne doit sortir |
| `clueCover(rng:)` | une des 24 bandes, complétée puis vidée |
| `variant(grille, s, rng:)` | autre grille de même logique, symétrie gardée |

**`GridTransform` ne convient pas à `gurthSymmetry` ni à `antiGurth`** : il déplace les lignes et la symétrie disparaît. Utiliser `variant`.

| Technique | Mesuré | Variantes conservées | Graines (dont `necessaire`) |
|---|---|---|---|
| `gurthSymmetry` | 235 utiles sur 600, en 4 s | 600 / 600 | 18 (18) |
| `antiGurth` | 36 nécessaires et 22 utilisées sur 460, en 80 s | 180 / 180 | 12 (12) |
| `clueCover` | 101 où elle sort encore après les singletons, sur 2 000 | 2 060 / 2 060 | 12 (12) |
| `reverseBug` | 1 143 voisines en 60 s | 451 / 482 | 12 (12) |
| `reverseBugLite` | 1 883 voisines en 60 s | 238 / 240 | 12 (11) |

- Le quart de tour est rare pour `impossible` (10 grilles en 60 s) et `broken` (112 en 60 s).
- `necessaire` : bloqué avec toutes les techniques jusqu'à `bugLite`, puis débloqué. Mesuré sur d958c8d ; pas refait avec le lot Comptage, dont certaines techniques sont aussi classées après.
- Les graines d'un fichier ont des répartitions d'indices différentes : aucune n'est la variante d'une autre.

## Écarté

- `clueCover` à trois indices : l'énumération n'a pas été faite.
- `reverseBugLite` avec trois cases à ajouter, et chaînes depuis les gardiens (lot de G0).
- Départs non symétriques mais cases remplies symétriques : démontrable, contraire à la consigne « départs seulement ».

## À savoir

- `CoachText.text` ne transmet que **sept** valeurs par phrase, alors que son commentaire dit neuf. Ce lot n'en dépasse pas six. À corriger ou à écrire dans le contrat.
- Une étape peut poser **deux** chiffres (`clueCover`). `ExplainBoard` les colorie tous ; l'écran n'a pas été regardé.

## Portage Kotlin

- Ordre fixe : mouvements demi-tour, diagonale, antidiagonale, quart de tour ; cases et chiffres croissants ; paires croissantes. Aucun `Set` parcouru.
- `reverseBug` traite la première zone incomplète et recommence à zéro après chaque ajout ; il essaie une case ajoutée, puis deux, puis trois. `reverseBugLite` règle d'abord les colonnes à moitié prises, puis les chiffres. Garder ces ordres.
- Dépend de `guardianResult(_:keep:)` (`Boucles.swift`).

## Rejouer

```sh
swift test -c release -Xswiftc -enable-testing --filter 'SymetrieTests|CoachTests'
```

Outils non livrés, dans `coach-lots/Symetrie/` : `integre.sh <dossier>` (pose le lot sur une copie neuve du HEAD), `mutants.py`, `places.sh`, `mesures.sh`, `graines.py`, banc `rbench`.

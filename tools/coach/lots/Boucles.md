# Lot Boucles (L3) : note de passation

**Statut : fini côté moteur.** 31/12/2026. Chapitres A1, A2, A3. Reste au superviseur : fichiers partagés, corpus, traductions, Kotlin, app iOS (non compilée avec ces cas).

## Techniques

| Valeur brute | Nom affiché | Contenu |
|---|---|---|
| `uniqueLoop` | Boucle unique | 6 à 14 cases, deux chiffres, types 1 à 4 |
| `bugPlusN` | BUG+n | toutes les cases vides, 2 à 6 cases gardiennes, types 2 à 4 ; aussi une seule case à quatre candidats ou plus |
| `bugLite` | BUG Lite | 6 à 12 cases, trois chiffres au moins, types 1 à 4 |

Une valeur par motif, pas par type. `uniqueRectangle*` et `bugPlusOne` ne changent pas.

## Lignes à recopier

`Tactic.swift`, sous `case incompleteRectangle, … largeRectangle` :

```swift
    case uniqueLoop, bugPlusN, bugLite
```

`family` : ces trois cas dans `.uniqueness`. `level` : `case ...(.largeRectangle): .expert` devient `case ...(.bugLite): .expert`.

`CoachSolver.swift`, juste après l'étape `largeRectangle` :

```swift
        Stage(tactics: [.uniqueLoop]) { b, _ in b.uniqueLoop() },
        Stage(tactics: [.bugPlusN]) { b, _ in b.bugPlusN() },
        Stage(tactics: [.bugLite]) { b, _ in b.bugLite() },
```

`CoachText.swift` :

```swift
        case .uniqueLoop: L("Boucle unique")
        case .bugPlusN: "BUG+n"
        case .bugLite: "BUG Lite"
```

`lots/Boucles/Boucles.swift` va dans `Sources/SudokuKit/Coach/Patterns/`, `BouclesTests.swift` dans `Tests/SudokuKitTests/Patterns/`. Puis `python3 tools/coach/fiches.py`.

`coach-corpus.txt` : ajouter, puis réenregistrer.

```
5...79.......5..6..7.32.5..3.2............93...5.6....6..8...2........84.2..31..7
5....37.9.8...5.3....9.4.161.......3..64.7....9..6...............5...96.234......
......2733.......427...458..6921..3.....7.....5..4392..821...477.......9941......
6....87...1.9...6...4.7...2.8...7.4.....6.5..2...3........498...9.2....48......5.
2...4.9.5.....5.....19.83...6.2....8.....95.....3...17..9...7...1...4.2..5......6
.......2793.....8...563.....6......8.9.35.21....4..5..7.........56.2.......8...7.
```

Changements dans le corpus existant (essayé sur une copie de 59dcb65) :

- résolution : `.15...96.7…` et `.3..4..6.84…` ;
- techniques isolées : `...2..495…` et `000000000000493027900007400…`.

## Conditions exactes et preuves

Démontré en commentaire dans `Boucles.swift`.

**Boucle unique.** Elle alterne ligne et colonne : chaque case a une seule compagne sur sa ligne et une sur sa colonne. Chaque bloc en contient deux ou aucune, à distance impaire le long de la boucle. Chaque case a encore `a` ou `b` ; un candidat manquant est admis tant que l'alternance reste possible. Le test `everyLoopIsDeadlyExactlyWhenAccepted` essaie les 39 269 boucles de 6 à 14 cases, à renumérotation des lignes et colonnes près. Les 825 admises (5, 16, 60, 198, 546) ont exactement deux remplissages, jumeaux. Aucune boucle refusée n'a de remplissage avec un jumeau : les conditions ne sont ni trop larges ni trop strictes.

**BUG Lite.** Dans une zone, k cases portent 2k chiffres gardés, chacun deux fois : donc k chiffres pour k cases, chacun pris une fois exactement. En donnant à chaque case son autre chiffre, chacun passe à la seconde de ses deux cases. La formule courante cache trois points :
- la règle vaut pour les 27 zones, blocs compris ;
- on compte les chiffres gardés dans les cases du groupe, pas les candidats de la zone ;
- « chaque chiffre deux fois » ne garantit pas qu'un remplissage existe. Le plus petit motif sans remplissage trouvé a huit cases (`impossible.py`). Il est écarté, car il ne menace pas d'une seconde solution.

**BUG+n.** Même preuve, avec toutes les cases vides : les chiffres gardés d'une zone sont alors tous ceux qui y manquent. Ici un motif sans remplissage est gardé, avec une phrase exacte (« aucune solution, ou au moins deux »).

**Gardiens.** La boucle utilise `guardianResult` tel quel. BUG Lite et BUG+n gardent deux chiffres différents selon la case : il fallait un masque par case. C'est `guardianResult(_:keep:)`, dans `Boucles.swift`, avec sa preuve. Un test compare les deux fonctions sur 3 000 cas à masque unique. Deux différences utiles :
- type 2 : la case visée peut être une case gardienne, si le chiffre en plus de l'autre est un chiffre gardé chez elle. C'est la conclusion la plus fréquente du BUG+n ;
- type 4 : les deux paires n'ont pas besoin d'être égales. La condition « même paire » du chapitre A2 est trop stricte.

## Mesures (release, Mac chargé)

| Technique | Sorties, états de résolution | Parties en cours | Pire temps | Moyenne | Utilisée pour 1 000 grilles au hasard |
|---|---|---|---|---|---|
| `uniqueLoop` | 505 | 263 | 35,3 ms | 1,0 ms | 3,5 |
| `bugPlusN` | 261 | 0 | 8,9 ms | 0,01 ms | 3,2 |
| `bugLite` | 473 | 202 | 43,6 ms | 1,1 ms | 2,2 |

- 56 524 états de résolution : 10 000 grilles au hasard, 60 extrêmes (2 160 états), 27 graines publiées. Plus 30 000 parties en cours. **0 élimination fausse.**
- Un premier passage, avant la limite à 12 cases, a donné 56,2 ms une fois pour `uniqueLoop`.
- Le test de sûreté relit aussi chaque motif sans le moteur (38 612 états) : 526, 11 et 439 sorties.
- Sur les 60 grilles extrêmes : 5, 0 et 7 sorties, aucune utilisée.

Exemples publiés retrouvés avec les retraits annoncés : une boucle de dix cases (post281583), deux BUG Lite de Myth Jellies (8 et 12 cases). Un troisième tient sur deux colonnes : c'est un `extendedRectangle`, que le moteur nomme ainsi. Le motif que son auteur a retiré ne sort pas. BUG+3 de Nick70 : ses trois gardiens sont les bons ; il ne publie pas de retrait, celui du moteur (8 en L8C8) s'en déduit. **Aucun retrait publié trouvé pour comparer BUG+n.**

## Fautes volontaires

20 fautes. 19 détectées. Au premier essai, quatre survivaient : parité des blocs, trois cases par bloc, motif sans remplissage, chiffre trois fois dans une zone. Les tests ont été complétés pour les trois premières. La quatrième n'a pas d'effet : avec un chiffre trois fois, il y a moins de chiffres que de cases, aucun remplissage, et le motif est déjà écarté.

## Générateur

Les trois sont `NOUVELLES`.

| Technique | Au hasard, 10 000 grilles : présente | Voisines des graines, 80 s | Variantes conservées | Graines |
|---|---|---|---|---|
| `uniqueLoop` | 175 | 1 897 | 240 / 240 | 12 |
| `bugPlusN` | 209 | 13 504 | 240 / 240 | 12 |
| `bugLite` | 181 | 1 574 | 240 / 240 | 12 |

Les voisines d'une même graine se ressemblent. Mesuré avec les graines d'avant le dernier choix : une ou deux grilles par fichier ont changé ensuite. `necessaire` : aucune technique plus difficile n'a servi avant.

## Écarté

- Boucles de 16 et 18 cases : rien de plus sur 1 500 grilles.
- Groupes à deux chiffres faits de plusieurs boucles reliées par les blocs : justes, mais 0 cas sur 1 500 grilles.
- BUG Lite sur deux rangées d'une bande : c'est le rectangle étendu, déjà cherché avec moins de gardiens.
- BUG Lite avec un candidat manquant, et motifs avec des cases déjà remplies : démontrables, non codés.
- Chaînes depuis les gardiens (G5) : c'est le lot de G0. Les gardiens par case de `guardianResult(_:keep:)` lui serviront.

## Portage Kotlin

- Ordre fixe : paires de chiffres croissantes, cases croissantes. `isExtendedRectangle` utilise des `Set` pour compter seulement.
- Boucle et BUG Lite rendent le motif le plus petit, le premier trouvé à taille égale : garder `limit` qui diminue.
- `bugLite` traite le chiffre isolé qui a le moins de places ; à égalité, le premier rencontré dans l'ordre d'ajout des cases. Garder cet ordre.

## Rejouer

```sh
swift test -c release -Xswiftc -enable-testing --filter 'BouclesTests|GuardiansTests|CoachTests'
```

Outils non livrés, dans `coach-lots/Boucles/` : `integre.sh` (dépose le lot sur une copie), `mutants.py`, `impossible.py`, banc `rbench`. En Debug, les séries longues sont réduites.

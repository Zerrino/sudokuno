# Lot Rectangles (L1 + L4) : note de passation

**Statut : fini côté moteur.** 31/12/2026. Chapitres A4, A5, A6. Reste au superviseur : fichiers partagés, corpus, traductions, Kotlin.

## Techniques

| Valeur brute | Nom affiché | Ce que le joueur voit |
|---|---|---|
| `incompleteRectangle` | Rectangle incomplet | un rectangle unique (types 1 à 6 ou caché) où il manque un candidat |
| `avoidableRectangle2` | Rectangle évitable, type 2 | une ou deux cases déjà posées, le même chiffre en plus dans les cases vides |
| `avoidableRectangle3` | Rectangle évitable, type 3 | deux cases déjà posées, ensemble nu avec les candidats en plus |
| `extendedRectangle4` | Rectangle unique étendu, type 4 | six cases, trois chiffres, un chiffre enfermé dans deux cases |
| `extendedRectangle3` | Rectangle unique étendu, type 3 | six cases, trois chiffres, ensemble nu |
| `largeRectangle` | Grand rectangle étendu | 2 x 4 ou 2 x 5 cases, tous les types |

Un seul cas pour le rectangle incomplet : le joueur apprend une seule chose nouvelle, accepter un candidat manquant. `largeRectangle` est à part car sa fiche parle de huit ou dix cases, pas de six. Les techniques existantes ne changent pas.

## Lignes à recopier

`Tactic.swift`, sous `case uniqueRectangle3, hiddenRectangle, ... extendedRectangle` :

```swift
    case incompleteRectangle, avoidableRectangle2, avoidableRectangle3, extendedRectangle4, extendedRectangle3, largeRectangle
```

`family` : ajouter ces six cas à `.uniqueness` (donc `needsUniqueness`). `level` : `case ...(.extendedRectangle): .expert` devient `case ...(.largeRectangle): .expert`.

`CoachSolver.swift`, juste après l'étape `extendedRectangle` :

```swift
        Stage(tactics: [.incompleteRectangle]) { b, _ in b.incompleteRectangle() },
        Stage(tactics: [.avoidableRectangle2, .avoidableRectangle3]) { b, only in b.avoidableRectangleMore(only) },
        Stage(tactics: [.extendedRectangle4, .extendedRectangle3]) { b, only in b.extendedRectangleMore(only) },
        Stage(tactics: [.largeRectangle]) { b, _ in b.largeRectangle() },
```

`CoachText.swift` (noms ; ajouter aussi les six cas au conseil commun des rectangles) :

```swift
        case .incompleteRectangle: L("Rectangle incomplet")
        case .avoidableRectangle2: L("Rectangle évitable, type %@", "2")
        case .avoidableRectangle3: L("Rectangle évitable, type %@", "3")
        case .extendedRectangle4: L("Rectangle unique étendu, type %@", "4")
        case .extendedRectangle3: L("Rectangle unique étendu, type %@", "3")
        case .largeRectangle: L("Grand rectangle étendu")
```

`lots/Rectangles/Rectangles.swift` va dans `Sources/SudokuKit/Coach/Patterns/`, `RectanglesTests.swift` dans `Tests/SudokuKitTests/Patterns/`.

`coach-corpus.txt` : ajouter ces grilles (chaque technique doit y apparaître), puis réenregistrer. Essayé dans la copie : `CoachTests` vert.

```
......9.18...7.............43.5.........8.57..1....6.....3.9...5......2....1.....
.......31.96...7.25..............8..7.94.........329.......8..5.32.5..1...1..9.87
......93...27....57.....8.......3....4..9...6..8..1374..5.8719....9......6.......
....7.14.3..8......5......962.3.........4.7..............2...957.1...............
.3..4..6.84.....95...2.5.....43.85..3.......9..89.14.....7.3...78.....23.6..5..4.
.........4..7..8...5.2.86..9..1.34...7...693..364......2...47...93.8..1......9..8
```

Parmi les 54 grilles actuelles, une seule résolution change (`1....7.9..3..2...8..96..5...`), et aucune boîte à outils.

## Conditions exactes et preuves

Toutes les conclusions codées sont démontrées en commentaire dans `Rectangles.swift`. Le test `everyShapeIsDeadly` énumère les remplissages : 486 rectangles, 486 formes 2 x 3, et une forme par répartition dans les blocs pour 2 x 4 et 2 x 5 (la structure des 3 402 formes est vérifiée une à une). Aucun remplissage sans jumeau.

- Incomplet : quatre cases vides, deux blocs, chaque case a `a` ou `b`, au moins un manque. Le motif doit pouvoir encore se remplir avec les candidats actuels.
- Évitables : aucun chiffre de départ dans les quatre cases ; `givens` à `nil` : rien n'est cherché. Une ou deux cases remplies. Chaque case vide a encore le chiffre attendu.
- Étendus : deux rangées d'une bande, k colonnes, k chiffres, au plus k cases du motif par bloc.
- Type 3 partout : au moins deux chiffres en plus. Avec un seul, c'est un type 2 suivi d'un ensemble nu.

Corrections aux chapitres :

- L'exclusion commune à plusieurs chiffres (G2) ne donne rien de plus que G1 pour ces motifs : la case visée porterait elle-même un gardien. Le 2 x 3 existant a donc déjà tous ses types 1 et 2.
- A5, type 6 et caché : si `x` est déjà posé sur la ligne, « aucune place » passe pour « seulement dans le rectangle ». Le code exige que `x` soit possible dans les coins utiles.

## Mesures (release, Mac chargé)

| Technique | Sorties | Pire temps | Utilisée pour 1 000 grilles au hasard |
|---|---|---|---|
| `incompleteRectangle` | 494 | 65,5 ms | 15,2 |
| `avoidableRectangle2` | 10 + 3 230 | 17,2 ms | 0 |
| `avoidableRectangle3` | 8 + 10 027 | 18,4 ms | 0,2 |
| `extendedRectangle4` | 184 + 166 | 4,0 ms | 1,5 |
| `extendedRectangle3` | 74 + 178 | 14,7 ms | 0,7 |
| `largeRectangle` | 210 + 147 | 13,8 ms | 1,0 |

- Premier nombre : 37 688 états de résolution (6 000 grilles au hasard, 170 extrêmes, dont 5 362 états de grilles extrêmes). Second : 30 000 parties en cours, avec des chiffres justes posés au hasard. **0 élimination fausse.**
- Moyenne sous 0,3 ms par recherche. Le pire temps de 65,5 ms a été vu avec une charge de 17 à 22 ; le même calcul donnait 16,1 ms plus tôt.
- Utilisation : sur 6 000 grilles (`g10k.txt`, 1 000 premières, et `rnd.txt`).
- HoDoKu : 48 cas publiés sur 49 donnent exactement les retraits annoncés au premier coup. Pour le dernier (0602-2), le Coach donne d'abord un autre retrait du même rectangle ; le type 3 publié est vérifié par `hodokuType3`. Le contre-exemple 0606-x ne sort pas.
- Exemples publiés aussi pour `extendedRectangle4` (sudokuwiki). Pour `extendedRectangle3`, une grille de Sudoku Studio fait sortir la technique, mais ses retraits publiés n'ont pas été comparés. **Aucun exemple publié trouvé** pour `avoidableRectangle3` ni `largeRectangle`.

## Fautes volontaires

13 fautes, toutes détectées après complément des tests : voisins ou colonne du rectangle caché, lignes de la diagonale, chiffres de départ admis, chiffre attendu, bloc trop plein, deux bandes, motif impossible à remplir, unicité ignorée (trois recherches), rectangle complet admis, type 3 avec un seul chiffre. Cinq survivaient et une ne compilait pas au premier essai ; les tests ont été complétés.

## Générateur

Les six techniques sont `NOUVELLES` (au moins 20 grilles en 10 minutes).

| Technique | Au hasard, 5 000 grilles (environ 1 min) : présente | Voisines des graines, 110 s | Variantes conservées | Graines |
|---|---|---|---|---|
| `incompleteRectangle` | 182 | non mesuré | 1 620 / 2 052 | 12 |
| `avoidableRectangle2` | 2 | 3 628 | 180 / 240 | 12 |
| `avoidableRectangle3` | 2 | 1 131 | 75 / 140 | 7 |
| `extendedRectangle4` | 58 | non mesuré | 1 331 / 1 480 | 12 |
| `extendedRectangle3` | 36 | non mesuré | 803 / 860 | 12 |
| `largeRectangle` | 52 | non mesuré | 1 236 / 1 320 | 12 |

Les voisines d'une même graine se ressemblent. Les graines retenues ont des répartitions d'indices différentes, donc aucune n'est la variante d'une autre. `necessaire` : aucune technique plus difficile n'a servi avant.

## Écarté

- Évitable type 4 et type 6 : la case en question n'a déjà plus qu'une place ou qu'un candidat.
- **Évitable caché, démontré mais non codé** : une case remplie vaut `a` ; si `b` n'a de place que dans le rectangle sur la ligne et la colonne du coin opposé, ce coin ne vaut pas `a`. Hors de la commande ; demanderait une valeur brute de plus.
- « External types 3 et 4 » de Sudoku Studio : définition non lue.
- Rectangles étendus avec des cases déjà remplies, et 2 x 6 ou plus.
- Motif impossible à compléter avec les candidats actuels : sans ce filtre, 181 sorties au lieu de 60 pour le rectangle incomplet sur 1 000 grilles, mais la même utilisation (14 grilles).

## Portage Kotlin

- Ordre de recherche fixe : `rectangles`, puis paires de chiffres croissantes ; `extendedShapes` par k, lignes puis colonnes ; masques de chiffres croissants. Aucun `Set` parcouru.
- `extendedShapes` et `digitSets` sont des tables calculées une fois (3 888 formes).
- Les types sont essayés dans l'ordre 1 et 2, 4, 6, 3, caché.

## À surveiller

- Un autre agent passe le moteur à « un temps par idée, chacun avec son image ». Ce lot utilise encore l'ancien constructeur de `CoachStep` : il compile et ses tests passent avec l'état du dépôt du 31/12 (11 h 15), mais ses temps « pourquoi » pourraient être découpés pareil.
- L'app iOS n'a pas été compilée avec ces cas. Phrases nouvelles à traduire : tous les `Say` de `Rectangles.swift`.

## Rejouer

```sh
swift test -c release -Xswiftc -enable-testing --filter 'RectanglesTests|GuardiansTests'
```

Banc de mesure (non livré) : `coach-lots/Rectangles/ios/Packages/SudokuKit/Sources/rbench`, lancé par `coach-lots/Rectangles/mesures.sh` ; résultats dans `mesures-finales.txt`. En Debug, la série de sûreté est réduite (13 s au lieu de 200 s).

# Lot Comptage (L8) : note de passation

**Statut : fini côté moteur.** 31/12/2026. Chapitres 0.4, E1, E2, E5. Reste au superviseur : fichiers partagés, corpus, traductions, Kotlin.

## Techniques

| Valeur brute | Nom proposé | Ce que le joueur voit |
|---|---|---|
| `xyzRing` | Anneau XYZ | une aile XY ou XYZ, et une zone qui empêche son chiffre commun de servir deux fois |
| `disjointSubset` | Ensemble réparti | N cases, N chiffres, chacun dans une seule zone |
| `subsetCount` | Comptage de sous-ensemble | un seul chiffre peut servir deux fois ; N − 1 ou N chiffres |
| `fatRing` | Grand anneau (Fat Ring) | une ligne et une colonne, un ou deux chiffres ramenés à une fois par une zone d'appui |

`fatRing` n'était pas dans la commande. Son idée est différente de `subsetCount` : là, on accepte que z serve deux fois ; ici, on démontre qu'il ne le peut pas. Une seule fiche pour les deux aurait été confuse.

Pas de valeur brute pour :

- **`dominoLoop` : déjà trouvée par `skLoop`.** Boucles publiées 2-2, 1-3 et Virus Loop : toutes sortent, et la 1-3 de H1521 donne les 16 retraits annoncés. Une recherche plus large a été essayée : 7 états de plus sur 7 720, tous avec un `multiSector` disponible. Je conseille d'ajouter « Domino Loop » et « Virus Loop » à la fiche de `skLoop`. Trois des huit graines `dominoLoop` ne sont pas des boucles : deux « Domino Chain » (définition non lue) et une « presque SK-Loop ».
- **`sueDeCoq3D` : c'est un ensemble réparti** sur un bloc, une ligne et une colonne qui se croisent. L'explication donne alors ce nom.
- **Fit Ring** : d'après le code de Sudoku Studio, c'est l'anneau de trois cases à deux candidats. Donc un cas de `xyzRing`. Le chapitre E2 le rangeait avec le Fat Ring.

## Intégrer

1. `python3 tools/coach/lots/Comptage/integre.py .` depuis la racine : cas et familles dans `Tactic.swift`, étapes dans `CoachSolver.swift`, les deux fichiers Swift à leur place. Il s'arrête si un repère a bougé. Essayé sur d958c8d.
2. `python3 tools/coach/fiches.py` (les quatre exemples sont déjà déposés).
3. `CoachText.swift` :

```swift
        case .xyzRing: L("Anneau XYZ")
        case .disjointSubset: L("Ensemble réparti")
        case .subsetCount: L("Comptage de sous-ensemble")
        case .fatRing: L("Grand anneau (Fat Ring)")
```

4. `coach-corpus.txt` : ajouter ces grilles, puis réenregistrer. Dans la copie de d958c8d, chaque technique apparaît alors.

```
.....4....9.....5.81...9......4..7.....2.51.9.63.....8.4...3...9.7..6......8...35
351....6.4..9....8.6...234.....8.4...2.1..7....5....1...4.9.....9.6........7..5..
..8.9.6..5...2...8...7...3..8....9...6..5...1...1.8..44......86..6.7....37....1..
..4..6.1.1..........2....74...9.2....27.6......614...8...4...3.8.9...4.2....98.5.
```

Étapes : `xyzRing` après `xyzWing` ; `disjointSubset`, puis `subsetCount` et `fatRing` à 5 cases au plus, après `sueDeCoq` ; les plus grands, plus longs à compter, après les chaînes courtes, comme les grands `alsXZ`. `level` ne change pas : `xyzRing` est Expert, les trois autres Diabolique.

## Résolutions du corpus qui changent

21 sur 80 (d958c8d). Nombre de coups avant → après :

```
..5......67.5.....89....7....87..5......54.3.....3...2..96..8......1..4......2..1 125 -> 126
98.7..6..75..4......3..8.7.8....9.5..3.2..1.....4....6.7...4.3....8..4......1...2 114 -> 114
..............1.23..2...415..1..45...6..7....8..9.......4..31...9..4..6.7..8..... 118 -> 120
..5.6....67.5..8..89.......4......3...86..7.......2..1..97..5......3..2......1..4 109 -> 107
..8....1.5..4..7.2.2.1....6.3.2.7.6.........3..5.8.1.4.......4..1.752.....6.....1 84 -> 84
.8765.4..63..4.7....2....6..7.3.5.8...87.45......8...7.5..3.8.......1..9......... 109 -> 109
14.........3.2...7..58.3.4...6..837.4.......6...7....1...6...53...4.5..89.....6.. 80 -> 74
...2..1.....74.53.....1.........63....6.5.....5.8....97.1..32..69........386....4 96 -> 94
....49..3.8.....1.1.9..826..2....8.18.6....2.5.........716...9.....32..6......7.. 90 -> 91
987......65.9.......4...7..7..6..9......8..3......2..1..54..6......3...8.....1.2. 118 -> 121
9..31..8.....7...586.5.4..16.......2...84....3....7.....1...2...8....37..9.....18 74 -> 73
....9..7...17..6.97....35......2.19.4.......7.37.8......38....48.2..19...7..3.... 77 -> 75
5.6..8...23..4......87.1....648....9.........9....243....9.65......2..71...3..6.2 66 -> 67
......93...27....57.....8.......3....4..9...6..8..1374..5.8719....9......6....... 72 -> 70
001000070390000800800100900009300700000042060200000004003700600000010050050006007 107 -> 111
007000098600900700500000600000030040029001000006500007000004010000020003008700900 88 -> 100
6....87...1.9...6...4.7...2.8...7.4.....6.5..2...3........498...9.2....48......5. 59 -> 59
.......2793.....8...563.....6......8.9.35.21....4..5..7.........56.2.......8...7. 61 -> 61
..4.52...6.....4...5.8....7.....8..9....7.6.4.3.91.7.83..4......827.1...1...8.... 117 -> 118
.4.816.....2..4.9..7...3.........3....7..5..9..46...1....5....7.5...1832..1.3.... 92 -> 92
.9.63...7.3.27...8..7.9.2....1....62..4...9..3..52....2...5.319......8..7...4.... 69 -> 75
```

Un coup de plus ne raccourcit pas toujours la suite : une grille d'Exocet passe de 88 à 100 coups.

## Preuve et conditions

Tout est démontré en tête de `Comptage.swift` : lemme 0.4, lemme de l'appui, et groupes reliés.

- **m(d)** est calculé exactement (`CoachBoard.most`), et comparé à l'essai de tous les sous-ensembles sur 6 000 groupes de 0 à 9 cases.
- **Appui** : zone où chaque place de z est vue par l'une ou l'autre, pour toute paire de places de z dans le groupe qui ne se voient pas. Une place prise ne compte pas comme vue.
- **Retraits de z avec appui** : z est une fois dans le groupe et une fois dans la zone. Un candidat est retiré si aucune paire de places ne va avec lui.
- **Dans le groupe aussi** : une case peut perdre un candidat, par la même règle.

## Bornes et ce qu'elles font perdre

La recherche n'ajoute qu'une case liée au groupe, et coupe dès que le compte ne peut plus tomber juste. C'est ce qui la rend rapide ; cette coupe ne perd rien.

| Technique | Borne | Perte mesurée au point de blocage |
|---|---|---|
| `xyzRing` | aucune (3 cases par définition) | – |
| `disjointSubset` | aucune : 9 chiffres, donc 9 cases au plus | – |
| `subsetCount` | 7 cases, un seul chiffre double, trois zones au moins | 8 cases : 1 état sur 256 ; deux chiffres doubles (6 cases, S = N) : 0 sur 288. Sur deux zones, le groupe est laissé à `alsXZ` ; perte non mesurée |
| `fatRing` | 8 cases, ligne et colonne, deux appuis | 12 états sur 283, contre 16 pour toutes formes à 6 cases (17 ms de moyenne au lieu de 7) |

## Mesures (release)

Isolée = essayée à chaque état sans singleton. Aucun retrait faux.

| Technique | Isolée, 1 000 grilles au hasard (4 906 états) | Isolée, 111 extrêmes (1 240 états) | Moyenne | Pire | Sert dans, sur 1 000 au hasard |
|---|---|---|---|---|---|
| `xyzRing` | 860 | 41 | 0,06 à 0,15 ms | 25 ms | 37 |
| `disjointSubset` | 437 | 75 | 0,3 à 1,6 ms | 47 ms | 5 |
| `subsetCount` | 2 585 | 223 | 2,6 à 6,6 ms | 60 ms | 5 |
| `fatRing` | 2 647 | 245 | 3,2 à 12,4 ms | 61 ms | 19 |

- Les pires temps (47 à 61 ms) viennent d'une série lancée avec une charge de 13. À une charge de 6 à 9 : 35 ms au plus au hasard, 45 ms sur les extrêmes. Jamais mesuré sur un Mac au repos.
- Chaque temps additionne les deux étapes quand rien n'est trouvé : `step(using:)` les essaie toutes les deux.
- Série de sûreté des tests : 13 428 états, dont 1 551 de grilles extrêmes. Chaque retrait est comparé à la solution, puis **prouvé à part** : tous les remplissages du groupe montré sont essayés, sans rien compter. Les nombres écrits dans les phrases sont recomptés.
- Utilité sur les extrêmes : faible. Sur 111 grilles, 8 coups de `fatRing`, 7 de `xyzRing`, 3 de `disjointSubset`, 2 de `subsetCount`.

## Exemples publiés

- Ensemble réparti : les trois premiers d'Obi-Wahn (5, 6 et 8 cases), mêmes retraits. Le test compte le groupe publié ; la recherche peut rendre d'abord un groupe plus petit.
- Anneau XYZ : deux des trois premiers de yzfwsf, mêmes retraits. Le troisième n'a pas été essayé.
- Sudoku Studio, Fit et Fat Ring : 9 états sur 10 donnent la technique. La source ne publie pas les retraits, ils sont prouvés à part. Le dixième (`1..+8.5.4…`) ne donne pas de grand anneau dans nos bornes.
- `subsetCount` : aucun exemple publié avec ses retraits.

## Fautes volontaires

19 fautes, une à la fois, sur une série de sûreté réduite :

- 17 refusées d'emblée, dont une par un arrêt brutal du programme (m(d) limité à 1).
- Une a d'abord survécu, « deux zones admises dans le comptage ». Test ajouté, refusée ensuite. Elle ne rendait pas de retrait faux.
- « Anneau hors de la ligne et de la colonne » : la première version était trop lente pour être jugée, la deuxième passait. Test ajouté, la troisième est refusée.

En relisant les textes, une phrase fausse a été trouvée (« 7 autres cases ne pourraient recevoir que 8 chiffres ») ; le retrait était juste, sa raison était autre. Corrigée, et les nombres sont maintenant testés.

## Graines et générateur

| Technique | Graines | dont nécessaires | dont publiées | Variantes gardées | Neuves au hasard en 100 s | Statut |
|---|---|---|---|---|---|---|
| `xyzRing` | 14 | 14 | 2 | 860 / 870 | 562 | NOUVELLES |
| `disjointSubset` | 13 | 4 | 3 | 130 / 130 | 56 | NOUVELLES |
| `subsetCount` | 14 | 7 | 0 | 210 / 210 | 134 | NOUVELLES |
| `fatRing` | 14 | 13 | 4 | 534 / 540 | 218 | NOUVELLES |

Neuves : 24 346 grilles minimales tirées en 100 s, où la résolution normale se sert de la technique. Le mode « voisines » n'a pas été utile. La première grille de chaque fichier est celle de l'exemple. Usages mesurés sur 59dcb65, pas refaits après l'arrivée des lots Boucles et Ailes.

## Écarté

- S = N + 1 avec deux chiffres doubles : retraits justes mais phrases bien plus lourdes.
- Anneaux hors d'une ligne et d'une colonne : justes, trop lents pour le gain.
- Ensembles multi-secteurs avec blocs, CoALS, ensembles « quantiques » : non lus, non codés.

## Portage Kotlin

- `counts` : récursion avec tableaux modifiés puis rétablis (`held`, `most`, `cells`). `visit` rend la nouvelle taille maximale.
- Ordre fixe : cases par nombre de candidats décroissant, puis numéro croissant ; ensuite la plus petite case liée. Le premier groupe de la plus petite taille gagne. Aucun `Set` parcouru.
- `fatRing` : lignes, puis colonnes. Zones d'appui dans l'ordre des unités ; on garde celle qui retire le plus, la première à égalité.
- `commonUnits` suit l'ordre de `Sudoku.unitsOfCell` : il décide de la zone citée quand il y en a deux.

## Rejouer

```sh
swift test -c release -Xswiftc -enable-testing --filter ComptageTests   # 10 tests, environ 1 min
```

Banc non livré, dans `~/.hermes/cache/scratch/coach-lots/Comptage` (effacé après 24 h sans usage) : `sh build.sh`, puis

```
./probe solve g1000.txt 1 0 cellForcingNet v      # utilisation, erreurs, temps
./probe solve ../../coachbench/hard100.txt 2 1 cellForcingNet
./probe studio studio.txt                          # états publiés
./probe text <grille> <technique> normal           # texte d'un coup
./probe fresh 100 ; ./probe variants u_all.txt     # générateur
python3 mutants.py 0 20                            # fautes volontaires
```

## Non vérifié

App iOS non compilée avec ces cas, rendu des images, traductions, Android. Phrases à traduire : tous les `Say` de `Comptage.swift` et les quatre fiches.

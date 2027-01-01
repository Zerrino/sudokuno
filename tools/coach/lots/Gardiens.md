# Lot Gardiens (L14) : note de passation

**Statut : fini côté moteur.** 01/01/2027. Chapitres 0.3 (G5), G0, G4 et D5 (presque Exocet). Reste au superviseur : `CoachText.swift`, corpus, traductions, Kotlin.

| Valeur brute | Nom proposé | Motifs de départ | Unicité | Famille |
|---|---|---|---|---|
| `deadlyPatternChain` | Chaîne par motif d'unicité | rectangle unique (complet ou incomplet), rectangle étendu de 6 à 10 cases, boucle unique, BUG+n | **oui** | `uniqueness` |
| `impossiblePatternChain` | Chaîne par motif impossible | aile brisée, oddagone | non | `exotic` |
| `almostExocet` | Presque Exocet | Exocet à deux cibles proches, ou à une cible | non | `exotic` |

Niveau légende, après `tridagonChain`. Trois valeurs au lieu d'une :

- **Unicité.** Une seule valeur aurait mêlé des motifs avec et sans unicité, alors que `needsUniqueness` dépend de la technique. Les deux premières ont le même code et la même explication.
- **Presque Exocet : un autre geste.** On met un candidat de côté et on raisonne en deux cas, au lieu de suivre une chaîne par gardien.

## Intégrer

1. `python3 tools/coach/lots/Gardiens/integre.py .` depuis la racine. Il modifie `Tactic.swift`, `CoachSolver.swift`, `CoachChains.swift`, `Exocets.swift` et `Boucles.swift` (des `private` en moins pour ces deux-là), puis place les deux fichiers du lot. Il vérifie ses repères avant d'écrire.
2. `python3 tools/coach/fiches.py` : graines, fiches et exemples sont déjà déposés.
3. `CoachText.swift` :

```swift
        case .deadlyPatternChain: L("Chaîne par motif d'unicité")
        case .impossiblePatternChain: L("Chaîne par motif impossible")
        case .almostExocet: L("Presque Exocet")
```

4. Réenregistrer `coach-corpus.txt`. **Aucune grille à ajouter.** 78 empreintes « techniques isolées » et 5 résolutions changent :

```
........1.....2.3...4.15.......346...47..8.1.6.31.78...78...1.63...8..744.67.138.   78 → 78 coups
..5......67.5.....89....7....87..5......54.3.....3...2..96..8......1..4......2..1   126 → 126
98.7..6..75..4......3..8.7.8....9.5..3.2..1.....4....6.7...4.3....8..4......1...2   114 → 114
987......65.9.......4...7..7..6..9......8..3......2..1..54..6......3...8.....1.2.   122 → 127
1....7.9..3..2...8..96..5....53..9...1..8...26....4...3......1..4......7..7...3..   111 → 123
```

Essayé sur une copie neuve de **8565e76** : suite entière verte en release, 209 tests, 218 s.

## Une seule recherche

- `ForcingTrees` (dans `CoachChains.swift`) est la construction des arbres sortie de `forcing`, sans autre changement.
- `guardedPatterns` donne les motifs, `bestGuardian` la conclusion la plus courte, `forcingStep` l'explication. Les deux derniers ne connaissent pas les motifs.
- Techniques existantes inchangées. Quand aucun coup du lot ne passe, `forcing(nil)` rend le même coup qu'avant, texte compris (testé).

## Preuve

Écrite en tête de `Gardiens.swift`.

- **Gardiens.** Au moins un est vrai. Il y a une chaîne pour CHAQUE gardien, toutes vers la même conclusion : elle est vraie. Toutes les cases des motifs sont vides, donc aucun gardien n'est caché dans une case remplie.
- **Presque Exocet.** Un candidat o est faux ou vrai. Faux : l'Exocet, prouvé dans `Exocets.swift`, s'applique à la grille sans o. Vrai : une chaîne part de o. Le même retrait tombe dans les deux cas.
- Un motif qui a une conclusion directe (types 1 et 2) est écarté : il sort sous son propre nom.

Explication : le motif avec son nom et pourquoi il ne peut pas être complet, les gardiens, le but, une chaîne par gardien, la conclusion. Chaque temps a son image.

## Intérêt réel

**Un coup du lot ne sort dans une résolution que s'il est plus court (en temps) que le coup qu'il remplace.** S'il ne reste qu'une preuve par l'absurde, il passe en moins de 16 temps, la longueur médiane de ces preuves.

Coups que le lot peut remplacer, sur les 1 654 coups de dernier recours de `hard100.txt` :

| Remplacé | Coups | Temps avant | Temps après | Plus court |
|---|---|---|---|---|
| chaîne forcée, Kraken | 272 | 19,2 | 13,9 | 272 |
| preuve par l'absurde | 269 | 16,7 (pose par pose) | 13,8 | 158 |

Résolutions complètes, avec et sans le lot :

| | `deadlyPatternChain` | `impossiblePatternChain` | `almostExocet` |
|---|---|---|---|
| `hard100.txt` : coups / grilles | 43 / 31 | 4 / 4 | 113 / 40 |
| `rnd.txt`, 5 000 au hasard | 18 / 14 | 0 | 0 |
| `g10k.txt`, 1 000 au hasard | 0 | 0 | 0 |

| `hard100.txt` | Sans | Avec |
|---|---|---|
| `forcingChain` | 888 | 789 |
| `unitForcingChain` | 388 | 312 |
| `cellForcingChain` | 204 | 208 |
| `forcingNet` | 140 | 135 |
| Coups au-delà des singletons | 4 883 | 4 945 |
| Temps d'explication en tout | 56 489 | 56 139 (− 0,6 %) |

**À trancher.** Chaque coup est plus court, mais la résolution entière ne l'est presque pas : un retrait différent change la suite, et deux grilles du corpus s'allongent de 5 et 12 coups. Le gain est de remplacer des preuves par l'absurde par un motif. Je propose :

- garder `deadlyPatternChain` et `almostExocet` dans les résolutions ;
- `impossiblePatternChain` peut être réservée à la fiche et aux exercices : 4 coups sur 100 grilles extrêmes. Pour cela, dans `guardianChain`, n'admettre `.brokenWing` et `.oddagon` que si `only == .impossiblePatternChain`. Non essayé.

## Bornes et pertes

| Borne | Perte mesurée |
|---|---|
| 5 gardiens (motifs d'unicité), 4 (aile brisée, oddagone) | première version, hard100 : 132 coups plus courts avec 4 gardiens partout, 233 avec 6 |
| Boucle unique : 10 cases ; aile et oddagone : 5 ou 7 | non mesurée |
| Aile brisée : gardiens hors de la boucle seulement | non mesurée |
| Presque Exocet : un seul candidat de côté ; ni Senior ni double | non mesurée |
| Chaînes : aucune borne de longueur, mais seulement le chemin le plus court depuis chaque gardien | aucune pour la conclusion |

## Mesures (release, temps processeur, machine partagée)

37 266 états sans singleton (4 945 de hard100, 4 907 de g10k, 27 414 de rnd). **Aucune conclusion fausse.** 7 441 des conclusions à gardiens placent un chiffre, les autres retirent un candidat.

| Motif de départ | Sorties |
|---|---|
| rectangle unique | 33 268 |
| rectangle étendu | 19 821 |
| boucle unique | 10 525 |
| BUG+n | 590 |
| oddagone | 22 370 |
| aile brisée | 17 446 |
| Exocet en diagonale, déjà présent / à naître | 1 788 / 724 |
| Exocet à une cible, déjà présent / à naître | 659 / 10 104 |
| Exocet à cibles alignées, même rangée | 25 / 402 |
| Exocet à cibles alignées, même file | 49 / 836 |

« Déjà présent » : l'Exocet existe, le candidat gêne une de ses règles. Chacune des 12 règles d'Exocet est sortie, de 182 à 4 324 fois. Chaque motif de départ a donc été essayé.

| | Moyenne | Pire |
|---|---|---|
| Étape entière (graphe, chaînes forcées, lot), hard100 | 8,8 ms | **22,2 ms** |
| Étape entière, rnd | 5,2 ms | 15,6 ms |
| Presque Exocet seul, hard100 | 2,7 ms | 12,1 ms |
| Les motifs à gardiens, hard100 | 3,1 ms | 6,5 ms (aile brisée) |

## Tests (34 s seuls)

- Chaque motif relu avec des listes ordinaires : tous ses candidats en plus, et eux seuls ; l'échange annoncé refait sur chaque remplissage ; les boucles impaires essayées en entier.
- 2 907 états, dont 1 256 de grilles extrêmes.
- **Grilles à plusieurs solutions** : 322 états, `uniqueness: false`. Les deux techniques sans unicité y restent justes pour TOUTES les solutions, et `deadlyPatternChain` ne sort pas.
- Presque-motif : un gardien ajouté qui ne mène pas au but, la conclusion n'est plus rendue (7 451 essais).
- 42 états publiés (Sudoku Studio : rectangles avec aile ou liens forts, boucles, BUG XZ) : 42 avec un retrait juste, 34 par le motif annoncé. La source ne donne pas ses retraits.

- Hors des tests : les 7 grilles publiées de presque Exocet (fichiers du Compendium). Elle sort dans 94 états sur 296, 0 faux, et sert dans la résolution de 4 grilles (15 coups).

**Fautes volontaires : 22**, plus un témoin sans faute. 19 refusées. 3 passent, sans retrait faux :

- case remplie admise : elle n'a plus de candidat, elle est déjà écartée ;
- BUG, chiffre gardé une seule fois : impossible par le compte de la zone ;
- presque Exocet, seul candidat d'une case : un singleton passe avant dans les états essayés.

21 fautes datent d'avant l'écart des conclusions directes ; le témoin et la dernière ont été joués sur le code final.

## Graines et générateur

| | Graines | dont nécessaires | Variantes où elle reste nécessaire | Voisines en 100 s : nécessaires / présentes | Statut |
|---|---|---|---|---|---|
| `deadlyPatternChain` | 14 | 7 | 70 sur 140 | 14 / 3 812 | `VARIANTES` ; nouvelles en présence |
| `impossiblePatternChain` | 10 | 9 | 89 sur 98 | 3 / 4 210 | `VARIANTES` ; nouvelles en présence |
| `almostExocet` | 14 | 14 | 140 sur 140 | 27 / 1 216 | `NOUVELLES`, sur 7 solutions différentes seulement |

- « Nécessaire » : bloquée par tout ce qui précède dans l'ordre des techniques, `tridagonChain` compris.
- Une graine « nécessaire » de `impossiblePatternChain` ne la montre presque jamais dans sa résolution (1 sur 10) : une chaîne forcée plus courte passe. L'exercice doit donner l'état, pas la grille de départ.
- Exemples : l'état le plus lisible des graines, choisi par calcul (peu de temps, peu de candidats). `COACH_EXAMPLES=1` n'aurait pris que le premier.

## Écarté

- **Chaîne à nageoire (G4) : n'apporte rien.** Si f gâche un lien fort, la case ou la zone de ce lien est un départ de chaîne forcée qui donne le même retrait. Mesuré sur 100 états : 1 983 retraits sur 1 983 par lien de case ou de zone (610 et 1 373), et 1 348 sur 1 348 par ensemble gâché. État publié compris. C'est un nom, pas une technique.
- **Motifs à trois et quatre chiffres** : plus courts 3 et 2 fois sur 94 coups, pour 16 et 32 ms de plus en moyenne (pire : 64 ms).
- **Borescoper, matrice, matrice moins une case, BUG Lite** : plus courts 6, 0, 0 et 0 fois sur 1 717 coups, même avec 6 gardiens. **Qiu** : non mesuré.
- **Tridagone, poissons à nageoire** : déjà dans `tridagonChain` et `krakenFish`.
- **Rectangle évitable** : non essayé.
- **Exocet** : membre enfermé, paires incompatibles, Weak Exocet : ni prouvés ni codés.

## Portage Kotlin

- Ordre fixe : motifs dans l'ordre de `Kind`, puis nœuds croissants, faux avant vrai. À longueur égale, le premier trouvé gagne.
- `known` et `direct` sont des `Set` jamais parcourus. `trees` est un dictionnaire : le lire par clé, ne pas le parcourir.
- `GuardedPattern.look` est le nombre de temps qui présentent le motif. S'il ne suit pas le texte, le choix « plus court » devient faux ; un test compare les deux.

## Non vérifié

- App iOS non compilée avec ces cas, images non vues à l'écran, traductions, Android.
- `g10k.txt` a été effacé du dossier temporaire pendant le travail : la mesure finale porte sur ses 565 grilles, parmi les 1 000 premières, qui demandaient plus que des singletons.
- Exocet à cibles dans la même file, déjà présent : 49 sorties dans la mesure, une seule dans les tests livrés.
- Source « JExocet Compendium » pièce 09 : texte non lu.

## Rejouer

```sh
swift test -c release -Xswiftc -enable-testing --filter 'GardiensTests|CoachTests'
```

Outils non livrés, dans `coach-lots/Gardiens/` : `probe` (`gain`, `masse`, `graines`, `voisins`, `variantes`, `exemple`), `scripts/fautes.py`, `final.sh`.

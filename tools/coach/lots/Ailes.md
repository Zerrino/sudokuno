# Lot Ailes (L2 + L18) : note de passation

**Statut : fini côté moteur.** 31/12/2026. Chapitres E3, E6, G1, G2. Reste au superviseur : fichiers partagés, corpus, traductions, Kotlin.

## Techniques

| Valeur brute | Nom affiché | Nature |
|---|---|---|
| `almostLockedPair` | Paire presque verrouillée | recherche nouvelle ; cas de Sue de Coq et d'ALS-XZ |
| `almostLockedTriple` | Triplet presque verrouillé | idem |
| `chuteRemotePair` | Paires à distance dans une bande | recherche nouvelle ; cas de W-Wing groupé |
| `erip` | Paire et rectangle vide (ERIP) | même recherche, bloc en croix |
| `mWing`, `sWing`, `hWing`, `lWing` | M-Wing, S-Wing, H-Wing, L-Wing | noms : ce sont des `aic` |
| `alsWWing` | ALS-W-Wing | nom : c'est un `alsAIC` |

**Aucune n'est un gain de puissance.** Elles rendent un coup plus tôt, ou mieux nommé.

## Intégrer

1. `git apply tools/coach/lots/Ailes/Ailes.diff` : `CoachChains.swift`, `CoachSolver.swift`, `Tactic.swift` (cas, familles, étapes). Vérifié applicable sur 59dcb65. `level` ne change pas.
2. `Ailes.swift` va dans `Sources/SudokuKit/Coach/Patterns/`, `AilesTests.swift` dans `Tests/SudokuKitTests/Patterns/`.
3. `aic.json` va dans `tools/coach/exemples/`. L'exemple actuel de `aic` était en fait une aile. Ne pas le poser avant le diff.
4. `python3 tools/coach/fiches.py`.
5. `CoachText.swift` :

```swift
        case .almostLockedPair: L("Paire presque verrouillée")
        case .almostLockedTriple: L("Triplet presque verrouillé")
        case .chuteRemotePair: L("Paires à distance dans une bande")
        case .erip: L("Paire et rectangle vide (ERIP)")
        case .mWing: "M-Wing"
        case .sWing: "S-Wing"
        case .hWing: "H-Wing"
        case .lWing: "L-Wing"
        case .alsWWing: "ALS-W-Wing"
```

6. `coach-corpus.txt` : ajouter ces grilles, puis réenregistrer. La dernière est nécessaire : sans elle, `avoidableRectangle3` ne sort plus dans le corpus.

```
921...8..38......5..6..79..2...65..7.......81...4......3.7.2...6...581...9..16...
6.2.8.....3.6.7.....7.1...82...6..8....7....1....314.5......3..7...26......9..1.7
..7..5..3.1..9.....5.8.3.2..73..6..........49..492......8.............51...3...97
..4.52...6.....4...5.8....7.....8..9....7.6.4.3.91.7.83..4......827.1...1...8....
45.......3.7...2....2..7..9......8..6.43...1...1.4.6.......17.8....32.....35...9.
.75.....6..8....496.....7...3...4......62..1..8..1..6.9.21....8...7.........32.5.
.4.816.....2..4.9..7...3.........3....7..5..9..46...1....5....7.5...1832..1.3....
.9.63...7.3.27...8..7.9.2....1....62..4...9..3..52....2...5.319......8..7...4....
573..9..6...4....5.29......7...3.....3.6...19.....48...9..............68..61...34
..7.....9.....2...83.....1.5...26.....2.73.4....8.9.6...5...1..6.....59..1.4....7
```

Essayé ainsi dans une copie de 59dcb65 : suite entière verte (124 tests).

## Ce qui change dans les résolutions

| Moteur comparé à 59dcb65 | Corpus (64 grilles) | 1 000 grilles de `g10k.txt` |
|---|---|---|
| Noms des ailes seuls | 0 coup changé, 9 grilles changent de nom | 0 coup changé, 19 grilles changent de nom |
| Lot complet | 16 grilles changent de coups, 5 de nom | 64 changent de coups, 22 de nom |

- Les coups changés viennent des quatre recherches nouvelles, placées plus tôt que ce qu'elles remplacent. Premier changement par grille, dans le corpus : paire presque verrouillée 10 fois, triplet 1, paires de bande 2, et 3 grilles où une aile est renommée avant un coup changé.
- Toutes les empreintes « techniques isolées » du corpus changent, puisque neuf techniques s'ajoutent.

Grilles du corpus qui changent de coups (12 premiers signes) : `....8657....`, `..5......67.`, `............` (`..1.23`), `14.........3`, `2..6..5.841.`, `...2..1.....`, `1....7.9..3.`, `1.......2.9.`, `1......4..74`, `1.9.32..5...`, `56...13..1.3`, `2.76.....1..`, `3...5...7...`, `2..459.7..9.`, `......93...2`, `.3..4..6.84.`. De nom seulement : `98.7..6..75.`, `..5.6....67.`, `.4..2..8....`, `....9..7...1`, `001000070390`.

### Place des ailes : choix laissé ouvert

Les ailes restent dans l'étape `aic`, qui trouve toujours la chaîne la plus courte d'abord : aucune conclusion ne bouge, comme demandé. Mais X-Chain, XY-Chain et Méduse 3D, parfois longues, passent encore avant elles. Essayé : une étape des ailes avant `xChain`, et `alsWWing` juste après `alsXYWing`. Cela change les coups de 15 grilles de plus sur 1 000 et de 4 sur les 60 du corpus d'alors ; sur ces 1 000 grilles, M-Wing passe de 1 à 5 coups, S-Wing de 9 à 16, ALS-W de 1 à 7. Non retenu, car cela change des conclusions.

## Définitions des ailes

Chaîne ouverte de trois liens forts et deux faibles, sans groupe (sauf ALS-W). Un lien fort est une case (C) ou une zone (Z). Chaque forme a un seul nom, et toutes en ont un.

| Liens forts | Nom | Formes |
|---|---|---|
| C Z C | W-Wing (existant) | (a=b) - b=b - (b=a) |
| Z C Z | S-Wing | a=a - (a=b) - b=b |
| Z Z Z | L-Wing | a=(a-b)=(b-c)=c ; a=(a-b)=b - b=b ; a=(a-b)=(b-a)=a |
| C Z Z, retour à a en changeant de chiffre dans une case | M-Wing | (a=b) - b=(b-a)=a |
| C à un bout, Z à l'autre, tout le reste | H-Wing | (a=b) - b=(b-c)=c ; (a=b) - (b=c) - c=c ou a=a ; (a=b) - b=b - b=b |
| groupe, Z, groupe ou case, même chiffre aux bouts | ALS-W-Wing | comme W |

Sources, toutes lues : liste de StrmCkr de 2024 (forum.enjoysudoku.com, t42435), Hybrid Wings (t34212), Local Wing (t34685), Split Wing (t30016), M-wings (t30030), et Sudoku Studio (`04-named-multidigit-chain.md`, `02-named-almost-locked-set.md`).

- W et S : tout le monde est d'accord. M : la forme retenue porte ce nom partout.
- **H** : (a=b) - b=(b-c)=c s'appelle H dans Hybrid Wings (type 2) et Sudoku Studio, mais « M(3) » dans la liste de 2024. H est retenu : ainsi, un M-Wing a toujours le même chiffre aux deux bouts.
- **L** : le « H1 » de Hybrid Wings n'a pas de case à deux candidats. Son auteur écrit lui-même qu'il se confond avec le L-Wing. L est retenu.
- Restent `aic` ou `alsAIC` : les boucles (une boucle n'a pas de bout, son nom dépendrait du départ choisi) et les chaînes qui reviennent sur leur départ. Les ailes groupées restent `groupedAIC`.

Essai sur les graines avec le moteur d'origine : les ailes y étaient bien trouvées, toujours sous le nom `aic`.

## Preuves

Démontré en commentaire dans `Ailes.swift` : E3 dans les deux sens, G2 à un et à deux chiffres, ERIP. Les ailes gardent la preuve de toute chaîne.

- E3 : condition ajoutée au chapitre. Les chiffres doivent être encore à placer dans les DEUX zones ; sinon le compte est faux.
- G2 : le chiffre doit avoir une place de chaque côté ; sinon un simple alignement suffit.
- G2 et ERIP à deux chiffres : le reste des deux alignements perd les deux chiffres, pas seulement les cases qui voient les deux jumelles.
- ERIP : la définition de Sudoku Studio demande les deux chiffres. Sous cette forme, il a donné 4 coups sur 6 000 grilles au hasard. La forme à un chiffre est ajoutée sous le même nom : le joueur voit la même croix.

Le test remplit exhaustivement les zones citées pour 404 retraits de E3, G2 et ERIP : aucun retrait n'admet de remplissage.

### Déjà trouvé sous un autre nom

Pour chaque coup donné par le lot, une technique existante, répétée seule, obtenait-elle les mêmes retraits ?

| Technique | Coups | Au moins une y arrive | Laquelle |
|---|---|---|---|
| Paire presque verrouillée | 439 | 439 | Sue de Coq 438 |
| Triplet presque verrouillé | 42 | 42 | Sue de Coq 40 |
| Paires de bande | 42 | 42 | chaîne groupée 36 |
| ERIP | 31 | 31 | chaîne groupée 28 |

W-Wing en retrouve 2 sur 439 pour la paire, aucun pour les autres.

## Mesures (release, charge 8 à 16)

36 554 états de résolution (6 000 grilles au hasard, 135 extrêmes) et 42 000 états de parties en cours. **0 élimination fausse.**

| Technique | Sorties | Pire temps | Utilisée pour 1 000 grilles | Présente sur 5 000 au hasard | Variantes conservées | Graines |
|---|---|---|---|---|---|---|
| `almostLockedPair` | 7 183 + 28 280 | 11,3 ms | 59,8 | 1 903 | 400 / 400 | 20 |
| `almostLockedTriple` | 2 461 + 21 248 | 12,8 ms | 5,7 | 778 | 240 / 240 | 12 |
| `chuteRemotePair` | 3 559 + 5 727 | 8,5 ms | 6,5 | 947 | 460 / 460 | 23 |
| `erip` | 2 940 + 2 181 | 8,7 ms | 5,0 | 821 | 240 / 240 | 12 |
| `mWing` | 10 314 + 17 335 | 13,9 ms | 4,0 | 1 987 | 240 / 240 | 12 |
| `sWing` | 14 111 + 22 494 | 92,5 ms | 14,2 | 2 328 | 240 / 240 | 12 |
| `hWing` | 21 122 + 38 150 | 17,2 ms | 4,0 | 2 850 | 240 / 240 | 12 |
| `lWing` | 19 306 + 33 263 | 15,6 ms | 6,5 | 2 758 | 240 / 240 | 12 |
| `alsWWing` | 32 532 + 36 630 | 41,2 ms | 0,8 | 2 954 | 180 / 240 | 12 |

- Le pire temps de `sWing` est un seul relevé, sur les grilles extrêmes ; ailleurs 19,8 ms. Moyennes : 0,33 ms au plus, 2,6 ms pour `alsWWing`.
- Générateur : les neuf sont `NOUVELLES`. Les 5 000 grilles au hasard ont pris 4 minutes pour les neuf techniques à la fois. Voisines des graines non mesurées, inutiles ici.
- Une graine publiée sur 12 pour `chuteRemotePair` ne fait pas sortir la technique ; elle n'est pas livrée.
- Les sept graines d'`avoidableRectangle3` ne s'en servent plus dans la résolution normale : leur usage est à réécrire.

## Exemples publiés, tous retrouvés

- E3 : les deux exemples du forum (t39348), retraits identiques, dont les dix du triplet.
- G2 : les trois exemples à un chiffre de sudokuwiki, retraits identiques, et celui à deux chiffres (retraits publiés inclus dans les nôtres).
- L-Wing (t34685) et H-Wing (t34212) : retrait publié obtenu. M-Wing publié (t30030) : groupé, il sort en `groupedAIC`.
- **Sans grille publiée rejouée** : ERIP, S-Wing, M-Wing non groupé, ALS-W-Wing. Vérifiés sur des états construits et des grilles réelles.

## Fautes volontaires

21 essayées, 21 détectées. Deux survivaient d'abord (quatre chiffres dans le triplet, jumelles dans le même bloc) ; les tests ont été complétés. Essais faits sur 0244b37, avec les mêmes fichiers du lot.

## Portage Kotlin

- `chain` accepte une liste de noms ; le premier trouvé garde le même ordre de parcours qu'avant.
- `fromItsCell` retourne les M-Wing et H-Wing pour partir de la case à deux candidats. Les retraits sont calculés avant.
- Ordres fixes partout, aucun `Set` parcouru. 34 phrases nouvelles à traduire dans `Ailes.swift`.

## Non vérifié

- L'app iOS n'a pas été compilée avec ces cas, et les images n'ont pas été vues à l'écran (seul `checkPictures` les contrôle).
- Écarté : quadruplet presque verrouillé, ailes groupées nommées, boucles nommées (M-Ring, W-Ring).

## Rejouer

```sh
swift test -c release -Xswiftc -enable-testing --filter AilesTests
```

Bancs, fautes et mesures (non livrés) : `coach-lots/Ailes/scripts` et `coach-lots/Ailes/neuf`, dans le dossier de brouillon.

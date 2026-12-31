# Lot UnChiffre (L7) : note de passation

**Statut : fini côté moteur.** 31/12/2026. Chapitres C3 et H1. Reste au superviseur : fichiers partagés, corpus, traductions, Kotlin.

| Valeur brute | Nom affiché | Place dans `stages` | Niveau |
|---|---|---|---|
| `brokenWing` | Aile brisée | après `bugLite`, avant `hiddenQuad` | expert |
| `digitTemplates` | Gabarits à un chiffre | après `mutantFish`, avant `tridagon` | légende |

Aucune ne dépend de `uniqueness` : famille `singleDigit`, et le test de sûreté tourne avec `uniqueness: false`.

## Intégrer

1. `git apply tools/coach/lots/UnChiffre/UnChiffre.diff` (`Tactic.swift`, `CoachSolver.swift`), écrit pour 188f342.
2. `UnChiffre.swift` va dans `Sources/SudokuKit/Coach/Patterns/` ; `UnChiffreTests.swift` et `DigitWitness.swift` dans `Tests/SudokuKitTests/Patterns/`.
3. `python3 tools/coach/fiches.py`.
4. `CoachText.swift` :

```swift
        case .brokenWing: L("Aile brisée")
        case .digitTemplates: L("Gabarits à un chiffre")
```

5. Réenregistrer `coach-corpus.txt`. **Aucune grille à ajouter** : les deux techniques y servent déjà (mesuré sur d958c8d : 5 et 10 coups).

Essayé ainsi dans une copie de 188f342 : suite entière verte, 146 tests.

## Aile brisée

Boucle de 5 ou 7 places d'un chiffre, chaque pas par une zone différente, quatre gardiens au plus. Un gardien : on place. Sinon, on retire le chiffre de toute place qui voit tous les gardiens, boucle comprise. Preuve en commentaire dans `UnChiffre.swift`.

**`guardianResult` :**
- Type 2 : convient tel quel, phrase comprise. On l'appelle avec les cases gardiennes et `~Sudoku.bit(d)` comme masque du motif.
- Type 1 : ne convient pas. Il retire les autres candidats de la case et dit « un de ses autres candidats » ; ici on place le chiffre. Le cas est écrit dans le lot.
- Types 3 et 4 : sans objet avec un seul chiffre.

**Aucun gain de puissance.** Pour chaque coup, une autre technique à un chiffre, répétée seule, donne-t-elle le même résultat ? Oui, 351 fois sur 351 :

| | 24 graines publiées des deux techniques (70 coups) | 200 grilles au hasard (281 coups) |
|---|---|---|
| Franken, mutant | 65 | 261 |
| X-Chain groupée | 56 | 253 |
| Rectangle vide | 37 | 193 |
| Coloriage simple | 52 | 181 |
| X-Chain | 31 | 180 |

**Place.** Essai sur 300 grilles : après `remotePair`, 3 coups, dont 2 pris à des rectangles uniques ; après `bugLite`, 2, pris à des poissons à nageoire ; après `sashimiJellyfish` ou plus loin, 0. D'où `bugLite`.

## Gabarits

`CoachBoard.digitPatterns(d)` rend le nombre de gabarits, les cases prises par au moins un (`possible`) et par tous (`certain`). Une case commune à tous est placée ; sinon, jusqu'à quatre retraits par coup, le reste au coup suivant.

**Explication.** Elle dit que la liste complète est une vue d'ensemble, que personne ne fait à la main. Puis elle prouve chaque retrait annoncé : on suppose le chiffre là, on montre une image par case imposée, puis la zone sans place. Si une zone garde plusieurs places, chacune est essayée. Pour un placement, on suppose que le chiffre n'y est pas.

- Longueur : 5 à 13 images. Essais nécessaires : 0 fois sur 1 580 coups (500 grilles au hasard), 28 sur 684 (40 grilles extrêmes).
- Le test `replay` rejoue chaque image avec des listes ordinaires. Un autre vérifie qu'une place possible n'est jamais « réfutée ».

**Gain.** 10 coups sur 570 (200 grilles au hasard) qu'aucune autre technique à un chiffre ne donne.

**HoDoKu.** Ses 18 cas 1201 et 1202 croisent en plus les gabarits de chiffres différents. Avec ce croisement, mon script retrouve ses 18 listes à l'identique. À un seul chiffre, nos résultats y sont toujours inclus, et égaux 4 fois. Le croisement n'est pas ajouté : aucune explication lisible.

## Témoin pour les poissons (L13)

`DigitWitness.swift` : seconde écriture, les 46 656 placements d'une grille vide puis un tri. `DigitWitness.check(step, solver)` refuse un coup qui dépasse ce qu'un chiffre seul démontre. **Ajouter toute nouvelle technique à un chiffre à `DigitWitness.tactics`** ; elle est alors contrôlée sans autre code. Les 24 techniques actuelles passent.

Cas particulier : `simpleColoring` écarte aussi une couleur qui viderait une case. C'est juste, mais cela regarde les cases à un seul candidat ; le témoin en tient compte pour lui (`alone`). `krakenFish` n'est pas dans la liste : ses chaînes changent de chiffre.

## Mesures (release, charge 12 à 22)

| | `brokenWing` | `digitTemplates` |
|---|---|---|
| Sorties sur 18 127 états sans singleton (3 000 grilles au hasard, 60 extrêmes) | 5 777 | 11 676 |
| Éliminations ou placements faux | **0** | **0** |
| Temps moyen, au hasard / extrêmes | 3,2 / 4,1 ms | 0,14 / 0,13 ms |
| Pire temps | 37,7 ms | 27,6 ms |
| Coups utilisés, 1 000 grilles de `g10k.txt` | 9 | 2 |
| Grilles qui s'en servent, sur 3 000 au hasard | 24 | 3 |
| Présente, sur 3 000 au hasard | 1 427 | 1 699 |
| Variantes conservées (la résolution s'en sert) | 260 / 280 | 190 / 280 |
| Voisines des graines en 90 s : nécessaires ou utilisées / présentes | 306 / 6 303 | 21 / 1 354 |
| Statut du générateur | `NOUVELLES` | `NOUVELLES` |
| Graines | 14 | 14 |

- Les sorties d'aile brisée datent d'avant le retrait des boucles de neuf cases (0 sur 774 coups) et une coupe de la recherche qui n'écarte que des boucles impossibles à refermer. Avant cette coupe, un relevé montait à 140,6 ms. Les temps donnés sont ceux d'après (jusqu'à 562 états extrêmes par passage).
- Le test de sûreté fait 3 596 états de plus : 569 de grilles extrêmes, 2 503 sans singleton, 10 788 énumérations comparées au témoin.
- Les variantes de gabarits restantes la gardent « présente » : après transformation, une autre technique passe avant.

## Ce qui change dans les résolutions

Corpus : 8 résolutions sur 80 (d958c8d), les mêmes 8 sur 84 (188f342). Les empreintes « techniques isolées » changent dans 67 grilles.

| Grille (12 premiers signes) | Premier changement |
|---|---|
| `........1...` (`..2.3...4.15`) | `forcingChain` → gabarits |
| `..5......67.` | `krakenFish` → gabarits, nom seul |
| `.8765.4..63.` | `unitForcingChain` → gabarits |
| `.6....4..5..` | `unitForcingChain` → gabarits, nom seul |
| `987......65.` | `finnedXWing` → aile brisée, nom seul |
| `1.......2.9.` | `forcingChain` → gabarits, nom seul |
| `.3..4..6.84.` | `finnedXWing` → aile brisée, nom seul |
| `..4.52...6..` | `unitForcingChain` → gabarits |

Sur 1 000 grilles de `g10k.txt`, 9 changent : l'aile brisée remplace `finnedXWing` (4), `sashimiXWing`, `finnedSwordfish` et `wxyzWing` (1 chacun) ; les gabarits remplacent `unitForcingChain` et `cellForcingChain`. **Partout, le premier coup pris par les gabarits était un coup de dernier recours, jamais une technique lisible.** Placés dès `groupedXChain`, ils serviraient dans 5 grilles sur 500 au lieu de 2 ; ce qu'ils y prendraient n'a pas été relevé.

## Exemples publiés

- sudokuwiki, Guardians : les trois. Figure 1 à l'identique (boucle, gardien, placement) ; 2 et 3 : retrait publié obtenu.
- sudokuwiki, Pattern Overlay, règle 1 : le 4 sort de B5.
- HoDoKu 1201 et 1202 : voir plus haut.

## Fautes volontaires

22 essayées, 22 détectées, dont une par blocage du calcul. Deux survivaient d'abord : une image sans sa zone, et des essais incomplets. Les tests ont été complétés. Essais faits avant le retrait des boucles de neuf cases.

## Portage Kotlin

- `brokenWing` : `limit` diminue à chaque boucle trouvée ; à égalité, la première. Ordre : chiffre, case, voisine, zone.
- `refute` : `done` est un `Set` jamais parcouru. Zones toujours lues de 0 à 26.
- Clé de mémoire de `digitPatterns` : (ligne × 512 + colonnes) × 8 + blocs de la bande.

## Non vérifié

- L'app iOS n'a pas été compilée avec ces cas, et les images n'ont pas été vues à l'écran.
- Écarté : boucles à groupes de cases, boucles de trois cases, chaînes depuis les gardiens (G5, lot de G0).

## Rejouer

```sh
swift test -c release -Xswiftc -enable-testing --filter 'UnChiffreTests|CoachTests'
```

Outils non livrés, dans `coach-lots/UnChiffre/` : `fautes.py`, `hodoku.py`, `graines.py`, banc `rbench`.

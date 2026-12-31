# Lot Global (L16 + L17) : note de passation

**Statut : fini côté moteur.** 01/01/2027. Chapitres E4, H2, H3, H4. Reste au superviseur : fichiers partagés, corpus, traductions, Kotlin.

| Valeur brute | Nom proposé | Place dans `stages` | Niveau | Dans une résolution |
|---|---|---|---|---|
| `braidAnalysis` | Analyse des tresses | après `alignedPair` | diabolique | oui |
| `alignedTriple` | Exclusion par trois | après `alsXYWing` | légende | oui |
| `setEquivalence` | Égalité d'ensembles | après `multiSector` | légende | **non**, sur demande : fiche et exercices |
| loi des restes (H4) | – | – | – | non codée, voir plus bas |

Aucune ne dépend de `uniqueness`.

## Intégrer

Essayé sur une copie neuve de **36d46d3** : 201 tests verts en release, en deux passes (53 et 148), car la suite entière dépasse dix minutes d'un seul tenant sur ce Mac.

1. `python3 tools/coach/lots/Global/integre.py .` depuis la racine. Il modifie `Tactic.swift`, `CoachSolver.swift` et `DigitWitness.swift`, puis place les deux fichiers du lot. Il vérifie tous ses repères avant d'écrire.
2. `python3 tools/coach/fiches.py` : graines, fiches et exemples sont déjà déposés.
3. `CoachText.swift` :

```swift
        case .braidAnalysis: L("Analyse des tresses")
        case .alignedTriple: L("Exclusion par trois")
        case .setEquivalence: L("Égalité d'ensembles")
```

4. Réenregistrer `coach-corpus.txt`. **Aucune grille à ajouter** : les trois techniques y sortent déjà. 17 résolutions sur 100 changent (liste en fin de note) ; 85 empreintes « techniques isolées » changent.

## Tresses : ce qui est prouvé

**Théorème.** D'un bloc au suivant, un chiffre avance d'une rangée ou recule d'une rangée. Le nombre de chiffres qui avancent est le même depuis les trois rangées : N = 0, 1, 2 ou 3. Preuve en tête de `Global.swift`.

**Vérifié par énumération** : premier bloc fixé, les 56 façons de répartir les chiffres dans les deux autres. N vaut 0, 1, 2, 3 dans 1, 27, 27, 1 cas.

**Conclusion codée, une seule** : une place qui rend les quatre valeurs de N impossibles est fausse. Un parcours plein, un parcours qui manque de chiffres et un chiffre fixé en sont des cas.

**Complet pour une bande** : comparé à une énumération écrite à part, sur 4 000 listes de parcours au hasard et sur de vrais états. Ne voit ni la case précise dans une rangée de bloc, ni les autres bandes.

L'exemple de Sudopedia est retrouvé, sauf sur un point : la page oublie le 2 en « 4Z », que ses propres candidats permettent. Le 2 et le 3 n'y sont donc pas fixés.

## Égalité d'ensembles : ce qui est cherché

- **Une seule famille** : deux lignes de deux bandes et deux colonnes de deux bandes, contre les quatre blocs de leurs croisements. 729 anneaux de 16 cases contre 16. L'anneau de Phistomefel (L3, L7, C3, C7) passe en premier. Le chapitre H3 en annonçait 81 : ce sont ceux qui entourent le bloc central.
- **Conclusion codée** : un chiffre dont le nombre est connu dans un groupe, et déjà atteint dans l'autre, disparaît du reste de l'autre.
- **Ce que la borne fait perdre** : les autres égalités (trois zones, k lignes contre k colonnes, blocs d'un seul côté), les placements (« il manque autant de chiffres que de places », vrai, 2 cas sur 780 essais) et le compte de tous les chiffres ensemble.
- **Pourquoi elle ne sort pas seule** : pour un chiffre, l'égalité vaut dans chacun de ses gabarits. Elle ne peut donc rien retirer que `digitTemplates` ne retire déjà. Chaque sortie du test est comparée au témoin des gabarits. Le retrait garde son nom de poisson.
- **Comparée à `multiSector` et `skLoop`** : ces deux-là comptent plusieurs chiffres ensemble, la version codée un seul. J'ai essayé le compte de tous les chiffres sur les 729 anneaux : il sort avant, à côté de coups simples, mais **0 fois** sur les 1 151 états où le Coach a dépassé `groupedAIC`.

## Loi des restes : non codée

Avec une rangée et un bloc qui se croisent, elle n'apporte rien sur une grille classique. Après `pointing` et `claiming`, les deux restes ont les mêmes chiffres possibles. S'il y en a juste six pour six cases, les bases ont déjà vidé le croisement. Contrôlé par un test sur 991 états après `hiddenTriple`, et 0 retrait dans la mesure brute (1 337 états). Non essayée avec plusieurs rangées et plusieurs blocs.

## Exclusion par trois

- **Trois cases** d'une même bande de lignes ou de colonnes. Groupes de N cases à N + 1 chiffres (N ≤ 4) ou à N + 2 chiffres (N ≤ 3).
- **Borne : 6 raisons.** Une raison par chiffre barré d'office, puis une par couple restant. Au-delà, le Coach renonce. Une explication a donc 9 temps au plus, 6 en médiane.
- Si une paire suffit, le coup reste à `alignedPair`, qui n'a pas changé.
- **Ce que les ensembles presque verrouillés trouvent déjà** (`wxyzWing`, `alsXZ`, `alignedPair`, ailes et chaînes d'ALS, appliqués seuls jusqu'au bout) : 398 retraits sur 405 au hasard, 205 sur 255 sur des grilles extrêmes. Comptés aux états où le Coach en est à `alignedPair` ou plus loin.
- **Je propose quand même de l'afficher** : sur 71 coups, 7,6 temps contre 13,9 pour ce que le Coach montrerait à la place, et plus court 70 fois. Pour la réserver à la fiche : `{ b, only in only == nil ? nil : b.alignedTriple() }`.
- Les deux exemples de Sudopedia (triplet et « Subset Exclusion ») donnent bien le retrait publié. Avec nos groupes, une paire y suffit : le moteur les appelle donc `alignedPair`.

**Tresses, à trancher.** 11 temps contre 10,0 en moyenne pour ce qu'elles remplacent (23 coups), et plus courtes 4 fois seulement. Cinq de ces temps redisent le théorème. Je les garde car l'idée est nouvelle pour le joueur ; la même modification les réserverait à la fiche.

## Mesures (release)

Aucun retrait faux.

| Fichier | États sans singleton | Tresses : sorties / grilles qui s'en servent | Trio | Égalité |
|---|---|---|---|---|
| `g10k.txt`, 1 000 | 4 907 | 1 876 / **9** | 4 734 / **8** | 1 717 / 0 |
| `hard100.txt`, 50 | 2 365 | 258 / **12** | 1 008 / **27** | 176 / 0 |

| | Moyenne | Pire |
|---|---|---|
| `braidAnalysis` | 0,2 à 0,5 ms | 4,0 ms |
| `alignedTriple` | 1,1 à 3,8 ms | 16,4 ms |
| `setEquivalence` | 0,2 ms | 14,6 ms |

Un essai précoce, Mac très chargé, a donné 34 ms au pire pour le trio.

## Tests

- 1 807 états sans singleton (643 de grilles extrêmes) et 903 états brouillés (candidats faux ajoutés ou retirés). Sorties relues : tresses 1 463, égalité 1 357, trio 2 263.
- Chaque phrase et chaque image est relue par un vérificateur à part ; pour le trio, il refait tous les couples.
- Presque-motifs : 158 tresses, 671 anneaux et 1 005 trios cassés par un candidat ajouté, jamais annoncés.
- **Fautes volontaires : 22.** 20 refusées, dont une par un plantage. 2 passent : le filtre du trio répète la règle « trois chiffres différents » (refusée quand on l'enlève aux deux endroits), et la limite de 6 raisons est contrôlée deux fois. Elles ont été essayées avant les dernières retouches de phrases, d'images et d'ordre des anneaux.

## Graines et générateur

14 graines par technique. Voisines : 95 s par technique.

| | Usage des graines | Variantes gardées | Voisines nécessaires ou utilisées | Voisines présentes | Statut |
|---|---|---|---|---|---|
| `braidAnalysis` | 6 nécessaires, 7 utilisées, 1 présente | 176 / 210, dont 158 servent | 93 | 4 627 | `NOUVELLES` |
| `alignedTriple` | 11 nécessaires, 2 utilisées, 1 présente | 180 / 210, dont 165 servent | 72 | 3 781 | `NOUVELLES` |
| `setEquivalence` | 14 présentes | 210 / 210, aucune ne sert | 0 | 8 664 | `NOUVELLES` en présence seulement |

La première graine de chaque fichier est celle de l'exemple. Celle de l'égalité est une grille au hasard dont on a permuté lignes et colonnes, pour tomber sur l'anneau de Phistomefel. Pour cette technique, l'exercice doit donner l'état avec ses candidats, comme pour `krakenJellyfish`.

## Portage Kotlin

- Aucun `Set` ni dictionnaire parcouru ; `known` ne sert qu'à éviter les doublons.
- À coût égal, le premier trouvé gagne : garder l'ordre des boucles.
- `row(t, b)` : pour t ≥ 3, `(t - b) % 3` ne devient jamais négatif.

## Non vérifié

- App iOS non compilée avec ces cas, images non vues à l'écran, traductions et Android non faits.
- `http://forum.enjoysudoku.com/list-of-acronyms-t37137.html` : cité d'après le chapitre H3, non relu.

## Rejouer

```sh
swift test -c release -Xswiftc -enable-testing --filter 'GlobalTests|CoachTests'
```

Outils non livrés, dans `coach-lots/Global/` : `probe`, `fautes.py`, `graines.py`.

## Résolutions du corpus qui changent

```
..............1.23..2...415..1..45...6..7....8..9.......4..31...9..4..6.7..8.....
..5.6....67.5..8..89.......4......3...86..7.......2..1..97..5......3..2......1..4
.6....4..5...47...9..3....1.1...8.9.....546..3.....18.2.........3..2..4.65.8..2.7
987......65.9.......4...7..7..6..9......8..3......2..1..54..6......3...8.....1.2.
1....7.9..3..2...8..96..5....53..9...1..8...26....4...3......1..4......7..7...3..
1.......2.9.4...5...6...7...5.9.3.......7.......85..4.7.....6...3...9.8...2.....1
1.9.32..5............1.86..9..8.......5..9.72....41.3..349.....2.8.....47...8...3
001000070390000800800100900009300700000042060200000004003700600000010050050006007
007000098600900700500000600000030040029001000006500007000004010000020003008700900
..7..5..3.1..9.....5.8.3.2..73..6..........49..492......8.............51...3...97
..4.52...6.....4...5.8....7.....8..9....7.6.4.3.91.7.83..4......827.1...1...8....
.4.816.....2..4.9..7...3.........3....7..5..9..46...1....5....7.5...1832..1.3....
573..9..6...4....5.29......7...3.....3.6...19.....48...9..............68..61...34
....5..3.75.......1.....8...43.17......8..69.58....3......81.5.........86...9....
...893.5..3.4....96........1.......2.....853.3..2.5.4......4.2.7.6.1.4....2.....5
.4...89.6..86.7.......438....7....4.6..8...7..5..9....8.64.....59......3..4.....1
98.76.5..7.4.5.68......4...8...7.9...3.....2....1.....5.........965..8...78.9..5.
```

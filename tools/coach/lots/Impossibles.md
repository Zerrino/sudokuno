# Lot Impossibles (L9) : note de passation

**Statut : fini côté moteur.** 31/12/2026. Chapitres 0.3, C1, C2. Reste au superviseur : fichiers partagés, corpus, traductions, Kotlin.

| Valeur brute | Nom proposé | Place dans `stages` | Niveau |
|---|---|---|---|
| `threeDigitPattern` | Motif impossible à trois chiffres | après `tridagon` | légende |
| `fourDigitPattern` | Motif impossible à quatre chiffres | après `multiSector` | légende |

Famille `exotic`. Aucune ne dépend de `uniqueness` (testé avec `uniqueness: false`).

## Intégrer

1. `python3 tools/coach/lots/Impossibles/integre.py .` depuis la racine : `Tactic.swift`, `CoachSolver.swift`, les deux fichiers Swift à leur place. Il retire `private` à `guardianBeats` (Boucles.swift) si ce n'est pas déjà fait. Il s'arrête, sans rien écrire, si un repère a bougé.
2. `python3 tools/coach/fiches.py` (fiches, graines et exemples sont déjà déposés).
3. `CoachText.swift` :

```swift
        case .threeDigitPattern: L("Motif impossible à trois chiffres")
        case .fourDigitPattern: L("Motif impossible à quatre chiffres")
```

4. `coach-corpus.txt` : ajouter, puis réenregistrer.

```
.4...89.6..86.7.......438....7....4.6..8...7..5..9....8.64.....59......3..4.....1
98.76.5..7.4.5.68......4...8...7.9...3.....2....1.....5.........965..8...78.9..5.
```

Suite entière verte dans une copie de 5506da3, puis de c549a92 (178 tests). Sur l'arbre de travail de 22 h, avec Poissons, les repères sont bons ; rien n'y a été compilé.

**Résolutions du corpus qui changent : une sur 94.** `........1.....2.3...4.15.......346...47..8.1.6.31.78...78...1.63...8..744.67.138.` : 92 → 78 coups.

## Le motif

T : trois ou quatre chiffres. Des cases vides sans autre candidat que T, plus une ou deux cases gardiennes. Conditions :

- impossible à remplir avec T, d'après les règles et les candidats actuels ;
- minimal : sans l'une quelconque de ses cases, il se remplit ;
- huit cases au moins, et tous les chiffres de T y servent ;
- pas inclus dans un tridagone présent ;
- une preuve en trois essais et moins de 25 temps.

Conclusions : `guardianResult`, telle quelle. Le type 4 suppose qu'un remplissage par T seul est exclu : c'est la définition du motif.

**Recherche exacte, sans catalogue.** On remplit les cases retenues, puis autant d'autres que possible. Un motif impossible a forcément une case hors de ce remplissage : on n'essaie que celles-là. Un test compare avec l'essai de toutes les cases et de toutes les paires utiles.

**Preuve affichée**, un chiffre et une image par temps :

- la case n'a plus qu'un chiffre ;
- le motif a k cases dans une zone, et un chiffre n'y a plus qu'une place ;
- des chiffres possibles dans exactement les mêmes cases sont interchangeables : on en choisit un ;
- sinon, un essai par chiffre restant.

Le test `replay` refait la preuve à partir des seules phrases et images. « Au moins un gardien », jamais « exactement un ».

## La liste publiée, recalculée

`outils/liste6.c` énumère tous les motifs à trois chiffres sur deux bandes ; `outils/verif.py` les revérifie autrement (impossibles, minimaux, tous différents). `outils/motifs-6-blocs.txt` : 635 lignes, dont deux motifs triviaux (quatre cases d'une colonne).

| Cases | 10 | 12 | 13 | 14 | 15 | 16 | Total |
|---|---|---|---|---|---|---|---|
| Ici | 33 | 38 | 290 | 159 | 102 | 11 | **633** |
| eleven, 10/05/2022 | 31 | 38 | 290 | 159 | 102 | 10 | 630 |

Son message annonce 680, mais son détail fait 630. Je n'ai pas comparé motif par motif : ses fichiers n'ont pas été téléchargés.

Essais nécessaires quand tous les chiffres sont possibles partout : un seul pour 417 motifs, deux pour 214, trois pour 2. **Un seul est trop long à suivre** (16 cases). Broken Windmill, sur neuf blocs, l'est aussi : on ne le montre pas.

Motifs du chapitre C1 : impossibles et minimaux, sauf l'anneau de Fryer (pas minimal) et la « sausage roll » (elle se remplit).

## Bornes et ce qu'elles font perdre

Sur 45 grilles choisies parce que ces motifs y servent (65 coups au départ) :

| Borne levée | Coups | Temps |
|---|---|---|
| trois cases gardiennes au lieu de deux | + 5 | doublé |
| cinq essais au lieu de trois | 0 | plus d'une seconde au pire |
| preuve de 60 temps au lieu de 25 | + 1 | inchangé |
| cinq cases au lieu de huit | 0 | inchangé |
| tridagones admis | 0 | inchangé |

## Mesures (release, machine partagée)

| | `threeDigitPattern` | `fourDigitPattern` |
|---|---|---|
| Série de sûreté : 13 686 états, dont 1 850 de grilles dures | 1 136 sorties | 6 238 sorties |
| Retraits faux, preuves fausses | 0 | 0 |
| Au point de blocage, 1 000 grilles au hasard | 0 grille | 2 grilles |
| Au point de blocage, 271 extrêmes | 0 grille | 0 grille |
| Temps moyen | 6 à 10 ms | 13 à 21 ms |
| Pire temps | 23 ms | 41 ms |

« Au point de blocage » : juste après `tridagon`, avant `skLoop`, Exocets et `multiSector`. Les temps au-dessus de 25 ms sont repris jusqu'à trois fois, et le meilleur est gardé.

**Effet, avant → après :**

| | `forcingChain` | `forcingNet` | Autres |
|---|---|---|---|
| hard100, 100 grilles, sur 188f342 | 884 → 884 | 143 → 143 | 5 coups de `fourDigitPattern`, 5 chaînes forcées de moins |
| hard100, 50 grilles, sur 5506da3 | 444 → 444 | 57 → 57 | 3 coups de `fourDigitPattern`, 3 chaînes forcées de moins |
| 3 grilles à tridagone, sur 5506da3 | 20 → 16 | 5 → 5 | `cellForcingChain` et `unitForcingChain` : 7 → 0 |

**Utiles surtout sur les grilles à tridagone.** Ailleurs, c'est très rare.

## Exemples publiés

- Patto Patto (shye, solution de marek stefanik) : les dix mêmes cases, les trois mêmes retraits.
- Six des sept dessins du fil « Chromatic Patterns », et le motif à quatre chiffres de mith (13 cases) : trouvés avec un gardien ajouté.
- « Incompatible quads » de SpAce : sa conclusion part de deux gardiens et passe par une chaîne ; le lot ne la rend pas. Avec un seul gardien, les huit mêmes cases sont trouvées.

**Graine mal attribuée** dans `graines-sources.txt` : `000700004008001200…` vient de « Puzzle 25 » de P.O., pas de Patto Patto. Ce motif n'y sort pas. La vraie grille est la deuxième.

## Fautes volontaires

17 fautes, série réduite, témoin vert. 16 refusées. Une a survécu : elle ôtait une branche qui ne peut jamais servir. La branche est retirée du code. La faute 13, à cheval sur la mise en veille, a été rejouée.

## Graines et générateur

| | Graines | nécessaires | familles | Neuves autour des graines, 510 s | Statut |
|---|---|---|---|---|---|
| `threeDigitPattern` | 14 | 11 | 4 | 1 702 | NOUVELLES |
| `fourDigitPattern` | 14 | 12 | 6 | 1 359 | NOUVELLES |

- Les grilles neuves ont été trouvées sur 188f342. Un échantillon revu sur 5506da3 reste « nécessaire » 207 fois sur 213, et 127 sur 170. Les autres sont « présentes » : `digitTemplates` passe avant.
- « Familles » : graines qui partagent moins de la moitié de leurs indices. Aucune n'est la transformée d'une autre, mais les grilles neuves restent des cousines des graines.
- Le tirage au hasard n'est pas utile ici. Mode « variantes » (`GridTransform`) : non mesuré.

## Portage Kotlin

- `CellSet` et `InlineArray<4, CellSet>` : copier l'état à chaque essai (valeur, pas référence). `PatternFiller` : une pile de 82 × 81 entiers.
- Ordre fixe : trios ou quatuors croissants, cases croissantes. À longueur égale, la première preuve trouvée gagne. `Set<Int>` ne sert qu'à marquer : il est trié avant lecture.

## Doutes

- Un oddagone de neuf cases, que `bivalueOddagon` ne cherche pas, peut sortir comme motif à trois chiffres si une case voisine porte le troisième. Le retrait est juste ; un nom plus précis existerait.
- Demandé seul, un tridagone qui n'aurait qu'une conclusion de type 3 ou 4 n'est rendu par personne : `tridagon` ne connaît que deux conclusions, et je n'ai pas le droit de le renommer. Perte mesurée ci-dessus : 0.
- Une preuve à trois essais peut compter une trentaine d'images.

## Rejouer

```sh
swift test -c release -Xswiftc -enable-testing --filter ImpossiblesTests   # 8 tests, 3 à 5 min
cc -O2 -o liste6 tools/coach/lots/Impossibles/outils/liste6.c && ./liste6 3 motifs.txt   # 5 s
python3 tools/coach/lots/Impossibles/outils/verif.py motifs.txt
```

## Non vérifié

App iOS non compilée avec ces cas, rendu des images, traductions, Android. Phrases à traduire : tous les `Say` de `Impossibles.swift` et les deux fiches. Liste complète à trois bandes, ou à quatre chiffres : non calculée.

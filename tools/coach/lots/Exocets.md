# Lot Exocets (L10) : note de passation

> **Après intégration (31/12/2026).** `exocet` est complet (`exocets(.exocet)`) et passe en premier. hard100 : 0 erreur,
> `forcingChain` 884, `forcingNet` 143, `exocet` 148, `alignedExocet` 2, et **0** pour une cible, Senior et double.
> À faire avant le générateur : recalculer les usages `necessaire` des graines (mesurés avec l'ancien `exocet`), et décider
> si `doubleExocet` doit passer avant `exocet`, sinon le joueur ne le verra presque jamais dans une explication.

**Statut : fini côté moteur.** 31/12/2026. Chapitres D0 à D5. Reste au superviseur : fichiers partagés, exemples, corpus, traductions, Kotlin. `CoachBoard.exocet()` n'est pas modifié.

## Techniques

| Valeur brute | Nom proposé | Ce que le joueur voit |
|---|---|---|
| `alignedExocet` | Exocet à cibles alignées | les deux cibles sur la même rangée, ou dans la même file (donc le même bloc) |
| `singleTargetExocet` | Exocet à une cible | une cible, et un seul chiffre qui peut s'en passer : il est juste |
| `seniorExocet` | Exocet Senior | une cible (ou les deux) hors des trois blocs |
| `doubleExocet` | Double Exocet | deux bases, quatre cibles, quatre chiffres tous justes |

**Deux n'en font qu'une pour le joueur : `exocet` et `alignedExocet`.** Même preuve, mêmes vérifications, seule la place des cibles change. Je conseille à terme une seule technique « Exocet » (voir « Proposition »). Les trois autres sont distinctes. L'Exocet à une cible et le Senior se recouvrent quand un seul chiffre tient trois fois hors des blocs : ce cas va toujours à `singleTargetExocet`, plus simple ; le Senior commence à deux.

## Lignes à recopier

`Tactic.swift` : `case … tridagon, skLoop, exocet, multiSector` devient

```swift
    case frankenSwordfish, mutantFish, tridagon, skLoop, exocet
    case alignedExocet, singleTargetExocet, seniorExocet, doubleExocet, multiSector
```

`family` : ajouter les quatre à `.exotic`. `level` : rien à faire (`.legende`). Pas d'unicité.

`CoachSolver.swift`, juste après l'étape `exocet` :

```swift
        Stage(tactics: [.alignedExocet, .singleTargetExocet, .seniorExocet, .doubleExocet]) { b, only in b.exocets(only) },
```

`CoachText.swift` : les quatre noms ci-dessus.

`lots/Exocets/Exocets.swift` va dans `Coach/Patterns/`, `ExocetsTests.swift` dans `Tests/SudokuKitTests/Patterns/` (il appelle `CoachTests.check` et `checkPictures`).

Exemples : `COACH_EXAMPLES=1`, puis `fiches.py`. Essayé dans la copie : les quatre sont trouvés.

Corpus : quatre lignes existantes changent. Ajouter celles-ci, puis réenregistrer. Essayé dans la copie, sur le HEAD 0244b37 : 109 tests verts.

```
000000000000493027900007400053700000100030006000009780007300002490586000000000000
001000070390000800800100900009300700000042060200000004003700600000010050050006007
007000098600900700500000600000030040029001000006500007000004010000020003008700900
090000030200000000003010907006000000000060370000108006008030001007080003000400050
```

## Conditions exactes et preuve

La preuve complète est en tête d'`Exocets.swift`. Mots : L = ligne de la base, b = son bloc, D = ses candidats, S = les 18 cases des trois files hors de la bande.

- **Base** : deux cases vides de L et b, 3 ou 4 candidats en tout. **Trois files** : la troisième de b, et une par bloc voisin.
- **Cibles proches** : TOUTES les cases de ces files dans les blocs voisins, hors L, qui peuvent avoir un chiffre de D (candidat ou posé). Elles doivent être vides. Les autres sont les compagnes.
- **Condition C** pour d : dans S sans les cibles, on ne peut pas placer d une fois par file sur trois rangées différentes. Testé par la condition de Hall, comparée à une énumération dans les tests.
- **Alignées** : deux cibles proches, non diagonales, C pour tout D.
- **Une cible** : une cible proche, C fausse pour un seul chiffre w.
- **Senior** : zéro ou une cible proche, C fausse pour deux chiffres ou plus ; cibles ajoutées dans S, candidates pour tous ces chiffres ; C vraie ensuite pour tout D.
- **Double** : deux Exocets à deux cibles proches (diagonales comprises), mêmes files, autres ligne et bloc de base, quatre chiffres en tout, cibles toutes différentes, chaque cible du premier voit les deux cases de la seconde base.

| Retrait | Prouvé par |
|---|---|
| Cible : chiffre hors de la base | les cibles contiennent exactement les chiffres de la base |
| Cible unique : le chiffre w | la cible prend l'autre chiffre |
| Cible : chiffre qui n'a plus deux autres places | il lui faut une place par file |
| Cible proche : chiffre absent du miroir | il doit aller dans le bloc voisin ; L, la rangée de la cible et la case suivie lui sont fermées |
| Cible, base : chiffre d'aucun couple possible | tous les cas sont essayés |
| Miroir : une seule des deux cases peut suivre la cible | elle a le même chiffre qu'elle |
| Miroir : autre chiffre enfermé dans les deux cases | une case a l'un, la seconde a l'autre |
| Hors motif : voit toutes les cases de base du chiffre | seulement si le chiffre est dans tous les cas (toujours vrai dans un double) |
| Hors motif : voit toutes ses cibles | idem |
| Hors motif : ferme une de ses trois places | idem ; c'est la règle des « lignes de couverture » |

**Compagnes : aucun retrait.** Elles n'ont par définition aucun chiffre de la base.

**Correction au chapitre D2** : le miroir est prouvé aussi pour la cible proche d'un Senior. La case suivie du bloc voisin est alors une compagne, qui n'a pas le chiffre. Il n'y en a pas pour une cible de S.

## Contrôle

Chaque lecture de chaque forme, pas seulement la première, est comparée à la solution ; le lemme lui-même (cibles = base) aussi.

| Lot d'essai | Grilles | États | Retraits faux |
|---|---|---|---|
| hard.txt, une sur 8 | 6 096 | 8 996 | 0 |
| hard.txt, une sur 9 (code final) | 5 418 | 8 036 | 0 |
| hard.txt, une sur 487, tous les états sans singleton jusqu'à la fin | 101 | 5 155 | 0 |
| g10k.txt, une sur 2, tous les états sans singleton | 5 000 | 26 713 | 0 |
| états artificiels, solution toujours candidate | – | 77 098 | 0 |

Candidats retirés, par type : **grilles réelles / états artificiels**.

| Type | alignées, même rangée | alignées, même file | une cible | Senior | double |
|---|---|---|---|---|---|
| cible, hors base | 135 / 27 719 | 77 / 26 287 | 208 / 61 881 | 500 / 156 093 | 7 814 / 3 786 |
| cible, chiffre w | – | – | 61 / 10 933 | – | – |
| cible, places | 2 / 12 554 | **0** / 7 274 | 20 / 11 838 | 167 / 39 878 | 401 / 2 010 |
| cible, miroir | **0** / 1 279 | 4 / 5 445 | 3 / 2 467 | 5 / 696 | 3 234 / 158 |
| cible, couples | **0** / 500 | 3 / 2 672 | 9 / 1 061 | 90 / 23 858 | 67 / 682 |
| base, chiffre sans cible | **0** / 26 485 | 5 / 27 149 | 139 / 153 789 | 125 / 173 473 | 93 / 2 766 |
| base, couples | 1 / 6 986 | 8 / 6 573 | 102 / 37 651 | 108 / 41 782 | 108 / 605 |
| miroir, même chiffre | 2 / 19 151 | 5 / 19 199 | 64 / 46 327 | 37 / 4 913 | 4 575 / 3 077 |
| miroir, chiffre enfermé | **0** / 3 943 | **0** / 3 862 | 33 / 8 470 | **0** / 1 051 | 5 592 / 776 |
| hors motif, base | 9 / 84 560 | 43 / 86 475 | 998 / 429 500 | 722 / 485 883 | 23 402 / 9 077 |
| hors motif, cibles | 1 / 32 796 | 3 / 30 139 | 36 / 73 400 | 449 / 257 734 | 13 134 / 2 554 |
| hors motif, places | **0** / 39 425 | 1 / 40 634 | 468 / 199 274 | 228 / 165 459 | 49 610 / 7 840 |

**0 en gras = jamais sorti sur les grilles réelles de ce contrôle**, seulement sur les états artificiels. Aucun type n'est resté sans essai. Une lecture est comptée autant de fois qu'elle revient d'un état à l'autre.

Autres contrôles : la forme diagonale du nouveau code redonne exactement les retraits d'`exocet()` sur 1 200 états (862 sorties, 0 écart). Exemples publiés retrouvés : double de SudokuWiki n° 165, une cible (Compendium, pièce 12), Senior de blue (pièce 14). Aucun exemple publié à cibles alignées n'a été trouvé : graines du banc seulement.

Temps, Mac chargé : moyenne 0,2 à 0,3 ms par technique ; pire habituel 10 à 45 ms, une pointe isolée à 134 ms (charge machine).

## Fautes volontaires

26 fautes dans la recherche, une à la fois : 23 refusées par les tests, 3 survivent et ne rendent aucun retrait faux.

- `columnUnits` égales entre les deux Exocets : condition de présentation. La preuve n'en a pas besoin, mais les phrases parlent des mêmes trois zones.
- w laissé possible dans la cible unique : déjà exclu par « deux chiffres différents ».
- cible ajoutée à sa file au lieu de la remplacer : équivalent, puisque S seul ne contient pas de placement complet.

Cinq survivantes de la première série ont donné de nouveaux tests. La plus importante : oublier que les cibles doivent voir l'autre base. 1 220 grilles extrêmes ne le montraient pas ; un état construit exprès fait alors retirer un 8 juste. Il est dans les tests (`sharedTargetIsNotADouble`). La série complète a tourné avant le passage au nouveau style d'explication (règles inchangées). Rejouées ensuite : cinq fautes après ce passage, une seule sur le code final.

## Utilité

hard100.txt, résolution complète, mesurée sur b737886. « + diagonale » : voir « Proposition ».

| | sans le lot | avec | avec + diagonale |
|---|---|---|---|
| coups `forcingChain` | 1 188 | 1 107 | 884 |
| coups `forcingNet` | 256 | 241 | 143 |

Le double sert dans 14 grilles sur 100 : dans ces 14, plus aucune preuve par l'absurde ni chaîne forcée n'est nécessaire. Une cible : 1 grille. Alignées : 1. Senior : 0. Sur 1 000 grilles au hasard : 0 grille pour les quatre. Un coup de plus ne raccourcit pas toujours la suite : une grille passe de 11 à 22 `forcingChain`.

## Proposition : compléter `exocet()`

L'Exocet actuel ne cherche ni les miroirs (cases à côté de la cible) ni les retraits hors du motif. Ils sont prouvés ici et déjà codés : `exocets(.exocet)` les donne, avec ses phrases. Aucune erreur sur les mêmes états. C'est le changement le plus rentable du lot (dernière colonne ci-dessus) : 742 états extrêmes sur 1 200 en profitent. Non fait : la consigne interdit de toucher `exocet()`. Pour fondre aussi les cibles alignées, mettre `[.diagonal, .aligned, .stacked]` dans le cas `.exocet` et retirer `alignedExocet` avant toute publication.

## Graines et générateur

Usages recalculés sur les fichiers déposés. Variantes : 20 transformations par graine. « Nouvelles » : un ou deux indices déplacés, solution unique et technique présente ; arrêt à 60.

| Technique | Graines | dont nécessaires | Variantes gardées | Nouvelles | Statut |
|---|---|---|---|---|---|
| `alignedExocet` | 25 | 14 | 127 / 140 | 60 en 18 s, dont 49 nécessaires | NOUVELLES |
| `singleTargetExocet` | 20 | 12 | 120 / 120 | 60 en 29 s, dont 12 | NOUVELLES |
| `seniorExocet` | 16 | 9 | 80 / 80 | 60 en 24 s, dont 48 | NOUVELLES |
| `doubleExocet` | 18 | 18 | 100 / 100 | 60 en 29 s, dont 36 | NOUVELLES |

Les graines d'une technique ont des signatures différentes : aucune n'est la variante d'une autre. Limite : les Senior « nécessaires » descendent tous d'une seule grille (celle de blue), par déplacement d'indices.

## Écarté

- **JE+** (deux cases pour une cible, avec un chiffre hors de D enfermé) : prouvé. L'une des deux cases prend le chiffre enfermé, elles n'ont donc qu'un chiffre de D, et le lemme vaut avec deux paires. Essayé : 10 états utiles sur 2 886 extrêmes, dont 5 sans autre Exocet ; 1 sur 1 913 au hasard ; 0 erreur. Non codé : gain faible, et une notion de plus à expliquer. À reprendre si l'on veut tout.
- **Compagnes tolérées** (elles comptent dans la condition C) : prouvé par le même lemme. 0 état extrême, 16 au hasard, 0 erreur. Non codé.
- **Deux chiffres libres et une seule cible** : on sait seulement qu'un des deux au moins est juste. Rien à retirer.
- **Doubles qui partagent une cible** (JE3) : la règle du double y est fausse (contre-exemple ci-dessus).
- **Membre enfermé, paires incompatibles, presque Exocet, Weak Exocet, formes Franken, SK + JE** : ni prouvés ni codés ici.

## Portage Kotlin

- Masques de lignes sur 9 bits (`UInt16` ici, `Int` en Kotlin) ; un bit par ligne, trois masques par chiffre.
- Ordre fixe : `turned`, bande, ligne, bloc, case sautée, files, puis cibles croissantes. `Set` ne sert qu'à tester une présence, jamais à parcourir.
- `exocetHits` donne chaque retrait à la première règle qui l'exclut : garder l'ordre des règles, il décide des phrases.
- Une phrase ne cite que ce que son temps montre (`fresh`).

## Rejouer

Tests : `swift test -c release -Xswiftc -enable-testing --filter ExocetsTests` (13 tests).

Banc, dans `~/.hermes/cache/scratch/coach-lots/Exocets` (dossier effacé après 24 h sans usage) : `sh build.sh`, puis

```
./exo audit hard.txt 9 4      # contrôle par type
./exo fine g10k.txt 2 1       # tous les états sans singleton
./exo synth 60 9 ; ./exo double 60 9 ; ./exo piege 60 9   # états artificiels
./exo solve hard100.txt 4 0 v # avant / après, par quart (0 à 3)
./exo witness hard.txt 60     # contre exocet()
python3 mutants.py 0 27 ; sh verifie-graines.sh
```

## Non vérifié

Rendu dans l'app, traductions, Android. hard100 n'a pas été remesuré depuis l'arrivée du lot Rectangles.

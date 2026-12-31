# Lot Fleur (L15) : note de passation

**Statut : fini côté moteur.** 01/01/2027. Chapitres G3 et G6. Reste au superviseur : fichiers partagés, corpus, traductions, Kotlin.

| Valeur brute | Nom proposé | Ce que le joueur voit | Place | Niveau |
|---|---|---|---|---|
| `blossomLoop` | Boucle à fleur | trois ou quatre branches partent d'une case (ou d'un chiffre dans une zone) et se referment sur une autre | **jamais dans une résolution** ; fiche et exercices, comme `krakenJellyfish` | légende |

Aucune variante de Death Blossom n'est ajoutée : voir « Tri du chapitre G6 ». La technique ne dépend pas de `uniqueness`.

## Intégrer

Écrit sur 211374a. Essayé sur une copie neuve de **36d46d3** : suite entière verte en release, 197 tests.

1. `python3 tools/coach/lots/Fleur/integre.py .` depuis la racine. Il modifie `Tactic.swift` et `CoachSolver.swift`, puis place les deux fichiers du lot. Il vérifie ses repères avant d'écrire.
2. `python3 tools/coach/fiches.py` : graines, fiche et exemple sont déjà déposés.
3. `CoachText.swift` : `case .blossomLoop: L("Boucle à fleur")`
4. Réenregistrer `coach-corpus.txt`. **Aucune grille à ajouter, aucune résolution ne change** (100 grilles). 75 empreintes « techniques isolées » changent, puisque la technique s'y ajoute.

## Énoncé et preuve

L'énoncé et la preuve complète sont en tête de `Fleur.swift`. En bref :

- **Départs** a1 … ak : tous les candidats d'une case, ou toutes les places d'un chiffre dans une zone. Au moins un est vrai.
- **Branches** : de chaque ai, une chaîne (lien faible, fort, …, fort) mène à une arrivée bi.
- **Arrivées** : deux à deux incompatibles, dans une même case ou une même zone.
- **Preuve** : un aj est vrai, donc bj aussi, donc les autres arrivées sont fausses. La branche j se lit à l'endroit, les autres à l'envers. Dans tous les cas, chaque lien de chaque branche a exactement un bout vrai.

| Ce qui permet le retrait | Ce qu'on retire |
|---|---|
| lien faible, même chiffre (`zone`) | ce chiffre dans toute case qui voit les deux bouts |
| lien faible dans une case (`cell`) | les autres candidats de la case |
| groupe presque verrouillé traversé (`set`) | chacun de ses autres chiffres, dans les cases qui en voient toutes les places du groupe |
| lien fort entre deux paquets qui se croisent (`crossing`) | le chiffre dans la case commune |
| arrivées dans une zone (`endZone`) | le chiffre dans toute case qui voit toutes les arrivées |
| arrivées dans une case (`endCell`) | les autres candidats de la case |

**Rien d'autre n'est retiré.** Si deux arrivées sont la même, ou peuvent être vraies ensemble, les liens ne valent plus dans les deux sens : le motif est refusé.

**Aucune puissance en plus, démontré.** Chaque retrait a une chaîne forcée depuis les mêmes départs. La boucle réunit en une image des retraits que `cellForcingChain` et `unitForcingChain` donnent un par un.

## Bornes et pertes

- 3 ou 4 branches, 6 liens par branche, 14 liens en tout.
- Une seule branche est essayée par couple départ-arrivée, la plus courte. Une boucle qui ne servirait qu'avec une autre branche est manquée. Perte non mesurée.
- Les boucles à un seul chiffre sont refusées : `digitTemplates` couvre déjà tout ce qu'un chiffre seul permet.

## Mesures (release, temps processeur, machine partagée)

| Fichier | États sans singleton | Sorties | Retraits faux | Temps moyen | Pire |
|---|---|---|---|---|---|
| `g10k.txt`, 1 000 grilles | 4 912 | 3 639 | 0 | 2,1 à 3,6 ms | 10,5 ms |
| `hard100.txt`, 30 grilles | 1 276 | 351 | 0 | 3,4 à 4,8 ms | 11,9 ms |

Elle est présente dans 554 des 1 000 grilles au hasard, et utilisée dans 0, par construction.

**Contrôle massif.** TOUTES les boucles d'au plus 10 liens, sur 3 732 états : 67 609 boucles, 528 698 liens. Chaque lien a exactement un bout vrai dans la solution. Aucun retrait faux :

| `zone` | `set` | `endZone` | `endCell` | `cell` | `crossing` |
|---|---|---|---|---|---|
| 194 787 | 196 468 | 19 642 | 7 652 | 6 079 | 426 |

## Longueur de l'explication

Comparée à l'explication la plus courte qui donne au moins un des mêmes retraits (chaîne, chaîne forcée ou contradiction, longueur calculée sur le même graphe) :

| | Boucle à fleur | Rivale | Boucle plus courte |
|---|---|---|---|
| 1 000 grilles au hasard | 14,6 temps | 4,9 | **0 fois sur 3 639** |
| 30 grilles extrêmes | 14,9 temps | 6,1 | **0 fois sur 351** |

Son seul avantage : elle est plus courte que toutes les rivales mises bout à bout dans 2 127 cas sur 3 639 (hasard) et 138 sur 351 (extrêmes). **D'où ma proposition : fiche et exercices seulement.**

## Pourquoi Death Blossom ne sert presque jamais

| | États | Présente | Étape `forcing` atteinte | Présente à cette étape | Choisie |
|---|---|---|---|---|---|
| Hasard | 4 912 | 4 592 | 10 | 0 | 0 |
| Extrêmes | 1 276 | 516 | 454 | 5 | 2 |

1. **Sa place.** Elle est dans la dernière étape. Quand elle existe, une technique plus simple a presque toujours déjà conclu (candidats verrouillés le plus souvent).
2. **Son coût.** Elle demande trois liens par candidat de la tige. Une explication plus courte donne son retrait dans 4 582 cas sur 4 592 (hasard) et 504 sur 516 (extrêmes).

**La boucle à fleur aurait le même sort** : placée au même endroit, elle n'existe que dans 1 des 454 états difficiles et 1 des 10 au hasard, et elle n'y est jamais la plus courte. Remonter l'une ou l'autre dans l'ordre allongerait les explications.

## Tri du chapitre G6

| Idée | Verdict | Mesure ou raison |
|---|---|---|
| Fleur partant d'une zone (« Region Death Blossom ») | déjà trouvée, `unitForcingChain` | 4 coups sur 464 au dernier recours ont cette forme |
| Fleur dont un pétale contient un groupe de cases | déjà trouvée, `cellForcingChain` | 3 coups sur 464 |
| Lien « ensemble caché presque verrouillé » (AHS) | déjà dans le graphe | 7 663 922 liens essayés, 39 484 absents ou plus longs : 37 418 parce qu'un ensemble nu, plus simple, existe déjà ; 2 066 demandent un groupe de 6 cases ou plus, au-delà de la borne du moteur |
| Lien « rectangle évitable » dans une chaîne | vrai, pas codé | aide dans 20 états sur 6 188, jamais là où le Coach en est aux chaînes |
| Multi-Colors, Double Implication, Digit/Nishio Forcing | déjà couverts | voir le chapitre G6 ; pas remesuré |
| xyt, nrc, whips, Tabling, Bowman, TDP | trop longs, ou méthodes d'essai | voir G5 et G6 |

Rien de démontré n'est à la fois utile et absent. Aucune valeur brute de plus.

## Tests

- **Exemples publiés** (Sudoku Studio, images 0367, 0494 et 0497, recopiées à la main) : pour chacun, tous les retraits annoncés sortent d'une seule boucle, 6, 5 et 5.
- **2 521 états** sans singleton, dont 630 de grilles extrêmes, 1 584 sorties. Chaque condition, lien, raison, phrase et image est relu avec des listes ordinaires.
- **Presque-motifs** : 564 boucles cassées par un candidat ajouté (départ oublié, troisième place, chiffre de trop…). La boucle cassée n'est jamais rendue.
- **Plus courte** : comparée à la liste de toutes les boucles, et sur 21 états à une recherche sans élagage.
- **Chaîne forcée** depuis les mêmes départs : retrouvée pour 269 retraits. Les retraits qui sont eux-mêmes un départ sont laissés de côté.

**Fautes volontaires : 20, toutes refusées.** Quatre avaient d'abord survécu (raison sur le mauvais lien, sortie dans une résolution, élagage faux, bouts échangés dans la phrase) : tests ajoutés, puis refusées.

Durée : 383 s dans la suite entière lancée en parallèle, machine partagée. Pour l'alléger, baisser `random: 700`.

## Graines et générateur

16 graines, toutes `presente`. La première est celle de l'exemple (une case, trois branches, 8 retraits, 15 temps). Chaque mode a eu 95 s au plus.

| Variantes gardées | Grilles voisines | Statut |
|---|---|---|
| 210 sur 240 | 1 873 | `NOUVELLES`, en présence seulement |

Le générateur garantit que le motif existe à un état donné, jamais qu'il est nécessaire. L'exercice doit donc donner l'état avec ses candidats.

## Portage Kotlin

- Les `Set` ne servent qu'à tester une appartenance, jamais à parcourir.
- Ordre : cases à 3 ou 4 candidats, puis zones et chiffres (paquet entier avant cases seules), puis arrivées 0…323, puis nœuds dans l'ordre du graphe. À égalité de liens, la première trouvée gagne.
- `near` et `dist` sont sur 8 bits non signés : attention à `Byte` en Kotlin.
- `step.isRing` reste faux : le nom dit déjà « boucle ».

## Non vérifié

- App iOS non compilée avec ce cas, images non vues à l'écran, traductions et Android non faits.
- Temps jamais mesurés sur un Mac au repos.

## Rejouer

```sh
swift test -c release -Xswiftc -enable-testing --filter 'FleurTests|CoachTests'
```

Outils non livrés, dans `coach-lots/Fleur/` : `probe`, `fautes.py`, `graines.py`, `gen.sh`.

# Niveaux calculés avec le Coach : étude et proposition

01/01/2027, sur HEAD 434e6dd (moteur iOS identique à 317a176). Prototype : rien n'est branché dans l'app.
Le générateur, `Grader` et `Scoring` actuels ne changent pas.

## 1. La proposition

**Garder six niveaux, mieux calibrés, et afficher une note de 1,0 à 6,9.** Le chiffre avant la virgule est le niveau.

Pour le joueur :

> La technique la plus dure dont tu as besoin donne le niveau. Plus il y a de passages difficiles, plus la note monte
> dans ce niveau. Elle monte aussi quand il y a peu de chiffres trouvables en même temps.

| Niveau | Note | Ce qu'il faut savoir faire | Limite exacte dans `Tactic` |
|---|---|---|---|
| Facile | 1,x | chercher où va un chiffre, sans notes, grille ouverte | singletons cachés, effort < 15 |
| Moyen | 2,x | toujours sans notes, mais singletons nus ou grille serrée | singletons |
| Difficile | 3,x | intersections, paires, triplets | jusqu'à `almostLockedTriple` |
| Expert | 4,x | X-Wing, gratte-ciel, ailes, coloriage | jusqu'à `brokenWing` |
| Diabolique | 5,x | poissons à nageoire, ensembles, chaînes | jusqu'à `groupedAIC` |
| Légende | 6,x | au-delà | le reste |

Option écartée : des sous-niveaux à choisir (Difficile 1, 2, 3). Ils multiplieraient les lignes de l'accueil, les
statistiques et les classements par deux ou trois. La décimale donne la même information sans rien ajouter.

## 2. Calcul

`PuzzleProfile` déroule la grille, sans technique d'unicité :

- **Tour** : tous les chiffres trouvables avec le genre de singleton le plus simple présent, posés ensemble. Coût :
  1 + c / (chiffres trouvables à ce moment), avec c = 0 dans un bloc, 3,3 dans une ligne, 11 pour un singleton nu.
- **Passage** : plus aucun chiffre évident, jusqu'au suivant. Coût 9, 14, 20 ou 30 selon le palier (3, 4, 5, 6) de sa
  technique la plus dure, plus 1,5 par coup supplémentaire.

La somme est l'effort. `PuzzleRating` prend le palier de la technique la plus dure, puis place la grille dans ce palier par
une courbe croissante de l'effort. Conséquence : 3,9 peut demander plus de travail que 4,0, mais pas de technique plus dure.

Les valeurs 3,3, 11, 9 et 14 sont arrondies depuis une régression sur des temps humains (section 4). **20, 30, la limite de
15 et les courbes sont des choix**, pas des mesures.

Règles demandées :

- Dernier recours (section « Dernier recours » de `Tactic`) : signalé par `usesLastResort`, refusé dans la banque.
- Techniques réservées aux fiches : absentes de la recherche normale, vérifié par un test sur trois Légendes.
- Unicité : jamais utilisée par la note. Avec le réglage actif, 91 Diabolique sur 1 000 descendraient d'un palier : la
  banque refuse ces raccourcis à partir d'Expert.
- Chiffre que le Coach devrait révéler : pas de note. Aucun cas sur 7 541 grilles.

## 3. Mesures

1 000 grilles par niveau du générateur actuel, 1 000 minimales sans contrainte, les 8 Légendes. Coup par coup, sans unicité.

| | Facile | Moyen | Difficile | Expert | Diabolique | Libres |
|---|---|---|---|---|---|---|
| Chiffres donnés (médiane) | 38 | 32 | 28 | 28 | 28 | 28 |
| Coups hors singletons, médiane (max) | 0 (0) | 2 (10) | 4 (13) | 5 (18) | 12 (42) | 0 (33) |
| Singletons trouvables, moyenne par état | 13,0 | 5,6 | 5,3 | 5,0 | 4,5 | 5,9 |
| États à un seul singleton (médiane) | 0 | 2 | 3 | 3 | 5 | 0 |
| Temps d'explication (médiane) | 129 | 154 | 174 | 179 | 218 | 165 |
| Un seul passage difficile en tout | sans objet | 92 % | 60 % | 50 % | 14 % | |

Technique la plus dure, les plus fréquentes : Moyen `pointing` 701 ; Difficile `xWing` 573, `nakedTriple` 298 ;
Expert `xyWing` 681, `skyscraper` 197 ; Diabolique `alignedPair` 207, `wxyzWing` 207, `alsXZ` 179.

Coups possibles quand plus aucun chiffre n'est évident : sur 891 états de 145 grilles, le Coach propose le même coup sous
12 présentations différentes dans 618 cas (69 %). C'est une approximation : d'autres coups, plus durs ou voisins, peuvent
exister.

### Où l'ancien niveau se trompe

**Trop bas.** L'ancien niveau ne distingue pas les grilles en singletons. Parmi les grilles à temps connu :

- `.....39..3.6...728.1.7..6.....84....84.....71....75.....5..7.9.792...8.6..19.....` : ancien **Facile**, 15 joueurs,
  1 280 s en moyenne. 3,4 chiffres trouvables à la fois au début, 5 états où il n'y en a qu'un. Note **2,9**.
- `1..75.2..927.6....8.....4.6....7.3.1.........6.3.2....3.9.....7....4.135..1.36..4` : ancien **Facile**, 12 joueurs,
  1 047 s. Note **2,9**.

**Trop haut.**

- `...7.4.5.6..........8.9..138.7.4169...6...4...9268.1.598..1.3..........1.6.9.3...` : ancien **Diabolique**, 13 joueurs,
  395 s. Un seul gratte-ciel, environ neuf chiffres trouvables à la fois au début. Note **4,1**.
- `1...3...8.8..67....2.5...4....3896..3.......7..6742....6...5.1....81..7.5...7...9` : ancien **Diabolique** (AIC). Cinq
  coups d'intersections et de paires suffisent. Note **3,4**.
- `45...6.2.....4......32..7.5.39..8..4..6...9..5..9.316.6.4..25......6.....2.3...97` : ancien **Expert** (XYZ-Wing). Deux
  coups simples. Note **3,2**.

**Trop large.** Deux anciens Moyen, `pointing` au plus dur : effort 23 pour l'un, 92 pour l'autre (3,0 et 3,8).

Dans les données humaines, une ancienne Facile prise au hasard dure plus longtemps qu'une ancienne Expert dans 18 % des
cas, et plus longtemps qu'une ancienne Diabolique dans 9 % des cas.

### Stabilité

200 grilles × 20 présentations. Sans précaution : 156 grilles ne bougent pas, 95 % bougent de 2 dixièmes au plus, maximum
4 dixièmes, aucune ne change de niveau. `PuzzleCanon` ramène d'abord toute grille à une présentation unique : **écart nul
sur les 4 000 variantes**. Coût de la note : 17 ms en moyenne, 35 ms en Diabolique, 1 s pour la pire Légende (Mac M3).

## 4. Comparaison avec de vrais joueurs

Données : S.-W. Wang, 1 533 grilles, temps moyen de 10 à 43 joueurs, licence CC0 [1].

| Mesure | Corrélation de rang avec le temps |
|---|---|
| Nombre de chiffres donnés | 0,22 |
| Ancien niveau | 0,35 |
| Technique la plus dure seule | 0,35 |
| Nombre de passages | 0,35 |
| Singletons trouvables (moyenne) | 0,55 |
| **Nouvelle note** | **0,65** (intervalle à 95 % : 0,62 à 0,68) |

Le même modèle, réajusté et testé sur des grilles mises de côté (10 blocs), donne 0,647 : le gain ne vient pas d'un
surajustement.

| Note | Grilles | Temps médian |
|---|---|---|
| 1,4 à 1,5 | 6 | 261 s |
| 1,6 à 1,9 | 253 | 270 s |
| 2,0 à 2,1 | 341 | 301 s |
| 2,2 à 2,3 | 368 | 352 s |
| 2,4 à 2,5 | 258 | 421 s |
| 2,6 à 2,7 | 133 | 460 s |
| 2,8 à 2,9 | 36 | 601 s |
| 3,x | 59 | 573 s |
| 4,x | 63 | 647 s |
| 5,x | 16 | 761 s |

**Limites.** 91 % de ces grilles se font en singletons : Facile et Moyen sont bien appuyés, Difficile et Expert un peu,
Diabolique presque pas, Légende pas du tout. Une moyenne sur une dizaine de joueurs est bruitée, et les joueurs d'une autre
app ne sont pas les nôtres.

**Valider avec l'app, sans rien envoyer de nouveau.** Chaque téléphone a déjà la grille et le temps de chaque partie. L'app
peut calculer sur place, pour les grilles parfaites, le rapport entre le temps et le temps habituel du joueur, et montrer
« ton temps selon la note » dans ses statistiques. Pour régler le barème, tu lis cet écran sur ton téléphone et ceux des
testeurs. Si la courbe ne monte pas à un endroit, c'est là qu'il faut corriger.

## 5. Ce que font les autres

| Système | Principe | Ce qu'on en retient |
|---|---|---|
| Sudoku Explainer [2] | la note est celle de l'étape la plus dure : 1,2 singleton de bloc, 1,5 de ligne, 2,3 singleton nu, 2,6 pointage, 4,2 XY-Wing | le palier ; l'écart entre les trois singletons |
| HoDoKu [3] | somme des coûts des étapes, plancher selon la plus dure | compter le travail, pas seulement le sommet |
| SudokuWiki [4] | techniques et nombre d'occasions à chaque tour ; rejette une grille triviale sauf un goulot | occasions ; au moins deux passages du niveau |
| sudoku.coach [5] | onze niveaux : les faciles se séparent par la longueur du travail, puis par famille de techniques | deux niveaux sans notes |
| Pelánek [6] | temps de centaines de joueurs : complexité des étapes ET dépendance entre elles. Corrélations 0,70 et 0,86 pour Sudoku Explainer, 0,84 et 0,95 en combinant quatre mesures | les deux composantes de la note |

Les corrélations de Pelánek viennent d'autres grilles et d'autres joueurs : elles ne se comparent pas à notre 0,65. Ses
données brutes n'ont pas été trouvées en téléchargement.

## 6. Banque d'essai

`tools/coach/niveaux/banque/essai.csv`, 1 200 grilles, toutes à symétrie centrale. Un cœur de Mac M3, priorité basse.

| Niveau | Essais pour 200 | Réussite | Temps | Chiffres donnés (médiane) | Notes |
|---|---|---|---|---|---|
| Facile | 200 | 100 % | 0,9 s | 26 à 52 (34) | 1,2 à 1,8 |
| Moyen | 621 | 32 % | 2,2 s | 24 à 33 (28) | 2,2 à 2,8 |
| Difficile | 23 109 | 0,9 % | 82 s | 24 à 33 (27) | 3,3 à 3,8 |
| Expert | 5 886 | 3,4 % | 26 s | 23 à 34 (28) | 4,2 à 4,8 |
| Diabolique | 7 313 | 2,7 % | 105 s | 24 à 33 (28) | 5,2 à 5,8 |
| Légende | 80 229 | 0,25 % | 590 s | 24 à 33 (27) | 6,0 à 6,7 |

Dans chaque niveau, les 200 solutions sont différentes, même après transformation. Chaque grille : solution unique, même
niveau sous huit autres présentations, aucun dernier recours, et au moins deux passages du niveau de Difficile à
Diabolique. De Facile à Diabolique, le score actuel sait déduire tous les chiffres (`Grader` sert à l'outil seulement).

Un vérificateur Python, écrit sans le moteur, a recontrôlé les 1 200 grilles : solution, symétrie, niveaux 1 et 2 en
singletons, niveau 1 sans singleton nu, niveaux 3 et plus impossibles en singletons. Zéro défaut.

Une grille pèse environ 25 octets : 2 000 par niveau, sur cinq niveaux, font 250 Ko.

`GridTransform` casse la symétrie des chiffres donnés. `PuzzleVariant` la garde (1 152 présentations × 362 880
numérotations).

**Légende.** 74 % des grilles de la banque ont pour sommet `alignedTriple` ou `alsXYWing`, à peine au-dessus de Diabolique.
Ce ne sont pas des grilles légendaires. Recommandation : garder les huit grilles célèbres et ne pas livrer celles-ci.

## 7. Anciennes grilles

| Ancien niveau (1 000 chacun) | Facile | Moyen | Difficile | Expert | Diabolique | Légende |
|---|---|---|---|---|---|---|
| Facile | 991 | 9 | | | | |
| Moyen | | | 1 000 | | | |
| Difficile | | | 427 | 573 | | |
| Expert | | | 6 | 994 | | |
| Diabolique | | | 2 | 169 | 827 | 2 |
| Légende (8) | | | | | | 8 |

**Un ancien Moyen correspond au nouveau Difficile.** C'est le changement le plus visible.

À afficher :

- Historique, replay, codes `F` à `Z` et `X`, anciennes grilles du jour : l'ancien niveau, inchangé. Dans le détail
  seulement : « Avec les nouveaux niveaux : Difficile 3,4 », calculé à l'affichage, jamais enregistré.
- Statistiques : victoires, objectifs et succès continuent. Les temps moyens et records anciens sont gardés sous « Avant les
  nouveaux niveaux », et les nouveaux temps repartent de zéro, car ils ne mesurent plus la même chose.
- Score et classements : rien n'est recalculé.

Score maximal atteignable (score v4, sans erreur, réponses immédiates), médiane et 5e à 95e centile :

| Niveau | Anciennes grilles | Banque |
|---|---|---|
| Facile | 645 (645 à 645) | 705 (525 à 765) |
| Moyen | 765 (765 à 795) | 795 (749 à 825) |
| Difficile | 900 (855 à 975) | 885 (825 à 960) |
| Expert | 960 (900 à 1 125) | 1 215 (974 à 1 577) |
| Diabolique | 1 425 (1 080 à 2 175) | 1 650 (1 095 à 2 250) |

Les anciens records restent battables. Ceux d'Expert, et dans une moindre mesure de Facile, seront dépassés plus facilement.

## 8. Intégration

| Sujet | Fichiers |
|---|---|
| Note | `Coach/PuzzleCanon`, `PuzzleProfile`, `PuzzleRating`, `PuzzleVariant` (Swift livré, Kotlin à porter avec un corpus commun) |
| Banque | nouveau `PuzzleBank` (Swift et Kotlin) et un fichier de ressources commun ; `Package.swift` pour la ressource |
| Code partagé | `PuzzleCode.swift`, `PuzzleCode.kt` : nouvelle lettre, grille + note + contrôle ; les anciens codes ne bougent pas |
| Fabrication | `PuzzleFactory.swift` et son équivalent Android : nouvelle partie depuis la banque |
| Grille du jour | liste figée datée, branchée avant `DailySchedule` ; avant la date, chemin actuel |
| Bac à sable | `CreatorView`, `MyGridsView` : note à la place de l'ancien niveau ; `PuzzleAnalysis` inchangé |
| App | `AppModel` (tirage, statistiques), `HomeView`, `StatsView`, `HistoryView`, `PlaybackView`, `CompletionView`, `ShareContent`, `EnterCodeView`, équivalents Android |
| Textes | `tools/translations.py`, fiches du magasin, notes de vérification (règle 5.6) |

Points à surveiller :

- **Grille du jour et anciennes versions.** À partir de la date choisie, une app non mise à jour calcule encore l'ancienne
  grille et envoie son score au même classement. Choisir une date nettement postérieure à la sortie sur les deux magasins,
  et un nouveau classement du jour à partir de cette date.
- Une ancienne version ne lit pas un code à nouvelle lettre. La page `sudokuno.app/p/` doit le dire.
- Une nouvelle version du Coach peut changer une note : la note livrée avec la banque fait foi. Les tests figent 12 notes
  pour que le changement se voie ; il faut alors augmenter `PuzzleRating.version`.

## 9. Décisions de l'utilisateur (01/01/2027)

1. **Moyen est un niveau sans notes.** Les paires et les intersections passent en Difficile.
2. **Les classements par niveau sont gardés**, sans rien recalculer. Celui du jour change avec la grille du jour (section 8).
3. **Légende reste réservée aux huit grilles célèbres.**

## 10. Non vérifié, doutes

- Diabolique : 30 % des grilles de la banque ont `alignedPair` pour sommet, une technique pénible à suivre. À juger en
  jouant.
- Difficile : les notes basses manquent (2 grilles à 3,3, aucune à 3,2), car on exige deux passages.
- Aucune grille n'a été jouée par une personne. Aucune comparaison directe avec la note de Sudoku Explainer ou de HoDoKu.
- Kotlin, app, ressources et nouveau code : non écrits.
- La banque Légende a été faite en trois passages, et 4 grilles à `krakenFish` ou `deathBlossom` ont été remplacées.

## 11. Rejouer

```
cd tools/coach/niveaux && swift build -c release && B=.build/release/niveaux
$B tirer 1000 1000 > anciennes.txt          # grilles du générateur actuel
$B mesurer anciennes.txt > mesures.jsonl    # coup par coup
$B noter anciennes.txt > notes.csv
$B variantes echantillon.txt 20             # stabilité
$B choix echantillon.txt                    # coups possibles
$B banque 3 200 1000000 600 > difficile.csv # niveau, nombre, graine, secondes au plus
$B points difficile.csv                     # score figé
python3 -I analyse/verifier_banque.py difficile.csv   # fichier sans ligne d'en-tête
```

Tests : `swift test -c release -Xswiftc -enable-testing --filter PuzzleRatingTests`. `analyse/temps_humains.py` refait le
tableau par note de la section 4.

## Sources

1. S.-W. Wang, *A Dataset of Sudoku Puzzles With Difficulty Metrics Experienced by Human Players*, IEEE Access 12, 2024,
   doi 10.1109/ACCESS.2024.3434632. Fichiers lus : https://github.com/synnwang/sudoku_dataset_difficulty (article non lu).
2. Notes de Sudoku Explainer 1.2.1 :
   https://github.com/SudokuMonster/SukakuExplainer/wiki/Difficulty-ratings-in-Sudoku-Explainer-v1.2.1 (lue).
3. HoDoKu : repris de `docs/research/sudoku-experts-et-explication.md` ([E10]) ; page illisible pendant cette étude.
4. A. Stuart, *Sudoku Creation and Grading* : https://www.sudokuwiki.org/Sudoku_Creation_and_Grading.pdf (lu en partie).
5. sudoku.coach : propos de l'auteur cités sur https://reddit.com/r/sudoku/comments/1h2nitg (extraits de recherche, seconde
   main).
6. R. Pelánek, *Difficulty Rating of Sudoku Puzzles: An Overview and Evaluation*, 2014 : https://arxiv.org/abs/1403.7373
   (lu en partie).

Aucun code ni table de ces outils n'a été repris.

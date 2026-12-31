# Techniques absentes du Coach : définitions, preuves, graines, lots

Écrit le 31/12/2026. À lire avec `ios/docs/coach/CONTRAT.md`. **Donner à chaque agent : le contrat, le chapitre 0 et son chapitre.**

## 0. À lire par tous les lots

### 0.1 Mots et statuts

- **Case, zone, rangée** : une zone est une ligne, une colonne ou un bloc. Une rangée est une ligne ou une colonne. Une bande est faite de trois lignes voisines de trois blocs, ou de trois colonnes. Deux cases **se voient** si elles partagent une zone.
- **Empreinte** d'un groupe de cases remplies : pour chaque zone, l'ensemble des chiffres que le groupe y met. Le reste de la grille ne voit que cela.
- **Gardien** : candidat en trop, qui empêche un motif d'être complet.
- **Statuts** : `À AJOUTER`, `VARIANTE À NOMMER` (le moteur trouve déjà le coup, il manque le nom), `DÉJÀ COUVERTE`, `NE PAS AJOUTER`.
- **Preuve « par énumération »** : un script essaie tous les remplissages. Le lot doit refaire cette table au démarrage du moteur, ou la vérifier dans un test, comme `CoachBoard.impossible` pour le tridagone.
- **Profondeur de lecture** des sources : « lu » (texte entier de la page ou du passage qui définit la technique), « partiel », « extrait » (seulement ce qu'un moteur de recherche en montre), « non lu ».

### 0.2 Lemme des motifs mortels (unicité)

Un motif est un groupe de cases dont **aucune n'est un chiffre de départ**. Il est **mortel** avec un ensemble T de chiffres si tout remplissage légal par T a un **jumeau** : un autre remplissage légal de même empreinte.

*Preuve de l'usage.* Supposons que la solution remplisse le motif avec T seulement. On remplace ce remplissage par son jumeau. Chaque ligne, colonne et bloc garde les mêmes chiffres, donc la grille reste juste, et aucun chiffre de départ n'a bougé. La grille aurait deux solutions. Donc, si la solution est unique, au moins un gardien est vrai.

Trois conséquences utiles :

1. **Les candidats déjà retirés ne comptent pas.** Le jumeau n'a pas besoin de respecter nos retraits : il suffit qu'il respecte les règles. Un motif où il manque des candidats reste donc valable.
2. **Une case déjà résolue peut faire partie du motif** si elle n'est pas un chiffre de départ (c'est le principe du rectangle évitable). Il faut alors `givens`.
3. **HoDoKu demande en plus qu'aucun chiffre de départ ne bloque un candidat manquant. Cette condition est inutile.** Si la case manque de `a` parce qu'un chiffre de départ `a` la voit, le remplissage mortel mettrait déjà un `a` dans chacune des zones de cette case, donc deux `a` dans une zone : ce remplissage n'existe pas et un gardien est vrai de toute façon.

### 0.3 Ce qu'on conclut avec des gardiens

On sait que **l'un au moins** des gardiens est vrai (jamais « exactement un »). M = cases du motif, T = ses chiffres, O = les cases de M qui portent un gardien.

- **G1, une seule case gardienne** : elle prend un gardien. Retirer T de cette case.
- **G2, exclusion commune** : tout candidat que CHAQUE gardien exclut est faux. Un gardien (case g, chiffre e) exclut (case x, chiffre d) si g = x et d ≠ e, ou si d = e et g voit x. G1 en est un cas ; un seul chiffre gardien aussi (« type 2 »).
- **G3, ensemble nu virtuel (« type 3 »)** : toutes les cases de O sont dans une zone u. E = les chiffres gardiens. Si k cases de u hors de O n'ont à elles toutes, avec E, que k + 1 chiffres, retirer ces k + 1 chiffres des autres cases de u hors de O. *Preuve* : une case de O prend un chiffre de E ; avec les k cases, cela fait k + 1 cases d'une même zone pour k + 1 chiffres, tous utilisés.
- **G4, chiffre enfermé (« type 4 »)** : O a exactement deux cases, toutes deux dans la zone u, et un chiffre a de T n'a dans u aucune place hors de O. Retirer T sauf a des deux cases. *Preuve* : l'une des deux vaut a. Si l'autre valait un chiffre de T, tout le motif serait rempli par T, ce qui est exclu.
- **G5, chaînes** : partir de chaque gardien ; une conclusion atteinte par tous est vraie. Le moteur sait déjà le faire dans `CoachBoard.forcing` (voir `tridagonChain`) : il suffit d'y passer une autre liste de gardiens.

### 0.4 Lemme de comptage

N cases vides. Pour un chiffre d, m(d) est le plus grand nombre de cases du groupe, candidates pour d, qui ne se voient pas deux à deux. Chaque case prend un chiffre, et d y figure au plus m(d) fois. Donc **la somme S des m(d) vaut au moins N**.

*Règle.* Pour un candidat (x, d) hors du groupe, m'(d) est le même nombre calculé sans les cases que x voit. Si S − m(d) + m'(d) < N, alors (x, d) est faux : il ne resterait pas assez de chiffres. Pour x dans le groupe : on retire x du groupe ; si la somme des autres, avec m'(d), est inférieure à N − 1, (x, d) est faux.

- S = N : compte juste. Tout candidat hors du groupe qui diminue un m(d) est faux.
- S = N + 1 : seuls sont faux les candidats qui diminuent un m(d) de 2 ou plus.

### 0.5 Lemme du poisson général

Un chiffre d. n zones de base, n zones de couverture, sans zone commune. Pour chaque place de d : b = nombre de bases qui la contiennent, c = nombre de couvertures. **Nageoire** : place où b > c. **Retrait** : place où c > b et qui voit toutes les nageoires.

*Preuve.* Chaque base contient exactement un d vrai : la somme des b sur les places vraies vaut n. Chaque couverture en contient au plus un : la somme des c vaut au plus n. Donc la somme des (c − b) sur les places vraies est au plus 0. Si aucune nageoire n'est vraie, tous ces termes sont positifs ou nuls, donc nuls : une place où c > b est fausse. Si une nageoire est vraie, elle exclut toute place qu'elle voit. ∎ Cette preuve couvre d'un coup les nageoires internes (case dans deux bases) et le cannibalisme (retrait dans une base).

### 0.6 Graines

`tools/coach/graines-sources.txt` : `technique;grille;usage;source`. Toutes ont une solution unique, vérifiée par `scripts/etats.py` ou `scripts/grilles_web.py`, un solveur écrit à part. Usages :

- `bloquee` : le motif, trouvé par notre banc d'essai, donne un retrait à un moment où le Coach actuel n'a plus que le dernier recours (`deathBlossom` et après). Bon candidat pour `necessaire`, **à confirmer par le lot**.
- `presente` : même chose, alors que le Coach avait encore une technique plus simple.
- `publiee` : la source la donne pour cette technique. Notre banc ne l'a pas forcément rejouée.

Le banc d'essai est dans `lab/` (Swift, `Motifs.swift`) : c'est une vérification, pas du code à livrer. Il n'a aucune phrase. Toutes ses conclusions sont comparées à la solution.

---

# Famille A. Unicité

## A1. Boucle unique (Unique Loop), types 1 à 4 — `uniqueLoop`

**Statut : À AJOUTER.**

**Définition.** Deux chiffres a et b. Une boucle fermée de n cases vides, n pair, de 6 à 14, qui toutes ont encore a ou b (voir 0.2). Chaque case voit la suivante par une zone, la dernière voit la première. Conditions, toutes nécessaires :
1. chaque zone (ligne, colonne ET bloc) contient 0 ou 2 cases de la boucle ;
2. si elle en contient 2, ces deux cases sont de couleurs opposées quand on colorie la boucle en alternant.
3. aucune case n'est un chiffre de départ ;
4. au moins une case a un gardien (chiffre autre que a et b).
n = 4 redonne le rectangle unique : l'exclure ici.

**Conclusions** : G1 (type 1), G2 (type 2), G3 (type 3), G4 (type 4), G5.

**Preuve.** Si la boucle n'a que a et b, ils alternent. Échanger a et b partout sur la boucle : d'après 1 et 2, chaque zone touchée contient un a et un b avant comme après. C'est un jumeau (0.2). Le script l'a énuméré pour une boucle de 6 : 2 remplissages, chacun a son jumeau.

**Source.** Discussion d'origine : « Between Uniqueness and BUG : BUG-Lite », Myth Jellies, 31/01/2006, http://forum.enjoysudoku.com/between-uniqueness-and-bug-bug-lite-t3056.html (lu, première page). Le nom « Unique Loop » vient de Sudoku Explainer (non lu). Exemple d'usage : http://forum.enjoysudoku.com/post281579.html (lu).

**Graines** : 8 dans `tools/coach/graines-sources.txt`, clé `uniqueLoop` (1 publiee, 8 presente). Une grille peut avoir deux usages. Les premières :

- `209004000450000000000100000300000082000050900700900005080306100040000807060500020` (publiee+presente) http://forum.enjoysudoku.com/post281579.html
- `000000000760003002002640009403900070000004903005000020010560000370090041000000060` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0300 X-Wing d=5 ; motif trouvé par notre banc : Boucle unique 6 t4, quand le Coach en est à xWing)
- `000000004010003090600090800000305000007100000030002010004000700090500020800000006` (presente) http://forum.enjoysudoku.com/domino-loops-sk-loops-beyond-t32789.html (publiée pour : domino ; motif trouvé par notre banc : Boucle unique 6 t1, quand le Coach en est à pointing)
- `000000005070650000010002760006090308804700001537800600063000000000000000000408000` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0110-1 Locked Pair d=29 ; motif trouvé par notre banc : Boucle unique 6 t1, quand le Coach en est à pointing)
- `000000090400007100829010000000740030100803002050029000000070846004200005030000000` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0211 Hidden Triple d=259 ; motif trouvé par notre banc : Boucle unique 10 t2-4, quand le Coach en est à claiming)

**Recherche.** Partir d'une case qui a a et b ; étendre à une case voisine ; à chaque ajout, refuser si une zone passe à 3. Au plus 2 cases gardiennes (3 pour G2). Plus simple : la recherche commune de A2 trouve aussi les boucles. Coût mesuré : voir A2.

**Intérêt : rare mais naturelle.**

## A2. BUG Lite à plusieurs chiffres — `bugLite`

**Statut : À AJOUTER.** Le cas à deux chiffres est A1.

**Définition.** Un groupe de cases vides, chacune avec une **paire** choisie parmi ses candidats, tel que dans chaque zone chaque chiffre figure dans les paires de 0 ou exactement 2 cases du groupe. Au moins trois chiffres en tout. Gardiens d'une case : ses candidats hors de SA paire. Aucune case de départ.

**Conclusions** : G1, G2, G3, G5. G4 seulement si les deux cases gardiennes ont la **même** paire {a, b} et si a y est enfermé dans une zone commune : retirer b des deux. (Preuve : l'une vaut a. Si l'autre valait b, chaque case du groupe prendrait un chiffre de sa paire.)

**Preuve.** Supposons que chaque case prenne un chiffre de sa paire. Jumeau : chaque case prend l'autre chiffre de sa paire. Dans une zone, un chiffre d du groupe est dans les paires de deux cases, qui se voient. Il est vrai dans une au plus ; **il faut qu'il le soit dans exactement une**. Voici pourquoi : dans une zone, k cases du groupe portent 2k paires-chiffres ; chaque chiffre y compte 2, donc il y a k chiffres pour k cases, tous utilisés. Chacun est donc vrai dans une case et faux dans l'autre, qui le prend dans le jumeau. L'empreinte ne change pas, et chaque case change. ∎

**Attention** : la case peut avoir plus d'une paire possible ; le motif est défini par le choix. Les BUG Lite qui se recouvrent forment des « MUG » (A13).

**Source.** Même fil que A1 (lu) ; http://forum.enjoysudoku.com/the-bug-bivalue-universal-grave-principle-t2352.html (lu, premier message). La règle « 0 ou 2 fois » y est énoncée ; la preuve ci-dessus est la nôtre.

**Graines** : 8 dans `tools/coach/graines-sources.txt`, clé `bugLite` (8 presente). Une grille peut avoir deux usages. Les premières :

- `040000270086000000100000000000050000500210930001090056700035490900000000000600003` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0332 Franken Jellyfish d=8 ; motif trouvé par notre banc : BUG Lite 10 t1, quand le Coach en est à wxyzWing)
- `000000000000009570002703006320000007006040950094360080260000008001092004000600000` (presente) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (publiée pour : Anonymous Deadly Pattern Type 3 ; motif trouvé par notre banc : BUG Lite 6 t2-4, quand le Coach en est à claiming)
- `000000000000290050002754930070300805200900000000000060400000790006400023823000000` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0405 Dual Empty Rectangle d=1 ; motif trouvé par notre banc : BUG Lite 6 t1, quand le Coach en est à crane)
- `000000000080040630090061720000700503070010060308009000037150080051070040000000000` (presente) https://www.sudokuwiki.org/Extended_Unique_Rectangles (publiée pour : w_xur ; motif trouvé par notre banc : BUG Lite 6 t1, quand le Coach en est à hiddenPair)
- `000000005070650000010002760006090308804700001537800600063000000000000000000408000` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0110-1 Locked Pair d=29 ; motif trouvé par notre banc : BUG Lite 9 t2-4, quand le Coach en est à pointing)

**Recherche.** `Motifs.swift/bugLite`. Compteur par (zone, chiffre). Prendre le manque (compteur = 1) qui offre le moins de cases, l'étendre, refuser au-delà de 2. Limites : 10 cases, 2 cases gardiennes, départ = plus petite case du groupe. Coût mesuré sur 14821 états, Mac chargé : moyenne 0,77 ms, pire 128,7 ms.

**Intérêt : rare mais naturelle.**

## A3. BUG + n, types 2, 3, 4 — `bugPlusN`

**Statut : À AJOUTER.** Le Coach n'a que BUG+1 avec une case à trois candidats.

**Définition.** On garde deux candidats dans CHAQUE case vide de la grille, de sorte que dans chaque zone chaque chiffre reste dans 0 ou 2 cases. Gardiens : tous les candidats laissés de côté. n = nombre de cases à plus de deux candidats. Limiter n à 6.

**Conclusions** : G1 (n = 1, même avec plus de trois candidats), G2, G3, G5 (la plus fréquente) ; G4 si les deux cases gardiennes gardent toutes deux le chiffre a, enfermé dans une zone commune : retirer l'autre chiffre gardé de chacune.

**Preuve.** C'est A2 appliqué à toutes les cases vides. Pour G4 : l'une des deux vaut a ; si l'autre prenait son second chiffre gardé, chaque case de la grille serait dans sa paire. ∎

**Attention.** Le choix des deux candidats gardés est souvent unique, pas toujours : prendre le premier dans un ordre fixe.

**Source.** Jeff, 28/11/2005, http://forum.enjoysudoku.com/the-bug-bivalue-universal-grave-principle-t2352.html (lu : définition, théorème, corollaires 1 à 5). HoDoKu, https://hodoku.sourceforge.net/en/tech_ur.php (lu, BUG+1).

**Graines** : 12 dans `tools/coach/graines-sources.txt`, clé `bugPlusN` (12 publiee, 10 presente). Une grille peut avoir deux usages. Les premières :

- `000000273300000004270004580069210030000070000050043920082100047700000009941000000` (publiee+presente) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Bi-value Universal Grave + 2)
- `000356000007804300040000060870060031900548006420030058050000020002609500000725000` (publiee+presente) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Bi-value Universal Grave + 5)
- `000789000004020700090000080400508006730000041900104007070000050008060300000347000` (publiee+presente) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Bi-value Universal Grave + 5)
- `002506400080000030700804002105000704000070000806000903200309005040000090008402300` (publiee+presente) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Bi-value Universal Grave + 6)
- `007080900000709000800456003013000520902000801086000370100892007000601000008030100` (publiee+presente) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Bi-value Universal Grave + 6)

**Recherche.** S'arrêter tout de suite si plus de 6 cases ont plus de deux candidats. Sinon, choisir les paires case par case avec un compteur (zone, chiffre) ≤ 2. Coût mesuré sur 14821 états, Mac chargé : moyenne 0,00 ms, pire 0,6 ms.

**Intérêt : fréquente en fin de grille moyenne** ; G5 en fait un vrai raccourci.

## A4. Rectangle étendu 2 × k, types 1 à 4 — `extendedRectangle` (à élargir)

**Statut : À AJOUTER dans la technique existante.** Le Coach a 2 × 3 avec colonnes dans trois blocs, et seulement G1 et « un seul chiffre gardien ».

**Définition.** Deux rangées d'une même bande, k colonnes (k = 3, 4 ou 5), 2k cases vides, k chiffres T. Aucun bloc ne contient plus de k de ces cases (sinon le motif est déjà impossible autrement).

**Conclusions** : G1 à G5.

**Preuve.** Remplie avec T, chaque rangée a k cases pour k chiffres, donc tous. Échanger les deux rangées, colonne par colonne : chaque rangée garde T, chaque colonne garde sa paire, chaque bloc aussi puisque les deux rangées traversent les mêmes blocs. Deux cases d'une colonne sont différentes, donc le remplissage change. ∎ Énuméré pour 2×3, 2×4 (blocs 2-1-1 et 2-2) et 2×5 : aucun remplissage sans jumeau.

**Source.** https://www.sudokuwiki.org/Extended_Unique_Rectangles (partiel) ; exemples « Extended Rectangle Type 3 » de Sudoku Studio (états lus).

**Graines** : 12 dans `tools/coach/graines-sources.txt`, clé `extendedRectangle` (12 publiee, 3 presente). Une grille peut avoir deux usages. Les premières :

- `030040060840000095000205000004308500300000009008901400000703000780000023060050040` (publiee+presente) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Extended Rectangle Type 3 Cannibalism)
- `030100000100050009004008000005020800060000003200360010700000060090001200002070008` (publiee+presente) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Extended Rectangle Type 3 Cannibalism)
- `100070003000000680900208000050004300002891500001600040000107005079000000500040006` (publiee+presente) https://www.sudokuwiki.org/Extended_Unique_Rectangles
- `000000000080040630090061720000700503070010060308009000037150080051070040000000000` (publiee) https://www.sudokuwiki.org/Extended_Unique_Rectangles
- `000010003971000000350800010000100700010000580200405061002601000000080100135720600` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Extended Rectangle Type 3 Cannibalism)

**Recherche.** Toutes les paires de rangées d'une bande, tous les choix de k colonnes à deux cases vides, 1 ou 2 cases gardiennes ; T = réunion des autres cases, garder si |T| = k. Coût mesuré sur 14821 états, Mac chargé : moyenne 0,50 ms, pire 35,5 ms.

**Intérêt : rare.**

## A5. Rectangle unique à candidats manquants — extension de `uniqueRectangle1` à `6` et `hiddenRectangle`

**Statut : À AJOUTER, sans nouveau nom.** `openRectangles()` demande aujourd'hui a et b dans les quatre cases.

**Définition.** Un rectangle sur deux blocs, quatre cases vides, deux chiffres a et b ; chaque case a **au moins un** des deux ; au moins une case a les deux ; au moins un gardien.

**Conclusions.** Les mêmes que pour chaque type, avec ces précisions :
- types 1, 2, 5 : G1 et G2 ; type 3 : G3 ; type 4 : G4 ;
- type 6 (deux cases gardiennes en diagonale, a enfermé dans le rectangle sur ses deux lignes, ou sur ses deux colonnes) : a occupe une diagonale entière ; si c'était celle des gardiens, les deux autres cases, sans gardien, prendraient b : retirer a des deux cases gardiennes ;
- rectangle caché : f est une case sans gardien, o la case opposée ; a n'a de place que dans le rectangle sur la ligne et la colonne de o. Si o valait b, a irait dans les deux voisines, et f, qui les voit, prendrait b. Retirer b de o.

**Preuve.** 0.2, conséquence 1 et 3. Aucune étape ci-dessus n'utilise la présence de a ET b dans les quatre cases.

**Source.** https://hodoku.sourceforge.net/en/tech_ur.php#missing (lu). HoDoKu y ajoute une condition sur les chiffres de départ : inutile, voir 0.2.

**Graines** : 12 dans `tools/coach/graines-sources.txt`, clé `rectangleManquant` (12 publiee). Une grille peut avoir deux usages. Les premières :

- `000000108500200000000000400900000050000340000000060200000605070041000000000000030` (publiee) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (0603-2 Uniqueness Test Type 4 d=28)
- `000000901800070000000000000430500000000080570010000600000309000500000020000100000` (publiee) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (0600-2 Uniqueness Test Type 1 d=68)
- `000017030200000800000030000000600209031000000000000005040000080900200000000500000` (publiee) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (0606-2 Hidden Rectangle d=56)
- `000038060054000000000000000000070200010500000800000030000600501009000400300000000` (publiee) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (0600-2 Uniqueness Test Type 1 d=27)
- `000040900003020000010000000000102003400000080900600000800007400000300000000000050` (publiee) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (0606-2 Hidden Rectangle d=27)

**Recherche.** La même, en remplaçant « a et b communs aux quatre cases » par « chaque case touche {a, b} ». Coût négligeable.

**Intérêt : fréquente.** C'est l'ajout le plus rentable de la famille. Essai du moteur sur les cas « missing candidates » de HoDoKu : type 1, 5 sur 9 ne sont trouvés par aucune technique du Coach au premier coup (voir `reglib.log`).

## A6. Rectangle évitable, types 2, 3 et 4 — `avoidableRectangle` (à élargir)

**Statut : À AJOUTER dans la technique existante** (elle n'a que le type 1).

**Définition.** Un rectangle sur deux blocs ; **aucune des quatre cases n'est un chiffre de départ** ; une ou deux cases sont déjà résolues. Il existe a et b tels que les cases résolues portent a ou b en accord avec le motif a-b / b-a, et chaque case vide a encore le chiffre que ce motif lui donne. Gardiens : tous les autres candidats des cases vides (y compris l'autre chiffre du couple, qui casserait le motif).

**Conclusions** : G2 (type 2 : le même chiffre c en trop dans les deux cases vides : retirer c des cases qui voient les deux), G3 (type 3), G1.
G4 : deux cases vides alignées x (attend a) et y (attend b). Si a n'a dans leur zone commune que x et y pour places, et que y ne peut pas avoir a, a est déjà en x : rien de neuf. Ne pas coder de type 4 séparé.

**Preuve.** 0.2, conséquence 2 : le jumeau échange a et b dans les quatre cases, aucune n'étant un départ. ∎

**Source.** https://hodoku.sourceforge.net/en/tech_ur.php (lu : types 1 et 2). Les types « External 3 et 4 » de Sudoku Studio : une grille d'état chacun (états lus, définition non lue).

**Graines** : 12 dans `tools/coach/graines-sources.txt`, clé `avoidable2` (12 publiee). Une grille peut avoir deux usages. Les premières :

- `000000031096000702500000000000000800709400000000032900000008005032050010001009087` (publiee) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (0608-1 Avoidable Rectangle Type 2 d=12)
- `000000930002700005700000800000003000040090006008001374005087190000900000060000000` (publiee) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (0608-1 Avoidable Rectangle Type 2 d=45)
- `000007800016900070000100560800000000005003000300040200070002000000859002400010030` (publiee) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (0608-1 Avoidable Rectangle Type 2 d=46)
- `000050000500006024000183500301000480060000000020010700000700002053061000087000130` (publiee) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (0608-1 Avoidable Rectangle Type 2 d=24)
- `000185000083020500000000007260050703009000060730000000000006059040000002007900000` (publiee) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (0608-1 Avoidable Rectangle Type 2 d=14)

**Recherche.** Rectangles sans départ, 1 ou 2 cases résolues. Coût négligeable.

**Intérêt : assez fréquente** quand on tient compte des chiffres posés.

## A7. Matrice unique 3 × 3 (Unique Matrix) — `uniqueMatrix`

**Statut : À AJOUTER.**

**Définition.** Neuf cases vides : les trois rangées d'une bande, et une colonne dans chacun des trois blocs. Quatre chiffres T.

**Conclusions** : G1 à G5.

**Preuve, par énumération** : 1 056 remplissages légaux, tous ont un jumeau (`preuves.py`). Avec cinq chiffres, 6 480 sur 27 480 n'en ont pas : **ne pas étendre**. Avec trois chiffres : contient un rectangle étendu, inutile. Une preuve à la main, par cas sur le nombre de fois où un des quatre chiffres est utilisé, est dans la source.

**Pour l'explication au joueur** : « quel que soit le remplissage de ces neuf cases avec ces quatre chiffres, il en existe un autre qui met les mêmes chiffres dans chaque ligne, colonne et bloc ».

**Source.** https://github.com/kyoyama-kazusa/Sudoku/blob/main/docs/tutorial/deadly-pattern-theory/05-unique-matrix.md (lu, en chinois). Elle dit n'en connaître que deux exemples, donnés en image.

**Graines** : 1 dans `tools/coach/graines-sources.txt`, clé `uniqueMatrix` (1 presente). Une grille peut avoir deux usages. Les premières :

- `003000000700035001605010003800000020002649700040000006900080604400760008000000100` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0100 Locked Candidate Type 1 d=9 ; motif trouvé par notre banc : Matrice unique t3, quand le Coach en est à nakedPair)

**Recherche.** 162 emplacements ; 1 ou 2 cases gardiennes ; T = réunion des autres = 4 chiffres. Avec A8 et A9 : Coût mesuré sur 14821 états, Mac chargé : moyenne 3,89 ms, pire 95,7 ms.

**Intérêt : très rare.**

## A8. Matrice moins une case (Rotating Deadly Pattern) — `rotatingPattern`

**Statut : À AJOUTER, mais mortelle seulement SOUS CONDITION.**

**Définition.** Huit cases : une matrice 3 × 3 (A7) privée d'une case, quatre chiffres T. Le motif général **n'est pas mortel** : 192 remplissages sur 864 n'ont pas de jumeau (notre énumération retrouve les nombres de la source). Condition à vérifier sur la grille : **tout remplissage permis par les candidats actuels de T a un jumeau**. Le jumeau, lui, peut utiliser n'importe quel chiffre de T, même déjà retiré.

**Conclusions** : G1, G2, G3, G5. **Pas G4** dans notre banc : la condition est vérifiée avec les candidats restreints, et G4 reste vraie mais demande de refaire la vérification ; le lot peut l'ajouter en la prouvant.

**Preuve.** 0.2, appliqué au seul ensemble des remplissages possibles dans cette grille. C'est la vérification elle-même qui prouve : elle doit donc être faite dans le moteur, à chaque fois.

**Attention.** La vérification dépend des candidats retirés AVANT : ils sont vrais pour la solution, donc l'argument reste juste.

**Source.** https://github.com/kyoyama-kazusa/Sudoku/blob/main/docs/tutorial/deadly-pattern-theory/11-conditional-deadly-pattern/01-rotating-deadly-pattern.md (lu, en chinois).

**Graines** : 12 dans `tools/coach/graines-sources.txt`, clé `rotatingPattern` (12 publiee, 11 presente). Une grille peut avoir deux usages. Les premières :

- `000000009001408705038200000026000000000107900000000078300000000072000004060902850` (publiee+presente) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Rotating Deadly Pattern Type 1)
- `000027430002504000400100000000000000001200006370061009030000008560000000000490000` (publiee+presente) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Rotating Deadly Pattern Type 3)
- `003000900900301004000708000030000010006159400109000806080030040000217000007000600` (publiee+presente) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Rotating Deadly Pattern Type 1)
- `005000000000006901000004867000010000000300200270000600050000009003500700064081000` (publiee+presente) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Rotating Deadly Pattern Type 1)
- `009000000070008000026300500000005090060800000084070100600200403700940810012000000` (publiee+presente) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Rotating Deadly Pattern Type 2)

**Recherche.** 1 458 emplacements ; filtre sur 4 chiffres ; puis au plus quelques centaines de remplissages. Voir A7 pour le temps.

**Intérêt : très rare**, difficile à expliquer. À faire en dernier dans la famille.

## A9. Motif de Borescoper, 7 et 8 cases — `borescoper`

**Statut : À AJOUTER.**

**Définition.** Un bloc B, deux de ses lignes r1 et r2, deux de ses colonnes c1 et c2 : quatre cases en carré. Un bras horizontal : (r1, k) et (r2, k), k une colonne d'un autre bloc de la même bande de lignes. Un bras vertical : (r, c1) et (r, c2), r une ligne d'un autre bloc de la même bande de colonnes.
- **8 cases** : carré + deux bras, 4 chiffres.
- **7 cases** : la même chose sans une des quatre cases du carré, 3 chiffres.

**Conclusions** : G1 à G5. Extension prouvable pour 7 cases : si deux des trois chiffres sont enfermés, dans B, dans les trois cases du carré, voir G4.

**Preuve, par énumération** : 7 cases, 3 chiffres : 24 remplissages, tous ont un jumeau, quelle que soit la case enlevée. 8 cases, 4 chiffres : 384 remplissages, tous ont un jumeau. **7 cases avec 4 chiffres : non mortel** (360 sur 600 sans jumeau) : ne pas confondre.

**Source.** Énoncé et exemple de Borescoper : http://forum.enjoysudoku.com/distinction-theory-t35042.html (lu, 09/09/2018). Tutoriels « 3 digits » et « 4 digits » de Sudoku Studio, dossier `docs/tutorial/deadly-pattern-theory/04-borescoper-deadly-pattern/` (lus, en chinois). La règle « 3.2 » du même fil (deux colonnes du même bloc) est le motif à 8 cases ; vérifiée aussi.

**Graines** : 8 dans `tools/coach/graines-sources.txt`, clé `borescoper` (8 presente). Une grille peut avoir deux usages. Les premières :

- `000000000000493027900007400053700000100030006000009780007300002490586000000000000` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0201 Naked Triple d=168 ; motif trouvé par notre banc : Borescoper 8 cases t4, quand le Coach en est à hiddenPair)
- `000000000020000300009807601000420089280000070006010000003900005502600900060003000` (presente) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (publiée pour : Reverse Bi-value Universal Grave Type 3 ; motif trouvé par notre banc : Borescoper 7 cases t1, quand le Coach en est à pointing)
- `000000005070650000010002760006090308804700001537800600063000000000000000000408000` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0110-1 Locked Pair d=29 ; motif trouvé par notre banc : Borescoper 8 cases t2, quand le Coach en est à pointing)
- `000000008650092010030540000007009800200000003008100900000065080070910035900000000` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0210 Hidden Pair d=27 ; motif trouvé par notre banc : Borescoper 8 cases t2, quand le Coach en est à nakedPair)
- `000000031096000702500000000000000800709400000000032900000008005032050010001009087` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0608-1 Avoidable Rectangle Type 2 d=12 ; motif trouvé par notre banc : Borescoper 7 cases t2, quand le Coach en est à pointing)

**Recherche.** 2 916 emplacements de 8 cases, 11 664 de 7 ; filtre immédiat « toutes vides ». Voir A7.

**Intérêt : rare.**

## A10. Motif de Qiu (Qiu's Deadly Pattern) — `qiuPattern`

**Statut : À AJOUTER.**

**Définition.** Deux rangées L1 et L2 d'une même bande. On ne regarde que des cases **remplies fixées**, qui comprennent au moins tous les chiffres de départ de L1 et L2 ; on peut prendre les départs seuls, ou toutes les cases remplies.
1. **Distinction** : (colonnes où une seule des deux cases est fixée) + (chiffres fixés dans une seule des deux rangées) = 0 ou 2.
2. Un bloc de cette bande et deux de ses colonnes c1, c2 : les quatre cases L1/L2 × c1/c2 ne sont pas fixées.
3. Deux cases C1 et C2, sur la même rangée, colonnes c1 et c2, dans une autre bande ; elles ne sont pas des départs.

**Conclusion de base (R).** Les chiffres de C1 et de C2 ne peuvent pas être **tous les deux** dans les quatre cases.

**Conclusions pratiques.** E = les chiffres **enfermés** : ceux qui, dans le bloc du point 2, n'ont de place (ou ne sont posés) que dans les quatre cases.
- Si tous les candidats de C2 sont dans E : retirer E de C1 (et inversement).
- Sinon, gardiens = candidats de C1 et C2 hors de E : G2, G3, G5.
Sauter le cas où C1 ou C2 est déjà résolue avec un chiffre hors de E : (R) est alors déjà satisfaite. **Cet oubli donnait 8 conclusions fausses dans la première version de notre banc.**

**Preuve.** Supposons C1 = x, C2 = y, et x, y parmi les quatre cases. La colonne c1 a déjà x en C1 : dans les quatre cases, x est donc en c2, et y en c1. On échange x et y en C1 et C2. La rangée et le bloc de C1, C2 gardent leurs chiffres. Les colonnes c1 et c2 redeviennent justes si la paire {y, p} de c1 dans L1/L2 devient {x, p}, et la paire {x, q} de c2 devient {y, q}. Reste à remettre ces neuf paires de colonnes dans l'ordre. On relie les colonnes qui partagent un chiffre : chaque chiffre est dans deux paires (une par rangée), donc on obtient des boucles, et chaque boucle se remplit dans deux sens. Les blocs de la bande gardent leurs chiffres, car c1 et c2 sont dans le même bloc. Il reste à respecter les cases fixées : la condition 1 dit qu'elles forment, une fois reliées par colonne commune ou chiffre commun, une seule chaîne ouverte (plus des boucles entièrement fixées). Elles sont donc toutes dans une même boucle, où elles s'accordent, et on choisit le bon sens. On a une seconde solution. ∎

**Essai** : l'échange de la preuve, reconstruit sur 53 976 cas tirés de solutions publiées, donne 53 976 grilles justes (`preuves2.py`). Banc : 22 états publiés, 0 conclusion fausse.

**Source.** qiuyanzhe, 08/09/2018, http://forum.enjoysudoku.com/distinction-theory-t35042.html (lu, règle 3.3 ; sa démonstration est laconique, celle-ci est la nôtre). https://github.com/kyoyama-kazusa/Sudoku/blob/main/docs/tutorial/deadly-pattern-theory/08-qiu-deadly-pattern/01-reasoning-of-qiu-deadly-pattern.md (lu).

**Graines** : 12 dans `tools/coach/graines-sources.txt`, clé `qiuPattern` (11 publiee, 1 bloquee, 12 presente). Une grille peut avoir deux usages. Les premières :

- `004007000120000700060100080046780009009000004530690010000432500000000000000000008` (bloquee+presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0902-1 ALS-XY-Wing rule d=2 ; motif trouvé par notre banc : Qiu)
- `000000000000000659050027003039806007020975030100203980700460090561000000000000000` (publiee+presente) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Qiu's Deadly Pattern Type 1)
- `000000721900070340000004000000200438300090075500000000090681200700050800000000000` (publiee+presente) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Qiu's Deadly Pattern Type 1)
- `000450000008000030000600000000070000000001780460000000000000020000900504003008000` (publiee+presente) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Locked Qiu's Deadly Pattern)
- `000750000090000020503920001070090186000000000856010030200035608060000040000082000` (publiee+presente) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Qiu's Deadly Pattern Type 1)

**Recherche.** 18 paires de rangées × 9 paires de colonnes × 6 rangées. Coût mesuré sur 14821 états, Mac chargé : moyenne 0,03 ms, pire 7,0 ms.

**Intérêt : très rare** (la source l'estime à 1 grille sur 10 000 parmi les difficiles).

## A11. BUG inversé (Reverse BUG) — `reverseBug`

**Statut : À AJOUTER.**

**Définition.** Deux chiffres a et b. F = toutes les cases déjà remplies avec a ou b (tous les départs a et b y sont donc). M = une à trois cases vides, avec pour chacune la valeur a ou b, telles que F ∪ M soit **fermé** : chaque zone contient un a et un b, ou ni l'un ni l'autre. F ∪ M a moins de 18 cases.

**Conclusions.** Les cases de M ne prennent pas toutes ces valeurs. |M| = 1 : retirer la valeur. |M| = 2 ou 3 : gardiens = tous les autres candidats des cases de M ; G2, G3, G5.

**Preuve.** Dans la solution, a et b occupent 18 cases, un de chaque par zone. Si F ∪ M est un morceau fermé, le reste (non vide) l'est aussi. Échanger a et b dans ce reste garde un a et un b par zone et ne touche aucun départ : seconde solution. ∎ Essai : 2 400 échanges de ce type sur des solutions publiées, 2 400 grilles justes.

**Source.** RW, 05/07/2006, http://forum.enjoysudoku.com/the-reverse-bug-t4431.html (lu). Il le dit lui-même très rare.

**Graines** : 12 dans `tools/coach/graines-sources.txt`, clé `reverseBug` (12 publiee, 1 presente). Une grille peut avoir deux usages. Les premières :

- `300008400007004608000010070900003520001000700034100006010090000603500200002400007` (publiee+presente) http://forum.enjoysudoku.com/the-reverse-bug-t4431.html
- `000000000000500031539410600072340000000000000000067490006073189980001000000000000` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Reverse Bi-value Universal Grave Type 2)
- `000000000020000300009807601000420089280000070006010000003900005502600900060003000` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Reverse Bi-value Universal Grave Type 3)
- `000003600009007410030500200008900060000005008270030000821000006090100000000090500` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Reverse Bi-value Universal Grave Type 3)
- `000005004000000060500017023600091007840070016300460005760820009010000000400100000` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Reverse Bi-value Universal Grave Type 4)

**Recherche.** 36 couples ; compléter la première zone qui n'a qu'un des deux chiffres. Coût mesuré sur 14821 états, Mac chargé : moyenne 0,22 ms, pire 15,5 ms.

**Intérêt : rare.** Joli à expliquer : on ne regarde que des chiffres posés.

## A12. BUG inversé léger (Reverse BUG Lite) — `reverseBugLite`

**Statut : À AJOUTER, dans le même lot que A11.**

**Définition.** Deux rangées d'une même bande. On fixe les cases remplies (au moins tous les départs de ces rangées). Une case vide x et un candidat d. Une fois d posé en x : dans chaque colonne, les deux cases sont fixées ou aucune ne l'est ; et les deux rangées contiennent les mêmes chiffres fixés. Il reste au moins une colonne libre.

**Conclusion.** Retirer d de x. Avec deux cases manquantes : gardiens, G2 et G3.

**Preuve.** Sinon, sur les colonnes libres, les deux rangées ont exactement les mêmes chiffres à placer. Les échanger dans ces colonnes garde rangées, colonnes et blocs : seconde solution. ∎

**Source.** http://sudopedia.enjoysudoku.com/Reverse_BUG_Lite.html (lu). Le fil d'origine (t4957) n'a pas été lu.

**Graines** : 8 dans `tools/coach/graines-sources.txt`, clé `reverseBugLite` (8 presente). Une grille peut avoir deux usages. Les premières :

- `000000031904000000000508209609300040005010800040005602106207000000000106530000000` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0210 Hidden Pair d=14 ; motif trouvé par notre banc : BUG inversé léger, quand le Coach en est à pointing)
- `000000050046051800000900406030800000020300609417009000000068014200000008501000000` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0301 Swordfish d=7 ; motif trouvé par notre banc : BUG inversé léger, quand le Coach en est à emptyRectangle)
- `000000081006000400940081003005100004400902600000000902030590000000070000060000050` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0600-1 Uniqueness Test Type 1 d=17 ; motif trouvé par notre banc : BUG inversé léger, quand le Coach en est à uniqueRectangle1)
- `000007020000008370900000006017030240030104060084020130300000002051900000090300000` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0402 Empty Rectangle d=4 ; motif trouvé par notre banc : BUG inversé léger, quand le Coach en est à wWing)
- `000030000000000809700102060600007000009301002000000000082005001005043007904000005` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0600-1 Uniqueness Test Type 1 d=13 ; motif trouvé par notre banc : BUG inversé léger, quand le Coach en est à uniqueRectangle1)

**Recherche.** 18 paires de rangées. Coût mesuré sur 14821 états, Mac chargé : moyenne 0,30 ms, pire 19,0 ms.

**Intérêt : rare.**

## A13. Autres motifs d'unicité

| Technique | Statut | Raison |
|---|---|---|
| MUG (Multivalued Universal Grave) | NE PAS AJOUTER en général | Aucune règle complète : la définition de Myth Jellies a été corrigée par aeb dans le même fil. Les cas utiles sont A4, A7, A9. Le critère correct est celui de 0.2. Source : http://forum.enjoysudoku.com/forming-mugs-from-bug-lite-composites-t3210.html (partiel). |
| Motif mortel « anonyme » à 8 cases | DÉJÀ dans A2 (une paire par case) ou A9 | Définition lue : https://github.com/kyoyama-kazusa/Sudoku/blob/main/docs/tutorial/deadly-pattern-theory/01-anonymous-deadly-pattern.md (partiel). Notre `bugLite` donne un résultat sur <<N:anonyme>> des 35 états publiés sous ce nom. |
| Hidden BUG (HBUG) | DÉJÀ dans A2 | Un BUG où certaines cases deviennent des singletons : blue montre dans le fil que c'est un BUG Lite plus gardiens. http://forum.enjoysudoku.com/september-24-2019-t36636.html (partiel). |
| BUG + n par la règle XZ | DÉJÀ dans A3 (G5) | Gardiens suivis d'un ensemble presque verrouillé. Définition non lue, 6 états publiés. |
| Rectangle unique + 3x, 3X, 4x, 4X (SL), « External », XY/XYZ/WXYZ-Wing | VARIANTE de `rectangleAIC` et G5 | Gardiens suivis de liens forts. Définitions non lues, 32 états publiés dans `tools/coach/graines-sources.txt` (clé `rectangleChaine`). |
| Motifs « 3 × 3 moins 2 », « coin », Dual Qiu, Locked Qiu | non lu | Pages repérées, non ouvertes. |
| Paires de base incompatibles (Exocet) | voir D | Unicité dans un Exocet. |

## A14. Uniqueness Clue Cover, deux indices dans une bande — `clueCover`

**Statut : À AJOUTER, petit.** Seulement le cas à deux indices.

**Définition.** Une bande de trois rangées contient **exactement deux chiffres de départ**, x et y, différents, sur deux rangées et dans deux blocs différents. r est la troisième rangée.

**Conclusion.** La case de la rangée r dans la colonne de x vaut y ; celle de la colonne de y vaut x.

**Preuve, par énumération** (`ucc.c`) : on échange librement les chiffres à l'intérieur de chaque colonne de la bande, sans bouger x et y. Cela garde les colonnes et les blocs ; il faut garder les rangées. Sur les 2 177 280 bandes possibles (aux noms des sept autres chiffres près), 24 seulement n'admettent aucun autre arrangement, et toutes ont y et x aux deux endroits dits. Les autres donneraient deux solutions. ∎ Par symétrie, x et y peuvent être nommés 1 et 2 et placés en L1C9 et L3C3.

**Source.** http://sudopedia.enjoysudoku.com/Uniqueness_Clue_Cover.html (lu), qui donne deux grilles (Mauricio, JPF) et cinq cas à trois indices, trouvés par ordinateur. Ces cinq cas n'ont pas été vérifiés ici : ne pas les coder sans refaire l'énumération.

**Graines** : 2 dans `tools/coach/graines-sources.txt`, clé `clueCover` (2 publiee). Une grille peut avoir deux usages. Les premières :

- `000000000000000001000002000002300400005600017080009003040007008053100700720950060` (publiee) http://sudopedia.enjoysudoku.com/Uniqueness_Clue_Cover.html (JPF)
- `000000000000000002000001000001030040005607300030020008002060500650008904900400007` (publiee) http://sudopedia.enjoysudoku.com/Uniqueness_Clue_Cover.html (Mauricio)

**Recherche.** Instantanée, une seule fois, au départ.

**Intérêt : grilles construites**, ou grilles à très peu d'indices.

---

# Famille B. Symétrie

## B1. Symétrie de Gurth (Gurth's Symmetrical Placement) — `gurthSymmetry`

**Statut : À AJOUTER.**

**Définition.** s est une symétrie de la grille : demi-tour, diagonale, antidiagonale ou quart de tour. Les chiffres **de départ** sont symétriques si, pour toute case c : c et s(c) sont toutes deux des départs ou aucune ne l'est, et il existe une correspondance π des chiffres (une bijection) telle que départ(s(c)) = π(départ(c)). Un seul chiffre peut manquer aux départs : son image est le seul chiffre libre. **Si deux chiffres manquent, ne rien conclure.** (Il ne peut pas en manquer plus d'un dans une grille à solution unique.)

**Conclusions**, pour toute la partie :
1. solution(s(c)) = π(solution(c)) : dès qu'un chiffre est posé ou retiré en c, faire l'image en s(c) ;
2. une case fixe (centre du demi-tour, cases de la diagonale) ne garde que des chiffres d avec π(d) = d ;
3. si c et s(c) se voient, un chiffre avec π(d) = d est impossible en c.

**Preuve.** On prend la solution S, on déplace chaque chiffre par s et on le renomme par π. Le résultat respecte les règles, car s envoie les zones sur des zones, et il contient les mêmes départs. C'est donc une solution, donc S elle-même. ∎ Pour le demi-tour, π∘π = identité ; pour le quart de tour, π appliquée quatre fois.

**Attention.** Si les départs sont symétriques, tous les retraits « simples » le sont aussi : le premier gain vient des cases fixes. L'explication doit le dire.

**Symétries plus générales** (échanger des bandes, des lignes) : la preuve est la même, mais le joueur ne les voit pas. Ne pas les chercher.

**Source.** Gurth, puis la preuve en une phrase d'aeb : http://forum.enjoysudoku.com/the-riddle-of-sho-t4392-15.html (partiel). https://www.sudokuwiki.org/Gurths_Theorem (lu).

**Graines** : 12 dans `tools/coach/graines-sources.txt`, clé `gurthSymmetry` (12 publiee, 12 bloquee, 4 presente). Une grille peut avoir deux usages. Les premières :

- `000000605000300090080004001040020970000000000031080060900600020010007000504000000` (publiee+bloquee+presente) https://www.sudokuwiki.org/Gurths_Theorem
- `000001002003000040050060700000800070007003800900050001006080200040600007200009060` (publiee+bloquee) https://www.sudokuwiki.org/Gurths_Theorem
- `000002700090600005000040030030500010008000006100000200700001500006200008050030040` (publiee+bloquee) https://www.sudokuwiki.org/Gurths_Theorem
- `000002800050600004000030060070400050001000009900000300800001400007500006040020070` (publiee+bloquee+presente) https://www.sudokuwiki.org/Gurths_Theorem
- `000003009070400100005610030036000520002000001400000300020504600004100070800020000` (publiee+bloquee) https://www.sudokuwiki.org/Gurths_Theorem

**Recherche.** Instantanée : quatre comparaisons, une seule fois. Coût mesuré sur 14821 états, Mac chargé : moyenne 0,01 ms, pire 6,1 ms.

**Intérêt : grilles construites**, mais spectaculaire : bon sujet de campagne. Le générateur est facile : tirer une solution symétrique et des départs symétriques.

## B2. Symétrie impossible (Anti-GSP) — `antiGurth`

**Statut : À AJOUTER, avec B1.**

**Définition.** Toutes les cases remplies sont symétriques (sens de B1), sauf une case remplie dont l'image x est vide. Poser d en x rendrait l'ensemble symétrique. Mais cette symétrie est **impossible** pour l'une de ces raisons :
- demi-tour : le nombre de chiffres avec π(d) = d n'est pas 1 ;
- diagonale : ce nombre n'est pas 3 ;
- une case fixe n'a plus aucun candidat avec π(d) = d, ou porte un chiffre avec π(d) ≠ d.

**Conclusion.** Retirer d de x.

**Preuve.** Si d était vrai, les cases remplies formeraient une grille à solution unique et symétrique : B1 donnerait une solution symétrique. Or : *demi-tour*. Un chiffre fixe a neuf places échangées deux à deux, sauf celle du centre : comme 9 est impair, il est au centre. Il y en a donc au plus un, et 9 chiffres en couples en laissent au moins un. *Diagonale*. Chaque chiffre fixe a un nombre impair de places sur les neuf cases fixes, donc au moins une. Dans un bloc de la diagonale, les trois cases fixes prennent trois chiffres fixes différents : il y en a au moins trois. S'il y en avait quatre ou plus, comme chaque bloc de la diagonale n'a que trois cases fixes, un chiffre fixe d manquerait à celles d'un de ces blocs ; sa place dans ce bloc, hors de la diagonale, aurait une image dans le même bloc : deux fois d. Contradiction, donc exactement trois. ∎

**Source.** https://github.com/kyoyama-kazusa/Sudoku/blob/main/docs/tutorial/deadly-pattern-theory/03-gurth-symmetrical-placement/03-anti-gurth-symmetrical-placement.md (lu). Ses exemples sont des images.

**Graines : aucune.** Ni grille publiée lue, ni sortie dans notre banc.

**Recherche.** Instantanée.

**Intérêt : grilles construites.**

---

# Famille C. Motifs impossibles

## C1. Motifs impossibles à trois chiffres (Chromatic Patterns, liste d'eleven) — `threeDigitPattern`

**Statut : À AJOUTER.** Le Coach n'a que le tridagone (12 cases). Une seule recherche les couvre tous, **sans catalogue**.

**Définition.** Trois chiffres T. P = cases vides dont tous les candidats sont dans T. O = une à quatre cases vides ayant des candidats dans T et d'autres (les gardiens). On ne peut pas remplir P ∪ O avec T, en respectant les règles et **les candidats actuels**.

**Conclusions** : G1, G2, G3, G4, G5. N'utilise PAS l'unicité.

**Preuve.** Sans gardien, P ∪ O devrait être rempli avec T : impossible, tous les essais ont été faits. Donc un gardien est vrai. La preuve est l'énumération elle-même. ∎

**Motifs nommés, vérifiés par énumération** (`preuves.py`), tous impossibles et minimaux sauf mention :

| Nom | Cases | Dessin (les `*`) |
|---|---|---|
| Patto Patto | 10 | L1C1 L1C4 L1C7 / L3C9 / L6C1 L6C4 L6C9 / L9C1 L9C4 L9C9 |
| « 10 cases » de ryokousha | 10 | L1C1 L1C2 L1C5 / L2C1 L2C6 / L3C6 / L5C1 / L6C2 L6C3 L6C6 |
| Space Invaders | 13 | L1C3 L1C7 / L2C3 L2C5 L2C7 / L3C2 L3C8 / L5C2 L5C5 L5C8 / L7C2 L7C5 L7C8 |
| ryokousha, mai 2022 | 12 | L1C2 L1C4 L1C7 / L2C1 / L4C1 L4C5 L4C7 / L5C4 / L7C1 L7C4 L7C8 / L8C7 |
| ryokousha, août 2022 | 14 | L3C3 L3C6 L3C9 / L4C3 L4C7 / L5C8 / L6C9 / L7C4 L7C9 / L8C3 L8C5 L8C8 / L9C6 L9C7 |
| Socks | 16 | L1C1 L1C7 / L2C3 L2C8 / L3C2 L3C5 L3C9 / L5C3 L5C7 / L7C1 L7C5 L7C8 / L8C2 L8C7 / L9C3 L9C9 |
| Broken Windmill | 16 | L1C2 L1C4 L1C9 / L2C1 L2C4 L2C8 / L4C8 L4C9 / L6C1 L6C2 / L8C1 L8C6 L8C9 / L9C2 L9C6 L9C8 |
| Fryer's Ring of Doom | 17 | impossible, **mais pas minimal** : une case au moins est inutile |
| Sausage roll | 16 | **12 remplissages existent** : impossible seulement si les trois chiffres doivent aussi trouver leurs places dans le reste de la grille. Ne pas coder. |

Argument lisible pour Patto Patto (marek stefanik) : chacun des trois chiffres tient au plus trois fois dans ces dix cases ; 3 × 3 = 9 < 10. C'est le lemme 0.4 : à utiliser dans la phrase quand il s'applique.

**La liste d'eleven** : 630 motifs sur deux bandes, annoncés le 10/05/2022, portés ensuite à 680. Fichiers sur un disque personnel : **non téléchargés**. Notre recherche n'en a pas besoin.

**Source.** mith, 23/03/2022, http://forum.enjoysudoku.com/chromatic-patterns-t39885.html (lu, première page) ; http://forum.enjoysudoku.com/chromatic-patterns-t39885-71.html (partiel) ; grille Patto Patto : http://forum.enjoysudoku.com/post309285.html (lu).

**Graines** : 4 dans `tools/coach/graines-sources.txt`, clé `threeDigitPattern` (2 publiee, 1 bloquee, 1 presente). Une grille peut avoir deux usages. Les premières :

- `000700004008001200630020070360010080009006400000300005000000000810090040450070090` (publiee) http://forum.enjoysudoku.com/patto-patto-t39855.html
- `023065089900004005500900000600300018380590002000086300230000006807020003096053820` (publiee) http://forum.enjoysudoku.com/post309285.html
- `050000080000000700040057031403002008900000400005800000020004007008739002000200300` (bloquee) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0342 Finned Franken Jellyfish d=6 ; motif trouvé par notre banc : 3 chiffres impossibles t1)
- `980100200000000001000426089000362700400000006006914000560843000800000000003009048` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0100 Locked Candidate Type 1 d=9 ; motif trouvé par notre banc : 3 chiffres impossibles t2, quand le Coach en est à pointing)

**Recherche.** `uncolorable(3)`. Pour chacun des 84 trios : P, puis toutes les cases gardiennes possibles. Si l'ensemble se remplit, rien. Sinon retirer les gardiennes une à une tant que cela reste impossible, plusieurs fois en en protégeant une différente. Enfin réduire P pour l'affichage. Budget de 20 000 nœuds par essai (au-delà : considéré comme possible). Coût mesuré sur 14821 états, Mac chargé : moyenne 4,54 ms, pire 170,8 ms.

**Phrases.** Nommer le motif quand sa forme est connue ; sinon, « ces k cases ne peuvent pas être remplies avec trois chiffres », et montrer l'essai : partir de la case la plus contrainte, au plus quelques branches.

**Intérêt : surtout grilles extrêmes** ; les petits motifs sont déjà couverts par des techniques plus simples.

## C2. Motifs impossibles à quatre chiffres, Incompatible Quads — `fourDigitPattern`

**Statut : À AJOUTER, facultatif, même code que C1 avec quatre chiffres.**

**Définition, conclusions, preuve** : comme C1, |T| = 4, au plus trois cases gardiennes. « IQ » de SpAce est un cas particulier : quatre chiffres, quatre cases par zone dont les paires sont incompatibles.

**Source.** http://forum.enjoysudoku.com/post281760.html (partiel). Motif à 13 cases de mith dans http://forum.enjoysudoku.com/chromatic-patterns-t39885.html, vérifié par énumération.

**Graines** : 3 dans `tools/coach/graines-sources.txt`, clé `fourDigitPattern` (3 presente). Une grille peut avoir deux usages. Les premières :

- `000000620706030009040609710008400000100000007000008400052806030800090504061000000` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0100 Locked Candidate Type 1 d=3 ; motif trouvé par notre banc : 4 chiffres impossibles t4, quand le Coach en est à pointing)
- `071900006200170003040006000418000000090000030000000718000500090800093001300001870` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0101 Locked Candidate Type 2 d=4 ; motif trouvé par notre banc : 4 chiffres impossibles t1, quand le Coach en est à pointing)
- `710060080000005106000008700620000008904000307800000029009800000305700000070030061` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0101 Locked Candidate Type 2 d=4 ; motif trouvé par notre banc : 4 chiffres impossibles t1, quand le Coach en est à pointing)

**Recherche.** 126 quatuors. **Coût non mesuré jusqu'au bout** : l'essai dépasse le temps donné. Trop lent pour le contrat en l'état : exiger au moins 6 cases dans P, ou le mettre juste avant le dernier recours.

**Intérêt : grilles extrêmes** ; explication longue.

## C3. Aile brisée (Broken Wing, Guardians, Broken Loop) — `brokenWing`

**Statut : À AJOUTER** (raccourci lisible ; souvent trouvé autrement par une chaîne X groupée).

**Définition.** Un chiffre d. Une boucle fermée d'un nombre impair de places (5, 7 ou 9), chacune voyant la suivante par une zone choisie. Gardiens : toutes les autres places de d dans ces zones. Une place de la boucle qui est aussi dans une autre zone de la boucle compte comme gardien de cette zone.

**Conclusions.** Un gardien au moins est vrai : G2. Un seul gardien : le placer. Tous les gardiens dans une zone : retirer d du reste de cette zone, boucle comprise. G5.

**Preuve.** Sans gardien vrai, chaque zone de liaison n'aurait que ses deux places de boucle, donc exactement une vraie : vrai et faux alterneraient sur une boucle impaire. Impossible. ∎

**Source.** https://www.sudokuwiki.org/Guardians (lu), qui l'a retirée de ses techniques actives. Broken Wing : idée de Rod Hagglund (non lu).

**Graines** : 12 dans `tools/coach/graines-sources.txt`, clé `brokenWing` (12 publiee). Une grille peut avoir deux usages. Les premières :

- `000800000003900070900036000050010600000002800700500039300000080860004000092700100` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Broken Loop Type 2)
- `005004003004005790730000045000000100000049000390061450010502800042006000803000000` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Broken Loop Type 1)
- `008057600000000007040903000070590040900000001020084070000409010200000000003870500` (publiee) https://www.sudokuwiki.org/Guardians
- `020030070040871020000000000008000400270106085100000002600457008000000000010329050` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Broken Loop Type 2)
- `020058700000001004000000520008040050210090008007060090000000630000006001060015900` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Broken Loop Type 1)

**Recherche.** Par chiffre, boucles de 5 puis 7, au plus 4 gardiens, liaison = zone commune où d a le moins de places. Coût mesuré sur 14821 états, Mac chargé : moyenne 12,68 ms, pire 233,3 ms.

**Intérêt : assez fréquente**, plus parlante qu'une chaîne.

---

# Famille D. Exocets

## D0. Le lemme commun

**Décor.** Une bande (trois lignes, ou trois colonnes en tournant la grille). **Base** : deux cases vides d'une même ligne L et d'un même bloc b ; D = leurs candidats, 3 ou 4 chiffres. **Rangées de croisement** : trois colonnes, la troisième colonne du bloc b (celle qui n'a pas de case de base), et une dans chacun des deux autres blocs. **S** : les cases de ces trois colonnes hors de la bande (18 cases). **Cibles** : deux cases vides de ces trois colonnes.

**Condition C.** Dans les trois colonnes, une fois enlevées les cibles, les cases vues par toute la base (ligne L et bloc b) et les cases sans aucun chiffre de D, chaque chiffre de D ne peut aller **que deux fois au plus** (cases deux à deux non vues ; compter aussi les cases déjà remplies).

**Lemme.** Chaque chiffre vrai de la base est dans une cible. Il y a deux chiffres et deux cibles : elles en prennent un chacune, et **les cibles contiennent exactement les deux chiffres de la base**.

*Preuve.* Un chiffre p vrai dans la base occupe chacune des trois colonnes, donc trois cases. La ligne L et le bloc b lui sont fermés. Il lui reste au plus deux places hors des cibles : il est donc au moins dans une cible. Les deux chiffres de la base sont différents et chaque cible n'en prend qu'un. ∎ La preuve **ne dit rien de la position des cibles** : c'est pourquoi elle vaut pour toutes les formes ci-dessous.

**Conclusions prouvées**, communes à toutes les formes :
- E1. Retirer d'une cible tout chiffre hors de D.
- E2. Un chiffre p en cible t demande deux autres places, hors des cibles, qui ne voient pas t et ne se voient pas. S'il ne les a pas, retirer p de t.
- E3. Garder les couples (p en cible 1, q en cible 2, p ≠ q) compatibles avec la base ; retirer des cibles et de la base ce qui n'apparaît dans aucun couple.
- E4. Un chiffre p dont on sait qu'il est vrai dans la base est faux partout où il empêcherait ses deux places hors cible, et dans toute case qui voit les deux cases de base, ou les deux cibles.

## D1. Exocet à cibles alignées, ou dans des positions libres — `exocet` (à élargir)

**Statut : À AJOUTER dans la technique existante.** Le Coach demande une cible sur CHACUNE des deux autres lignes de la bande (forme « diagonale »). La source décrit aussi la forme **alignée** : les deux cibles sur la même ligne, leurs compagnes sur l'autre.

**Définition.** D0, cibles dans la bande, une par bloc voisin ; les autres cases de la bande sur les colonnes de croisement n'ont aucun chiffre de D. Aucune condition sur les lignes.

**Conclusions** : E1 à E3. **Miroirs**, forme alignée comme diagonale : le chiffre de la cible 1 (bloc b1) doit aussi être dans l'autre bloc b2 ; il n'y est ni sur L, ni dans la colonne de croisement de b2 (elle ne reçoit de D que la cible 2, prise par l'autre chiffre), ni sur la ligne de la cible 1. Il est donc dans l'une des deux cases restantes de b2. Si aucune ne peut le prendre, le retirer de la cible 1.

**Source.** David P Bird, « JExocet Compendium », http://forum.enjoysudoku.com/jexocet-compendium-t32370.html, pièce jointe 02 v2b (lu : sections 1 à 6).

**Graines** : 8 dans `tools/coach/graines-sources.txt`, clé `exocetAligne` (8 presente). Une grille peut avoir deux usages. Les premières :

- `000000000000493027900007400053700000100030006000009780007300002490586000000000000` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0201 Naked Triple d=168 ; motif trouvé par notre banc : Exocet aligné, quand le Coach en est à hiddenPair)
- `000000620706030009040609710008400000100000007000008400052806030800090504061000000` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0100 Locked Candidate Type 1 d=3 ; motif trouvé par notre banc : Exocet cibles même bloc, quand le Coach en est à pointing)
- `007038000020000040090700300000005001001280003008070600006590002100000970950000000` (presente) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (publiée pour : Anonymous Deadly Pattern Type 2 ; motif trouvé par notre banc : Exocet cibles même bloc, quand le Coach en est à pointing)
- `009030008000007000024001300000065480200089005040000000000000106300600800010090000` (presente) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (publiée pour : Anonymous Deadly Pattern Type 4 ; motif trouvé par notre banc : Exocet aligné, quand le Coach en est à pointing)
- `201000000000500007047020090006109002000807000900206800010080240500003000000000903` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0210 Hidden Pair d=36 ; motif trouvé par notre banc : Exocet aligné, quand le Coach en est à nakedPair)

**Recherche.** La boucle existante, avec les quatre positions de cibles au lieu de deux. Coût mesuré sur 14821 états, Mac chargé : moyenne 0,81 ms, pire 85,7 ms.

**Intérêt : grilles extrêmes.** champagne en trouve dans 20 952 de ses 30 000 grilles les plus dures, toutes formes comprises.

## D2. Exocet Senior — `seniorExocet`

**Statut : À AJOUTER.**

**Définition.** D0, mais une cible (ou les deux) est dans S, hors de la bande. Dans la bande, une seule case (ou aucune) des colonnes de croisement, hors L et b, peut prendre un chiffre de D.

**Conclusions** : E1 à E4. **Pas les miroirs**, qui supposent les deux cibles dans la bande.

**Preuve** : D0.

**Source.** Idée de blue, http://forum.enjoysudoku.com/post227431.html (non lu), reprise dans la pièce 14 du Compendium (lu). https://github.com/kyoyama-kazusa/Sudoku/blob/main/docs/tutorial/exocet/07-senior-exocet.md (lu).

**Graines** : 8 dans `tools/coach/graines-sources.txt`, clé `seniorExocet` (1 publiee, 2 bloquee, 6 presente). Une grille peut avoir deux usages. Les premières :

- `007000098600900700500000600000030040020001009006500000000004010000020003008700900` (publiee+bloquee) http://forum.enjoysudoku.com/download/file.php?id=296
- `001000070390000800800100900009300700000042060200000004003700600000010050050006007` (bloquee) http://forum.enjoysudoku.com/download/file.php?id=294 (publiée pour : j12 ; motif trouvé par notre banc : Exocet Senior)
- `000000000001902060000006790902000600370000950005000004140003005709024000000800000` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0400 Skyscraper d=1 ; motif trouvé par notre banc : Exocet Senior, quand le Coach en est à skyscraper)
- `000004025901003740000000000600070490000930510008000000003000102400702000000000000` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0111-1 Locked Triple d=247 ; motif trouvé par notre banc : Exocet Senior, quand le Coach en est à pointing)
- `000007020000008370900000006017030240030104060084020130300000002051900000090300000` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0402 Empty Rectangle d=4 ; motif trouvé par notre banc : Exocet Senior, quand le Coach en est à pointing)

**Recherche.** Quand la bande n'offre qu'une cible, essayer comme seconde les cases de S qui portent tous les chiffres pour lesquels S dépasse deux places. Voir D1 pour le temps.

**Intérêt : grilles extrêmes.**

## D3. Double Exocet — `doubleExocet`

**Statut : À AJOUTER, version restreinte.**

**Définition.** Deux Exocets (D1) de la même bande, avec les mêmes trois colonnes de croisement et le même D de **quatre** chiffres ; bases sur deux lignes et dans deux blocs différents ; cibles toutes différentes ; et **chaque cible de l'un voit les deux cases de base de l'autre** (pour l'un des deux au moins).

**Lemme.** Les deux bases contiennent à elles deux les quatre chiffres de D, chacun une fois. *Preuve.* Chaque chiffre vrai de la base 1 est dans une cible 1, qui voit toute la base 2 : il n'est donc pas dans la base 2. Deux chiffres et deux autres, sur quatre. ∎

**Conclusions prouvées.** Pour chaque d de D :
- toute case hors des quatre cases de base qui voit toutes celles qui peuvent avoir d : retirer d ;
- toute case qui voit toutes les cibles (parmi les quatre) pouvant avoir d : retirer d ;
- d est vrai deux fois dans S : toute case hors de S où d empêcherait ces deux places : retirer d (c'est la règle des « lignes de couverture ») ;
- E1 à E3 sur chaque Exocet.

**Non repris.** SudokuWiki accepte des cas où les compagnes portent des chiffres de D (question d'un lecteur, sans réponse de l'auteur). Non démontré : ne pas coder. Les doubles à base commune partielle (JE3) : non étudiés.

**Source.** https://www.sudokuwiki.org/Double_Exocet (lu). Compendium, pièce 02, section 8 (titres lus, texte non lu). http://forum.enjoysudoku.com/exotic-patterns-a-resume-t30508.html (partiel : 4 954 doubles sur 30 000 grilles).

**Graines** : 5 dans `tools/coach/graines-sources.txt`, clé `doubleExocet` (2 publiee, 5 bloquee, 5 presente). Une grille peut avoir deux usages. Les premières :

- `001000096000100000570000100007980600006700500400000030005608900000020000000001000` (bloquee+presente) http://forum.enjoysudoku.com/post250590.html (publiée pour : senior ; motif trouvé par notre banc : Exocet double)
- `002030000000000300730009005000005600590800003061090000000008040000007800870050006` (publiee+bloquee+presente) https://www.sudokuwiki.org/Double_Exocet
- `005000037000050010410000500001000706004010300300806000000309000003040100200100000` (bloquee+presente) http://forum.enjoysudoku.com/download/file.php?id=705 (publiée pour : j09 ; motif trouvé par notre banc : Exocet double)
- `090000030200000000003010907006000000000060370000108006008030001007080003000400050` (publiee+bloquee+presente) https://www.sudokuwiki.org/Double_Exocet
- `100000080007100006090000050005600007001704005000000340570200000000000002002061000` (bloquee+presente) http://forum.enjoysudoku.com/exotic-patterns-a-resume-t30508.html (publiée pour : resume ; motif trouvé par notre banc : Exocet double)

**Recherche.** Garder tous les Exocets d'une bande, comparer deux à deux. Voir D1.

**Intérêt : grilles extrêmes**, mais très puissant.

## D4. Exocet à une cible (JE1) et chiffre joker — `singleTargetExocet`

**Statut : À AJOUTER APRÈS D1 et D2.**

**Définition.** D0, mais une seule case t des colonnes de croisement, hors L et b, peut prendre des chiffres de D dans la bande. D = D' ∪ {w} : les chiffres de D' ont au plus deux places possibles dans S ; w, le joker, peut en avoir trois.

**Conclusions.** w est vrai dans la base, et t prend un chiffre de D'. Donc : retirer w de t et de toute case qui voit les deux cases de base ; retirer de t tout chiffre hors de D' ; retirer w de toute case qui empêcherait ses trois places dans S.

**Preuve.** Un chiffre vrai de D' a besoin de t (D0). Un seul peut y être : l'autre chiffre de la base est donc w. L'autre, dans D', est en t. w occupe les trois colonnes ; dans la bande seule t lui reste, et elle est prise : ses trois places sont dans S. ∎ (S'il y a deux jokers ou plus, on sait seulement que l'un d'eux est vrai.)

**Source.** Compendium, pièce 12 (lu, un exemple).

**Graines** : 8 dans `tools/coach/graines-sources.txt`, clé `singleTargetExocet` (1 publiee, 1 bloquee, 7 presente). Une grille peut avoir deux usages. Les premières :

- `001000070390000800800100900009300700000042060200000004003700600000010050050006007` (publiee+bloquee) http://forum.enjoysudoku.com/download/file.php?id=294
- `000000031904000000000508209609300040005010800040005602106207000000000106530000000` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0210 Hidden Pair d=14 ; motif trouvé par notre banc : Exocet à une cible, quand le Coach en est à pointing)
- `000007060030000000709200000000001240008000003000620510005100400047900020002406100` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 03221 Siamese Sashimi Jellyfish d=8 ; motif trouvé par notre banc : Exocet à une cible, quand le Coach en est à hiddenPair)
- `000070040000040100100002000050030900900000024000000300030800090805204006690001000` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0200 Naked Pair d=24 ; motif trouvé par notre banc : Exocet à une cible, quand le Coach en est à nakedPair)
- `000120000240308010000004070024003800500000004009400320010700000080501049000062000` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0904-2 Death Blossom d=67 ; motif trouvé par notre banc : Exocet à une cible, quand le Coach en est à nakedPair)

**Recherche.** Même boucle. **Intérêt : grilles extrêmes, rare.** Non essayé par notre banc.

## D5. Autres Exocets

| Technique | Statut | Raison |
|---|---|---|
| JE+ (une cible = deux cases, dont un chiffre hors de D enfermé) | À AJOUTER dans D1 si le lot en a le temps | Les deux cases d'une colonne de croisement hors L contiennent un chiffre x ∉ D, enfermé là (dans la colonne ou le bloc) : elles ne prennent donc qu'un chiffre de D, et le lemme D0 vaut avec « deux cibles » = deux paires. Conclusion : ces deux cases ne gardent que D ∪ {x}. Prouvé ci-contre, non essayé. Compendium pièce 02 §1 et §7 (partiel). |
| Presque Exocet (Almost JE) | À AJOUTER PLUS TARD, comme G5 | Une seule place o gêne la condition C. Ou o est vraie, ou l'Exocet est juste : ce que les deux cas excluent est faux. Même code que `krakenFish`. Compendium pièce 09 (grilles lues, texte non lu). |
| Membre enfermé (Locked Member) | À AJOUTER PLUS TARD | Pièce 13 (grilles lues, démonstration non lue). |
| Paires de base incompatibles | À AJOUTER PLUS TARD | Unicité : deux chiffres de base qui formeraient un rectangle mortel quoi qu'il arrive. Définition lue (pièce 02 §6), démonstration non refaite. |
| Weak Exocet | **NE PAS AJOUTER** | Huit conditions très particulières ; la source dit elle-même ne pas savoir la démontrer dans sa page et renvoie à des fils Baidu. **Je n'ai pas pu la prouver.** https://github.com/kyoyama-kazusa/Sudoku/blob/main/docs/tutorial/exocet/12-weak-exocet/01-the-first-view-of-weak-exocet.md (lu). |
| Exocet Franken / Mutant (Complex) | NE PAS AJOUTER pour l'instant | Croisements avec des blocs : le lemme D0 ne s'applique pas tel quel. Pages repérées, non lues. |
| Exocet + boucle SK | NE PAS AJOUTER | L'auteur a dû réécrire son texte après une conjecture fausse (message du 18/03/2017). |

**Graines** : 11 dans `tools/coach/graines-sources.txt`, clé `exocetAutres` (11 publiee). Une grille peut avoir deux usages. Les premières :

- `000090008670000900500700000007600800100804002000030040000080004020001000806900500` (publiee) http://forum.enjoysudoku.com/download/file.php?id=705 (presque Exocet)
- `003900081010030070600000300000400050006080900520700000000200004960000000007010800` (publiee) http://forum.enjoysudoku.com/download/file.php?id=515 (membre enfermé)
- `005000031000050000460001500000062300200800010006000420100600000004030000070109000` (publiee) http://forum.enjoysudoku.com/download/file.php?id=705 (presque Exocet)
- `005000037000050010410000500001000706004010300300806000000309000003040100200100000` (publiee) http://forum.enjoysudoku.com/download/file.php?id=705 (presque Exocet)
- `005007042200050007300000500000600090003020700104073056000000001000008000002030400` (publiee) http://forum.enjoysudoku.com/download/file.php?id=705 (presque Exocet)

---

# Famille E. Comptage et ensembles

## E1. Ensemble réparti (Distributed Disjoint Subset) — `disjointSubset`

**Statut : À AJOUTER.** Il généralise Sue de Coq (deux zones) à autant de zones qu'on veut.

**Définition.** N cases vides, qui ne tiennent pas toutes dans une zone, et exactement N chiffres en tout. Pour CHAQUE chiffre, toutes ses places dans le groupe se voient deux à deux (elles tiennent dans une même zone).

**Conclusion.** Pour chaque chiffre d du groupe : retirer d de toute case hors du groupe qui voit toutes les places de d dans le groupe.

**Preuve.** 0.4 avec m(d) = 1 partout : S = N, chaque chiffre est utilisé exactement une fois. ∎

**Cas particuliers à nommer** (même recherche) :
- **3D Sue de Coq** : un bloc, une ligne et une colonne qui le traversent. Aucun texte lu ; c'est un cas de cette définition.
- **Paires et triplets presque verrouillés** (Almost Locked Pair / Triple, Almost Locked Candidates) : voir E3.
- **Chaînes XY jumelles** (Twinned XY-Chains) : six cases en 2 × 3, six chiffres. https://www.sudokuwiki.org/Twinned_XY_Chains (lu).
- **Triplet à distance** (Remote Triplet) : trois cases, trois chiffres, dont deux ne se voient pas mais sont différentes pour une autre raison. Le terme apparaît sous la plume de blue, qui dit ne pas savoir s'il existait : http://forum.enjoysudoku.com/post283911.html (partiel). Pas de définition générale : NE PAS AJOUTER seul.

**Source.** Obi-Wahn, 11/05/2007, http://forum.enjoysudoku.com/distributed-disjoint-subsets-t5423.html (lu, premier message) : plus de 300 grilles sur 100 000 tirées au hasard.

**Graines** : 11 dans `tools/coach/graines-sources.txt`, clé `disjointSubset` (11 publiee). Une grille peut avoir deux usages. Les premières :

- `000004000090000050810009000000400700000205109063000008040003000907006000000800035` (publiee) http://forum.enjoysudoku.com/distributed-disjoint-subsets-t5423.html
- `004008300020000009168050020500007000030100057009000001600089100000700002000600000` (publiee) http://forum.enjoysudoku.com/distributed-disjoint-subsets-t5423.html
- `008000750007103008000400300000900070000300800020001005370009000100000006500000400` (publiee) http://forum.enjoysudoku.com/distributed-disjoint-subsets-t5423.html
- `030009005000000000080600030400200000000000100219000060603000720000300001000450800` (publiee) http://forum.enjoysudoku.com/distributed-disjoint-subsets-t5423.html
- `070000000900000104103070920009000300200100005010028000000005090700040050080000006` (publiee) http://forum.enjoysudoku.com/distributed-disjoint-subsets-t5423.html

**Recherche.** Choisir les cases dans l'ordre croissant, en gardant le nombre de chiffres ≤ N max ; tester à chaque taille. N = 4 et 5 : **Coût non mesuré jusqu'au bout** : l'essai dépasse le temps donné. **Trop lent pour le contrat.** Pistes : n'étendre qu'avec une case qui partage un chiffre avec le groupe ; exiger que chaque chiffre reste dans une zone (coupe dès le deuxième chiffre dispersé) ; ce dernier point suffit pour E1 mais pas pour E2.

**Intérêt : fréquente**, et simple à expliquer : « autant de cases que de chiffres, chacun une seule fois ».

## E2. Comptage de sous-ensemble (Subset Counting, Extended Subset Principle, Fit Ring, Fat Ring) — `subsetCount`

**Statut : À AJOUTER.**

**Définition.** 0.4 : N cases, S = somme des m(d), avec m(d) ≤ 2 en pratique, S = N ou N + 1.

**Conclusions.** La règle de 0.4. Noms :
- S = N, un m(d) = 2 : « compte juste » ;
- N chiffres, un seul avec m(z) = 2 (S = N + 1) : **ESP**. Alors z est au moins une fois dans le groupe : retirer z des cases qui voient toutes ses places. C'est aussi la règle des ailes XYZ, WXYZ, VWXYZ et des « BARN ».
- **Fit Ring, Fat Ring** : une ligne et une colonne, N ≤ 9 cases, chaque chiffre au plus une fois, ou deux fois mais relié par un lien fort dans un autre bloc : ce lien ramène m(z) à 1. Extension : si z a deux places possibles p et q dans le groupe et que, dans une zone hors du groupe, toutes les places de z voient p ou q, alors p et q ne sont pas toutes deux vraies : compter m(z) = 1. *Preuve* : sinon cette zone n'aurait plus de z. ∎ Définition lue dans les commentaires de https://github.com/kyoyama-kazusa/Sudoku/blob/main/src/Sudoku.Analytics/Analytics/StepSearchers/Wings/FatRingStepSearcher.cs.
- **XYZ-Ring** : la même extension pour une aile XYZ. Alors S = N : retirer aussi x et y des zones qu'ils occupent, et z autour. Commentaires de `XyzRingStepSearcher.cs` (lus) ; fil http://forum.enjoysudoku.com/xyz-ring-t42209-30.html (extrait).

**Preuve** : 0.4.

**Source.** https://github.com/kyoyama-kazusa/Sudoku/blob/main/docs/tutorial/full-marking-techniques/12-extended-subset-principle.md (lu). Subset Counting : Sudopedia (non lu).

**Graines** : 10 dans `tools/coach/graines-sources.txt`, clé `subsetCount` (10 publiee). Une grille peut avoir deux usages. Les premières :

- `000000008072540000003201500084005230000780000019003780007802400048610000000000002` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Fat Ring)
- `002400050700060408009001060100000800036000040050000007003070506000510000000002070` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Fat Ring)
- `004200387000000090008179420009026008400890750000400000500000000020000000007000902` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Fat Ring)
- `007008600000200080500000130060850200000100390300000000204560000019020050000000000` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Fat Ring)
- `040002785000000049000900201001030004706549000200080500005021000000000003100790000` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Fat Ring)

**Recherche.** Celle de E1, avec une tolérance de 1. Mêmes remarques de coût. S = N + 1 est presque toujours déjà trouvé par `alsXZ` ou `alignedPair` : ne chercher que les groupes répartis sur trois zones ou plus.

**Intérêt : S = N, rare et utile ; S = N + 1, fréquente mais redondante.**

## E3. Paire et triplet presque verrouillés (Almost Locked Pair / Triple) — `almostLockedPair`

**Statut : À AJOUTER** (simple, lisible, utile dès le niveau difficile).

**Définition.** Une rangée u et un bloc b qui se croisent en I (trois cases). n = 2 ou 3. T = n chiffres.
- A = n − 1 cases vides de u hors de b, dont tous les candidats sont dans T ;
- les places des chiffres de T dans b hors de I tiennent dans n − 1 cases Q.

**Conclusions.** Retirer T des autres cases de u hors de b (hors de A). Retirer de Q tout chiffre hors de T.

**Preuve.** A prend n − 1 chiffres de T ; un seul, t, reste pour la rangée, donc I contient au plus t. Dans b, les n chiffres de T sont dans I ou dans Q : n − 1 au moins sont dans Q, qui n'a que n − 1 cases. Q est donc rempli par T, et le dernier chiffre de T est dans I : c'est t (les autres sont déjà dans u par A). La rangée u a donc tous ses chiffres de T dans A et I. ∎

La forme miroir (rôles de u et b échangés) est vraie par la même preuve.

**Source.** « Almost Locked Candidates », http://sudopedia.enjoysudoku.com/Almost_Locked_Candidates.html (non lu) ; nom cité dans http://forum.enjoysudoku.com/list-of-acronyms-t37137.html (lu). Définition et preuve écrites ici.

**Graines** : 8 dans `tools/coach/graines-sources.txt`, clé `almostLockedPair` (8 presente). Une grille peut avoir deux usages. Les premières :

- `000052004960140020300000000003405800000001006800060000000007530100000007090000400` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 03411 Siamese Finned Franken Swordfish d=9 ; motif trouvé par notre banc : Presque verrouillé 2, quand le Coach en est à alsXZ)
- `000390072003000095970005300000000000090100200307048010069000050030009820508700040` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0341 Finned Franken Swordfish d=6 ; motif trouvé par notre banc : Presque verrouillé 2, quand le Coach en est à alsXZ)
- `002304010537090000000000000010003002025908430800600050000000000000080794090407300` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0321 Sashimi Swordfish d=6 ; motif trouvé par notre banc : Presque verrouillé 2, quand le Coach en est à wxyzWing)
- `050001600306002000009300204004530182000804000805120400601005300000600901007210046` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0341 Finned Franken Swordfish d=8 ; motif trouvé par notre banc : Presque verrouillé 2, quand le Coach en est à sueDeCoq)
- `300008007070095000049700080850000000006000900000000034010004870000170020500200001` (presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0312 Finned Jellyfish d=6 ; motif trouvé par notre banc : Presque verrouillé 2, quand le Coach en est à wxyzWing)

**Recherche.** 54 couples rangée-bloc × (sous-ensembles de 1 ou 2 cases). Négligeable. Non essayé par notre banc.

**Intérêt : fréquente.**

## E4. Exclusion alignée par trois (Aligned Triple Exclusion) et Subset Exclusion — `alignedTriple`

**Statut : À AJOUTER, faible priorité.**

**Définition.** Trois cases p, q, r (chacune voit au moins une des autres, ou un même ensemble). On essaie tous les triplets de chiffres. Un triplet est impossible si : deux cases qui se voient ont le même chiffre ; ou un ensemble presque verrouillé de N cases (N + 1 chiffres), sans p, q ni r, perd deux de ses chiffres ou plus ; ou une case perd tous ses candidats.

**Conclusion.** Un chiffre d'une des trois cases qui n'apparaît dans aucun triplet possible est faux.

**Preuve.** La solution donne un triplet, et il n'est pas impossible. ∎ (L'ensemble perd un chiffre x si p, q ou r qui vaut x voit toutes ses places de x.)

**Source.** https://www.sudokuwiki.org/Aligned_Pair_Exclusion (partiel, pour les paires). Triplets : http://forum.enjoysudoku.com/post283501.html (non lu). HoDoKu réserve les codes 1001 et 1002 sans aucun exemple.

**Graines : aucune.** Ni grille publiée lue, ni sortie dans notre banc.

**Recherche.** Jusqu'à 125 triplets par trio de cases, des milliers de trios : prévoir 100 ms ou plus. Limiter aux trios dans une même bande et aux cases d'au plus 4 candidats.

**Intérêt : faible.** Explication longue, presque toujours remplaçable par `alignedPair`, une chaîne d'ALS ou un filet.

## E5. Autres comptages

| Technique | Statut | Raison |
|---|---|---|
| Domino Loop, Virus Loop (V loop) | <<S:domino>> | 16 cases en 8 paires autour de quatre blocs ; les liens partagent 2-2 ou 1-3 chiffres. C'est 0.4 avec N = 16. Preuve : chaque case prend un chiffre ; chaque chiffre d'un lien est au plus une fois dans la zone du lien ; si le total des liens vaut 16, tous servent. http://forum.enjoysudoku.com/domino-loops-sk-loops-beyond-t32789.html (partiel), http://forum.enjoysudoku.com/exotic-patterns-a-resume-t30508.html (partiel). |
| Multi-fish (« requin ») | <<S:multifish>> | Même principe vu par les chiffres ; dual des ensembles multi-secteurs. Le Coach n'essaie que lignes × colonnes. |
| MSLS avec blocs (irrégulier) | NE PAS AJOUTER | Non lu. Vrai par 0.4 quand le compte tombe juste, mais pas de recherche lisible. |
| Combined Overlapping ALS (CoALS) | DÉJÀ COUVERTE en pratique | Deux ensembles presque verrouillés qui se recouvrent. http://forum.enjoysudoku.com/combined-overlapping-almost-locked-sets-rule-coals-t4863.html (partiel). Nos `lockedSets` acceptent le recouvrement ; le reste relève de E2. **Énoncé de l'auteur non redémontré ici.** |
| Empty Rectangle Intersection Pair (ERIP) | VARIANTE À NOMMER de `groupedAIC` (boucle) | Voir E6. |
| Quantum / Pseudo-Naked Set | NE PAS AJOUTER | Noms cités dans la liste d'acronymes, fils non lus. |

## E6. ERIP — nom à lire dans une boucle

**Définition.** x et y, cases à deux candidats {a, b}, dans deux blocs sans rangée commune ; le bloc B croise la ligne de x et la colonne de y (ou l'inverse) ; dans B, a et b n'ont de place que sur cette ligne et cette colonne. z = leur croisement.

**Conclusions.** x et y sont différents ; retirer a et b de z, du reste de la ligne de x hors de B, du reste de la colonne de y hors de B, et des cases qui voient x et y.

**Preuve.** Si x = y = a, a n'est plus ni sur la ligne ni sur la colonne dans B : plus de place. Même chose pour b. Donc x ≠ y. Si x = a, y = b : dans B, a est sur la colonne et b sur la ligne, aucun en z. La ligne a son a en x et son b dans B, la colonne l'inverse. ∎ C'est la boucle groupée a(x) – a(ligne∩B) = a(col∩B) – a(y) = b(y) – b(col∩B) = b(ligne∩B) – b(x) = a(x).

**Reconnaître** : boucle `groupedAIC` de huit maillons, deux chiffres, deux liens forts « case » et deux liens forts « bloc » du même bloc. **Source** : code et commentaires de `EmptyRectangleIntersectionPairStepSearcher.cs` de Sudoku Studio (lus). Aucune grille publiée trouvée sous ce nom.

---

# Famille F. Poissons

## F1. Poisson Franken et Mutant de taille 4, nageoires internes, cannibalisme — `complexFish`

**Statut : À AJOUTER.** Le Coach a Franken et Mutant de taille 2 et 3, bases sans case commune, retraits hors des bases.

**Définition, conclusions, preuve** : 0.5. Noms :
- **Franken** : bases = lignes et blocs, couvertures = colonnes et blocs (ou l'inverse), au moins un bloc ;
- **Mutant** : toutes les autres combinaisons ;
- **nageoire interne (endo-fin)** : case contenue dans deux bases et une seule couverture (ou plus de bases que de couvertures) ;
- **cannibale** : retrait dans une case de base couverte deux fois.

**Attention.** Si deux bases se recouvrent, la règle « bases sans case commune » disparaît, mais la case commune devient une nageoire dès qu'elle n'est pas couverte autant de fois.

**Source.** http://forum.enjoysudoku.com/the-ultimate-fish-guide-t4993.html (non lu, référence). HoDoKu, `reglib-1.3.txt`, codes 0332, 0342, 0362 à 0364 (états et retraits lus). Preuve écrite ici.

**Graines** : 12 dans `tools/coach/graines-sources.txt`, clé `complexFish` (12 publiee, 6 bloquee). Une grille peut avoir deux usages. Les premières :

- `000048000000010008600007500002001860700000401930000002100000340050000010004000006` (publiee+bloquee) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (0342 Finned Franken Jellyfish d=3)
- `003064100000000069090000530007000845150400000000300000000000010001805400600210008` (publiee+bloquee) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (0342 Finned Franken Jellyfish d=7)
- `007000800020003000008100000006400000500000601000076003400052010900040006000000302` (publiee+bloquee) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (0342 Finned Franken Jellyfish d=7)
- `050000080000000700040057031403002008900000400005800000020004007008739002000200300` (publiee+bloquee) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (0342 Finned Franken Jellyfish d=6)
- `060000028000067100007800000106500040080004500040300000000020900300075400001000000` (publiee+bloquee) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (03421 Siamese Finned Franken Jellyfish d=3)

**Recherche.** Franken 4 : Coût mesuré sur 1568 états, Mac chargé : moyenne 105,86 ms, pire 361,5 ms. Mutant 3 avec recouvrement : **Coût non mesuré jusqu'au bout** : l'essai dépasse le temps donné. **Trop lent pour le contrat.** Pistes : bases de 2 à 5 places ; arrêter dès que les cases non couvertes dépassent (couvertures restantes × 3 + nageoires) ; ordonner les couvertures par la première case non couverte (comme `mutantFish` actuel) ; se limiter aux chiffres qui ont au moins 12 places.

**Essai du moteur** : sur les 25 poissons de taille 4 ou plus de HoDoKu (codes 0332, 0342, 03421, 0362, 03621), 8 sont donnés au premier coup par `krakenFish`, une chaîne X groupée ou un rectangle vide ; tous les retraits finissent par être obtenus sans dépasser les chaînes forcées.

**Intérêt : rare et peu lisible.** Utile surtout pour la complétude ; un gabarit (H1) dit la même chose.

## F2. Autres poissons

| Technique | Statut | Raison |
|---|---|---|
| Squirmbag, Whale, Leviathan (tailles 5 à 7), avec ou sans nageoire | **NE PAS AJOUTER** | Poisson de base sans nageoire : si un chiffre a n rangées libres, k lignes couvertes par k colonnes équivalent à n − k colonnes couvertes par n − k lignes (les autres). Or n ≤ 9, donc l'un des deux a une taille ≤ 4. *Preuve* : les places des k lignes sont dans les k colonnes ; donc les n − k autres colonnes n'ont de places que dans les n − k autres lignes, et les retraits sont les mêmes. Avec nageoires, F1 et les chaînes prennent le relais. |
| Poisson siamois | VARIANTE À NOMMER | Deux poissons à nageoire de mêmes bases, donnés ensemble. Deux coups successifs suffisent : essai sur 19 cas HoDoKu, tous les retraits obtenus. |
| Kraken de taille 4 ou Franken | À AJOUTER en option | Remplacer « voit toutes les nageoires » par « chaque nageoire l'exclut par une chaîne » (G5). Code : boucle `krakenFish`, `size in 2...4`, plus les poissons de F1. Le type 2 de HoDoKu (toutes les places d'une couverture mènent à la même conclusion) est aussi vrai : une couverture contient d dans une place de base ou une nageoire… **non démontré ici, ne pas coder.** |
| Double cerf-volant, double rectangle vide | VARIANTE À NOMMER | Deux coups cousins. 17 cas HoDoKu, tous les retraits obtenus en deux coups. |
| Élimination par rectangle (Rectangle Elimination) | DÉJÀ COUVERTE | Citée par SudokuWiki et le podcast (page non lue). Forme décrite ailleurs : lien fort d'un chiffre et bloc qui se viderait, donc chaîne X groupée. |

---

# Famille G. Chaînes

## G0. Forçage par les gardiens d'un motif — `deadlyPatternChain`

**Statut : À AJOUTER.** Rassemble « Rectangle Forcing Chains », « BUG+n Forcing Chains », et G5 pour A1, A2, A3, A7, A9, A10, C1, C3, D5.

**Définition.** Un motif des familles A ou C, avec au plus 5 gardiens. Depuis chacun, une chaîne du graphe `everything` mène au même candidat faux (ou vrai).

**Preuve.** L'un des gardiens est vrai (chapitre du motif) ; chaque chaîne est une suite d'implications. ∎

**Recherche.** Dans `CoachBoard.forcing`, à côté de `tridagons(limit:)` et des nageoires : une liste de motifs `(gardiens, phrases, couleurs)`. Coût : celui des arbres, déjà calculés. **Dépend des lots A, C.** Prévoir pour cela que chaque lot expose une fonction qui rend ses motifs AVANT de chercher un retrait.

**Source.** README de Sudoku Studio (lu) ; pas de définition d'origine lue. États publiés : « Unique Rectangle + … », « Unique Loop + n », « BUG XZ Rule », « Tri-value Oddagon XZ Rule ».

**Graines** : 12 dans `tools/coach/graines-sources.txt`, clé `rectangleChaine` (12 publiee). Une grille peut avoir deux usages. Les premières :

- `000000001000002340005013602000070036000089400004600000012500060403100520560000100` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Tri-value Oddagon XZ Rule)
- `000000009036900050050270060048003000005007000000890006000000047067000820200005600` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Unique Rectangle Burred Subset)
- `000000020004000006010005400041000900500000000600700000102008040050009800903650000` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Unique Rectangle + 4X/2SL)
- `000007501040000000070340900104005070006090100030400205007062050000000090602500000` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Unique Loop + n / m SL)
- `000050080600009003090400700270004001006510000000300050007600300020030004900002000` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Unique Rectangle XYZ-Wing)

**Intérêt : fréquente** dès qu'on passe les techniques d'ailes.

## G1. Ailes nommées M, S, H, L, ALS-W — noms à lire dans une AIC

**Statut : VARIANTE À NOMMER.** Le moteur trouve ces chaînes (`aic`, `groupedAIC`, `alsAIC`). Il suffit d'un nom d'affichage lu dans les liens d'une chaîne ouverte de **trois liens forts et deux faibles** (ou deux liens forts pour S).

| Nom | Suite des liens forts (C = case à deux candidats, Z = zone à deux places) | Chiffres |
|---|---|---|
| W-Wing | C – Z – C | a=b, b=b, b=a (déjà `wWing`) |
| M-Wing | C – Z – Z avec retour au chiffre de départ | a=b, b=b, a=a |
| S-Wing | Z – C – Z | a=a, a=b, b=b |
| H-Wing | C – C – Z ou C – Z – Z selon les auteurs | trois chiffres |
| L-Wing | Z – Z – Z avec liens faibles dans les cases | a=a, b=b, c=c ou a |
| ALS-W-Wing | ALS – Z – ALS, même paire de chiffres | comme W |

**Preuve** : celle de toute AIC, déjà dans le moteur. **Doute** : les définitions de M, S, H et L varient selon les auteurs ; les fils d'origine (Hybrid Wings t34212, Local Wing t34685, Split Wing t30016, M-Wing post226942) **n'ont pas été lus** : ce tableau vient de la liste d'acronymes (lu, noms seulement) et de connaissances non vérifiées pour H et L. ALS-W-Wing : https://github.com/kyoyama-kazusa/Sudoku/blob/main/docs/tutorial/chain-theory/04-almost-locked-set-chain/02-named-almost-locked-set.md (lu). Le superviseur doit faire relire H et L avant d'afficher ces noms.

**Intérêt : fréquentes.** Aucune recherche nouvelle.

## G2. Paires à distance dans une bande (Chute Remote Pairs) — nom à lire

**Statut : VARIANTE À NOMMER de `wWing` groupée.**

**Définition.** Deux cases {a, b} dans la même bande, dans deux blocs et deux rangées différents. Y = les trois cases du troisième bloc situées sur la troisième rangée. Si a n'est ni candidat, ni posé dans Y, retirer b de toute case qui voit les deux. Si ni a ni b n'est dans Y, retirer les deux.

**Preuve.** Dans le troisième bloc, a est sur la rangée de l'une des deux cases (pas sur la troisième, Y) : cette case n'est pas a, elle vaut b. Une des deux vaut donc b. ∎ C'est la chaîne b = a – a(groupe) = a(groupe) – a = b : le lien fort est groupé, donc `groupedAIC` la trouve ; `wWing` ne la voit que si les groupes sont d'une seule case.

**Recommandation** : l'ajouter comme recherche directe, **en élargissant `wWing` aux liens forts groupés** : simple, fréquente, bien avant les chaînes.

**Source.** https://www.sudokuwiki.org/Chute_Remote_Pairs (lu) : 245 fois sur 2 000 grilles « tough ».

**Graines** : 12 dans `tools/coach/graines-sources.txt`, clé `chuteRemotePair` (12 publiee). Une grille peut avoir deux usages. Les premières :

- `000209000203000908900005010002000100100926004005000700060500009408000605000307000` (publiee) https://www.sudokuwiki.org/Chute_Remote_Pairs
- `000306000360000190008100000020009080900000005070400060000002600049000072000803000` (publiee) https://www.sudokuwiki.org/Chute_Remote_Pairs
- `000408000004060000080200605028006500700000004009300170205004090000090700000102000` (publiee) https://www.sudokuwiki.org/Chute_Remote_Pairs
- `000905000000000012060000050390050060000300004040060085030000090850010000000207000` (publiee) https://www.sudokuwiki.org/Chute_Remote_Pairs
- `003000800000060053200100000050000097007208300060000000000006005590010000001000908` (publiee) https://www.sudokuwiki.org/Chute_Remote_Pairs

**Intérêt : fréquente.**

## G3. Boucle à fleur (Blossom Loop) — `blossomLoop`

**Statut : À AJOUTER, dure.**

**Définition.** Un départ R où l'un des candidats a1 … ak est vrai (toutes les places d'un chiffre dans une zone, ou tous les candidats d'une case), k ≥ 3. Depuis chaque ai, une chaîne qui commence par un lien faible et finit par un lien fort mène à bi vrai. Les bi sont **deux à deux incompatibles** (même chiffre dans une même zone, ou même case).

**Conclusions.** Pour chaque lien faible de chaque branche, l'un des deux maillons est vrai, exactement : retirer tout candidat incompatible avec les deux. Même chose pour l'ensemble {b1 … bk} : retirer tout candidat incompatible avec chacun des bi. Pour un ensemble presque verrouillé traversé : ses autres chiffres sont tous utilisés.

**Preuve.** Un aj est vrai, donc bj est vrai, donc bi est faux pour tout i ≠ j. Sur la branche j, on lit la chaîne à l'endroit : dans chaque lien faible p – q, p est vrai et q faux. Sur une branche i ≠ j, on lit à l'envers à partir de bi faux : chaque lien fort donne son autre bout vrai, chaque lien faible q – p donne p faux et q vrai. Dans tous les cas, chaque lien faible a exactement un bout vrai. Et exactement un des bi est vrai. ∎ Avec k = 2, c'est une boucle ordinaire.

**Source.** https://github.com/kyoyama-kazusa/Sudoku/blob/main/docs/tutorial/construction/05-blossoming.md (partiel). **Aucune grille publiée trouvée en texte** (les exemples sont des images).

**Recherche.** Réutiliser les arbres de `forcing`. Pour chaque départ, chercher une zone ou une case qui contient un bout atteint par chaque branche. Coût estimé : celui de `unitForcingChain`. Dépend de rien.

**Intérêt : rare**, mais retraits nombreux.

## G4. Chaîne à nageoire (Finned Chain) — cas de G0

**Statut : À AJOUTER avec G0.** Une AIC ou une boucle où un lien fort est gâché par une seule place f. Si f est faux, la chaîne donne ses retraits ; si f est vrai, on garde ceux que f exclut (directement ou par une chaîne). *Preuve* : deux cas, une conclusion. Généralise les poissons à nageoire de taille 2. Source : README et un état publié (définition non lue).

**Graines** : 1 dans `tools/coach/graines-sources.txt`, clé `finnedChain` (1 publiee). Une grille peut avoir deux usages. Les premières :

- `000080000006502100080106030062000890900000007057000420030904050004801900000060000` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Finned Chain (+ 2URs))

## G5. Whips, g-whips, braids, chaînes dynamiques

**Statut : DÉJÀ COUVERTE en puissance, NE PAS AJOUTER sous ces noms.**

- Un **whip** part d'un candidat z supposé vrai et enchaîne « si celui-ci est faux, il ne reste dans cette case ou zone que celui-là », en oubliant les candidats déjà exclus par z ou par les maillons précédents, jusqu'à une case ou zone vide. Un **braid** permet à un maillon de dépendre de n'importe quel précédent. *Preuve* : raisonnement par l'absurde.
- `forcingChain` du Coach fait la même chose (supposer z, dérouler les singletons, arriver à une impossibilité) : tout whip ou braid est une telle suite de singletons. Berthier énonce l'équivalence braids = T&E(1) (énoncé connu, **texte non lu**).
- Les **chaînes dynamiques** de Sukaku Explainer ajoutent la même mémoire aux chaînes forcées ; `cellForcingNet`, `regionForcingNet`.
- *À étudier* : un whip court (3 à 5 maillons) est plus lisible qu'une preuve par l'absurde complète. Ce serait un meilleur texte pour `forcingChain`, pas une technique.

**Sources.** Liste d'acronymes, message de denis_berthier (lu) ; http://sudopedia.enjoysudoku.com/Oriented_Chains.html (non lu).

**Graines** : 9 dans `tools/coach/graines-sources.txt`, clé `whip` (9 publiee). Une grille peut avoir deux usages. Les premières :

- `003000950010040008800300020300780040060000002005600100100006070000800009070030200` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Whip)
- `003080070100000200080005006001800007090700400600040092010006030009400000000050004` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Whip)
- `010060000007200005600450070090003008000000900740100030000000006003070500100002080` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Whip)
- `010070050500200300002000004006000020070490001100000800000003006300120090020050700` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Whip)
- `020700009400000500001090020050002004006070008200100030080004600600200001000007090` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Whip)

## G6. Autres chaînes et coloriages

| Technique | Statut | Raison |
|---|---|---|
| Multi-Colors 1 et 2 | DÉJÀ COUVERTE | Deux coloriages A/a et B/b d'un chiffre ; si une place de A voit une place de B, « a ou b » est vrai. C'est une chaîne X. Essai sur les 4 cas HoDoKu : obtenus par `twoStringKite`, `skyscraper`, `claiming`. |
| Weak Colors, X-Colors, Equivalence Marks, GEM | NE PAS AJOUTER | Extensions du coloriage au-delà des liens forts ; remplacées par les chaînes forcées. HoDoKu réserve les codes sans aucun exemple. Pages non lues. |
| Double Implication Chain, Bidirectional Cycle | DÉJÀ COUVERTE | Autres noms d'une AIC et d'une boucle. |
| xyt, xyz, xyzt, nrc, nrct, nrcz, nrczt, t-whip, z-chain, W-whip, B-braid | NE PAS AJOUTER | Voir G5. |
| Digit / Nishio Forcing Chain | DÉJÀ COUVERTE | `contradictionChain`, `forcingChain`, et H1 pour un seul chiffre. |
| Bowman's Bingo, Tabling, Trial and Error, Brute Force | NE PAS AJOUTER | Méthodes d'essai, pas des motifs. |
| Technique des pistes (TDP) | NE PAS AJOUTER | Vocabulaire différent pour des chaînes forcées ; PDF non lu. |
| Chaînes avec rectangle évitable, avec AHS (ensemble caché presque verrouillé) | À AJOUTER en option dans le graphe | Lien fort AHS : dans une zone, n chiffres tiennent dans n + 1 cases ; si une de ces cases ne prend pas l'un des n chiffres… Démonstration à écrire par le lot ; pages repérées, non lues. |

---

# Famille H. Vue globale

## H1. Gabarits à un chiffre (Pattern Overlay, Templates) — `digitTemplates`

**Statut : À AJOUTER** (dernière technique à un chiffre, avant les chaînes à plusieurs chiffres trop longues, ou en dernier recours).

**Définition.** Un gabarit de d est un choix de neuf cases, une par ligne, par colonne et par bloc, qui contient tous les d posés et n'utilise que des places encore possibles.

**Conclusions.** Une place qui n'est dans aucun gabarit : retirer d. Une place qui est dans tous : placer d.

**Preuve.** Les neuf d de la solution forment un gabarit. ∎

**Remarque.** C'est tout ce qu'un chiffre seul peut donner : tous les poissons, l'aile brisée et les chaînes X en sont des cas. Bon outil de test pour F1 et C3 : **leurs retraits doivent être inclus dans ceux des gabarits**.

**Gabarits à deux ou trois chiffres combinés** (POM complet) : vrai aussi, mais sans explication lisible. NE PAS AJOUTER.

**Source.** HoDoKu, codes 1201 et 1202 (états lus) ; https://www.sudokuwiki.org/Pattern_Overlay (non lu).

**Graines** : 12 dans `tools/coach/graines-sources.txt`, clé `digitTemplates` (9 publiee, 3 bloquee, 3 presente). Une grille peut avoir deux usages. Les premières :

- `000048000000010008600007500002001860700000401930000002100000340050000010004000006` (bloquee+presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0342 Finned Franken Jellyfish d=3 ; motif trouvé par notre banc : Gabarits à un chiffre)
- `007000800020003000008100000006400000500000601000076003400052010900040006000000302` (bloquee+presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0342 Finned Franken Jellyfish d=7 ; motif trouvé par notre banc : Gabarits à un chiffre)
- `064000000000000002093080040000000709006000030010002086007008905008201000000049000` (bloquee+presente) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (publiée pour : 0341 Finned Franken Swordfish d=5 ; motif trouvé par notre banc : Gabarits à un chiffre)
- `000070010000000673008005000000510046100706009260094000000800700712000000040020000` (publiee) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (1201 Template Set d=7)
- `000308900009071000003000207910080000050000030000040096402000300000230700005409000` (publiee) https://hodoku.sourceforge.net/libraries/reglib-1.3.txt (1201 Template Set d=8)

**Recherche.** Parcours ligne par ligne avec masques de colonnes et de blocs. Coût mesuré sur 14821 états, Mac chargé : moyenne 0,15 ms, pire 17,2 ms.

**Phrases.** Montrer le chiffre seul ; expliquer pour la place retirée : « si le d était ici, … » et dérouler les places forcées jusqu'à la zone vide.

**Intérêt : moyenne.** Très utile au testeur.

## H2. Analyse des tresses (Braid Analysis) — `braidAnalysis`

**Statut : À AJOUTER, faible priorité.**

**Définition.** Une bande de trois lignes et trois blocs. Un chiffre y va une fois par bloc et une fois par ligne : il suit l'un des 6 parcours. Trois descendent (N : ligne r, r+1, r+2 en changeant de bloc) et trois montent (Z). Les trois chiffres d'une mini-ligne du premier bloc suivent 0, 1, 2 ou 3 fois N ; **ce nombre est le même pour les trois mini-lignes**.

**Conclusions.** Le nombre de chiffres par parcours N est p pour chacun des trois, et 3 − p pour chacun des Z. Si un parcours est plein, l'interdire aux autres chiffres ; si les chiffres possibles sont tout juste assez nombreux, les y fixer. Un chiffre fixé dans un parcours donne sa ligne dans chaque bloc : retirer ses autres places.

**Preuve.** x(r) = nombre de N partant de la mini-ligne r du bloc 1, donc 3 − x(r) de Z. La mini-ligne r du bloc 2 reçoit les N venus de r − 1 et les Z venus de r + 1 : x(r−1) + 3 − x(r+1) = 3 chiffres. Donc x(r−1) = x(r+1) pour tout r (indices modulo 3) : les trois sont égaux. ∎

**Source.** http://sudopedia.enjoysudoku.com/Braid_Analysis.html (lu). Sa page le dit : souvent le même résultat s'obtient plus simplement. Preuve écrite ici.

**Graines** : 8 dans `tools/coach/graines-sources.txt`, clé `braidAnalysis` (5 publiee, 2 bloquee, 1 presente). Une grille peut avoir deux usages. Les premières :

- `000000061000910008002800007003080020705000403060030700500008900800093000240000000` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Braid Analysis)
- `038001000000700902040008005906000040000010000050000801300800020504007000000300510` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Braid Analysis)
- `069000003700068400004570100000000520000040000025000000002059700001730004300000210` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Braid Analysis)
- `267000300000500620000700001739000000000407000000000573300005000074002000005000142` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Braid Analysis)
- `804900003900700020010400800000000154000000000351000000008004090090008002600003708` (publiee) https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt (Braid Analysis)

**Recherche.** 6 bandes × 4 valeurs de p, puis affectation des neuf chiffres : comptage simple, négligeable.

**Intérêt : faible en pratique**, idée belle et courte ; bon sujet de campagne. Non essayé par notre banc.

## H3. Égalité d'ensembles (Set Equivalence Theory, anneau de Phistomefel) — `setEquivalence`

**Statut : À AJOUTER en version limitée** (surtout pour l'explication et la campagne).

**Définition.** A et B, deux groupes de n zones chacun. **Les cases comptées plus de fois dans A que dans B, et celles comptées plus de fois dans B que dans A, contiennent exactement les mêmes chiffres, autant de fois chacun.**

**Preuve.** Chaque zone contient chaque chiffre une fois : A et B contiennent chacun n fois chaque chiffre, en comptant une case autant de fois qu'elle est couverte. Les parties communes s'annulent. ∎

**Anneau de Phistomefel** : A = lignes 3 et 7, colonnes 3 et 7 ; B = blocs 1, 3, 7, 9. Résultat à écrire avec soin : les 16 cases de l'anneau autour du bloc central (L3 et L7, C3 à C7 ; C3 et C7, L3 à L7) contiennent les mêmes chiffres que les 16 cases des quatre carrés 2 × 2 des coins (L1-2, L8-9 × C1-2, C8-9). *Vérification* : L3, L7, C3, C7 couvrent deux fois les quatre croisements L3C3, L3C7, L7C3, L7C7. Les quatre blocs couvrent une fois leurs 36 cases. Dans chaque bloc, la ligne et la colonne couvrent 5 cases, dont le croisement deux fois. Différence côté A : les cases des lignes 3 et 7 et des colonnes 3 et 7 hors des quatre blocs (12 cases), plus les quatre croisements : 16. Côté B : quatre cases par bloc : 16. ∎

**Conclusions.** Un chiffre absent d'un côté (ni posé, ni candidat) est absent de l'autre : le retirer. Un chiffre qui figure au moins k fois d'un côté doit garder k places de l'autre.

**Autres formes** : décaler les rangées (toute ligne d'une bande et toute colonne d'une bande conviennent) : 81 anneaux.

**Source.** mith dans http://forum.enjoysudoku.com/list-of-acronyms-t37137.html (lu : nom et idée) ; fil « Garam Masalas » t38403 (non lu). **Aucune grille classique publiée trouvée où elle est nécessaire** : elle sert surtout dans les variantes.

**Recherche.** 81 anneaux, deux ensembles de 16 cases, compter par chiffre. Négligeable. Mesurer combien de fois elle donne un retrait que rien de plus simple ne donne ; si c'est zéro, la garder comme leçon seulement.

**Intérêt : grilles construites et variantes.**

## H4. Loi des restes (Law of Leftovers)

**Statut : DÉJÀ COUVERTE** par `pointing` et `claiming`. En sudoku ordinaire, « les cases qui dépassent de deux lignes d'une bande égalent celles qui dépassent des blocs » : c'est H3 avec n ≤ 3, et ses retraits sont ceux des candidats verrouillés. Page https://github.com/kyoyama-kazusa/Sudoku/blob/main/docs/tutorial/partial-marking-technique/01-law-of-leftover.md (non lue).

---

# Table des lots

Temps mesurés sur Mac très chargé (charge 33 à 55), donc pessimistes. « Place » = avant ou après quelle étape de `CoachBoard.stages`.

| Lot | Techniques (chapitres) | Difficulté | Dépend de | Place conseillée |
|---|---|---|---|---|
| **L0 Gardiens** | Règles G1 à G4 de 0.3, partagées ; écrit par le superviseur, `guardians` du Coach n'a que G1 et « un seul chiffre » | simple | – | – |
| **L1 Rectangles** | A5 candidats manquants, A6 évitables 2 et 3 | simple | L0 | dans les étapes `uniqueRectangle…` et `avoidableRectangle` |
| **L2 Presque verrouillés** | E3 paire et triplet, G2 paires de bande (W-Wing groupée) | simple | – | E3 après `hiddenTriple` ; G2 après `wWing` |
| **L3 Boucles et BUG** | A1 boucle unique, A2 BUG Lite, A3 BUG+n | moyenne | L0 | A1 et A3 après `bugPlusOne` ; A2 après `extendedRectangle` |
| **L4 Rectangle étendu** | A4 | simple | L0 | étape existante |
| **L5 Symétrie** | B1, B2 | simple | – | juste après `nakedSingle` au premier coup, ou après les sous-ensembles |
| **L6 Chiffres posés** | A11 BUG inversé, A12 léger, A14 deux indices | simple | L0 | après `bugPlusOne` |
| **L7 Un chiffre** | C3 aile brisée, H1 gabarits | moyenne | – | C3 après `simpleColoring` ; H1 après `groupedXChain` |
| **L8 Comptage** | E1 ensemble réparti, E2 comptage, anneaux XYZ, Fit, Fat | **dure** (vitesse) | – | E1 après `sueDeCoq` ; E2 après `alsXZ` (grandes tailles) |
| **L9 Motifs impossibles** | C1 trois chiffres, C2 quatre chiffres | **dure** (phrases) | L0 | C1 avant `tridagon` pour 10 cases et plus ; C2 après `multiSector` |
| **L10 Exocets** | D1, D2, D3, puis D4 et JE+ | **dure** | – | étape `exocet` |
| **L11 Mortels rares** | A7 matrice, A9 Borescoper, A8 matrice moins une | moyenne | L0 | après `fireworkQuad` |
| **L12 Qiu** | A10 | **dure** (preuve) | L0 | avec L11 |
| **L13 Poissons complexes** | F1, puis Kraken de taille 4 | **dure** (vitesse) | L7 (H1 comme témoin) | après `mutantFish` |
| **L14 Gardiens en chaîne** | G0, G4 chaînes à nageoire, presque Exocet | **dure** | L1, L3, L4, L9, L10 | étape `forcing` |
| **L15 Boucle à fleur** | G3 | **dure** | – | avant `deathBlossom` |
| **L16 Vue globale** | H2 tresses, H3 égalité d'ensembles | moyenne | – | H2 après `hiddenQuad` ; H3 avec elle |
| **L17 Exclusion par trois** | E4 | moyenne | – | après `alignedPair` |
| **L18 Noms** | G1 ailes, E6 ERIP, siamois, doubles | simple | relecture de H et L | aucun ordre nouveau : `CoachBoard.name` |

## Ordre de réalisation conseillé

1. **L0, L1, L2, L18** : peu de code, techniques fréquentes, effet visible dès les niveaux moyens.
2. **L3, L4, L6, L5** : la famille unicité au complet, plus la symétrie pour la campagne.
3. **L7, L8** : lisibles et utiles ; H1 sert ensuite de témoin aux poissons.
4. **L10, L9** : grilles Légende.
5. **L14** quand L1, L3, L4, L9 et L10 sont finis : il en tire le plus.
6. **L11, L12, L15, L16, L13, L17** : complétude.

# Ce qui n'est pas fait

La relecture finale a été interrompue. Chaque lot doit donc :

- relire sa preuve et refaire les énumérations citées ;
- traiter une source marquée « partiel », « extrait » ou « non lu » comme non confirmée ;
- retirer toute conclusion qu'il n'arrive pas à démontrer.

Graines : `tools/coach/graines-sources.txt`. Une technique absente de ce fichier n'a pas encore de grille.

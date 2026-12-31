# Revue des explications du Coach

31/12/2026. Moteur relu : dépôt au commit 2e42a3f (fichiers `Coach/*.swift` et `CoachText.swift`, empreintes dans `out/engine-sha.txt`).
Chaque phrase citée vient d'un exemple réel (`examples.json`, texte complet dans `explications.txt`). Les réécritures gardent les
mêmes arguments `%1$@` que les phrases du moteur : `reecritures.json` donne la correspondance phrase par phrase, prête à traduire.

## Résultat

- 2 techniques claires, 41 à retoucher, 32 à réécrire.
- 125 phrases réécrites sur 159. Les 34 autres peuvent rester.
- Le « conseil » est à jeter partout : 27 textes pour 75 techniques. `fiches.json` le remplace, avec un texte par technique.

## Défauts qui reviennent partout

1. **« Au moins un » écrit « l'un des deux ».** Toutes les chaînes ouvertes, les ailes, les rectangles 2, 3 et 5, l'oddagone, le tridagone et l'Exocet.
2. **La première image ne montre pas ce que dit la première phrase.** Toutes les chaînes : la phrase décrit le motif, la grille ne colore que la case de départ.
3. **Une seule image pour plusieurs cas.** Nageoires, ailes, exclusion par paire : chaque « si » mérite son temps et ses couleurs.
4. **Mots jamais définis** : voir, unité, zone, vrai, faux, nageoire, pivot, ailes, presque verrouillé, lien, maillon, base, cibles, compagnes. Lexique ci-dessous.
5. **Départ et arrivée des poissons ont la même teinte.**
6. **Français cassé par les valeurs insérées** : « Hors de le bloc 6 », « au croisement de les lignes 1, 2, 5 et 7 et de les colonnes 5, 6 et 9 », « n'auraient plus que 1 chiffres », « les chiffres 3 ». Règle : jamais « de » ni « à » juste avant une zone, et une liste vient après deux-points.
7. **Candidats en paquet** : « le 1 en L3C1/L3C2 ». Écrire « en L3C1 ou L3C2 » (vrai) et « ni en L3C1 ni en L3C2 » (faux). C'est `CoachText.arg(.node)`.

## Lexique à afficher (toucher un mot souligné)

| Mot | Définition |
|---|---|
| Candidat | Un chiffre encore possible dans une case. |
| Zone | Une ligne, une colonne ou un bloc. Remplace « unité » partout. |
| Voir | Deux cases se voient quand elles sont dans une même zone. Elles ne peuvent pas avoir le même chiffre. |
| Vrai, faux | Vrai : le chiffre est dans la case. Faux : il n'y est pas. |
| Lien fort | Deux candidats dont au moins un est vrai : si l'un est faux, l'autre est vrai. |
| Lien faible | Deux candidats dont un au plus est vrai : si l'un est vrai, l'autre est faux. |
| Maillon | Une étape d'une chaîne : un candidat, ou un paquet de cases pour un même chiffre. |
| Base, couverture | Dans un poisson, la base est l'ensemble des zones de départ, la couverture celui des zones d'arrivée. Autant de l'une que de l'autre. |
| Nageoire | Les places du chiffre qui dépassent des zones d'arrivée. |
| Pivot, ailes | Le pivot est la case qui voit les autres ; les ailes sont les cases qu'il relie. |
| Ensemble presque verrouillé | Des cases d'une même zone avec un chiffre de plus que de cases. S'il en perd un, il utilise tous les autres. |
| Gardien | Un candidat en plus qui empêche un motif impossible. Au moins un gardien est vrai. |

## Phrases communes à plusieurs techniques

À corriger une fois. Les techniques y renvoient par leur numéro.

**P1** (3 techniques : Paire nue, Triplet nu, Quadruplet nu)

- Actuel : « Il y a autant de chiffres que de cases : ces chiffres les occupent toutes, dans un ordre encore inconnu. Aucune autre case dans la colonne 9 ne peut donc les recevoir. »
  - Problème : Saut logique : il manque « pas deux fois le même chiffre », sans quoi l'égalité des nombres ne prouve rien.
  - Réécriture : « Il y a autant de chiffres que de cases, et deux de ces cases ne peuvent pas avoir le même chiffre : elles prennent tous ces chiffres, dans un ordre encore inconnu. Aucune autre case dans la colonne 9 ne peut donc les recevoir. »

**P2** (3 techniques : Paire cachée, Triplet caché, Quadruplet caché)

- Actuel : « Chacun de ces chiffres doit aller quelque part, et il y a exactement autant de cases que de chiffres : ces cases leur sont réservées. Tout autre candidat y est impossible. »
  - Problème : « leur sont réservées » : le lecteur doit deviner à qui. L'argument « une case, un chiffre » manque.
  - Réécriture : « Chacun de ces chiffres doit aller dans une de ces cases, et une case n'en reçoit qu'un. Il y a autant de cases que de chiffres : elles sont toutes prises, et tout autre candidat y est impossible. »

**P3** (3 techniques : X-Wing, Swordfish, Jellyfish)

- Actuel : « Ne regarde que le 3. Dans les lignes 1 et 4, toutes ses places tombent dans les colonnes 5 et 7. »
  - Problème : Les mots « départ » et « arrivée » (base et couverture chez les pros) servent dans toute la famille mais ne sont jamais introduits.
  - Réécriture : « Ne regarde que le 3. Zones de départ : les lignes 1 et 4. Toutes ses places y tombent dans les mêmes zones d'arrivée : les colonnes 5 et 7. »

**P4** (3 techniques : X-Wing, Swordfish, Jellyfish)

- Actuel : « Il faut 2 fois le 3 dans les lignes 1 et 4 : une fois dans chacune. Deux 3 ne peuvent partager ni une ligne ni une colonne, donc les colonnes 5 et 7 reçoivent chacune un de ces 3 et n'en acceptent pas d'autre. »
  - Problème : Phrase de 35 mots. L'argument qui compte (autant d'arrivées que d'exemplaires, un seul par arrivée) est caché dans « donc ».
  - Réécriture : « Il faut un 3 dans chacune des zones de départ (les lignes 1 et 4) : cela en fait 2. Ils vont tous dans les colonnes 5 et 7, soit 2 zones qui n'en acceptent qu'un chacune. Chacune a donc le sien sur le motif, et ses autres cases perdent le 3. »

**P5** (7 techniques : X-Wing à nageoire, X-Wing sashimi, Swordfish à nageoire, Swordfish sashimi, Jellyfish à nageoire, Jellyfish sashimi…)

- Actuel : « Ne regarde que le 5. Dans les lignes 2 et 4, presque toutes ses places tombent dans les colonnes 1 et 7. »
  - Problème : Même vocabulaire à introduire que pour les poissons simples.
  - Réécriture : « Ne regarde que le 5. Zones de départ : les lignes 2 et 4. Presque toutes ses places y tombent dans ces zones d'arrivée : les colonnes 1 et 7. »

**P6** (9 techniques : X-Wing à nageoire, X-Wing sashimi, Swordfish à nageoire, Swordfish sashimi, Jellyfish à nageoire, Jellyfish sashimi…)

- Actuel : « Seule exception, la nageoire : L4C9. »
  - Problème : Le mot nageoire est posé sans dire qu'il s'agit des places en trop, celles qui empêchent le motif d'être complet.
  - Réécriture : « Le reste dépasse, c'est la nageoire (en bleu) : L4C9. »

**P7** (6 techniques : X-Wing à nageoire, X-Wing sashimi, Swordfish à nageoire, Swordfish sashimi, Jellyfish à nageoire, Jellyfish sashimi)

- Actuel : « Premier cas : le 5 n'est pas dans la nageoire. Le motif est alors complet, et le 5 disparaît des autres cases dans les colonnes 1 et 7. »
  - Problème : « complet » n'est pas expliqué ; avec plusieurs cases, « la nageoire » doit être lue comme « aucune de ses cases ».
  - Réécriture : « Premier cas : aucune case de la nageoire n'a le 5. Toutes les places restantes sont dans les colonnes 1 et 7 : le motif est complet et leurs autres cases perdent le 5. »

**P8** (6 techniques : X-Wing à nageoire, X-Wing sashimi, Swordfish à nageoire, Swordfish sashimi, Jellyfish à nageoire, Jellyfish sashimi)

- Actuel : « Second cas : le 5 est dans la nageoire. Il disparaît alors de toutes les cases que la nageoire voit. »
  - Problème : Inexact quand la nageoire a plusieurs cases : il faut voir TOUTES ses cases, pas « les cases que la nageoire voit ».
  - Réécriture : « Second cas : une case de la nageoire a le 5. Une case qui voit toute la nageoire perd alors le 5. »

**P9** (6 techniques : X-Wing à nageoire, X-Wing sashimi, Swordfish à nageoire, Swordfish sashimi, Jellyfish à nageoire, Jellyfish sashimi)

- Actuel : « Une case concernée dans les deux cas perd le 5 quoi qu'il arrive. »
  - Problème : Ton correct ; simple mise en cohérence.
  - Réécriture : « Une case touchée dans les deux cas ne peut donc jamais avoir le 5. »

**P10** (3 techniques : X-Wing sashimi, Swordfish sashimi, Jellyfish sashimi)

- Actuel : « Une des unités de départ n'y a plus qu'une seule place : c'est la forme dite sashimi. Le raisonnement ne change pas. »
  - Problème : « unités » n'est défini nulle part pour le joueur (ailleurs on dit zone) ; « n'y a plus » renvoie à on ne sait quoi.
  - Réécriture : « Une des zones de départ n'a plus qu'une place dans les zones d'arrivée : on dit alors « sashimi ». Le motif paraît incomplet, mais le raisonnement reste le même. »

**P11** (15 techniques : Gratte-ciel, Cerf-volant à deux cordes, Grue, Rectangle vide, WXYZ-Wing, ALS-XZ…)

- Actuel : « Pars de ce point : que se passe-t-il si le 2 en L1C6 est faux ? »
  - Problème : « vrai » et « faux », utilisés dans toutes les chaînes, ne sont jamais définis.
  - Réécriture : « « Vrai » veut dire que le chiffre est dans la case, « faux » qu'il n'y est pas. Pars d'ici : que se passe-t-il si le 2 en L1C6 est faux ? »

**P12** (10 techniques : Gratte-ciel, Cerf-volant à deux cordes, Grue, Rectangle vide, X-Chain, X-Chain groupée…)

- Actuel : « Dans la colonne 6, le 2 n'a alors plus qu'un endroit possible : le 2 en L6C6 est vrai. »
  - Problème : Bien dans l'ensemble. Avec un paquet de cases, « un endroit » est faux : il en reste deux ou trois.
  - Réécriture : « Dans la colonne 6, le 2 n'a alors plus que cette place : le 2 en L6C6 est vrai. »

**P13** (15 techniques : Gratte-ciel, Cerf-volant à deux cordes, Grue, Rectangle vide, WXYZ-Wing, ALS-XZ…)

- Actuel : « Donc si le 2 en L1C6 est faux, le 2 en L2C2 est vrai : l'un des deux est toujours vrai. »
  - Problème : La faute la plus répandue : « l'un des deux est toujours vrai » se lit « un seul des deux ». Toutes les chaînes ouvertes ont cette phrase.
  - Réécriture : « Donc si le 2 en L1C6 est faux, le 2 en L2C2 est vrai. Au moins un des deux est vrai, peut-être les deux. »

**P14** (12 techniques : Gratte-ciel, Cerf-volant à deux cordes, Grue, Rectangle vide, WXYZ-Wing, ALS-XZ…)

- Actuel : « Une case qui voit ces deux endroits à la fois ne peut donc pas contenir le 2. »
  - Problème : « ces deux endroits » : dire que ce sont les bouts.
  - Réécriture : « Une case qui voit les deux bouts de la chaîne ne peut donc pas contenir le 2. »

**P15** (11 techniques : WXYZ-Wing, ALS-XZ, ALS-XY-Wing, Chaîne d'ALS, Death Blossom, ALS-AIC…)

- Actuel : « Les 3 cases L9C3, L9C5 et L9C7 se partagent les chiffres 2, 3, 4 et 8. Sans le 3, il reste autant de chiffres que de cases : elles les prennent tous, donc aussi le 2. »
  - Problème : Juste. « se partagent » laisse croire que chaque chiffre est déjà pris.
  - Réécriture : « Les 3 cases L9C3, L9C5 et L9C7 n'ont que ces chiffres : 2, 3, 4 et 8, un de plus que de cases. Sans le 3, il en reste juste assez : elles les prennent tous, donc aussi le 2. »

**P16** (7 techniques : Rectangle unique, type 1, Rectangle unique, type 2, Rectangle unique, type 3, Rectangle unique, type 4, Rectangle unique, type 5, Rectangle unique, type 6…)

- Actuel : « Les quatre cases L7C1, L7C8, L9C1 et L9C8 forment un rectangle sur deux blocs, et le 3 et le 9 sont possibles dans chacune. »
  - Problème : « et le … et le … » se lit mal ; « seulement » dit que les deux blocs sont une condition.
  - Réécriture : « Les quatre cases L7C1, L7C8, L9C1 et L9C8 sont les coins d'un rectangle posé sur deux blocs seulement. Le 3 et le 9 sont possibles dans chacune. »

**P17** (7 techniques : Rectangle unique, type 1, Rectangle unique, type 2, Rectangle unique, type 3, Rectangle unique, type 4, Rectangle unique, type 5, Rectangle unique, type 6…)

- Actuel : « Si elles ne contenaient que le 3 et le 9, on pourrait échanger ces deux chiffres sans gêner le reste : la grille aurait deux solutions. Or elle n'en a qu'une, donc ce cas est impossible. »
  - Problème : « contenaient » est ambigu (candidats ou chiffres posés) et « sans gêner le reste » n'est pas justifié.
  - Réécriture : « Si les quatre cases ne recevaient que le 3 et le 9, on pourrait échanger ces deux chiffres : chaque ligne, colonne et bloc garderait les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible. »


## Placements

### Dernière case (`fullHouse`) : clair

- Conseil actuel : Bon conseil, gardé dans l'esprit de la fiche.
- Texte actuel à garder : « Dans le bloc 5, il ne reste qu'une case vide : L4C6. Une ligne, une colonne ou un bloc contient chaque chiffre de 1 à 9 une seule fois. Il ne manque ici que le 3. On place le 3 en L4C6. »

### Singleton caché (bloc) (`hiddenSingleBox`) : à retoucher

- Aucun mot n'explique « les cases que ces chiffres voient ». Une phrase d'accueil suffirait : deux cases se voient quand elles partagent une ligne, une colonne ou un bloc.
- Actuel : « Le 6 est déjà posé en L5C5 : il est donc exclu des cases vides que ces chiffres voient dans le bloc 2. »
  - Problème : « ces chiffres » est au pluriel alors qu'il n'y a souvent qu'une case ; « voient » n'est défini nulle part et c'est la première phrase que lit un débutant.
  - Réécriture : « Le 6 est déjà posé en L5C5 (en bleu). Un chiffre ne se répète ni sur une ligne, ni sur une colonne, ni dans un bloc : cela ferme d'autres cases vides dans le bloc 2. »
- Actuel : « Le 6 doit bien aller quelque part dans le bloc 2 : ce ne peut être qu'ici. »
  - Problème : « ici » ne montre rien quand la phrase est lue à voix haute ou loin de la grille.
  - Réécriture : « Il faut un 6 dans le bloc 2, et une seule case peut encore le recevoir : c'est la bonne. »
- Conseil actuel (partagé par 2 techniques) : Partagé, à remplacer par la fiche.

### Singleton caché (ligne ou colonne) (`hiddenSingleLine`) : à retoucher

- Mêmes phrases que pour le bloc.
- Actuel : « Le 8 est déjà posé en L3C5 : il est donc exclu des cases vides que ces chiffres voient dans la ligne 5. »
  - Problème : « ces chiffres » est au pluriel alors qu'il n'y a souvent qu'une case ; « voient » n'est défini nulle part et c'est la première phrase que lit un débutant.
  - Réécriture : « Le 8 est déjà posé en L3C5 (en bleu). Un chiffre ne se répète ni sur une ligne, ni sur une colonne, ni dans un bloc : cela ferme d'autres cases vides dans la ligne 5. »
- Actuel : « Le 8 doit bien aller quelque part dans la ligne 5 : ce ne peut être qu'ici. »
  - Problème : « ici » ne montre rien quand la phrase est lue à voix haute ou loin de la grille.
  - Réécriture : « Il faut un 8 dans la ligne 5, et une seule case peut encore le recevoir : c'est la bonne. »
- Conseil actuel (partagé par 2 techniques) : FAUX pour cette technique : il ne parle que du bloc (« une case libre dans le bloc »), alors qu'il faut parcourir une ligne ou une colonne.

### Singleton nu (`nakedSingle`) : clair

- Surlignage : les trois zones sont peintes d'une seule couleur. Colorer un exemplaire de chaque chiffre exclu aiderait à compter.
- Actuel : « Sa ligne, sa colonne et son bloc contiennent déjà : 1, 2, 3, 5, 6, 7, 8 et 9. »
  - Problème : On peut croire que chacune des trois zones contient toute la liste.
  - Réécriture : « À elles trois, sa ligne, sa colonne et son bloc contiennent déjà 1, 2, 3, 5, 6, 7, 8 et 9 : tous ces chiffres sont exclus. »
- Conseil actuel : Bon conseil, gardé dans l'esprit de la fiche.


## Intersections

### Pointage (`pointing`) : à retoucher

- Surlignage correct.
- Actuel : « Dans le bloc 3, le 9 ne peut aller qu'en L1C9 et L2C9. Ces cases sont aussi toutes dans la colonne 9. »
  - Problème : « ne peut aller qu'en L1C9 et L2C9 » laisse croire qu'il va dans les deux.
  - Réécriture : « Dans le bloc 3, le 9 n'a que ces places : L1C9 et L2C9. Elles sont aussi toutes dans la colonne 9. »
- Actuel : « L'une d'elles contiendra le 9 : c'est obligatoire pour remplir le bloc 3. Ce 9 sera donc aussi celui qu'il faut dans la colonne 9, qui ne peut pas en recevoir un deuxième. »
  - Problème : Deuxième phrase tordue (« celui qu'il faut dans »), et la conséquence sur les autres cases n'est pas dite.
  - Réécriture : « Le bloc 3 a besoin d'un 9 : il sera dans une de ces cases. Il sera donc aussi dans la colonne 9, qui n'en accepte qu'un. Les autres cases dans la colonne 9 perdent le 9. »
- Conseil actuel (partagé par 2 techniques) : Partagé, à remplacer par la fiche.

### Réduction bloc-ligne (`claiming`) : à retoucher

- Surlignage correct. Les deux zones ont la même teinte : distinguer celle dont on part de celle que l'on nettoie.
- Actuel : « Dans la colonne 5, le 7 ne peut aller qu'en L1C5 et L2C5. Ces cases sont aussi toutes dans le bloc 2. »
  - Problème : « ne peut aller qu'en L1C9 et L2C9 » laisse croire qu'il va dans les deux.
  - Réécriture : « Dans la colonne 5, le 7 n'a que ces places : L1C5 et L2C5. Elles sont aussi toutes dans le bloc 2. »
- Actuel : « L'une d'elles contiendra le 7 : c'est obligatoire pour remplir la colonne 5. Ce 7 sera donc aussi celui qu'il faut dans le bloc 2, qui ne peut pas en recevoir un deuxième. »
  - Problème : Deuxième phrase tordue (« celui qu'il faut dans »), et la conséquence sur les autres cases n'est pas dite.
  - Réécriture : « La colonne 5 a besoin d'un 7 : il sera dans une de ces cases. Il sera donc aussi dans le bloc 2, qui n'en accepte qu'un. Les autres cases dans le bloc 2 perdent le 7. »
- Conseil actuel (partagé par 2 techniques) : Ne parle de la ligne que dans la dernière phrase.


## Groupes de cases

### Paire verrouillée (`lockedPair`) : à retoucher

- Actuel : « Il y a autant de chiffres que de cases : ces chiffres les occupent toutes, dans un ordre encore inconnu. Ils ne peuvent plus aller ailleurs, ni dans le bloc 9, ni dans la colonne 8. »
  - Problème : Même saut logique : il manque « pas deux fois le même chiffre ».
  - Réécriture : « Il y a autant de chiffres que de cases, et deux de ces cases ne peuvent pas avoir le même chiffre : elles prennent tous ces chiffres. Ils ne peuvent plus aller ailleurs, ni dans le bloc 9, ni dans la colonne 8. »
- Conseil actuel (partagé par 5 techniques) : Partagé avec les groupes nus ; ne dit jamais d'effacer dans DEUX zones, seul intérêt de la technique.

### Paire nue (`nakedPair`) : à retoucher

- Phrases communes à corriger : P1.
- Conseil actuel (partagé par 5 techniques) : Acceptable, mais mêle paire et triplet.

### Paire cachée (`hiddenPair`) : à retoucher

- Phrases communes à corriger : P2.
- Conseil actuel (partagé par 3 techniques) : « unité » n'est pas défini.

### Triplet verrouillé (`lockedTriple`) : à retoucher

- À dire ici : une des trois cases peut n'avoir que deux des trois chiffres (dans l'exemple, L2C8 n'a pas le 8).
- Actuel : « Il y a autant de chiffres que de cases : ces chiffres les occupent toutes, dans un ordre encore inconnu. Ils ne peuvent plus aller ailleurs, ni dans le bloc 3, ni dans la colonne 8. »
  - Problème : Même saut logique : il manque « pas deux fois le même chiffre ».
  - Réécriture : « Il y a autant de chiffres que de cases, et deux de ces cases ne peuvent pas avoir le même chiffre : elles prennent tous ces chiffres. Ils ne peuvent plus aller ailleurs, ni dans le bloc 3, ni dans la colonne 8. »
- Conseil actuel (partagé par 5 techniques) : Partagé avec les groupes nus ; ne parle pas des deux zones.

### Triplet nu (`nakedTriple`) : à retoucher

- À dire ici : aucune case n'a besoin des trois chiffres (6 et 8, 8 et 9, 6 et 9 dans l'exemple).
- Phrases communes à corriger : P1.
- Conseil actuel (partagé par 5 techniques) : Partagé, à remplacer par la fiche.

### Triplet caché (`hiddenTriple`) : à retoucher

- Un chiffre peut n'avoir que deux des trois places : à dire, c'est ce qui fait rater le motif.
- Phrases communes à corriger : P2.
- Conseil actuel (partagé par 3 techniques) : Titre « deux chiffres (ou trois) qui n'ont que les mêmes cases » : inexact, ils n'ont pas tous les mêmes cases.

### Quadruplet nu (`nakedQuad`) : à retoucher

- Phrases communes à corriger : P1.
- Conseil actuel (partagé par 5 techniques) : Ne cite jamais quatre cases.

### Quadruplet caché (`hiddenQuad`) : à retoucher

- Phrases communes à corriger : P2.
- Conseil actuel (partagé par 3 techniques) : S'arrête à trois chiffres.


## Poissons simples

### X-Wing (`xWing`) : à retoucher

- Surlignage : lignes et colonnes ont la même teinte. Il faut deux teintes, départ et arrivée.
- Phrases communes à corriger : P3, P4.
- Conseil actuel (partagé par 3 techniques) : Partagé, à remplacer par la fiche.

### Swordfish (`swordfish`) : à retoucher

- Dire qu'une ligne peut n'avoir que deux des trois places.
- Même teinte pour départ et arrivée.
- Phrases communes à corriger : P3, P4.
- Conseil actuel (partagé par 3 techniques) : « ces places tombent dans les mêmes colonnes » : inexact, les colonnes de chaque ligne peuvent différer ; c'est leur total qui doit être de trois.

### Jellyfish (`jellyfish`) : à retoucher

- Même teinte pour départ et arrivée : huit zones peintes, la grille est presque toute colorée.
- Phrases communes à corriger : P3, P4.
- Conseil actuel (partagé par 3 techniques) : Ne parle que de deux ou trois places ; il faut quatre lignes.


## Poissons à nageoire

### X-Wing à nageoire (`finnedXWing`) : à réécrire

- Surlignage : les deux cas de la preuve ont exactement la même image. Au premier, griser la nageoire ; au second, ne garder qu'elle et marquer les cases qu'elle voit. Ce qui reste commun est la conclusion.
- Phrases communes à corriger : P5, P6, P7, P8, P9.
- Conseil actuel (partagé par 9 techniques) : Partagé, à remplacer par la fiche.

### X-Wing sashimi (`sashimiXWing`) : à réécrire

- Surlignage : les deux cas de la preuve ont exactement la même image. Au premier, griser la nageoire ; au second, ne garder qu'elle et marquer les cases qu'elle voit. Ce qui reste commun est la conclusion.
- Le coin absent, qui trompe le joueur, n'est ni nommé ni montré (L4C1 dans l'exemple).
- Phrases communes à corriger : P5, P6, P7, P8, P9, P10.
- Conseil actuel (partagé par 9 techniques) : Ne dit pas qu'un coin peut manquer.

### Swordfish à nageoire (`finnedSwordfish`) : à réécrire

- Surlignage : les deux cas de la preuve ont exactement la même image. Au premier, griser la nageoire ; au second, ne garder qu'elle et marquer les cases qu'elle voit. Ce qui reste commun est la conclusion.
- Phrases communes à corriger : P5, P6, P7, P8, P9.
- Conseil actuel (partagé par 9 techniques) : Partagé, à remplacer par la fiche.

### Swordfish sashimi (`sashimiSwordfish`) : à réécrire

- Surlignage : les deux cas de la preuve ont exactement la même image. Au premier, griser la nageoire ; au second, ne garder qu'elle et marquer les cases qu'elle voit. Ce qui reste commun est la conclusion.
- Phrases communes à corriger : P5, P6, P7, P8, P9, P10.
- Conseil actuel (partagé par 9 techniques) : Ne dit pas qu'une zone peut n'avoir qu'une place.

### Jellyfish à nageoire (`finnedJellyfish`) : à réécrire

- Surlignage : les deux cas de la preuve ont exactement la même image. Au premier, griser la nageoire ; au second, ne garder qu'elle et marquer les cases qu'elle voit. Ce qui reste commun est la conclusion.
- Phrases communes à corriger : P5, P6, P7, P8, P9.
- Conseil actuel (partagé par 9 techniques) : Parle d'un X-Wing ou d'un Swordfish.

### Jellyfish sashimi (`sashimiJellyfish`) : à réécrire

- Surlignage : les deux cas de la preuve ont exactement la même image. Au premier, griser la nageoire ; au second, ne garder qu'elle et marquer les cases qu'elle voit. Ce qui reste commun est la conclusion.
- Phrases communes à corriger : P5, P6, P7, P8, P9, P10.
- Conseil actuel (partagé par 9 techniques) : Parle d'un X-Wing ou d'un Swordfish.


## Motifs à un chiffre

### Gratte-ciel (`skyscraper`) : à retoucher

- Surlignage : la première phrase parle de tout le motif, mais la grille ne montre que la case de départ. Ajouter un premier temps qui montre toutes les zones et toutes les cases citées, puis un second pour « Pars d'ici ».
- Actuel : « Ne regarde que le 2. Il n'a que deux places dans les colonnes 6 et 2, et deux de ces places sont alignées : c'est la base du gratte-ciel. »
  - Problème : Ambigu : deux places en tout, ou dans chacune ? Les toits, qui concluent, ne sont pas nommés.
  - Réécriture : « Ne regarde que le 2. Il n'a que deux places dans chacune de ces zones : les colonnes 6 et 2. Une place de chacune est dans le même alignement : c'est la base du gratte-ciel. Les deux autres sont les toits. »
- Phrases communes à corriger : P11, P12, P13, P14.
- Conseil actuel (partagé par 4 techniques) : Partagé, à remplacer par la fiche.

### Cerf-volant à deux cordes (`twoStringKite`) : à retoucher

- Surlignage : la première phrase parle de tout le motif, mais la grille ne montre que la case de départ. Ajouter un premier temps qui montre toutes les zones et toutes les cases citées, puis un second pour « Pars d'ici ».
- Actuel : « Ne regarde que le 7. Il n'a que deux places dans la ligne 3 et la colonne 7, et une place de chaque se retrouve dans le même bloc : ce sont les deux cordes du cerf-volant. »
  - Problème : Même ambiguïté ; « ce sont » renvoie au bloc et non aux zones.
  - Réécriture : « Ne regarde que le 7. Il n'a que deux places dans chacune de ces zones, les deux cordes : la ligne 3 et la colonne 7. Un bout de chaque corde est dans le même bloc. Les deux autres bouts vont conclure. »
- Phrases communes à corriger : P11, P12, P13, P14.
- Conseil actuel (partagé par 4 techniques) : Partagé, à remplacer par la fiche.

### Grue (`crane`) : à retoucher

- Surlignage : la première phrase parle de tout le motif, mais la grille ne montre que la case de départ. Ajouter un premier temps qui montre toutes les zones et toutes les cases citées, puis un second pour « Pars d'ici ».
- Actuel : « Ne regarde que le 3. Il n'a que deux places dans le bloc 6 et la colonne 2, et deux de ces places se voient. »
  - Problème : Même ambiguïté ; deux places d'une même zone se voient toujours, la phrase n'apprend donc rien.
  - Réécriture : « Ne regarde que le 3. Il n'a que deux places dans chacune de ces zones : le bloc 6 et la colonne 2. Une place de l'une voit une place de l'autre. Les deux autres places vont conclure. »
- Phrases communes à corriger : P11, P12, P13, P14.
- Conseil actuel (partagé par 4 techniques) : Partagé, à remplacer par la fiche.

### Rectangle vide (`emptyRectangle`) : à réécrire

- Surlignage : la première phrase parle de tout le motif, mais la grille ne montre que la case de départ. Ajouter un premier temps qui montre toutes les zones et toutes les cases citées, puis un second pour « Pars d'ici ».
- La croix du bloc, qui donne son nom au motif, n'est jamais montrée. Les cases vides de ce chiffre (le « rectangle vide ») non plus.
- Actuel : « Ne regarde que le 1. Dans un des blocs, ses places tiennent sur une ligne et une colonne qui se croisent. Regarde le bloc 2 et la ligne 4. »
  - Problème : Ne dit pas que l'autre zone a exactement deux places : c'est la seconde moitié du motif.
  - Réécriture : « Ne regarde que le 1 dans le bloc 2 et la ligne 4. Dans le bloc, ses places forment une croix : elles sont toutes sur une ligne et une colonne qui se coupent. Dans l'autre zone, il n'a que deux places. »
- Phrases communes à corriger : P11, P12, P13, P14.
- Conseil actuel (partagé par 4 techniques) : FAUX : « deux zones où il n'a que deux places ». Dans le bloc, il en a au moins trois.


## Ailes

### XY-Wing (`xyWing`) : à retoucher

- Surlignage : les deux « si » partagent la même image. En faire deux temps : pivot = premier chiffre et première aile, puis pivot = second chiffre et seconde aile.
- Actuel : « Trois cases à deux candidats. Le pivot L5C1 (3 et 8) voit les deux ailes : L4C2 (3 et 9) et L5C9 (8 et 9). »
  - Problème : Pivot et ailes ne sont pas définis.
  - Réécriture : « Trois cases à deux candidats. Celle du milieu, le pivot, est L5C1 (3 et 8). Elle voit les deux autres, les ailes : L4C2 (3 et 9) et L5C9 (8 et 9). »
- Actuel : « Dans les deux cas, l'une des ailes contient le 9 : une case qui voit les deux ailes ne peut pas l'avoir. »
  - Problème : « l'une des ailes » se lit « une seule ». Les deux peuvent l'avoir.
  - Réécriture : « Dans les deux cas, au moins une aile contient le 9. Une case qui voit les deux ailes ne peut donc pas l'avoir. »
- Conseil actuel : Bon conseil, gardé dans l'esprit de la fiche.

### W-Wing (`wWing`) : à retoucher

- Surlignage : montrer d'abord les deux cases, puis le pont, puis les deux « si ».
- Actuel : « Dans la ligne 5, le 7 n'a que deux places : L5C4, vue par L4C4, et L5C7, vue par L7C7. »
  - Problème : Le rôle de cette zone (relier les deux cases) n'est pas dit ; phrase hachée.
  - Réécriture : « Un pont les relie : dans la ligne 5, le 7 n'a que deux places. L5C4 voit L4C4, et L5C7 voit L7C7. »
- Actuel : « Le 7 est forcément en L5C4 ou en L5C7. Il interdit alors le 7 à L4C4 ou à L7C7, et cette case prend le 8. »
  - Problème : Deux « ou » croisés : il faut deviner quelle place va avec quelle case.
  - Réécriture : « Si le 7 est en L5C4, alors L4C4 le perd et prend le 8. S'il est en L5C7, alors L7C7 le perd et prend le 8. »
- Actuel : « L'une des deux cases contient donc toujours le 8 : une case qui voit les deux ne peut pas l'avoir. »
  - Problème : « L'une » au lieu de « au moins une ».
  - Réécriture : « Au moins une des deux cases contient donc le 8 : une case qui voit les deux ne peut pas l'avoir. »
- Conseil actuel : Bon conseil, gardé dans l'esprit de la fiche.

### XYZ-Wing (`xyzWing`) : à retoucher

- Surlignage : trois cas dans une seule image, même remède que pour l'XY-Wing.
- Actuel : « Le pivot L5C8 (2, 3 et 9) voit deux ailes : L1C8 (2 et 9) et L5C7 (2 et 3). Les trois cases ont le 2 en commun. »
  - Problème : Pivot et ailes ne sont pas définis.
  - Réécriture : « La case du milieu, le pivot, est L5C8 (2, 3 et 9). Elle voit deux cases plus petites, les ailes : L1C8 (2 et 9) et L5C7 (2 et 3). Les trois peuvent contenir le 2. »
- Actuel : « Sinon, L5C8 contient lui-même le 2. L'une des trois cases a donc toujours le 2 : une case qui voit les trois ne peut pas l'avoir. »
  - Problème : Accord : une case est du féminin. « L'une » au lieu de « au moins une ».
  - Réécriture : « Sinon, L5C8 contient elle-même le 2. Au moins une des trois cases a donc le 2 : une case qui voit les trois ne peut pas l'avoir. »
- Conseil actuel : Bon conseil, gardé dans l'esprit de la fiche.

### WXYZ-Wing (`wxyzWing`) : à réécrire

- Surlignage : la première phrase parle de tout le motif, mais la grille ne montre que la case de départ. Ajouter un premier temps qui montre toutes les zones et toutes les cases citées, puis un second pour « Pars d'ici ».
- Les deux groupes de cases ne sont cités ni dans le premier temps ni sur la grille. Ajouter : « Premier groupe : L5C7 (2 et 3). Second groupe : L9C3, L9C5 et L9C7 (2, 3, 4 et 8). Le 3 les relie. »
- Actuel : « Repère deux ensembles de cases où il y a juste un chiffre de plus que de cases. On les appelle « presque verrouillés » : retire un chiffre, et tous les autres sont fixés. »
  - Problème : Inexact : les autres chiffres ne sont pas « fixés », on ignore encore leur case. Et la phrase ne dit PAS quelles cases regarder.
  - Réécriture : « Repère deux groupes de cases « presque verrouillés » : dans une même ligne, colonne ou bloc, juste un chiffre de plus que de cases. Si un groupe perd un chiffre, il doit utiliser tous les autres. »
- Phrases communes à corriger : P11, P13, P14, P15.
- Conseil actuel (partagé par 7 techniques) : Partagé par sept techniques ; ne dit pas « quatre cases, quatre chiffres ».


## Coloriage et paires à distance

### Coloriage simple (`simpleColoring`) : à retoucher

- Surlignage : le premier temps montre déjà tout le coloriage fini. Le faire apparaître paire par paire, comme on le dessine.
- Pour un joueur daltonien, ajouter une forme (rond, carré) à chaque couleur.
- Actuel : « Ne regarde que le 3. Quand il n'a que deux places dans une ligne, une colonne ou un bloc, l'une est bonne et l'autre non : colorie-les de deux couleurs, de proche en proche. »
  - Problème : « de proche en proche » est expliqué trop vite, et les couleurs de l'écran ne sont pas nommées.
  - Réécriture : « Ne regarde que le 3. Quand il n'a que deux places dans une ligne, une colonne ou un bloc, une seule est bonne. Colorie l'une en vert et l'autre en bleu, puis continue depuis chaque case coloriée. »
- Actuel : « Une des deux couleurs est entièrement juste, et l'autre entièrement fausse. »
  - Problème : Affirmation sans raison : c'est pourtant toute la preuve.
  - Réécriture : « À chaque pas, exactement un des deux est juste. Une couleur est donc entièrement juste, et l'autre entièrement fausse. »
- Actuel : « Un candidat qui voit le même chiffre dans les deux couleurs est donc impossible : quelle que soit la bonne couleur, il est exclu. »
  - Problème : Nommer les couleurs évite l'abstraction.
  - Réécriture : « Un candidat qui voit le même chiffre en vert et en bleu est donc impossible : la bonne couleur, quelle qu'elle soit, l'exclut. »
- Conseil actuel (partagé par 2 techniques) : Partagé, à remplacer par la fiche.

### Méduse 3D (`medusa`) : à réécrire

- Surlignage : le coloriage fini arrive d'un coup. Sur l'exemple, neuf candidats dans six cases, sans ordre de lecture.
- Actuel : « Colorie les candidats de proche en proche, en alternant deux couleurs : d'une place à l'autre quand un chiffre n'en a que deux dans une ligne, une colonne ou un bloc, et d'un candidat à l'autre quand une case n'en a que deux. »
  - Problème : Une seule phrase de 43 mots, avec deux règles et trois « deux ».
  - Réécriture : « Colorie des candidats en vert et en bleu, en alternant. Quand un chiffre n'a que deux places dans une ligne, une colonne ou un bloc, elles ont des couleurs différentes. Quand une case n'a que deux candidats, eux aussi. »
- Actuel : « Une des deux couleurs est entièrement juste, et l'autre entièrement fausse. »
  - Problème : Affirmation sans raison : c'est pourtant toute la preuve.
  - Réécriture : « À chaque pas, exactement un des deux est juste. Une couleur est donc entièrement juste, et l'autre entièrement fausse. »
- Actuel : « Un candidat qui voit le même chiffre dans les deux couleurs est donc impossible : quelle que soit la bonne couleur, il est exclu. »
  - Problème : Nommer les couleurs évite l'abstraction.
  - Réécriture : « Un candidat qui voit le même chiffre en vert et en bleu est donc impossible : la bonne couleur, quelle qu'elle soit, l'exclut. »
- Actuel : « De même, dans une case déjà coloriée, la couleur occupe la case si elle est juste ; si c'est l'autre qui est juste, elle exclut aussi ce candidat. »
  - Problème : Incompréhensible à la première lecture : deux « elle », et « la couleur occupe la case ». Il faudrait citer la case (argument à ajouter).
  - Réécriture : « Certaines cases ont un candidat colorié et un autre qui ne l'est pas. Si la couleur de la case est juste, la case est prise. Si c'est l'autre couleur, elle exclut le candidat sans couleur depuis une autre case ou dans celle-ci. Il est faux dans les deux cas. »
- Conseil actuel (partagé par 2 techniques) : FAUX ici : « choisis un chiffre qui a souvent deux places ». La méduse colorie plusieurs chiffres et passe de l'un à l'autre par les cases à deux candidats.

### Paires à distance (`remotePair`) : à retoucher

- Montrer l'alternance avec des traits d'une case à la suivante.
- Actuel : « Deux cases voisines dans cette suite ont forcément des chiffres différents : ils alternent d'un bout à l'autre. »
  - Problème : « voisines » fait penser à des cases côte à côte sur la grille.
  - Réécriture : « Deux cases qui se suivent se voient : elles n'ont pas le même chiffre. Les deux chiffres alternent donc d'un bout à l'autre. »
- Actuel : « Les deux bouts, L3C1 et L6C9, sont donc différents : à eux deux, ils prennent le 1 et le 4. Une case qui les voit tous les deux ne peut avoir ni l'un ni l'autre. »
  - Problème : Il manque la raison : c'est le nombre pair de cases qui rend les bouts différents.
  - Réécriture : « La suite a un nombre pair de cases : ses deux bouts, L3C1 et L6C9, ont donc des chiffres différents, le 1 et le 4. Une case qui voit les deux bouts ne peut avoir ni l'un ni l'autre. »
- Conseil actuel : Bon conseil, gardé dans l'esprit de la fiche.


## Unicité

### Rectangle unique, type 1 (`uniqueRectangle1`) : à retoucher

- Surlignage : les deux chiffres du rectangle sont de la même couleur à tous les temps. Tracer le rectangle.
- Actuel : « Trois des cases n'ont que ces deux chiffres. La quatrième, L9C1, doit donc prendre un de ses autres candidats : 7. »
  - Problème : « un de ses autres candidats : 7 » quand il n'y en a qu'un ; la perte des deux chiffres n'est pas dite.
  - Réécriture : « Trois des cases n'ont que ces deux chiffres. La quatrième, L9C1, doit donc prendre un candidat en plus (7). Elle perd les deux chiffres du rectangle. »
- Phrases communes à corriger : P16, P17.
- Conseil actuel (partagé par 9 techniques) : Acceptable pour ce type.

### Rectangle unique, type 2 (`uniqueRectangle2`) : à retoucher

- Surlignage : les deux chiffres du rectangle sont de la même couleur à tous les temps. 
- Actuel : « Le seul candidat en plus est le 7, en L4C7 et L6C7. L'une de ces cases doit donc le contenir : une case qui les voit toutes ne peut pas l'avoir. »
  - Problème : « L'une » se lit « une seule ». Au type 5, deux coins en diagonale peuvent l'avoir.
  - Réécriture : « Le seul candidat en plus est le 7, possible en L4C7 et L6C7. Au moins une de ces cases doit donc l'avoir : une case qui les voit toutes ne peut pas l'avoir. »
- Phrases communes à corriger : P16, P17.
- Conseil actuel (partagé par 9 techniques) : Ne parle pas du chiffre en plus, qui fait tout.

### Rectangle unique, type 3 (`uniqueRectangle3`) : à réécrire

- Surlignage : les deux chiffres du rectangle sont de la même couleur à tous les temps. Montrer en un temps séparé les deux coins réunis en une seule case.
- Actuel : « L'une des cases L4C1 et L4C9 doit donc prendre un de ses candidats en plus : 4 et 6. Traite-les comme une seule case qui n'aurait que ceux-là. »
  - Problème : « L'une » au lieu de « au moins une » ; « ceux-là » est loin de son nom.
  - Réécriture : « Au moins une des deux cases L4C1 et L4C9 prend donc un des candidats en plus : 4 et 6. On les traite ensemble comme une seule case qui n'aurait que ces chiffres. »
- Actuel : « Avec L4C2, cela fait 2 cases pour les 2 chiffres 4 et 6 dans la ligne 4 : ils leur sont réservés, comme dans un ensemble nu. »
  - Problème : « ils leur sont réservés » : qui à qui ? « ensemble nu » n'est pas défini.
  - Réécriture : « Avec L4C2, cela fait 2 cases dans la ligne 4 pour 2 chiffres : 4 et 6. Ces chiffres sont donc tous pris là, et les autres cases dans la ligne 4 les perdent. »
- Phrases communes à corriger : P16, P17.
- Conseil actuel (partagé par 9 techniques) : Ne parle ni des candidats en plus ni des cases voisines.

### Rectangle unique, type 4 (`uniqueRectangle4`) : à retoucher

- Surlignage : les deux chiffres du rectangle sont de la même couleur à tous les temps. Le chiffre bloqué et le chiffre effacé doivent avoir deux couleurs dès le deuxième temps.
- Actuel : « Dans la ligne 8, le 7 n'a de place qu'en L8C7 et L8C9 : l'une des deux le contient. »
  - Problème : Ici « exactement une » est vrai, autant le dire.
  - Réécriture : « Dans la ligne 8, le 7 n'a que ces deux places : L8C7 et L8C9. Une des deux, et une seule, le contient. »
- Actuel : « Si l'autre prenait le 2, le rectangle serait complet. Aucune des deux ne peut donc contenir le 2. »
  - Problème : « complet » n'a pas été défini pour un rectangle.
  - Réécriture : « Si l'autre prenait le 2, les quatre coins n'auraient que les deux chiffres du rectangle : impossible. Aucune des deux ne peut donc avoir le 2. »
- Phrases communes à corriger : P16, P17.
- Conseil actuel (partagé par 9 techniques) : Ne dit pas de chercher un chiffre bloqué dans la zone des deux coins.

### Rectangle unique, type 5 (`uniqueRectangle5`) : à retoucher

- Surlignage : les deux chiffres du rectangle sont de la même couleur à tous les temps. 
- Actuel : « Le seul candidat en plus est le 4, en L4C3, L4C8 et L6C3. L'une de ces cases doit donc le contenir : une case qui les voit toutes ne peut pas l'avoir. »
  - Problème : « L'une » se lit « une seule ». Au type 5, deux coins en diagonale peuvent l'avoir.
  - Réécriture : « Le seul candidat en plus est le 4, possible en L4C3, L4C8 et L6C3. Au moins une de ces cases doit donc l'avoir : une case qui les voit toutes ne peut pas l'avoir. »
- Phrases communes à corriger : P16, P17.
- Conseil actuel (partagé par 9 techniques) : FAUX pour ce type : il n'y a pas toujours deux cases identiques sur une même ligne. Avec trois coins à candidats en plus, il n'en reste qu'une.

### Rectangle unique, type 6 (`uniqueRectangle6`) : à réécrire

- Surlignage : les deux chiffres du rectangle sont de la même couleur à tous les temps. La diagonale citée n'est pas montrée.
- Actuel : « Dans les lignes 4 et 5, le 8 n'a de place que dans le rectangle : il en occupe une diagonale entière. »
  - Problème : Saut logique : pourquoi une diagonale ?
  - Réécriture : « Dans les lignes 4 et 5, le 8 n'a de place que dans le rectangle. Il y est donc deux fois, sans partager de ligne ni de colonne : il occupe deux coins en diagonale. »
- Actuel : « S'il occupait L4C8 et L5C3, les deux autres cases prendraient l'autre chiffre et le rectangle serait complet. Le 8 est donc sur l'autre diagonale. »
  - Problème : Il manque la raison (les deux autres coins n'ont que deux candidats) et la conséquence.
  - Réécriture : « S'il occupait L4C8 et L5C3, les deux autres coins, qui n'ont que deux candidats, prendraient l'autre chiffre : rectangle interdit. Le 8 est donc sur l'autre diagonale, et L4C8 et L5C3 le perdent. »
- Phrases communes à corriger : P16, P17.
- Conseil actuel (partagé par 9 techniques) : FAUX pour ce type : les deux cases à deux candidats sont en diagonale, pas sur une même ligne ou colonne.

### Rectangle caché (`hiddenRectangle`) : à réécrire

- Surlignage : les deux chiffres du rectangle sont de la même couleur à tous les temps. Le coin à deux candidats et le coin opposé jouent des rôles contraires et sont peints pareil.
- Actuel : « Dans la ligne 9 comme dans la colonne 1, le 6 n'a de place que dans le rectangle. »
  - Problème : Tournure lourde ; rien ne dit que ces deux zones passent par le coin opposé.
  - Réécriture : « Regarde la ligne 9 et la colonne 1 : dans chacune, le 6 n'a de place que dans le rectangle. »
- Actuel : « Si L9C1 contenait le 4, le 6 irait donc dans ses deux voisines du rectangle, et L4C2 prendrait le 4 : le rectangle serait complet. »
  - Problème : Trois déductions dans une phrase, et la raison pour le dernier coin (il voit les deux autres et n'a que deux candidats) est absente.
  - Réécriture : « Si L9C1 prenait le 4, les deux coins voisins prendraient le 6. L4C2 voit ces deux coins et n'a que deux candidats : elle prendrait le 4. Rectangle interdit, donc L9C1 perd le 4. »
- Phrases communes à corriger : P16, P17.
- Conseil actuel (partagé par 9 techniques) : FAUX pour ce type : une seule case à deux candidats suffit.

### Rectangle évitable (`avoidableRectangle`) : à retoucher

- Surlignage : le chiffre interdit n'est montré qu'à la conclusion. Le marquer dès le « pourquoi ».
- Actuel : « Les cases L7C2, L7C7, L9C2 et L9C7 forment un rectangle sur deux blocs. Trois sont déjà remplies, avec le 8 et le 7, et aucune n'est un chiffre de départ. »
  - Problème : « aucune n'est un chiffre de départ » : une case n'est pas un chiffre.
  - Réécriture : « Les cases L7C2, L7C7, L9C2 et L9C7 sont les coins d'un rectangle posé sur deux blocs seulement. Trois sont remplies, avec le 8 et le 7. Aucun de ces chiffres n'était donné au départ. »
- Actuel : « Si L9C2 contenait le 8, on pourrait échanger le 8 et le 7 dans ces quatre cases : la grille aurait deux solutions. Or elle n'en a qu'une. »
  - Problème : La condition « pas de chiffre de départ » est posée, mais son rôle n'est pas expliqué.
  - Réécriture : « Si L9C2 prenait le 8, on pourrait échanger le 8 et le 7 dans ces quatre cases sans toucher à un chiffre de départ : la grille aurait deux solutions. Or elle n'en a qu'une. »
- Conseil actuel (partagé par 9 techniques) : FAUX : trois cases sont déjà remplies, il n'y a pas de cases à deux candidats à repérer.

### BUG+1 (`bugPlusOne`) : à retoucher

- Le nom BUG n'est pas expliqué (Bivalue Universal Grave, « tombe » à deux candidats).
- Actuel : « Dans sa ligne, sa colonne et son bloc, le 3 a trois places. Tous les autres chiffres en ont deux. »
  - Problème : « a trois places » peut se lire comme un total sur les trois zones.
  - Réécriture : « Le 3 a trois places dans sa ligne, trois dans sa colonne et trois dans son bloc. Partout ailleurs, chaque chiffre qui manque en a exactement deux. »
- Actuel : « Sans le 3 dans cette case, chaque chiffre restant aurait exactement deux places partout. Une telle grille ne peut pas avoir une solution unique. Or celle-ci en a une : la case contient donc le 3. »
  - Problème : « ne peut pas avoir une solution unique » se lit « en a plusieurs ». Elle peut aussi n'en avoir aucune.
  - Réécriture : « Sans le 3 dans cette case, chaque case vide aurait deux candidats et chaque chiffre deux places dans chaque zone où il manque. Une telle grille n'a aucune solution, ou en a au moins deux. La nôtre en a exactement une : la case contient donc le 3. »
- Conseil actuel : Bon conseil, gardé dans l'esprit de la fiche.

### Rectangle unique étendu (`extendedRectangle`) : à réécrire

- Surlignage : ne montre pas les deux rangées que l'on échange.
- Actuel : « Les six cases L2C7, L4C7, L7C7, L2C8, L4C8 et L7C8 sont sur deux lignes ou colonnes et trois blocs. Hormis L2C8, elles ne contiennent que les chiffres 2, 5 et 7. »
  - Problème : Le moteur sait si ce sont des lignes ou des colonnes, et ne le dit pas (argument à ajouter).
  - Réécriture : « Les six cases L2C7, L4C7, L7C7, L2C8, L4C8 et L7C8 sont sur deux rangées qui traversent les trois mêmes blocs. Toutes n'ont que les chiffres 2, 5 et 7, sauf L2C8 (candidats en plus, en bleu). »
- Actuel : « Si toutes ne contenaient que ces trois chiffres, on pourrait échanger les deux rangées sans gêner le reste : la grille aurait deux solutions. Or elle n'en a qu'une. »
  - Problème : « échanger les deux rangées » : sur six cases seulement, pas sur toute la grille.
  - Réécriture : « Avec ces trois chiffres seulement, chaque rangée les aurait tous les trois. On pourrait échanger les deux rangées de trois cases : chaque ligne, colonne et bloc garderait les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une. »
- Actuel : « Seule L2C8 peut éviter cela : elle prend forcément un de ses autres candidats, 9. »
  - Problème : « un de ses autres candidats, 9 » quand il n'y en a qu'un ; l'effacement n'est pas annoncé.
  - Réécriture : « Seule L2C8 a autre chose : elle prend donc un candidat en plus (9), et perd les chiffres du motif. »
- Conseil actuel (partagé par 9 techniques) : FAUX : il parle de deux candidats, d'un seul autre bloc et d'un rectangle. Il faut six cases, trois chiffres et trois blocs.


## Ensembles presque verrouillés

### ALS-XZ (`alsXZ`) : à réécrire

- Surlignage : la première phrase parle de tout le motif, mais la grille ne montre que la case de départ. Ajouter un premier temps qui montre toutes les zones et toutes les cases citées, puis un second pour « Pars d'ici ».
- Les deux ensembles ne sont pas nommés au départ. Ajouter : « Premier ensemble : L5C1 et L8C1 (1, 4 et 7). Second : L1C2, L5C2 et L6C2 (1, 4, 6 et 8). Ils ne peuvent pas avoir le 4 tous les deux. »
- Actuel : « Repère deux ensembles de cases où il y a juste un chiffre de plus que de cases. On les appelle « presque verrouillés » : retire un chiffre, et tous les autres sont fixés. »
  - Problème : Inexact : les autres chiffres ne sont pas « fixés », on ignore encore leur case. Et la phrase ne dit PAS quelles cases regarder.
  - Réécriture : « Repère deux groupes de cases « presque verrouillés » : dans une même ligne, colonne ou bloc, juste un chiffre de plus que de cases. Si un groupe perd un chiffre, il doit utiliser tous les autres. »
- Phrases communes à corriger : P11, P13, P14, P15.
- Conseil actuel (partagé par 7 techniques) : « presque verrouillé » absent du conseil alors que l'explication l'emploie.

### Sue de Coq (`sueDeCoq`) : à réécrire

- L'exemple disponible reste chargé (sept cases) : seulement trois grilles trouvées.
- Surlignage : les chiffres du croisement portent deux couleurs sans légende.
- Actuel : « Prends les cases L7C4, L8C4 et L9C4, communes à deux zones : la colonne 4 et le bloc 8. Ajoute L2C4, L5C4 et L6C4 pour la première, et L8C6 pour la seconde. »
  - Problème : « la première », « la seconde » : il faut remonter la phrase pour savoir laquelle.
  - Réécriture : « Le cœur du motif est au croisement de deux zones : L7C4, L8C4 et L9C4. Ajoute, dans la colonne 4 : L2C4, L5C4 et L6C4. Ajoute, dans le bloc 8 : L8C6. »
- Actuel : « Ces 7 cases ne contiennent à elles toutes que 7 chiffres : 2, 3, 5, 6, 7, 8 et 9. »
  - Problème : Juste ; il faut inviter à compter.
  - Réécriture : « Compte : 7 cases, et 7 chiffres possibles en tout : 2, 3, 5, 6, 7, 8 et 9. »
- Actuel : « Aucun de ces chiffres ne peut y figurer deux fois : les cases ajoutées de part et d'autre (2, 3, 5 et 7 d'un côté, 6 et 9 de l'autre) n'ont aucun chiffre en commun. Chaque chiffre est donc utilisé exactement une fois. »
  - Problème : Saut logique : il manque que les autres cases se voient, et que c'est l'égalité des nombres qui force chaque chiffre à servir.
  - Réécriture : « Un chiffre ne sert jamais deux fois. Les cases ajoutées des deux côtés n'ont aucun chiffre en commun (2, 3, 5 et 7 d'un côté, 6 et 9 de l'autre), et toutes les autres paires de cases se voient. Avec autant de cases que de chiffres, chacun sert exactement une fois. »
- Actuel : « Ceux qui tombent forcément dans la colonne 4 y sont exclus des autres cases. Même chose dans le bloc 8. »
  - Problème : On ne sait pas QUELS chiffres tombent dans quelle zone : c'est pourtant la conclusion. Mieux : deux listes de chiffres en arguments.
  - Réécriture : « Tous ces chiffres sont donc pris. Ceux que l'ajout du bloc n'a pas sont forcément dans la colonne 4 : ses autres cases les perdent. Ceux que l'ajout de la ligne ou de la colonne n'a pas sont forcément dans le bloc 8 : ses autres cases les perdent. »
- Conseil actuel (partagé par 7 techniques) : FAUX : il parle d'ensembles reliés par un chiffre. Ici on compte autant de chiffres que de cases, sur un croisement ligne et bloc.

### Exclusion par paire (`alignedPair`) : à réécrire

- Surlignage : une seule image pour toutes les paires. Un temps par paire, avec le groupe qu'elle casse.
- Actuel : « Prends ensemble les cases L2C7 et L1C1, et essaie le 7 en L2C7. »
  - Problème : La méthode (essayer toutes les paires) n'est pas annoncée.
  - Réécriture : « Prends les cases L2C7 et L1C1. Mets le 7 en L2C7 pour voir, puis essaie chaque candidat de L1C1 avec lui. »
- Actuel : « Avec le 1 en L1C1 : les 2 cases L8C1 et L8C7 n'auraient plus que 1 chiffres. »
  - Problème : Donne « plus que 1 chiffres ». Ne dit pas que ce sont les deux chiffres essayés qui disparaissent.
  - Réécriture : « Avec le 1 en L1C1, les 2 cases L8C1 et L8C7 perdent les deux chiffres essayés. Il ne leur reste pas assez de chiffres (1 pour 2 cases) : impossible. »
- Actuel : « Aucune possibilité ne reste en L1C1 : le 7 n'est donc pas en L2C7. »
  - Problème : Ordre des mots.
  - Réécriture : « Plus aucun candidat n'est possible en L1C1 : le 7 ne peut donc pas être en L2C7. »
- Conseil actuel : « casser un groupe » n'est pas expliqué.

### ALS-XY-Wing (`alsXYWing`) : à réécrire

- Surlignage : la première phrase parle de tout le motif, mais la grille ne montre que la case de départ. Ajouter un premier temps qui montre toutes les zones et toutes les cases citées, puis un second pour « Pars d'ici ».
- Les trois ensembles doivent être listés avant la chaîne.
- Selon l'exemple, un ensemble du début et de la fin peuvent partager une case : la grille écrit alors le même candidat vrai et faux. Exact, mais illisible (cas rencontré : le 3 en L4C4, puis « L1C4/L4C4 »).
- Actuel : « Suis des ensembles « presque verrouillés » : des cases avec juste un chiffre de plus que de cases. Retire un chiffre à l'un, et tous ses autres chiffres sont fixés. »
  - Problème : Même inexactitude (« fixés »), et « des cases avec juste un chiffre de plus que de cases » se lit mal.
  - Réécriture : « Suis des groupes de cases « presque verrouillés » : dans une même ligne, colonne ou bloc, juste un chiffre de plus que de cases. Quand un groupe perd un chiffre, il utilise tous les autres et exclut l'un d'eux chez le suivant. »
- Phrases communes à corriger : P11, P13, P14, P15.
- Conseil actuel (partagé par 7 techniques) : Partagé, sans le rôle du pont.

### Chaîne d'ALS (`alsChain`) : à réécrire

- Surlignage : la première phrase parle de tout le motif, mais la grille ne montre que la case de départ. Ajouter un premier temps qui montre toutes les zones et toutes les cases citées, puis un second pour « Pars d'ici ».
- Même remarque sur les ensembles qui partagent une case.
- Lister les ensembles, numérotés, avant de commencer.
- Actuel : « Suis des ensembles « presque verrouillés » : des cases avec juste un chiffre de plus que de cases. Retire un chiffre à l'un, et tous ses autres chiffres sont fixés. »
  - Problème : Même inexactitude (« fixés »), et « des cases avec juste un chiffre de plus que de cases » se lit mal.
  - Réécriture : « Suis des groupes de cases « presque verrouillés » : dans une même ligne, colonne ou bloc, juste un chiffre de plus que de cases. Quand un groupe perd un chiffre, il utilise tous les autres et exclut l'un d'eux chez le suivant. »
- Phrases communes à corriger : P11, P13, P14, P15.
- Conseil actuel (partagé par 7 techniques) : Partagé.

### Death Blossom (`deathBlossom`) : à réécrire

- Surlignage : le premier temps ne montre que la tige, alors que la phrase annonce les pétales.
- Actuel : « La case L7C5 est la tige : ses candidats sont 3, 4 et 9. Chacun d'eux touche un ensemble « presque verrouillé », un pétale. »
  - Problème : « touche » est vague, « presque verrouillé » n'est pas défini, et les pétales ne sont pas montrés à ce moment.
  - Réécriture : « La case L7C5 est la tige. Ses candidats : 3, 4 et 9. Pour chacun, il y a un pétale : un groupe de cases avec juste un chiffre de plus que de cases, qui perd ce chiffre si la tige le prend. »
- Phrases communes à corriger : P15.
- Conseil actuel (partagé par 7 techniques) : Partagé ; ne parle ni de tige ni de pétale.


## Chaînes

### X-Chain (`xChain`) : à retoucher

- Surlignage : la première phrase parle de tout le motif, mais la grille ne montre que la case de départ. Ajouter un premier temps qui montre toutes les zones et toutes les cases citées, puis un second pour « Pars d'ici ».
- Actuel : « Ne regarde que le 1, et suis les lignes, colonnes et blocs où il n'a que deux places. »
  - Problème : Le mécanisme n'est pas dit.
  - Réécriture : « Ne regarde que le 1. La chaîne passe par des lignes, des colonnes ou des blocs où il n'a que deux places : si l'une est fausse, l'autre est vraie. »
- Phrases communes à corriger : P11, P12, P13, P14.
- Conseil actuel (partagé par 6 techniques) : Partagé, à remplacer par la fiche.

### X-Chain groupée (`groupedXChain`) : à retoucher

- Surlignage : la première phrase parle de tout le motif, mais la grille ne montre que la case de départ. Ajouter un premier temps qui montre toutes les zones et toutes les cases citées, puis un second pour « Pars d'ici ».
- « le 1 en L3C1/L3C2 » : la barre oblique n'est pas une phrase. Écrire « en L3C1 ou L3C2 » quand c'est vrai, « ni en L3C1 ni en L3C2 » quand c'est faux.
- Actuel : « Ne regarde que le 1. Ses places peuvent aller par groupes de deux ou trois cases alignées dans un bloc : on les traite comme une seule. »
  - Problème : « on les traite comme une seule » : une seule quoi ? Le sens (dans l'une d'elles) manque.
  - Réécriture : « Ne regarde que le 1. Deux ou trois cases alignées dans un bloc comptent ici comme une seule place : « le 1 est dans l'une d'elles ». »
- Phrases communes à corriger : P11, P12, P13, P14.
- Conseil actuel (partagé par 6 techniques) : Ne parle pas des paquets.

### XY-Chain (`xyChain`) : à retoucher

- Surlignage : la première phrase parle de tout le motif, mais la grille ne montre que la case de départ. Ajouter un premier temps qui montre toutes les zones et toutes les cases citées, puis un second pour « Pars d'ici ».
- Actuel : « Suis des cases à deux candidats : chacune partage un chiffre avec la suivante, et la voit. »
  - Problème : Le mécanisme n'est pas dit.
  - Réécriture : « Suis des cases à deux candidats. Chacune voit la suivante et partage un chiffre avec elle : quand l'une prend ce chiffre, l'autre le perd et prend son autre candidat. »
- Phrases communes à corriger : P11, P13, P14.
- Conseil actuel (partagé par 6 techniques) : Commence par « un chiffre qui n'a que deux places » : inutile ici, seules comptent les cases à deux candidats.

### Chaîne d'inférences (AIC) (`aic`) : à retoucher

- Surlignage : la première phrase parle de tout le motif, mais la grille ne montre que la case de départ. Ajouter un premier temps qui montre toutes les zones et toutes les cases citées, puis un second pour « Pars d'ici ».
- Le sigle AIC n'est pas expliqué.
- Actuel : « Suis une chaîne de « soit l'un, soit l'autre » : un chiffre qui n'a que deux places dans une ligne, une colonne ou un bloc, ou une case à deux candidats. »
  - Problème : « soit l'un, soit l'autre » n'est pas une explication, et se lit « un seul des deux ».
  - Réécriture : « Suis une chaîne : chaque fois qu'un candidat est faux, un autre est vrai. Cela arrive quand un chiffre n'a que deux places dans une ligne, une colonne ou un bloc, ou quand une case n'a que deux candidats. »
- Phrases communes à corriger : P11, P12, P13.
- Conseil actuel (partagé par 6 techniques) : « soit l'un, soit l'autre » se lit « un seul des deux ».

### Chaîne d'inférences groupée (`groupedAIC`) : à retoucher

- Surlignage : la première phrase parle de tout le motif, mais la grille ne montre que la case de départ. Ajouter un premier temps qui montre toutes les zones et toutes les cases citées, puis un second pour « Pars d'ici ».
- Même remarque sur la barre oblique.
- Actuel : « Suis une chaîne de « soit l'un, soit l'autre ». Un maillon peut être un groupe de cases alignées dans un bloc. »
  - Problème : « soit l'un, soit l'autre » se lit « un seul des deux » alors que le lien dit « au moins un ». Maillon non défini.
  - Réécriture : « Suis une chaîne : chaque fois qu'un candidat est faux, un autre est vrai. Ici, deux ou trois cases alignées dans un bloc peuvent compter comme une seule place. »
- Phrases communes à corriger : P11, P12, P13, P14.
- Conseil actuel (partagé par 6 techniques) : Ne parle pas des paquets.

### ALS-AIC (`alsAIC`) : à réécrire

- Surlignage : la première phrase parle de tout le motif, mais la grille ne montre que la case de départ. Ajouter un premier temps qui montre toutes les zones et toutes les cases citées, puis un second pour « Pars d'ici ».
- Dire à quel moment on traverse l'ensemble.
- Actuel : « Suis une chaîne qui passe par un ensemble « presque verrouillé » : des cases avec juste un chiffre de plus que de cases. »
  - Problème : La propriété utile de l'ensemble n'est pas dite.
  - Réécriture : « Suis une chaîne qui traverse un groupe « presque verrouillé » : dans une même ligne, colonne ou bloc, juste un chiffre de plus que de cases. S'il perd un chiffre, il utilise tous les autres. »
- Phrases communes à corriger : P11, P12, P13, P15.
- Conseil actuel (partagé par 7 techniques) : Ne parle que des groupes, pas de la chaîne qui les traverse.

### Chaîne par rectangle unique (`rectangleAIC`) : à réécrire

- Surlignage : la première phrase parle de tout le motif, mais la grille ne montre que la case de départ. Ajouter un premier temps qui montre toutes les zones et toutes les cases citées, puis un second pour « Pars d'ici ».
- Actuel : « Suis une chaîne qui passe par un rectangle : ses quatre cases ne peuvent pas contenir seulement deux chiffres, car la grille n'a qu'une solution. »
  - Problème : Le lien entre « deux chiffres » et « une solution » n'est pas expliqué pour qui n'a jamais vu un rectangle unique.
  - Réécriture : « Suis une chaîne qui passe par un rectangle de quatre cases sur deux blocs. Avec deux chiffres seulement, on pourrait les échanger et la grille aurait deux solutions. Au moins un des candidats en plus est donc vrai. »
- Actuel : « Le rectangle L5C5, L5C6, L9C5 et L9C6 ne doit pas contenir seulement 4 et 5, sinon la grille aurait deux solutions. Sans le 1, c'est donc que le 7 en L9C5 est vrai. »
  - Problème : « Sans le 1, c'est donc que » : il manque qu'il n'y a QUE deux chiffres en plus.
  - Réécriture : « Le rectangle L5C5, L5C6, L9C5 et L9C6 ne peut pas se remplir avec 4 et 5 seulement, sinon la grille aurait deux solutions. Il n'a que deux chiffres en plus. Sans le 1, il reste l'autre : le 7 en L9C5 est vrai. »
- Phrases communes à corriger : P11, P12, P13.
- Conseil actuel (partagé par 6 techniques) : Ne parle pas du rectangle.


## Gros poissons

### Poisson Franken (`frankenSwordfish`) : à réécrire

- Surlignage : les deux cas de la preuve ont exactement la même image. Au premier, griser la nageoire ; au second, ne garder qu'elle et marquer les cases qu'elle voit. Ce qui reste commun est la conclusion.
- Départ et arrivée ont la même teinte.
- Actuel : « Ne regarde que le 3, dans 3 zones sans case commune : la colonne 1, la colonne 5 et le bloc 2. Ses places tombent dans 3 autres zones : les lignes 3, 4 et 9. »
  - Problème : Inexact : une ligne et une colonne ont toujours une case commune. C'est une PLACE DU CHIFFRE commune qui est interdite. Avec une nageoire, « ses places tombent dans » est aussitôt démenti.
  - Réécriture : « Ne regarde que le 3. Prends 3 zones de départ, qui ne partagent aucune de ses places : la colonne 1, la colonne 5 et le bloc 2. Pour couvrir ces places, prends 3 zones d'arrivée : les lignes 3, 4 et 9. »
- Actuel : « Ces 3 zones demandent chacune un 3, et chaque zone qui les couvre ne peut en recevoir qu'un. Celles-ci ont donc toutes le leur, et n'en acceptent pas d'autre. »
  - Problème : « celles-ci », « le leur » : on ne sait plus de quelles zones on parle. Il manque « aucun exemplaire ne sert deux fois ».
  - Réécriture : « Chaque zone de départ demande un 3, et aucun ne sert deux fois : il en faut 3. Chaque zone d'arrivée n'en accepte qu'un. Quand toutes les places sont couvertes, chaque zone d'arrivée a donc le sien, et ses autres cases le perdent. »
- Actuel : « Si le 3 est plutôt dans la nageoire, il disparaît des cases qu'elle voit. Une case concernée dans les deux cas perd le 3 quoi qu'il arrive. »
  - Problème : Les cases doivent voir TOUTE la nageoire. Ici ses cases peuvent être dans des blocs différents : la nuance compte.
  - Réécriture : « Si une case de la nageoire a le 3, une case qui voit toute la nageoire le perd. Une case touchée dans les deux cas ne peut donc jamais avoir le 3. »
- Phrases communes à corriger : P6.
- Conseil actuel (partagé par 9 techniques) : FAUX en partie : la nageoire peut être dans deux blocs (L1C4 et L7C5 dans l'exemple) et le motif n'est pas « un X-Wing raté » mais un poisson dont une zone est un bloc.

### Poisson mutant (`mutantFish`) : à réécrire

- Surlignage : les deux cas de la preuve ont exactement la même image. Au premier, griser la nageoire ; au second, ne garder qu'elle et marquer les cases qu'elle voit. Ce qui reste commun est la conclusion.
- Départ et arrivée ont la même teinte ; avec trois genres de zones, on ne peut pas les séparer à l'œil.
- Actuel : « Ne regarde que le 5, dans 3 zones sans case commune : la ligne 6, la ligne 9 et la colonne 8. Ses places tombent dans 3 autres zones : la ligne 4, la colonne 5 et le bloc 9. »
  - Problème : Inexact : une ligne et une colonne ont toujours une case commune. C'est une PLACE DU CHIFFRE commune qui est interdite. Avec une nageoire, « ses places tombent dans » est aussitôt démenti.
  - Réécriture : « Ne regarde que le 5. Prends 3 zones de départ, qui ne partagent aucune de ses places : la ligne 6, la ligne 9 et la colonne 8. Pour couvrir ces places, prends 3 zones d'arrivée : la ligne 4, la colonne 5 et le bloc 9. »
- Actuel : « Ces 3 zones demandent chacune un 5, et chaque zone qui les couvre ne peut en recevoir qu'un. Celles-ci ont donc toutes le leur, et n'en acceptent pas d'autre. »
  - Problème : « celles-ci », « le leur » : on ne sait plus de quelles zones on parle. Il manque « aucun exemplaire ne sert deux fois ».
  - Réécriture : « Chaque zone de départ demande un 5, et aucun ne sert deux fois : il en faut 3. Chaque zone d'arrivée n'en accepte qu'un. Quand toutes les places sont couvertes, chaque zone d'arrivée a donc le sien, et ses autres cases le perdent. »
- Actuel : « Si le 5 est plutôt dans la nageoire, il disparaît des cases qu'elle voit. Une case concernée dans les deux cas perd le 5 quoi qu'il arrive. »
  - Problème : Les cases doivent voir TOUTE la nageoire. Ici ses cases peuvent être dans des blocs différents : la nuance compte.
  - Réécriture : « Si une case de la nageoire a le 5, une case qui voit toute la nageoire le perd. Une case touchée dans les deux cas ne peut donc jamais avoir le 5. »
- Phrases communes à corriger : P6.
- Conseil actuel (partagé par 9 techniques) : FAUX : les places en trop peuvent être dans plusieurs blocs (L6C2 et L9C2 dans l'exemple), et partir d'un X-Wing n'aide pas à le voir.

### Poisson Kraken (`krakenFish`) : à réécrire

- Surlignage : la case qui va perdre le chiffre n'est pas montrée au premier temps, alors que la phrase la cite.
- Le lien avec le poisson disparaît dès la première conséquence.
- Actuel : « Sans la nageoire, le motif est complet et retire le 5 de L9C8. Reste à voir ce que donne la nageoire. »
  - Problème : « ce que donne la nageoire » : la preuve attendue n'est pas annoncée.
  - Réécriture : « Si aucune case de la nageoire n'a le 5, le motif est complet et L9C8 perd le 5. Il reste à vérifier que chaque case de la nageoire donne le même résultat. »
- Phrases communes à corriger : P5, P6, P15.
- Conseil actuel (partagé par 9 techniques) : FAUX : la case à nettoyer ne voit pas la nageoire (c'est tout l'intérêt), et la nageoire peut être dans plusieurs blocs.


## Grilles extrêmes

### Feu d'artifice triple (`fireworkTriple`) : à réécrire

- Surlignage : le bloc du croisement, cité quatre fois, n'est pas peint.
- Actuel : « Hors de le bloc 6, les chiffres 2, 4 et 7 n'y ont que deux places possibles : L6C3 et L7C7. »
  - Problème : Donne « Hors de le bloc 6 ». « que deux » est faux : un chiffre peut n'en avoir qu'une (dans l'exemple, le 4 n'a que L6C3).
  - Réécriture : « Sans compter le bloc 6, chacun de ces chiffres y a deux places au plus, toujours les mêmes : L6C3 et L7C7. Ces chiffres sont : 2, 4 et 7. »
- Actuel : « Prends l'un de ces chiffres. S'il n'est ni en L6C3 ni en L7C7, il est dans le bloc 6 à la fois pour la ligne 6 et pour la colonne 7 : c'est donc leur croisement, L6C7. »
  - Problème : Saut logique : il manque « un seul exemplaire par bloc ».
  - Réécriture : « Prends l'un de ces chiffres et suppose qu'il n'est ni en L6C3 ni en L7C7. Alors la ligne 6 doit le placer dans le bloc 6, et la colonne 7 aussi. Comme le bloc 6 n'en contient qu'un, c'est la même case : le croisement, L6C7. »
- Actuel : « Chacun des trois chiffres occupe ainsi au moins une des trois cases : ils les remplissent toutes, et chacun n'y va qu'une fois. »
  - Problème : Juste ; la conséquence sur les autres candidats manque.
  - Réécriture : « Chacun des trois chiffres occupe donc au moins une des trois cases. Trois chiffres pour trois cases : chacun en prend exactement une, et tout autre candidat y est impossible. »
- Actuel : « Ailleurs dans le bloc 6, hors de la croix, un de ces chiffres devrait aller en L6C3 et en L7C7 à la fois : c'est exclu aussi. »
  - Problème : La raison manque : être dans les deux cases extérieures n'est pas interdit en soi. C'est le manque de place pour les deux autres chiffres qui l'interdit.
  - Réécriture : « Si un de ces chiffres était ailleurs dans le bloc 6, hors de la ligne et de la colonne, il devrait être en L6C3 et en L7C7 à la fois. Il ne resterait qu'une case pour les deux autres chiffres : impossible. »
- Conseil actuel (partagé par 2 techniques) : « n'y ont chacun qu'une place, toujours les deux mêmes » se contredit : une place au plus sur la ligne, une au plus sur la colonne.

### Feu d'artifice quadruple (`fireworkQuad`) : à réécrire

- Les deux croisements ont chacun DEUX chiffres : le montrer avec deux couleurs, et le dire avant la preuve.
- Actuel : « Sur la ligne et la colonne de L4C6, les chiffres 3 et 4 n'ont hors de son bloc que les places L4C1 et L9C6. »
  - Problème : « n'ont que les places » laisse croire que chaque chiffre a les deux. Les mots « croisement » et « ailes » arrivent plus tard sans définition.
  - Réécriture : « Premier point à vérifier à ce croisement, L4C6 : sur sa ligne et sa colonne, sans compter son bloc, les chiffres 3 et 4 ont deux places au plus, L4C1 et L9C6. »
- Actuel : « Un de ces chiffres absent des deux ailes L4C1 et L9C6 va forcément au croisement de sa ligne et de sa colonne. »
  - Problème : « ailes » n'est pas défini, et la raison est sautée.
  - Réécriture : « Appelle L4C1 et L9C6 les ailes. Prends un de ces chiffres. S'il n'est dans aucune aile, sa ligne et sa colonne le placent toutes les deux dans le bloc de son croisement. C'est la même case : le croisement. »
- Actuel : « Quatre chiffres occupent donc chacun au moins une des quatre cases : ils les remplissent toutes, et L4C6 ne garde que 3 et 4, L9C1 que 1 et 2. »
  - Problème : « ne garde que 3 et 4, L9C1 que 1 et 2 » : ellipse illisible. Il faut dire que chaque croisement a SES deux chiffres.
  - Réécriture : « Chacun des quatre chiffres occupe donc au moins une des quatre cases : ils les remplissent, une case chacun. Chaque croisement ne garde que ses deux chiffres : L4C6 garde 3 et 4, et L9C1 garde 1 et 2. »
- Actuel : « Ailleurs dans le bloc d'un croisement, hors de la croix, son chiffre devrait aller aux deux ailes à la fois : c'est exclu aussi. »
  - Problème : La raison de l'exclusion manque ; « la croix » n'est pas définie ; « son chiffre » alors que chaque croisement en a deux.
  - Réécriture : « Si un chiffre était ailleurs dans le bloc de son croisement, hors de sa ligne et de sa colonne, il devrait prendre les deux ailes. Il ne resterait que deux cases pour les trois autres chiffres : impossible. »
- Conseil actuel (partagé par 2 techniques) : FAUX : « Avec trois chiffres dans ce cas, le motif est complet ». C'est le triple ; ici il faut deux chiffres à chacun des deux croisements opposés.

### Oddagone à deux chiffres (`bivalueOddagon`) : à retoucher

- Tracer la boucle : dans l'exemple, cinq cases sans aucun trait.
- Actuel : « Suis la boucle L1C5, L1C8, L3C7, L5C7 et L5C5 : chaque case voit la suivante, la dernière voit la première, et toutes peuvent contenir le 3 et le 4. »
  - Problème : Trois idées dans une phrase.
  - Réécriture : « Suis la boucle L1C5, L1C8, L3C7, L5C7 et L5C5. Chaque case voit la suivante, et la dernière voit la première. Le 3 et le 4 sont possibles dans toutes. »
- Actuel : « Avec ces deux chiffres seulement, il faudrait les alterner d'une case à l'autre. Sur une boucle de 5 cases, un nombre impair, on finit toujours avec deux voisines identiques : c'est impossible. »
  - Problème : « deux voisines identiques » : dire lesquelles, la dernière et la première.
  - Réécriture : « Avec ces deux chiffres seulement, il faudrait alterner d'une case à la suivante. La boucle a 5 cases, un nombre impair : la dernière aurait le même chiffre que la première, alors qu'elles se voient. C'est impossible. »
- Actuel : « Pour l'éviter, le 1 est forcément dans l'une de ces cases : L1C5 et L5C5. Une case qui les voit toutes ne peut pas l'avoir. »
  - Problème : « est forcément dans l'une de ces cases » se lit « une seule ». Plusieurs peuvent l'avoir.
  - Réécriture : « Pour l'éviter, au moins une de ces cases prend le 1 : L1C5 et L5C5. Une case qui les voit toutes ne peut donc pas l'avoir. »
- Conseil actuel : Bon conseil, gardé dans l'esprit de la fiche.

### Tridagone (`tridagon`) : à réécrire

- Surlignage : douze cases d'une même couleur. Montrer le sens dans chaque bloc, avec une teinte pour les trois blocs semblables et une autre pour le quatrième.
- Actuel : « Quatre blocs en rectangle ont chacun trois cases, une par ligne et une par colonne : L4C3, L5C1, L6C2, L4C8, L5C7, L6C9, L7C1, L8C3, L9C2, L7C8, L8C7 et L9C9. »
  - Problème : Douze cases dans une liste : elles devraient être données bloc par bloc (quatre arguments).
  - Réécriture : « Quatre blocs forment un rectangle. Dans chacun, prends trois cases, une par ligne et une par colonne : L4C3, L5C1, L6C2, L4C8, L5C7, L6C9, L7C1, L8C3, L9C2, L7C8, L8C7 et L9C9. »
- Actuel : « Hormis L4C3, ces douze cases ne contiennent que les chiffres 2, 5 et 9. »
  - Problème : « Hormis » est rare à l'oral ; les candidats en plus ne sont pas nommés.
  - Réécriture : « Ces douze cases n'ont que les chiffres 2, 5 et 9, sauf L4C3 (candidats en plus, en bleu). »
- Actuel : « Remplir ces douze cases avec ces trois chiffres seulement est impossible : dans cette disposition, tous les essais finissent avec deux chiffres identiques sur une même ligne ou colonne. »
  - Problème : « dans cette disposition » cache la condition essentielle (le sens des diagonales). Sans elle, un joueur appliquera la règle à tort.
  - Réécriture : « Avec ces trois chiffres seulement, on ne peut pas remplir les douze cases. Le sens des cases compte : trois blocs les ont dans un sens, le quatrième dans l'autre. Tous les remplissages donnent alors deux chiffres égaux sur une ligne ou une colonne. »
- Actuel : « Seule L4C3 peut éviter cela : elle prend forcément un de ses autres candidats, 1. »
  - Problème : « un de ses autres candidats, 9 » quand il n'y en a qu'un ; l'effacement n'est pas annoncé.
  - Réécriture : « Seule L4C3 a autre chose : elle prend donc un candidat en plus (1), et perd les chiffres du motif. »
- Conseil actuel (partagé par 2 techniques) : INCOMPLET : le sens des cases n'est pas mentionné. Or la moitié seulement des 1 296 dispositions est impossible (648, essai complet refait en Python).

### Chaîne par tridagone (`tridagonChain`) : à réécrire

- Même remarque sur le sens.
- Actuel : « Quatre blocs en rectangle ont chacun trois cases, une par ligne et une par colonne : L1C3, L2C2, L3C1, L1C4, L2C5, L3C6, L4C1, L5C2, L6C3, L4C4, L5C5 et L6C6. »
  - Problème : Douze cases dans une liste : elles devraient être données bloc par bloc (quatre arguments).
  - Réécriture : « Quatre blocs forment un rectangle. Dans chacun, prends trois cases, une par ligne et une par colonne : L1C3, L2C2, L3C1, L1C4, L2C5, L3C6, L4C1, L5C2, L6C3, L4C4, L5C5 et L6C6. »
- Actuel : « Hormis L4C4 et L5C5, ces douze cases ne contiennent que les chiffres 1, 2 et 3. »
  - Problème : « Hormis » est rare à l'oral ; les candidats en plus ne sont pas nommés.
  - Réécriture : « Ces douze cases n'ont que les chiffres 1, 2 et 3, sauf L4C4 et L5C5 (candidats en plus, en bleu). »
- Actuel : « Remplir ces douze cases avec ces trois chiffres seulement est impossible : dans cette disposition, tous les essais finissent avec deux chiffres identiques sur une même ligne ou colonne. »
  - Problème : « dans cette disposition » cache la condition essentielle (le sens des diagonales). Sans elle, un joueur appliquera la règle à tort.
  - Réécriture : « Avec ces trois chiffres seulement, on ne peut pas remplir les douze cases. Le sens des cases compte : trois blocs les ont dans un sens, le quatrième dans l'autre. Tous les remplissages donnent alors deux chiffres égaux sur une ligne ou une colonne. »
- Actuel : « L'un des candidats en plus est donc vrai. Essaie-les tous. »
  - Problème : « L'un » se lit « un seul ».
  - Réécriture : « Au moins un des candidats en plus est donc juste. Essaie-les tous. »
- Phrases communes à corriger : P15.
- Conseil actuel (partagé par 2 techniques) : Dit de regarder les cases qui ont autre chose, pas d'essayer leurs candidats.

### SK-Loop (`skLoop`) : à réécrire

- Huit phrases presque identiques d'affilée : un temps par passage de l'anneau, avec sa zone peinte, serait lisible.
- Surlignage : les zones ne sont jamais peintes.
- Actuel : « Les quatre cases L4C4, L4C7, L7C7 et L7C4 forment un rectangle sur quatre blocs. Autour d'elles, 12 cases vides voisines forment une boucle fermée. »
  - Problème : « voisines » n'est pas précisé, et les huit groupes, qui font tout le motif, ne sont pas annoncés.
  - Réécriture : « Les quatre cases L4C4, L4C7, L7C7 et L7C4 (en bleu) sont les coins d'un rectangle sur quatre blocs. Dans chaque bloc, prends les voisines du coin sur sa ligne et sur sa colonne : 12 cases vides, rangées en huit groupes qui forment un anneau. »
- Actuel : « Dans la ligne 4, la boucle partage les chiffres 6 et 9. »
  - Problème : « les chiffres 3 » au pluriel pour un seul ; « la boucle partage » ne dit pas entre qui.
  - Réécriture : « Dans la ligne 4, deux groupes qui se suivent partagent : 6 et 9. »
- Actuel : « Compte : la boucle a 12 cases et ne dispose que de 12 chiffres en tout. Chaque lien doit donc utiliser tous les siens, sinon une case resterait vide. »
  - Problème : « 12 chiffres en tout » est faux à la lettre (il n'y en a que neuf). « lien » n'est pas défini. La raison « une fois au plus par zone » manque.
  - Réécriture : « Additionne ces listes : 12 emplacements pour 12 cases. Dans une même zone, un chiffre ne sert qu'une fois : chaque emplacement remplit une case au plus. Ils servent donc tous, sinon une case resterait vide. »
- Actuel : « Les chiffres de chaque lien sont ainsi réservés à la boucle, dans leur ligne, leur colonne ou leur bloc. »
  - Problème : « lien » n'est pas défini.
  - Réécriture : « Dans chacune de ces zones, les chiffres partagés sont pris par l'anneau : les autres cases de la zone les perdent. »
- Conseil actuel : « si ces seize cases se partagent peu de chiffres, compte-les » : ne dit ni quoi compter ni quel total atteindre.

### Exocet (`exocet`) : à réécrire

- Surlignage : les compagnes, dont dépend la preuve, ne sont pas montrées.
- Le moteur connaît la cible concernée par chaque chiffre exclu et ne la transmet pas.
- Actuel : « La base : L4C5 et L4C6, avec les seuls candidats 1, 4, 5 et 9. »
  - Problème : « base » n'est pas définie.
  - Réécriture : « D'abord la base, deux cases alignées d'un bloc : L4C5 et L4C6. Elles n'ont que ces candidats : 1, 4, 5 et 9. Deux d'entre eux sont les bons. »
- Actuel : « Les cibles : L6C2 et L5C7, dans les deux blocs voisins. Leurs compagnes L5C2 et L6C7 n'ont aucun de ces chiffres. »
  - Problème : « compagnes » n'est pas défini et ces cases ne sont PAS surlignées.
  - Réécriture : « Puis les cibles, une dans chacun des deux blocs voisins : L6C2 et L5C7. À côté de chaque cible, une case ne doit avoir aucun chiffre de la base, sa compagne : L5C2 et L6C7. »
- Actuel : « Prends un chiffre vrai de la base. Dans ces trois blocs, il ne peut croiser les colonnes 2, 4 et 7 que dans une cible : partout ailleurs, la base ou les compagnes l'excluent. »
  - Problème : « chiffre vrai », « croiser les colonnes » : obscur.
  - Réécriture : « Prends un des deux bons chiffres de la base et suis les colonnes 2, 4 et 7. Dans les trois blocs alignés, ce chiffre n'y a de place que dans une cible : ailleurs, la base l'exclut ou la compagne ne l'a pas. »
- Actuel : « Il lui faut une place sur chacune des trois, et hors de ces blocs il n'en a que deux au plus. Il occupe donc une des cibles. »
  - Problème : Inexact : il peut avoir plus de deux PLACES hors de ces blocs (jusqu'à six) ; ce sont deux EXEMPLAIRES au plus. « une des cibles » doit être « au moins une ».
  - Réécriture : « Il doit y figurer trois fois, une par zone. Hors de ces blocs, ses places se rangent dans deux zones : il ne peut y être que deux fois au plus. Il occupe donc au moins une cible. »
- Actuel : « La base a deux chiffres et il y a deux cibles : elles prennent exactement les deux chiffres de la base, un chacune. Tout autre candidat y est impossible. »
  - Problème : Juste ; le lien avec « au moins une » manquait.
  - Réécriture : « Les deux bons chiffres de la base occupent chacun au moins une cible, et il y a deux cibles : une chacun. Tout autre candidat y est impossible. »
- Actuel : « Le chiffre d'une cible doit aussi trouver place à côté de l'autre cible. Ce n'est pas possible ici pour : 1. »
  - Problème : Ne dit pas de quelle cible il s'agit. Dans l'exemple, le 1 est exclu de L6C2 mais reste possible en L5C7 : le lecteur peut croire qu'il est exclu des deux.
  - Réécriture : « Le chiffre d'une cible doit aussi aller dans le bloc de l'autre cible, à côté d'elle. Pour 1, ces cases sont fermées : la cible concernée le perd. »
- Conseil actuel : FAUX quand le motif est tourné : « une case possible par colonne » devient par ligne. Et la condition vraie porte sur les places HORS des trois blocs (deux rangées au plus), pas dans les blocs voisins.

### Ensemble multi-secteurs (MSLS) (`multiSector`) : à réécrire

- Surlignage : aucune ligne ni colonne peinte, et les deux familles de chiffres ne sont pas annoncées.
- Un temps par ligne et par colonne comptée.
- Actuel : « Prends les 12 cases vides au croisement de les lignes 1, 2, 5 et 7 et de les colonnes 5, 6 et 9. »
  - Problème : Donne « au croisement de les lignes … et de les colonnes … ».
  - Réécriture : « Prends les lignes 1, 2, 5 et 7, puis les colonnes 5, 6 et 9. Garde les 12 cases vides où elles se croisent. »
- Actuel : « Compte dans la ligne 1 : 5. »
  - Problème : « Compte dans la ligne 1 : 5. » se lit « il y en a 5 » alors que c'est le chiffre 5. Et rien ne dit que l'on a trié les chiffres en deux familles.
  - Réécriture : « Dans la ligne 1, ces cases peuvent recevoir : 5. »
- Actuel : « Cela fait 12 chiffres comptés, pour 12 cases. Chaque case en utilise un, et un même compte ne sert qu'une fois : ils servent donc tous. »
  - Problème : « 12 chiffres » est faux à la lettre, il n'y en a que neuf : ce sont 12 emplacements. « un même compte ne sert qu'une fois » n'est pas justifié.
  - Réécriture : « Additionne : cela fait 12 emplacements, pour 12 cases. Chaque case en utilise un. Un chiffre ne sert qu'une fois dans sa ligne ou sa colonne, donc aucun emplacement ne sert deux fois : ils servent tous. »
- Actuel : « Chaque chiffre compté est ainsi placé dans le groupe : il disparaît du reste de sa ligne ou de sa colonne. »
  - Problème : Précise où le chiffre disparaît.
  - Réécriture : « Chaque chiffre compté est donc pris par une case du groupe, dans la ligne ou la colonne où on l'a compté. Il disparaît du reste de cette ligne ou de cette colonne. »
- Conseil actuel : « un groupe par ligne et l'autre par colonne » : dire que ce sont les candidats des cases choisies que l'on compte.


## Dernier recours

### Chaîne forcée par une case (`cellForcingChain`) : à retoucher

- Entre deux essais, rien ne dit que l'on revient à la grille de départ.
- Phrases communes à corriger : P15.
- Conseil actuel (partagé par 4 techniques) : Partagé avec les essais par zone.

### Chaîne forcée par une zone (`unitForcingChain`) : à retoucher

- Entre deux essais, rien ne dit que l'on revient à la grille de départ.
- Phrases communes à corriger : P15.
- Conseil actuel (partagé par 4 techniques) : Partagé avec les essais par case.

### Chaîne de contradiction (`contradictionChain`) : à retoucher

- JAMAIS sortie dans la résolution normale (voir « Moteur »). Garder la fiche, mais ne pas en faire une étape de campagne.
- Actuel : « Essaie le 6 en L1C4 : on va montrer que c'est impossible. »
  - Problème : Dit le but, pas la méthode.
  - Réécriture : « Suppose que le 6 en L1C4 est vrai. Deux suites de conséquences vont se contredire. »
- Actuel : « Le 6 en L1C1 serait à la fois vrai et faux : c'est impossible. L'hypothèse de départ est donc fausse. »
  - Problème : Un seul mot dans toute l'app : supposition (et non hypothèse).
  - Réécriture : « Le 6 en L1C1 serait à la fois vrai et faux : c'est impossible. La supposition de départ est donc fausse. »
- Phrases communes à corriger : P15.
- Conseil actuel (partagé par 3 techniques) : « une impossibilité » : ici c'est un candidat à la fois vrai et faux.

### Preuve par l'absurde (`forcingChain`) : à retoucher

- Le surlignage du « pourquoi » ne montre que la case de départ ; le déroulé pas à pas, lui, est bon.
- Actuel : « Aucun motif ne suffit ici : on raisonne par l'absurde. Suppose que L6C6 contienne le 1. »
  - Problème : « ne suffit » est une affirmation générale ; le moteur sait seulement qu'il n'a rien trouvé. « Par l'absurde » reste vague.
  - Réécriture : « Aucun motif plus simple n'a été trouvé ici : on raisonne par l'absurde. Suppose que L6C6 contient le 1, et cherche une impossibilité. »
- Actuel : « Déroule les conséquences obligatoires, coup après coup : on arrive à une impossibilité. L'hypothèse était donc fausse. »
  - Problème : « une impossibilité » : dire laquelle on cherche.
  - Réécriture : « Pose les chiffres obligés, l'un après l'autre : une case finit sans candidat, ou un chiffre sans place. C'est impossible, donc la supposition était fausse. »
- Conseil actuel (partagé par 3 techniques) : Partagé, à remplacer par la fiche.

### Filet forcé par une case (`cellForcingNet`) : à retoucher

- Jusqu'à onze coups d'affilée sans rappel du but. Annoncer dès le départ le candidat visé.
- « Donc le 8 en L8C5 est faux » : dire que c'est dans cet essai seulement.
- Conseil actuel (partagé par 4 techniques) : Partagé ; ne dit pas de poser tous les chiffres obligés sur une copie.

### Filet forcé par une zone (`regionForcingNet`) : à retoucher

- Mêmes remarques que pour le filet par une case.
- Conseil actuel (partagé par 4 techniques) : Partagé.

### Réseau forcé (`forcingNet`) : à réécrire

- « Aucun motif ne suffit » puis « coup après coup » : la supposition dans la supposition, seule nouveauté de cette technique, n'est annoncée nulle part. Ajouter : « En chemin, on démontrera de la même façon qu'un second candidat est impossible. »
- Actuel : « Aucun motif ne suffit ici : on raisonne par l'absurde. Suppose que L4C3 contienne le 9. »
  - Problème : « ne suffit » est une affirmation générale ; le moteur sait seulement qu'il n'a rien trouvé. « Par l'absurde » reste vague.
  - Réécriture : « Aucun motif plus simple n'a été trouvé ici : on raisonne par l'absurde. Suppose que L4C3 contient le 9, et cherche une impossibilité. »
- Actuel : « Déroule les conséquences obligatoires, coup après coup : on arrive à une impossibilité. L'hypothèse était donc fausse. »
  - Problème : « une impossibilité » : dire laquelle on cherche.
  - Réécriture : « Pose les chiffres obligés, l'un après l'autre : une case finit sans candidat, ou un chiffre sans place. C'est impossible, donc la supposition était fausse. »
- Conseil actuel (partagé par 3 techniques) : Identique à la preuve par l'absurde simple.


## Phrases qui n'apparaissent dans aucun exemple

Lues dans le code, non vues à l'écran : arguments laissés tels quels.

- Actuel : « Des étapes précédentes ont retiré le %1$@ d'autres cases dans %2$@. »
  - Problème : Juste, mais on ne sait pas que ces retraits complètent la liste des cases exclues.
  - Réécriture : « Dans %2$@, le %1$@ avait encore d'autres places : des étapes précédentes les ont éliminées. »
- Actuel : « Avec le %1$@ aussi en %2$@ : les deux cases se voient, c'est impossible. »
  - Problème : Ponctuation : « avec … : … » sans verbe.
  - Réécriture : « Le %1$@ aussi en %2$@ ? Impossible : les deux cases se voient. »
- Actuel : « Avec le %1$@ en %2$@ : la case %3$@ perdrait ses deux candidats. »
  - Problème : Saut logique : pourquoi les perdrait-elle ? Et « impossible » n'est pas dit.
  - Réécriture : « Avec le %1$@ en %2$@, la case %3$@ voit les deux chiffres essayés et perd ses deux candidats : impossible. »
- Actuel : « Si la cible prenait un chiffre dont les autres places dépendent de sa propre rangée (%1$@), il lui manquerait une place : exclu. »
  - Problème : On ne sait ni quelle cible, ni pourquoi. Le moteur mélange les deux cibles dans une seule liste (argument à ajouter).
  - Réécriture : « Pour certains chiffres (%1$@), une des deux places hors des blocs est dans l'alignement même d'une cible. Si cette cible prenait le chiffre, il n'aurait plus assez de places dans les deux autres zones : il est exclu de cette cible. »
- Actuel : « Un chiffre qui ne peut aller dans aucune cible n'est pas non plus dans la base : %1$@. »
  - Problème : Juste ; la raison est rappelée.
  - Réécriture : « Les deux bons chiffres de la base sont dans les cibles. Un chiffre qui n'a plus de cible possible n'est donc pas dans la base : %1$@. »
- Actuel : « La chaîne revient à son point de départ : c'est une boucle. Dans chaque lien, exactement un des deux maillons est vrai, même si on ne sait pas encore lequel. »
  - Problème : Lien et maillon ne sont pas définis ; la raison du « exactement » (les deux sens) manque.
  - Réécriture : « La chaîne revient à son point de départ : c'est une boucle, et on peut la suivre dans les deux sens. Entre deux étapes qui se suivent, exactement une est vraie, même si on ne sait pas encore laquelle. »
- Actuel : « Tout candidat qui gêne les deux maillons d'un même lien est donc impossible. »
  - Problème : « gêne les deux maillons d'un même lien » : incompréhensible sans définition.
  - Réécriture : « Un candidat qui ne peut être vrai avec aucune de ces deux étapes est donc faux. »
- Actuel : « Les ensembles traversés gardent aussi tous leurs autres chiffres : ces chiffres sont exclus des cases qui voient toutes leurs places. »
  - Problème : « gardent » se lit « conservent comme candidats ».
  - Réécriture : « Chaque groupe traversé contient aussi tous ses autres chiffres. Une case qui voit toutes les places d'un tel chiffre dans le groupe le perd donc. »
- Actuel : « Supposer que %1$@ est faux oblige à ce qu'il soit vrai : c'est impossible, donc il est vrai. »
  - Problème : « oblige à ce qu'il soit … c'est impossible, donc » : on peut croire que c'est « vrai » qui est impossible.
  - Réécriture : « En supposant que %1$@ est faux, on arrive à ce qu'il soit vrai. La supposition était donc fausse : %1$@ est vrai. »
- Actuel : « C'est directement la conclusion. »
  - Problème : Trop court pour être compris.
  - Réécriture : « Cette possibilité est elle-même la conclusion : rien à démontrer. »
- Actuel : « Mais la case %1$@ porte deux fois la même couleur, sur le %2$@ et sur le %3$@ : elle ne peut pas contenir les deux. La couleur %4$@ est donc fausse partout. »
  - Problème : Correct ; raccourci.
  - Réécriture : « Regarde %1$@ : le %2$@ et le %3$@ y ont la même couleur. Une case ne prend qu'un chiffre, donc la couleur %4$@ est fausse partout. »
- Actuel : « Mais si la couleur %2$@ était juste, la case %1$@ perdrait tous ses candidats. Cette couleur est donc fausse partout. »
  - Problème : Correct ; dit pourquoi c'est impossible.
  - Réécriture : « Si la couleur %2$@ était juste, elle exclurait tous les candidats de %1$@. La case resterait vide : cette couleur est donc fausse partout. »

## Moteur

Aucune erreur de logique trouvée : aucune des 75 conclusions, ni aucun lien des chaînes, n'est contredit par le vérificateur indépendant. C'est un contrôle sur 75 états, pas une preuve générale.

1. **Chaîne de contradiction, quasi morte.** Zéro sortie en résolution normale sur 1 000 grilles (67 897 coups). Raison probable, lue dans le code : chaque lien se lit dans les deux sens. « Si A, alors X » et « si A, alors non X » se recollent en une chaîne d'inférences qui efface A, et celle-ci est cherchée avant. L'exemple donné est donc pris dans un état où des chaînes plus simples concluent aussi.
2. **« Aucun motif ne suffit ici »** est dit par la preuve par l'absurde, alors que `step(using:)` peut l'afficher dans un état où un motif existe (exercices, campagne).
3. **Ensembles qui partagent une case.** Le départ d'une chaîne d'ALS peut être contenu dans son arrivée. La déduction est juste, l'image se contredit (même candidat vrai et faux). À éviter dans les exercices.
4. **Autres techniques jamais sorties sur ces 1 000 grilles** : paires à distance, Jellyfish sashimi, oddagone, filet forcé par une case. Une technique plus simple passe avant elles. Leur exemple est donc pris dans un état où d'autres techniques s'appliquent, mais ne donnent pas la même conclusion.
5. **Arguments à ajouter** pour bien expliquer : cases et chiffres de chaque ensemble (ALS), lignes ou colonnes (rectangle étendu), chiffres effacés dans chaque zone (Sue de Coq), cible concernée (Exocet), cases du tridagone bloc par bloc, coin absent (sashimi), case visée (filets).

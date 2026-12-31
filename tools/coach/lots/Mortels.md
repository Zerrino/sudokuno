# Lot Mortels (L11 + L12) : note de passation

**Statut : fini côté moteur.** 31/12/2026. Chapitres A7, A8, A9, A10. Reste au superviseur : `CoachText.swift`, corpus, traductions, Kotlin.

| Valeur brute | Nom affiché | Conclusions |
|---|---|---|
| `borescoper` | Motif de Borescoper | types 1 à 4 |
| `uniqueMatrix` | Matrice unique | types 1 à 4 |
| `rotatingPattern` | Matrice moins une case | types 1 à 4 |
| `qiuPattern` | Motif de Qiu | types 1 à 4 |

Famille `uniqueness` (donc coupées par l'interrupteur), niveau diabolique. Place : dans cet ordre, juste après `fireworkQuad`. Une seule retouche ailleurs : `guardianBeats` de `Boucles.swift` ne doit plus être `private` (déjà fait dans le HEAD ; le script s'en charge sinon).

## Intégrer

1. `python3 tools/coach/lots/Mortels/integre.py <racine>` : cas, étapes, moteur, tests, et quatre grilles ajoutées au corpus. Il s'arrête sans rien écrire si un repère a bougé.
2. `python3 tools/coach/fiches.py`
3. `COACH_RECORD=1 swift test -c release -Xswiftc -enable-testing --filter corpusMatches`
4. `CoachText.swift` :

```swift
        case .borescoper: L("Motif de Borescoper")
        case .uniqueMatrix: L("Matrice unique")
        case .rotatingPattern: L("Matrice moins une case")
        case .qiuPattern: L("Motif de Qiu")
```

Essayé ainsi sur une copie neuve de 211374a : suite entière verte, 187 tests. Le script du lot Impossibles s'applique ensuite sans conflit ; les deux ensemble n'ont pas été compilés.

## Une ou deux techniques ?

- **`uniqueMatrix` et `rotatingPattern` : deux.** La forme se ressemble, mais pas le geste. La matrice marche toujours. À la seconde il faut écrire chaque remplissage, et la règle est fausse sans cela. Les confondre apprendrait une règle fausse. Les présenter côte à côte dans la campagne.
- **Borescoper à 7 et à 8 cases : une seule**, même forme et même raisonnement.

## Ce qui est prouvé

| Motif | Preuve |
|---|---|
| Matrice, 9 cases, 4 chiffres | 1 056 remplissages, 0 sans jumeau. Il suffit toujours d'échanger deux chiffres dans 4 ou 6 cases |
| Borescoper, 7 cases, 3 chiffres | 24 remplissages, 0 sans jumeau |
| Borescoper, 8 cases, 4 chiffres | 384 remplissages, 0 sans jumeau |
| Matrice moins une case | 192 sans jumeau sur 864 : le moteur vérifie CHAQUE remplissage permis, à chaque fois |
| Qiu | 12 096 paires de rangées, 96 768 cas, 0 sans seconde solution. Le test suit le texte de l'explication : échanger, puis réparer depuis l'un ou l'autre doublon |

- Toutes les formes du moteur sont couvertes : le test les regroupe selon les zones que leurs cases partagent.
- Presque-motifs refusés : cinq chiffres, sept cases avec quatre chiffres, bras de travers ou d'une case, deux bandes, deux colonnes d'un bloc, deux chaînes pour Qiu (24 192 blocages sur 48 384).
- **Type 4 de la matrice moins une case** : le document le laissait de côté. Il est juste sans vérification de plus, car il suppose seulement que la solution ne remplit pas le motif avec ces quatre chiffres.
- **Qiu, trois cases vides dans le carré** : couvert par la même preuve, le carré n'a pas besoin d'être entièrement vide.
- Toutes les cases des motifs sont vides : `givens` n'est jamais lu.

## Limites choisies

- **Matrice moins une case : quatre remplissages permis au plus**, tous montrés au joueur. Au-delà le motif peut être juste, mais l'explication ne le montrerait pas en entier.
- Un motif qui contient un rectangle, une boucle, un rectangle étendu ou un BUG Lite est refusé : il garde ce nom (`alreadyNamed`).
- **Non codés** : Dual Qiu, Locked Qiu, « External », règle 3.4 (deux lignes et deux colonnes), matrice moins deux cases, forçage par les gardiens (lot G0). Aucune preuve écrite ici.
- Qiu avec les seuls chiffres de départ comme cases fixes : essayé sur les 33 grilles sources, aucune grille de plus.

## Ce que les autres techniques d'unicité trouvent déjà

Chaque autre technique d'unicité, répétée seule sur le même état, donne-t-elle les mêmes retraits ? Sur 439 grilles :

| | Coups | Qu'aucune autre ne donne |
|---|---|---|
| `uniqueMatrix` | 23 | 23 |
| `rotatingPattern` | 196 | 182 |
| `borescoper` | 831 | 796 |
| `qiuPattern` | 915 | 814 |

## Mesures (release, charge 8 à 21)

| | `uniqueMatrix` | `rotatingPattern` | `borescoper` | `qiuPattern` |
|---|---|---|---|---|
| Sorties, 34 276 états, code final | 4 | 80 | 938 | 310 |
| Conclusions fausses | **0** | **0** | **0** | **0** |
| Temps moyen, 5 000 grilles au hasard | 0,01 ms | 0,09 ms | 0,66 ms | 0,03 ms |
| Pire temps | 5,8 ms | 5,7 ms | 26,0 ms | 4,5 ms |
| Utilisée, 1 000 grilles au hasard (`g10k.txt`) | 0 | 1 | 0 | 0 |
| Utilisée, 15 000 grilles au hasard | 1 | 3 | 23 | 1 |
| Présente, 15 000 grilles au hasard | 5 | 66 | 617 | 244 |

- États : 1 000 grilles de `g10k.txt`, 5 000 de `rnd.txt`, 60 extrêmes. Les lignes sur 15 000 grilles viennent d'une version précédente, avant l'ajout de la condition « un exemple existe » à Qiu (`rnd.txt` : 90 grilles, puis 76).
- Test de sûreté livré : 3 168 états de plus, dont 620 extrêmes ; sorties 57, 41, 102, 62 ; 0 faux ; 277 images vérifiées.
- Sur une grille presque vide (état de test), une recherche peut prendre une trentaine de millisecondes.

## Générateur

**Les voisines d'une graine ont toutes sa solution** : le tirage déplace des indices sans changer la grille pleine. Ce sont d'autres énoncés, pas d'autres grilles. Il faut donc compter les solutions différentes.

| | Voisines où elle sert, 110 s | Solutions différentes où elle sert | Statut |
|---|---|---|---|
| `uniqueMatrix` | 1 467 en 150 s, d'une seule graine | **5** | `VARIANTES` |
| `rotatingPattern` | 397 | 4 | `VARIANTES` |
| `qiuPattern` | 1 040 | 7 | `VARIANTES` |
| `borescoper` | 612 | 28, dont 23 trouvées au hasard sur 15 000 grilles | `NOUVELLES` |

- **`uniqueMatrix` : cinq grilles réellement différentes, pas 1 467.** Une vient du hasard (15 000 grilles). Quatre, toutes `necessaire`, viennent d'une construction : une solution au hasard où une matrice n'a que cinq chiffres dont un seul une fois, ses neuf cases laissées vides, puis les indices retirés un à un. Rendement : 4 grilles en 820 s de calcul (56 680 grilles essayées). On peut donc en fabriquer d'autres, environ une toutes les trois minutes ; à préparer d'avance, pas dans l'app.
- Transformations de graines (`GridTransform`) : la technique y sert encore dans 140 sur 140 (matrice), 112 sur 120 (moins une case), 280 sur 280 (Borescoper), 180 sur 180 (Qiu).
- Une construction du même genre pour `rotatingPattern` et `qiuPattern` n'a pas été essayée.
- Graines livrées : 14, 14, 14 et 9. Les lignes « voisine » ont la solution d'une autre graine du fichier.

## Corpus

- **Aucune résolution existante ne change** (94 grilles). Les empreintes « techniques isolées » changent dans 5 grilles.
- Grilles à ajouter (`corpus-ajout.txt`, fait par le script) : une par technique, la première de chaque fichier de graines. Avec elles, chaque technique sort dans le corpus.

## Exemples publiés

- Forum enjoysudoku (Qiu) : « r7c2=8 » retrouvé, 3 et 5 retirés de L7C2.
- Sudoku Studio (matrice moins une case) : « r8c5 <> 15 » retrouvé, mêmes huit cases.
- 42 états publiés (22 sous le nom Qiu, 20 sous le nom Rotating) : sur l'ensemble, Qiu sort 20 fois, la matrice moins une case 7 fois, Borescoper 3 fois. Pourquoi les autres ne sortent pas n'a pas été regardé un par un ; la limite de quatre remplissages et les variantes non codées en écartent. La source ne donne pas les éliminations.
- Matrice unique et Borescoper : aucun exemple publié en texte ; seulement l'énumération et nos grilles.

## Fautes volontaires

25 essayées, plus un témoin sans faute.

- **20 détectées par un test**, dont 2 seulement après avoir complété les tests (exemple de Qiu, image d'un échange).
- **1 arrête les tests par un plantage** (Qiu avec zéro case remplie), pas par une vérification. La cause exacte n'a pas été relevée.
- **4 sans effet**, car une autre condition écarte déjà le cas : cases remplies admises (elles n'ont plus de candidat, deux fautes), type 1 à deux cases, paire de Qiu dans la même bande.

Une retouche de phrase de Qiu (une seule case remplie) est postérieure à ces essais ; les tests ont été relancés après elle.

## Portage Kotlin

- Ordre des formes : matrices (droites puis couchées), Borescoper à 7 cases puis à 8 ; les quatre dernières cases d'une forme de Borescoper sont les bras.
- `tripleMasks`, `quadMasks` : masques dans l'ordre croissant. Types essayés dans l'ordre 1, 2, 4, 3, toutes formes confondues.
- `twin` : à coût égal, le premier trouvé. `seen` est un `Set` jamais parcouru.

## Non vérifié

- L'app iOS n'a pas été compilée avec ces cas, et les images n'ont pas été vues à l'écran.
- La preuve à la main de la matrice (source chinoise) n'a pas été relue : la preuve livrée est l'énumération.

## Rejouer

```sh
swift test -c release -Xswiftc -enable-testing --filter 'MortelsTests|CoachTests'
```

Outils non livrés, dans `coach-lots/Mortels/` : `scripts/enumere.py`, `scripts/qiu.py` (énumérations indépendantes), `scripts/fautes.py`, banc `rbench` (`mesure`, `voisins`, `variantes`, `construit`, `couvre`), `final.sh`.

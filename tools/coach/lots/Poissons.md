# Lot Poissons (L13) : note de passation

> **Après intégration (31/12/2026).** `mutantJellyfish` ne sort pas dans une résolution (`only ?? .frankenJellyfish`) : fiche et
> exercices seulement, comme `krakenJellyfish`. Le générateur ne peut donc garantir que sa présence à un état donné.

**Statut : fini côté moteur.** 31/12/2026. Chapitres 0.5, F1, F2. Reste au superviseur : fichiers partagés, corpus, traductions, Kotlin.

| Valeur brute | Nom proposé | Ce que le joueur voit | Place | Niveau |
|---|---|---|---|---|
| `frankenJellyfish` | Jellyfish Franken | quatre zones de départ d'un sens, blocs compris, quatre zones d'arrivée de l'autre | après `mutantFish`, avant `digitTemplates` | légende |
| `mutantJellyfish` | Jellyfish mutant | lignes et colonnes mêlées du même côté | même étape, si aucun Franken | légende |
| `krakenJellyfish` | Jellyfish Kraken | quatre lignes, quatre colonnes, une chaîne par place de nageoire | jamais dans une résolution, sur demande seulement | légende |

Pas de valeur brute pour une nageoire, une nageoire interne ou un retrait cannibale : c'est le même motif et le même compte. Aucune des trois ne dépend de `uniqueness`.

## Intégrer

Écrit sur 5506da3. Essayé sur une copie neuve de **c549a92** (HEAD à 21 h 47) : suite entière verte en release, 173 tests.

1. `python3 tools/coach/lots/Poissons/integre.py .` depuis la racine. Il modifie `Tactic.swift`, `CoachSolver.swift`, `CoachChains.swift` et `DigitWitness.swift`, puis place les deux fichiers du lot. Il vérifie tous ses repères avant d'écrire.
2. `python3 tools/coach/fiches.py` : graines, fiches et exemples sont déjà déposés.
3. `CoachText.swift` :

```swift
        case .frankenJellyfish: L("Jellyfish Franken")
        case .mutantJellyfish: L("Jellyfish mutant")
        case .krakenJellyfish: L("Jellyfish Kraken")
```

4. Réenregistrer `coach-corpus.txt`. **Aucune grille à ajouter.** 4 résolutions sur 94 changent, au même nombre de coups ; 12 empreintes « techniques isolées » changent.

```
........1.....2.3...4.15.......346...47..8.1.6.31.78...78...1.63...8..744.67.138.
..5......67.5.....89....7....87..5......54.3.....3...2..96..8......1..4......2..1
.8765.4..63..4.7....2....6..7.3.5.8...87.45......8...7.5..3.8.......1..9.........
.6....4..5...47...9..3....1.1...8.9.....546..3.....18.2.........3..2..4.65.8..2.7
```

## Ce que l'existant couvrait

| | Tailles | Nageoires | Places par zone de départ | Bases qui se croisent, cannibale |
|---|---|---|---|---|
| `frankenFish` | 2 et 3 | 3 au plus | 2 à 6 | non |
| `mutantFish` | 2 et 3 | 2 au plus | 2 à 5 | non |
| `krakenFish` | 2 et 3, lignes contre colonnes | 1 à 3 | 2 à taille + 2 | non |

Ils ne changent pas. Il manquait la taille 4. La taille 3 à nageoire interne manque aussi, mais elle n'est le poisson le plus simple dans aucun des 125 coups de gabarits étudiés : d'autres techniques passent avant. Pas ajoutée.

## Ce qui est prouvé

Preuve complète en tête de `Poissons.swift`. b et c : nombre de zones de départ et d'arrivée qui contiennent une place.

1. **Lemme.** Une place où c > b et qui voit toutes les nageoires (b > c) est fausse.
2. **Nageoires internes.** Une case n'a que trois zones, donc b + c ≤ 3. Une place commune à deux zones de départ a donc c ≤ 1 : c'est **toujours** une nageoire.
3. **Cannibalisme : aucun apport.** Si la case visée est dans j zones de départ, enlever ces j zones et j de ses zones d'arrivée laisse un poisson plus petit qui la retire aussi. Le code ne cherche que b = 0.
4. **Ce que le code teste** équivaut au lemme : la case visée étant supposée vraie, m zones de départ dont les places restantes, toutes différentes, tiennent dans m − 1 zones d'arrivée.

La recherche part de la case visée, pas des zones. Une case que retire un poisson plus petit n'est pas annoncée.

**Bornes et pertes :**

- Seulement les places hors de tout gabarit : ne perd rien, car un poisson ne peut pas en retirer d'autre.
- Aucune borne sur les nageoires ni sur les places par zone : complet jusqu'à la taille 4.
- Taille 5 non cherchée : 5 coups de gabarits sur 125.
- `krakenJellyfish` : 3 nageoires au plus, 2 à 6 places par ligne, lignes contre colonnes. Perte non mesurée.

## Remplacement des gabarits

125 coups de `digitTemplates` relevés sur 5506da3 : 2 viennent de 4 000 grilles au hasard, les autres de grilles extrêmes (dont une série coupée à 10 minutes).

| Remplacé par | Coups |
|---|---|
| Jellyfish Franken | 104, dont 34 avec une place commune à deux zones de départ |
| Jellyfish mutant | 5 |
| Rien | 16, dont 5 qu'une taille 5 donnerait |

**Lisibilité, à trancher.** L'explication n'est **pas plus courte** : 9,2 temps en moyenne contre 8,8, et elle est plus courte 23 fois sur 109. Le gabarit avance d'une case imposée à la fois, ce qui est facile à suivre. Le poisson demande de garder huit zones en tête, mais il montre un motif. Un gabarit peut aussi placer un chiffre ; le poisson retire seulement.

- **Franken : je propose de l'afficher.**
- **Mutant : plus pénible à lire que les gabarits**, et 5 coups sur 125 seulement. Je propose de ne pas l'afficher dans une résolution, et de le garder pour la fiche et les exercices. Le code livré l'affiche. Pour l'enlever, dans l'étape de `CoachSolver.swift`, remplacer `b.complexJellyfish(only)` par `b.complexJellyfish(only ?? .frankenJellyfish)`. Essayé sur c549a92 : `CoachTests` et `PoissonsTests` verts, chaque technique reste présente dans le corpus, et 2 résolutions changent au lieu de 4 (les deux dernières de la liste ci-dessus retrouvent leur empreinte d'avant). Réenregistrer ensuite le corpus.

## Jellyfish Kraken : où le joueur le rencontre

**Seulement dans sa fiche et dans des exercices.** `nextStep` ne le cherche pas ; `step(using: .krakenJellyfish)` le cherche.

- Sur 63 coups de chaînes forcées, il n'est jamais le plus court : plus long 29 fois, absent 34 fois.
- Sur 82 états où le Coach n'a plus que la preuve par l'absurde ou les filets : absent 82 fois. Dans cette mesure, il n'ajoute donc aucune puissance.
- Ses explications vont de 6 à 28 temps. Celle de l'exemple en a 7.

**Ce que le générateur peut garantir :** la grille a une solution unique et, à un état précis où les singletons ne suffisent plus, le motif existe et retire un candidat juste. C'est l'usage `presente`.

**Ce qu'il ne peut pas garantir :** que la technique soit nécessaire, ni même que la résolution du Coach s'en serve (jamais, par construction). L'exercice doit donc donner l'état avec ses candidats et demander ce motif-là. Il ne faut pas donner la grille de départ en promettant que le joueur en aura besoin, ni en faire un critère de niveau.

## Mesures (release, charge 6 à 9)

Aucun retrait faux.

| Fichier | États sans singleton | Franken : sorties / grilles qui s'en servent | Mutant | Kraken : sorties |
|---|---|---|---|---|
| `g10k.txt`, 1 000 | 4 912 | 170 / **0** | 142 / **0** | 591 |
| `g10k.txt`, 4 000 | 20 912 | 743 / 1 | 674 / 0 | non mesuré |
| `rnd.txt`, 2 500 | 13 765 | 420 / 1 | 428 / 1 | 1 637 |
| `hard100.txt`, 100 | 4 923 | 347 / **38** | 136 / 3 | 104 sur les 40 dernières |

Les 1 000 grilles de `g10k` font partie des 4 000. Sur `hard100`, il reste 7 coups de gabarits.

| | Moyenne | Pire |
|---|---|---|
| Franken et mutant, une recherche pour les deux | 0,14 à 0,25 ms ; 1,0 ms sur les 12 grilles publiées | 18,8 ms |
| `krakenJellyfish` (1 579 états) | 9,8 ms | 67 ms |

Le Kraken dépasse donc les 50 ms visées au pire, sous les 150 ms permises. `krakenFish` prend 7,6 ms en moyenne sur les mêmes états : le graphe des chaînes fait l'essentiel du coût. Il ne ralentit pas une résolution.

## Tests

- **HoDoKu** : 46 états publiés (tous ceux des codes 0332, 0342, 0362, et un choix de plus petits). Les 80 retraits sont obtenus, jamais par un poisson plus grand que le publié ; 41 demandent la taille 4.
- **Lemme sans le moteur** : zones tirées au hasard, 4 645 retraits comparés au témoin, dont 882 avec nageoire interne et 432 cannibales. Le moteur trouve chaque fois un poisson au plus aussi grand, réduit comme prévu.
- **Relecture à part** de chaque zone, nageoire, phrase et image. 2 259 états sans singleton, dont 528 de grilles extrêmes.
- **Presque-motifs** : 42 motifs cassés par un candidat ajouté, dont 5 sur une place commune.
- Franken et mutant sont dans `DigitWitness.tactics`.

**Fautes volontaires : 17.** 15 refusées par une vérification, 1 par un plantage, 1 sans effet. Cette dernière admet une zone à la fois de départ et d'arrivée : l'enlever des deux côtés donne un poisson plus petit, toujours trouvé avant. Une faute (Kraken dont la nageoire est toute vue) a d'abord survécu : test ajouté, puis refusée. Les essais coupés par la durée ou la veille ont été refaits.

## Graines et générateur

14 graines par technique. Chaque mode a eu 95 s au plus.

| | Usage des graines | Variantes gardées | Voisines, nécessaires ou utilisées | Voisines, présentes seulement | Statut |
|---|---|---|---|---|---|
| `frankenJellyfish` | 7 nécessaires, 6 utilisées, 1 présente | 150 / 210, dont 135 servent | 12 | 13 158 | `NOUVELLES` en présence ; 12 en 95 s quand elle doit servir, seuil de 20 non atteint dans ce temps |
| `mutantJellyfish` | 2 nécessaires, 3 utilisées, 9 présentes | 165 / 210, dont 30 servent | 37 | 3 794 | `NOUVELLES` |
| `krakenJellyfish` | 14 présentes | 150 / 210, aucune ne sert | 0 | 3 794 | `NOUVELLES` en présence seulement |

La première graine de chaque fichier est celle de l'exemple.

## Écarté

- **Kraken de forme quelconque** (blocs, lignes et colonnes mêlées) : il donne un retrait dans 4 des 82 états de dernier recours, aux tailles 2 et 3. Il faut 4 ou 5 nageoires et autant de chaînes : illisible.
- **Kraken de type 2** (toutes les places d'une zone d'arrivée mènent à la même conclusion). Il est vrai : si la conclusion était fausse, ces places et la nageoire seraient fausses, et n chiffres devraient tenir dans n − 1 zones. Non codé, car il demande encore plus de chaînes.

## Portage Kotlin

- Aucun `Set` ni dictionnaire parcouru. Ordre : chiffre, case visée, zones d'arrivée en combinaisons croissantes, zones de départ croissantes, puis les zones de la case dans l'ordre de `Sudoku.unitsOfCell`.
- À égalité de `cost` (comparaison lexicographique), le premier trouvé gagne.
- `covers` garde en dernier la zone de la case visée : ne pas trier.

## Non vérifié

- App iOS non compilée avec ces cas, images non vues à l'écran, traductions et Android non faits.
- Temps jamais mesurés sur un Mac au repos.
- Le « Ultimate Fish Guide » n'a pas été lu.

## Rejouer

```sh
swift test -c release -Xswiftc -enable-testing --filter 'PoissonsTests|CoachTests'
```

Outils non livrés, dans `coach-lots/Poissons/` : `probe`, `fautes.py`, `graines.py`.

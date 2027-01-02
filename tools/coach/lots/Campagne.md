# Moteur de la campagne

**Statut : fini côté Swift.** 02/01/2027. Plan : `ios/docs/coach/campagne.md`. Restent : portage Kotlin, écrans, traductions des 17 titres de chapitre et des textes d'écran.

| Fichier | Rôle |
|---|---|
| `…/SudokuKit/Coach/Campaign.swift` | chapitres, techniques, effectifs ; `CoachSolver.nextStep(among:)` |
| `…/Coach/CampaignJudge.swift` | jugement d'un geste |
| `…/Coach/CampaignBank.swift` | lecture de `campaign.txt`, tirages, zone, trois aides |
| `…/Coach/CampaignProgress.swift` | progression : règles d'ouverture, fusion, sauvegarde |
| `…/Resources/campaign.txt` | ordre des exercices, tous les coups connus, mélanges, 180 grilles (106 Ko) |
| `tools/coach/campagne/` | l'outil qui la fabrique, jamais livré |
| `tools/campagne-corpus.txt` | corpus commun pour Kotlin ; format dans `CampaignCorpusTests.swift` |

## Pour les écrans

```swift
let bank = CampaignBank.shared                       // hors de l'écran
let e = bank.exercise(.xWing, role: .guided, progress: p, seed: s)   // ou bank.mixed(chapitre, …), bank.grid(chapitre, …)
p.begin(e)                                           // dès l'affichage
let j = e.judge(values: chiffres, candidates: candidats)   // `candidates` : nil au chapitre 1
j.verdict                                            // nothing, asked, other, incomplete, unrelated, wrong
e.help(.zone) ; e.help(.pattern) ; e.help(.explanation)
p.finish(e, aided: false)                            // rend true si l'exercice compte
p.isOpen(c) ; p.isFinished(c) ; p.stage(t) ; p.merged(with: autre)
```

- `unrelated` se dit « Juste, mais ce n'est pas le coup demandé », jamais « faux ». Seul `wrong` est une erreur.
- `incomplete` : dire qu'il en reste, sans montrer lesquels.
- Exercice mélangé (`isNamed` faux) : ne pas écrire le nom. `other` donne celui de la technique utilisée (`move.tactic`).
- Aide sur une grille entière : `grid.nextStep(_:)`, qui ne montre que des techniques déjà vues. `CoachSolver.nextStep` pourrait en montrer d'autres.
- Une deuxième aide sur un singleton n'a pas de phrase (celles du Coach donnent la case) : elle donne une image et le chiffre à chercher.

## Jugement

Ordre : contraire à la solution ; un coup connu est entier ; un coup connu est commencé ; sinon « juste, mais pas le coup demandé ».

- « Faux » se lit sur la solution, jamais sur la liste des coups. Une liste incomplète ne peut donc pas produire un « faux ».
- Poser un chiffre, c'est retirer les autres candidats de sa case : les deux gestes sont jugés pareil. Ce chiffre effacé des cases vues est une conséquence, ni un retrait en plus, ni un coup commencé.
- Le coup entier plus d'autres retraits justes : accepté. `extra` les donne.
- Mélanges : toute technique des chapitres 1 à n est acceptée. Le coup demandé étant le plus simple pour le Coach, les autres ne sont jamais plus simples dans son ordre, et elles sont déjà apprises.

### D'où viennent les coups connus

Le Coach s'arrête au premier coup. `tools/coach/campagne` en cherche d'autres à l'avance :

- **Énumération par définition** : 60 techniques, dont les 40 du parcours. Tous les motifs, toutes les paires de bouts de chaînes.
- **Sondage** : les 64 autres. Le Coach est interrogé sur 300 présentations de chaque état.

Le sondage seul ne suffisait pas : en 600 présentations, il voit 53 des 874 coups XY-Chain et 77 des 486 AIC. L'énumération, elle, n'a manqué aucun coup vu par sondage (tableau plus bas).

On garde les plus petits coups et ceux qui apportent un candidat de plus : un grand coup contient toujours un coup gardé entier.

### Ce qui n'est pas garanti

- « Tous » veut dire : au sens de la définition du Coach. Un ensemble presque verrouillé de plus de cinq cases, par exemple, n'est pas cherché. Le joueur lit alors « juste, mais pas le coup demandé ».
- Entre deux bouts, seule la chaîne la plus courte est lue. Les retraits d'une boucle plus longue entre les mêmes bouts peuvent manquer, mais chacun d'eux devrait aussi venir d'une chaîne simple (raisonné, pas mesuré).
- Énumération et Coach partagent le graphe des chaînes et le comptage des anneaux : une erreur là serait commune aux deux. Le reste est écrit à part.
- Techniques sondées : sur d'autres présentations, 2 coups du Coach étaient inconnus (`threeDigitPattern`, `forcingNet`).
- On juge ce qui est retiré, pas le raisonnement. Un joueur qui devine juste est accepté.

## Données

- Leçons : 20 exercices par technique du parcours, 30 en Maître (`forcingNet` 17). Mélanges : 10 par technique, jamais dans les leçons. Ordre : à un seul coup d'abord, puis par cases vides. En Maître, ceux où la technique sert vraiment passent avant les `present`.
- Chapitre 1 : 25 exercices de `practice-bank.txt` supposaient des candidats déjà retirés (`nakedSingle` 20, `hiddenSingleLine` 4, `hiddenSingleBox` 1). Ils sont écartés et remplacés par 25 états neufs, dans la section `@etats`. `practice-bank.txt` n'est pas modifié.
- Grilles : 20 par chapitre, tirées au hasard par l'outil (417 837 tirages), départs symétriques. Résolues avec les techniques des chapitres 1 à n, bloquées avec celles des chapitres 1 à n − 1, sous 20 présentations à la fabrication. L'app ne refait pas ce calcul au tirage.
- « Nécessaire » veut dire : le Coach se bloque sans elle. Un joueur peut passer autrement, avec une technique Maître par exemple.

## Refaire

Après un changement du Coach ou de `practice-bank.txt` : lancer `CampaignTests`. S'ils échouent, refaire :

```sh
cd tools/coach/campagne && swift build -c release -Xswiftc -enable-testing
.build/release/campagne etats    <pool> 60
.build/release/campagne sonder   <pool> 560     # à relancer jusqu'à « il en reste 0 » ; environ 17 minutes
.build/release/campagne grilles  <pool> 460
.build/release/campagne banque   <pool> ../../../ios/Packages/SudokuKit/Sources/SudokuKit/Resources/campaign.txt
.build/release/campagne recouper 600            # contrôle, 3 minutes
.build/release/campagne tableau
```

Effacer `sondes.txt` et `grilles.txt` du pool après un changement du moteur : leurs lignes ne sont pas revérifiées par l'outil. L'identifiant d'un exercice vient de son état : refaire le fichier garde la progression des joueurs, sauf pour les exercices retirés.

## Portage Kotlin

- `PracticeBank.draw` est découpé (`present`), sans changement : `exercices-corpus.txt` est identique.
- `campaign.txt` est déjà dans le dossier de ressources lu par `:sudokukit`.
- Le corpus donne les entrées : rien à porter du tirage des gestes au hasard. JSON : clés et listes triées, sans espace.
- Tri stable dans `mixed` : à égalité, l'ordre du mélange reste.

## Exercices à plusieurs coups

Mesure sur `practice-bank.txt`, 600 présentations par exercice. « Vraiment autres » : ni une partie du coup du Coach, ni lui avec des retraits en plus.

| Technique | Exercices | À plusieurs coups | dont vraiment autres | Coups | Vus par sondage | Manqués par l'énumération | Vus une seule fois | Dernier coup nouveau à |
|---|---|---|---|---|---|---|---|---|
| `fullHouse` | 30 | 15 | 15 | 47 | 41 | 0 | 0 | 8 |
| `hiddenSingleBox` | 30 | 22 | 22 | 111 | 111 | 0 | 0 | 48 |
| `hiddenSingleLine` | 30 | 15 | 15 | 52 | 52 | 0 | 0 | 16 |
| `nakedSingle` | 30 | 6 | 6 | 36 | 36 | 0 | 0 | 9 |
| `pointing` | 30 | 13 | 13 | 53 | 53 | 0 | 0 | 16 |
| `claiming` | 30 | 2 | 2 | 32 | 32 | 0 | 0 | 5 |
| `nakedPair` | 30 | 1 | 1 | 32 | 31 | 0 | 0 | 3 |
| `hiddenPair` | 30 | 1 | 1 | 31 | 31 | 0 | 0 | 2 |
| `lockedPair` | 30 | 2 | 1 | 32 | 32 | 0 | 0 | 2 |
| `nakedTriple` | 30 | 3 | 3 | 33 | 31 | 0 | 0 | 8 |
| `hiddenTriple` | 30 | 0 | 0 | 30 | 30 | 0 | 0 | 1 |
| `lockedTriple` | 30 | 0 | 0 | 30 | 30 | 0 | 0 | 1 |
| `almostLockedPair` | 30 | 1 | 1 | 31 | 31 | 0 | 0 | 3 |
| `almostLockedTriple` | 30 | 0 | 0 | 30 | 30 | 0 | 0 | 1 |
| `xWing` | 30 | 3 | 3 | 34 | 34 | 0 | 0 | 5 |
| `skyscraper` | 30 | 22 | 22 | 69 | 69 | 0 | 0 | 14 |
| `twoStringKite` | 30 | 6 | 6 | 36 | 36 | 0 | 0 | 3 |
| `crane` | 30 | 2 | 2 | 32 | 32 | 0 | 0 | 4 |
| `emptyRectangle` | 30 | 7 | 7 | 37 | 37 | 0 | 0 | 5 |
| `xyWing` | 30 | 14 | 14 | 52 | 52 | 0 | 0 | 11 |
| `wWing` | 30 | 8 | 8 | 41 | 41 | 0 | 0 | 14 |
| `xyzWing` | 30 | 4 | 4 | 34 | 34 | 0 | 0 | 4 |
| `xyzRing` | 30 | 3 | 1 | 34 | 32 | 0 | 0 | 5 |
| `uniqueRectangle1` | 30 | 0 | 0 | 30 | 30 | 0 | 0 | 1 |
| `uniqueRectangle4` | 30 | 1 | 1 | 31 | 31 | 0 | 0 | 2 |
| `hiddenRectangle` | 30 | 0 | 0 | 30 | 30 | 0 | 0 | 1 |
| `bugPlusOne` | 30 | 0 | 0 | 30 | 30 | 0 | 0 | 1 |
| `swordfish` | 30 | 1 | 1 | 31 | 31 | 0 | 0 | 2 |
| `finnedXWing` | 30 | 0 | 0 | 30 | 30 | 0 | 0 | 1 |
| `finnedSwordfish` | 30 | 7 | 6 | 37 | 37 | 0 | 0 | 3 |
| `simpleColoring` | 30 | 6 | 6 | 37 | 34 | 0 | 0 | 4 |
| `wxyzWing` | 30 | 15 | 12 | 63 | 38 | 0 | 0 | 7 |
| `alsXZ` | 30 | 23 | 21 | 156 | 39 | 0 | 0 | 7 |
| `alsXYWing` | 30 | 19 | 18 | 90 | 57 | 0 | 0 | 15 |
| `fatRing` | 30 | 10 | 8 | 43 | 32 | 0 | 0 | 6 |
| `xChain` | 30 | 12 | 6 | 67 | 39 | 0 | 0 | 16 |
| `xyChain` | 30 | 24 | 22 | 874 | 53 | 0 | 0 | 36 |
| `medusa` | 30 | 5 | 5 | 35 | 32 | 0 | 0 | 3 |
| `aic` | 30 | 24 | 22 | 486 | 77 | 0 | 0 | 26 |
| `groupedAIC` | 30 | 22 | 22 | 303 | 49 | 0 | 0 | 18 |
| `nakedQuad` | 30 | 0 | 0 | 30 | 30 | 0 | 0 | 1 |
| `hiddenQuad` | 30 | 0 | 0 | 30 | 30 | 0 | 0 | 1 |
| `mWing` | 30 | 5 | 2 | 35 | 35 | 0 | 0 | 4 |
| `sWing` | 30 | 2 | 2 | 32 | 32 | 0 | 0 | 5 |
| `hWing` | 30 | 2 | 2 | 32 | 31 | 0 | 0 | 2 |
| `lWing` | 30 | 3 | 3 | 34 | 33 | 0 | 0 | 3 |
| `groupedXChain` | 30 | 8 | 5 | 62 | 32 | 0 | 0 | 3 |
| `sashimiXWing` | 30 | 0 | 0 | 30 | 30 | 0 | 0 | 1 |
| `sashimiSwordfish` | 30 | 5 | 5 | 35 | 35 | 0 | 0 | 5 |
| `jellyfish` | 30 | 0 | 0 | 30 | 30 | 0 | 0 | 1 |
| `finnedJellyfish` | 30 | 1 | 1 | 31 | 31 | 0 | 0 | 8 |
| `sashimiJellyfish` | 30 | 1 | 1 | 31 | 31 | 0 | 0 | 2 |
| `uniqueRectangle2` | 30 | 1 | 1 | 31 | 31 | 0 | 0 | 2 |
| `uniqueRectangle3` | 30 | 1 | 1 | 32 | 31 | 0 | 0 | 2 |
| `uniqueRectangle5` | 30 | 0 | 0 | 30 | 30 | 0 | 0 | 1 |
| `uniqueRectangle6` | 30 | 2 | 2 | 32 | 32 | 0 | 0 | 4 |
| `rectangleAIC` | 30 | 18 | 15 | 194 | 43 | 0 | 0 | 18 |
| `alsWWing` | 30 | 5 | 3 | 35 | 32 | 0 | 0 | 2 |
| `alsChain` | 30 | 18 | 18 | 119 | 46 | 0 | 0 | 18 |
| `alsAIC` | 30 | 16 | 16 | 127 | 40 | 0 | 0 | 15 |

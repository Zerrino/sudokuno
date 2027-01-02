# Campagne : apprendre les techniques une par une

**Statut : plan validé par l'utilisateur (02/01/2027). Moteur iOS et Android faits (`tools/coach/lots/Campagne.md`), écrans iPhone et iPad faits ; écrans Android à faire.** Un parcours principal d'environ 40 techniques, le reste en chapitres « Maître » facultatifs.

## Parcours principal : 9 chapitres, 40 techniques

| Chapitre | Techniques, dans l'ordre |
|---|---|
| 1. Premiers pas | `fullHouse`, `hiddenSingleBox`, `hiddenSingleLine`, `nakedSingle` |
| 2. Les premières notes | `pointing`, `claiming`, `nakedPair`, `hiddenPair`, `lockedPair` |
| 3. Les groupes | `nakedTriple`, `hiddenTriple`, `lockedTriple`, `almostLockedPair`, `almostLockedTriple` |
| 4. Suivre un seul chiffre | `xWing`, `skyscraper`, `twoStringKite`, `crane`, `emptyRectangle` |
| 5. Les ailes | `xyWing`, `wWing`, `xyzWing`, `xyzRing` |
| 6. Une seule solution | `uniqueRectangle1`, `uniqueRectangle4`, `hiddenRectangle`, `bugPlusOne` |
| 7. Poissons et couleurs | `swordfish`, `finnedXWing`, `finnedSwordfish`, `simpleColoring` |
| 8. Les ensembles | `wxyzWing`, `alsXZ`, `alsXYWing`, `fatRing` |
| 9. Les chaînes | `xChain`, `xyChain`, `medusa`, `aic`, `groupedAIC` |

Mesure : sur 5 000 grilles au hasard, ces 40 techniques font 91 % des coups du Coach autres que les placements simples. `alignedPair` sort souvent (1 358 coups) mais se fait mal à la main : elle va en Maître.

Toutes ont 30 exercices `NOUVELLES`, et aucune n'a d'exercice d'usage `present` : la technique y est toujours le coup le plus simple disponible.

## Chapitres Maître : 8 chapitres, 84 techniques, facultatifs

| Chapitre | Nombre | Techniques |
|---|---|---|
| Autres ailes et groupes | 9 | `nakedQuad`, `hiddenQuad`, `chuteRemotePair`, `erip`, `remotePair`, `mWing`, `sWing`, `hWing`, `lWing` |
| Autres motifs à un chiffre | 3 | `brokenWing`, `groupedXChain`, `digitTemplates` |
| Autres poissons | 11 | sashimi, Jellyfish, Franken, mutants, Kraken |
| Unicité avancée | 23 | autres rectangles, boucles, BUG, motifs mortels, `rectangleAIC`, `deadlyPatternChain` |
| Symétries et indices | 3 | `clueCover`, `gurthSymmetry`, `antiGurth` |
| Autres ensembles | 10 | `sueDeCoq`, `disjointSubset`, `subsetCount`, `alignedPair`, `alignedTriple`, `alsWWing`, `alsChain`, `alsAIC`, `blossomLoop`, `deathBlossom` |
| Grilles extrêmes | 18 | feux d'artifice, oddagone, tridagone, motifs impossibles, Exocets, SK-Loop, `multiSector`, `braidAnalysis`, `setEquivalence` |
| Dernier recours | 7 | chaînes et filets forcés |

## Une technique, pas à pas

1. **La leçon** : la fiche existante (idée, exemple à dérouler, comment la repérer, le piège).
2. **2 exercices guidés** : la zone à regarder est montrée.
3. **3 exercices seul** : la technique est nommée, rien n'est montré.

Un exercice est une vraie grille au moment où la technique sert. Le joueur fait le coup : poser le chiffre ou retirer les candidats. Aide en trois temps : où regarder, le motif, l'explication complète. Après une aide, l'exercice est à refaire sur une autre grille pour valider la technique.

## Fin de chapitre

- **5 exercices mélangés, sans le nom de la technique** : savoir laquelle chercher est la vraie difficulté. Usages `necessary` et `used` seulement.
- **Une grille entière** à finir, où une technique du chapitre est nécessaire (usage `necessary`, jouée depuis ses chiffres donnés).

Total du parcours principal : 200 exercices, 45 mélangés, 9 grilles. Maître : 3 exercices seul par technique, pas de mélange ni de grille finale.

## Ouvrir la suite (décidé)

- Un chapitre s'ouvre quand le précédent est fini, ou en réussissant directement ses 5 exercices mélangés (« Je connais déjà »).
- Maître et toutes les fiches : ouverts dès le départ.
- « Je connais déjà » ouvre un chapitre à la fois. Les 5 mélangés suffisent à ouvrir la suite ; leçons et grille finale restent nécessaires pour finir le chapitre.
- Une aide annule un exercice, pas la grille entière.
- Dit clairement à l'écran et dans les notes de vérification (règle 5.6).

## Ce qui ne change pas

Aucun effet sur le score, les classements, la série, les statistiques par niveau. Progression enregistrée dans un champ facultatif de l'état.

## Points durs

- **Autre coup juste.** Un exercice peut contenir un deuxième motif de la même technique. Il faut l'accepter. Le moteur n'en rend qu'un : prévoir une recherche de tous les coups, ou écarter de la campagne les exercices ambigus. Un coup juste mais d'une autre technique reçoit « Juste, mais ce n'est pas le coup demandé ».
- **Notes affichées.** Chapitre 1 sans notes ; ensuite, candidats déjà remplis.
- **Ordre des chapitres et exercices mélangés.** Un mélange ne doit demander que des techniques déjà vues : le vérifier par calcul pour chaque exercice, chapitre par chapitre.
- Textes nouveaux à traduire en 4 langues.

## Ordre de travail

1. Moteur : chapitres, choix des exercices, jugement du coup, tests (Swift, puis Kotlin avec corpus commun).
2. iPhone : écrans, captures, avis de l'utilisateur.
3. Android : mêmes écrans.

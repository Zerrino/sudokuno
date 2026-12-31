# Coach : contrat d'ajout d'une technique

Version 2, 31/12/2026. Chaque technique est un lot autonome, confié à un agent, puis réutilisé tel quel par
l'explication, les indices, les fiches, le générateur, les niveaux et la campagne. Lire aussi « Moteur du Coach » dans
`ios/CLAUDE.md`.

## Ce qu'un lot livre

Pour une technique `xxx` (sa valeur brute dans `Tactic`), dans un lot `Lot` :

| Fichier | Contenu |
|---|---|
| `ios/Packages/SudokuKit/Sources/SudokuKit/Coach/Patterns/Lot.swift` | la recherche, avec sa preuve en commentaire |
| `ios/Packages/SudokuKit/Tests/SudokuKitTests/Patterns/LotTests.swift` | ses tests |
| `tools/coach/grilles/xxx.txt` | ses grilles graines, une par ligne : `grille;usage;source` |
| `tools/coach/fiches/xxx.json` | sa fiche en français |
| `tools/coach/lots/Lot.md` | la note de passation |

Un lot n'écrit QUE ces fichiers dans le dépôt. Il travaille dans une copie du paquet (`rsync`, sans `.build`), où il ajoute
lui-même ses cas à `Tactic`, ses étapes à `CoachBoard.stages` et tout ce qu'il faut pour compiler. Sa note donne, prêtes à
recopier, les lignes exactes pour les fichiers partagés : `Tactic.swift` (cas, famille, niveau), `CoachSolver.swift`
(étape et place), `CoachText.swift` (nom affiché). Le superviseur seul les reporte dans le dépôt, relit, réenregistre
`coach-corpus.txt`, lance les traductions et le portage Kotlin.

Une technique qui repose sur un motif impossible sauf « gardiens » utilise `guardianResult` (`Coach/Guardians.swift`), déjà
démontré et testé. Elle ne réécrit pas ces règles.

## Recherche

```swift
extension CoachBoard {
    /// Définition. Preuve. Source (URL).
    func xxx(_ only: Tactic?) -> CoachStep?
}
```

- Résultat : le premier motif UTILE (au moins un candidat retiré ou un chiffre placé), sinon `nil`. `only` limite la
  recherche à une variante du lot.
- Déterministe : jamais d'ordre venant d'un `Set` ou d'un `Dictionary`. Le même code sera porté en Kotlin.
- Ne lit que `CoachBoard`. Jamais la solution. L'unicité seulement derrière `guard uniqueness`.
- La preuve couvre CHAQUE conclusion. Une conclusion publiée mais non démontrée n'est pas codée : elle va dans la note.
- Quand le motif existe déjà sous un autre nom dans le moteur, le lot ne recode rien : il dit comment le reconnaître.
- Coût visé : moins de 50 ms par recherche en release sur Mac au repos, 150 ms au plus. Au-delà, le dire dans la note.
- Phrases : `Say("…", args)` écrit en littéral, français, tutoiement, sans mot non défini. « Au moins une » n'est pas
  « exactement une ».

## Tests obligatoires

1. L'exemple publié qui a fait connaître la technique est trouvé, avec les éliminations annoncées.
2. Sur au moins 2 000 états, dont 500 de grilles extrêmes : zéro élimination contraire à la solution. Le vérificateur est
   écrit à part, sans les aides du moteur. Dire combien de fois la technique est sortie : 0 sortie = non testé.
3. Un presque-motif, avec une condition en moins, n'est PAS trouvé. Un test par condition de la définition.
4. Une erreur volontaire dans le code fait échouer les tests.

## Grilles graines et générateur

Usage d'une grille, du plus fort au plus faible :

- `necessaire` : avec toutes les techniques plus simples, le Coach se bloque ; celle-ci le débloque.
- `utilisee` : la résolution normale du Coach s'en sert.
- `presente` : elle donne un résultat à un moment où les singletons ne suffisent plus.

Le générateur par technique (`TechniqueGenerator`, écrit par le superviseur, commun à tous les lots) marche en deux temps :

1. **Variantes, toujours possibles** : une graine, puis `GridTransform`. La logique est la même, la grille paraît
   différente. L'ordre de recherche peut changer après la transformation : chaque grille est donc RE-VÉRIFIÉE avant d'être
   donnée, et refusée si la technique n'y sert plus.
2. **Grilles vraiment nouvelles** : tirage au hasard pour les techniques fréquentes ; pour les rares, recherche autour des
   graines (retirer un ou deux indices, en ajouter autant, garder si la solution est unique et la technique présente).

Un lot cherche au moins 5 graines qui ne sont pas des variantes l'une de l'autre, et mesure les deux modes. Statut à écrire
dans la note :

- `NOUVELLES` : au moins 20 grilles nouvelles en 10 minutes de calcul.
- `VARIANTES` : seulement des transformations de graines connues. Donner leur nombre.
- `IMPOSSIBLE` : aucune grille trouvée. Dire ce qui a été essayé, et combien de temps.

## Note de passation (`tools/coach/lots/Lot.md`)

Statut (fini, partiel, abandonné) ; techniques et valeurs brutes ; conditions exactes ; ce qui est prouvé et ce qui ne l'est
pas ; sorties sur N états ; temps le plus long ; statut du générateur et nombre de graines ; place conseillée dans `stages` ;
ce qu'il faut savoir pour le portage Kotlin ; commandes exactes pour tout rejouer.

## Règles pour les agents

- Compiler dans une COPIE du paquet, dans son propre dossier de brouillon : un autre lot peut être à moitié écrit.
- Un seul gros calcul à la fois, deux processus au plus. La machine a 8 cœurs et d'autres agents tournent.
- Pas de git en écriture, pas de sous-agent, pas de secret, pas de modification hors des fichiers du lot.
- Ne rien affirmer qui n'a pas été exécuté.

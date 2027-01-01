package com.alexafer.sudokuno.kit.coach

/*
 * Lot Gardiens, traduction de Coach/Patterns/Gardiens.swift. À PORTER : tant qu'une recherche rend `null`, le Coach saute cette
 * technique. Les fonctions ci-dessous sont appelées par les fichiers communs : garder leur signature.
 * Dépend des lots Exocets (`exocetsInBand`, `reading`, `exocetHits`, `exocetStep`), Boucles (`mateBeats`) et de
 * `extendedShapes` (Rectangles.kt, déjà porté) : à porter en dernier.
 */

/** Les chaînes qui partent des gardiens d'un motif. */
internal val guardianChains = listOf(Tactic.DEADLY_PATTERN_CHAIN, Tactic.IMPOSSIBLE_PATTERN_CHAIN, Tactic.ALMOST_EXOCET)

/** Nombre de temps au-delà duquel une telle explication n'est plus rendue. */
internal const val LONGEST_GUARDIAN = 16

/** La chaîne la plus courte de cette sorte, en moins de `below` temps. */
internal fun CoachBoard.guardianChain(only: Tactic?, t: ForcingTrees, below: Int = Int.MAX_VALUE): CoachStep? = null

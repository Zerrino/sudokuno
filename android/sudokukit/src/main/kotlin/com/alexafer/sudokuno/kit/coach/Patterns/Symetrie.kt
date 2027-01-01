package com.alexafer.sudokuno.kit.coach

/*
 * Lot Symetrie, traduction de Coach/Patterns/Symetrie.swift. À PORTER : tant qu'une recherche rend `null`, le Coach saute cette
 * technique. Les fonctions ci-dessous sont appelées par les fichiers communs : garder leur signature.
 */

/** Symétrie de Gurth. */
internal fun CoachBoard.gurthSymmetry(): CoachStep? = null

/** Symétrie impossible. */
internal fun CoachBoard.antiGurth(): CoachStep? = null

/** BUG inversé. */
internal fun CoachBoard.reverseBug(): CoachStep? = null

/** BUG inversé léger. */
internal fun CoachBoard.reverseBugLite(): CoachStep? = null

/** Deux indices dans une bande. */
internal fun CoachBoard.clueCover(): CoachStep? = null

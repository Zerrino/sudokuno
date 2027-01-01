package com.alexafer.sudokuno.kit.coach

/*
 * Lot Global, traduction de Coach/Patterns/Global.swift. À PORTER : tant qu'une recherche rend `null`, le Coach saute cette
 * technique. Les fonctions ci-dessous sont appelées par les fichiers communs : garder leur signature.
 */

/** Analyse des tresses. */
internal fun CoachBoard.braidAnalysis(): CoachStep? = null

/** Exclusion par trois. */
internal fun CoachBoard.alignedTriple(): CoachStep? = null

/** Égalité d'ensembles. Ne sort que sur demande. */
internal fun CoachBoard.setEquivalence(): CoachStep? = null

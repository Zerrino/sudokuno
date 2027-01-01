package com.alexafer.sudokuno.kit.coach

/*
 * Lot Comptage, traduction de Coach/Patterns/Comptage.swift. À PORTER : tant qu'une recherche rend `null`, le Coach saute cette
 * technique. Les fonctions ci-dessous sont appelées par les fichiers communs : garder leur signature.
 */

/** Anneau XYZ. */
internal fun CoachBoard.xyzRing(): CoachStep? = null

/** Ensemble réparti. */
internal fun CoachBoard.disjointSubset(): CoachStep? = null

/** Comptage de sous-ensemble, jusqu'à `size` cases. */
internal fun CoachBoard.subsetCount(size: Int): CoachStep? = null

/** Grand anneau, jusqu'à `size` cases. */
internal fun CoachBoard.fatRing(size: Int): CoachStep? = null

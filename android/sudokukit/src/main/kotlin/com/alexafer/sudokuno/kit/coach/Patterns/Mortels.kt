package com.alexafer.sudokuno.kit.coach

/*
 * Lot Mortels, traduction de Coach/Patterns/Mortels.swift. À PORTER : tant qu'une recherche rend `null`, le Coach saute cette
 * technique. Les fonctions ci-dessous sont appelées par les fichiers communs : garder leur signature.
 */

/** Motif de Borescoper. */
internal fun CoachBoard.borescoper(): CoachStep? = null

/** Matrice unique. */
internal fun CoachBoard.uniqueMatrix(): CoachStep? = null

/** Matrice moins une case. */
internal fun CoachBoard.rotatingPattern(): CoachStep? = null

/** Motif de Qiu. */
internal fun CoachBoard.qiuPattern(): CoachStep? = null

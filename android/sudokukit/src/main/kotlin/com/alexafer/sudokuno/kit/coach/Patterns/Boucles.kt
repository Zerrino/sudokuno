package com.alexafer.sudokuno.kit.coach

/*
 * Lot Boucles, traduction de Coach/Patterns/Boucles.swift. À PORTER : tant qu'une recherche rend `null`, le Coach saute cette
 * technique. Les fonctions ci-dessous sont appelées par les fichiers communs : garder leur signature.
 * Les gardiens de ce fichier Swift (`usefulRoof`, `guardianResult(cells, keep)`, `guardianBeats`) sont déjà dans Guardians.kt.
 * `mateBeats` reste à porter ici : le lot Gardiens en a besoin.
 */

/** Boucle unique. */
internal fun CoachBoard.uniqueLoop(): CoachStep? = null

/** BUG+n. */
internal fun CoachBoard.bugPlusN(): CoachStep? = null

/** BUG Lite. */
internal fun CoachBoard.bugLite(): CoachStep? = null

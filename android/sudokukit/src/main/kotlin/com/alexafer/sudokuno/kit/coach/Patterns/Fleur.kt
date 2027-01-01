package com.alexafer.sudokuno.kit.coach

/*
 * Lot Fleur, traduction de Coach/Patterns/Fleur.swift. À PORTER : tant qu'une recherche rend `null`, le Coach saute cette
 * technique. Les fonctions ci-dessous sont appelées par les fichiers communs : garder leur signature.
 */

/** Boucle à fleur. Ne sort que sur demande. */
internal fun CoachBoard.blossomLoop(only: Tactic?): CoachStep? = null

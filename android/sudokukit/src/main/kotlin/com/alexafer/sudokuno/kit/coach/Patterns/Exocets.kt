package com.alexafer.sudokuno.kit.coach

/*
 * Lot Exocets, traduction de Coach/Patterns/Exocets.swift. À PORTER : tant qu'une recherche rend `null`, le Coach saute cette
 * technique. Les fonctions ci-dessous sont appelées par les fichiers communs : garder leur signature.
 */

/** Exocet, à cibles alignées, à une cible, Senior ou double (sans `only` : le premier utile, dans l'ordre de Swift). */
internal fun CoachBoard.exocets(only: Tactic?): CoachStep? = null

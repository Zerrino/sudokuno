package com.alexafer.sudokuno.kit.coach

/*
 * Lot Poissons, traduction de Coach/Patterns/Poissons.swift. À PORTER : tant qu'une recherche rend `null`, le Coach saute cette
 * technique. Les fonctions ci-dessous sont appelées par les fichiers communs : garder leur signature.
 * `digitPatterns`, dont ce lot a besoin, est déjà dans UnChiffre.kt.
 */

/** Jellyfish Franken, ou mutant si on le demande. */
internal fun CoachBoard.complexJellyfish(only: Tactic?): CoachStep? = null

/** Ce Jellyfish Kraken est-il le motif le plus simple qui exclut d de x ? Faux tant que le lot n'est pas porté. */
internal fun CoachBoard.isKrakenJellyfish(d: Int, x: Int, fins: CellSet): Boolean = false

package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.combinations

/*
 * Lot Rectangles, traduction de Coach/Patterns/Rectangles.swift. À PORTER : tant qu'une recherche rend `null`, le Coach saute cette
 * technique. Les fonctions ci-dessous sont appelées par les fichiers communs : garder leur signature.
 * `extendedShapes` est déjà porté : le lot Gardiens s'en sert aussi.
 */

/** Rectangle incomplet. */
internal fun CoachBoard.incompleteRectangle(): CoachStep? = null

/** Rectangles évitables, types 2 et 3. */
internal fun CoachBoard.avoidableRectangleMore(only: Tactic?): CoachStep? = null

/**
 * Deux rangées d'une même bande et k colonnes (ou l'inverse), k = 3, 4 ou 5 ; première rangée, puis la seconde dans le
 * même ordre. Aucun bloc n'a plus de k cases du motif : au-delà, k chiffres ne peuvent pas le remplir.
 */
internal val extendedShapes: Map<Int, List<List<Int>>> by lazy {
    (3..5).associateWith { k ->
        val choices = combinations((0 until 9).toList(), k).filter { ks -> (0 until 3).all { b -> 2 * ks.count { it / 3 == b } <= k } }
        buildList {
            for (turned in listOf(false, true)) for (band in 0 until 3) for ((i, j) in listOf(0 to 1, 0 to 2, 1 to 2)) for (ks in choices) {
                add(listOf(band * 3 + i, band * 3 + j).flatMap { l -> ks.map { if (turned) it * 9 + l else l * 9 + it } })
            }
        }
    }
}

/** Rectangle étendu à six cases, types 3 et 4. */
internal fun CoachBoard.extendedRectangleMore(only: Tactic?): CoachStep? = null

/** Huit ou dix cases, tous les types. */
internal fun CoachBoard.largeRectangle(): CoachStep? = null

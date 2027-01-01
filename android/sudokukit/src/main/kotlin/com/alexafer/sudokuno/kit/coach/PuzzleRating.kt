package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.Level
import kotlin.math.exp
import kotlin.math.max
import kotlin.math.min

/**
 * La note d'une grille, calculée avec le Coach : la technique la plus dure donne le palier, le nombre de passages
 * difficiles et le peu de coups possibles à la fois donnent la place dans le palier.
 *
 * Séparée de `Grader`, qui est figé : cette note ne sert ni aux codes `SKN1-F…Z`, ni aux grilles du jour déjà parues,
 * ni au score. Méthode et mesures : `ios/docs/coach/niveaux.md`. Traduction de PuzzleRating.swift, à garder identique :
 * le corpus `tools/niveaux-corpus.txt` le vérifie des deux côtés. Les additions se font dans le même ordre qu'en Swift,
 * sinon `effort` peut changer d'un bit.
 */
data class PuzzleRating(
    /** De 1,0 à 6,9, en dixièmes (34 = « 3,4 »). Les dizaines sont le niveau. */
    val tenths: Int,
    /** Technique la plus dure. `null` : des singletons suffisent. */
    val hardest: Tactic?,
    /** Passages où plus aucun chiffre n'est évident. */
    val passages: Int,
    /** Dont ceux qui demandent une technique du palier de la grille. */
    val passagesAtLevel: Int,
    /** Travail total, sans unité : ce qui place la grille dans son palier. */
    val effort: Double,
    /**
     * Une technique de la section « Dernier recours » de `Tactic` a servi (branches, preuves par l'absurde) : la note dit
     * « au moins ça », pas plus. Une telle grille n'entre jamais dans la banque.
     */
    val usesLastResort: Boolean,
) {
    val level: Level get() = Level.entries[tenths / 10 - 1]

    companion object {
        /** Version du calcul, la même qu'en Swift. À augmenter si une constante, une technique ou l'ordre de recherche du Coach change une note. */
        const val VERSION = 1

        /** `solution` doit être la seule solution de `puzzle`. `null` : le Coach n'a pas tout déduit, la grille n'est pas notée. */
        fun of(puzzle: Grid, solution: Grid): PuzzleRating? = of(PuzzleProfile.of(puzzle, solution))

        fun of(profile: PuzzleProfile): PuzzleRating? {
            if (profile.reveals != 0) return null
            val hardest = profile.hardest
            var effort = 0.0
            for (r in profile.rounds) effort += 1 + search(r.kind) / r.options.toDouble()
            for (p in profile.passages) effort += passageCost(tier(p.hardest)) + 1.5 * (p.tactics.size - 1).toDouble()

            // Palier : la technique la plus dure. Sans technique, un singleton nu ou un travail long font passer de Facile à Moyen.
            var tier = tier(hardest)
            if (tier == 1 && (effort >= EASY_LIMIT || profile.rounds.any { it.kind == PuzzleProfile.Round.Kind.NAKED })) tier = 2
            return PuzzleRating(
                tenths = tier * 10 + (position(effort, tier) * 10).toInt(),
                hardest = hardest,
                passages = profile.passages.size,
                passagesAtLevel = profile.passages.count { tier(it.hardest) == tier },
                effort = effort,
                usesLastResort = profile.passages.any { p -> p.tactics.any { it >= Tactic.BLOSSOM_LOOP } },
            )
        }

        // --- Barème ---

        /** Niveau (1 à 6) d'une grille dont cette technique serait la plus dure. `null` : singletons seulement. */
        fun levelNumber(t: Tactic?): Int = tier(t)

        /**
         * Palier d'une technique, de 1 à 6. Découpé sur l'ordre du catalogue, comme `Tactic.level`, mais par ce que le joueur
         * doit noter : rien (1 et 2), les candidats d'une unité (3), d'un motif (4), d'une chaîne ou d'un ensemble (5), au-delà (6).
         */
        private fun tier(t: Tactic?): Int = when {
            t == null || t <= Tactic.NAKED_SINGLE -> 1
            t <= Tactic.ALMOST_LOCKED_TRIPLE -> 3
            t <= Tactic.BROKEN_WING -> 4
            t <= Tactic.GROUPED_AIC -> 5
            else -> 6
        }

        /**
         * Ce que coûte la recherche quand un seul chiffre est trouvable ; deux fois moins s'il y en a deux, etc.
         * Rapports (1 par tour ; 3,3 ; 11) tirés d'une régression sur 1 533 temps moyens de joueurs.
         */
        private fun search(k: PuzzleProfile.Round.Kind): Double = when (k) {
            PuzzleProfile.Round.Kind.BOX -> 0.0
            PuzzleProfile.Round.Kind.LINE -> 3.3
            PuzzleProfile.Round.Kind.NAKED -> 11.0
        }

        /** 9 et 14 viennent de la même régression. 20 et 30 sont posés : trop peu de grilles de ce genre dans les données. */
        private fun passageCost(tier: Int): Double = when {
            tier <= 3 -> 9.0
            tier == 4 -> 14.0
            tier == 5 -> 20.0
            else -> 30.0
        }

        /** Travail à partir duquel une grille en singletons n'est plus Facile. */
        internal const val EASY_LIMIT = 15.0

        /** Place dans le palier, de 0 à 1 exclu, toujours croissante avec le travail. */
        internal fun position(effort: Double, tier: Int): Double {
            val start: Double
            val width: Double
            when (tier) {
                1 -> return min(0.999, effort / EASY_LIMIT)
                2 -> { start = EASY_LIMIT; width = 15.0 }
                3 -> { start = 20.0; width = 35.0 }
                4 -> { start = 25.0; width = 50.0 }
                5 -> { start = 40.0; width = 90.0 }
                else -> { start = 100.0; width = 200.0 }
            }
            return min(0.999, 1 - exp(-max(0.0, effort - start) / width))
        }
    }
}

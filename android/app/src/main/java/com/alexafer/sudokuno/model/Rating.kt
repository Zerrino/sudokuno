package com.alexafer.sudokuno.model

import com.alexafer.sudokuno.i18n.L
import com.alexafer.sudokuno.i18n.L10n
import com.alexafer.sudokuno.kit.Grader
import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.Legends
import com.alexafer.sudokuno.kit.Level
import com.alexafer.sudokuno.kit.Puzzle
import com.alexafer.sudokuno.kit.PuzzleCode
import com.alexafer.sudokuno.kit.PuzzleFactory
import com.alexafer.sudokuno.kit.Scoring
import com.alexafer.sudokuno.kit.Solver
import com.alexafer.sudokuno.kit.coach.PuzzleRating
import com.alexafer.sudokuno.kit.coach.Tactic
import com.alexafer.sudokuno.ui.displayName
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.text.NumberFormat

/**
 * Niveau et note d'une grille, calculés avec `PuzzleRating` (Rating.swift). Pour les grilles créées (code `C`), et pour dire où
 * une ancienne partie se placerait aujourd'hui. Long en Légende : à calculer hors du fil de l'écran.
 */
data class RatedLevel(
    val level: Level,
    /** Note en dixièmes (34 = « 3,4 »). `null` : une des grilles célèbres, ou une grille que le Coach ne déduit pas. */
    val tenths: Int?,
    /** Technique la plus dure. `null` avec une note : la grille se fait sans notes. */
    val hardest: Tactic?,
) {
    companion object {
        /** `solution` doit être la seule solution de `grid`. */
        fun of(grid: Grid, solution: Grid): RatedLevel {
            if (Legends.find(grid) != null) return RatedLevel(Level.LEGENDE, null, null)
            val r = PuzzleRating.of(grid, solution) ?: return RatedLevel(Grader.grade(grid), null, null)
            return RatedLevel(r.level, r.tenths, r.hardest)
        }

        /** Niveau d'une grille sans solution connue. `null` : pas de solution unique. */
        suspend fun of(grid: Grid): RatedLevel? = withContext(Dispatchers.Default) {
            Solver.solutions(grid, 2)?.singleOrNull()?.let { of(grid, it) }
        }
    }
}

/** Une grille prête à jouer, avec sa note (en dixièmes) quand elle est connue. */
data class RatedPuzzle(val puzzle: Puzzle, val rating: Int? = puzzle.rating) {
    companion object {
        /**
         * Un code `B` dont la note n'est pas confirmée devient ici une grille créée (`PuzzleFactory.make`). Une grille créée
         * prend le niveau de sa note : le même que dans le bac à sable et Mes grilles. Hors du fil de l'écran.
         */
        fun make(code: PuzzleCode): RatedPuzzle {
            val puzzle = PuzzleFactory.make(code)
            if (puzzle.code !is PuzzleCode.Custom) return RatedPuzzle(puzzle)
            val rated = RatedLevel.of(puzzle.givens, puzzle.solution)
            return RatedPuzzle(puzzle.copy(level = rated.level), rated.tenths)
        }
    }
}

/**
 * Clé d'une grille dans l'état de l'app. Une même grille peut avoir un code `C` et un code `B` (ou plusieurs `B`) : tous donnent
 * la même clé, celle du code `C`, déjà utilisée par les anciennes sauvegardes.
 */
val PuzzleCode.gridKey: String get() = grid?.let { PuzzleCode.Custom(it).string } ?: string

/** La clé d'un code enregistré. Seul un code `B` est relu : les autres sont déjà leur propre clé. */
internal fun gridKey(code: String): String =
    if (code.startsWith("${PuzzleCode.PREFIX}-B-")) PuzzleCode.parse(code)?.gridKey ?: code else code

/**
 * Le niveau à donner au calcul du score : il ne sert qu'à chercher plus loin en Légende. Une grille créée qui bloque
 * `LogicalSolver` garde cette recherche même si sa note la place plus bas, sinon ses chiffres compteraient comme de la chance.
 * Hors du fil de l'écran.
 */
fun Scoring.searchLevel(code: PuzzleCode, level: Level, givens: Grid): Level =
    if (code is PuzzleCode.Custom && level != Level.LEGENDE && Grader.grade(givens) == Level.LEGENDE) Level.LEGENDE else level

object RatingText {
    /** 34 → « 3,4 », avec le séparateur de la langue de l'app. */
    fun number(tenths: Int): String = NumberFormat.getNumberInstance(L10n.locale).apply {
        minimumFractionDigits = 1
        maximumFractionDigits = 1
    }.format(tenths / 10.0)

    /** Ce que veut dire la note : trois phrases, reprises de `ios/docs/coach/niveaux.md`. */
    val explanation: String
        get() = L("La technique la plus dure dont tu as besoin donne le niveau. Plus il y a de passages difficiles, plus la note monte dans ce niveau. Elle monte aussi quand il y a peu de chiffres trouvables en même temps.")
}

/** « Difficile 3,4 » ; le nom seul sans note (anciennes parties, Légende, grille du jour). */
fun Level.label(rating: Int?): String = if (rating == null) displayName else "$displayName ${RatingText.number(rating)}"

/**
 * Niveau d'une grille dont cette technique est la plus dure : celui qu'annonce l'accueil. `Tactic.level` suit encore l'ancien
 * découpage (paires en Moyen). Un singleton nu suffit à faire passer une grille en Moyen.
 */
val Tactic.gridLevel: Level get() = if (this == Tactic.NAKED_SINGLE) Level.MOYEN else Level.entries[PuzzleRating.levelNumber(this) - 1]

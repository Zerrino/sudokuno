package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.CandidateRef
import com.alexafer.sudokuno.kit.Placement
import com.alexafer.sudokuno.kit.Sudoku
import com.alexafer.sudokuno.kit.coach.Say.Arg.Cell
import com.alexafer.sudokuno.kit.coach.Say.Arg.Cells
import com.alexafer.sudokuno.kit.coach.Say.Arg.Count
import com.alexafer.sudokuno.kit.coach.Say.Arg.Digit
import com.alexafer.sudokuno.kit.coach.Say.Arg.Digits
import com.alexafer.sudokuno.kit.coach.Say.Arg.Zone
import com.alexafer.sudokuno.kit.coach.Say.Arg.Zones
import com.alexafer.sudokuno.kit.combinations
import com.alexafer.sudokuno.kit.popcount

/*
 * Techniques d'unicité : elles s'appuient sur le fait que la grille n'a qu'une solution.
 * Ne servent que si `CoachSolver.uniqueness` est vrai, donc sur une grille vérifiée. Traduction de CoachUniqueness.swift.
 */

/**
 * Les rectangles : quatre cases sur deux lignes, deux colonnes et exactement deux blocs.
 * Ordre : haut-gauche, haut-droite, bas-gauche, bas-droite (les diagonales sont 0-3 et 1-2).
 */
private val rectangles: List<List<Int>> = buildList {
    for (r1 in 0 until 9) for (r2 in r1 + 1 until 9) for (c1 in 0 until 9) for (c2 in c1 + 1 until 9) {
        if ((r1 / 3 == r2 / 3) != (c1 / 3 == c2 / 3)) add(listOf(r1 * 9 + c1, r1 * 9 + c2, r2 * 9 + c1, r2 * 9 + c2))
    }
}

internal class OpenRectangle(val cells: List<Int>, val a: Int, val b: Int)

/** Les rectangles dont les quatre cases vides ont encore deux chiffres communs a et b. */
internal fun CoachBoard.openRectangles(): List<OpenRectangle> {
    val out = ArrayList<OpenRectangle>()
    for (r in rectangles) {
        if (r.any { values[it] != 0 }) continue
        val common = r.fold(Sudoku.ALL_DIGITS) { acc, c -> acc and cand[c] }
        if (popcount(common) < 2) continue
        for (pair in combinations(digitList(common), 2)) out.add(OpenRectangle(r, pair[0], pair[1]))
    }
    return out
}

private val rectangleOrder = listOf(
    Tactic.UNIQUE_RECTANGLE_1, Tactic.UNIQUE_RECTANGLE_2, Tactic.UNIQUE_RECTANGLE_4, Tactic.UNIQUE_RECTANGLE_5,
    Tactic.UNIQUE_RECTANGLE_6, Tactic.UNIQUE_RECTANGLE_3, Tactic.HIDDEN_RECTANGLE,
)

internal fun CoachBoard.uniqueRectangle(only: Tactic?): CoachStep? {
    if (!uniqueness) return null
    val open = openRectangles()
    if (open.isEmpty()) return null
    for (t in rectangleOrder) {
        if (only != null && only != t) continue
        for (r in open) uniqueRectangle(t, r.cells, r.a, r.b)?.let { return it }
    }
    return null
}

private fun CoachBoard.uniqueRectangle(type: Tactic, r: List<Int>, a: Int, b: Int): CoachStep? {
    val ab = Sudoku.bit(a) or Sudoku.bit(b)
    val roof = r.filter { cand[it] != ab } // cases avec des candidats en plus
    val floor = r.filter { cand[it] == ab }
    val extra = union(roof) and ab.inv()
    fun step(
        elim: List<CandidateRef>, why: List<Say>, units: List<Int> = emptyList(),
        others: List<Int> = emptyList(), off: List<CandidateRef> = emptyList(),
    ): CoachStep {
        val look = Say("Les quatre cases %1\$@ forment un rectangle sur deux blocs, et le %2\$@ et le %3\$@ sont possibles dans chacune.", Cells(r), Digit(a), Digit(b))
        val rule = Say("Si elles ne contenaient que le %1\$@ et le %2\$@, on pourrait échanger ces deux chiffres sans gêner le reste : la grille aurait deux solutions. Or elle n'en a qu'une, donc ce cas est impossible.", Digit(a), Digit(b))
        return CoachStep(type, eliminations = elim, look = listOf(look), why = listOf(rule) + why,
            paint = Paint(units = units, cells = r, otherCells = others, on = refs(r, ab), off = off))
    }
    val aligned = roof.size == 2 && (Sudoku.row(roof[0]) == Sudoku.row(roof[1]) || Sudoku.col(roof[0]) == Sudoku.col(roof[1]))

    when (type) {
        Tactic.UNIQUE_RECTANGLE_1 -> {
            if (roof.size != 1) return null
            return step(refs(roof, ab),
                listOf(Say("Trois des cases n'ont que ces deux chiffres. La quatrième, %1\$@, doit donc prendre un de ses autres candidats : %2\$@.", Cell(roof[0]), Digits(digitList(extra)))),
                off = refs(roof, extra))
        }

        Tactic.UNIQUE_RECTANGLE_2, Tactic.UNIQUE_RECTANGLE_5 -> {
            if (roof.size < 2 || popcount(extra) != 1 || (type == Tactic.UNIQUE_RECTANGLE_2) != aligned) return null
            val x = lowestDigit(extra)
            val elim = places[x] and CellSet.of(roof).seenByAll
            if (elim.isEmpty) return null
            return step(refs(elim, x),
                listOf(Say("Le seul candidat en plus est le %1\$@, en %2\$@. L'une de ces cases doit donc le contenir : une case qui les voit toutes ne peut pas l'avoir.", Digit(x), Cells(roof))),
                off = refs(roof, extra))
        }

        Tactic.UNIQUE_RECTANGLE_3 -> {
            if (!aligned || popcount(extra) < 2) return null
            for (u in CellSet.of(roof).commonUnits) {
                val free = ((empty and CellSet.units[u]) - CellSet.of(r)).cells
                for (k in 1..minOf(4, free.size)) for (combo in combinations(free, k)) {
                    val mask = extra or union(combo)
                    if (popcount(mask) != k + 1) continue
                    val elim = refs(free.filter { it !in combo }, mask)
                    if (elim.isEmpty()) continue
                    return step(elim,
                        listOf(
                            Say("L'une des cases %1\$@ doit donc prendre un de ses candidats en plus : %2\$@. Traite-les comme une seule case qui n'aurait que ceux-là.", Cells(roof), Digits(digitList(extra))),
                            Say("Avec %1\$@, cela fait %2\$@ cases pour les %2\$@ chiffres %3\$@ dans %4\$@ : ils leur sont réservés, comme dans un ensemble nu.", Cells(combo), Count(k + 1), Digits(digitList(mask)), Zone(u)),
                        ),
                        units = listOf(u), others = combo, off = refs(roof, extra) + refs(combo, mask))
                }
            }
            return null
        }

        Tactic.UNIQUE_RECTANGLE_4 -> {
            if (!aligned) return null
            val top = CellSet.of(roof)
            for (u in top.commonUnits) for (swap in 0..1) {
                val x = if (swap == 0) a else b
                val y = if (swap == 0) b else a
                if (inUnit(u, x) != top) continue
                return step(refs(roof, Sudoku.bit(y)),
                    listOf(
                        Say("Dans %1\$@, le %2\$@ n'a de place qu'en %3\$@ : l'une des deux le contient.", Zone(u), Digit(x), Cells(roof)),
                        Say("Si l'autre prenait le %1\$@, le rectangle serait complet. Aucune des deux ne peut donc contenir le %1\$@.", Digit(y)),
                    ), units = listOf(u))
            }
            return null
        }

        Tactic.UNIQUE_RECTANGLE_6 -> {
            if (roof.size != 2 || aligned) return null
            val all = CellSet.of(r)
            for (x in listOf(a, b)) for (byRow in listOf(true, false)) {
                val lines = if (byRow) listOf(Sudoku.row(r[0]), Sudoku.row(r[3])) else listOf(9 + Sudoku.col(r[0]), 9 + Sudoku.col(r[3]))
                if (!lines.all { inUnit(it, x).isSubsetOf(all) }) continue
                return step(refs(roof, Sudoku.bit(x)),
                    listOf(
                        Say("Dans %1\$@, le %2\$@ n'a de place que dans le rectangle : il en occupe une diagonale entière.", Zones(lines), Digit(x)),
                        Say("S'il occupait %1\$@, les deux autres cases prendraient l'autre chiffre et le rectangle serait complet. Le %2\$@ est donc sur l'autre diagonale.", Cells(roof), Digit(x)),
                    ), units = lines)
            }
            return null
        }

        Tactic.HIDDEN_RECTANGLE -> {
            val all = CellSet.of(r)
            for (f in floor) {
                val o = r[3 - r.indexOf(f)]
                val row = Sudoku.row(o)
                val col = 9 + Sudoku.col(o)
                for (swap in 0..1) {
                    val x = if (swap == 0) a else b
                    val y = if (swap == 0) b else a
                    if (!inUnit(row, x).isSubsetOf(all) || !inUnit(col, x).isSubsetOf(all)) continue
                    return step(listOf(CandidateRef(o, y)),
                        listOf(
                            Say("Dans %1\$@ comme dans %2\$@, le %3\$@ n'a de place que dans le rectangle.", Zone(row), Zone(col), Digit(x)),
                            Say("Si %1\$@ contenait le %2\$@, le %3\$@ irait donc dans ses deux voisines du rectangle, et %4\$@ prendrait le %2\$@ : le rectangle serait complet.", Cell(o), Digit(y), Digit(x), Cell(f)),
                        ), units = listOf(row, col))
                }
            }
            return null
        }

        else -> return null
    }
}

/** Rectangle évitable : trois cases déjà résolues (pas des chiffres de départ), la quatrième ne doit pas le fermer. */
internal fun CoachBoard.avoidableRectangle(): CoachStep? {
    if (!uniqueness) return null
    val givens = givens ?: return null
    for (r in rectangles) {
        if (r.any { givens[it] != 0 }) continue
        for (i in 0 until 4) {
            val c = r[i]
            if (values[c] != 0) continue
            val opposite = r[3 - i]
            val sides = r.filter { it != c && it != opposite }
            val a = values[opposite]
            val b = values[sides[0]]
            if (a == 0 || b == 0 || values[sides[1]] != b || cand[c] and Sudoku.bit(a) == 0) continue
            return CoachStep(Tactic.AVOIDABLE_RECTANGLE, eliminations = listOf(CandidateRef(c, a)),
                look = listOf(Say("Les cases %1\$@ forment un rectangle sur deux blocs. Trois sont déjà remplies, avec le %2\$@ et le %3\$@, et aucune n'est un chiffre de départ.", Cells(r), Digit(a), Digit(b))),
                why = listOf(Say("Si %1\$@ contenait le %2\$@, on pourrait échanger le %2\$@ et le %3\$@ dans ces quatre cases : la grille aurait deux solutions. Or elle n'en a qu'une.", Cell(c), Digit(a), Digit(b))),
                paint = Paint(cells = r))
        }
    }
    return null
}

/** BUG+1 : toutes les cases vides ont deux candidats, sauf une qui en a trois. */
internal fun CoachBoard.bugPlusOne(): CoachStep? {
    if (!uniqueness || bivalue.size != empty.count - 1) return null
    val c = empty.cells.firstOrNull { popcount(cand[it]) != 2 } ?: return null
    if (popcount(cand[c]) != 3) return null
    for (d in Sudoku.digits(cand[c])) {
        // Sans d dans cette case, chaque chiffre aurait exactement deux places (ou aucune) dans chaque unité.
        val rest = (0 until 27).all { u ->
            (1..9).all { e ->
                var spots = inUnit(u, e)
                if (e == d) spots -= CellSet.single(c)
                spots.isEmpty || spots.count == 2
            }
        }
        if (!rest) continue
        return CoachStep(Tactic.BUG_PLUS_ONE, placements = listOf(Placement(c, d)),
            look = listOf(
                Say("Toutes les cases vides ont exactement deux candidats, sauf %1\$@ qui en a trois : %2\$@.", Cell(c), Digits(digitList(cand[c]))),
                Say("Dans sa ligne, sa colonne et son bloc, le %1\$@ a trois places. Tous les autres chiffres en ont deux.", Digit(d)),
            ),
            why = listOf(Say("Sans le %1\$@ dans cette case, chaque chiffre restant aurait exactement deux places partout. Une telle grille ne peut pas avoir une solution unique. Or celle-ci en a une : la case contient donc le %1\$@.", Digit(d))),
            paint = Paint(units = Sudoku.unitsOfCell[c].toList(), cells = listOf(c), on = listOf(CandidateRef(c, d))))
    }
    return null
}

package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.CandidateRef
import com.alexafer.sudokuno.kit.Placement
import com.alexafer.sudokuno.kit.Sudoku
import com.alexafer.sudokuno.kit.coach.Beat.Role.LOOK
import com.alexafer.sudokuno.kit.coach.Beat.Role.WHY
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
internal val rectangles: List<List<Int>> = buildList {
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
        for (r in open) rectangleOfType(t, r.cells, r.a, r.b)?.let { return it }
    }
    return null
}

private fun CoachBoard.rectangleOfType(type: Tactic, r: List<Int>, a: Int, b: Int): CoachStep? {
    val ab = Sudoku.bit(a) or Sudoku.bit(b)
    val roof = r.filter { cand[it] != ab } // cases avec des candidats en plus
    val floor = r.filter { cand[it] == ab }
    val extra = union(roof) and ab.inv()
    // Le rectangle reste tracé à chaque temps.
    val outline = listOf(r[0], r[1], r[3], r[2], r[0])

    /** `off` : ce que la vue d'ensemble montre en bleu (les candidats en plus, ou le chiffre bloqué). */
    fun step(
        elim: List<CandidateRef>, vararg why: Beat, units: List<Int> = emptyList(),
        others: List<Int> = emptyList(), off: List<CandidateRef> = emptyList(),
    ): CoachStep {
        val look = Say("Les quatre cases %1\$@ sont les coins d'un rectangle posé sur deux blocs seulement. Le %2\$@ et le %3\$@ sont possibles dans chacune.", Cells(r), Digit(a), Digit(b))
        val rule = Say("Si les quatre cases ne recevaient que le %1\$@ et le %2\$@, on pourrait échanger ces deux chiffres : chaque ligne, colonne et bloc garderait les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible.", Digit(a), Digit(b))
        val start = Paint(cells = r, on = refs(r, ab), path = outline)
        return CoachStep(type, eliminations = elim, beats = listOf(Beat(LOOK, look, paint = start), Beat(WHY, rule, paint = start.copy(faded = refs(roof, extra)))) + why,
            overview = Paint(units = units, cells = r, otherCells = others, on = refs(r, ab).filter { it !in off }, off = off, path = outline))
    }
    val aligned = roof.size == 2 && (Sudoku.row(roof[0]) == Sudoku.row(roof[1]) || Sudoku.col(roof[0]) == Sudoku.col(roof[1]))

    when (type) {
        Tactic.UNIQUE_RECTANGLE_1 -> {
            if (roof.size != 1) return null
            return step(refs(roof, ab),
                Beat(WHY, Say("Trois des cases n'ont que ces deux chiffres. La quatrième, %1\$@, doit donc prendre un candidat en plus (%2\$@). Elle perd les deux chiffres du rectangle.", Cell(roof[0]), Digits(digitList(extra))),
                    paint = Paint(cells = floor, otherCells = roof, on = refs(floor, ab), off = refs(roof, extra), excluded = refs(roof, ab), path = outline)),
                off = refs(roof, extra))
        }

        Tactic.UNIQUE_RECTANGLE_2, Tactic.UNIQUE_RECTANGLE_5 -> {
            if (roof.size < 2 || popcount(extra) != 1 || (type == Tactic.UNIQUE_RECTANGLE_2) != aligned) return null
            val x = lowestDigit(extra)
            val elim = refs(places[x] and CellSet.of(roof).seenByAll, x)
            if (elim.isEmpty()) return null
            return step(elim,
                Beat(WHY, Say("Le seul candidat en plus est le %1\$@, possible en %2\$@. Au moins une de ces cases doit donc l'avoir : une case qui les voit toutes ne peut pas l'avoir.", Digit(x), Cells(roof)),
                    paint = Paint(cells = floor, otherCells = roof, off = refs(roof, extra), excluded = elim, path = outline)),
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
                    val off = refs(roof, extra) + refs(combo, mask)
                    return step(elim,
                        Beat(WHY, Say("Au moins une des deux cases %1\$@ prend donc un des candidats en plus : %2\$@. On les traite ensemble comme une seule case qui n'aurait que ces chiffres.", Cells(roof), Digits(digitList(extra))),
                            paint = Paint(cells = floor, otherCells = roof, off = refs(roof, extra), faded = refs(roof, ab), path = outline)),
                        Beat(WHY, Say("Avec %1\$@, cela fait %2\$@ cases dans %4\$@ pour %2\$@ chiffres : %3\$@. Ces chiffres sont donc tous pris là, et les autres cases dans %4\$@ les perdent.", Cells(combo), Count(k + 1), Digits(digitList(mask)), Zone(u)),
                            paint = Paint(units = listOf(u), cells = combo, otherCells = roof, off = off, excluded = elim, path = outline)),
                        units = listOf(u), others = combo, off = off)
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
                val elim = refs(roof, Sudoku.bit(y))
                return step(elim,
                    Beat(WHY, Say("Dans %1\$@, le %2\$@ n'a que ces deux places : %3\$@. Une des deux, et une seule, le contient.", Zone(u), Digit(x), Cells(roof)),
                        paint = Paint(units = listOf(u), cells = roof, on = refs(roof, Sudoku.bit(x)), off = elim, path = outline)),
                    Beat(WHY, Say("Si l'autre prenait le %1\$@, les quatre coins n'auraient que les deux chiffres du rectangle : impossible. Aucune des deux ne peut donc avoir le %1\$@.", Digit(y)),
                        paint = Paint(cells = roof, otherCells = floor, on = refs(roof, Sudoku.bit(x)) + refs(floor, ab), excluded = elim, path = outline)),
                    units = listOf(u), off = refs(r, Sudoku.bit(y)))
            }
            return null
        }

        Tactic.UNIQUE_RECTANGLE_6 -> {
            if (roof.size != 2 || aligned) return null
            val all = CellSet.of(r)
            for (x in listOf(a, b)) for (byRow in listOf(true, false)) {
                val lines = if (byRow) listOf(Sudoku.row(r[0]), Sudoku.row(r[3])) else listOf(9 + Sudoku.col(r[0]), 9 + Sudoku.col(r[3]))
                if (!lines.all { inUnit(it, x).isSubsetOf(all) }) continue
                val other = ab and Sudoku.bit(x).inv()
                val elim = refs(roof, Sudoku.bit(x))
                return step(elim,
                    Beat(WHY, Say("Dans %1\$@, le %2\$@ n'a de place que dans le rectangle. Il y est donc deux fois, sans partager de ligne ni de colonne : il occupe deux coins en diagonale.", Zones(lines), Digit(x)),
                        paint = Paint(units = lines, cells = r, on = refs(r, Sudoku.bit(x)), path = outline)),
                    Beat(WHY, Say("S'il occupait %1\$@, les deux autres coins, qui n'ont que deux candidats, prendraient l'autre chiffre : rectangle interdit. Le %2\$@ est donc sur l'autre diagonale, et %1\$@ le perdent.", Cells(roof), Digit(x)),
                        paint = Paint(cells = floor, otherCells = roof, on = refs(floor, other), excluded = elim, path = outline)),
                    units = lines, off = refs(r, other))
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
                    val target = listOf(CandidateRef(o, y))
                    val sides = r.filter { it != o && it != f }
                    val cells = listOf(o) + sides
                    return step(target,
                        Beat(WHY, Say("Regarde %1\$@ et %2\$@ : dans chacune, le %3\$@ n'a de place que dans le rectangle.", Zone(row), Zone(col), Digit(x)),
                            paint = Paint(units = listOf(row, col), cells = cells, on = refs(cells, Sudoku.bit(x)), path = outline)),
                        Beat(WHY, Say("Si %1\$@ prenait le %2\$@, les deux coins voisins prendraient le %3\$@. %4\$@ voit ces deux coins et n'a que deux candidats : elle prendrait le %2\$@. Rectangle interdit, donc %1\$@ perd le %2\$@.", Cell(o), Digit(y), Digit(x), Cell(f)),
                            paint = Paint(cells = cells, otherCells = listOf(f), on = refs(sides, Sudoku.bit(x)), off = listOf(CandidateRef(f, y)), excluded = target, path = outline)),
                        units = listOf(row, col), others = listOf(f), off = refs(r, Sudoku.bit(y)))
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
            val outline = listOf(r[0], r[1], r[3], r[2], r[0])
            val paint = Paint(cells = r, path = outline)
            val target = listOf(CandidateRef(c, a))
            return CoachStep(Tactic.AVOIDABLE_RECTANGLE, eliminations = target, beats = listOf(
                Beat(LOOK, Say("Les cases %1\$@ sont les coins d'un rectangle posé sur deux blocs seulement. Trois sont remplies, avec le %2\$@ et le %3\$@. Aucun de ces chiffres n'était donné au départ.", Cells(r), Digit(a), Digit(b)), paint = paint),
                Beat(WHY, Say("Si %1\$@ prenait le %2\$@, on pourrait échanger le %2\$@ et le %3\$@ dans ces quatre cases sans toucher à un chiffre de départ : la grille aurait deux solutions. Or elle n'en a qu'une.", Cell(c), Digit(a), Digit(b)),
                    paint = Paint(cells = r.filter { it != c }, otherCells = listOf(c), excluded = target, path = outline)),
            ), overview = paint)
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
        val units = Sudoku.unitsOfCell[c].toList()
        val here = listOf(CandidateRef(c, d))
        val spots = units.fold(CellSet.EMPTY) { acc, u -> acc or inUnit(u, d) }
        return CoachStep(Tactic.BUG_PLUS_ONE, placements = listOf(Placement(c, d)), beats = listOf(
            Beat(LOOK, Say("Toutes les cases vides ont exactement deux candidats, sauf %1\$@ qui en a trois : %2\$@.", Cell(c), Digits(digitList(cand[c]))),
                paint = Paint(cells = listOf(c), otherCells = bivalue, on = refs(listOf(c), cand[c]))),
            Beat(LOOK, Say("Le %1\$@ a trois places dans sa ligne, trois dans sa colonne et trois dans son bloc. Partout ailleurs, chaque chiffre qui manque en a exactement deux.", Digit(d)),
                paint = Paint(units = units, cells = listOf(c), otherCells = (spots - CellSet.single(c)).cells, on = refs(spots, d))),
            Beat(WHY, Say("Sans le %1\$@ dans cette case, chaque case vide aurait deux candidats et chaque chiffre deux places dans chaque zone où il manque. Une telle grille n'a aucune solution, ou en a au moins deux. La nôtre en a exactement une : la case contient donc le %1\$@.", Digit(d)),
                paint = Paint(units = units, cells = listOf(c), on = refs(listOf(c), Sudoku.bit(d).inv()), faded = here)),
        ), overview = Paint(units = units, cells = listOf(c), on = here))
    }
    return null
}

package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.CandidateRef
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
 * Lot Rectangles : rectangle incomplet, rectangles évitables types 2 et 3, rectangle étendu types 3 et 4, grand rectangle.
 * Traduction de Coach/Patterns/Rectangles.swift.
 *
 * Preuve commune. Un motif est un groupe de cases dont aucune n'est un chiffre de départ, avec un ensemble T de chiffres.
 * Si la solution le remplissait avec T seulement, un échange dans ces seules cases donnerait un autre remplissage, avec les
 * mêmes chiffres dans chaque ligne, colonne et bloc : une seconde solution. Donc, si la solution est unique, au moins un
 * candidat hors de T (un « gardien ») est vrai. Les conclusions qu'on en tire sont dans `guardianResult`.
 * L'échange doit respecter les règles du sudoku, pas nos notes : un candidat déjà retiré n'affaiblit donc pas le motif.
 * S'il manque parce qu'un chiffre de départ le voit, le remplissage qui l'utilise n'existe pas : rien n'est perdu non plus.
 */

/**
 * Peut-on remplir ces cases vides avec ces chiffres, d'après les candidats et sans doublon dans une zone ?
 * Sinon le motif ne menace rien et l'explication par les deux solutions serait trompeuse.
 */
private fun CoachBoard.fillable(cells: List<Int>, mask: Int): Boolean {
    val used = IntArray(cells.size)
    fun fill(i: Int): Boolean {
        if (i == cells.size) return true
        var free = cand[cells[i]] and mask
        for (j in 0 until i) if (Sudoku.sees(cells[i], cells[j])) free = free and used[j].inv()
        while (free != 0) {
            used[i] = free and -free
            if (fill(i + 1)) return true
            free = free and (free - 1)
        }
        return false
    }
    return fill(0)
}

// --- Rectangle incomplet ---

private class Incomplete(val cells: List<Int>, val a: Int, val b: Int, val mask: Int, val roof: List<Int>, val extra: Int)

/**
 * Rectangle sur deux blocs, quatre cases vides ayant chacune a ou b, l'un des deux manquant quelque part.
 * Échange : a et b, dans les quatre cases. Source : https://hodoku.sourceforge.net/en/tech_ur.php (« missing candidates »).
 * HoDoKu demande en plus qu'aucun chiffre de départ ne bloque le candidat manquant : inutile, voir la preuve commune.
 */
internal fun CoachBoard.incompleteRectangle(): CoachStep? {
    if (!uniqueness) return null
    val open = ArrayList<Incomplete>()
    for (r in rectangles) {
        if (r.any { values[it] != 0 }) continue
        for ((a, b) in combinations(digitList(union(r)), 2)) {
            val mask = Sudoku.bit(a) or Sudoku.bit(b)
            if (r.any { cand[it] and mask == 0 } || r.all { cand[it] and mask == mask }) continue
            val roof = r.filter { cand[it] and mask.inv() != 0 }
            if (roof.isEmpty() || roof.size == 4 || !fillable(r, mask)) continue
            open.add(Incomplete(r, a, b, mask, roof, union(roof) and mask.inv()))
        }
    }
    // Même ordre que les rectangles complets : types 1, 2 et 5, 4, 6, 3, puis caché.
    for (p in open) if (p.roof.size == 1 || popcount(p.extra) == 1) guardianResult(p.cells, p.mask, 1..2)?.let { return incompleteStep(p, it) }
    for (p in open) if (p.roof.size == 2) guardianResult(p.cells, p.mask, 4..4)?.let { return incompleteStep(p, it) }
    for (p in open) incompleteDiagonal(p)?.let { return it }
    // Avec un seul chiffre en plus, le type 3 ne serait qu'un type 2 suivi d'un ensemble nu : on le laisse au type 2.
    for (p in open) if (p.roof.size == 2 && popcount(p.extra) > 1) guardianResult(p.cells, p.mask, 3..3)?.let { return incompleteStep(p, it) }
    return open.firstNotNullOfOrNull { incompleteHidden(it) }
}

private fun CoachBoard.incompleteStep(p: Incomplete, g: GuardianResult): CoachStep =
    incompleteStep(p, g.eliminations, guardianBeats(g, p.cells) { p.mask }, g.units, g.otherCells)

/** `more` : ce qui suit une fois le motif complet exclu. */
private fun CoachBoard.incompleteStep(p: Incomplete, elim: List<CandidateRef>, more: List<Beat>, units: List<Int>, others: List<Int> = emptyList()): CoachStep {
    val on = refs(p.cells, p.mask)
    val guards = refs(p.roof, p.mask.inv())
    val missing = listOf(p.a, p.b).map { d -> d to p.cells.filter { cand[it] and Sudoku.bit(d) == 0 } }.filter { it.second.isNotEmpty() }
    val holes = missing.flatMap { it.second }.distinct()
    val beats = listOf(
        Beat(LOOK, Say("Les quatre cases %1\$@ sont les coins d'un rectangle posé sur deux blocs seulement. Chacune peut recevoir le %2\$@ ou le %3\$@.", Cells(p.cells), Digit(p.a), Digit(p.b)),
            paint = Paint(cells = p.cells, on = on, faded = guards)),
        Beat(WHY, Say("Le motif serait complet si ces quatre cases ne recevaient que le %1\$@ et le %2\$@. On pourrait alors échanger ces deux chiffres : chaque ligne, colonne et bloc garderait les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible.", Digit(p.a), Digit(p.b)),
            paint = Paint(cells = listOf(p.cells[0], p.cells[3]), otherCells = listOf(p.cells[1], p.cells[2]), on = on, faded = guards)),
        Beat(WHY, missing.map { (d, cells) -> Say("Le %1\$@ manque en %2\$@.", Digit(d), Cells(cells)) } +
            Say("Qu'un candidat manque n'y change rien : l'échange doit respecter les règles du sudoku, pas les candidats déjà retirés."),
            Paint(cells = p.cells.filter { it !in holes }, otherCells = holes, on = on, faded = guards)),
    )
    return CoachStep(Tactic.INCOMPLETE_RECTANGLE, eliminations = elim, beats = beats + more,
        overview = Paint(units = units, cells = p.cells, otherCells = others, on = on, off = refs(p.roof + others, p.mask.inv())))
}

/**
 * Type 6. Les gardiens sont sur une diagonale. x a au moins une place sur chacune des deux lignes (ou colonnes) du
 * rectangle, et seulement dans le rectangle : il y occupe une diagonale. Si c'était celle des gardiens, les deux
 * autres coins, qui n'ont que a et b, prendraient l'autre chiffre : motif complet.
 */
private fun CoachBoard.incompleteDiagonal(p: Incomplete): CoachStep? {
    if (p.roof.size != 2 || Sudoku.sees(p.roof[0], p.roof[1])) return null
    val r = p.cells
    val box = CellSet.of(r)
    val floor = r.filter { it !in p.roof }
    if (floor.any { cand[it] != p.mask }) return null
    for (x in listOf(p.a, p.b)) for (byRow in listOf(true, false)) {
        val lines = if (byRow) listOf(Sudoku.row(r[0]), Sudoku.row(r[3])) else listOf(9 + Sudoku.col(r[0]), 9 + Sudoku.col(r[3]))
        // Chaque ligne contient un des deux autres coins, où x est possible : x n'y est donc pas déjà posé.
        if (!lines.all { inUnit(it, x).isSubsetOf(box) }) continue
        val elim = refs(p.roof, Sudoku.bit(x))
        if (elim.isEmpty()) continue
        return incompleteStep(p, elim, listOf(
            Beat(LOOK, Say("Dans %1\$@, le %2\$@ n'a de place que dans le rectangle. Il y est donc deux fois, sans partager de ligne ni de colonne : il occupe deux coins en diagonale.", Zones(lines), Digit(x)),
                paint = Paint(units = lines, cells = r, on = refs(r, Sudoku.bit(x)))),
            Beat(WHY, Say("S'il occupait %1\$@, les deux autres coins, qui n'ont que deux candidats, prendraient l'autre chiffre : le motif serait complet. Le %2\$@ est donc sur l'autre diagonale.", Cells(p.roof), Digit(x)),
                paint = Paint(units = lines, cells = floor, otherCells = p.roof, on = refs(floor, Sudoku.bit(x)), excluded = elim)),
        ), units = lines)
    }
    return null
}

/**
 * Rectangle caché. f n'a que a et b, o est le coin opposé. Sur la ligne et sur la colonne de o, x n'a de place que dans
 * le rectangle. Si o valait y, x irait dans les deux coins voisins ; f, qui les voit, prendrait y : motif complet.
 */
private fun CoachBoard.incompleteHidden(p: Incomplete): CoachStep? {
    val r = p.cells
    val box = CellSet.of(r)
    for (i in 0 until 4) {
        if (cand[r[i]] != p.mask) continue
        val f = r[i]
        val o = r[3 - i]
        val row = Sudoku.row(o)
        val col = 9 + Sudoku.col(o)
        val sides = r.filter { it != f && it != o }
        for ((x, y) in listOf(p.a to p.b, p.b to p.a)) {
            if (cand[o] and Sudoku.bit(y) == 0) continue
            // Sans x dans les deux voisins (déjà posé sur la ligne, par exemple), « x y irait » serait faux.
            if (sides.any { cand[it] and Sudoku.bit(x) == 0 } || !inUnit(row, x).isSubsetOf(box) || !inUnit(col, x).isSubsetOf(box)) continue
            val out = listOf(CandidateRef(o, y))
            return incompleteStep(p, out, listOf(
                Beat(LOOK, Say("Regarde %1\$@ et %2\$@, qui se croisent en %3\$@. Dans chacune, le %4\$@ n'a de place que dans le rectangle.", Zone(row), Zone(col), Cell(o), Digit(x)),
                    paint = Paint(units = listOf(row, col), cells = r, on = refs(r.filter { it != f }, Sudoku.bit(x)))),
                Beat(WHY, Say("Si %1\$@ prenait le %2\$@, les deux coins voisins prendraient le %3\$@. %4\$@ voit ces deux coins et n'a que deux candidats : cette case prendrait le %2\$@. Le motif serait complet, donc le %2\$@ est faux en %1\$@.", Cell(o), Digit(y), Digit(x), Cell(f)),
                    paint = Paint(units = listOf(row, col), cells = sides + f, otherCells = listOf(o), on = refs(sides, Sudoku.bit(x)) + refs(listOf(f), Sudoku.bit(y)), excluded = out)),
            ), units = listOf(row, col))
        }
    }
    return null
}

// --- Rectangles évitables, types 2 et 3 ---

/**
 * Rectangle sur deux blocs sans aucun chiffre de départ, une ou deux cases déjà remplies. Les cases remplies portent
 * a ou b, et ne laissent qu'une façon de compléter le motif : a sur une diagonale, b sur l'autre.
 * Échange : a et b, dans les quatre cases ; aucun chiffre de départ ne bouge. Donc au moins un gardien est vrai.
 * L'autre chiffre du couple n'est pas compté comme gardien : s'il est vrai en face d'une case remplie, les deux autres
 * cases ne peuvent recevoir ni a ni b, et un vrai gardien s'y trouve. Source : https://hodoku.sourceforge.net/en/tech_ur.php
 * Type 1 à deux cases vides, type 4 et type 6 : la case en question n'a déjà plus qu'une place ou qu'un candidat.
 */
internal fun CoachBoard.avoidableRectangleMore(only: Tactic?): CoachStep? {
    if (!uniqueness) return null
    val givens = givens ?: return null
    /** Les chiffres que cette case a, ou peut encore avoir. */
    fun possible(c: Int) = if (values[c] == 0) cand[c] else Sudoku.bit(values[c])
    for ((tactic, type) in listOf(Tactic.AVOIDABLE_RECTANGLE_2 to 2, Tactic.AVOIDABLE_RECTANGLE_3 to 3)) {
        if (only != null && only != tactic) continue
        for (r in rectangles) {
            var i = -1 // la première case remplie
            var n = 0
            for (j in 0 until 4) if (values[r[j]] != 0) { if (i < 0) i = j; n++ }
            if (n != 1 && n != 2 || r.any { givens[it] != 0 }) continue
            val a = values[r[i]]
            if (possible(r[3 - i]) and Sudoku.bit(a) == 0) continue
            // Les deux autres coins : 1 et 2 si la diagonale est 0-3, et l'inverse. Ils ont, ou peuvent encore avoir, b.
            val side = if (i == 0 || i == 3) 1 else 0
            val both = possible(r[side]) and possible(r[3 - side]) and Sudoku.bit(a).inv()
            if (both == 0) continue
            val filled = r.filter { values[it] != 0 }
            val open = r.filter { values[it] == 0 }
            val diagonal = listOf(r[i], r[3 - i])
            val other = listOf(r[side], r[3 - side])
            for (b in Sudoku.digits(both)) {
                val mask = Sudoku.bit(a) or Sudoku.bit(b)
                val roof = open.filter { cand[it] and mask.inv() != 0 }
                if (roof.size < 2 || (popcount(union(roof) and mask.inv()) == 1) != (type == 2)) continue
                val g = guardianResult(open, mask, type..type) ?: continue
                val holdA = diagonal.filter { values[it] == 0 }
                val holdB = other.filter { values[it] == 0 }
                val look = listOf(
                    Say("Les cases %1\$@ sont les coins d'un rectangle posé sur deux blocs seulement. Aucun de leurs chiffres n'était donné au départ.", Cells(r)),
                    if (filled.size == 1) Say("%1\$@ contient déjà le %2\$@.", Cell(filled[0]), Digit(a))
                    else if (holdA.isEmpty()) Say("%1\$@ contiennent déjà le %2\$@.", Cells(filled), Digit(a))
                    else Say("%1\$@ contient déjà le %2\$@, et %3\$@ le %4\$@.", Cell(filled[0]), Digit(a), Cell(filled[1]), Digit(b)),
                )
                val full = if (holdA.isEmpty()) Say("Le motif serait complet avec le %1\$@ en %2\$@.", Digit(b), Cells(holdB))
                else Say("Le motif serait complet avec le %1\$@ en %2\$@ et le %3\$@ en %4\$@.", Digit(a), Cells(holdA), Digit(b), Cells(holdB))
                val on = refs(open, mask)
                val guards = refs(roof, mask.inv())
                val done = refs(holdA, Sudoku.bit(a)) + refs(holdB, Sudoku.bit(b))
                val beats = listOf(
                    Beat(LOOK, look, Paint(cells = filled, otherCells = open, on = on, faded = guards)),
                    Beat(LOOK, full, paint = Paint(cells = filled, otherCells = open, on = done, faded = guards)),
                    Beat(WHY, Say("On pourrait alors échanger le %1\$@ et le %2\$@ dans les quatre cases sans toucher à un chiffre de départ : chaque ligne, colonne et bloc garderait les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible.", Digit(a), Digit(b)),
                        paint = Paint(cells = diagonal, otherCells = other, on = done, faded = guards)),
                )
                return CoachStep(tactic, eliminations = g.eliminations, beats = beats + guardianBeats(g, r) { mask },
                    overview = Paint(units = g.units, cells = r, otherCells = g.otherCells, on = on, off = refs(roof + g.otherCells, mask.inv())))
            }
        }
    }
    return null
}

// --- Rectangles étendus ---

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

/** Une forme étendue, prête pour la recherche : ses cases en tableau et en ensemble. */
private class RectangleShape(val cells: IntArray, val set: CellSet)

private val searchShapes: Map<Int, List<RectangleShape>> by lazy { extendedShapes.mapValues { (_, shapes) -> shapes.map { RectangleShape(it.toIntArray(), CellSet.of(it)) } } }

/** Les ensembles de k chiffres, dans l'ordre des masques. */
private val digitSets: Map<Int, IntArray> = (3..5).associateWith { k -> (1..Sudoku.ALL_DIGITS).filter { popcount(it) == k }.toIntArray() }

/** Types 3 et 4 du rectangle étendu à six cases. `extendedRectangle` trouve déjà tous les types 1 et 2. */
internal fun CoachBoard.extendedRectangleMore(only: Tactic?): CoachStep? =
    extended(3..3, listOf(Tactic.EXTENDED_RECTANGLE_4 to 4, Tactic.EXTENDED_RECTANGLE_3 to 3).filter { only == null || only == it.first })

/** Huit ou dix cases, tous les types. */
internal fun CoachBoard.largeRectangle(): CoachStep? = extended(4..5, listOf(1, 2, 4, 3).map { Tactic.LARGE_RECTANGLE to it })

private class Extended(val cells: List<Int>, val mask: Int, val roof: List<Int>, val extra: Int)

/**
 * Avec k chiffres, chaque rangée de k cases les a tous. Échange : les deux rangées, colonne par colonne. Chaque rangée
 * garde ses k chiffres, chaque colonne sa paire, chaque bloc aussi (les deux rangées traversent les mêmes blocs), et
 * deux cases d'une même colonne sont différentes : c'est bien un autre remplissage.
 * Source : https://www.sudokuwiki.org/Extended_Unique_Rectangles (deux rangées de trois ; la preuve vaut pour k).
 */
private fun CoachBoard.extended(sizes: IntRange, types: List<Pair<Tactic, Int>>): CoachStep? {
    if (!uniqueness) return null
    val found = ArrayList<Extended>()
    for (k in sizes) {
        val sets = digitSets.getValue(k)
        for (s in searchShapes.getValue(k)) {
            if (!s.set.isSubsetOf(empty)) continue
            val cells = s.cells
            var all = 0
            for (c in cells) all = all or cand[c]
            if (popcount(all) <= k) continue
            for (mask in sets) {
                if (mask and all.inv() != 0) continue
                var n = 0
                for (c in cells) {
                    if (cand[c] and mask == 0) { n = 99; break }
                    if (cand[c] and mask.inv() != 0) n++
                }
                if (n == 99) continue
                val extra = all and mask.inv()
                // Type 1 : une case. Type 2 : un chiffre. Type 4 : deux cases. Type 3 : cinq chiffres au plus, une zone.
                if (n > 2 && popcount(extra) != 1 && (n > k || popcount(extra) > 5)) continue
                val shape = cells.asList()
                found.add(Extended(shape, mask, shape.filter { cand[it] and mask.inv() != 0 }, extra))
            }
        }
    }
    for ((tactic, type) in types) for (f in found) {
        val fits = when (type) {
            1 -> f.roof.size == 1
            2 -> f.roof.size > 1 && popcount(f.extra) == 1
            4 -> f.roof.size == 2
            else -> f.roof.size > 1 && popcount(f.extra) in 2..5 && CellSet.of(f.roof).firstCommonUnit >= 0
        }
        if (!fits) continue
        val g = guardianResult(f.cells, f.mask, type..type) ?: continue
        if (!fillable(f.cells, f.mask)) continue
        val k = f.cells.size / 2
        val byRow = Sudoku.row(f.cells[0]) == Sudoku.row(f.cells[1])
        val lines = listOf(f.cells[0], f.cells[k]).map { if (byRow) Sudoku.row(it) else 9 + Sudoku.col(it) }
        val one = f.cells.take(k)
        val two = f.cells.drop(k)
        val on = refs(f.cells, f.mask)
        val guards = refs(f.roof, f.mask.inv())
        val beats = listOf(
            Beat(LOOK, Say("Dans %1\$@, les cases %2\$@ forment deux rangées de %3\$@ cases, face à face.", Zones(lines), Cells(f.cells), Count(k)),
                paint = Paint(units = lines, cells = one, otherCells = two)),
            Beat(LOOK, Say("Elles n'ont que les chiffres %1\$@, à part des candidats en plus en %2\$@.", Digits(digitList(f.mask)), Cells(f.roof)),
                paint = Paint(cells = f.cells, on = on, off = guards)),
            Beat(WHY, Say("Le motif serait complet si ces cases ne recevaient que ces %1\$@ chiffres. Chaque rangée les aurait alors tous. On pourrait échanger les deux rangées, case contre case : chaque ligne, colonne et bloc garderait les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible.", Count(k)),
                paint = Paint(cells = one, otherCells = two, on = on, faded = guards)),
        )
        return CoachStep(tactic, eliminations = g.eliminations, beats = beats + guardianBeats(g, f.cells) { f.mask },
            overview = Paint(units = g.units, cells = f.cells, otherCells = g.otherCells, on = on,
                off = guards + refs(g.otherCells.filter { it !in f.cells }, Sudoku.ALL_DIGITS)))
    }
    return null
}

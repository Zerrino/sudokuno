package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.CandidateRef
import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.LogicalSolver
import com.alexafer.sudokuno.kit.Placement
import com.alexafer.sudokuno.kit.Sudoku
import com.alexafer.sudokuno.kit.coach.Say.Arg.Cell
import com.alexafer.sudokuno.kit.coach.Say.Arg.Cells
import com.alexafer.sudokuno.kit.coach.Say.Arg.Color
import com.alexafer.sudokuno.kit.coach.Say.Arg.Count
import com.alexafer.sudokuno.kit.coach.Say.Arg.Digit
import com.alexafer.sudokuno.kit.coach.Say.Arg.Digits
import com.alexafer.sudokuno.kit.coach.Say.Arg.Zone
import com.alexafer.sudokuno.kit.coach.Say.Arg.Zones
import com.alexafer.sudokuno.kit.combinations
import com.alexafer.sudokuno.kit.forcingStep
import com.alexafer.sudokuno.kit.popcount
import com.alexafer.sudokuno.kit.skLoop

/*
 * Les techniques à motif : singletons, sous-ensembles, poissons, ailes, coloriage, Sue de Coq.
 * Chaque recherche rend le premier coup utile, avec son explication. Traduction de CoachPatterns.swift : l'ordre de
 * parcours fait partie du contrat.
 */

/** Les chiffres d'un masque, dans l'ordre croissant. */
internal fun digitList(mask: Int): List<Int> = Sudoku.digits(mask).asList()

internal fun lowestDigit(mask: Int): Int = Integer.numberOfTrailingZeros(mask) + 1

internal fun CoachBoard.refs(cells: CellSet, d: Int): List<CandidateRef> = cells.cells.map { CandidateRef(it, d) }

/** Les candidats de ces cases parmi ces chiffres. */
internal fun CoachBoard.refs(cells: List<Int>, mask: Int): List<CandidateRef> {
    val out = ArrayList<CandidateRef>()
    for (c in cells) for (d in Sudoku.digits(cand[c] and mask)) out.add(CandidateRef(c, d))
    return out
}

internal fun CoachBoard.inUnit(u: Int, d: Int): CellSet = places[d] and CellSet.units[u]

internal fun CoachBoard.union(cells: List<Int>): Int {
    var mask = 0
    for (c in cells) mask = mask or cand[c]
    return mask
}

/** Toutes les places du chiffre dans ces unités. */
private fun CoachBoard.inUnits(units: List<Int>, d: Int): CellSet = units.fold(CellSet.EMPTY) { acc, u -> acc or inUnit(u, d) }

// --- Singletons ---

internal fun CoachBoard.fullHouse(): CoachStep? {
    for (u in 0 until 27) {
        val rest = empty and CellSet.units[u]
        if (rest.count != 1) continue
        val c = rest.first
        if (popcount(cand[c]) != 1) continue
        val d = lowestDigit(cand[c])
        return CoachStep(Tactic.FULL_HOUSE, placements = listOf(Placement(c, d)),
            look = listOf(Say("Dans %1\$@, il ne reste qu'une case vide : %2\$@.", Zone(u), Cell(c))),
            why = listOf(Say("Une ligne, une colonne ou un bloc contient chaque chiffre de 1 à 9 une seule fois. Il ne manque ici que le %1\$@.", Digit(d))),
            paint = Paint(units = listOf(u), cells = listOf(c)))
    }
    return null
}

internal fun CoachBoard.hiddenSingle(units: IntRange, tactic: Tactic): CoachStep? {
    for (u in units) for (d in 1..9) {
        val spots = inUnit(u, d)
        if (spots.count != 1) continue
        val c = spots.first
        // Les chiffres déjà posés qui ferment les autres cases : ce que l'œil doit suivre.
        val blockers = ArrayList<Int>()
        var pencil = false
        for (other in (empty and CellSet.units[u]).cells) {
            if (other == c) continue
            val b = Sudoku.peers[other].firstOrNull { values[it] == d }
            if (b == null) pencil = true else if (b !in blockers) blockers.add(b)
        }
        blockers.sort()
        val why = ArrayList<Say>()
        if (blockers.isNotEmpty()) {
            why.add(Say("Le %1\$@ est déjà posé en %2\$@ : il est donc exclu des cases vides que ces chiffres voient dans %3\$@.", Digit(d), Cells(blockers), Zone(u)))
        }
        if (pencil) why.add(Say("Des étapes précédentes ont retiré le %1\$@ d'autres cases dans %2\$@.", Digit(d), Zone(u)))
        why.add(Say("Le %1\$@ doit bien aller quelque part dans %2\$@ : ce ne peut être qu'ici.", Digit(d), Zone(u)))
        return CoachStep(tactic, placements = listOf(Placement(c, d)),
            look = listOf(Say("Cherche la place du %1\$@ dans %2\$@ : il n'y en a qu'une, %3\$@.", Digit(d), Zone(u), Cell(c))),
            why = why, paint = Paint(units = listOf(u), cells = listOf(c), otherCells = blockers))
    }
    return null
}

internal fun CoachBoard.nakedSingle(): CoachStep? {
    for (c in empty.cells) {
        if (popcount(cand[c]) != 1) continue
        val d = lowestDigit(cand[c])
        var seen = 0
        for (p in Sudoku.peers[c]) if (values[p] != 0) seen = seen or Sudoku.bit(values[p])
        val crossed = digitList(Sudoku.ALL_DIGITS and seen.inv() and cand[c].inv())
        val why = arrayListOf(Say("Sa ligne, sa colonne et son bloc contiennent déjà : %1\$@.", Digits(digitList(seen))))
        if (crossed.isNotEmpty()) why.add(Say("Des étapes précédentes ont déjà retiré de cette case : %1\$@.", Digits(crossed)))
        return CoachStep(Tactic.NAKED_SINGLE, placements = listOf(Placement(c, d)),
            look = listOf(Say("Regarde la case %1\$@ : un seul chiffre y est encore possible, le %2\$@.", Cell(c), Digit(d))),
            why = why, paint = Paint(units = Sudoku.unitsOfCell[c].toList(), cells = listOf(c)))
    }
    return null
}

// --- Intersections et sous-ensembles ---

internal fun CoachBoard.lockedCandidates(units: IntRange, tactic: Tactic): CoachStep? {
    for (u in units) for (d in 1..9) {
        val spots = inUnit(u, d)
        if (spots.count < 2) continue
        for (other in spots.commonUnits) {
            if (other == u) continue
            val elim = inUnit(other, d) - spots
            if (elim.isEmpty) continue
            return CoachStep(tactic, eliminations = refs(elim, d),
                look = listOf(Say("Dans %1\$@, le %2\$@ ne peut aller qu'en %3\$@. Ces cases sont aussi toutes dans %4\$@.", Zone(u), Digit(d), Cells(spots.cells), Zone(other))),
                why = listOf(Say("L'une d'elles contiendra le %1\$@ : c'est obligatoire pour remplir %2\$@. Ce %1\$@ sera donc aussi celui qu'il faut dans %3\$@, qui ne peut pas en recevoir un deuxième.", Digit(d), Zone(u), Zone(other))),
                paint = Paint(units = listOf(u, other), cells = spots.cells, on = refs(spots, d)))
        }
    }
    return null
}

/** Paire ou triplet nu dans un bloc ET une ligne à la fois : il nettoie les deux. */
internal fun CoachBoard.lockedSubset(n: Int): CoachStep? {
    for (b in 18 until 27) for (line in 0 until 18) {
        val pool = (empty and CellSet.units[b] and CellSet.units[line]).cells.filter { popcount(cand[it]) <= n }
        if (pool.size < n) continue
        for (combo in combinations(pool, n)) {
            val mask = union(combo)
            if (popcount(mask) != n) continue
            val set = CellSet.of(combo)
            val inBox = refs(((empty and CellSet.units[b]) - set).cells, mask)
            val inLine = refs(((empty and CellSet.units[line]) - set).cells, mask)
            if (inBox.isEmpty() || inLine.isEmpty()) continue
            return CoachStep(if (n == 2) Tactic.LOCKED_PAIR else Tactic.LOCKED_TRIPLE, eliminations = (inBox + inLine).distinct(),
                look = listOf(Say("Les cases %1\$@ ne contiennent à elles toutes que les chiffres %2\$@. Elles sont à la fois dans %3\$@ et dans %4\$@.", Cells(combo), Digits(digitList(mask)), Zone(b), Zone(line))),
                why = listOf(Say("Il y a autant de chiffres que de cases : ces chiffres les occupent toutes, dans un ordre encore inconnu. Ils ne peuvent plus aller ailleurs, ni dans %1\$@, ni dans %2\$@.", Zone(b), Zone(line))),
                paint = Paint(units = listOf(b, line), cells = combo, on = refs(combo, mask)))
        }
    }
    return null
}

internal fun CoachBoard.nakedSubset(n: Int, tactic: Tactic): CoachStep? {
    for (u in 0 until 27) {
        val free = (empty and CellSet.units[u]).cells
        if (free.size <= n) continue
        for (combo in combinations(free.filter { popcount(cand[it]) <= n }, n)) {
            val mask = union(combo)
            if (popcount(mask) != n) continue
            val elim = refs(free.filter { it !in combo }, mask)
            if (elim.isEmpty()) continue
            return CoachStep(tactic, eliminations = elim,
                look = listOf(Say("Dans %1\$@, les %2\$@ cases %3\$@ ne contiennent à elles toutes que les chiffres %4\$@.", Zone(u), Count(n), Cells(combo), Digits(digitList(mask)))),
                why = listOf(Say("Il y a autant de chiffres que de cases : ces chiffres les occupent toutes, dans un ordre encore inconnu. Aucune autre case dans %1\$@ ne peut donc les recevoir.", Zone(u))),
                paint = Paint(units = listOf(u), cells = combo, on = refs(combo, mask)))
        }
    }
    return null
}

internal fun CoachBoard.hiddenSubset(n: Int, tactic: Tactic): CoachStep? {
    for (u in 0 until 27) {
        val digits = (1..9).filter { inUnit(u, it).count in 1..n }
        if (digits.size < n) continue
        for (combo in combinations(digits, n)) {
            val cells = combo.fold(CellSet.EMPTY) { acc, d -> acc or inUnit(u, d) }
            if (cells.count != n) continue
            val keep = combo.fold(0) { acc, d -> acc or Sudoku.bit(d) }
            val elim = refs(cells.cells, keep.inv())
            if (elim.isEmpty()) continue
            return CoachStep(tactic, eliminations = elim,
                look = listOf(Say("Dans %1\$@, les chiffres %2\$@ n'ont de place que dans les %3\$@ cases %4\$@.", Zone(u), Digits(combo), Count(n), Cells(cells.cells))),
                why = listOf(Say("Chacun de ces chiffres doit aller quelque part, et il y a exactement autant de cases que de chiffres : ces cases leur sont réservées. Tout autre candidat y est impossible.")),
                paint = Paint(units = listOf(u), cells = cells.cells, on = refs(cells.cells, keep)))
        }
    }
    return null
}

// --- Poissons ---

private val rows = 0 until 9
private val columns = 9 until 18
private val boxes = 18 until 27
private const val BOX_BITS = 0x1FF shl 18

/** Toutes les façons de choisir `n` unités de couverture, avec les cases couvertes. Tableaux plats : parcourus des millions de fois. */
internal class Covers(units: List<Int>, n: Int) {
    private val combos = combinations(units, n)
    val size = combos.size
    /** Un bit par unité. */
    val mask = IntArray(size) { i -> combos[i].fold(0) { acc, u -> acc or (1 shl u) } }
    val lo = LongArray(size) { i -> combos[i].fold(0L) { acc, u -> acc or CellSet.units[u].lo } }
    val hi = LongArray(size) { i -> combos[i].fold(0L) { acc, u -> acc or CellSet.units[u].hi } }
    fun units(i: Int): List<Int> = combos[i]
    fun cells(i: Int) = CellSet(lo[i], hi[i])
}

internal fun CoachBoard.fish(n: Int): CoachStep? {
    for (d in 1..9) for (byRow in listOf(true, false)) {
        val lines = (if (byRow) rows else columns).filter { inUnit(it, d).count in 2..n }
        if (lines.size < n) continue
        for (combo in combinations(lines, n)) {
            val cells = inUnits(combo, d)
            val covers = (if (byRow) columns else rows).filter { !(cells and CellSet.units[it]).isEmpty }
            if (covers.size != n) continue
            val elim = inUnits(covers, d) - cells
            if (elim.isEmpty) continue
            val tactic = when (n) { 2 -> Tactic.X_WING; 3 -> Tactic.SWORDFISH; else -> Tactic.JELLYFISH }
            return CoachStep(tactic, eliminations = refs(elim, d),
                look = listOf(Say("Ne regarde que le %1\$@. Dans %2\$@, toutes ses places tombent dans %3\$@.", Digit(d), Zones(combo), Zones(covers))),
                why = listOf(Say("Il faut %1\$@ fois le %2\$@ dans %3\$@ : une fois dans chacune. Deux %2\$@ ne peuvent partager ni une ligne ni une colonne, donc %4\$@ reçoivent chacune un de ces %2\$@ et n'en acceptent pas d'autre.", Count(n), Digit(d), Zones(combo), Zones(covers))),
                paint = Paint(units = combo + covers, cells = cells.cells, on = refs(cells, d)))
        }
    }
    return null
}

internal fun CoachBoard.finnedFish(n: Int, sashimi: Boolean): CoachStep? {
    val tactic = when (n) {
        2 -> if (sashimi) Tactic.SASHIMI_X_WING else Tactic.FINNED_X_WING
        3 -> if (sashimi) Tactic.SASHIMI_SWORDFISH else Tactic.FINNED_SWORDFISH
        else -> if (sashimi) Tactic.SASHIMI_JELLYFISH else Tactic.FINNED_JELLYFISH
    }
    for (d in 1..9) for (byRow in listOf(true, false)) {
        val lines = (if (byRow) rows else columns).filter { inUnit(it, d).count in 1..n + 2 }
        val crossing = (if (byRow) columns else rows).filter { !inUnit(it, d).isEmpty }
        if (lines.size < n || crossing.size <= n) continue
        val covers = Covers(crossing, n)
        for (combo in combinations(lines, n)) {
            val spots = Array(n) { inUnit(combo[it], d) }
            val cells = inUnits(combo, d)
            search@ for (k in 0 until covers.size) {
                val finLo = cells.lo and covers.lo[k].inv()
                val finHi = cells.hi and covers.hi[k].inv()
                if (finLo or finHi == 0L) continue
                // La nageoire tient dans un seul bloc.
                val box = CellSet.units[18 + Sudoku.box(if (finLo != 0L) java.lang.Long.numberOfTrailingZeros(finLo) else 64 + java.lang.Long.numberOfTrailingZeros(finHi))]
                if ((finLo and box.lo.inv()) or (finHi and box.hi.inv()) != 0L) continue
                // Chaque ligne de base garde au moins une place dans la grille du poisson ; une seule : sashimi.
                var alone = false
                for (s in spots) {
                    val body = java.lang.Long.bitCount(s.lo and covers.lo[k]) + java.lang.Long.bitCount(s.hi and covers.hi[k])
                    if (body == 0) continue@search
                    if (body == 1) alone = true
                }
                if (alone != sashimi) continue
                val fins = CellSet(finLo, finHi)
                val elim = ((places[d] and covers.cells(k)) - cells) and fins.seenByAll
                if (elim.isEmpty) continue
                val shape = cells - fins
                val cover = covers.units(k)
                val look = arrayListOf(
                    Say("Ne regarde que le %1\$@. Dans %2\$@, presque toutes ses places tombent dans %3\$@.", Digit(d), Zones(combo), Zones(cover)),
                    Say("Seule exception, la nageoire : %1\$@.", Cells(fins.cells)),
                )
                if (sashimi) look.add(Say("Une des unités de départ n'y a plus qu'une seule place : c'est la forme dite sashimi. Le raisonnement ne change pas."))
                return CoachStep(tactic, eliminations = refs(elim, d), look = look,
                    why = listOf(
                        Say("Premier cas : le %1\$@ n'est pas dans la nageoire. Le motif est alors complet, et le %1\$@ disparaît des autres cases dans %2\$@.", Digit(d), Zones(cover)),
                        Say("Second cas : le %1\$@ est dans la nageoire. Il disparaît alors de toutes les cases que la nageoire voit.", Digit(d)),
                        Say("Une case concernée dans les deux cas perd le %1\$@ quoi qu'il arrive.", Digit(d)),
                    ),
                    paint = Paint(units = combo + cover, cells = shape.cells, otherCells = fins.cells, on = refs(shape, d), off = refs(fins, d)))
            }
        }
    }
    return null
}

/** Poisson de taille 2 ou 3 dont une unité au moins est un bloc, avec ou sans nageoire. */
internal fun CoachBoard.frankenFish(): CoachStep? {
    for (n in 2..3) for (d in 1..9) for (byRow in listOf(true, false)) {
        val bases = ((if (byRow) rows else columns) + boxes).filter { inUnit(it, d).count in 2..6 }
        val covers = Covers(((if (byRow) columns else rows) + boxes).filter { !inUnit(it, d).isEmpty }, n)
        for (combo in combinations(bases, n)) {
            val cells = inUnits(combo, d)
            // Unités de base sans case commune : n chiffres distincts à placer.
            if (combo.sumOf { inUnit(it, d).count } != cells.count) continue
            val base = combo.fold(0) { acc, u -> acc or (1 shl u) }
            for (k in 0 until covers.size) {
                if ((base or covers.mask[k]) and BOX_BITS == 0 || base and covers.mask[k] != 0) continue
                val finLo = cells.lo and covers.lo[k].inv()
                val finHi = cells.hi and covers.hi[k].inv()
                if (java.lang.Long.bitCount(finLo) + java.lang.Long.bitCount(finHi) > 3) continue
                val outLo = places[d].lo and covers.lo[k] and cells.lo.inv()
                val outHi = places[d].hi and covers.hi[k] and cells.hi.inv()
                if (outLo or outHi == 0L) continue
                val fins = CellSet(finLo, finHi)
                var elim = CellSet(outLo, outHi)
                if (!fins.isEmpty) elim = elim and fins.seenByAll
                if (elim.isEmpty) continue
                val cover = covers.units(k)
                val look = arrayListOf(Say("Ne regarde que le %1\$@, dans %2\$@ zones sans case commune : %3\$@. Ses places tombent dans %2\$@ autres zones : %4\$@.", Digit(d), Count(n), Zones(combo), Zones(cover)))
                val why = arrayListOf(Say("Ces %1\$@ zones demandent chacune un %2\$@, et chaque zone qui les couvre ne peut en recevoir qu'un. Celles-ci ont donc toutes le leur, et n'en acceptent pas d'autre.", Count(n), Digit(d)))
                if (!fins.isEmpty) {
                    look.add(Say("Seule exception, la nageoire : %1\$@.", Cells(fins.cells)))
                    why.add(Say("Si le %1\$@ est plutôt dans la nageoire, il disparaît des cases qu'elle voit. Une case concernée dans les deux cas perd le %1\$@ quoi qu'il arrive.", Digit(d)))
                }
                val shape = cells - fins
                return CoachStep(Tactic.FRANKEN_SWORDFISH, eliminations = refs(elim, d), look = look, why = why,
                    paint = Paint(units = combo + cover, cells = shape.cells, otherCells = fins.cells, on = refs(shape, d), off = refs(fins, d)))
            }
        }
    }
    return null
}

// --- Ailes ---

internal fun CoachBoard.xyWing(): CoachStep? {
    for (p in bivalue) {
        val xy = digitList(cand[p])
        val wings = bivalue.filter { Sudoku.sees(it, p) }
        for (a in wings) {
            if (cand[a] and cand[p] != Sudoku.bit(xy[0])) continue
            val zMask = cand[a] and cand[p].inv()
            val z = lowestDigit(zMask)
            for (b in wings) {
                if (cand[b] != (Sudoku.bit(xy[1]) or zMask)) continue
                val elim = places[z] and CellSet.peers[a] and CellSet.peers[b]
                if (elim.isEmpty) continue
                return CoachStep(Tactic.XY_WING, eliminations = refs(elim, z),
                    look = listOf(Say("Trois cases à deux candidats. Le pivot %1\$@ (%2\$@) voit les deux ailes : %3\$@ (%4\$@) et %5\$@ (%6\$@).", Cell(p), Digits(xy), Cell(a), Digits(digitList(cand[a])), Cell(b), Digits(digitList(cand[b])))),
                    why = listOf(
                        Say("Si %1\$@ contient le %2\$@, alors %3\$@ ne peut plus l'avoir et prend le %4\$@.", Cell(p), Digit(xy[0]), Cell(a), Digit(z)),
                        Say("Si %1\$@ contient le %2\$@, alors %3\$@ ne peut plus l'avoir et prend le %4\$@.", Cell(p), Digit(xy[1]), Cell(b), Digit(z)),
                        Say("Dans les deux cas, l'une des ailes contient le %1\$@ : une case qui voit les deux ailes ne peut pas l'avoir.", Digit(z)),
                    ),
                    paint = Paint(cells = listOf(p), otherCells = listOf(a, b), on = listOf(CandidateRef(a, z), CandidateRef(b, z)),
                        off = xy.map { CandidateRef(p, it) } + listOf(CandidateRef(a, xy[0]), CandidateRef(b, xy[1]))))
            }
        }
    }
    return null
}

internal fun CoachBoard.xyzWing(): CoachStep? {
    for (p in empty.cells) {
        if (popcount(cand[p]) != 3) continue
        val wings = bivalue.filter { Sudoku.sees(it, p) && cand[it] and cand[p].inv() == 0 }
        for (pair in combinations(wings, 2)) {
            val (a, b) = pair
            if (cand[a] == cand[b]) continue
            val zMask = cand[a] and cand[b]
            val z = lowestDigit(zMask)
            val trio = listOf(p, a, b)
            val elim = places[z] and CellSet.of(trio).seenByAll
            if (elim.isEmpty) continue
            val x = lowestDigit(cand[a] and zMask.inv())
            val y = lowestDigit(cand[b] and zMask.inv())
            return CoachStep(Tactic.XYZ_WING, eliminations = refs(elim, z),
                look = listOf(Say("Le pivot %1\$@ (%2\$@) voit deux ailes : %3\$@ (%4\$@) et %5\$@ (%6\$@). Les trois cases ont le %7\$@ en commun.", Cell(p), Digits(digitList(cand[p])), Cell(a), Digits(digitList(cand[a])), Cell(b), Digits(digitList(cand[b])), Digit(z))),
                why = listOf(
                    Say("Si %1\$@ contient le %2\$@, alors %3\$@ ne peut plus l'avoir et prend le %4\$@.", Cell(p), Digit(x), Cell(a), Digit(z)),
                    Say("Si %1\$@ contient le %2\$@, alors %3\$@ ne peut plus l'avoir et prend le %4\$@.", Cell(p), Digit(y), Cell(b), Digit(z)),
                    Say("Sinon, %1\$@ contient lui-même le %2\$@. L'une des trois cases a donc toujours le %2\$@ : une case qui voit les trois ne peut pas l'avoir.", Cell(p), Digit(z)),
                ),
                paint = Paint(cells = listOf(p), otherCells = pair, on = trio.map { CandidateRef(it, z) },
                    off = listOf(CandidateRef(p, x), CandidateRef(p, y), CandidateRef(a, x), CandidateRef(b, y))))
        }
    }
    return null
}

internal fun CoachBoard.wWing(): CoachStep? {
    for (i in bivalue.indices) for (j in i + 1 until bivalue.size) {
        val a = bivalue[i]
        val b = bivalue[j]
        if (cand[a] != cand[b]) continue
        val ds = digitList(cand[a])
        for (swap in 0..1) {
            val x = ds[swap]
            val z = ds[1 - swap]
            val elim = places[z] and CellSet.peers[a] and CellSet.peers[b]
            if (elim.isEmpty) continue
            for (u in 0 until 27) {
                val places = inUnit(u, x)
                if (places.count != 2 || a in places || b in places) continue
                val spots = places.cells
                for (turn in 0..1) {
                    val p = spots[turn]
                    val q = spots[1 - turn]
                    if (!Sudoku.sees(a, p) || !Sudoku.sees(b, q)) continue
                    return CoachStep(Tactic.W_WING, eliminations = refs(elim, z),
                        look = listOf(
                            Say("Les cases %1\$@ et %2\$@ ont les deux mêmes candidats : %3\$@.", Cell(a), Cell(b), Digits(ds)),
                            Say("Dans %1\$@, le %2\$@ n'a que deux places : %3\$@, vue par %4\$@, et %5\$@, vue par %6\$@.", Zone(u), Digit(x), Cell(p), Cell(a), Cell(q), Cell(b)),
                        ),
                        why = listOf(
                            Say("Le %1\$@ est forcément en %2\$@ ou en %3\$@. Il interdit alors le %1\$@ à %4\$@ ou à %5\$@, et cette case prend le %6\$@.", Digit(x), Cell(p), Cell(q), Cell(a), Cell(b), Digit(z)),
                            Say("L'une des deux cases contient donc toujours le %1\$@ : une case qui voit les deux ne peut pas l'avoir.", Digit(z)),
                        ),
                        paint = Paint(units = listOf(u), cells = listOf(a, b), otherCells = listOf(p, q),
                            on = listOf(CandidateRef(a, z), CandidateRef(b, z)),
                            off = listOf(a, p, q, b).map { CandidateRef(it, x) }))
                }
            }
        }
    }
    return null
}

// --- Coloriage ---

/**
 * Coloriage simple (un chiffre, `multiDigit` = false) ou Méduse 3D (tous les chiffres).
 * Les candidats reliés par des liens forts prennent deux couleurs alternées : l'une est entièrement vraie, l'autre
 * entièrement fausse. Un candidat est numéroté `case * 9 + chiffre - 1`.
 */
internal fun CoachBoard.coloring(multiDigit: Boolean): CoachStep? {
    fun ref(k: Int) = CandidateRef(k / 9, k % 9 + 1)
    val tactic = if (multiDigit) Tactic.MEDUSA else Tactic.SIMPLE_COLORING
    val done = BooleanArray(729)
    val color = IntArray(729)
    val queue = IntArray(729)
    val mates = IntArray(4)
    for (first in 1..9) for (startCell in places[first].cells) {
        val start = startCell * 9 + first - 1
        if (done[start]) continue
        color.fill(-1)
        color[start] = 0
        var size = 0
        queue[size++] = start
        var head = 0
        while (head < size) {
            val k = queue[head++]
            val c = k / 9
            val d = k % 9 + 1
            var n = 0
            for (u in Sudoku.unitsOfCell[c]) {
                val spots = inUnit(u, d)
                if (spots.count == 2) mates[n++] = (spots - CellSet.single(c)).first * 9 + d - 1
            }
            if (multiDigit && popcount(cand[c]) == 2) mates[n++] = c * 9 + Integer.numberOfTrailingZeros(cand[c] and Sudoku.bit(d).inv())
            for (i in 0 until n) {
                val m = mates[i]
                if (color[m] < 0) { color[m] = 1 - color[k]; queue[size++] = m }
            }
        }
        for (i in 0 until size) done[queue[i]] = true
        if (size < 4) continue

        val group = queue.copyOf(size)
        val sides = List(2) { side -> group.filter { color[it] == side }.sorted() }
        val colored = CellSet.of(group.map { it / 9 })
        val paint = Paint(cells = colored.cells, on = sides[0].map(::ref), off = sides[1].map(::ref))
        val look = if (multiDigit) {
            Say("Colorie les candidats de proche en proche, en alternant deux couleurs : d'une place à l'autre quand un chiffre n'en a que deux dans une ligne, une colonne ou un bloc, et d'un candidat à l'autre quand une case n'en a que deux.")
        } else {
            Say("Ne regarde que le %1\$@. Quand il n'a que deux places dans une ligne, une colonne ou un bloc, l'une est bonne et l'autre non : colorie-les de deux couleurs, de proche en proche.", Digit(first))
        }
        val rule = Say("Une des deux couleurs est entièrement juste, et l'autre entièrement fausse.")

        // Une couleur se contredit : elle est fausse partout.
        for (side in 0..1) {
            val clash = clash(sides[side], side, colored) ?: continue
            return CoachStep(tactic, eliminations = sides[side].map(::ref), look = listOf(look), why = listOf(rule, clash), paint = paint)
        }

        // Un candidat gêné par les deux couleurs est faux dans tous les cas.
        val elim = ArrayList<CandidateRef>()
        var cellCase = false
        for (d in 1..9) for (c in places[d].cells) {
            if (color[c * 9 + d - 1] >= 0) continue
            val hit = sides.all { side -> side.any { k -> k / 9 == c || (k % 9 + 1 == d && Sudoku.sees(k / 9, c)) } }
            if (!hit) continue
            elim.add(CandidateRef(c, d))
            if (c in colored) cellCase = true
        }
        if (elim.isNotEmpty()) {
            val why = arrayListOf(rule, Say("Un candidat qui voit le même chiffre dans les deux couleurs est donc impossible : quelle que soit la bonne couleur, il est exclu."))
            if (cellCase) why.add(Say("De même, dans une case déjà coloriée, la couleur occupe la case si elle est juste ; si c'est l'autre qui est juste, elle exclut aussi ce candidat."))
            return CoachStep(tactic, eliminations = elim, look = listOf(look), why = why, paint = paint)
        }
    }
    return null
}

/** Pourquoi cette couleur ne peut pas être la bonne, ou `null`. */
private fun CoachBoard.clash(mine: List<Int>, side: Int, colored: CellSet): Say? {
    for (i in mine.indices) for (j in i + 1 until mine.size) {
        val a = mine[i] / 9
        val b = mine[j] / 9
        val da = mine[i] % 9 + 1
        val db = mine[j] % 9 + 1
        if (a == b) {
            return Say("Mais la case %1\$@ porte deux fois la même couleur, sur le %2\$@ et sur le %3\$@ : elle ne peut pas contenir les deux. La couleur %4\$@ est donc fausse partout.", Cell(a), Digit(da), Digit(db), Color(side))
        }
        if (da == db && Sudoku.sees(a, b)) {
            return Say("Mais %1\$@ et %2\$@ se voient et portent la même couleur : le %3\$@ ne peut pas être dans les deux. La couleur %4\$@ est donc fausse partout.", Cell(a), Cell(b), Digit(da), Color(side))
        }
    }
    // `hit[d]` : cases qui voient un d de cette couleur.
    val hit = Array(10) { CellSet.EMPTY }
    for (k in mine) hit[k % 9 + 1] = hit[k % 9 + 1] or CellSet.peers[k / 9]
    for (c in (empty - colored).cells) {
        if (Sudoku.digits(cand[c]).all { c in hit[it] }) {
            return Say("Mais si la couleur %2\$@ était juste, la case %1\$@ perdrait tous ses candidats. Cette couleur est donc fausse partout.", Cell(c), Color(side))
        }
    }
    return null
}

/** Paires à distance : des cases aux deux mêmes candidats, reliées de proche en proche. */
internal fun CoachBoard.remotePair(): CoachStep? {
    for (start in bivalue) {
        val same = bivalue.filter { cand[it] == cand[start] }
        if (same.size < 4) continue
        val parent = IntArray(81) { -2 } // -2 : pas encore atteinte
        val depth = IntArray(81)
        parent[start] = -1
        val queue = arrayListOf(start)
        var head = 0
        while (head < queue.size) {
            val c = queue[head++]
            if (depth[c] >= 3 && depth[c] % 2 == 1) {
                val elim = refs(((empty and CellSet.peers[start] and CellSet.peers[c]) - CellSet.of(same)).cells, cand[start])
                if (elim.isNotEmpty()) {
                    val path = ArrayList<Int>()
                    var t = c
                    while (t >= 0) { path.add(t); t = parent[t] }
                    path.reverse()
                    val ds = digitList(cand[start])
                    return CoachStep(Tactic.REMOTE_PAIR, eliminations = elim,
                        look = listOf(Say("Les cases %1\$@ ont toutes les deux mêmes candidats, %2\$@, et chacune voit la suivante.", Cells(path), Digits(ds))),
                        why = listOf(
                            Say("Deux cases voisines dans cette suite ont forcément des chiffres différents : ils alternent d'un bout à l'autre."),
                            Say("Les deux bouts, %1\$@ et %2\$@, sont donc différents : à eux deux, ils prennent le %3\$@ et le %4\$@. Une case qui les voit tous les deux ne peut avoir ni l'un ni l'autre.", Cell(start), Cell(c), Digit(ds[0]), Digit(ds[1])),
                        ),
                        paint = Paint(cells = path, on = path.mapIndexed { i, x -> CandidateRef(x, ds[i % 2]) }, off = path.mapIndexed { i, x -> CandidateRef(x, ds[1 - i % 2]) }))
                }
            }
            for (n in same) if (parent[n] == -2 && Sudoku.sees(n, c)) { parent[n] = c; depth[n] = depth[c] + 1; queue.add(n) }
        }
    }
    return null
}

// --- Sue de Coq ---

/** À l'intersection d'une ligne et d'un bloc : N cases qui contiennent exactement N chiffres, chacun une seule fois. */
internal fun CoachBoard.sueDeCoq(): CoachStep? {
    for (b in 18 until 27) for (line in 0 until 18) {
        val cross = (empty and CellSet.units[b] and CellSet.units[line]).cells
        if (cross.size < 2) continue
        val lineRest = ((empty and CellSet.units[line]) - CellSet.units[b]).cells
        val boxRest = ((empty and CellSet.units[b]) - CellSet.units[line]).cells
        // De 1 à 4 cases ajoutées de chaque côté, les plus petits groupes d'abord.
        val aSide = (1..minOf(4, lineRest.size)).flatMap { combinations(lineRest, it) }
        val qSide = (1..minOf(4, boxRest.size)).flatMap { combinations(boxRest, it) }
        val aMasks = IntArray(aSide.size) { union(aSide[it]) }
        val qMasks = IntArray(qSide.size) { union(qSide[it]) }
        for (n in 2..cross.size) for (core in combinations(cross, n)) {
            val coreMask = union(core)
            if (popcount(coreMask) < n + 2) continue
            for (ai in aSide.indices) {
                val a = aSide[ai]
                val am = aMasks[ai]
                if (popcount(am and coreMask.inv()) >= a.size) continue
                for (qi in qSide.indices) {
                    val q = qSide[qi]
                    val qm = qMasks[qi]
                    val mask = coreMask or am or qm
                    val total = n + a.size + q.size
                    if (am and qm != 0 || popcount(mask) != total) continue
                    val used = CellSet.of(core + a + q)
                    val elim = (refs(((empty and CellSet.units[line]) - used).cells, mask and qm.inv()) +
                        refs(((empty and CellSet.units[b]) - used).cells, mask and am.inv())).distinct()
                    if (elim.isEmpty()) continue
                    return CoachStep(Tactic.SUE_DE_COQ, eliminations = elim,
                        look = listOf(
                            Say("Prends les cases %3\$@, communes à deux zones : %1\$@ et %2\$@. Ajoute %4\$@ pour la première, et %5\$@ pour la seconde.", Zone(line), Zone(b), Cells(core), Cells(a), Cells(q)),
                            Say("Ces %1\$@ cases ne contiennent à elles toutes que %1\$@ chiffres : %2\$@.", Count(total), Digits(digitList(mask))),
                        ),
                        why = listOf(
                            Say("Aucun de ces chiffres ne peut y figurer deux fois : les cases ajoutées de part et d'autre (%1\$@ d'un côté, %2\$@ de l'autre) n'ont aucun chiffre en commun. Chaque chiffre est donc utilisé exactement une fois.", Digits(digitList(am)), Digits(digitList(qm))),
                            Say("Ceux qui tombent forcément dans %1\$@ y sont exclus des autres cases. Même chose dans %2\$@.", Zone(line), Zone(b)),
                        ),
                        paint = Paint(units = listOf(line, b), cells = core, otherCells = a + q, on = refs(core + a, mask and qm.inv()), off = refs(core + q, qm)))
                }
            }
        }
    }
    return null
}

// --- Motifs repris du moteur d'origine ---

/** Le solveur d'origine, placé dans l'état exact de cette grille. Ne sert jamais au classement. */
private fun CoachBoard.originalSolver(): LogicalSolver {
    val s = LogicalSolver(Grid(values))
    for (c in 0 until 81) s.restrict(c, cand[c])
    return s
}

internal fun CoachBoard.skLoopStep(): CoachStep? {
    val s = originalSolver().skLoop() ?: return null
    val look = arrayListOf(Say("Les quatre cases %1\$@ forment un rectangle sur quatre blocs. Autour d'elles, %2\$@ cases vides voisines forment une boucle fermée.", Cells(s.pivots), Count(s.focus.size)))
    for (l in s.loop) look.add(Say("Dans %1\$@, la boucle partage les chiffres %2\$@.", Zone(l.unit), Digits(l.digits)))
    val on = ArrayList<CandidateRef>()
    val off = ArrayList<CandidateRef>()
    s.loop.forEachIndexed { i, l ->
        val mask = l.digits.fold(0) { acc, d -> acc or Sudoku.bit(d) }
        val r = refs(s.focus.filter { l.unit in Sudoku.unitsOfCell[it] }, mask)
        if (i % 2 == 0) on.addAll(r) else off.addAll(r)
    }
    return CoachStep(Tactic.SK_LOOP, eliminations = s.eliminations, look = look,
        why = listOf(
            Say("Compte : la boucle a %1\$@ cases et ne dispose que de %1\$@ chiffres en tout. Chaque lien doit donc utiliser tous les siens, sinon une case resterait vide.", Count(s.focus.size)),
            Say("Les chiffres de chaque lien sont ainsi réservés à la boucle, dans leur ligne, leur colonne ou leur bloc."),
        ),
        paint = Paint(cells = s.focus, otherCells = s.pivots, on = on, off = off))
}

internal fun CoachBoard.proofStep(solution: Grid, nested: Boolean): CoachStep? {
    val s = originalSolver().forcingStep(solution, nested) ?: return null
    val proof = s.proof ?: return null
    val a = proof.assumption
    return CoachStep(if (proof.isNested) Tactic.FORCING_NET else Tactic.FORCING_CHAIN, eliminations = s.eliminations,
        look = listOf(Say("Aucun motif ne suffit ici : on raisonne par l'absurde. Suppose que %1\$@ contienne le %2\$@.", Cell(a.cell), Digit(a.digit))),
        why = listOf(Say("Déroule les conséquences obligatoires, coup après coup : on arrive à une impossibilité. L'hypothèse était donc fausse.")),
        paint = Paint(cells = listOf(a.cell))).also { it.proof = proof }
}

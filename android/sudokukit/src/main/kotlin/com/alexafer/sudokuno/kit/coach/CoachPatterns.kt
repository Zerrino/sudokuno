package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.CandidateRef
import com.alexafer.sudokuno.kit.ForcingProof
import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.LogicalSolver
import com.alexafer.sudokuno.kit.Placement
import com.alexafer.sudokuno.kit.Sudoku
import com.alexafer.sudokuno.kit.coach.Beat.Role.LOOK
import com.alexafer.sudokuno.kit.coach.Beat.Role.WHY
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
        val pencil = ArrayList<Int>()
        for (other in (empty and CellSet.units[u]).cells) {
            if (other == c) continue
            val b = Sudoku.peers[other].firstOrNull { values[it] == d }
            if (b == null) pencil.add(other) else if (b !in blockers) blockers.add(b)
        }
        blockers.sort()
        val paint = Paint(units = listOf(u), cells = listOf(c), otherCells = blockers)
        val beats = arrayListOf(Beat(LOOK, Say("Cherche la place du %1\$@ dans %2\$@ : il n'y en a qu'une, %3\$@.", Digit(d), Zone(u), Cell(c)), paint = Paint(units = listOf(u), cells = listOf(c))))
        if (blockers.isNotEmpty()) {
            beats.add(Beat(WHY, Say("Le %1\$@ est déjà posé en %2\$@ (en bleu). Un chiffre ne se répète ni sur une ligne, ni sur une colonne, ni dans un bloc : cela ferme d'autres cases vides dans %3\$@.", Digit(d), Cells(blockers), Zone(u)), paint = paint))
        }
        if (pencil.isNotEmpty()) {
            beats.add(Beat(WHY, Say("Dans %2\$@, le %1\$@ avait encore d'autres places : des étapes précédentes les ont éliminées.", Digit(d), Zone(u)),
                paint = Paint(units = listOf(u), cells = listOf(c), otherCells = pencil)))
        }
        return CoachStep(tactic, placements = listOf(Placement(c, d)), beats = beats, overview = paint,
            conclusion = listOf(Say("Il faut un %1\$@ dans %2\$@, et une seule case peut encore le recevoir : c'est la bonne.", Digit(d), Zone(u))))
    }
    return null
}

internal fun CoachBoard.nakedSingle(): CoachStep? {
    for (c in empty.cells) {
        if (popcount(cand[c]) != 1) continue
        val d = lowestDigit(cand[c])
        var seen = 0
        // Un exemplaire de chaque chiffre exclu suffit pour les compter sur la grille.
        val witnesses = ArrayList<Int>()
        for (p in Sudoku.peers[c]) if (values[p] != 0 && seen and Sudoku.bit(values[p]) == 0) { seen = seen or Sudoku.bit(values[p]); witnesses.add(p) }
        witnesses.sort()
        val crossed = digitList(Sudoku.ALL_DIGITS and seen.inv() and cand[c].inv())
        val alone = Paint(units = Sudoku.unitsOfCell[c].toList(), cells = listOf(c))
        val paint = alone.copy(otherCells = witnesses)
        val beats = arrayListOf(Beat(LOOK, Say("Regarde la case %1\$@ : un seul chiffre y est encore possible, le %2\$@.", Cell(c), Digit(d)), paint = alone))
        if (witnesses.isNotEmpty()) {
            beats.add(Beat(WHY, Say("À elles trois, sa ligne, sa colonne et son bloc contiennent déjà %1\$@ : tous ces chiffres sont exclus.", Digits(digitList(seen))), paint = paint))
        }
        if (crossed.isNotEmpty()) beats.add(Beat(WHY, Say("Des étapes précédentes ont déjà retiré de cette case : %1\$@.", Digits(crossed)), paint = alone))
        return CoachStep(Tactic.NAKED_SINGLE, placements = listOf(Placement(c, d)), beats = beats, overview = paint)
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
                look = listOf(Say("Dans %1\$@, le %2\$@ n'a que ces places : %3\$@. Elles sont aussi toutes dans %4\$@.", Zone(u), Digit(d), Cells(spots.cells), Zone(other))),
                why = listOf(Say("%2\$@ a besoin d'un %1\$@ : il sera dans une de ces cases. Il sera donc aussi dans %3\$@, qui n'en accepte qu'un. Les autres cases dans %3\$@ perdent le %1\$@.", Digit(d), Zone(u), Zone(other))),
                paint = Paint(units = listOf(u), cells = spots.cells, on = refs(spots, d), otherUnits = listOf(other)))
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
                look = listOf(Say("Les cases %1\$@ ne contiennent à elles toutes que les chiffres %2\$@. Elles sont à la fois dans %3\$@ et dans %4\$@.", Cells(combo), Digits(digitList(mask)), Zone(b), Zone(line))) + shareNote(combo, mask),
                why = listOf(Say("Il y a autant de chiffres que de cases, et deux de ces cases ne peuvent pas avoir le même chiffre : elles prennent tous ces chiffres. Ils ne peuvent plus aller ailleurs, ni dans %1\$@, ni dans %2\$@.", Zone(b), Zone(line))),
                paint = Paint(units = listOf(b), cells = combo, on = refs(combo, mask), otherUnits = listOf(line)))
        }
    }
    return null
}

/** Un triplet ou un quadruplet nu dont une case n'a pas tous les chiffres : c'est ce qui le fait manquer. */
private fun CoachBoard.shareNote(cells: List<Int>, mask: Int): List<Say> =
    if (cells.any { cand[it] != mask }) listOf(Say("Une case n'a pas besoin d'avoir tous ces chiffres : c'est leur total qui compte.")) else emptyList()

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
                look = listOf(Say("Dans %1\$@, les %2\$@ cases %3\$@ ne contiennent à elles toutes que les chiffres %4\$@.", Zone(u), Count(n), Cells(combo), Digits(digitList(mask)))) + shareNote(combo, mask),
                why = listOf(Say("Il y a autant de chiffres que de cases, et deux de ces cases ne peuvent pas avoir le même chiffre : elles prennent tous ces chiffres, dans un ordre encore inconnu. Aucune autre case dans %1\$@ ne peut donc les recevoir.", Zone(u))),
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
            val look = arrayListOf(Say("Dans %1\$@, les chiffres %2\$@ n'ont de place que dans les %3\$@ cases %4\$@.", Zone(u), Digits(combo), Count(n), Cells(cells.cells)))
            if (combo.any { inUnit(u, it).count < n }) look.add(Say("Un chiffre n'a pas besoin d'être possible dans toutes ces cases : c'est leur total qui compte."))
            return CoachStep(tactic, eliminations = elim, look = look,
                why = listOf(Say("Chacun de ces chiffres doit aller dans une de ces cases, et une case n'en reçoit qu'un. Il y a autant de cases que de chiffres : elles sont toutes prises, et tout autre candidat y est impossible.")),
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
            val look = arrayListOf(Say("Ne regarde que le %1\$@. Zones de départ : %2\$@. Toutes ses places y tombent dans les mêmes zones d'arrivée : %3\$@.", Digit(d), Zones(combo), Zones(covers)))
            if (cells.count < n * n) look.add(Say("Une zone de départ peut avoir moins de places : ce qui compte, c'est d'avoir %1\$@ zones d'arrivée en tout.", Count(n)))
            return CoachStep(tactic, eliminations = refs(elim, d), look = look,
                why = listOf(Say("Il faut un %2\$@ dans chacune des zones de départ (%3\$@) : cela en fait %1\$@. Ils vont tous dans %4\$@, soit %1\$@ zones qui n'en acceptent qu'un chacune. Chacune a donc le sien sur le motif, et ses autres cases perdent le %2\$@.", Count(n), Digit(d), Zones(combo), Zones(covers))),
                paint = Paint(units = combo, cells = cells.cells, on = refs(cells, d), otherUnits = covers))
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
                val paint = fishPaint(d, combo, cover, shape, fins)
                val look = arrayListOf(Beat(LOOK, finnedLook(d, combo, cover), finSay(fins), paint = paint))
                if (sashimi) {
                    // Le croisement sans candidat, qui fait croire que le motif est incomplet.
                    val covered = covers.cells(k)
                    val absent = combo.filter { (inUnit(it, d) and covered).count == 1 }
                        .fold(CellSet.EMPTY) { acc, u -> acc or (CellSet.units[u] and covered) } - places[d]
                    look.add(Beat(LOOK, Say("Une des zones de départ n'a plus qu'une place dans les zones d'arrivée : on dit alors « sashimi ». Le motif paraît incomplet, mais le raisonnement reste le même."),
                        if (absent.count == 1) Say("Le coin absent, qui n'a pas le %1\$@ : %2\$@.", Digit(d), Cells(absent.cells))
                        else Say("Les coins absents, qui n'ont pas le %1\$@ : %2\$@.", Digit(d), Cells(absent.cells)), paint = paint.copy(cells = absent.cells)))
                }
                return finnedStep(tactic, d, look, combo, cover, shape, fins, elim)
            }
        }
    }
    return null
}

// Phrases et images communes à tous les poissons à nageoire.

internal fun finnedLook(d: Int, base: List<Int>, covers: List<Int>): Say =
    Say("Ne regarde que le %1\$@. Zones de départ : %2\$@. Presque toutes ses places y tombent dans ces zones d'arrivée : %3\$@.", Digit(d), Zones(base), Zones(covers))

internal fun finSay(fins: CellSet): Say = Say("Le reste dépasse, c'est la nageoire (en bleu) : %1\$@.", Cells(fins.cells))

internal fun CoachBoard.fishPaint(d: Int, base: List<Int>, covers: List<Int>, shape: CellSet, fins: CellSet): Paint =
    Paint(units = base, cells = shape.cells, otherCells = fins.cells, on = refs(shape, d), off = refs(fins, d), otherUnits = covers)

/** Deux cas, deux images : la nageoire est vide (grisée), puis elle a le chiffre. Ce qui tombe dans les deux tombe toujours. */
internal fun CoachBoard.finnedStep(
    tactic: Tactic, d: Int, look: List<Beat>, base: List<Int>, covers: List<Int>, shape: CellSet, fins: CellSet, elim: CellSet,
): CoachStep {
    val first = Paint(units = base, cells = shape.cells, on = refs(shape, d), otherUnits = covers,
        excluded = refs(inUnits(covers, d) - shape - fins, d), faded = refs(fins, d))
    val seen = places[d] and fins.seenByAll
    val second = Paint(otherCells = fins.cells, off = refs(fins, d), excluded = refs(seen, d), faded = refs(shape - seen, d))
    return CoachStep(tactic, eliminations = refs(elim, d), beats = look + listOf(
        Beat(WHY, Say("Premier cas : aucune case de la nageoire n'a le %1\$@. Toutes les places restantes sont dans %2\$@ : le motif est complet et leurs autres cases perdent le %1\$@.", Digit(d), Zones(covers)), paint = first),
        Beat(WHY, Say("Second cas : une case de la nageoire a le %1\$@. Une case qui voit toute la nageoire perd alors le %1\$@.", Digit(d)), paint = second),
    ), overview = fishPaint(d, base, covers, shape, fins),
        conclusion = listOf(Say("Une case touchée dans les deux cas ne peut donc jamais avoir le %1\$@.", Digit(d))))
}

/** Poisson Franken ou mutant : les zones de départ ne partagent aucune place du chiffre. */
internal fun CoachBoard.mixedFishStep(
    tactic: Tactic, d: Int, base: List<Int>, covers: List<Int>, shape: CellSet, fins: CellSet, elim: CellSet,
): CoachStep {
    val paint = fishPaint(d, base, covers, shape, fins)
    val look = arrayListOf(Say("Ne regarde que le %1\$@. Prends %2\$@ zones de départ, qui ne partagent aucune de ses places : %3\$@. Pour couvrir ces places, prends %2\$@ zones d'arrivée : %4\$@.", Digit(d), Count(base.size), Zones(base), Zones(covers)))
    if (!fins.isEmpty) look.add(finSay(fins))
    val rule = Say("Chaque zone de départ demande un %2\$@, et aucun ne sert deux fois : il en faut %1\$@. Chaque zone d'arrivée n'en accepte qu'un. Quand toutes les places sont couvertes, chaque zone d'arrivée a donc le sien, et ses autres cases le perdent.", Count(base.size), Digit(d))
    val start = listOf(Beat(LOOK, look, paint), Beat(WHY, rule, paint = paint))
    return if (fins.isEmpty) CoachStep(tactic, eliminations = refs(elim, d), beats = start, overview = paint)
    else finnedStep(tactic, d, start, base, covers, shape, fins, elim)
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
                return mixedFishStep(Tactic.FRANKEN_SWORDFISH, d, combo, cover, cells - fins, fins, elim)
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
                val paint = Paint(cells = listOf(p), otherCells = listOf(a, b), on = listOf(CandidateRef(a, z), CandidateRef(b, z)),
                    off = xy.map { CandidateRef(p, it) } + listOf(CandidateRef(a, xy[0]), CandidateRef(b, xy[1])))
                return CoachStep(Tactic.XY_WING, eliminations = refs(elim, z), beats = listOf(
                    Beat(LOOK, Say("Trois cases à deux candidats. Celle du milieu, le pivot, est %1\$@ (%2\$@). Elle voit les deux autres, les ailes : %3\$@ (%4\$@) et %5\$@ (%6\$@).", Cell(p), Digits(xy), Cell(a), Digits(digitList(cand[a])), Cell(b), Digits(digitList(cand[b]))), paint = paint),
                    wingCase(p, xy[0], a, z), wingCase(p, xy[1], b, z),
                ), overview = paint, conclusion = listOf(Say("Dans les deux cas, au moins une aile contient le %1\$@. Une case qui voit les deux ailes ne peut donc pas l'avoir.", Digit(z))))
            }
        }
    }
    return null
}

/** Un cas d'une aile : le pivot prend x, l'aile perd x et prend z. */
private fun CoachBoard.wingCase(pivot: Int, x: Int, wing: Int, z: Int): Beat =
    Beat(WHY, Say("Si %1\$@ contient le %2\$@, alors %3\$@ ne peut plus l'avoir et prend le %4\$@.", Cell(pivot), Digit(x), Cell(wing), Digit(z)),
        paint = Paint(cells = listOf(pivot), otherCells = listOf(wing), on = listOf(CandidateRef(pivot, x), CandidateRef(wing, z)),
            excluded = listOf(CandidateRef(wing, x)), faded = refs(listOf(pivot), Sudoku.bit(x).inv())))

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
            val paint = Paint(cells = listOf(p), otherCells = pair, on = trio.map { CandidateRef(it, z) },
                off = listOf(CandidateRef(p, x), CandidateRef(p, y), CandidateRef(a, x), CandidateRef(b, y)))
            return CoachStep(Tactic.XYZ_WING, eliminations = refs(elim, z), beats = listOf(
                Beat(LOOK, Say("La case du milieu, le pivot, est %1\$@ (%2\$@). Elle voit deux cases plus petites, les ailes : %3\$@ (%4\$@) et %5\$@ (%6\$@). Les trois peuvent contenir le %7\$@.", Cell(p), Digits(digitList(cand[p])), Cell(a), Digits(digitList(cand[a])), Cell(b), Digits(digitList(cand[b])), Digit(z)), paint = paint),
                wingCase(p, x, a, z), wingCase(p, y, b, z),
                Beat(WHY, Say("Sinon, %1\$@ contient elle-même le %2\$@.", Cell(p), Digit(z)),
                    paint = Paint(cells = listOf(p), on = listOf(CandidateRef(p, z)), faded = refs(listOf(p), zMask.inv()))),
            ), overview = paint, conclusion = listOf(Say("Au moins une des trois cases a donc le %1\$@ : une case qui voit les trois ne peut pas l'avoir.", Digit(z))))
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
                    val ends = listOf(CandidateRef(a, z), CandidateRef(b, z))
                    val line = listOf(a, p, q, b).map { CandidateRef(it, x) }
                    val paint = Paint(units = listOf(u), cells = listOf(a, b), otherCells = listOf(p, q), on = ends, off = line)
                    fun bridge(end: Int, other: Int, cell: Int) =
                        Beat(WHY, Say("Si le %1\$@ est en %2\$@, alors %3\$@ le perd et prend le %4\$@.", Digit(x), Cell(end), Cell(cell), Digit(z)),
                            paint = Paint(units = listOf(u), cells = listOf(cell), otherCells = listOf(end), on = listOf(CandidateRef(end, x), CandidateRef(cell, z)),
                                excluded = listOf(CandidateRef(cell, x)), faded = listOf(CandidateRef(other, x))))
                    return CoachStep(Tactic.W_WING, eliminations = refs(elim, z), beats = listOf(
                        Beat(LOOK, Say("Les cases %1\$@ et %2\$@ ont les deux mêmes candidats : %3\$@.", Cell(a), Cell(b), Digits(ds)),
                            paint = Paint(cells = listOf(a, b), on = ends, off = listOf(CandidateRef(a, x), CandidateRef(b, x)))),
                        Beat(LOOK, Say("Un pont les relie : dans %1\$@, le %2\$@ n'a que deux places. %3\$@ voit %4\$@, et %5\$@ voit %6\$@.", Zone(u), Digit(x), Cell(p), Cell(a), Cell(q), Cell(b)),
                            paint = paint.copy(on = emptyList())),
                        bridge(p, q, a), bridge(q, p, b),
                    ), overview = paint, conclusion = listOf(Say("Au moins une des deux cases contient donc le %1\$@ : une case qui voit les deux ne peut pas l'avoir.", Digit(z))))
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
    // D'où vient chaque candidat de la file : le précédent, l'unité du lien (-1 : la case), le nombre de pas.
    val from = IntArray(729)
    val via = IntArray(729)
    val level = IntArray(729)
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
            val at = head++
            val k = queue[at]
            val c = k / 9
            val d = k % 9 + 1
            val zones = Sudoku.unitsOfCell[c]
            for (i in 0 until 3) {
                val spots = inUnit(zones[i], d)
                mates[i] = if (spots.count == 2) (spots - CellSet.single(c)).first * 9 + d - 1 else -1
            }
            mates[3] = if (multiDigit && popcount(cand[c]) == 2) c * 9 + Integer.numberOfTrailingZeros(cand[c] and Sudoku.bit(d).inv()) else -1
            for (i in 0 until 4) {
                val m = mates[i]
                if (m < 0 || color[m] >= 0) continue
                color[m] = 1 - color[k]
                from[size] = k
                via[size] = if (i < 3) zones[i] else -1
                level[size] = level[at] + 1
                queue[size++] = m
            }
        }
        for (i in 0 until size) done[queue[i]] = true
        if (size < 4) continue

        val group = queue.copyOf(size)
        val sides = List(2) { side -> group.filter { color[it] == side }.sorted() }
        val colored = CellSet.of(group.map { it / 9 })

        /** Le coloriage tel qu'on le dessine : seulement les `depth` premiers pas. */
        fun drawn(depth: Int): Paint {
            val count = (0 until size).count { level[it] <= depth }
            val shown = group.take(count).toSet()
            return Paint(cells = CellSet.of(shown.map { it / 9 }).cells, on = sides[0].filter { it in shown }.map(::ref), off = sides[1].filter { it in shown }.map(::ref),
                links = (1 until count).map { i ->
                    val a = ref(from[i])
                    val b = ref(group[i])
                    InferenceLink(InferenceNode(a.digit, a.cell), InferenceNode(b.digit, b.cell), true, if (via[i] < 0) LinkReason.Cell(a.cell) else LinkReason.Zone(via[i]))
                })
        }
        fun step(elim: List<CandidateRef>, why: (Paint) -> List<Beat>): CoachStep {
            val depth = level[size - 1]
            val paint = drawn(depth)
            val beats = arrayListOf(Beat(LOOK,
                if (multiDigit) Say("Colorie des candidats en vert et en bleu, en alternant. Quand un chiffre n'a que deux places dans une ligne, une colonne ou un bloc, elles ont des couleurs différentes. Quand une case n'a que deux candidats, eux aussi.")
                else Say("Ne regarde que le %1\$@. Quand il n'a que deux places dans une ligne, une colonne ou un bloc, une seule est bonne. Colorie l'une en vert et l'autre en bleu, puis continue depuis chaque case coloriée.", Digit(first)), paint = drawn(1)))
            if (depth > 2) beats.add(Beat(LOOK, Say("Continue depuis chaque candidat colorié : celui qui lui répond prend l'autre couleur."), paint = drawn(2)))
            if (depth > 1) beats.add(Beat(LOOK, Say("Voici le coloriage complet."), paint = paint))
            beats.add(Beat(WHY, Say("À chaque pas, exactement un des deux est juste. Une couleur est donc entièrement juste, et l'autre entièrement fausse."), paint = paint))
            return CoachStep(tactic, eliminations = elim, beats = beats + why(paint), overview = paint)
        }

        // Une couleur se contredit : elle est fausse partout.
        for (side in 0..1) {
            val (clash, cells) = clash(sides[side], side, colored) ?: continue
            return step(sides[side].map(::ref)) { listOf(Beat(WHY, clash, paint = it.copy(cells = emptyList(), otherCells = cells))) }
        }

        // Un candidat gêné par les deux couleurs est faux dans tous les cas.
        val elim = ArrayList<CandidateRef>()
        // Ceux qui voient leur chiffre dans les deux couleurs, et ceux dont la case porte déjà une couleur.
        val bySight = ArrayList<CandidateRef>()
        val byCell = ArrayList<CandidateRef>()
        for (d in 1..9) for (c in places[d].cells) {
            if (color[c * 9 + d - 1] >= 0) continue
            fun sees(k: Int) = k % 9 + 1 == d && Sudoku.sees(k / 9, c)
            if (!sides.all { side -> side.any { k -> k / 9 == c || sees(k) } }) continue
            val r = CandidateRef(c, d)
            elim.add(r)
            (if (sides.all { side -> side.any(::sees) }) bySight else byCell).add(r)
        }
        if (elim.isNotEmpty()) {
            return step(elim) { paint ->
                fun shown(out: List<CandidateRef>) = paint.copy(otherCells = out.map { it.cell }.distinct(), excluded = out)
                val why = ArrayList<Beat>()
                if (bySight.isNotEmpty()) {
                    why.add(Beat(WHY, Say("Un candidat qui voit le même chiffre en vert et en bleu est donc impossible : la bonne couleur, quelle qu'elle soit, l'exclut."), paint = shown(bySight)))
                }
                if (byCell.isNotEmpty()) {
                    why.add(Beat(WHY, Say("Certaines cases ont un candidat colorié et un autre qui ne l'est pas. Si la couleur de la case est juste, la case est prise. Si c'est l'autre couleur, elle exclut le candidat sans couleur depuis une autre case ou dans celle-ci. Il est faux dans les deux cas."),
                        Say("C'est le cas ici : %1\$@.", Cells(byCell.map { it.cell }.distinct())), paint = shown(byCell)))
                }
                why
            }
        }
    }
    return null
}

/** Pourquoi cette couleur ne peut pas être la bonne, et où le voir ; ou `null`. */
private fun CoachBoard.clash(mine: List<Int>, side: Int, colored: CellSet): Pair<Say, List<Int>>? {
    for (i in mine.indices) for (j in i + 1 until mine.size) {
        val a = mine[i] / 9
        val b = mine[j] / 9
        val da = mine[i] % 9 + 1
        val db = mine[j] % 9 + 1
        if (a == b) {
            return Say("Regarde %1\$@ : le %2\$@ et le %3\$@ y ont la même couleur. Une case ne prend qu'un chiffre, donc la couleur %4\$@ est fausse partout.", Cell(a), Digit(da), Digit(db), Color(side)) to listOf(a)
        }
        if (da == db && Sudoku.sees(a, b)) {
            return Say("Mais %1\$@ et %2\$@ se voient et portent la même couleur : le %3\$@ ne peut pas être dans les deux. La couleur %4\$@ est donc fausse partout.", Cell(a), Cell(b), Digit(da), Color(side)) to listOf(a, b)
        }
    }
    // `hit[d]` : cases qui voient un d de cette couleur.
    val hit = Array(10) { CellSet.EMPTY }
    for (k in mine) hit[k % 9 + 1] = hit[k % 9 + 1] or CellSet.peers[k / 9]
    for (c in (empty - colored).cells) {
        if (Sudoku.digits(cand[c]).all { c in hit[it] }) {
            return Say("Si la couleur %2\$@ était juste, elle exclurait tous les candidats de %1\$@. La case resterait vide : cette couleur est donc fausse partout.", Cell(c), Color(side)) to listOf(c)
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
                    val paint = Paint(cells = path, on = path.mapIndexed { i, x -> CandidateRef(x, ds[i % 2]) }, off = path.mapIndexed { i, x -> CandidateRef(x, ds[1 - i % 2]) }, path = path)
                    fun atEnds(r: List<CandidateRef>) = r.filter { it.cell == start || it.cell == c }
                    return CoachStep(Tactic.REMOTE_PAIR, eliminations = elim, beats = listOf(
                        Beat(LOOK, Say("Les cases %1\$@ ont toutes les deux mêmes candidats, %2\$@, et chacune voit la suivante.", Cells(path), Digits(ds)), paint = Paint(cells = path, path = path)),
                        Beat(WHY, Say("Deux cases qui se suivent se voient : elles n'ont pas le même chiffre. Les deux chiffres alternent donc d'un bout à l'autre."), paint = paint),
                        Beat(WHY, Say("La suite a un nombre pair de cases : ses deux bouts, %1\$@ et %2\$@, ont donc des chiffres différents, le %3\$@ et le %4\$@. Une case qui voit les deux bouts ne peut avoir ni l'un ni l'autre.", Cell(start), Cell(c), Digit(ds[0]), Digit(ds[1])),
                            paint = Paint(cells = listOf(start, c), on = atEnds(paint.on), off = atEnds(paint.off), path = path)),
                    ), overview = paint)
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
                    val lineDigits = mask and qm.inv()
                    val boxDigits = mask and am.inv()
                    val added = a + q
                    val paint = Paint(units = listOf(line), cells = core, otherCells = added, on = refs(core + a, lineDigits), off = refs(core + q, qm), otherUnits = listOf(b))
                    val beats = arrayListOf(
                        Beat(LOOK, Say("Le cœur du motif est au croisement de deux zones : %3\$@. Ajoute, dans %1\$@ : %4\$@. Ajoute, dans %2\$@ : %5\$@.", Zone(line), Zone(b), Cells(core), Cells(a), Cells(q)),
                            paint = Paint(units = listOf(line), cells = core, otherCells = added, otherUnits = listOf(b))),
                        Beat(LOOK, Say("Compte : %1\$@ cases, et %1\$@ chiffres possibles en tout : %2\$@.", Count(total), Digits(digitList(mask))), paint = paint),
                        Beat(WHY, Say("Un chiffre ne sert jamais deux fois. Les cases ajoutées des deux côtés n'ont aucun chiffre en commun (%1\$@ d'un côté, %2\$@ de l'autre), et toutes les autres paires de cases se voient. Avec autant de cases que de chiffres, chacun sert exactement une fois.", Digits(digitList(am)), Digits(digitList(qm))),
                            paint = Paint(units = listOf(line), cells = core, otherCells = added, on = refs(a, am), off = refs(q, qm), otherUnits = listOf(b))),
                    )
                    // Dans quelle zone chaque chiffre est pris, et ce que cela y efface.
                    fun taken(zone: Int, digits: Int, kept: List<Int>, others: List<Int>) {
                        val out = refs(((empty and CellSet.units[zone]) - used).cells, digits)
                        if (out.isEmpty()) return
                        beats.add(Beat(WHY, Say("Ces chiffres ne sont pas possibles en %1\$@ : %2\$@. Ils sont donc tous pris dans %3\$@, dont les autres cases les perdent.", Cells(others), Digits(digitList(digits)), Zone(zone)),
                            paint = Paint(units = listOf(zone), cells = kept, otherCells = others, on = refs(kept, digits), excluded = out)))
                    }
                    taken(line, lineDigits, core + a, q)
                    taken(b, boxDigits, core + q, a)
                    return CoachStep(Tactic.SUE_DE_COQ, eliminations = elim, beats = beats, overview = paint)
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
    val beats = arrayListOf(Beat(LOOK, Say("Les quatre cases %1\$@ (en bleu) sont les coins d'un rectangle sur quatre blocs. Dans chaque bloc, prends les voisines du coin sur sa ligne et sur sa colonne : %2\$@ cases vides, rangées en huit groupes qui forment un anneau.", Cells(s.pivots), Count(s.focus.size)),
        paint = Paint(cells = s.focus, otherCells = s.pivots)))
    val on = ArrayList<CandidateRef>()
    val off = ArrayList<CandidateRef>()
    s.loop.forEachIndexed { i, l ->
        val cells = s.focus.filter { l.unit in Sudoku.unitsOfCell[it] }
        val r = refs(cells, l.digits.fold(0) { acc, d -> acc or Sudoku.bit(d) })
        (if (i % 2 == 0) on else off).addAll(r)
        beats.add(Beat(LOOK, Say("Dans %1\$@, deux groupes qui se suivent partagent : %2\$@.", Zone(l.unit), Digits(l.digits)),
            paint = Paint(units = listOf(l.unit), cells = cells, otherCells = s.pivots, on = r)))
    }
    val paint = Paint(cells = s.focus, otherCells = s.pivots, on = on, off = off)
    beats.add(Beat(WHY, Say("Additionne ces listes : %1\$@ emplacements pour %1\$@ cases. Dans une même zone, un chiffre ne sert qu'une fois : chaque emplacement remplit une case au plus. Ils servent donc tous, sinon une case resterait vide.", Count(s.focus.size)), paint = paint))
    beats.add(Beat(WHY, Say("Dans chacune de ces zones, les chiffres partagés sont pris par l'anneau : les autres cases de la zone les perdent."), paint = paint))
    return CoachStep(Tactic.SK_LOOP, eliminations = s.eliminations, beats = beats, overview = paint)
}

internal fun CoachBoard.proofStep(solution: Grid, nested: Boolean): CoachStep? {
    val s = originalSolver().forcingStep(solution, nested) ?: return null
    val proof = s.proof ?: return null
    val a = proof.assumption
    val paint = Paint(cells = listOf(a.cell), on = listOf(a))
    // « Aucun motif plus simple » serait faux quand on demande cette technique précise (`step(tactic)`) : on ne l'écrit pas.
    val look = arrayListOf(Say("On raisonne par l'absurde. Suppose que %1\$@ contient le %2\$@, et cherche une impossibilité.", Cell(a.cell), Digit(a.digit)))
    if (proof.isNested) look.add(Say("En chemin, on démontrera de la même façon qu'un second candidat est impossible."))
    val why = when (val end = proof.contradiction) {
        is ForcingProof.Contradiction.EmptyCell ->
            Beat(WHY, Say("Pose les chiffres obligés, l'un après l'autre : la case %1\$@ finit sans aucun candidat. C'est impossible, donc la supposition était fausse.", Cell(end.cell)),
                paint = paint.copy(otherCells = listOf(end.cell)))
        is ForcingProof.Contradiction.NoPlace ->
            Beat(WHY, Say("Pose les chiffres obligés, l'un après l'autre : le %1\$@ finit sans aucune place dans %2\$@. C'est impossible, donc la supposition était fausse.", Digit(end.digit), Zone(end.unit)),
                paint = paint.copy(units = listOf(end.unit)))
    }
    return CoachStep(if (proof.isNested) Tactic.FORCING_NET else Tactic.FORCING_CHAIN, eliminations = s.eliminations,
        beats = listOf(Beat(LOOK, look, paint), why), overview = paint).also { it.proof = proof }
}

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
import com.alexafer.sudokuno.kit.popcount

/*
 * Lot Comptage, traduction de Coach/Patterns/Comptage.swift : ensemble réparti, comptage de sous-ensemble, anneau XYZ, grand
 * anneau (Fat Ring).
 *
 * Lemme. N cases vides. Pour un chiffre d, m(d) est le plus grand nombre de cases du groupe, candidates pour d, qui ne se
 * voient pas deux à deux. Chaque case prend un chiffre, et d y sert m(d) fois au plus : la somme S des m(d) vaut au moins N.
 * Si un candidat (x, d) hors du groupe était vrai, les cases qu'il voit perdraient d : m'(d) est le même nombre sans elles.
 * Quand S − m(d) + m'(d) < N, il ne reste pas assez de chiffres pour les N cases : (x, d) est faux.
 * Pour x dans le groupe, on compte les N − 1 autres cases de la même façon.
 *
 * Appui. Si une zone u n'a plus de place pour z dès que deux cases du groupe le prennent, z ne sert qu'une fois : m(z) = 1.
 *
 * Groupe relié. On n'étudie que des groupes où l'on passe d'une case à l'autre par un chiffre commun entre deux cases qui se
 * voient. Rien n'est perdu : entre deux morceaux sans tel lien, les m(d) s'additionnent, donc chaque morceau a déjà S ≥ N, et
 * le morceau qui porte la conclusion la donne seul.
 * Source : http://forum.enjoysudoku.com/distributed-disjoint-subsets-t5423.html
 */

// Chaque case avec toutes celles qu'elle voit, à plat : la recherche n'alloue rien.
private val reachLo = LongArray(81) { (CellSet.peers[it] or CellSet.single(it)).lo }
private val reachHi = LongArray(81) { (CellSet.peers[it] or CellSet.single(it)).hi }

private fun lowest(lo: Long, hi: Long): Int =
    if (lo != 0L) java.lang.Long.numberOfTrailingZeros(lo) else 64 + java.lang.Long.numberOfTrailingZeros(hi)

/** m(d) : le plus grand nombre de cases de cet ensemble sans aucune vue entre elles. */
private fun most(lo: Long, hi: Long): Int {
    if (lo or hi == 0L) return 0
    // Un choix maximal contient la première case, ou une case qu'elle voit.
    val c = lowest(lo, hi)
    var nearLo = lo and reachLo[c]
    var nearHi = hi and reachHi[c]
    var best = 0
    while (nearLo or nearHi != 0L) {
        val n = lowest(nearLo, nearHi)
        if (nearLo != 0L) nearLo = nearLo and (nearLo - 1) else nearHi = nearHi and (nearHi - 1)
        best = maxOf(best, 1 + most(lo and reachLo[n].inv(), hi and reachHi[n].inv()))
    }
    return best
}

private fun most(s: CellSet): Int = most(s.lo, s.hi)

/**
 * Tous les groupes reliés de 3 à `limit` cases où S ≤ N + `slack`, avec au plus `twice` chiffres pouvant servir deux
 * fois (et aucun trois fois). `visit` lit le groupe dans `cells`, `most` et `sum`, et rend la nouvelle taille maximale (0 : on
 * arrête). Une case ajoutée fait baisser S − N d'un au plus : au-delà du nombre de cases encore permises, on coupe.
 */
private class GroupCounts(b: CoachBoard, private var limit: Int, private val twice: Int, private val slack: Int, pool: CellSet, private val visit: (GroupCounts) -> Int) {
    private val cand = b.cand
    private val linkLo = LongArray(81)
    private val linkHi = LongArray(81)
    private val heldLo = LongArray(10)
    private val heldHi = LongArray(10)
    private val stack = IntArray(81)
    var size = 0
        private set
    /** `most[d]` : combien de fois d peut servir dans le groupe. */
    val most = IntArray(10)
    var sum = 0
        private set
    /** Les cases, dans l'ordre où elles sont entrées. */
    val cells: List<Int> get() = stack.copyOf(size).asList()

    init {
        pool.forEachCell { c ->
            var lo = 0L
            var hi = 0L
            var m = cand[c]
            while (m != 0) { val p = b.places[lowestDigit(m)]; lo = lo or p.lo; hi = hi or p.hi; m = m and (m - 1) }
            val p = CellSet.peers[c]
            linkLo[c] = lo and p.lo and pool.lo
            linkHi[c] = hi and p.hi and pool.hi
        }
        // Les cases à beaucoup de candidats d'abord : un groupe qui les contient dépasse vite le compte permis.
        var closedLo = 0L
        var closedHi = 0L
        for (n in 9 downTo 0) pool.forEachCell { c ->
            if (popcount(cand[c]) == n) {
                if (c < 64) closedLo = closedLo or (1L shl c) else closedHi = closedHi or (1L shl (c - 64))
                if (n <= limit + slack) add(c, linkLo[c] and closedLo.inv(), linkHi[c] and closedHi.inv(), closedLo, closedHi, 0, 0)
            }
        }
    }

    private fun grow(firstLo: Long, firstHi: Long, seenLo: Long, seenHi: Long, total: Int, double: Int) {
        if (size >= 3 && total - size <= slack) { sum = total; limit = minOf(limit, visit(this)) }
        var openLo = firstLo
        var openHi = firstHi
        var closedLo = seenLo
        var closedHi = seenHi
        while (openLo or openHi != 0L && size < limit) {
            val c = lowest(openLo, openHi)
            if (c < 64) { val bit = 1L shl c; openLo = openLo xor bit; closedLo = closedLo or bit }
            else { val bit = 1L shl (c - 64); openHi = openHi xor bit; closedHi = closedHi or bit }
            add(c, openLo, openHi, closedLo, closedHi, total, double)
        }
    }

    private fun add(c: Int, openLo: Long, openHi: Long, closedLo: Long, closedHi: Long, before: Int, doubled: Int) {
        var total = before
        var double = doubled
        var raised = 0
        var m = cand[c]
        while (m != 0) {
            val d = lowestDigit(m)
            m = m and (m - 1)
            if (heldLo[d] or heldHi[d] != 0L) {
                val apartLo = heldLo[d] and reachLo[c].inv()
                val apartHi = heldHi[d] and reachHi[c].inv()
                if (apartLo or apartHi == 0L) continue
                // Une case de plus que le plus grand choix parmi celles qu'elle ne voit pas.
                if (most[d] == 2) { if (most(apartLo, apartHi) == 2) return; continue }
                double++
            }
            total++
            raised = raised or Sudoku.bit(d)
        }
        if (double > twice || total > limit + slack) return
        val lo = if (c < 64) 1L shl c else 0L
        val hi = if (c < 64) 0L else 1L shl (c - 64)
        m = raised
        while (m != 0) { most[lowestDigit(m)]++; m = m and (m - 1) }
        m = cand[c]
        while (m != 0) { val d = lowestDigit(m); heldLo[d] = heldLo[d] or lo; heldHi[d] = heldHi[d] or hi; m = m and (m - 1) }
        stack[size++] = c
        grow(openLo or (linkLo[c] and closedLo.inv()), openHi or (linkHi[c] and closedHi.inv()), closedLo, closedHi, total, double)
        size--
        m = cand[c]
        while (m != 0) { val d = lowestDigit(m); heldLo[d] = heldLo[d] xor lo; heldHi[d] = heldHi[d] xor hi; m = m and (m - 1) }
        m = raised
        while (m != 0) { most[lowestDigit(m)]--; m = m and (m - 1) }
    }
}

/** Retraits prouvés par le lemme, hors du groupe puis dedans. */
private fun CoachBoard.countEliminations(cells: List<Int>, most: IntArray, sum: Int): List<CandidateRef> {
    val group = CellSet.of(cells)
    val spare = sum - cells.size
    val out = ArrayList<CandidateRef>()
    for (d in 1..9) {
        if (most[d] <= spare) continue
        val lo = places[d].lo and group.lo
        val hi = places[d].hi and group.hi
        (places[d] - group).forEachCell { x ->
            if (most[d] - most(lo and reachLo[x].inv(), hi and reachHi[x].inv()) > spare) out.add(CandidateRef(x, d))
        }
    }
    val all = union(cells)
    val others = IntArray(10)
    for (x in cells) {
        val rest = group - CellSet.single(x)
        // Ce que les autres chiffres peuvent encore remplir sans la case x.
        var total = 0
        var m = all
        while (m != 0) {
            val d = lowestDigit(m)
            m = m and (m - 1)
            others[d] = if (cand[x] and Sudoku.bit(d) == 0) most[d] else most(places[d].lo and rest.lo, places[d].hi and rest.hi)
            total += others[d]
        }
        m = cand[x]
        while (m != 0) {
            val d = lowestDigit(m)
            m = m and (m - 1)
            val left = most(places[d].lo and rest.lo and reachLo[x].inv(), places[d].hi and rest.hi and reachHi[x].inv())
            if (total - others[d] + left < cells.size - 1) out.add(CandidateRef(x, d))
        }
    }
    return out
}

// --- Appui ---

/** Zones où z n'aurait plus aucune place si deux cases du groupe le prenaient : z ne sert alors qu'une fois. */
private fun CoachBoard.supports(z: Int, mine: CellSet): List<Int> {
    val cells = mine.cells
    // Ce que voit chaque paire de places qui ne se voient pas.
    var seen = CellSet.ALL
    for (i in cells.indices) for (j in i + 1 until cells.size) {
        val p = cells[i]
        val q = cells[j]
        if (!Sudoku.sees(p, q)) seen = seen and ((CellSet.peers[p] or CellSet.peers[q]) - CellSet.single(p) - CellSet.single(q))
    }
    return (0 until 27).filter { u -> val s = inUnit(u, z); !s.isEmpty && s.isSubsetOf(seen) }
}

/**
 * Avec un appui : z sert exactement une fois dans le groupe, et une fois dans la zone u. (x, z) est faux si aucune
 * place p du groupe et aucune place r de u ne vont ensemble avec lui.
 */
private fun CoachBoard.supportEliminations(z: Int, mine: CellSet, u: Int): List<CandidateRef> {
    val far = inUnit(u, z)
    val out = ArrayList<CandidateRef>()
    places[z].forEachCell { x ->
        val own = if (x in mine) CellSet.single(x) else mine - CellSet.peers[x]
        val there = if (x in far) CellSet.single(x) else far - CellSet.peers[x]
        var possible = false
        own.forEachCell { p -> if (!there.isSubsetOf(CellSet.peers[p])) possible = true }
        if (!possible) out.add(CandidateRef(x, z))
    }
    return out
}

// --- Techniques ---

/** Le groupe tient dans n zones. */
private fun fits(g: CellSet, n: Int): Boolean =
    g.isEmpty || (n > 0 && Sudoku.unitsOfCell[g.first].any { fits(g - CellSet.units[it], n - 1) })

/** Un groupe de cases et le compte de ses chiffres. */
private class CoachCount(
    cells: List<Int>,
    /** `most[d]` : combien de fois d peut servir dans le groupe. */
    val most: IntArray,
    val sum: Int,
    /** Chiffres qui serviraient deux fois sans leur appui, et la zone qui l'empêche. */
    val supports: List<Support> = emptyList(),
    val eliminations: List<CandidateRef>,
) {
    class Support(val digit: Int, val unit: Int)

    val cells: List<Int> = cells.sorted()
    /** La zone d'appui de d, ou `null`. */
    fun support(d: Int): Int? = supports.firstOrNull { it.digit == d }?.unit
}

/** Le compte de ce groupe s'il retire quelque chose. */
private fun CoachBoard.usefulCount(g: GroupCounts, cells: List<Int>): CoachCount? {
    val elim = countEliminations(cells, g.most, g.sum)
    return if (elim.isEmpty()) null else CoachCount(cells, g.most.copyOf(), g.sum, eliminations = elim)
}

/**
 * Ensemble réparti (Distributed Disjoint Subset) : N cases, N chiffres, et pour chaque chiffre toutes ses places dans le
 * groupe se voient. m(d) = 1 partout, donc S = N : chaque chiffre sert exactement une fois.
 * Aucune borne : avec 9 chiffres, N vaut 9 au plus. Sur un bloc et une rangée, c'est Sue de Coq ; dans une seule zone, un
 * ensemble nu. Ces deux cas sont laissés à leur nom.
 */
internal fun CoachBoard.disjointSubset(): CoachStep? {
    var best: CoachCount? = null
    GroupCounts(this, limit = 9, twice = 0, slack = 0, pool = empty) { g ->
        val cells = g.cells
        val found = if (isSueDeCoq(CellSet.of(cells))) null else usefulCount(g, cells)
        if (found == null) 9 else { best = found; cells.size - 1 }
    }
    return best?.let { countStep(Tactic.DISJOINT_SUBSET, it) }
}

/** Un bloc, une ligne et une colonne qui le traversent, et qui contiennent tout le groupe. */
private fun threeZones(g: CellSet): Triple<Int, Int, Int>? {
    for (b in 0 until 9) for (r in b / 3 * 3 until b / 3 * 3 + 3) for (k in 9 + b % 3 * 3 until 12 + b % 3 * 3) {
        if ((g - CellSet.units[18 + b] - CellSet.units[r] - CellSet.units[k]).isEmpty) return Triple(18 + b, r, k)
    }
    return null
}

/** Le groupe tient dans un bloc et une rangée (ou dans une seule zone). */
private fun isSueDeCoq(g: CellSet): Boolean = Sudoku.unitsOfCell[g.first].any { u ->
    val rest = g - CellSet.units[u]
    rest.isEmpty || rest.commonUnits.any { u >= 18 || it >= 18 }
}

/**
 * Anneau XYZ : une aile XY ou XYZ (trois cases, trois chiffres, z dans deux cases qui ne se voient pas) et un appui pour z.
 * Avec trois cases à deux candidats, Sudoku Studio l'appelle « Fit Ring ».
 * Source : http://forum.enjoysudoku.com/xyz-ring-t42209.html
 */
internal fun CoachBoard.xyzRing(): CoachStep? {
    var best: CoachCount? = null
    GroupCounts(this, limit = 3, twice = 1, slack = 1, pool = empty) { g ->
        best = ring(g)
        if (best == null) 3 else 0
    }
    return best?.let { countStep(Tactic.XYZ_RING, it) }
}

/**
 * Comptage de sous-ensemble : un seul chiffre z peut servir deux fois, tous les autres une fois.
 * N − 1 chiffres : S = N, le compte est juste. N chiffres : S = N + 1, et z sert au moins une fois.
 * Sur deux zones, ce sont des ensembles presque verrouillés (`alsXZ`) : on en demande trois. Sept cases au plus en tout
 * (`size`) : au-delà, le compte ne se suit plus et la recherche devient longue.
 * Source : https://github.com/kyoyama-kazusa/Sudoku (docs, « Extended Subset Principle »).
 */
internal fun CoachBoard.subsetCount(size: Int): CoachStep? {
    var best: CoachCount? = null
    GroupCounts(this, limit = size, twice = 1, slack = 1, pool = empty) { g ->
        var found: CoachCount? = null
        if (g.size >= 4 && 2 in g.most) {
            val cells = g.cells
            if (!fits(CellSet.of(cells), 2)) found = usefulCount(g, cells)
        }
        if (found == null) size else { best = found; g.size - 1 }
    }
    return best?.let { countStep(Tactic.SUBSET_COUNT, it) }
}

/**
 * Grand anneau (Fat Ring) : jusqu'à 8 cases sur une ligne et une colonne, autant de chiffres, un ou deux chiffres qui
 * serviraient deux fois si un appui ne l'empêchait pas. Trois cases et un seul appui : c'est `xyzRing`.
 * Source : commentaires de https://github.com/kyoyama-kazusa/Sudoku/blob/main/src/Sudoku.Analytics/Analytics/StepSearchers/Wings/FatRingStepSearcher.cs
 */
internal fun CoachBoard.fatRing(size: Int): CoachStep? {
    var best: CoachCount? = null
    for (r in 0 until 9) for (k in 9 until 18) {
        val pool = (CellSet.units[r] or CellSet.units[k]) and empty
        GroupCounts(this, limit = (best?.cells?.size ?: (size + 1)) - 1, twice = 2, slack = 2, pool = pool) { g ->
            val found = if (g.size >= 4 || g.sum == 5) ring(g) else null
            if (found == null) size else { best = found; g.size - 1 }
        }
    }
    return best?.let { countStep(Tactic.FAT_RING, it) }
}

/** Le même groupe quand chaque chiffre pouvant servir deux fois a un appui : tous ne servent qu'une fois, et S = N. */
private fun CoachBoard.ring(g: GroupCounts): CoachCount? {
    val twice = g.most.count { it == 2 }
    if (twice == 0 || g.sum - twice != g.size) return null
    val cells = g.cells
    val group = CellSet.of(cells)
    val doubles = (1..9).filter { g.most[it] == 2 }
    val units = doubles.map { z -> supports(z, places[z] and group).ifEmpty { return null } }
    val once = IntArray(10) { minOf(g.most[it], 1) }
    val elim = ArrayList(countEliminations(cells, once, cells.size).filter { it.digit !in doubles })
    val chosen = doubles.zip(units) { z, list ->
        // La zone qui retire le plus, la première à égalité.
        val (u, e) = list.map { it to supportEliminations(z, places[z] and group, it) }.maxBy { it.second.size }
        elim.addAll(e)
        CoachCount.Support(z, u)
    }
    return if (elim.isEmpty()) null else CoachCount(cells, once, cells.size, chosen, elim)
}

// --- Explication ---

private fun CoachBoard.countStep(tactic: Tactic, c: CoachCount): CoachStep {
    val group = CellSet.of(c.cells)
    val n = c.cells.size
    val mask = union(c.cells)
    val digits = digitList(mask)
    fun held(d: Int): CellSet = places[d] and group
    fun out(d: Int, cells: List<Int>) = cells.map { CandidateRef(it, d) }
    val shape = Paint(cells = c.cells, on = refs(c.cells, mask))
    val beats = arrayListOf(Beat(LOOK, Say("Prends ces %1\$@ cases : %2\$@. À elles toutes, elles n'ont que %3\$@ chiffres : %4\$@.", Count(n), Cells(c.cells), Count(digits.size), Digits(digits)), paint = shape))

    if (tactic == Tactic.DISJOINT_SUBSET) threeZones(group)?.let { (b, r, k) ->
        beats.add(Beat(LOOK, Say("Elles sont toutes dans %1\$@, %2\$@ ou %3\$@, qui se croisent. On appelle aussi ce motif « Sue de Coq en trois dimensions ».", Zone(b), Zone(r), Zone(k)),
            paint = Paint(units = listOf(r, k), cells = c.cells, otherUnits = listOf(b))))
    }

    // Le compte, chiffre par chiffre, en gardant pour la fin celui qui demande une explication.
    var total = 0
    val (plain, special) = digits.partition { c.most[it] == 1 && c.support(it) == null }
    for (d in plain + special) {
        val own = held(d)
        val cells = own.cells
        val u = c.support(d)
        if (u != null) {
            val far = inUnit(u, d)
            total += 1
            beats.add(Beat(LOOK, Say("Prends maintenant le %1\$@. Il semble pouvoir servir deux fois, car ses places %2\$@ ne se voient pas toutes.", Digit(d), Cells(cells)), paint = Paint(cells = cells, on = refs(own, d))))
            val paint = Paint(cells = cells, otherCells = far.cells, on = refs(own, d), off = refs(far - own, d), otherUnits = listOf(u))
            val pairs = cells.flatMapIndexed { i, p -> cells.drop(i + 1).filter { !Sudoku.sees(p, it) }.map { listOf(p, it) } }
            beats.add(Beat(WHY,
                if (pairs.size == 1) Say("Mais dans %1\$@, le %2\$@ n'a de place qu'en %3\$@. Si %4\$@ avaient toutes les deux le %2\$@, elles verraient toutes ces places : %1\$@ n'aurait plus de %2\$@. Il ne sert donc qu'une fois dans le groupe. Total : %5\$@.", Zone(u), Digit(d), Cells(far.cells), Cells(pairs[0]), Count(total))
                else Say("Mais dans %1\$@, le %2\$@ n'a de place qu'en %3\$@. Prends deux de ses places du groupe qui ne se voient pas : à elles deux, elles voient toutes celles-là. Avec le %2\$@ dans les deux, %1\$@ n'aurait plus de %2\$@. Il ne sert donc qu'une fois dans le groupe. Total : %4\$@.", Zone(u), Digit(d), Cells(far.cells), Count(total)),
                paint = paint))
        } else if (c.most[d] == 1) {
            total += 1
            val paint = Paint(units = if (own.count > 1) listOf(own.firstCommonUnit) else emptyList(), cells = cells, on = refs(own, d))
            beats.add(Beat(LOOK,
                if (own.count == 1) Say("Le %1\$@ n'a qu'une place dans le groupe, %2\$@. Il sert une fois au plus. Total : %3\$@.", Digit(d), Cell(cells[0]), Count(total))
                else Say("Le %1\$@ : ses places dans le groupe sont toutes dans %2\$@. Il y sert une fois au plus. Total : %3\$@.", Digit(d), Zone(own.firstCommonUnit), Count(total)),
                paint = paint))
        } else {
            total += 2
            val p = cells.first { !(own - CellSet.peers[it] - CellSet.single(it)).isEmpty }
            val q = (own - CellSet.peers[p] - CellSet.single(p)).first
            beats.add(Beat(LOOK,
                if (own.count == 2) Say("Le %1\$@ peut servir deux fois : ses places %2\$@ ne se voient pas. Total : %3\$@.", Digit(d), Cells(cells), Count(total))
                else Say("Le %1\$@ peut servir deux fois, par exemple en %2\$@, qui ne se voient pas. Trois fois, non : parmi trois de ses places, deux se voient toujours. Total : %3\$@.", Digit(d), Cells(listOf(p, q)), Count(total)),
                paint = Paint(cells = listOf(p, q), otherCells = cells.filter { it != p && it != q }, on = refs(own, d))))
        }
    }

    beats.add(Beat(WHY,
        if (c.sum == n) Say("Le groupe a %1\$@ cases à remplir, et ses chiffres peuvent servir %1\$@ fois en tout. Il n'y a rien de trop : chaque chiffre doit servir autant de fois qu'on l'a compté.", Count(n))
        else Say("Le groupe a %1\$@ cases à remplir, et ses chiffres peuvent servir %2\$@ fois en tout. C'est une fois de trop, pas plus.", Count(n), Count(c.sum)),
        paint = shape))

    // Une raison par chiffre retiré, et par façon de l'exclure.
    for (d in digits) {
        val own = held(d)
        val u = c.support(d)
        val (inside, outside) = c.eliminations.filter { it.digit == d }.map { it.cell }.partition { it in group }
        val (all, rest) = outside.partition { own.isSubsetOf(CellSet.peers[it]) }
        if (all.isNotEmpty()) {
            beats.add(Beat(WHY,
                if (c.sum != n) Say("Sans le %1\$@, les autres chiffres ne rempliraient que %3\$@ cases sur %4\$@. Au moins une de ces cases a donc le %1\$@ : %2\$@. Une case qui les voit toutes ne peut pas l'avoir.", Digit(d), Cells(own.cells), Count(c.sum - c.most[d]), Count(n))
                else if (own.count == 1) Say("Le %1\$@ est donc en %2\$@. Les cases qui voient cette case le perdent.", Digit(d), Cell(own.first))
                else Say("Le %1\$@ est donc pris par une de ces cases : %2\$@. Une case qui les voit toutes ne peut pas l'avoir.", Digit(d), Cells(own.cells)),
                paint = Paint(cells = own.cells, on = refs(own, d), excluded = out(d, all))))
        }
        if (rest.isNotEmpty() && u != null) {
            // Chaque place dans le groupe, avec les places qui restent dans la zone d'appui.
            val far = inUnit(u, d)
            own.forEachCell { p ->
                val there = far - CellSet.peers[p]
                if (!there.isEmpty) {
                    // Une place de la zone d'appui qui est aussi dans le groupe suffit à elle seule.
                    beats.add(Beat(WHY,
                        if (p in there) Say("Essaie le %1\$@ en %2\$@, qui est aussi dans %3\$@.", Digit(d), Cell(p), Zone(u))
                        else Say("Essaie le %1\$@ en %2\$@. Dans %3\$@, il va alors en %4\$@.", Digit(d), Cell(p), Zone(u), Cells(there.cells)),
                        paint = Paint(cells = listOf(p), otherCells = there.cells, on = listOf(CandidateRef(p, d)), off = refs(there - own, d), otherUnits = listOf(u), excluded = out(d, rest))))
                }
            }
            beats.add(Beat(WHY, Say("Dans tous les cas, un %1\$@ voit chacune des cases visées. Le %1\$@ est donc impossible en %2\$@.", Digit(d), Cells(rest)),
                paint = Paint(cells = own.cells, otherCells = far.cells, on = refs(own, d), off = refs(far - own, d), otherUnits = listOf(u), excluded = out(d, rest))))
        } else {
            for ((left, cells) in rest.groupBy { own - CellSet.peers[it] }) { // dans l'ordre de la première case
                beats.add(Beat(WHY, Say("Le %1\$@ doit servir deux fois. S'il était en %2\$@, il ne resterait pour lui dans le groupe que %3\$@ : une fois au plus. Il manquerait un chiffre pour remplir les %4\$@ cases.", Digit(d), Cells(cells), Cells(left.cells), Count(n)),
                    paint = Paint(cells = left.cells, on = refs(left, d), excluded = out(d, cells), faded = refs(own - left, d))))
            }
        }
        for (x in inside) {
            val excluded = listOf(CandidateRef(x, d))
            if (u != null) {
                val far = inUnit(u, d) - CellSet.single(x)
                beats.add(Beat(WHY, Say("Si %1\$@ prenait le %2\$@, elle verrait toutes les places du %2\$@ dans %3\$@, qui n'en aurait plus. Le %2\$@ y est donc impossible.", Cell(x), Digit(d), Zone(u)),
                    paint = Paint(cells = listOf(x), otherCells = far.cells, off = refs(far, d), otherUnits = listOf(u), excluded = excluded)))
                continue
            }
            val alone = if (c.sum == n) digits.firstOrNull { it != d && held(it) == CellSet.single(x) } else null
            if (alone != null) {
                beats.add(Beat(WHY, Say("Le %1\$@ doit servir, et il n'a qu'une place dans le groupe : %2\$@. Cette case le prend, et perd le %3\$@.", Digit(alone), Cell(x), Digit(d)),
                    paint = Paint(cells = listOf(x), on = listOf(CandidateRef(x, alone)), excluded = excluded)))
                continue
            }
            val left = own - CellSet.peers[x] - CellSet.single(x)
            val others = group - CellSet.single(x)
            val room = digits.sumOf { minOf(c.most[it], most(if (it == d) left else held(it) and others)) }
            beats.add(Beat(WHY, Say("Si %1\$@, qui est dans le groupe, prenait le %2\$@, les %3\$@ autres cases du groupe ne pourraient recevoir que %4\$@ chiffres en tout. L'une d'elles resterait vide : le %2\$@ est donc impossible en %1\$@.", Cell(x), Digit(d), Count(n - 1), Count(room)),
                paint = Paint(cells = c.cells, on = refs(left, d), excluded = excluded)))
        }
    }
    // Un candidat retiré dans le groupe garde la couleur du retrait.
    val gone = c.eliminations.toSet()
    val overview = Paint(
        cells = c.cells,
        otherCells = c.supports.flatMap { (inUnit(it.unit, it.digit) - group).cells }.distinct(),
        on = shape.on.filter { it !in gone },
        off = c.supports.flatMap { refs(inUnit(it.unit, it.digit) - group, it.digit) }.filter { it !in gone },
        otherUnits = c.supports.map { it.unit }.distinct(),
    )
    return CoachStep(tactic, eliminations = c.eliminations, beats = beats, overview = overview)
}

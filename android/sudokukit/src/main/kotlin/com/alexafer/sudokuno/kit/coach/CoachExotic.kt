package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.CandidateRef
import com.alexafer.sudokuno.kit.Placement
import com.alexafer.sudokuno.kit.Sudoku
import com.alexafer.sudokuno.kit.coach.Say.Arg.Cell
import com.alexafer.sudokuno.kit.coach.Say.Arg.Cells
import com.alexafer.sudokuno.kit.coach.Say.Arg.Count
import com.alexafer.sudokuno.kit.coach.Say.Arg.Digit
import com.alexafer.sudokuno.kit.coach.Say.Arg.Digits
import com.alexafer.sudokuno.kit.coach.Say.Arg.Node
import com.alexafer.sudokuno.kit.coach.Say.Arg.Zone
import com.alexafer.sudokuno.kit.coach.Say.Arg.Zones
import com.alexafer.sudokuno.kit.combinations
import com.alexafer.sudokuno.kit.popcount

/*
 * Motifs des grilles extrêmes : feux d'artifice, exclusion par paire, oddagones, tridagone, Exocet, ensembles
 * multi-secteurs, poisson mutant. Chaque règle est démontrée en commentaire : aucune n'est admise « parce qu'elle marche ».
 * Traduction de CoachExotic.swift : l'ordre de parcours fait partie du contrat. Les boucles chaudes n'allouent rien.
 */

private fun CoachBoard.has(c: Int, d: Int): Boolean = cand[c] and Sudoku.bit(d) != 0

private fun maskOf(digits: List<Int>): Int = digits.fold(0) { acc, d -> acc or Sudoku.bit(d) }

/** Les paires (i, j) de 0, 1, 2. */
private val linePairs = listOf(0 to 1, 0 to 2, 1 to 2)

// --- Feux d'artifice ---

/** Dans l'unité `u`, hors du bloc `box`, le chiffre n'a pas d'autre place que `wing` (et il reste à placer sur `u`). */
private fun CoachBoard.onlyAtWing(u: Int, box: CellSet, d: Int, wing: Int): Boolean {
    val lo = places[d].lo and CellSet.units[u].lo
    val hi = places[d].hi and CellSet.units[u].hi
    if (lo or hi == 0L) return false
    val outLo = lo and box.lo.inv()
    val outHi = hi and box.hi.inv()
    return if (wing < 64) outHi == 0L && outLo and (1L shl wing).inv() == 0L else outLo == 0L && outHi and (1L shl (wing - 64)).inv() == 0L
}

/**
 * Un chiffre d « explose » depuis la case x (ligne r, colonne c, bloc b) vers y (sur r) et z (sur c), hors du bloc,
 * si d n'a pas d'autre place que y sur r hors du bloc, ni que z sur c hors du bloc.
 * Preuve : si d n'est ni en y ni en z, il est dans b à la fois sur r et sur c, donc en x. d est toujours en x, y ou z.
 */
private fun CoachBoard.fireworkDigits(x: Int, y: Int, z: Int): Int {
    val box = CellSet.units[18 + Sudoku.box(x)]
    var out = 0
    for (d in 1..9) {
        if (onlyAtWing(Sudoku.row(x), box, d, y) && onlyAtWing(9 + Sudoku.col(x), box, d, z)) out = out or Sudoku.bit(d)
    }
    return out
}

private fun CoachBoard.wings(x: Int, u: Int): List<Int> = ((empty and CellSet.units[u]) - CellSet.units[18 + Sudoku.box(x)]).cells

/** Les cases vides du bloc de x, hors de sa ligne et de sa colonne. */
private fun CoachBoard.offCross(x: Int): List<Int> =
    ((empty and CellSet.units[18 + Sudoku.box(x)]) - CellSet.units[Sudoku.row(x)] - CellSet.units[9 + Sudoku.col(x)]).cells

internal fun CoachBoard.fireworkTriple(): CoachStep? {
    for (x in empty.cells) {
        val r = Sudoku.row(x)
        val c = 9 + Sudoku.col(x)
        val b = 18 + Sudoku.box(x)
        val down = wings(x, c)
        for (y in wings(x, r)) for (z in down) {
            val found = fireworkDigits(x, y, z) and (cand[x] or cand[y] or cand[z])
            if (popcount(found) < 3) continue
            for (t in combinations(digitList(found), 3)) {
                val mask = maskOf(t)
                val trio = listOf(x, y, z)
                // Trois chiffres, trois cases, chacun au moins une fois : chacun exactement une fois.
                // Un tel chiffre ailleurs dans le bloc, hors de la croix, irait à la fois en y et en z : impossible.
                val off = refs(offCross(x), mask)
                val elim = refs(trio, mask.inv()) + off
                if (elim.isEmpty()) continue
                val why = arrayListOf(
                    Say("Prends l'un de ces chiffres. S'il n'est ni en %1\$@ ni en %2\$@, il est dans %3\$@ à la fois pour %4\$@ et pour %5\$@ : c'est donc leur croisement, %6\$@.", Cell(y), Cell(z), Zone(b), Zone(r), Zone(c), Cell(x)),
                    Say("Chacun des trois chiffres occupe ainsi au moins une des trois cases : ils les remplissent toutes, et chacun n'y va qu'une fois."),
                )
                if (off.isNotEmpty()) {
                    why.add(Say("Ailleurs dans %1\$@, hors de la croix, un de ces chiffres devrait aller en %2\$@ et en %3\$@ à la fois : c'est exclu aussi.", Zone(b), Cell(y), Cell(z)))
                }
                return CoachStep(Tactic.FIREWORK_TRIPLE, eliminations = elim,
                    look = listOf(
                        Say("Regarde la croix formée par %1\$@ et %2\$@, qui se coupent en %3\$@.", Zone(r), Zone(c), Cell(x)),
                        Say("Hors de %1\$@, les chiffres %2\$@ n'y ont que deux places possibles : %3\$@ et %4\$@.", Zone(b), Digits(t), Cell(y), Cell(z)),
                    ),
                    why = why, paint = Paint(units = listOf(r, c), cells = listOf(x), otherCells = listOf(y, z), on = refs(trio, mask)))
            }
        }
    }
    return null
}

/**
 * Deux doubles feux d'artifice aux mêmes ailes : x1 (r1, c1) et x2 (r2, c2), ailes y (r1, c2) et z (r2, c1).
 * Quatre chiffres occupent chacun au moins une des quatre cases, donc exactement une ; ceux de x1 ne vont pas en x2, et inversement.
 */
internal fun CoachBoard.fireworkQuad(): CoachStep? {
    val free = empty.cells
    for (i in free.indices) for (j in i + 1 until free.size) {
        val x1 = free[i]
        val x2 = free[j]
        if (Sudoku.row(x1) / 3 == Sudoku.row(x2) / 3 || Sudoku.col(x1) / 3 == Sudoku.col(x2) / 3) continue
        val y = Sudoku.row(x1) * 9 + Sudoku.col(x2)
        val z = Sudoku.row(x2) * 9 + Sudoku.col(x1)
        if (y !in empty || z !in empty) continue
        val one = fireworkDigits(x1, y, z)
        if (popcount(one) < 2) continue
        val two = fireworkDigits(x2, z, y)
        if (popcount(two) < 2) continue
        for (p in combinations(digitList(one), 2)) for (q in combinations(digitList(two), 2)) {
            val pm = maskOf(p)
            val qm = maskOf(q)
            if (pm and qm != 0) continue
            // Dans le bloc d'un croisement, hors de la croix : le chiffre irait aux deux ailes à la fois, impossible.
            val elim = refs(listOf(x1), pm.inv()) + refs(listOf(x2), qm.inv()) + refs(listOf(y, z), (pm or qm).inv()) +
                refs(offCross(x1), pm) + refs(offCross(x2), qm)
            if (elim.isEmpty()) continue
            return CoachStep(Tactic.FIREWORK_QUAD, eliminations = elim,
                look = listOf(
                    Say("Les cases %1\$@ forment un rectangle sur quatre blocs.", Cells(listOf(x1, y, z, x2))),
                    Say("Sur la ligne et la colonne de %1\$@, les chiffres %2\$@ n'ont hors de son bloc que les places %3\$@ et %4\$@.", Cell(x1), Digits(p), Cell(y), Cell(z)),
                    Say("Sur la ligne et la colonne de %1\$@, les chiffres %2\$@ n'ont hors de son bloc que les places %3\$@ et %4\$@.", Cell(x2), Digits(q), Cell(y), Cell(z)),
                ),
                why = listOf(
                    Say("Un de ces chiffres absent des deux ailes %1\$@ et %2\$@ va forcément au croisement de sa ligne et de sa colonne.", Cell(y), Cell(z)),
                    Say("Quatre chiffres occupent donc chacun au moins une des quatre cases : ils les remplissent toutes, et %1\$@ ne garde que %2\$@, %3\$@ que %4\$@.", Cell(x1), Digits(p), Cell(x2), Digits(q)),
                    Say("Ailleurs dans le bloc d'un croisement, hors de la croix, son chiffre devrait aller aux deux ailes à la fois : c'est exclu aussi."),
                ),
                paint = Paint(cells = listOf(x1, x2), otherCells = listOf(y, z), on = refs(listOf(x1, y, z), pm), off = refs(listOf(x2, y, z), qm)))
        }
    }
    return null
}

// --- Exclusion par paire ---

/** Les cases qui voient toutes les places de d dans l'ensemble (`LockedSet.seen`) contiennent-elles c ? */
private fun seenAt(seen: LongArray, d: Int, c: Int): Boolean =
    if (c < 64) seen[2 * d] and (1L shl c) != 0L else seen[2 * d + 1] and (1L shl (c - 64)) != 0L

/**
 * Deux cases : on essaie toutes leurs paires de chiffres. Une paire qui prend deux chiffres à un ensemble presque
 * verrouillé (N cases, N + 1 chiffres) n'y laisse que N − 1 chiffres pour N cases : elle est impossible.
 */
internal fun CoachBoard.alignedPairExclusion(): CoachStep? {
    // Rangés par taille : ceux de 1 à 4 cases sont en tête.
    val all = almostLockedSets
    var count = 0
    while (count < all.size && all[count].size <= 4) count++
    val sets = Array(count) { all[it] }
    val seen = Array(count) { sets[it].seen(this) }
    val aroundP = IntArray(count)
    val near = IntArray(count)
    val kills = IntArray(9)
    val free = empty.cells
    for (i in free.indices) {
        val p = free[i]
        if (popcount(cand[p]) > 5) continue
        var around = 0
        for (k in 0 until count) if (sets[k].mask and cand[p] != 0 && p !in sets[k].cells) aroundP[around++] = k
        for (j in i + 1 until free.size) {
            val q = free[j]
            if (popcount(cand[q]) > 5 || (Sudoku.row(p) / 3 != Sudoku.row(q) / 3 && Sudoku.col(p) / 3 != Sudoku.col(q) / 3)) continue
            var size = 0
            for (n in 0 until around) { val k = aroundP[n]; if (sets[k].mask and cand[q] != 0 && q !in sets[k].cells) near[size++] = k }
            if (size < 2) continue
            val sees = Sudoku.sees(p, q)

            /** Ensemble qui interdit « a en p, b en q », -1 si les deux cases se voient et a = b, -2 si la paire est possible. */
            fun killer(a: Int, b: Int): Int {
                if (a == b) return if (sees) -1 else -2
                for (n in 0 until size) { val s = seen[near[n]]; if (seenAt(s, a, p) && seenAt(s, b, q)) return near[n] }
                return -2
            }
            for (turn in 0..1) {
                val c = if (turn == 0) p else q
                val o = if (turn == 0) q else p
                val partners = Sudoku.digits(cand[o])
                candidate@ for (a in Sudoku.digits(cand[c])) {
                    for (n in partners.indices) {
                        kills[n] = if (turn == 0) killer(a, partners[n]) else killer(partners[n], a)
                        if (kills[n] == -2) continue@candidate
                    }
                    val why = ArrayList<Say>()
                    var used = CellSet.EMPTY
                    for (n in partners.indices) {
                        val b = partners[n]
                        if (kills[n] < 0) {
                            why.add(Say("Avec le %1\$@ aussi en %2\$@ : les deux cases se voient, c'est impossible.", Digit(b), Cell(o)))
                            continue
                        }
                        val s = sets[kills[n]]
                        used = used or s.cells
                        why.add(
                            if (s.size == 1) Say("Avec le %1\$@ en %2\$@ : la case %3\$@ perdrait ses deux candidats.", Digit(b), Cell(o), Cell(s.cells.first))
                            else Say("Avec le %1\$@ en %2\$@ : les %3\$@ cases %4\$@ n'auraient plus que %5\$@ chiffres.", Digit(b), Cell(o), Count(s.size), Cells(s.cells.cells), Count(s.size - 1)),
                        )
                    }
                    why.add(Say("Aucune possibilité ne reste en %1\$@ : le %2\$@ n'est donc pas en %3\$@.", Cell(o), Digit(a), Cell(c)))
                    val target = listOf(CandidateRef(c, a))
                    return CoachStep(Tactic.ALIGNED_PAIR, eliminations = target,
                        look = listOf(Say("Prends ensemble les cases %1\$@ et %2\$@, et essaie le %3\$@ en %1\$@.", Cell(c), Cell(o), Digit(a))),
                        why = why, paint = Paint(cells = listOf(c, o), otherCells = used.cells, on = target, off = refs(listOf(o), cand[o])))
                }
            }
        }
    }
    return null
}

// --- Rectangle étendu ---

/** Ce qu'un motif impossible permet de retirer, et pourquoi. */
private class Guarded(val eliminations: List<CandidateRef>, val why: List<Say>)

/**
 * Un motif impossible sans ses candidats « gardiens » (ceux hors de `mask`) : l'un d'eux au moins est vrai.
 * Une seule case les porte tous : elle prend l'un d'eux. Un seul chiffre : il est dans l'une de ces cases.
 */
private fun CoachBoard.guardians(cells: List<Int>, mask: Int): Guarded? {
    if (cells.isEmpty()) return null
    if (cells.size == 1) {
        val elim = refs(cells, mask)
        if (elim.isEmpty()) return null
        return Guarded(elim, listOf(Say("Seule %1\$@ peut éviter cela : elle prend forcément un de ses autres candidats, %2\$@.", Cell(cells[0]), Digits(digitList(cand[cells[0]] and mask.inv())))))
    }
    val extra = union(cells) and mask.inv()
    if (popcount(extra) != 1) return null
    val d = lowestDigit(extra)
    val elim = places[d] and CellSet.of(cells).seenByAll
    if (elim.isEmpty) return null
    return Guarded(refs(elim, d), listOf(Say("Pour l'éviter, le %1\$@ est forcément dans l'une de ces cases : %2\$@. Une case qui les voit toutes ne peut pas l'avoir.", Digit(d), Cells(cells))))
}

/**
 * Six cases : deux lignes d'une même bande, trois colonnes de trois blocs différents (ou l'inverse), trois chiffres.
 * Si elles ne contenaient que ces chiffres, chaque ligne en aurait une permutation : échanger les deux lignes
 * donnerait une seconde solution.
 */
internal fun CoachBoard.extendedRectangle(): CoachStep? {
    if (!uniqueness) return null
    for (turned in listOf(false, true)) for (band in 0 until 3) for (pair in linePairs) {
        fun at(l: Int, k: Int) = if (turned) k * 9 + l else l * 9 + k
        val l1 = band * 3 + pair.first
        val l2 = band * 3 + pair.second
        for (i in 0 until 27) {
            val a = i / 9
            val b = 3 + i / 3 % 3
            val c = 6 + i % 3
            val cells = listOf(at(l1, a), at(l1, b), at(l1, c), at(l2, a), at(l2, b), at(l2, c))
            if (cells.any { values[it] != 0 }) continue
            val digits = digitList(union(cells))
            if (digits.size < 4) continue
            for (t in combinations(digits, 3)) {
                val mask = maskOf(t)
                if (cells.any { cand[it] and mask == 0 }) continue
                val odd = cells.filter { cand[it] and mask.inv() != 0 }
                val g = guardians(odd, mask) ?: continue
                return CoachStep(Tactic.EXTENDED_RECTANGLE, eliminations = g.eliminations,
                    look = listOf(Say("Les six cases %1\$@ sont sur deux lignes ou colonnes et trois blocs. Hormis %2\$@, elles ne contiennent que les chiffres %3\$@.", Cells(cells), Cells(odd), Digits(t))),
                    why = listOf(Say("Si toutes ne contenaient que ces trois chiffres, on pourrait échanger les deux rangées sans gêner le reste : la grille aurait deux solutions. Or elle n'en a qu'une.")) + g.why,
                    paint = Paint(cells = cells, on = refs(cells, mask), off = refs(odd, mask.inv())))
            }
        }
    }
    return null
}

// --- Oddagone à deux chiffres ---

/** Suit les boucles de `length` cases parmi `pool`, sans rien allouer avant d'en tenir une qui a une chance de servir. */
private class LoopSearch(val b: CoachBoard, val pool: IntArray, val mask: Int, val length: Int) {
    val path = IntArray(length)
    /** Cases de la boucle qui ont un candidat en plus, dans l'ordre du parcours. */
    val odd = IntArray(3)
    var oddCount = 0
    var found: Guarded? = null

    fun start(s: Int): Boolean {
        path[0] = s
        oddCount = 0
        if (b.cand[s] != mask) odd[oddCount++] = s
        return extend(1)
    }

    private fun extend(size: Int): Boolean {
        val last = path[size - 1]
        if (size == length) {
            if (!Sudoku.sees(last, path[0]) || oddCount == 0) return false
            if (oddCount > 1) {
                var extra = 0
                for (i in 0 until oddCount) extra = extra or b.cand[odd[i]]
                if (popcount(extra and mask.inv()) != 1) return false
            }
            found = b.guardians(odd.take(oddCount).sorted(), mask)
            return found != null
        }
        next@ for (c in pool) {
            if (c <= path[0] || !Sudoku.sees(c, last)) continue
            for (i in 1 until size) if (path[i] == c) continue@next
            val isOdd = b.cand[c] != mask
            if (isOdd && oddCount == 3) continue
            if (isOdd) odd[oddCount++] = c
            path[size] = c
            if (extend(size + 1)) return true
            if (isOdd) oddCount--
        }
        return false
    }
}

/**
 * Une boucle de cases en nombre impair, chacune voyant la suivante. Avec deux chiffres seulement il faudrait alterner,
 * ce qui est impossible sur une boucle impaire : un gardien est vrai. (N'utilise pas l'unicité.)
 */
internal fun CoachBoard.bivalueOddagon(): CoachStep? {
    for (x in 1..9) for (y in x + 1..9) {
        val mask = Sudoku.bit(x) or Sudoku.bit(y)
        val pool = (places[x] and places[y]).cells
        if (pool.size < 5 || pool.count { cand[it] == mask } < 3) continue
        val cells = pool.toIntArray()
        for (length in 5..7 step 2) {
            val search = LoopSearch(this, cells, mask, length)
            for (s in cells) {
                if (!search.start(s)) continue
                val g = search.found!!
                val path = search.path.asList()
                return CoachStep(Tactic.BIVALUE_ODDAGON, eliminations = g.eliminations,
                    look = listOf(Say("Suis la boucle %1\$@ : chaque case voit la suivante, la dernière voit la première, et toutes peuvent contenir le %2\$@ et le %3\$@.", Cells(path), Digit(x), Digit(y))),
                    why = listOf(Say("Avec ces deux chiffres seulement, il faudrait les alterner d'une case à l'autre. Sur une boucle de %1\$@ cases, un nombre impair, on finit toujours avec deux voisines identiques : c'est impossible.", Count(length))) + g.why,
                    paint = Paint(cells = path, on = refs(path, mask), off = refs(search.odd.take(search.oddCount), mask.inv())))
            }
        }
    }
    return null
}

// --- Tridagone ---

/** Les six façons de choisir trois cases d'un bloc, une par ligne et par colonne (`[colonne de la ligne 0, 1, 2]`). */
private val transversals = arrayOf(
    intArrayOf(0, 1, 2), intArrayOf(1, 2, 0), intArrayOf(2, 0, 1), intArrayOf(0, 2, 1), intArrayOf(1, 0, 2), intArrayOf(2, 1, 0),
)

/**
 * `impossibleTridagon[((a * 6 + b) * 6 + c) * 6 + d]` : quatre blocs en rectangle (a b / c d) avec ces diagonales ne peuvent
 * pas recevoir trois chiffres. Établi en essayant les 6⁴ remplissages, sans s'appuyer sur la théorie des parités.
 */
private val impossibleTridagon: BooleanArray by lazy {
    // Un remplissage p donne le chiffre de chaque ligne ; celui de chaque colonne s'en déduit.
    fun rowsApart(p: IntArray, q: IntArray) = (0 until 3).all { p[it] != q[it] }
    fun colsApart(t: IntArray, p: IntArray, u: IntArray, q: IntArray) = (0 until 3).all { k -> p[t.indexOf(k)] != q[u.indexOf(k)] }
    BooleanArray(6 * 6 * 6 * 6) { code ->
        val a = transversals[code / 216]
        val b = transversals[code / 36 % 6]
        val c = transversals[code / 6 % 6]
        val d = transversals[code % 6]
        transversals.none { p ->
            transversals.any { q ->
                rowsApart(p, q) && transversals.any { r ->
                    colsApart(a, p, c, r) && transversals.any { s -> rowsApart(r, s) && colsApart(b, q, d, s) }
                }
            }
        }
    }
}

internal class Tridagon(val cells: List<Int>, val digits: List<Int>, val mask: Int, val guards: List<Int>)

/** Une diagonale possible d'un bloc : ses trois cases, dont celles qui ont autre chose que les trois chiffres. */
private class Diagonal(val t: Int, val cells: List<Int>, val guards: List<Int>)

/** Les tridagones présents, avec au plus `limit` cases gardiennes. */
internal fun CoachBoard.tridagons(limit: Int): List<Tridagon> {
    val out = ArrayList<Tridagon>()
    val options = Array(9) { ArrayList<Diagonal>(6) }
    for (x in 1..9) for (y in x + 1..9) for (z in y + 1..9) {
        val mask = Sudoku.bit(x) or Sudoku.bit(y) or Sudoku.bit(z)
        // Par bloc : diagonales dont les trois cases ont encore au moins deux des trois chiffres.
        for (b in 0 until 9) {
            options[b].clear()
            val corner = b / 3 * 27 + b % 3 * 3
            for (t in 0 until 6) {
                val way = transversals[t]
                var guards = 0
                var fits = true
                for (r in 0 until 3) {
                    val c = corner + r * 9 + way[r]
                    if (values[c] != 0 || popcount(cand[c] and mask) < 2) { fits = false; break }
                    if (cand[c] and mask.inv() != 0) guards++
                }
                if (!fits || guards > limit) continue
                val cells = List(3) { corner + it * 9 + way[it] }
                options[b].add(Diagonal(t, cells, cells.filter { cand[it] and mask.inv() != 0 }))
            }
        }
        for ((r1, r2) in linePairs) for ((c1, c2) in linePairs) {
            val o0 = options[r1 * 3 + c1]
            val o1 = options[r1 * 3 + c2]
            val o2 = options[r2 * 3 + c1]
            val o3 = options[r2 * 3 + c2]
            if (o0.isEmpty() || o1.isEmpty() || o2.isEmpty() || o3.isEmpty()) continue
            for (a in o0) for (b in o1) {
                val two = a.guards.size + b.guards.size
                if (two > limit) continue
                for (c in o2) {
                    val three = two + c.guards.size
                    if (three > limit) continue
                    for (d in o3) {
                        val count = three + d.guards.size
                        if (count > limit || count == 0 || !impossibleTridagon[((a.t * 6 + b.t) * 6 + c.t) * 6 + d.t]) continue
                        out.add(Tridagon(a.cells + b.cells + c.cells + d.cells, listOf(x, y, z), mask, a.guards + b.guards + c.guards + d.guards))
                    }
                }
            }
        }
    }
    return out
}

internal fun tridagonLook(t: Tridagon): List<Say> = listOf(
    Say("Quatre blocs en rectangle ont chacun trois cases, une par ligne et une par colonne : %1\$@.", Cells(t.cells)),
    Say("Hormis %1\$@, ces douze cases ne contiennent que les chiffres %2\$@.", Cells(t.guards), Digits(t.digits)),
)

internal val tridagonRule = Say("Remplir ces douze cases avec ces trois chiffres seulement est impossible : dans cette disposition, tous les essais finissent avec deux chiffres identiques sur une même ligne ou colonne.")

internal fun CoachBoard.tridagon(): CoachStep? {
    for (t in tridagons(limit = 4)) {
        val g = guardians(t.guards, t.mask) ?: continue
        return CoachStep(Tactic.TRIDAGON, eliminations = g.eliminations, look = tridagonLook(t), why = listOf(tridagonRule) + g.why,
            paint = Paint(cells = t.cells, on = refs(t.cells, t.mask), off = refs(t.guards, t.mask.inv())))
    }
    return null
}

// --- Exocet ---

/**
 * Junior Exocet. Dans une bande : deux cases de base (même bloc, même ligne), 3 ou 4 chiffres en tout ; une cible dans
 * chacun des deux autres blocs, sur les deux autres lignes ; leurs compagnes (même colonne, dernière ligne) sans aucun
 * chiffre de base. Les trois colonnes de croisement passent par les cibles et la troisième case de la base.
 *
 * Preuve. Soit p un chiffre vrai de la base. Dans la bande, p n'est ni ailleurs sur la ligne de base, ni dans la
 * troisième colonne (même bloc), ni dans une compagne : sur les colonnes de croisement, il n'y va que dans une cible.
 * Or p occupe chacune des trois colonnes, et hors de la bande deux rangées couvrent toutes ses places (deux au plus).
 * Il est donc dans une cible au moins. Les deux chiffres vrais de la base remplissent ainsi les deux cibles, un chacun.
 */
internal fun CoachBoard.exocet(): CoachStep? {
    for (turned in listOf(false, true)) for (baseLine in 0 until 9) for (stack in 0 until 3) for (skip in 0 until 3) {
        fun at(l: Int, k: Int) = if (turned) k * 9 + l else l * 9 + k
        val base = (0 until 3).filter { it != skip }.map { at(baseLine, stack * 3 + it) }
        if (values[base[0]] != 0 || values[base[1]] != 0) continue
        val mask = union(base)
        if (popcount(mask) !in 3..4) continue
        val rest = (0 until 3).map { baseLine / 3 * 3 + it }.filter { it != baseLine }
        val far = (0 until 3).filter { it != stack }
        for (turn in 0..1) for (i in 0 until 9) {
            val step = exocet(turned, baseLine, base, mask, rest[turn], rest[1 - turn], stack * 3 + skip, far[0] * 3 + i / 3, far[1] * 3 + i % 3)
            if (step != null) return step
        }
    }
    return null
}

/** Un Exocet précis : base, cibles en (l1, k1) et (l2, k2), colonnes de croisement k0, k1 et k2. */
private fun CoachBoard.exocet(turned: Boolean, baseLine: Int, base: List<Int>, mask: Int, l1: Int, l2: Int, k0: Int, k1: Int, k2: Int): CoachStep? {
    fun at(l: Int, k: Int) = if (turned) k * 9 + l else l * 9 + k
    val targets = listOf(at(l1, k1), at(l2, k2))
    val mates = listOf(at(l2, k1), at(l1, k2))
    if (targets.any { values[it] != 0 || cand[it] and mask == 0 }) return null
    if (mates.any { if (values[it] != 0) mask and Sudoku.bit(values[it]) != 0 else cand[it] and mask != 0 }) return null
    val crossing = intArrayOf(k0, k1, k2)
    // Miroirs : le chiffre de la cible 1 est aussi dans l'autre bloc, à côté de la cible 2 (et inversement).
    val mirrors = listOf(
        (0 until 3).map { at(l2, k2 / 3 * 3 + it) }.filter { it != targets[1] },
        (0 until 3).map { at(l1, k1 / 3 * 3 + it) }.filter { it != targets[0] },
    )
    // Chiffres qui peuvent aller dans chaque cible.
    val allowed = IntArray(2)
    val crossed = ArrayList<Int>()
    val mirrored = ArrayList<Int>()
    val lines = IntArray(3)
    for (d in Sudoku.digits(mask)) {
        // Pour chaque colonne de croisement, les lignes hors de la bande où d est posé ou possible (un bit par ligne).
        for (n in 0 until 3) {
            lines[n] = 0
            for (l in 0 until 9) {
                if (l / 3 == baseLine / 3) continue
                val c = at(l, crossing[n])
                if (values[c] == d || has(c, d)) lines[n] = lines[n] or (1 shl l)
            }
        }
        // Couverture avec la colonne n : une seule ligne, ou une seule autre colonne, suffit pour le reste.
        fun mixed(n: Int): Boolean {
            val a = lines[(n + 1) % 3]
            val b = lines[(n + 2) % 3]
            return lines[n] != 0 && (a == 0 || b == 0 || popcount(a or b) <= 1)
        }
        val rows = popcount(lines[0] or lines[1] or lines[2])
        val columns = lines.count { it != 0 }
        // Deux couvertures au plus : deux rangées, ou une rangée et une colonne de croisement, ou deux colonnes.
        // Sinon, le motif n'est pas un Exocet.
        if (rows > 2 && !mixed(0) && !mixed(1) && !mixed(2)) return null
        // Une seule couverture suffit : il faudrait d dans les deux cibles, impossible.
        val single = rows <= 1 || columns <= 1
        for (t in 0..1) {
            if (single || !has(targets[t], d)) continue
            // Couvert par la colonne d'une cible : si d était dans cette cible, il manquerait une de ses trois places.
            if (mixed(t + 1)) { crossed.add(d); continue }
            if (mirrors[t].none { values[it] == d || has(it, d) }) { mirrored.add(d); continue }
            allowed[t] = allowed[t] or Sudoku.bit(d)
        }
    }
    // Couples encore possibles : p en cible 1, q en cible 2, et les deux dans la base.
    val inTarget = IntArray(2)
    val inBase = IntArray(2)
    for (p in Sudoku.digits(allowed[0])) for (q in Sudoku.digits(allowed[1])) {
        if (p == q) continue
        for (turn in 0..1) {
            val x = if (turn == 0) p else q
            val y = if (turn == 0) q else p
            if (!has(base[0], x) || !has(base[1], y)) continue
            inTarget[0] = inTarget[0] or Sudoku.bit(p)
            inTarget[1] = inTarget[1] or Sudoku.bit(q)
            inBase[0] = inBase[0] or Sudoku.bit(x)
            inBase[1] = inBase[1] or Sudoku.bit(y)
        }
    }
    if (inBase[0] == 0) return null
    val elim = (0..1).flatMap { refs(listOf(targets[it]), inTarget[it].inv()) } + (0..1).flatMap { refs(listOf(base[it]), inBase[it].inv()) }
    if (elim.isEmpty()) return null
    fun cross(k: Int) = if (turned) k else 9 + k
    val why = arrayListOf(
        Say("Prends un chiffre vrai de la base. Dans ces trois blocs, il ne peut croiser %1\$@ que dans une cible : partout ailleurs, la base ou les compagnes l'excluent.", Zones(crossing.sorted().map(::cross))),
        Say("Il lui faut une place sur chacune des trois, et hors de ces blocs il n'en a que deux au plus. Il occupe donc une des cibles."),
        Say("La base a deux chiffres et il y a deux cibles : elles prennent exactement les deux chiffres de la base, un chacune. Tout autre candidat y est impossible."),
    )
    val gone = digitList(mask and inBase[0].inv() and inBase[1].inv())
    if (crossed.isNotEmpty()) why.add(Say("Si la cible prenait un chiffre dont les autres places dépendent de sa propre rangée (%1\$@), il lui manquerait une place : exclu.", Digits(crossed.distinct())))
    if (mirrored.isNotEmpty()) why.add(Say("Le chiffre d'une cible doit aussi trouver place à côté de l'autre cible. Ce n'est pas possible ici pour : %1\$@.", Digits(mirrored.distinct())))
    if (gone.isNotEmpty()) why.add(Say("Un chiffre qui ne peut aller dans aucune cible n'est pas non plus dans la base : %1\$@.", Digits(gone)))
    return CoachStep(Tactic.EXOCET, eliminations = elim,
        look = listOf(
            Say("La base : %1\$@, avec les seuls candidats %2\$@.", Cells(base), Digits(digitList(mask))),
            Say("Les cibles : %1\$@ et %2\$@, dans les deux blocs voisins. Leurs compagnes %3\$@ n'ont aucun de ces chiffres.", Cell(targets[0]), Cell(targets[1]), Cells(mates)),
        ),
        why = why, paint = Paint(units = crossing.map(::cross), cells = base, otherCells = targets, on = refs(base, mask), off = refs(targets, mask)))
}

// --- Ensemble multi-secteurs ---

/**
 * N cases au croisement de quelques lignes et colonnes. Les chiffres « maison » sont comptés par ligne, les autres
 * par colonne. Chaque case consomme un de ces N comptes, et aucun ne sert deux fois : tous servent, dans le groupe.
 * Chaque chiffre compté disparaît donc du reste de sa ligne ou de sa colonne.
 */
internal fun CoachBoard.multiSectorLockedSet(): CoachStep? {
    var bestSize = Int.MAX_VALUE
    var bestRows = 0
    var bestCols = 0
    var bestHome = 0
    // Environ 500 x 500 combinaisons : les unions de candidats sont calculées une fois pour toutes.
    val byRow = SectorTable(this, byRow = true)
    val byCol = SectorTable(this, byRow = false)
    for (rowSet in 1 until 512) {
        if (popcount(rowSet) !in 2..7) continue
        for (home in 1 until 511) {
            if (popcount(home) !in 2..7) continue
            var cols = 0
            var balance = 0
            for (c in 0 until 9) {
                val gain = byCol.empties(c, rowSet) - popcount(byCol.union(c, rowSet) and home.inv())
                if (gain > 0) { cols = cols or (1 shl c); balance += gain }
            }
            if (cols and (cols - 1) == 0) continue
            var size = 0
            var left = rowSet
            while (left != 0 && balance >= 0) {
                val r = Integer.numberOfTrailingZeros(left)
                left = left and (left - 1)
                size += byRow.empties(r, cols)
                balance -= popcount(byRow.union(r, cols) and home)
            }
            if (balance != 0 || size >= bestSize) continue
            if (!byRow.cleans(rowSet, cols, home) && !byCol.cleans(cols, rowSet, home.inv())) continue
            bestSize = size
            bestRows = rowSet
            bestCols = cols
            bestHome = home
        }
    }
    if (bestSize == Int.MAX_VALUE) return null

    val r = (0 until 9).filter { bestRows and (1 shl it) != 0 }
    val c = (0 until 9).filter { bestCols and (1 shl it) != 0 }
    val away = Sudoku.ALL_DIGITS and bestHome.inv()
    val cells = r.flatMap { x -> c.map { x * 9 + it } }.filter { values[it] == 0 }
    val look = arrayListOf(Say("Prends les %1\$@ cases vides au croisement de %2\$@ et de %3\$@.", Count(bestSize), Zones(r), Zones(c.map { 9 + it })))
    val elim = ArrayList<CandidateRef>()
    for (u in r + c.map { 9 + it }) {
        val inside = CellSet.units[u]
        val m = union(cells.filter { it in inside }) and (if (u < 9) bestHome else away)
        if (m != 0) look.add(Say("Compte dans %1\$@ : %2\$@.", Zone(u), Digits(digitList(m))))
        elim.addAll(refs(((empty and inside) - CellSet.of(cells)).cells, m))
    }
    return CoachStep(Tactic.MULTI_SECTOR, eliminations = elim, look = look,
        why = listOf(
            Say("Cela fait %1\$@ chiffres comptés, pour %1\$@ cases. Chaque case en utilise un, et un même compte ne sert qu'une fois : ils servent donc tous.", Count(bestSize)),
            Say("Chaque chiffre compté est ainsi placé dans le groupe : il disparaît du reste de sa ligne ou de sa colonne."),
        ),
        paint = Paint(cells = cells, on = refs(cells, bestHome), off = refs(cells, away)))
}

/** Pour chaque ligne (ou colonne) et chaque choix de colonnes (ou de lignes) : les candidats et le nombre de cases vides. */
private class SectorTable(b: CoachBoard, byRow: Boolean) {
    private val unions = IntArray(9 * 512)
    private val free = IntArray(9)

    init {
        for (l in 0 until 9) {
            for (k in 0 until 9) if (b.values[if (byRow) l * 9 + k else k * 9 + l] == 0) free[l] = free[l] or (1 shl k)
            for (set in 1 until 512) {
                val k = Integer.numberOfTrailingZeros(set)
                unions[l * 512 + set] = unions[l * 512 + (set and (set - 1))] or b.cand[if (byRow) l * 9 + k else k * 9 + l]
            }
        }
    }

    fun union(l: Int, set: Int): Int = unions[l * 512 + set]
    fun empties(l: Int, set: Int): Int = popcount(free[l] and set)

    /** Un chiffre compté (`digits`) dans une de ces lignes a-t-il encore une place hors du groupe ? */
    fun cleans(lines: Int, set: Int, digits: Int): Boolean {
        for (l in 0 until 9) {
            if (lines and (1 shl l) != 0 && union(l, set) and union(l, set xor 511) and digits != 0) return true
        }
        return false
    }
}

// --- Poisson mutant ---

/** Couvre les cases de base par `n` autres zones, avec deux nageoires au plus. S'arrête à la première couverture utile. */
private class MutantCover(val places: CellSet, val n: Int) {
    var cellsLo = 0L
    var cellsHi = 0L
    val covers = IntArray(n)
    var fins = CellSet.EMPTY
    var elim = CellSet.EMPTY

    /** `left` : cases encore à couvrir. `used` : zones déjà prises, base comprise (un bit par zone). */
    fun search(leftLo: Long, leftHi: Long, count: Int, used: Int, fin1: Int, fin2: Int): Boolean {
        if (leftLo or leftHi == 0L) {
            if (count != n) return false
            var lo = 0L
            var hi = 0L
            for (u in covers) { val s = CellSet.units[u]; lo = lo or s.lo; hi = hi or s.hi }
            lo = lo and places.lo and cellsLo.inv()
            hi = hi and places.hi and cellsHi.inv()
            if (fin1 >= 0) { val p = CellSet.peers[fin1]; lo = lo and p.lo; hi = hi and p.hi }
            if (fin2 >= 0) { val p = CellSet.peers[fin2]; lo = lo and p.lo; hi = hi and p.hi }
            if (lo or hi == 0L) return false
            elim = CellSet(lo, hi)
            fins = CellSet.of(listOf(fin1, fin2).filter { it >= 0 })
            return true
        }
        val c = if (leftLo != 0L) java.lang.Long.numberOfTrailingZeros(leftLo) else 64 + java.lang.Long.numberOfTrailingZeros(leftHi)
        if (count < n) {
            for (u in Sudoku.unitsOfCell[c]) {
                if (used and (1 shl u) != 0) continue
                val s = CellSet.units[u]
                covers[count] = u
                if (search(leftLo and s.lo.inv(), leftHi and s.hi.inv(), count + 1, used or (1 shl u), fin1, fin2)) return true
            }
        }
        if (fin2 >= 0) return false
        val lo = if (c < 64) leftLo and (1L shl c).inv() else leftLo
        val hi = if (c < 64) leftHi else leftHi and (1L shl (c - 64)).inv()
        return if (fin1 < 0) search(lo, hi, count, used, c, -1) else search(lo, hi, count, used, fin1, c)
    }
}

/**
 * Poisson de taille 2 ou 3 dont les zones sont quelconques (lignes, colonnes et blocs mêlés), deux nageoires au plus.
 * Même preuve que les autres poissons : n zones sans case commune demandent n chiffres, n zones les couvrent.
 */
internal fun CoachBoard.mutantFish(): CoachStep? {
    val units = IntArray(27)
    val lo = LongArray(27)
    val hi = LongArray(27)
    for (n in 2..3) for (d in 1..9) {
        var size = 0
        for (u in 0 until 27) {
            val s = inUnit(u, d)
            if (s.count in 2..5) { units[size] = u; lo[size] = s.lo; hi[size] = s.hi; size++ }
        }
        val cover = MutantCover(places[d], n)
        // Combinaisons de n zones, dans l'ordre de `combinations` ; les zones de base n'ont pas de case commune.
        for (i in 0 until size) for (j in i + 1 until size) {
            if ((lo[i] and lo[j]) or (hi[i] and hi[j]) != 0L) continue
            for (k in if (n == 2) j..j else j + 1 until size) {
                val cellsLo = lo[i] or lo[j] or lo[k]
                val cellsHi = hi[i] or hi[j] or hi[k]
                if (n == 3 && (lo[k] and (lo[i] or lo[j])) or (hi[k] and (hi[i] or hi[j])) != 0L) continue
                cover.cellsLo = cellsLo
                cover.cellsHi = cellsHi
                if (!cover.search(cellsLo, cellsHi, 0, (1 shl units[i]) or (1 shl units[j]) or (1 shl units[k]), -1, -1)) continue
                val combo = if (n == 2) listOf(units[i], units[j]) else listOf(units[i], units[j], units[k])
                val covers = cover.covers.toList()
                val fins = cover.fins
                val look = arrayListOf(Say("Ne regarde que le %1\$@, dans %2\$@ zones sans case commune : %3\$@. Ses places tombent dans %2\$@ autres zones : %4\$@.", Digit(d), Count(n), Zones(combo), Zones(covers)))
                val why = arrayListOf(Say("Ces %1\$@ zones demandent chacune un %2\$@, et chaque zone qui les couvre ne peut en recevoir qu'un. Celles-ci ont donc toutes le leur, et n'en acceptent pas d'autre.", Count(n), Digit(d)))
                if (!fins.isEmpty) {
                    look.add(Say("Seule exception, la nageoire : %1\$@.", Cells(fins.cells)))
                    why.add(Say("Si le %1\$@ est plutôt dans la nageoire, il disparaît des cases qu'elle voit. Une case concernée dans les deux cas perd le %1\$@ quoi qu'il arrive.", Digit(d)))
                }
                val shape = CellSet(cellsLo, cellsHi) - fins
                return CoachStep(Tactic.MUTANT_FISH, eliminations = refs(cover.elim, d), look = look, why = why,
                    paint = Paint(units = combo + covers, cells = shape.cells, otherCells = fins.cells, on = refs(shape, d), off = refs(fins, d)))
            }
        }
    }
    return null
}

// --- Filets forçants ---

/** Les conséquences d'une possibilité, tirées avec des singletons seulement. Chaque coup garde ceux dont il dépend. */
private class NetBranch(values: IntArray, candidates: IntArray) {
    val values: IntArray = values.copyOf()
    private val cand = candidates.copyOf()
    /** Pour chaque candidat (`case * 9 + chiffre - 1`), le coup qui l'a retiré, ou -1. Ne change plus une fois écrit. */
    val cause = IntArray(729) { -1 }

    // Les coups, dans l'ordre. Unité : -1 = singleton nu, -2 = départ.
    private var count = 0
    val cells = IntArray(81)
    val digits = IntArray(81)
    val units = IntArray(81)
    /** Le coup qui remplit chaque case. */
    val moveAt = IntArray(81) { -1 }
    private val sizes = IntArray(81)

    fun place(c: Int, d: Int, unit: Int) {
        val k = count++
        cells[k] = c
        digits[k] = d
        units[k] = unit
        moveAt[c] = k
        var others = cand[c] and Sudoku.bit(d).inv()
        while (others != 0) { cause[c * 9 + Integer.numberOfTrailingZeros(others)] = k; others = others and (others - 1) }
        values[c] = d
        cand[c] = 0
        for (p in Sudoku.peers[c]) if (cand[p] and Sudoku.bit(d) != 0) {
            cand[p] = cand[p] and Sudoku.bit(d).inv()
            cause[p * 9 + d - 1] = k
        }
    }

    /** Déroule tout. Faux si la possibilité se contredit. */
    fun run(): Boolean {
        search@ while (true) {
            for (c in 0 until 81) {
                if (values[c] != 0) continue
                if (cand[c] == 0) return false
                if (cand[c] and (cand[c] - 1) == 0) { place(c, lowestDigit(cand[c]), -1); continue@search }
            }
            for (u in 0 until 27) {
                var once = 0
                var twice = 0
                var done = 0
                for (c in Sudoku.units[u]) {
                    if (values[c] != 0) done = done or Sudoku.bit(values[c])
                    twice = twice or (once and cand[c])
                    once = once or cand[c]
                }
                if (once or done != Sudoku.ALL_DIGITS) return false
                val single = once and twice.inv()
                if (single != 0) {
                    val d = lowestDigit(single)
                    place(Sudoku.units[u].first { cand[it] and Sudoku.bit(d) != 0 }, d, u)
                    continue@search
                }
            }
            return true
        }
    }

    /** Marque les coups dont dépend celui-ci, lui compris. */
    private fun needed(k: Int): BooleanArray {
        val out = BooleanArray(count)
        val stack = IntArray(count)
        var size = 1
        stack[0] = k
        out[k] = true
        fun need(p: Int) { if (p >= 0 && !out[p]) { out[p] = true; stack[size++] = p } }
        while (size > 0) {
            val i = stack[--size]
            val c = cells[i]
            when (val u = units[i]) {
                -2 -> {}
                -1 -> for (e in 0 until 9) need(cause[c * 9 + e])
                else -> for (x in Sudoku.units[u]) if (x != c) need(cause[x * 9 + digits[i] - 1])
            }
        }
        return out
    }

    /** Les coups dont dépend celui-ci, lui compris, dans l'ordre. */
    fun trace(k: Int): List<Int> { val n = needed(k); return n.indices.filter { n[it] } }

    /** Leur nombre, calculé une seule fois par coup : la question revient des dizaines de milliers de fois. */
    fun traceSize(k: Int): Int {
        if (sizes[k] == 0) sizes[k] = needed(k).count { it }
        return sizes[k]
    }
}

/** Un départ : les candidats d'une case (`unit` = -1), ou les places d'un chiffre dans une zone. */
private class NetStart(val options: List<CandidateRef>, val unit: Int)

/** Toutes les possibilités d'une case, ou d'un chiffre dans une zone, mènent à la même conclusion. */
internal fun CoachBoard.forcingNet(only: Tactic?): CoachStep? {
    val memo = arrayOfNulls<NetBranch>(729)
    val tried = BooleanArray(729)
    fun branch(r: CandidateRef): NetBranch? {
        val key = r.cell * 9 + r.digit - 1
        if (!tried[key]) {
            tried[key] = true
            val b = NetBranch(values, cand)
            b.place(r.cell, r.digit, -2)
            if (b.run()) memo[key] = b
        }
        return memo[key]
    }
    val free = empty.cells
    val starts = ArrayList<NetStart>()
    if (only != Tactic.REGION_FORCING_NET) for (c in free) if (popcount(cand[c]) > 1) starts.add(NetStart(refs(listOf(c), cand[c]), -1))
    if (only != Tactic.CELL_FORCING_NET) for (u in 0 until 27) for (d in 1..9) {
        val s = inUnit(u, d)
        if (s.count >= 2) starts.add(NetStart(refs(s, d), u))
    }

    var best: NetStart? = null
    var bestCost = Int.MAX_VALUE
    var bestCell = 0
    var bestDigit = 0
    var isTrue = false
    for (s in starts) {
        val branches = s.options.mapNotNull(::branch)
        if (branches.size != s.options.size) continue
        for (c in free) {
            var m = cand[c]
            while (m != 0) {
                val d = lowestDigit(m)
                m = m and (m - 1)
                var placed = true
                var removed = true
                for (i in branches.indices) {
                    val b = branches[i]
                    if (b.values[c] != d) placed = false
                    if (b.cause[c * 9 + d - 1] < 0) removed = false
                    if (!placed && !removed) break
                }
                if (!placed && !removed) continue
                var cost = 0
                for (i in branches.indices) {
                    val b = branches[i]
                    cost += b.traceSize(if (placed) b.moveAt[c] else b.cause[c * 9 + d - 1])
                    if (cost >= bestCost) break
                }
                if (cost >= bestCost) continue
                best = s
                bestCost = cost
                bestCell = c
                bestDigit = d
                isTrue = placed
            }
        }
    }
    if (best == null) return null

    val options = best.options
    val start = Paint(units = if (best.unit >= 0) listOf(best.unit) else emptyList(), cells = options.map { it.cell }.distinct(), on = options)
    val look = if (best.unit < 0) {
        Say("La case %1\$@ contient forcément l'un de ces chiffres : %2\$@. Essaie-les tous.", Cell(options[0].cell), Digits(options.map { it.digit }))
    } else {
        Say("Dans %1\$@, le %2\$@ est forcément dans l'une de ces cases : %3\$@. Essaie-les toutes.", Zone(best.unit), Digit(options[0].digit), Cells(options.map { it.cell }))
    }
    val beats = arrayListOf(Beat(Beat.Role.LOOK, listOf(look), start))
    val goal = InferenceNode(bestDigit, bestCell)
    for (option in options) {
        val b = branch(option)!!
        val trace = b.trace(if (isTrue) b.moveAt[bestCell] else b.cause[bestCell * 9 + bestDigit - 1])
        val on = ArrayList<CandidateRef>()
        trace.forEachIndexed { i, k ->
            val c = b.cells[k]
            val d = b.digits[k]
            val u = b.units[k]
            on.add(CandidateRef(c, d))
            val lines = arrayListOf(
                when (u) {
                    -2 -> Say("Si %1\$@ est vrai :", Node(InferenceNode(d, c)))
                    -1 -> Say("%1\$@ prend le %2\$@ : c'est son seul candidat restant.", Cell(c), Digit(d))
                    else -> Say("%1\$@ prend le %2\$@ : c'est sa seule place dans %3\$@.", Cell(c), Digit(d), Zone(u))
                },
            )
            val isLast = i == trace.size - 1
            if (isLast) lines.add(if (isTrue) Say("Donc %1\$@ est vrai.", Node(goal)) else Say("Donc %1\$@ est faux.", Node(goal)))
            beats.add(Beat(Beat.Role.WHY, lines, Paint(units = if (u >= 0) listOf(u) else emptyList(), cells = listOf(c), on = on.toList(),
                off = if (isLast && !isTrue) goal.candidates else emptyList())))
        }
    }
    return CoachStep(if (best.unit < 0) Tactic.CELL_FORCING_NET else Tactic.REGION_FORCING_NET,
        placements = if (isTrue) listOf(Placement(bestCell, bestDigit)) else emptyList(),
        eliminations = if (isTrue) emptyList() else goal.candidates, beats = beats, overview = start,
        conclusion = listOf(
            if (isTrue) Say("Toutes les possibilités mènent à la même conclusion : %1\$@ est vrai.", Node(goal))
            else Say("Toutes les possibilités mènent à la même conclusion : %1\$@ est faux.", Node(goal)),
        ))
}

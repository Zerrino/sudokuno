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
import com.alexafer.sudokuno.kit.coach.Say.Arg.Node
import com.alexafer.sudokuno.kit.coach.Say.Arg.Zone
import com.alexafer.sudokuno.kit.coach.Say.Arg.Zones
import com.alexafer.sudokuno.kit.combinations
import com.alexafer.sudokuno.kit.popcount

/*
 * Motifs des grilles extrêmes : feux d'artifice, exclusion par paire, oddagones, tridagone, ensembles
 * multi-secteurs, poisson mutant. Chaque règle est démontrée en commentaire : aucune n'est admise « parce qu'elle marche ».
 * Traduction de CoachExotic.swift : l'ordre de parcours fait partie du contrat. Les boucles chaudes n'allouent rien.
 */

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
                val wings = listOf(y, z)
                val whole = refs(trio, mask)
                val paint = Paint(units = listOf(r, c), cells = listOf(x), otherCells = wings, on = whole, otherUnits = listOf(b))
                val beats = arrayListOf(
                    Beat(LOOK, Say("Regarde la croix formée par %1\$@ et %2\$@, qui se coupent en %3\$@.", Zone(r), Zone(c), Cell(x)), paint = Paint(units = listOf(r, c), cells = listOf(x))),
                    Beat(LOOK, Say("Sans compter %1\$@, chacun de ces chiffres y a deux places au plus, toujours les mêmes : %3\$@ et %4\$@. Ces chiffres sont : %2\$@.", Zone(b), Digits(t), Cell(y), Cell(z)),
                        paint = Paint(units = listOf(r, c), otherCells = wings, on = refs(wings, mask), otherUnits = listOf(b))),
                    Beat(WHY, Say("Prends l'un de ces chiffres et suppose qu'il n'est ni en %1\$@ ni en %2\$@. Alors %4\$@ doit le placer dans %3\$@, et %5\$@ aussi. Comme %3\$@ n'en contient qu'un, c'est la même case : le croisement, %6\$@.", Cell(y), Cell(z), Zone(b), Zone(r), Zone(c), Cell(x)),
                        paint = Paint(units = listOf(r, c), cells = listOf(x), on = refs(listOf(x), mask), otherUnits = listOf(b), faded = refs(wings, mask))),
                    Beat(WHY, Say("Chacun des trois chiffres occupe donc au moins une des trois cases. Trois chiffres pour trois cases : chacun en prend exactement une, et tout autre candidat y est impossible."),
                        paint = Paint(cells = listOf(x), otherCells = wings, on = whole, excluded = refs(trio, mask.inv()))),
                )
                if (off.isNotEmpty()) {
                    beats.add(Beat(WHY, Say("Si un de ces chiffres était ailleurs dans %1\$@, hors de la ligne et de la colonne, il devrait être en %2\$@ et en %3\$@ à la fois. Il ne resterait qu'une case pour les deux autres chiffres : impossible.", Zone(b), Cell(y), Cell(z)),
                        paint = Paint(cells = listOf(x), otherCells = wings, otherUnits = listOf(b), excluded = off)))
                }
                return CoachStep(Tactic.FIREWORK_TRIPLE, eliminations = elim, beats = beats, overview = paint)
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
            val crosses = listOf(x1, x2)
            val wings = listOf(y, z)
            val inside = refs(listOf(x1), pm.inv()) + refs(listOf(x2), qm.inv()) + refs(wings, (pm or qm).inv())
            // Dans le bloc d'un croisement, hors de la croix : le chiffre irait aux deux ailes à la fois, impossible.
            val spread = refs(offCross(x1), pm) + refs(offCross(x2), qm)
            val elim = inside + spread
            if (elim.isEmpty()) continue
            val square = listOf(x1, y, x2, z, x1)
            val on = refs(listOf(x1, y, z), pm)
            val off = refs(listOf(x2, y, z), qm)
            val boxes = crosses.map { 18 + Sudoku.box(it) }
            fun arms(x: Int) = listOf(Sudoku.row(x), 9 + Sudoku.col(x))
            val beats = arrayListOf(
                Beat(LOOK, Say("Les cases %1\$@ forment un rectangle sur quatre blocs.", Cells(listOf(x1, y, z, x2))), paint = Paint(cells = crosses, otherCells = wings, path = square)),
                Beat(LOOK, Say("Premier croisement, %1\$@ : sur sa ligne et sa colonne, sans compter son bloc, les chiffres %2\$@ ont deux places au plus, %3\$@ et %4\$@.", Cell(x1), Digits(p), Cell(y), Cell(z)),
                    paint = Paint(units = arms(x1), cells = listOf(x1), otherCells = wings, on = on, otherUnits = listOf(boxes[0]))),
                Beat(LOOK, Say("Second croisement, %1\$@ : sur sa ligne et sa colonne, sans compter son bloc, les chiffres %2\$@ ont deux places au plus, %3\$@ et %4\$@.", Cell(x2), Digits(q), Cell(y), Cell(z)),
                    paint = Paint(units = arms(x2), cells = listOf(x2), otherCells = wings, off = off, otherUnits = listOf(boxes[1]))),
                Beat(WHY, Say("Appelle %1\$@ et %2\$@ les ailes. Prends un de ces chiffres. S'il n'est dans aucune aile, sa ligne et sa colonne le placent toutes les deux dans le bloc de son croisement. C'est la même case : le croisement.", Cell(y), Cell(z)),
                    paint = Paint(cells = crosses, on = refs(listOf(x1), pm), off = refs(listOf(x2), qm), otherUnits = boxes, faded = refs(wings, pm or qm))),
                Beat(WHY, Say("Chacun des quatre chiffres occupe donc au moins une des quatre cases : ils les remplissent, une case chacun. Chaque croisement ne garde que ses deux chiffres : %1\$@ garde %2\$@, et %3\$@ garde %4\$@.", Cell(x1), Digits(p), Cell(x2), Digits(q)),
                    paint = Paint(cells = crosses, otherCells = wings, on = on, off = off, excluded = inside)),
            )
            if (spread.isNotEmpty()) {
                beats.add(Beat(WHY, Say("Si un chiffre était ailleurs dans le bloc de son croisement, hors de sa ligne et de sa colonne, il devrait prendre les deux ailes. Il ne resterait que deux cases pour les trois autres chiffres : impossible."),
                    paint = Paint(cells = crosses, otherCells = wings, otherUnits = boxes, excluded = spread)))
            }
            return CoachStep(Tactic.FIREWORK_QUAD, eliminations = elim, beats = beats, overview = Paint(cells = crosses, otherCells = wings, on = on, off = off, path = square))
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
                    val target = listOf(CandidateRef(c, a))
                    val pair = listOf(c, o)
                    val beats = arrayListOf(Beat(LOOK, Say("Prends les cases %1\$@ et %2\$@. Mets le %3\$@ en %1\$@ pour voir, puis essaie chaque candidat de %2\$@ avec lui.", Cell(c), Cell(o), Digit(a)),
                        paint = Paint(cells = pair, on = target, off = refs(listOf(o), cand[o]))))
                    var used = CellSet.EMPTY
                    // Un temps par paire, avec le groupe qu'elle casse.
                    for (n in partners.indices) {
                        val b = partners[n]
                        val other = CandidateRef(o, b)
                        if (kills[n] < 0) {
                            beats.add(Beat(WHY, Say("Le %1\$@ aussi en %2\$@ ? Impossible : les deux cases se voient.", Digit(b), Cell(o)), paint = Paint(cells = pair, on = target, excluded = listOf(other))))
                            continue
                        }
                        val s = sets[kills[n]]
                        val group = s.cells.cells
                        used = used or s.cells
                        beats.add(Beat(WHY,
                            if (s.size == 1) Say("Avec le %1\$@ en %2\$@, la case %3\$@ voit les deux chiffres essayés et perd ses deux candidats : impossible.", Digit(b), Cell(o), Cell(group[0]))
                            else Say("Avec le %1\$@ en %2\$@, les %3\$@ cases %4\$@ perdent les deux chiffres essayés. Il ne leur reste pas assez de chiffres (%5\$@ pour %3\$@ cases) : impossible.", Digit(b), Cell(o), Count(s.size), Cells(group), Count(s.size - 1)),
                            paint = Paint(cells = pair, otherCells = group, on = target + other, excluded = refs(group, Sudoku.bit(a) or Sudoku.bit(b)))))
                    }
                    return CoachStep(Tactic.ALIGNED_PAIR, eliminations = target, beats = beats,
                        overview = Paint(cells = pair, otherCells = used.cells, on = target, off = refs(listOf(o), cand[o])),
                        conclusion = listOf(Say("Plus aucun candidat n'est possible en %1\$@ : le %2\$@ ne peut donc pas être en %3\$@.", Cell(o), Digit(a), Cell(c))))
                }
            }
        }
    }
    return null
}

// --- Rectangle étendu ---

/** Ce qu'un motif impossible permet de retirer, et pourquoi. */
private class Guarded(val eliminations: List<CandidateRef>, val why: Beat)

/**
 * Un motif impossible sans ses candidats « gardiens » (ceux hors de `mask`) : l'un d'eux au moins est vrai.
 * Une seule case les porte tous : elle prend l'un d'eux. Un seul chiffre : il est dans l'une de ces cases.
 */
private fun CoachBoard.guardians(cells: List<Int>, mask: Int): Guarded? {
    if (cells.isEmpty()) return null
    val extra = union(cells) and mask.inv()
    if (cells.size == 1) {
        val elim = refs(cells, mask)
        if (elim.isEmpty()) return null
        return Guarded(elim, Beat(WHY, Say("Seule %1\$@ a autre chose : elle prend donc un candidat en plus (%2\$@), et perd les chiffres du motif.", Cell(cells[0]), Digits(digitList(extra))),
            paint = Paint(cells = cells, off = refs(cells, extra), excluded = elim)))
    }
    if (popcount(extra) != 1) return null
    val d = lowestDigit(extra)
    val elim = refs(places[d] and CellSet.of(cells).seenByAll, d)
    if (elim.isEmpty()) return null
    return Guarded(elim, Beat(WHY, Say("Pour l'éviter, au moins une de ces cases prend le %1\$@ : %2\$@. Une case qui les voit toutes ne peut donc pas l'avoir.", Digit(d), Cells(cells)),
        paint = Paint(cells = cells, off = refs(cells, extra), excluded = elim)))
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
                val whole = Paint(cells = cells.take(3), otherCells = cells.drop(3), on = refs(cells, mask))
                val more = refs(odd, mask.inv())
                val paint = whole.copy(off = more)
                return CoachStep(Tactic.EXTENDED_RECTANGLE, eliminations = g.eliminations, beats = listOf(
                    Beat(LOOK, Say("Les six cases %1\$@ sont sur %2\$@ et dans les trois mêmes blocs. Toutes n'ont que les chiffres %3\$@, sauf %4\$@ (candidats en plus, en bleu).", Cells(cells), Zones(listOf(l1, l2).map { if (turned) 9 + it else it }), Digits(t), Cells(odd)), paint = paint),
                    Beat(WHY, Say("Avec ces trois chiffres seulement, chaque rangée les aurait tous les trois. On pourrait échanger les deux rangées de trois cases : chaque ligne, colonne et bloc garderait les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une."),
                        paint = whole.copy(faded = more)),
                    g.why,
                ), overview = paint)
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
                val loop = path + path[0]
                val more = refs(search.odd.take(search.oddCount), mask.inv())
                val paint = Paint(cells = path, on = refs(path, mask), off = more, path = loop)
                fun turns(first: Int, second: Int) = path.mapIndexed { i, c -> CandidateRef(c, if (i % 2 == 0) first else second) }
                return CoachStep(Tactic.BIVALUE_ODDAGON, eliminations = g.eliminations, beats = listOf(
                    Beat(LOOK, Say("Suis la boucle %1\$@. Chaque case voit la suivante, et la dernière voit la première. Le %2\$@ et le %3\$@ sont possibles dans toutes.", Cells(path), Digit(x), Digit(y)), paint = paint),
                    Beat(WHY, Say("Avec ces deux chiffres seulement, il faudrait alterner d'une case à la suivante. La boucle a %1\$@ cases, un nombre impair : la dernière aurait le même chiffre que la première, alors qu'elles se voient. C'est impossible.", Count(length)),
                        paint = Paint(cells = listOf(path[0], path[length - 1]), on = turns(x, y), faded = turns(y, x) + more, path = loop)),
                    g.why,
                ), overview = paint)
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

/** Les trois cases de chaque bloc, puis le bloc dont le sens diffère des trois autres. */
private fun tridagonBlocks(t: Tridagon): Pair<List<List<Int>>, Int> {
    val blocks = t.cells.chunked(3)
    // Sens d'un bloc : la colonne de ses cases, de haut en bas, avance ou recule.
    val turns = blocks.map { (Sudoku.col(it[1]) - Sudoku.col(it[0]) + 3) % 3 == 1 }
    return blocks to turns.indexOf(turns.count { it } == 1)
}

internal fun CoachBoard.tridagonPaint(t: Tridagon): Paint {
    val (blocks, odd) = tridagonBlocks(t)
    return Paint(cells = blocks.filterIndexed { i, _ -> i != odd }.flatten(), otherCells = blocks[odd], on = refs(t.cells, t.mask), off = refs(t.guards, t.mask.inv()))
}

internal fun CoachBoard.tridagonLook(t: Tridagon): List<Beat> {
    val b = t.cells.chunked(3)
    val paint = tridagonPaint(t)
    return listOf(
        Beat(LOOK, Say("Quatre blocs forment un rectangle. Dans chacun, prends trois cases, une par ligne et une par colonne : %1\$@ ; %2\$@ ; %3\$@ ; %4\$@.", Cells(b[0]), Cells(b[1]), Cells(b[2]), Cells(b[3])),
            paint = Paint(cells = paint.cells, otherCells = paint.otherCells)),
        Beat(LOOK, Say("Ces douze cases n'ont que les chiffres %2\$@, sauf %1\$@ (candidats en plus, en bleu).", Cells(t.guards), Digits(t.digits)), paint = paint),
    )
}

internal fun tridagonRule(t: Tridagon): Say {
    val (blocks, odd) = tridagonBlocks(t)
    return Say("Avec ces trois chiffres seulement, on ne peut pas remplir les douze cases. Le sens des cases compte : trois blocs les ont dans un sens, et %1\$@ dans l'autre. Tous les remplissages donnent alors deux chiffres égaux sur une ligne ou une colonne.", Zone(18 + Sudoku.box(blocks[odd][0])))
}

internal fun CoachBoard.tridagon(): CoachStep? {
    for (t in tridagons(limit = 4)) {
        val g = guardians(t.guards, t.mask) ?: continue
        val paint = tridagonPaint(t)
        return CoachStep(Tactic.TRIDAGON, eliminations = g.eliminations, beats = tridagonLook(t) + Beat(WHY, tridagonRule(t), paint = paint) + g.why, overview = paint)
    }
    return null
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

    val rows = (0 until 9).filter { bestRows and (1 shl it) != 0 }
    val cols = (0 until 9).filter { bestCols and (1 shl it) != 0 }.map { 9 + it }
    val away = Sudoku.ALL_DIGITS and bestHome.inv()
    val cells = rows.flatMap { r -> cols.map { r * 9 + it - 9 } }.filter { values[it] == 0 }
    val paint = Paint(units = rows, cells = cells, on = refs(cells, bestHome), off = refs(cells, away), otherUnits = cols)
    val green = digitList(bestHome and union(cells))
    val blue = digitList(away and union(cells))
    val families = when {
        blue.isEmpty() -> Say("Ici, une seule famille de chiffres, la verte, comptée ligne par ligne : %1\$@.", Digits(green))
        green.isEmpty() -> Say("Ici, une seule famille de chiffres, la bleue, comptée colonne par colonne : %1\$@.", Digits(blue))
        else -> Say("Sépare les chiffres en deux familles. La verte se compte ligne par ligne : %1\$@. La bleue se compte colonne par colonne : %2\$@.", Digits(green), Digits(blue))
    }
    val beats = arrayListOf(
        Beat(LOOK, Say("Prends %2\$@, puis %3\$@. Garde les %1\$@ cases vides où elles se croisent.", Count(bestSize), Zones(rows), Zones(cols)), paint = Paint(units = rows, cells = cells, otherUnits = cols)),
        Beat(LOOK, families, paint = paint),
    )
    val elim = ArrayList<CandidateRef>()
    for (u in rows + cols) {
        val zone = CellSet.units[u]
        val mine = cells.filter { it in zone }
        val m = union(mine) and (if (u < 9) bestHome else away)
        if (m == 0) continue
        beats.add(
            if (u < 9) Beat(LOOK, Say("Dans %1\$@, ces cases peuvent recevoir, dans la famille verte : %2\$@.", Zone(u), Digits(digitList(m))), paint = Paint(units = listOf(u), cells = mine, on = refs(mine, m)))
            else Beat(LOOK, Say("Dans %1\$@, ces cases peuvent recevoir, dans la famille bleue : %2\$@.", Zone(u), Digits(digitList(m))), paint = Paint(units = listOf(u), cells = mine, off = refs(mine, m))),
        )
        elim.addAll(refs(((empty and zone) - CellSet.of(cells)).cells, m))
    }
    beats.add(Beat(WHY, Say("Additionne : cela fait %1\$@ emplacements, pour %1\$@ cases. Chaque case en utilise un. Un chiffre ne sert qu'une fois dans sa ligne ou sa colonne, donc aucun emplacement ne sert deux fois : ils servent tous.", Count(bestSize)), paint = paint))
    beats.add(Beat(WHY, Say("Chaque chiffre compté est donc pris par une case du groupe, dans la ligne ou la colonne où on l'a compté. Il disparaît du reste de cette ligne ou de cette colonne."), paint = paint))
    return CoachStep(Tactic.MULTI_SECTOR, eliminations = elim, beats = beats, overview = paint)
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
                return mixedFishStep(Tactic.MUTANT_FISH, d, combo, cover.covers.toList(), CellSet(cellsLo, cellsHi) - cover.fins, cover.fins, cover.elim)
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
    val goal = InferenceNode(bestDigit, bestCell)
    val target = goal.candidates
    // La case visée est annoncée, et reste marquée pendant tous les essais.
    val aim = start.copy(otherCells = listOf(bestCell), on = if (isTrue) start.on + target else start.on, excluded = if (isTrue) emptyList() else target)
    val beats = arrayListOf(Beat(LOOK, look, paint = start), Beat(LOOK, goalSay(goal, isTrue), paint = aim))
    val openings = openings(options.map { InferenceNode(it.digit, it.cell) })
    options.forEachIndexed { n, option ->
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
                    -2 -> openings[n]
                    -1 -> Say("%1\$@ prend le %2\$@ : c'est son seul candidat restant.", Cell(c), Digit(d))
                    else -> Say("%1\$@ prend le %2\$@ : c'est sa seule place dans %3\$@.", Cell(c), Digit(d), Zone(u))
                },
            )
            val isLast = i == trace.size - 1
            if (isLast) lines.add(if (isTrue) Say("Dans cet essai, %1\$@ est donc vrai.", Node(goal)) else Say("Dans cet essai, %1\$@ est donc faux.", Node(goal)))
            beats.add(Beat(WHY, lines, Paint(units = if (u >= 0) listOf(u) else emptyList(), cells = listOf(c), otherCells = listOf(bestCell), on = on.toList(),
                excluded = if (isLast && !isTrue) target else emptyList())))
        }
    }
    return CoachStep(if (best.unit < 0) Tactic.CELL_FORCING_NET else Tactic.REGION_FORCING_NET,
        placements = if (isTrue) listOf(Placement(bestCell, bestDigit)) else emptyList(),
        eliminations = if (isTrue) emptyList() else target, beats = beats, overview = start,
        conclusion = listOf(
            if (isTrue) Say("Toutes les possibilités mènent à la même conclusion : %1\$@ est vrai.", Node(goal))
            else Say("Toutes les possibilités mènent à la même conclusion : %1\$@ est faux.", Node(goal)),
        ))
}

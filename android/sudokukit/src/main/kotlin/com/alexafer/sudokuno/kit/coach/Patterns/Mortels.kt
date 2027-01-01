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
import com.alexafer.sudokuno.kit.popcount

/*
 * Lot Mortels : matrice unique, matrice moins une case, motif de Borescoper, motif de Qiu. Traduction de
 * Coach/Patterns/Mortels.swift : l'ordre de parcours fait partie du contrat.
 *
 * Preuve commune. Un motif est un groupe de cases VIDES (donc jamais un chiffre de départ), avec un ensemble T de chiffres.
 * Si chaque remplissage par T seulement a un « jumeau », un autre remplissage avec les mêmes chiffres dans chaque ligne,
 * colonne et bloc, alors la solution ne peut pas remplir le motif avec T : il y aurait une seconde solution. Donc au moins
 * un candidat hors de T (un « gardien ») est vrai, jamais « exactement un ». Les conclusions sont dans `guardianResult`.
 * Le jumeau doit respecter les règles du sudoku, pas nos notes : un candidat déjà retiré n'affaiblit rien.
 */

// --- Formes ---

private val linePairs = listOf(0 to 1, 0 to 2, 1 to 2)

/**
 * Trois rangées d'une même bande, une colonne dans chacun des trois blocs (ou l'inverse).
 * Avec quatre chiffres : 1 056 remplissages, tous ont un jumeau, et il suffit toujours d'échanger DEUX chiffres dans quatre
 * ou six cases. Avec cinq chiffres, 6 480 sur 27 480 n'en ont pas. Avec trois, c'est un rectangle étendu et une rangée de trop.
 */
private val matrixShapes: List<IntArray> by lazy {
    buildList {
        for (turned in listOf(false, true)) for (band in 0 until 3) for (i in 0 until 27) {
            val across = intArrayOf(i / 9, 3 + i / 3 % 3, 6 + i % 3)
            add(IntArray(9) { n ->
                val line = band * 3 + n / 3
                val k = across[n % 3]
                if (turned) k * 9 + line else line * 9 + k
            })
        }
    }
}

/** Une matrice privée d'une case : voir `rotatingPattern`. */
private val rotatingShapes: List<IntArray> by lazy { matrixShapes.flatMap { m -> m.map { gone -> without(m, gone) } } }

/**
 * Un bloc, deux de ses lignes et deux de ses colonnes : un carré. Un bras de deux cases prolonge les deux lignes dans un
 * autre bloc, un autre prolonge les deux colonnes. Huit cases et quatre chiffres : 384 remplissages, tous ont un jumeau.
 * Sans une case du carré, trois chiffres : 24 remplissages, tous ont un jumeau. Sept cases et quatre chiffres : 360 sur
 * 600 n'en ont pas. Les formes de sept cases sont cherchées d'abord : elles se lisent mieux.
 */
private val borescoperShapes: List<IntArray> by lazy {
    val seven = ArrayList<IntArray>()
    val eight = ArrayList<IntArray>()
    for (box in 0 until 9) {
        val r0 = box / 3 * 3
        val c0 = box % 3 * 3
        for ((i, j) in linePairs) for ((p, q) in linePairs) {
            val r1 = r0 + i
            val r2 = r0 + j
            val c1 = c0 + p
            val c2 = c0 + q
            val square = intArrayOf(r1 * 9 + c1, r1 * 9 + c2, r2 * 9 + c1, r2 * 9 + c2)
            for (k in 0 until 9) for (r in 0 until 9) {
                if (k / 3 == box % 3 || r / 3 == box / 3) continue
                val arms = intArrayOf(r1 * 9 + k, r2 * 9 + k, r * 9 + c1, r * 9 + c2)
                eight.add(square + arms)
                for (gone in square) seven.add(without(square, gone) + arms)
            }
        }
    }
    seven + eight
}

private fun without(cells: IntArray, gone: Int): IntArray = cells.filter { it != gone }.toIntArray()

private val tripleMasks = (1..Sudoku.ALL_DIGITS).filter { popcount(it) == 3 }.toIntArray()
private val quadMasks = (1..Sudoku.ALL_DIGITS).filter { popcount(it) == 4 }.toIntArray()

// --- Remplissages et jumeaux ---

/** Un remplissage permis du motif, et son jumeau : un chiffre par case, dans l'ordre des cases. */
private class Exchange(val fill: List<Int>, val twin: List<Int>) {
    /** Rangs des cases qui changent. */
    val moved: List<Int> get() = fill.indices.filter { fill[it] != twin[it] }
    val digits: Int get() = moved.fold(0) { acc, i -> acc or Sudoku.bit(fill[i]) }
    val cost: Int get() = popcount(digits) * 100 + moved.size
}

/** Les remplissages d'un motif avec les chiffres `mask`, et leurs jumeaux. Les tableaux servent à toute la recherche. */
private class Fillings(private val cand: IntArray, private val cells: IntArray, private val mask: Int) {
    private val zones = Array(cells.size) { Sudoku.unitsOfCell[cells[it]] }
    private val fill = IntArray(cells.size)
    /** Les chiffres du remplissage par zone. */
    private val footprint = IntArray(27)
    private val now = IntArray(cells.size)
    private val used = IntArray(27)
    private var best: List<Int>? = null
    private var cost = 0

    /**
     * Essaie, dans l'ordre, les remplissages permis par les candidats et par les règles. S'arrête quand `use`, qui reçoit le
     * remplissage et son jumeau, rend `false`. Rend `true` si tout a été essayé.
     */
    fun each(use: (IntArray, List<Int>?) -> Boolean): Boolean = go(0, use)

    private fun go(i: Int, use: (IntArray, List<Int>?) -> Boolean): Boolean {
        if (i == cells.size) {
            best = null
            cost = Int.MAX_VALUE
            twin(0, 0, 0)
            return use(fill, best)
        }
        val z = zones[i]
        var left = cand[cells[i]] and mask and (footprint[z[0]] or footprint[z[1]] or footprint[z[2]]).inv()
        while (left != 0) {
            val bit = left and -left
            left = left xor bit
            for (u in z) footprint[u] = footprint[u] or bit
            fill[i] = lowestDigit(bit)
            val more = go(i + 1, use)
            for (u in z) footprint[u] = footprint[u] and bit.inv()
            if (!more) return false
        }
        return true
    }

    /**
     * Le jumeau le plus simple d'un remplissage, d'après les seules règles : mêmes chiffres dans chaque zone (`footprint`), le
     * moins de chiffres déplacés, puis le moins de cases, puis le premier trouvé.
     */
    private fun twin(i: Int, moved: Int, digits: Int) {
        if (popcount(digits) * 100 + moved >= cost) return
        if (i == cells.size) {
            if (moved > 0) { best = now.asList().toList(); cost = popcount(digits) * 100 + moved }
            return
        }
        val z = zones[i]
        // Mêmes chiffres dans chaque zone : un chiffre par case, donc il suffit de ne jamais sortir de l'empreinte.
        var left = footprint[z[0]] and used[z[0]].inv() and footprint[z[1]] and used[z[1]].inv() and footprint[z[2]] and used[z[2]].inv()
        while (left != 0) {
            val bit = left and -left
            left = left xor bit
            for (u in z) used[u] = used[u] or bit
            now[i] = lowestDigit(bit)
            if (now[i] == fill[i]) twin(i + 1, moved, digits) else twin(i + 1, moved + 1, digits or Sudoku.bit(fill[i]))
            for (u in z) used[u] = used[u] and bit.inv()
        }
    }
}

/** Tous les remplissages permis, chacun avec son jumeau. `null` si l'un d'eux n'en a pas, ou s'il y en a plus de `limit`. */
private fun CoachBoard.exchanges(cells: IntArray, mask: Int, limit: Int): List<Exchange>? {
    val out = ArrayList<Exchange>()
    val all = Fillings(cand, cells, mask).each { fill, twin ->
        if (out.size >= limit || twin == null) false else out.add(Exchange(fill.toList(), twin))
    }
    return if (all) out else null
}

/** Pour un motif toujours mortel : l'exemple le plus simple à montrer. */
private fun CoachBoard.simplestExchange(cells: IntArray, mask: Int): Exchange? {
    var best: Exchange? = null
    var cost = Int.MAX_VALUE
    Fillings(cand, cells, mask).each { fill, twin ->
        if (twin != null) {
            val e = Exchange(fill.toList(), twin)
            if (e.cost < cost) { best = e; cost = e.cost }
        }
        cost > 204 // deux chiffres dans quatre cases : on ne fait pas plus simple
    }
    return best
}

/**
 * Une partie du motif porte-t-elle déjà le nom d'une autre technique ? Deux chiffres pour un rectangle ou une boucle,
 * trois pour deux rangées de trois cases, ou deux chiffres par case, chacun deux fois ou jamais dans une zone (BUG Lite).
 * Cette partie a moins de gardiens : c'est elle qu'il faut montrer.
 */
private fun CoachBoard.alreadyNamed(cells: IntArray, mask: Int): Boolean {
    val keep = IntArray(cells.size) { cand[cells[it]] and mask }
    val cellsIn = IntArray(27)
    val digitsIn = IntArray(270)
    for (pick in 1 until (1 shl cells.size)) {
        val size = popcount(pick)
        if (size !in 4..8) continue
        var all = 0
        var pairs = true // deux chiffres dans chaque case
        for (i in cells.indices) if (pick and (1 shl i) != 0) { all = all or keep[i]; if (popcount(keep[i]) != 2) pairs = false }
        val digits = popcount(all)
        if (digits > 3 && !pairs) continue
        cellsIn.fill(0)
        digitsIn.fill(0)
        for (i in cells.indices) if (pick and (1 shl i) != 0) for (u in Sudoku.unitsOfCell[cells[i]]) {
            cellsIn[u]++
            var m = keep[i]
            while (m != 0) { digitsIn[u * 10 + lowestDigit(m)]++; m = m and (m - 1) }
        }
        if (digits <= 2 && cellsIn.all { it == 0 || it == 2 }) return true
        if (digits == 3 && size == 6 && (0 until 18).all { cellsIn[it] != 1 && cellsIn[it] <= 3 } && (18 until 27).all { cellsIn[it] == 0 || cellsIn[it] == 2 } &&
            ((0 until 9).count { cellsIn[it] == 3 } == 2 || (9 until 18).count { cellsIn[it] == 3 } == 2)) return true
        if (pairs && digitsIn.all { it == 0 || it == 2 }) return true
    }
    return false
}

// --- Recherche ---

private class Deadly(val cells: List<Int>, val mask: Int, val result: GuardianResult, val exchanges: List<Exchange>)

private class Shape(val cells: IntArray, val mask: Int, val roof: Int, val extra: Int) {
    val list: List<Int> by lazy(LazyThreadSafetyMode.NONE) { cells.asList() }
}

/**
 * Le premier motif utile, dans l'ordre des types 1, 2, 4, 3. `ways` : 0 pour une forme toujours mortelle ; sinon, tous
 * les remplissages permis sont vérifiés, et un motif qui en a davantage est refusé (on ne pourrait pas tous les montrer).
 */
private fun CoachBoard.deadly(shapes: List<IntArray>, ways: Int = 0): Deadly? {
    if (!uniqueness) return null
    val found = ArrayList<Shape>()
    shape@ for (cells in shapes) {
        var all = 0
        for (c in cells) { if (values[c] != 0) continue@shape; all = all or cand[c] }
        val k = if (cells.size == 7) 3 else 4
        if (popcount(all) <= k) continue
        mask@ for (mask in if (k == 3) tripleMasks else quadMasks) {
            if (mask and all.inv() != 0) continue
            var n = 0
            // Les cases gardiennes, réduites aux zones qu'elles ont en commun (-1 : aucune).
            var row = -1
            var col = -1
            var box = -1
            for (c in cells) {
                if (cand[c] and mask == 0) continue@mask
                if (cand[c] and mask.inv() == 0) continue
                if (n++ == 0) { row = Sudoku.row(c); col = Sudoku.col(c); box = Sudoku.box(c); continue }
                if (Sudoku.row(c) != row) row = -1
                if (Sudoku.col(c) != col) col = -1
                if (Sudoku.box(c) != box) box = -1
            }
            val extra = all and mask.inv()
            // Type 1 : une case. Type 2 : un chiffre. Type 4 : deux cases. Type 3 : cinq chiffres au plus, une zone.
            if (n > 2 && popcount(extra) > 5) continue
            if (n != 1 && popcount(extra) != 1 && row < 0 && col < 0 && box < 0) continue
            found.add(Shape(cells, mask, n, extra))
        }
    }
    for (type in intArrayOf(1, 2, 4, 3)) for (f in found) {
        // Avec un seul chiffre en plus, le type 3 ne serait qu'un type 2 suivi d'un ensemble nu.
        if ((type == 1) != (f.roof == 1) || (type == 3 && popcount(f.extra) <= 1)) continue
        val g = guardianResult(f.list, f.mask, types = type..type) ?: continue
        if (alreadyNamed(f.cells, f.mask)) continue
        // Aucun remplissage permis : le motif ne menace rien, et l'explication serait trompeuse.
        val e = if (ways > 0) exchanges(f.cells, f.mask, ways).orEmpty() else listOfNotNull(simplestExchange(f.cells, f.mask))
        if (e.isNotEmpty()) return Deadly(f.list, f.mask, g, e)
    }
    return null
}

/** Matrice unique. */
internal fun CoachBoard.uniqueMatrix(): CoachStep? {
    val d = deadly(matrixShapes) ?: return null
    val rows = d.cells.map { Sudoku.row(it) }.distinct().sorted()
    val cols = d.cells.map { 9 + Sudoku.col(it) }.distinct().sorted()
    return deadlyStep(Tactic.UNIQUE_MATRIX, d, listOf(
        Beat(LOOK, Say("Regarde les neuf cases où %1\$@ croisent %2\$@. Elles sont dans trois blocs, trois cases par bloc.", Zones(rows), Zones(cols)), paint = Paint(units = rows, cells = d.cells, otherUnits = cols)),
    ), fillings = 1056)
}

/**
 * Matrice moins une case. 192 remplissages sur 864 n'ont pas de jumeau : le motif n'est donc mortel que si CHAQUE
 * remplissage permis par les candidats de la grille en a un. `exchanges` le vérifie ici, à chaque fois, et la preuve
 * commune ne demande rien de plus : la solution, si elle remplissait le motif avec T, serait l'un d'eux. Les types 1 à 4 en
 * découlent, car tous supposent seulement « la solution ne remplit pas le motif avec T ». On refuse un motif qui se remplit
 * de plus de quatre façons : l'explication les montre toutes.
 */
internal fun CoachBoard.rotatingPattern(): CoachStep? {
    val d = deadly(rotatingShapes, ways = 4) ?: return null
    return deadlyStep(Tactic.ROTATING_PATTERN, d, listOf(
        Beat(LOOK, Say("Regarde les huit cases %1\$@. Elles sont sur trois lignes et trois colonnes, dans trois blocs. Avec une neuvième case, elles rempliraient tous les croisements : il en manque une.", Cells(d.cells)), paint = Paint(cells = d.cells)),
    ), fillings = null)
}

/** Motif de Borescoper. */
internal fun CoachBoard.borescoper(): CoachStep? {
    val d = deadly(borescoperShapes) ?: return null
    // Les quatre dernières cases de la forme sont les bras : deux sur les lignes du carré, deux sur ses colonnes.
    val square = d.cells.dropLast(4)
    val arms = d.cells.takeLast(4)
    val box = 18 + Sudoku.box(square[0])
    val corners = if (square.size == 4) Say("Dans %1\$@, regarde %2\$@ : ce sont les quatre coins d'un carré ou d'un rectangle, sur deux lignes et deux colonnes.", Zone(box), Cells(square))
    else Say("Dans %1\$@, regarde %2\$@ : ce sont trois des quatre coins d'un carré ou d'un rectangle, sur deux lignes et deux colonnes.", Zone(box), Cells(square))
    return deadlyStep(Tactic.BORESCOPER, d, listOf(
        Beat(LOOK, corners, paint = Paint(units = listOf(box), cells = square)),
        Beat(LOOK, Say("Ajoute deux bras de deux cases. %1\$@ prolongent les deux lignes, dans un même bloc. %2\$@ prolongent les deux colonnes, dans un même bloc aussi.", Cells(arms.take(2)), Cells(arms.drop(2))), paint = Paint(cells = square, otherCells = arms)),
    ), fillings = if (square.size == 4) 384 else 24)
}

/** `fillings` : nombre de remplissages d'une forme toujours mortelle ; `null` : ceux de la grille sont tous dans `d`. */
private fun CoachBoard.deadlyStep(t: Tactic, d: Deadly, look: List<Beat>, fillings: Int?): CoachStep {
    val cells = d.cells
    val digits = digitList(d.mask)
    val roof = cells.filter { cand[it] and d.mask.inv() != 0 }
    val kept = refs(cells, d.mask)
    val guards = refs(roof, d.mask.inv())
    val whole = Paint(cells = cells, on = kept, faded = guards)
    val beats = ArrayList(look)
    beats.add(Beat(LOOK, Say("Ces %1\$@ cases n'ont que %2\$@ chiffres : %3\$@. Seule exception, des candidats en plus en %4\$@.", Count(cells.size), Count(digits.size), Digits(digits), Cells(roof)),
        paint = Paint(cells = cells, on = kept, off = guards)))
    val full = Say("Le motif serait complet si ces %1\$@ cases ne recevaient que ces %2\$@ chiffres.", Count(cells.size), Count(digits.size))
    if (fillings != null) {
        val e = d.exchanges[0]
        beats.add(Beat(WHY, full, Say("L'image montre un exemple."), paint = Paint(cells = cells, on = filled(cells, e.fill))))
        beats.addAll(exchangeBeats(cells, e, null))
        beats.add(Beat(WHY, Say("Ce n'est pas un hasard. Avec ces %1\$@ chiffres, il y a %2\$@ remplissages possibles, vérifiés un par un. Chacun peut être remplacé par un autre, avec les mêmes chiffres dans chaque ligne, colonne et bloc.", Count(digits.size), Count(fillings)), paint = whole))
        val all = arrayListOf(Say("Si le motif était complet, la grille aurait donc deux solutions. Or elle n'en a qu'une : ce cas est impossible."))
        if (kept.size < cells.size * digits.size) all.add(Say("Des candidats manquent dans le motif, mais cela n'y change rien : l'échange doit respecter les règles du sudoku, pas les candidats déjà retirés."))
        beats.add(Beat(WHY, all, whole))
    } else {
        val n = d.exchanges.size
        beats.add(Beat(WHY, full, if (n == 1) Say("D'après les candidats, il n'y a qu'une façon de les remplir ainsi.") else Say("D'après les candidats, il n'y a que %1\$@ façons de les remplir ainsi. Regarde-les toutes.", Count(n)), paint = whole))
        val seen = HashSet<List<Int>>()
        for (e in d.exchanges) {
            if (!seen.add(e.fill)) continue
            // Deux façons qui s'échangent l'une avec l'autre : une seule image.
            val both = d.exchanges.any { it.fill == e.twin } && seen.add(e.twin)
            beats.addAll(exchangeBeats(cells, e, if (both) Say("Voici une façon. Une autre s'obtient en déplaçant des chiffres : les deux vont ensemble.") else Say("Voici une façon. En déplaçant des chiffres, on en obtient une autre, que les règles permettent aussi.")))
        }
        beats.add(Beat(WHY, Say("Si le motif était complet, la grille aurait donc deux solutions. Or elle n'en a qu'une : ce cas est impossible."), paint = whole))
        beats.add(Beat(WHY, Say("Avec ce motif, il faut regarder chaque façon : dans une autre grille, l'une d'elles pourrait ne permettre aucun échange."), paint = whole))
    }
    return CoachStep(t, eliminations = d.result.eliminations, beats = beats + guardianBeats(d.result, cells) { d.mask },
        overview = Paint(units = d.result.units, cells = cells, otherCells = d.result.otherCells, on = kept, off = guards))
}

private fun filled(cells: List<Int>, fill: List<Int>): List<CandidateRef> = cells.indices.map { CandidateRef(cells[it], fill[it]) }

/**
 * Un remplissage puis son jumeau. `before` : ce qu'on dit du premier (`null` : il est déjà sur l'image précédente).
 * Deux chiffres : un échange se dit en une phrase. Sinon on montre le second remplissage ; s'il utilise un candidat déjà
 * retiré, qu'on ne peut pas colorier, on dit chaque case.
 */
private fun CoachBoard.exchangeBeats(cells: List<Int>, e: Exchange, before: Say?): List<Beat> {
    val all = filled(cells, e.fill)
    val moved = e.moved.map { all[it] }
    val still = all.filter { it !in moved }
    val digits = digitList(e.digits)
    val places = moved.map { it.cell }
    val others = still.map { it.cell }
    val beats = ArrayList<Beat>()
    if (before != null) beats.add(Beat(WHY, before, paint = Paint(cells = cells, on = all)))
    val same = Say("Chaque ligne, colonne et bloc garde les mêmes chiffres.")
    beats.add(when {
        digits.size == 2 -> Beat(WHY, Say("Échange le %1\$@ et le %2\$@ dans %3\$@.", Digit(digits[0]), Digit(digits[1]), Cells(places)), same,
            paint = Paint(cells = places, otherCells = others, on = moved.filter { it.digit == digits[0] }, off = moved.filter { it.digit == digits[1] }, faded = still))
        cells.indices.all { cand[cells[it]] and Sudoku.bit(e.twin[it]) != 0 } ->
            Beat(WHY, Say("Voici l'autre remplissage. Il change %1\$@ cases. Compare : chaque ligne, colonne et bloc a les mêmes chiffres que dans le premier.", Count(places.size)), paint = Paint(cells = cells, off = filled(cells, e.twin)))
        else -> Beat(WHY, e.moved.map { Say("En %1\$@, le %2\$@ devient le %3\$@.", Cell(cells[it]), Digit(e.fill[it]), Digit(e.twin[it])) } + same,
            Paint(cells = places, otherCells = others, on = moved, faded = still))
    })
    return beats
}

// --- Motif de Qiu ---

/**
 * Deux rangées d'une même bande, L1 et L2. On regarde leurs cases remplies, qu'on ne touchera pas. On relie deux d'entre
 * elles si elles sont face à face, ou si elles ont le même chiffre. Condition : cela fait UNE seule chaîne ouverte, et peut-être
 * des boucles fermées. Autrement dit, (colonnes à une seule case remplie) + (chiffres posés une seule fois) = 2.
 * Dans un bloc de la bande, deux colonnes c1 et c2 ; E = les chiffres qui n'ont de place, dans ce bloc, que dans leurs
 * cases de L1 et L2. Deux cases vides C1 (colonne c1) et C2 (colonne c2) d'une même rangée, dans une autre bande.
 * Conclusion : C1 et C2 ne prennent pas TOUTES LES DEUX un chiffre de E.
 *
 * Preuve. Sinon C1 = x et C2 = y. Dans le carré, x n'est pas en c1 (C1 l'a), donc il est en c2, et y en c1. On échange x et
 * y en C1 et C2 : leur rangée et leur bloc gardent leurs chiffres. Pour les colonnes, la paire {y, p} de L1/L2 en c1 doit
 * devenir {x, p}, et la paire {x, q} en c2 doit devenir {y, q}. Chaque chiffre reste dans deux des neuf paires : en reliant
 * les paires qui ont un chiffre commun, on obtient des boucles, et chaque boucle se remplit dans deux sens. Les blocs de la
 * bande gardent leurs chiffres, car c1 et c2 sont dans le même bloc. Les cases déjà remplies : aucune n'est celle de x ni
 * celle de y, donc leurs liens (face à face, même chiffre) n'ont pas changé. Celles de la chaîne ouverte sont toutes dans
 * une même boucle, et chaque lien impose le même sens aux deux cases qu'il relie : un des deux sens les respecte toutes.
 * Une boucle fermée de cases remplies ne bouge pas. On a une seconde solution. ∎
 * La preuve ne demande pas que les quatre cases du carré soient vides : deux suffisent.
 * Source : qiuyanzhe, http://forum.enjoysudoku.com/distinction-theory-t35042.html (règle 3.3, démonstration laconique).
 */
internal fun CoachBoard.qiuPattern(): CoachStep? {
    if (!uniqueness) return null
    for (type in intArrayOf(1, 2, 4, 3)) for (turned in listOf(false, true)) for (band in 0 until 3) for ((i, j) in linePairs) {
        fun at(line: Int, k: Int) = if (turned) k * 9 + line else line * 9 + k
        val l1 = band * 3 + i
        val l2 = band * 3 + j
        if (!oneOpenChain(IntArray(9) { values[at(l1, it)] }, IntArray(9) { values[at(l2, it)] })) continue
        for (block in 0 until 3) for ((p, q) in linePairs) {
            val c1 = block * 3 + p
            val c2 = block * 3 + q
            val first = CellSet.single(at(l1, c1)) or CellSet.single(at(l2, c1))
            val second = CellSet.single(at(l1, c2)) or CellSet.single(at(l2, c2))
            val square = first or second
            val box = 18 + Sudoku.box(at(l1, c1))
            var locked = 0
            for (d in 1..9) { val spots = inUnit(box, d); if (!spots.isEmpty && spots.isSubsetOf(square)) locked = locked or Sudoku.bit(d) }
            if (popcount(locked) < 2) continue
            for (r in 0 until 9) {
                if (r / 3 == band || values[at(r, c1)] != 0 || values[at(r, c2)] != 0) continue
                val pair = listOf(at(r, c1), at(r, c2))
                val g = guardianResult(pair, locked, types = type..type) ?: continue
                // Un exemple : x en C1 et de l'autre côté du carré, y à l'inverse. Sans lui, le motif ne menace rien.
                for (x in Sudoku.digits(cand[pair[0]] and locked)) {
                    if ((places[x] and second).isEmpty) continue
                    for (y in Sudoku.digits(cand[pair[1]] and locked)) {
                        if (y == x || (places[y] and first).isEmpty) continue
                        return qiuStep(listOf(l1, l2).map { if (turned) 9 + it else it }, box, first, second, locked, pair, x, y, g)
                    }
                }
            }
        }
    }
    return null
}

private fun CoachBoard.qiuStep(lines: List<Int>, box: Int, first: CellSet, second: CellSet, locked: Int, pair: List<Int>, x: Int, y: Int, g: GuardianResult): CoachStep {
    val square = ((first or second) and empty).cells
    val digits = digitList(locked)
    val fixed = lines.flatMap { Sudoku.units[it].asList() }.filter { values[it] != 0 }
    val chain = openChain(fixed, lines)
    val link = ArrayList<Say>()
    if (fixed.size == 1) {
        link.add(Say("Dans %1\$@, une seule case est déjà remplie : %2\$@.", Zones(lines), Cell(fixed[0])))
    } else {
        link.add(Say("Regarde les cases déjà remplies dans %1\$@. Relie deux de ces cases quand elles sont face à face, ou quand elles ont le même chiffre.", Zones(lines)))
        link.add(if (chain.size == 1) Say("Une seule case reste sans lien : %1\$@.", Cell(chain[0])) else Say("Une seule chaîne a deux bouts, de %1\$@ à %2\$@.", Cell(chain[0]), Cell(chain.last())))
        if (chain.size < fixed.size) link.add(Say("Les autres cases remplies forment des boucles fermées."))
    }
    val still = if (chain.size > 1) Say("Les cases remplies ne doivent pas bouger. Comme elles ne forment qu'une seule chaîne à deux bouts, elles gênent au plus une des deux suites : prends l'autre.") else Say("Les cases remplies ne doivent pas bouger. %1\$@ gêne au plus une des deux suites : prends l'autre.", Cell(chain[0]))
    val on = refs(square, locked)
    val ex = listOf(CandidateRef(pair[0], x)) + refs(places[x] and second, x)
    val wy = listOf(CandidateRef(pair[1], y)) + refs(places[y] and first, y)
    val held = Paint(units = lines, cells = chain, otherCells = fixed.filter { it !in chain }, path = if (chain.size > 1) chain else emptyList())
    val both = Paint(cells = pair, otherCells = square, on = refs(pair, locked), off = on)
    val beats = listOf(
        Beat(LOOK, link, held),
        Beat(LOOK, Say("Dans %1\$@, les chiffres %2\$@ n'ont de place qu'en %3\$@. Toutes ces cases sont dans %4\$@.", Zone(box), Digits(digits), Cells(square), Zones(lines)),
            paint = Paint(units = listOf(box), cells = square, on = on, otherUnits = lines)),
        Beat(LOOK, Say("Regarde aussi %1\$@, alignées avec ces cases mais dans un autre bloc. Le motif serait complet si elles prenaient toutes les deux un de ces chiffres : %2\$@.", Cells(pair), Digits(digits)), paint = both),
        Beat(WHY, Say("Suppose par exemple le %1\$@ en %2\$@ et le %3\$@ en %4\$@. Dans %5\$@, chacun est alors du côté de l'autre, comme sur l'image. Échange ces deux chiffres dans les deux cases et dans le bloc.", Digit(x), Cell(pair[0]), Digit(y), Cell(pair[1]), Zone(box)),
            paint = Paint(units = listOf(box), cells = pair, otherCells = square, on = ex, off = wy)),
        Beat(WHY, Say("Si le %1\$@ et le %2\$@ du bloc sont côte à côte dans une des deux rangées, tout reste juste. Sinon, dans %3\$@, chaque rangée a maintenant un des deux chiffres en double, et l'autre lui manque.", Digit(x), Digit(y), Zones(lines)), paint = Paint(units = lines, cells = square)),
        Beat(WHY, Say("Pour réparer, échange une des deux cases qui ont ce chiffre en double avec la case d'en face. Un autre chiffre est alors en double : recommence avec lui, jusqu'à ce que tout soit juste. Tu peux commencer par l'une ou l'autre de ces deux cases : les deux suites d'échanges n'ont aucune case en commun."), paint = Paint(units = lines, cells = square, otherCells = fixed)),
        Beat(WHY, still, paint = held),
        Beat(WHY, Say("La grille aurait donc deux solutions. Or elle n'en a qu'une : %1\$@ ne prennent pas toutes les deux un de ces chiffres.", Cells(pair)), paint = both),
    )
    return CoachStep(Tactic.QIU_PATTERN, eliminations = g.eliminations, beats = beats + guardianBeats(g, pair) { locked },
        overview = Paint(units = lines + g.units, cells = pair, otherCells = square + g.otherCells, on = refs(pair, locked), off = refs(pair, locked.inv())))
}

/** Les cases de la chaîne ouverte, d'un bout à l'autre : le plus petit bout d'abord. */
private fun CoachBoard.openChain(fixed: List<Int>, lines: List<Int>): List<Int> {
    val turned = lines[0] >= 9
    fun across(c: Int) = if (turned) Sudoku.row(c) else Sudoku.col(c)
    fun linked(a: Int, b: Int) = a != b && (across(a) == across(b) || values[a] == values[b])
    var now = fixed.firstOrNull { a -> fixed.count { linked(a, it) } < 2 } ?: return emptyList()
    val out = arrayListOf(now)
    while (true) {
        now = fixed.firstOrNull { linked(now, it) && it !in out } ?: return out
        out.add(now)
    }
}

/** Les cases remplies de ces deux rangées face à face forment-elles une seule chaîne ouverte ? */
private fun oneOpenChain(a: IntArray, b: IntArray): Boolean {
    val half = (0 until 9).count { (a[it] == 0) != (b[it] == 0) }
    val lone = (1..9).count { (it in a) != (it in b) }
    return half + lone == 2
}

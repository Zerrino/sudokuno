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
import com.alexafer.sudokuno.kit.combinations
import com.alexafer.sudokuno.kit.popcount

/*
 * Lot Boucles : boucle unique, BUG Lite, BUG+n. Traduction de Coach/Patterns/Boucles.swift. Les gardiens de ce fichier Swift
 * (`usefulRoof`, `guardianResult(cells, keep)`, `guardianBeats`) sont dans Guardians.kt.
 *
 * Preuve commune. On donne à chaque case d'un groupe de cases VIDES (donc jamais un chiffre de départ) un ou deux chiffres
 * « gardés ». Si la solution ne prenait dans ces cases que des chiffres gardés, on montre qu'un autre remplissage, dans ces
 * seules cases, laisse les mêmes chiffres dans chaque ligne, colonne et bloc : ce serait une seconde solution. Donc, si la
 * solution est unique, au moins un candidat non gardé (un « gardien ») est vrai. Jamais « exactement un ».
 * Le second remplissage doit respecter les règles du sudoku, pas nos notes : un candidat déjà retiré n'affaiblit rien.
 */

// --- Boucle unique ---

/**
 * Boucle de 6 à 14 cases vides, qui ont toutes a ou b : ligne, colonne, ligne, colonne… jusqu'au départ. Chaque ligne,
 * colonne et bloc en contient deux ou aucune, et ces deux cases sont à une distance impaire le long de la boucle.
 * Preuve : avec a et b seulement, deux cases qui se suivent sont différentes, donc a et b alternent. Les deux cases
 * d'une même zone, à distance impaire, portent l'une a, l'autre b. Échanger a et b partout laisse un a et un b dans
 * chaque zone touchée. Avec une ou trois cases dans un bloc, l'échange y changerait un chiffre : la règle serait fausse.
 * « Ligne puis colonne » n'est pas un choix : chaque case a une seule compagne sur sa ligne, et une sur sa colonne.
 * Quatre cases : c'est le rectangle unique. Un seul ensemble de chiffres vaut partout : `guardianResult` suffit.
 * Source : http://forum.enjoysudoku.com/between-uniqueness-and-bug-bug-lite-t3056.html
 */
internal fun CoachBoard.uniqueLoop(): CoachStep? = if (uniqueness) UniqueLoopSearch(this).run() else null

private class UniqueLoopSearch(private val board: CoachBoard) {
    private val cand = board.cand
    private val path = ArrayList<Int>()
    private val roof = ArrayList<Int>()
    private val boxCount = IntArray(9)
    private val boxTurn = IntArray(9)
    /** Lignes (bits 0 à 8) et colonnes (bits 9 à 17) déjà prises. */
    private var lines = 0
    /** On garde la boucle la plus courte, et la première trouvée à longueur égale. */
    private var limit = 14
    private var step: (() -> CoachStep)? = null
    private var first = 0
    private var second = 0
    private var pool = CellSet.EMPTY

    fun run(): CoachStep? {
        for (a in 1..8) for (b in a + 1..9) {
            pool = board.places[a] or board.places[b]
            if (pool.count < 6) continue
            first = a
            second = b
            pool.forEachCell { s ->
                if (limit >= 6) {
                    lines = 1 shl Sudoku.row(s)
                    extend(s, ab = true, ba = true)
                }
            }
        }
        return step?.invoke()
    }

    /** `ab` : les cases de rang pair peuvent recevoir a, les autres b. `ba` : l'inverse. */
    private fun extend(x: Int, ab: Boolean, ba: Boolean) {
        val a = Sudoku.bit(first)
        val b = Sudoku.bit(second)
        val turn = path.size % 2
        val box = Sudoku.box(x)
        val stillAB = ab && cand[x] and (if (turn == 0) a else b) != 0
        val stillBA = ba && cand[x] and (if (turn == 0) b else a) != 0
        if (!stillAB && !stillBA || boxCount[box] >= 2 || boxCount[box] != 0 && boxTurn[box] == turn) return
        val isRoof = cand[x] and (a or b).inv() != 0
        if (isRoof) {
            roof.add(x)
            if (!board.usefulRoof(roof) { a or b }) { roof.removeAt(roof.size - 1); return }
        }
        path.add(x)
        if (++boxCount[box] == 1) boxTurn[box] = turn
        follow(x, turn, stillAB, stillBA)
        path.removeAt(path.size - 1)
        boxCount[box]--
        if (isRoof) roof.removeAt(roof.size - 1)
    }

    private fun follow(x: Int, turn: Int, ab: Boolean, ba: Boolean) {
        val start = path[0]
        if (turn == 0) { // vers une autre case de la même ligne
            if (path.size >= limit) return
            (pool and CellSet.units[Sudoku.row(x)]).forEachCell { y ->
                if (y > start && lines and (1 shl (9 + Sudoku.col(y))) == 0) extend(y, ab, ba)
            }
        } else if (Sudoku.col(x) == Sudoku.col(start)) { // la boucle se referme
            if (path.size >= 6 && boxCount.none { it == 1 } && roof.isNotEmpty()) close(ab)
        } else { // vers une ligne nouvelle, dans la même colonne
            if (path.size + 2 > limit) return
            val column = 9 + Sudoku.col(x)
            lines = lines or (1 shl column)
            (pool and CellSet.units[column]).forEachCell { y ->
                val row = 1 shl Sudoku.row(y)
                if (y > start && y != x && lines and row == 0) {
                    lines = lines or row
                    extend(y, ab, ba)
                    lines = lines and row.inv()
                }
            }
            lines = lines and (1 shl column).inv()
        }
    }

    private fun close(ab: Boolean) {
        val mask = Sudoku.bit(first) or Sudoku.bit(second)
        val cells = path.sorted()
        for (t in TYPES) {
            // Avec un seul chiffre en plus, le type 3 ne serait qu'un type 2 suivi d'un ensemble nu.
            if (t == 3 && popcount(board.union(roof) and mask.inv()) == 1) continue
            val g = board.guardianResult(cells, mask, t..t) ?: continue
            val loop = path.toList()
            val a = if (ab) first else second
            val b = if (ab) second else first
            step = { board.loopStep(loop, a, b, g) }
            limit = path.size - 2
            return
        }
    }

    private companion object {
        val TYPES = intArrayOf(1, 2, 4, 3)
    }
}

/** `a` : le chiffre que les cases de rang pair peuvent recevoir, `b` celui des autres. */
private fun CoachBoard.loopStep(path: List<Int>, a: Int, b: Int, g: GuardianResult): CoachStep {
    val mask = Sudoku.bit(a) or Sudoku.bit(b)
    val outline = path + path[0]
    val low = Digit(minOf(a, b))
    val high = Digit(maxOf(a, b))
    val sorted = path.sorted()
    val one = path.filterIndexed { i, _ -> i % 2 == 0 }
    val two = path.filterIndexed { i, _ -> i % 2 == 1 }
    val on = refs(path, mask)
    val guards = refs(sorted, mask.inv())
    val swap = arrayListOf(Say("On pourrait alors échanger le %1\$@ et le %2\$@ tout le long de la boucle, sans rien toucher d'autre. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible.", low, high))
    if (on.size < 2 * path.size) {
        swap.add(Say("Des candidats manquent dans la boucle, mais cela n'y change rien : l'échange doit respecter les règles du sudoku, pas les candidats déjà retirés."))
    }
    val beats = listOf(
        Beat(LOOK, Say("Suis la boucle %1\$@. On passe d'une case à la suivante par la ligne, puis par la colonne, et ainsi de suite jusqu'au départ. Chaque case peut recevoir le %2\$@ ou le %3\$@.", Cells(path), low, high),
            paint = Paint(cells = path, on = on, path = outline)),
        Beat(LOOK, Say("Colorie les cases en alternant deux couleurs. Chaque ligne, chaque colonne et chaque bloc contient une case de chaque couleur, ou aucune case de la boucle."),
            paint = Paint(cells = one, otherCells = two, path = outline)),
        Beat(WHY, Say("Si la boucle ne recevait que le %1\$@ et le %2\$@, ces deux chiffres alterneraient. Chaque ligne, colonne ou bloc touché aurait donc un %1\$@ et un %2\$@.", low, high),
            paint = Paint(cells = one, otherCells = two, on = refs(one, Sudoku.bit(a)), off = refs(two, Sudoku.bit(b)), faded = guards, path = outline)),
        Beat(WHY, swap,
            Paint(cells = one, otherCells = two, on = refs(two, Sudoku.bit(a)), off = refs(one, Sudoku.bit(b)), faded = guards, path = outline)),
    )
    return CoachStep(Tactic.UNIQUE_LOOP, eliminations = g.eliminations, beats = beats + guardianBeats(g, sorted, outline) { mask },
        overview = Paint(units = g.units, cells = path, otherCells = g.otherCells, on = on, off = guards, path = outline))
}

// --- BUG Lite ---

/** Les candidats gardés de ces cases, puis les autres (les gardiens). */
private fun CoachBoard.kept(cells: List<Int>, keep: (Int) -> Int): List<CandidateRef> = cells.flatMap { refs(listOf(it), keep(it)) }
private fun CoachBoard.guards(cells: List<Int>, keep: (Int) -> Int): List<CandidateRef> = cells.flatMap { refs(listOf(it), keep(it).inv()) }

/**
 * Groupe de cases vides où l'on garde deux candidats par case, choisis pour que, dans chaque ligne, colonne et bloc, un
 * chiffre gardé le soit dans deux cases du groupe exactement, ou dans aucune. Trois chiffres au moins.
 * Preuve. Une zone contient k cases du groupe : 2k places pour des chiffres gardés, chacun en prend 2, donc il y a k
 * chiffres gardés. Si chaque case prend un de ses deux chiffres, ces k cases d'une même zone sont toutes différentes et
 * n'ont que k chiffres : chacun y est pris une fois exactement, par une de ses deux cases. Donnons à chaque case son
 * AUTRE chiffre : dans la zone, chaque chiffre passe à l'autre de ses deux cases. Il y est donc encore une fois
 * exactement, et rien ne change pour les cases hors du groupe : c'est une seconde solution.
 * Domaine exact : cases vides ; la règle « deux ou aucune » vaut pour les 27 zones, blocs compris ; on compte les
 * chiffres GARDÉS dans les cases du groupe, pas les candidats de la zone. Le groupe n'a pas besoin d'être fermé sur les
 * candidats de la zone : d'autres cases peuvent avoir les mêmes chiffres. Le compte se fait sur le choix des paires : une
 * même case peut avoir plusieurs choix, donc plusieurs motifs. Limite de recherche : douze cases, la taille d'un exemple publié.
 * Source : http://forum.enjoysudoku.com/between-uniqueness-and-bug-bug-lite-t3056.html (règle), preuve écrite ici.
 */
internal fun CoachBoard.bugLite(): CoachStep? {
    if (!uniqueness) return null
    val best = LiteSearch(this).run() ?: return null
    val cells = best.cells
    val keep = { x: Int -> best.pair[x] }
    val g = best.result
    val pairs = kept(cells, keep)
    val guards = guards(cells, keep)
    // La zone qui montre le mieux la règle : le plus de cases du groupe.
    val group = CellSet.of(cells)
    val sizes = CellSet.units.map { (it and group).count }
    val zone = sizes.indexOf(sizes.max())
    val (inside, outside) = cells.partition { it in CellSet.units[zone] }
    val beats = listOf(
        Beat(LOOK, Say("Regarde les cases %1\$@. Garde deux candidats dans chacune, ceux que l'image colorie. Il y a des candidats en plus en %2\$@ : mets-les de côté.", Cells(cells), Cells(cells.filter { cand[it] and keep(it).inv() != 0 })),
            paint = Paint(cells = cells, on = pairs, faded = guards)),
        Beat(LOOK, Say("Dans chaque ligne, chaque colonne et chaque bloc, un chiffre gardé l'est dans deux de ces cases, ou dans aucune. Par exemple, dans %1\$@, %2\$@ gardent les chiffres %3\$@ : chacun y est deux fois.", Zone(zone), Cells(inside), Digits(digitList(inside.fold(0) { acc, c -> acc or keep(c) }))),
            paint = Paint(units = listOf(zone), cells = inside, otherCells = outside, on = kept(inside, keep), off = kept(outside, keep), faded = guards)),
    )
    return CoachStep(Tactic.BUG_LITE, eliminations = g.eliminations, beats = beats + mateBeats(cells, keep) + guardianBeats(g, cells, keep = keep),
        overview = Paint(units = g.units, cells = cells, otherCells = g.otherCells, on = pairs, off = guards))
}

private class LiteGroup(val cells: List<Int>, val pair: IntArray, val result: GuardianResult)

private class LiteSearch(private val board: CoachBoard) {
    private val cand = board.cand
    private val pair = IntArray(81)
    private val keep = { x: Int -> pair[x] }
    /** Nombre de cases du groupe qui gardent ce chiffre dans cette zone : zone * 10 + chiffre. */
    private val count = IntArray(270)
    private val group = ArrayList<Int>()
    private val roof = ArrayList<Int>()
    /** Les cases encore libres : vides, pas avant la case de départ, pas dans le groupe. */
    private var freeLo = 0L
    private var freeHi = 0L
    /** On garde le plus petit groupe, et le premier trouvé à taille égale. */
    private var limit = 12
    private var best: LiteGroup? = null

    fun run(): LiteGroup? {
        for (s in board.empty.cells) {
            val above = board.empty and CellSet.of(s until 81)
            freeLo = above.lo
            freeHi = above.hi
            for ((d, e) in combinations(digitList(cand[s]), 2)) add(s, d, e)
        }
        return best
    }

    private fun flip(x: Int) {
        if (x < 64) freeLo = freeLo xor (1L shl x) else freeHi = freeHi xor (1L shl (x - 64))
    }

    private fun add(x: Int, d: Int, e: Int) {
        val zones = Sudoku.unitsOfCell[x]
        for (u in zones) if (count[u * 10 + d] == 2 || count[u * 10 + e] == 2) return
        pair[x] = Sudoku.bit(d) or Sudoku.bit(e)
        val isRoof = cand[x] != pair[x]
        if (isRoof) {
            roof.add(x)
            if (!board.usefulRoof(roof, keep)) { roof.removeAt(roof.size - 1); pair[x] = 0; return }
        }
        for (u in zones) { count[u * 10 + d]++; count[u * 10 + e]++ }
        group.add(x)
        flip(x)
        grow()
        flip(x)
        group.removeAt(group.size - 1)
        for (u in zones) { count[u * 10 + d]--; count[u * 10 + e]-- }
        if (isRoof) roof.removeAt(roof.size - 1)
        pair[x] = 0
    }

    /**
     * Les chiffres gardés une seule fois dans une zone : il leur faut une seconde case. On traite celui qui a le moins de
     * choix, le premier rencontré à égalité. Une case ajoutée en règle six au plus (deux chiffres, trois zones).
     */
    private fun grow() {
        var missing = 0
        var fewest = 99
        var digit = 0
        var roomLo = 0L
        var roomHi = 0L
        for (i in group.indices) {
            val x = group[i]
            var m = pair[x]
            while (m != 0) {
                val d = lowestDigit(m)
                m = m and (m - 1)
                val spots = board.places[d]
                for (u in Sudoku.unitsOfCell[x]) {
                    if (count[u * 10 + d] != 1) continue
                    missing++
                    val unit = CellSet.units[u]
                    val lo = spots.lo and unit.lo and freeLo
                    val hi = spots.hi and unit.hi and freeHi
                    val n = java.lang.Long.bitCount(lo) + java.lang.Long.bitCount(hi)
                    if (n == 0) return
                    if (n < fewest) { fewest = n; digit = d; roomLo = lo; roomHi = hi }
                }
            }
        }
        if (missing == 0) return finish()
        if (group.size + (missing + 5) / 6 > limit) return
        CellSet(roomLo, roomHi).forEachCell { x ->
            var m = cand[x] and Sudoku.bit(digit).inv()
            while (m != 0) { add(x, digit, lowestDigit(m)); m = m and (m - 1) }
        }
    }

    private fun finish() {
        val digits = popcount(group.fold(0) { acc, c -> acc or pair[c] })
        val cells = group.sorted()
        if (roof.isEmpty() || digits < 3 || isExtendedRectangle(cells, digits) || mateFilling(cells, keep).isEmpty()) return
        val g = board.guardianResult(cells, keep) ?: return
        best = LiteGroup(cells, pair.clone(), g)
        limit = cells.size - 1
    }
}

/**
 * Deux rangées face à face dans une même bande, avec autant de chiffres que de colonnes : c'est un rectangle étendu,
 * déjà cherché avec les mêmes chiffres dans toutes ses cases, ce qui laisse moins de gardiens.
 */
private fun isExtendedRectangle(cells: List<Int>, digits: Int): Boolean {
    if (2 * digits != cells.size) return false
    fun twoLines(lines: List<Int>) = lines.size == 2 && lines[0] / 3 == lines[1] / 3
    return twoLines(cells.map { Sudoku.row(it) }.distinct()) || twoLines(cells.map { Sudoku.col(it) }.distinct())
}

/**
 * Un remplissage du groupe par ses chiffres gardés, d'après les règles du sudoku, ou rien s'il n'en existe pas : le motif
 * ne menacerait alors aucune seconde solution. Le chiffre d'une case fixe celui de toutes les cases reliées, et l'autre
 * départ donne l'échange : un seul essai par morceau suffit.
 */
private fun mateFilling(cells: List<Int>, keep: (Int) -> Int): List<CandidateRef> {
    val value = IntArray(81)
    for (start in cells) {
        if (value[start] != 0) continue
        value[start] = keep(start) and -keep(start)
        val line = arrayListOf(start)
        var i = 0
        while (i < line.size) {
            val x = line[i++]
            for (y in cells) {
                if (y == x || !Sudoku.sees(x, y)) continue
                val shared = keep(x) and keep(y)
                if (shared == 0) continue
                // Un chiffre partagé dans une zone n'y a que ces deux cases : vrai dans une, faux dans l'autre.
                val v = if (shared and value[x] != 0) keep(y) and value[x].inv() else shared
                if (value[y] == 0) { value[y] = v; line.add(y) } else if (value[y] and v == 0) return emptyList()
            }
        }
    }
    return cells.map { CandidateRef(it, lowestDigit(value[it])) }
}

/** Le cas impossible, puis l'échange qui le rend impossible. Sert aussi au lot Gardiens. */
internal fun CoachBoard.mateBeats(cells: List<Int>, keep: (Int) -> Int): List<Beat> {
    val pairs = kept(cells, keep)
    val guards = guards(cells, keep)
    val one = mateFilling(cells, keep)
    val two = pairs.filter { it !in one }
    return listOf(
        Beat(WHY, Say("Suppose que chaque case prenne un de ses deux chiffres gardés. Chaque ligne, colonne ou bloc touché a alors autant de cases que de chiffres gardés : chacun y est pris une seule fois."),
            paint = if (one.isEmpty()) Paint(cells = cells, on = pairs, faded = guards) else Paint(cells = cells, on = one, faded = two + guards)),
        // BUG+n : il arrive qu'aucun remplissage n'existe. La même preuve le couvre, mais « deux solutions » serait trompeur.
        if (one.isEmpty()) Beat(WHY, Say("On pourrait donner à chaque case son autre chiffre gardé : chaque ligne, colonne et bloc aurait encore les mêmes chiffres. Une telle grille n'a donc aucune solution, ou en a au moins deux. La nôtre en a exactement une : ce cas est impossible."),
            paint = Paint(cells = cells, on = pairs, faded = guards))
        else Beat(WHY, Say("On pourrait donner à chaque case son autre chiffre gardé : chaque ligne, colonne et bloc aurait encore les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible."),
            paint = Paint(cells = cells, off = two, faded = one + guards)),
    )
}

// --- BUG+n ---

/**
 * BUG+n : la règle du BUG Lite, pour TOUTES les cases vides. Une à six cases ont plus de deux candidats.
 * Preuve : celle du BUG Lite, avec toutes les cases vides pour groupe. Dans une zone, k cases vides et k chiffres gardés,
 * pris parmi les k chiffres qui manquent : ce sont donc tous ceux qui manquent, chacun à deux places. La formule courante
 * (« deux candidats par case, chaque chiffre deux fois par zone ») est ce cas ; elle ne dit rien si on ne vérifie que les
 * lignes et les colonnes, ou si une case n'a qu'un candidat. Une seule case à trois candidats : `bugPlusOne`.
 * Le choix des candidats gardés n'est pas toujours unique : on les essaie dans l'ordre, le premier utile est rendu.
 * Source : http://forum.enjoysudoku.com/the-bug-bivalue-universal-grave-principle-t2352.html
 */
internal fun CoachBoard.bugPlusN(): CoachStep? {
    if (!uniqueness) return null
    val extra = empty.count - bivalue.size
    if (extra !in 1..6) return null
    val cells = empty.cells
    val roof = cells.filter { popcount(cand[it]) != 2 }
    if (roof.any { popcount(cand[it]) < 2 } || extra == 1 && popcount(cand[roof[0]]) == 3) return null
    val count = IntArray(270)
    val pair = cand.copyOf()
    val keep = { x: Int -> pair[x] }
    fun add(x: Int, m: Int, n: Int): Boolean {
        var fits = true
        for (d in Sudoku.digits(m)) for (u in Sudoku.unitsOfCell[x]) {
            count[u * 10 + d] += n
            if (count[u * 10 + d] > 2) fits = false
        }
        return fits
    }
    for (x in bivalue) if (!add(x, cand[x], 1)) return null
    fun choose(i: Int): GuardianResult? {
        if (i == roof.size) return if (count.any { it == 1 }) null else guardianResult(cells, keep)
        val x = roof[i]
        for ((d, e) in combinations(digitList(cand[x]), 2)) {
            pair[x] = Sudoku.bit(d) or Sudoku.bit(e)
            if (add(x, pair[x], 1)) choose(i + 1)?.let { return it }
            add(x, pair[x], -1)
        }
        return null
    }
    val g = choose(0) ?: return null
    val guards = guards(cells, keep)
    val first = if (roof.size == 1) Say("Toutes les cases vides ont exactement deux candidats, sauf %1\$@. Garde aussi deux candidats dans cette case, et mets de côté les candidats en plus : %2\$@.", Cell(roof[0]), Digits(digitList(cand[roof[0]] and keep(roof[0]).inv())))
    else Say("Toutes les cases vides ont exactement deux candidats, sauf %1\$@. Garde aussi deux candidats dans chacune de ces %2\$@ cases, et mets de côté les candidats en plus.", Cells(roof), Count(roof.size))
    val beats = listOf(
        Beat(LOOK, first, paint = Paint(cells = roof, otherCells = bivalue, on = kept(roof, keep), faded = guards)),
        Beat(LOOK, Say("Compte les candidats gardés. Dans chaque ligne, chaque colonne et chaque bloc, chaque chiffre qui manque a exactement deux places."),
            paint = Paint(cells = cells, on = kept(cells, keep), faded = guards)),
    )
    return CoachStep(Tactic.BUG_PLUS_N, eliminations = g.eliminations, beats = beats + mateBeats(cells, keep) + guardianBeats(g, cells, keep = keep),
        overview = Paint(units = g.units, cells = roof, otherCells = g.otherCells, on = kept(roof, keep), off = guards))
}

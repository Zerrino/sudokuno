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
import com.alexafer.sudokuno.kit.coach.Say.Arg.Zones
import com.alexafer.sudokuno.kit.combinations
import com.alexafer.sudokuno.kit.popcount

/*
 * Lot Gardiens : chaînes à partir des gardiens d'un motif, et presque Exocet. Traduction de Coach/Patterns/Gardiens.swift :
 * l'ordre de parcours fait partie du contrat.
 *
 * GARDIENS. Un motif ne peut pas être complet : ou bien il ne se remplit pas (aile brisée, oddagone), ou bien la grille
 * aurait deux solutions (rectangle, rectangle étendu, boucle unique, BUG+n). Ses candidats en plus sont ses gardiens : au
 * moins un est vrai, jamais « exactement un ». Quand aucun retrait direct n'existe, on suppose chaque gardien vrai, l'un
 * après l'autre, et on suit une chaîne.
 * Preuve. Un gardien g est vrai dans la solution. La chaîne partie de g est une suite d'implications (`InferenceGraph`) : sa
 * conclusion est vraie. Toutes les chaînes ont la même conclusion, celle de g comprise. ∎ Il faut donc une chaîne pour
 * CHAQUE gardien. Toutes les cases des motifs cherchés ici sont vides : pas de gardien caché dans une case remplie.
 *
 * PRESQUE EXOCET. Un seul candidat o empêche un Exocet d'exister, ou gêne une des règles d'un Exocet présent. Si o est faux,
 * on l'ôte de la grille, et tout ce que l'Exocet retire alors est faux (preuve en tête d'Exocets.kt, appliquée aux
 * candidats sans o). Si o est vrai, une chaîne partie de o doit donner le même retrait. Il n'y a pas d'autre cas. ∎
 *
 * Une même recherche : `ForcingTrees` (CoachChains.kt) donne les chaînes, `guardedPatterns` les motifs. Dans une résolution,
 * le coup ne sort que si son explication a moins de temps que celle qu'il remplace. Bornes : voir `GuardedKind`.
 * Sources : README de Sudoku Studio (« Deadly Pattern Forcing Chains »), « JExocet Compendium » pièce 09 (« Almost JE ») ;
 * aucune démonstration publiée n'a été reprise.
 */

/** Les techniques de ce lot. La première part de motifs qui supposent une solution unique, la deuxième des autres motifs. */
internal val guardianChains = listOf(Tactic.DEADLY_PATTERN_CHAIN, Tactic.IMPOSSIBLE_PATTERN_CHAIN, Tactic.ALMOST_EXOCET)

/**
 * Quand il ne reste que des preuves par l'absurde, un coup du lot passe s'il a moins de temps que cela : la longueur médiane
 * de ces preuves sur 893 coups mesurés.
 */
internal const val LONGEST_GUARDIAN = 16

/** Les motifs de départ, dans l'ordre de recherche. `limit` : gardiens au plus (chaque gardien de plus triple le coût d'une aile brisée). */
internal enum class GuardedKind(val needsUniqueness: Boolean, val limit: Int) {
    UNIQUE_RECTANGLE(true, 5), EXTENDED_RECTANGLE(true, 5), UNIQUE_LOOP(true, 5), BUG_PLUS_N(true, 5),
    BROKEN_WING(false, 4), ODDAGON(false, 4),
}

/** Cases d'une boucle unique au plus : au-delà, le motif seul demande déjà trop d'attention. */
private const val LONGEST_GUARDED_LOOP = 10

/** Un motif qui ne peut pas être complet, et ses gardiens. */
internal class GuardedPattern(
    val kind: GuardedKind,
    /** Dans l'ordre du motif : coins, rangée puis rangée, ou tour de la boucle. */
    val cells: List<Int>,
    /** Les chiffres du motif, case par case. */
    val keep: IntArray,
    val guards: List<CandidateRef>,
    /** Aile brisée : la zone de chaque pas. */
    val units: List<Int> = emptyList(),
    /** Nombre de temps qui présentent le motif, sans les deux temps communs à tous. */
    val look: Int,
)

// --- Motifs ---

/** Les ensembles de k chiffres (k de 2 à 5), dans l'ordre de `combinations`. */
private val orderedDigitSets: List<IntArray> = List(6) { k ->
    if (k < 2) IntArray(0) else combinations((1..9).toList(), k).map { ds -> ds.fold(0) { m, d -> m or Sudoku.bit(d) } }.toIntArray()
}
private val rectangleCells: List<IntArray> by lazy { rectangles.map { it.toIntArray() } }
private val extendedCells: List<List<IntArray>> by lazy { (3..5).map { n -> extendedShapes.getValue(n).map { it.toIntArray() } } }

/** Les motifs présents avec au moins deux gardiens, toujours dans le même ordre, sans chercher s'ils donnent un retrait. */
internal fun CoachBoard.guardedPatterns(kinds: List<GuardedKind>): List<GuardedPattern> {
    val out = ArrayList<GuardedPattern>()
    for (k in kinds) {
        if (k.needsUniqueness && !uniqueness) continue
        when (k) {
            GuardedKind.UNIQUE_RECTANGLE -> shaped(k, rectangleCells, 2, out)
            GuardedKind.EXTENDED_RECTANGLE -> for (n in 3..5) shaped(k, extendedCells[n - 3], n, out)
            GuardedKind.UNIQUE_LOOP -> GuardedLoopSearch(this, out).run()
            GuardedKind.BUG_PLUS_N -> guardedGrave(out)
            GuardedKind.BROKEN_WING -> GuardedWingSearch(this, out).run()
            GuardedKind.ODDAGON -> guardedOddagons(out)
        }
    }
    return out
}

private fun CoachBoard.guarded(k: GuardedKind, cells: List<Int>, mask: Int, look: Int) =
    GuardedPattern(k, cells, IntArray(cells.size) { mask }, refs(cells.sorted(), mask.inv()), look = look)

/**
 * Formes toujours mortelles avec `size` chiffres : rectangles (échange de deux chiffres), rectangles étendus (échange des
 * deux rangées). Preuves dans CoachUniqueness.kt et Rectangles.kt.
 */
private fun CoachBoard.shaped(k: GuardedKind, shapes: List<IntArray>, size: Int, out: MutableList<GuardedPattern>) {
    shape@ for (cells in shapes) {
        var all = 0
        for (c in cells) { if (values[c] != 0) continue@shape; all = all or cand[c] }
        if (popcount(all) !in size + 1..size + k.limit) continue
        for (mask in orderedDigitSets[size]) {
            if (mask and all.inv() != 0) continue
            var n = 0
            var missing = false
            for (c in cells) {
                if (cand[c] and mask == 0) { n = 99; break }
                if (cand[c] and mask != mask) missing = true
                n += popcount(cand[c] and mask.inv())
            }
            // Un motif que ses seuls chiffres ne remplissent pas ne menace rien : « deux solutions » serait trompeur.
            if (n !in 2..k.limit || !canFill(cells, mask)) continue
            out.add(guarded(k, cells.asList(), mask, look = if (k == GuardedKind.UNIQUE_RECTANGLE && !missing) 2 else 3))
        }
    }
}

private fun CoachBoard.canFill(cells: IntArray, mask: Int): Boolean {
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

/**
 * Boucles uniques de 6 à 10 cases : mêmes conditions que `uniqueLoop`, qui garde sa propre coupe (retrait direct).
 * La première case du tour est la plus petite, et la deuxième est sur sa ligne : chaque boucle est lue une fois.
 */
private class GuardedLoopSearch(private val board: CoachBoard, private val out: MutableList<GuardedPattern>) {
    private val cand = board.cand
    private val limit = GuardedKind.UNIQUE_LOOP.limit
    private val path = IntArray(LONGEST_GUARDED_LOOP)
    private var size = 0
    private var lines = 0
    private var extra = 0
    private val boxCount = IntArray(9)
    private val boxTurn = IntArray(9)
    private var a = 0
    private var b = 0
    private var pool = CellSet.EMPTY

    fun run() {
        for (x in 1..8) for (y in x + 1..9) {
            a = Sudoku.bit(x)
            b = Sudoku.bit(y)
            pool = CellSet.of((board.places[x] or board.places[y]).cells.filter { popcount(cand[it] and (a or b).inv()) <= limit })
            if (pool.count < 6) continue
            pool.forEachCell { s ->
                lines = 1 shl Sudoku.row(s)
                extend(s, ab = true, ba = true)
            }
        }
    }

    /** `ab` : les cases de rang pair peuvent recevoir a, les autres b. `ba` : l'inverse. */
    private fun extend(x: Int, ab: Boolean, ba: Boolean) {
        val turn = size % 2
        val box = Sudoku.box(x)
        val more = popcount(cand[x] and (a or b).inv())
        val straight = ab && cand[x] and (if (turn == 0) a else b) != 0
        val crossed = ba && cand[x] and (if (turn == 0) b else a) != 0
        if ((!straight && !crossed) || extra + more > limit || boxCount[box] >= 2 || (boxCount[box] != 0 && boxTurn[box] == turn)) return
        path[size++] = x
        extra += more
        boxCount[box]++
        if (boxCount[box] == 1) boxTurn[box] = turn
        follow(x, turn, straight, crossed)
        size--
        extra -= more
        boxCount[box]--
    }

    private fun follow(x: Int, turn: Int, ab: Boolean, ba: Boolean) {
        val first = path[0]
        if (turn == 0) { // vers une autre case de la même ligne
            if (size >= LONGEST_GUARDED_LOOP) return
            (pool and CellSet.units[Sudoku.row(x)]).forEachCell { y ->
                if (y > first && lines and (1 shl (9 + Sudoku.col(y))) == 0) extend(y, ab, ba)
            }
        } else if (Sudoku.col(x) == Sudoku.col(first)) { // la boucle se referme
            if (size < 6 || extra < 2 || boxCount.any { it == 1 }) return
            out.add(board.guarded(GuardedKind.UNIQUE_LOOP, path.take(size), a or b, look = 4))
        } else { // vers une ligne nouvelle, dans la même colonne
            if (size + 2 > LONGEST_GUARDED_LOOP) return
            val column = 9 + Sudoku.col(x)
            lines = lines or (1 shl column)
            (pool and CellSet.units[column]).forEachCell { y ->
                val row = 1 shl Sudoku.row(y)
                if (y > first && y != x && lines and row == 0) {
                    lines = lines or row
                    extend(y, ab, ba)
                    lines = lines and row.inv()
                }
            }
            lines = lines and (1 shl column).inv()
        }
    }
}

/** BUG+n : toutes les cases vides, deux candidats gardés par case, chacun deux fois par zone. Preuve : `bugPlusN`. */
private fun CoachBoard.guardedGrave(out: MutableList<GuardedPattern>) {
    val cells = empty.cells
    val roof = cells.filter { popcount(cand[it]) != 2 }
    if (roof.any { popcount(cand[it]) < 2 } || roof.sumOf { popcount(cand[it]) - 2 } !in 2..GuardedKind.BUG_PLUS_N.limit) return
    val count = IntArray(270)
    val pair = cand.copyOf()
    fun add(x: Int, m: Int, n: Int): Boolean {
        var fits = true
        for (d in Sudoku.digits(m)) for (u in Sudoku.unitsOfCell[x]) {
            count[u * 10 + d] += n
            if (count[u * 10 + d] > 2) fits = false
        }
        return fits
    }
    for (x in bivalue) if (!add(x, cand[x], 1)) return
    fun choose(i: Int) {
        if (i == roof.size) {
            if (count.none { it == 1 }) {
                out.add(GuardedPattern(GuardedKind.BUG_PLUS_N, cells, IntArray(cells.size) { pair[cells[it]] },
                    roof.flatMap { refs(listOf(it), pair[it].inv()) }, look = 4))
            }
            return
        }
        val x = roof[i]
        for ((d, e) in combinations(digitList(cand[x]), 2)) {
            pair[x] = Sudoku.bit(d) or Sudoku.bit(e)
            if (add(x, pair[x], 1)) choose(i + 1)
            add(x, pair[x], -1)
        }
    }
    choose(0)
}

/**
 * Ailes brisées de 5 ou 7 cases. Preuve : `brokenWing`. Les gardiens hors de la boucle seulement : une case à la fois dans
 * la boucle et gardienne d'un autre pas demanderait une explication de plus.
 */
private class GuardedWingSearch(private val board: CoachBoard, private val out: MutableList<GuardedPattern>) {
    /** Un pas de la boucle : la case d'arrivée, la zone, et les autres places du chiffre dans cette zone. */
    private class WingStep(val to: Int, val unit: Int, val guards: CellSet)

    private val limit = GuardedKind.BROKEN_WING.limit
    private val steps = Array(81) { emptyArray<WingStep>() }
    private val path = IntArray(7)
    private val units = IntArray(7)
    private var length = 5
    private var digit = 1

    fun run() {
        for (n in intArrayOf(5, 7)) for (d in 1..9) {
            val all = board.places[d]
            if (all.count < n) continue
            length = n
            digit = d
            all.forEachCell { steps[it] = stepsFrom(it, all) }
            all.forEachCell { start ->
                path[0] = start
                extend(1, 0, CellSet.EMPTY, CellSet.single(start))
            }
        }
    }

    private fun stepsFrom(a: Int, all: CellSet): Array<WingStep> {
        val found = ArrayList<WingStep>()
        (all and CellSet.peers[a]).forEachCell { b ->
            val ends = CellSet.single(a) or CellSet.single(b)
            val kept = ArrayList<WingStep>(2)
            for (u in ends.commonUnits) {
                val more = board.inUnit(u, digit) - ends
                if (more.count > limit || kept.any { it.guards.isSubsetOf(more) }) continue
                kept.removeAll { more.isSubsetOf(it.guards) }
                kept.add(WingStep(b, u, more))
            }
            found.addAll(kept)
        }
        return found.toTypedArray()
    }

    /** `used` : les zones déjà suivies, un bit par zone. `loop` : les cases du chemin. */
    private fun extend(size: Int, used: Int, guards: CellSet, loop: CellSet) {
        val first = path[0]
        val closing = size == length
        if (closing && path[1] >= path[length - 1]) return
        for (s in steps[path[size - 1]]) {
            if (if (closing) s.to != first else s.to <= first || s.to in loop) continue
            if (used shr s.unit and 1 != 0) continue
            if (size == length - 1 && s.to !in CellSet.peers[first]) continue
            val lo = guards.lo or s.guards.lo
            val hi = guards.hi or s.guards.hi
            val n = java.lang.Long.bitCount(lo) + java.lang.Long.bitCount(hi)
            // Un gardien ne peut être ni sur le chemin, ni la case où l'on va.
            if (n > limit || s.to in guards || s.to in s.guards || (lo and loop.lo) or (hi and loop.hi) != 0L) continue
            units[size - 1] = s.unit
            if (!closing) {
                path[size] = s.to
                extend(size + 1, used or (1 shl s.unit), CellSet(lo, hi), loop or CellSet.single(s.to))
            } else if (n >= 2) {
                val bit = Sudoku.bit(digit)
                out.add(GuardedPattern(GuardedKind.BROKEN_WING, path.take(length), IntArray(length) { bit },
                    board.refs(CellSet(lo, hi), digit), units.take(length), look = 3))
            }
        }
    }
}

/** Oddagones de 5 ou 7 cases, qui ont toutes les deux chiffres. Preuve : `bivalueOddagon`. */
private fun CoachBoard.guardedOddagons(out: MutableList<GuardedPattern>) {
    val limit = GuardedKind.ODDAGON.limit
    val path = IntArray(7)
    for (x in 1..8) for (y in x + 1..9) {
        val mask = Sudoku.bit(x) or Sudoku.bit(y)
        val pool = (places[x] and places[y]).cells.filter { popcount(cand[it] and mask.inv()) <= limit }
        if (pool.size < 5) continue
        for (length in intArrayOf(5, 7)) {
            /** `free` : les cases encore permises, toutes après la première du tour. */
            fun extend(size: Int, n: Int, free: CellSet) {
                val last = path[size - 1]
                if (size == length) {
                    if (n >= 2 && path[1] < last && Sudoku.sees(last, path[0])) out.add(guarded(GuardedKind.ODDAGON, path.take(length), mask, look = 2))
                    return
                }
                (free and CellSet.peers[last]).forEachCell { c ->
                    val more = n + popcount(cand[c] and mask.inv())
                    if (more <= limit) {
                        path[size] = c
                        extend(size + 1, more, free - CellSet.single(c))
                    }
                }
            }
            var free = CellSet.of(pool)
            for (s in pool) {
                free -= CellSet.single(s)
                path[0] = s
                extend(1, popcount(cand[s] and mask.inv()), free)
            }
        }
    }
}

// --- Recherche ---

internal class GuardianFind(
    val pattern: GuardedPattern,
    /** Les gardiens, comme nœuds du graphe. */
    val options: IntArray,
    /** État que chaque gardien impose : `nœud * 2 + 1` = vrai, `nœud * 2` = faux. */
    val target: Int,
    val beats: Int,
)

/** La conclusion dont l'explication a le moins de temps, et moins de `below` ; à égalité, la première trouvée. */
internal fun bestGuardian(patterns: List<GuardedPattern>, t: ForcingTrees, below: Int = Int.MAX_VALUE): GuardianFind? {
    val singles = t.singles
    var best: GuardianFind? = null
    var limit = below
    val known = HashSet<List<CandidateRef>>()
    for (p in patterns) {
        // Mêmes gardiens, présentation aussi longue : mêmes conclusions.
        if (p.look + 3 + p.guards.size >= limit || !known.add(p.guards)) continue
        val options = IntArray(p.guards.size) { t.g.find(p.guards[it].digit, p.guards[it].cell) }
        val dist = Array(options.size) { t.dist(options[it]) }
        // Une seule case gardienne, ou un candidat que chaque gardien exclut sans chaîne (types 1 et 2 de `guardianResult`) :
        // le motif a une conclusion directe, sous son propre nom. Il n'a rien à faire ici.
        if (p.guards.all { it.cell == p.guards[0].cell } || (0 until singles).any { n -> dist.all { it[n * 2] == 2 } }) continue
        for (state in 0 until singles * 2) {
            if (state % 2 == 0 && state / 2 in options) continue
            var beats = p.look + 3 // les gardiens, le but, la conclusion
            for (d in dist) {
                val k = d[state]
                if (k == 0) { beats = limit; break }
                beats += maxOf(1, k - 1)
                if (beats >= limit) break
            }
            if (beats < limit) { limit = beats; best = GuardianFind(p, options, state, beats) }
        }
    }
    return best
}

/** Le plus court des coups du lot (ou de `only`), si son explication a moins de `below` temps. */
internal fun CoachBoard.guardianChain(only: Tactic?, t: ForcingTrees, below: Int = Int.MAX_VALUE): CoachStep? {
    val kinds = GuardedKind.entries.filter { only == null || only == tacticOf(it) }
    val guardian = bestGuardian(guardedPatterns(kinds), t, below)
    if (only == null || only == Tactic.ALMOST_EXOCET) nearExocet(t, guardian?.beats ?: below)?.let { return almostExocetStep(it, t) }
    return guardian?.let { guardianStep(it, t) }
}

private fun tacticOf(k: GuardedKind): Tactic = if (k.needsUniqueness) Tactic.DEADLY_PATTERN_CHAIN else Tactic.IMPOSSIBLE_PATTERN_CHAIN

// --- Explication ---

internal fun CoachBoard.guardianStep(f: GuardianFind, t: ForcingTrees): CoachStep {
    val p = f.pattern
    val target = t.g.nodes[f.target / 2]
    val isTrue = f.target % 2 == 1
    val places = p.guards.map { it.cell }.distinct()
    val (look, whole) = patternBeats(p)
    val shown = Paint(cells = target.cells.cells, otherCells = places.filter { it !in target.cells }, off = p.guards)
    val aim = if (isTrue) shown.copy(on = target.candidates, off = p.guards.filter { it !in target.candidates }) else shown.copy(excluded = target.candidates)
    return forcingStep(
        tacticOf(p.kind), f.options.map { t.branch(it, f.target) },
        eliminations = if (isTrue) emptyList() else target.candidates,
        placements = if (isTrue) listOf(Placement(target.cells.first, target.digit)) else emptyList(),
        look = look + listOf(
            Beat(LOOK, Say("Les candidats en plus du motif s'appellent des gardiens. Il y en a %1\$@, en bleu, dans ces cases : %2\$@.", Count(p.guards.size), Cells(places)),
                paint = Paint(cells = places, off = p.guards)),
            Beat(LOOK, Say("Au moins un gardien est vrai, peut-être plusieurs. Essaie-les tous."), goalSay(target, isTrue), paint = aim),
        ),
        openings = openings(f.options.map { t.g.nodes[it] }),
        end = listOf(
            if (isTrue) Say("Toutes les possibilités mènent à la même conclusion : %1\$@ est vrai.", Node(target))
            else Say("Toutes les possibilités mènent à la même conclusion : %1\$@ est faux.", Node(target)),
        ),
        start = whole,
    )
}

private val missingIsFine = Say("Qu'un candidat manque n'y change rien : l'échange doit respecter les règles du sudoku, pas les candidats déjà retirés.")

/** Le motif de départ, avec son nom, puis pourquoi il ne peut pas être complet. Le dernier résultat est l'image d'ensemble. */
internal fun CoachBoard.patternBeats(p: GuardedPattern): Pair<List<Beat>, Paint> {
    val digits = digitList(p.keep.fold(0) { m, k -> m or k })
    val n = p.cells.size
    val on = p.cells.flatMapIndexed { i, c -> refs(listOf(c), p.keep[i]) }
    val faded = p.guards
    val roof = p.guards.map { it.cell }.distinct()
    val loop = p.cells + p.cells[0]
    return when (p.kind) {
        GuardedKind.UNIQUE_RECTANGLE -> {
            val c = p.cells
            val outline = listOf(c[0], c[1], c[3], c[2], c[0])
            val beats = arrayListOf(
                Beat(LOOK, Say("Le motif de départ est un rectangle unique : quatre coins, %1\$@, posés sur deux blocs seulement. Chacun peut recevoir le %2\$@ ou le %3\$@.", Cells(c), Digit(digits[0]), Digit(digits[1])),
                    paint = Paint(cells = c, on = on, faded = faded, path = outline)),
                Beat(WHY, Say("Le motif serait complet si ces quatre cases ne recevaient que le %1\$@ et le %2\$@. On pourrait alors échanger ces deux chiffres : chaque ligne, colonne et bloc garderait les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible.", Digit(digits[0]), Digit(digits[1])),
                    paint = Paint(cells = listOf(c[0], c[3]), otherCells = listOf(c[1], c[2]), on = on, faded = faded, path = outline)),
            )
            val holes = digits.map { d -> d to c.filter { cand[it] and Sudoku.bit(d) == 0 } }.filter { it.second.isNotEmpty() }
            if (holes.isNotEmpty()) {
                val bare = holes.flatMap { it.second }.distinct()
                beats.add(Beat(WHY, holes.map { (d, cells) -> Say("Le %1\$@ manque en %2\$@.", Digit(d), Cells(cells)) } + missingIsFine,
                    Paint(cells = c.filter { it !in bare }, otherCells = bare, on = on, faded = faded, path = outline)))
            }
            beats to Paint(cells = c, on = on, off = p.guards, path = outline)
        }
        GuardedKind.EXTENDED_RECTANGLE -> {
            val k = n / 2
            val one = p.cells.take(k)
            val two = p.cells.drop(k)
            val byRow = Sudoku.row(one[0]) == Sudoku.row(one[1])
            val lines = listOf(one[0], two[0]).map { if (byRow) Sudoku.row(it) else 9 + Sudoku.col(it) }
            listOf(
                Beat(LOOK, Say("Le motif de départ est un rectangle étendu. Dans %1\$@, les cases %2\$@ forment deux rangées de %3\$@ cases, face à face.", Zones(lines), Cells(p.cells), Count(k)),
                    paint = Paint(units = lines, cells = one, otherCells = two)),
                Beat(LOOK, Say("Elles n'ont que les chiffres %1\$@, à part des candidats en plus en %2\$@.", Digits(digits), Cells(roof)),
                    paint = Paint(cells = p.cells, on = on, off = p.guards)),
                Beat(WHY, Say("Le motif serait complet si ces cases ne recevaient que ces %1\$@ chiffres. Chaque rangée les aurait alors tous. On pourrait échanger les deux rangées, case contre case : chaque ligne, colonne et bloc garderait les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible.", Count(k)),
                    paint = Paint(cells = one, otherCells = two, on = on, faded = faded)),
            ) to Paint(cells = p.cells, on = on, off = p.guards)
        }
        GuardedKind.UNIQUE_LOOP -> {
            val even = p.cells.filterIndexed { i, _ -> i % 2 == 0 }
            val odd = p.cells.filterIndexed { i, _ -> i % 2 == 1 }
            // a : le chiffre que les cases de rang pair peuvent toutes recevoir, quand les autres prennent b.
            val x = Sudoku.bit(digits[0])
            val y = Sudoku.bit(digits[1])
            val straight = even.all { cand[it] and x != 0 } && odd.all { cand[it] and y != 0 }
            val a = if (straight) x else y
            val b = if (straight) y else x
            val swap = arrayListOf(Say("On pourrait alors échanger le %1\$@ et le %2\$@ tout le long de la boucle, sans rien toucher d'autre. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible.", Digit(digits[0]), Digit(digits[1])))
            if (on.size < 2 * n) swap.add(missingIsFine)
            listOf(
                Beat(LOOK, Say("Le motif de départ est une boucle unique : %1\$@. On passe d'une case à la suivante par la ligne, puis par la colonne, et ainsi de suite. Chaque case peut recevoir le %2\$@ ou le %3\$@.", Cells(p.cells), Digit(digits[0]), Digit(digits[1])),
                    paint = Paint(cells = p.cells, on = on, faded = faded, path = loop)),
                Beat(LOOK, Say("Colorie les cases en alternant deux couleurs. Chaque ligne, chaque colonne et chaque bloc contient une case de chaque couleur, ou aucune case de la boucle."),
                    paint = Paint(cells = even, otherCells = odd, path = loop)),
                Beat(WHY, Say("Si la boucle ne recevait que le %1\$@ et le %2\$@, ces deux chiffres alterneraient. Chaque ligne, colonne ou bloc touché aurait donc un %1\$@ et un %2\$@.", Digit(digits[0]), Digit(digits[1])),
                    paint = Paint(cells = even, otherCells = odd, on = refs(even, a), off = refs(odd, b), faded = faded, path = loop)),
                Beat(WHY, swap, Paint(cells = even, otherCells = odd, on = refs(odd, a), off = refs(even, b), faded = faded, path = loop)),
            ) to Paint(cells = p.cells, on = on, off = p.guards, path = loop)
        }
        GuardedKind.BUG_PLUS_N -> {
            val kept = IntArray(81)
            p.cells.forEachIndexed { i, c -> kept[c] = p.keep[i] }
            val here = roof.flatMap { refs(listOf(it), kept[it]) }
            val beats = listOf(
                Beat(LOOK, Say("Le motif de départ est un BUG : toutes les cases vides ont exactement deux candidats, sauf %1\$@. Garde aussi deux candidats dans ces cases, et mets de côté les candidats en plus.", Cells(roof)),
                    paint = Paint(cells = roof, otherCells = bivalue, on = here, faded = faded)),
                Beat(LOOK, Say("Compte les candidats gardés. Dans chaque ligne, chaque colonne et chaque bloc, chaque chiffre qui manque a exactement deux places."),
                    paint = Paint(cells = p.cells, on = on, faded = faded)),
            )
            (beats + mateBeats(p.cells) { kept[it] }) to Paint(cells = roof, on = here, off = p.guards)
        }
        GuardedKind.BROKEN_WING -> {
            val d = digits[0]
            val open = p.units.filter { inUnit(it, d).count > 2 }.sorted()
            val turn = p.cells.map { CandidateRef(it, d) }
            val first = p.cells[0]
            val last = p.cells[n - 1]
            listOf(
                Beat(LOOK, Say("Le motif de départ est une aile brisée. Ne regarde que le %1\$@ et suis la boucle %2\$@ : chaque case voit la suivante, et la dernière voit la première. Elle a %3\$@ cases, un nombre impair.", Digit(d), Cells(p.cells), Count(n)),
                    paint = Paint(cells = p.cells, on = on, path = loop)),
                Beat(LOOK, Say("Chaque pas de la boucle suit une ligne, une colonne ou un bloc. Le %1\$@ n'y a que les deux cases du pas, sauf dans %2\$@ : là, il a des places de plus, en bleu.", Digit(d), Zones(open)),
                    paint = Paint(cells = p.cells, on = on, off = p.guards, otherUnits = open, path = loop)),
                Beat(WHY, Say("Suppose qu'aucune place en plus ne contienne le %1\$@. À chaque pas, une des deux cases l'aurait et l'autre non : il faudrait alterner. Avec %2\$@ cases, %3\$@ et %4\$@ seraient pareilles, alors qu'elles se suivent aussi. C'est impossible.", Digit(d), Count(n), Cell(first), Cell(last)),
                    paint = Paint(units = listOf(p.units[n - 1]), cells = listOf(first, last), on = turn.filterIndexed { i, _ -> i % 2 == 0 },
                        excluded = p.guards, faded = turn.filterIndexed { i, _ -> i % 2 == 1 }, path = loop)),
            ) to Paint(cells = p.cells, otherCells = roof, on = on, off = p.guards, path = loop)
        }
        GuardedKind.ODDAGON -> {
            val turn = p.cells.mapIndexed { i, c -> CandidateRef(c, digits[i % 2]) }
            listOf(
                Beat(LOOK, Say("Le motif de départ est un oddagone, une boucle impaire à deux chiffres : %1\$@. Chaque case voit la suivante, et la dernière voit la première. Le %2\$@ et le %3\$@ sont possibles dans toutes.", Cells(p.cells), Digit(digits[0]), Digit(digits[1])),
                    paint = Paint(cells = p.cells, on = on, faded = faded, path = loop)),
                Beat(WHY, Say("Avec ces deux chiffres seulement, il faudrait alterner d'une case à la suivante. La boucle a %1\$@ cases, un nombre impair : la dernière aurait le même chiffre que la première, alors qu'elles se voient. C'est impossible.", Count(n)),
                    paint = Paint(cells = listOf(p.cells[0], p.cells[n - 1]), on = turn, faded = on.filter { it !in turn } + faded, path = loop)),
            ) to Paint(cells = p.cells, on = on, off = p.guards, path = loop)
        }
    }
}

// --- Presque Exocet ---

internal class NearExocet(
    /** La place qui gêne, et son nœud. */
    val blocker: CandidateRef,
    val start: Int,
    /** La grille sans elle. */
    val board: CoachBoard,
    val reading: ExocetReading,
    /** Le même Exocet existe déjà avec cette place : elle gêne seulement une de ses règles. */
    val present: Boolean,
    /** Ce que l'Exocet montre avant le retrait, puis le retrait lui-même (en dernier). */
    val hits: List<ExocetHit>,
    val target: CandidateRef,
    val beats: Int,
)

/** Une place à essayer, et la bande de l'Exocet qu'elle gêne. */
private class ExocetBlocker(val turned: Boolean, val band: Int, val ref: CandidateRef)

/** Formes cherchées : deux cibles proches, ou une seule. Le Senior et le double demandent trop de temps avant la chaîne. */
private val nearForms = listOf(ExocetForm.DIAGONAL, ExocetForm.ALIGNED, ExocetForm.STACKED, ExocetForm.SINGLE)

/** Temps d'un presque Exocet sans la règle ni la chaîne : la place mise de côté, le but, six temps d'Exocet, la conclusion. */
private const val NEAR_FRAME = 9

/** Le presque Exocet le plus court, en moins de `below` temps ; à égalité, le premier trouvé. */
internal fun CoachBoard.nearExocet(t: ForcingTrees, below: Int): NearExocet? {
    var best: NearExocet? = null
    var limit = below
    // Une chaîne de un lien, et une règle sans phrase propre : on ne fait pas plus court.
    if (NEAR_FRAME + 1 >= limit) return null
    val readings = listOf(false, true).flatMap { turned -> (0 until 3).map { band -> exocetsInBand(turned, band, nearForms).mapNotNull { reading(it) } } }
    // Ce qu'un Exocet retire sans aide n'est pas à démontrer ici.
    val direct = HashSet<CandidateRef>()
    for (list in readings) for (r in list) for (h in exocetHits(r)) direct.addAll(h.refs)
    for (x in exocetBlockers(readings)) {
        val blocker = x.ref
        val start = t.g.find(blocker.digit, blocker.cell)
        val dist = t.dist(start)
        val left = cand.copyOf()
        left[blocker.cell] = left[blocker.cell] and Sudoku.bit(blocker.digit).inv()
        if (left[blocker.cell] == 0) continue // seul candidat : il est vrai, il n'y a pas deux cas
        val b = CoachBoard(CoachSolver(values, left, givens, uniqueness))
        for (e in b.exocetsInBand(x.turned, x.band, nearForms)) {
            val r = b.reading(e) ?: continue
            val hits = b.exocetHits(r)
            for ((i, h) in hits.withIndex()) {
                // Les règles qui suivent s'appuient sur ce que les cibles et la base ont déjà perdu : on le montre aussi.
                val before = if (h.rule < ExocetRule.TARGET_PAIRING) emptyList() else hits.subList(0, i).filter { it.rule <= ExocetRule.BASE_PAIRING }
                val said = HashSet<Say>()
                // Le second `count` n'est pas un `any` : toutes les phrases d'une règle sont retenues comme déjà dites.
                val own = (before + h).count { hit -> hit.lines.count { said.add(it) } > 0 }
                if (NEAR_FRAME + own + 1 >= limit) continue
                for (ref in h.refs) {
                    if (ref in direct) continue
                    val k = dist[t.g.find(ref.digit, ref.cell) * 2]
                    val beats = NEAR_FRAME + own + k - 1
                    if (k == 0 || beats >= limit) continue
                    limit = beats
                    val present = readings[(if (x.turned) 3 else 0) + x.band]
                        .any { it.base == r.base && it.targets == r.targets && it.parts[0].columns == r.parts[0].columns }
                    best = NearExocet(blocker, start, b, r, present, before + h, ref, beats)
                }
            }
        }
    }
    return best
}

/**
 * Les places à essayer, bande par bande. D'abord celles qui touchent un Exocet présent : base, cibles, zones suivies, et
 * cases des trois blocs (compagnes et miroirs). Puis celles dont l'absence en ferait naître un, de trois façons :
 * - une place de trop, hors de la bande, pour un chiffre de la base (condition C) ;
 * - une compagne qui a encore un seul candidat de la base ;
 * - un cinquième candidat dans la base, présent dans une seule de ses deux cases.
 */
private fun CoachBoard.exocetBlockers(readings: List<List<ExocetReading>>): List<ExocetBlocker> {
    val out = ArrayList<ExocetBlocker>()
    for (turned in listOf(false, true)) for (band in 0 until 3) {
        fun at(l: Int, k: Int) = if (turned) k * 9 + l else l * 9 + k
        fun holds(c: Int) = if (values[c] != 0) Sudoku.bit(values[c]) else cand[c]
        val top = band * 3
        // `spots[d * 9 + k]` : lignes hors de la bande où d est posé ou candidat dans la colonne k.
        val spots = IntArray(90)
        for (l in 0 until 9) {
            if (l / 3 == band) continue
            for (k in 0 until 9) for (d in Sudoku.digits(holds(at(l, k)))) spots[d * 9 + k] = spots[d * 9 + k] or (1 shl l)
        }
        val known = BooleanArray(810)
        fun add(c: Int, d: Int) {
            if (known[c * 10 + d]) return
            known[c * 10 + d] = true
            out.add(ExocetBlocker(turned, band, CandidateRef(c, d)))
        }
        for (r in readings[(if (turned) 3 else 0) + band]) {
            val e = r.parts[0]
            for (l in 0 until 9) for (k in 0 until 9) {
                val c = at(l, k)
                // Dans la bande, un miroir regarde tous les chiffres. Ailleurs, seuls comptent ceux de la base, dans les zones suivies.
                if (values[c] != 0 || (l / 3 != band && k !in e.columns)) continue
                for (d in Sudoku.digits(if (l / 3 == band) cand[c] else cand[c] and e.mask)) add(c, d)
            }
        }
        val columns = IntArray(3)
        val around = IntArray(4)
        for (line in top until top + 3) for (stack in 0 until 3) for (skip in 0 until 3) {
            val b0 = at(line, stack * 3 + if (skip == 0) 1 else 0)
            val b1 = at(line, stack * 3 + if (skip == 2) 1 else 2)
            if (values[b0] != 0 || values[b1] != 0) continue
            val full = cand[b0] or cand[b1]
            val size = popcount(full)
            if (size !in 3..5) continue
            // Base de cinq chiffres : il faut en ôter un, qui n'est que dans une case. 0 : rien à ôter.
            val gones = if (size < 5) intArrayOf(0) else Sudoku.digits(cand[b0] xor cand[b1])
            val l1 = if (line == top) top + 1 else top
            val l2 = if (line == top + 2) top + 1 else top + 2
            val far1 = if (stack == 0) 1 else 0
            val far2 = if (stack == 2) 1 else 2
            for (gone in gones) for (i in 0 until 9) {
                val mask = if (gone == 0) full else full and Sudoku.bit(gone).inv()
                columns[0] = stack * 3 + skip
                columns[1] = far1 * 3 + i / 3
                columns[2] = far2 * 3 + i % 3
                around[0] = at(l1, columns[1]); around[1] = at(l1, columns[2]); around[2] = at(l2, columns[1]); around[3] = at(l2, columns[2])
                var goal = 0
                var filled = 0
                for (c in around) if (holds(c) and mask != 0) { goal++; if (values[c] != 0) filled++ }
                if (goal !in 1..3) continue
                var free = 0
                for (d in Sudoku.digits(mask)) {
                    if (Exocet.complete(spots[d * 9 + columns[0]], spots[d * 9 + columns[1]], spots[d * 9 + columns[2]])) free = free or Sudoku.bit(d)
                    if (popcount(free) > 2) break
                }
                val loose = popcount(free)
                // Il doit rester deux cibles et aucun chiffre libre, ou une cible et un chiffre libre.
                if (gone != 0) {
                    if (filled == 0 && ((goal == 2 && loose == 0) || (goal == 1 && loose == 1))) add(if (cand[b0] and Sudoku.bit(gone) != 0) b0 else b1, gone)
                    continue
                }
                if (filled == 0 && ((goal == 2 && loose == 1) || (goal == 1 && loose == 2))) {
                    for (d in Sudoku.digits(free)) for (j in 0 until 3) for (l in 0 until 9) {
                        val k = columns[j]
                        if (spots[d * 9 + k] shr l and 1 == 0 || values[at(l, k)] != 0) continue
                        val m = IntArray(3) { spots[d * 9 + columns[it]] }
                        m[j] = m[j] and (1 shl l).inv()
                        if (!Exocet.complete(m)) add(at(l, k), d)
                    }
                }
                // Une place de trop près des cibles : les autres doivent toutes être vides.
                if (filled == 0 && goal > 1 && loose == (if (goal == 3) 0 else 1)) for (c in around) {
                    if (popcount(holds(c) and mask) == 1 && values[c] == 0) add(c, lowestDigit(cand[c] and mask))
                }
            }
        }
    }
    return out
}

internal fun almostExocetStep(n: NearExocet, t: ForcingTrees): CoachStep {
    val o = Node(t.g.nodes[n.start])
    val x = InferenceNode(n.target.digit, n.target.cell)
    val here = listOf(n.blocker.cell)
    val aside = listOf(n.blocker)
    val form = when (n.reading.form) {
        ExocetForm.SINGLE ->
            if (n.present) Say("La grille contient un Exocet à une cible. Sans ce candidat, il donnerait un retrait de plus.")
            else Say("Sans ce candidat, la grille contiendrait un Exocet à une cible.")
        ExocetForm.DIAGONAL ->
            if (n.present) Say("La grille contient un Exocet. Sans ce candidat, il donnerait un retrait de plus.")
            else Say("Sans ce candidat, la grille contiendrait un Exocet.")
        else ->
            if (n.present) Say("La grille contient un Exocet à cibles alignées. Sans ce candidat, il donnerait un retrait de plus.")
            else Say("Sans ce candidat, la grille contiendrait un Exocet à cibles alignées.")
    }
    val look = arrayListOf(
        Beat(LOOK, Say("Mets de côté un seul candidat : %1\$@.", o), form,
            paint = Paint(cells = here, otherCells = n.reading.base + n.reading.targets.filter { it != n.blocker.cell }, faded = aside)),
        Beat(LOOK, Say("Il y a deux cas : ce candidat est faux, ou il est vrai."), goalSay(x, false),
            paint = Paint(cells = here, otherCells = listOf(n.target.cell), excluded = listOf(n.target), faded = aside)),
    )
    // Premier cas : l'explication de l'Exocet, sur la grille sans ce candidat. Son dernier temps annonce tous ses retraits : on ne garde que le but.
    val inner = n.board.exocetStep(Tactic.ALMOST_EXOCET, n.reading, n.hits)
    inner.beats.dropLast(1).forEachIndexed { i, b ->
        val lines = if (i == 0) listOf(Say("Premier cas : ce candidat est faux.")) + b.lines else b.lines
        look.add(Beat(b.role, lines, b.paint.copy(faded = b.paint.faded + aside)))
    }
    return forcingStep(
        Tactic.ALMOST_EXOCET, listOf(t.branch(n.start, t.g.find(x.digit, n.target.cell) * 2)), eliminations = listOf(n.target),
        look = look, openings = listOf(Say("Second cas. Reviens à la grille de départ. Si %1\$@ est vrai :", o)),
        end = listOf(Say("Dans les deux cas, %1\$@ est faux.", Node(x))),
        start = inner.overview.copy(showsResult = false, off = inner.overview.off + n.blocker),
    )
}

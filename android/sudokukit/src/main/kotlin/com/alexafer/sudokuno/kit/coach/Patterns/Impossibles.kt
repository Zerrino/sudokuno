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
 * Lot Impossibles : motifs impossibles à trois chiffres et à quatre chiffres. Traduction de
 * Coach/Patterns/Impossibles.swift : l'ordre de parcours fait partie du contrat. Les boucles chaudes n'allouent rien.
 *
 * T : trois ou quatre chiffres. Des cases vides, toutes sans autre candidat que T, sauf une ou deux (les gardiennes). Si ces
 * cases ne peuvent pas être toutes remplies avec T, une gardienne au moins prend un candidat hors de T. L'unicité ne sert
 * pas. Les cas qui ont déjà un nom sont écartés : deux chiffres seulement (oddagone), cases d'un tridagone, et moins de huit
 * cases (ailes, ensembles nus et presque verrouillés).
 *
 * Aucune liste de motifs : la recherche trouve les cases, puis `PatternProof` écrit la preuve, chiffre par chiffre. Un motif
 * dont la preuve demande plus de trois essais n'est pas montré.
 * Sources : http://forum.enjoysudoku.com/chromatic-patterns-t39885.html (trois chiffres),
 * http://forum.enjoysudoku.com/september-2-2019-t36474.html (« incompatible quads », quatre chiffres).
 */

/** Une preuve a moins de temps que cela : au-delà, on ne la suit plus. */
private const val LONGEST_PROOF = 25

/** Le nombre de cases gardiennes, au plus. */
private const val MOST_GUARDS = 2

private val peersLo = LongArray(81) { CellSet.peers[it].lo }
private val peersHi = LongArray(81) { CellSet.peers[it].hi }

private fun has(lo: Long, hi: Long, c: Int): Boolean = if (c < 64) lo and (1L shl c) != 0L else hi and (1L shl (c - 64)) != 0L
private fun loOf(c: Int): Long = if (c < 64) 1L shl c else 0L
private fun hiOf(c: Int): Long = if (c < 64) 0L else 1L shl (c - 64)

private fun lowest(lo: Long, hi: Long): Int = if (lo != 0L) java.lang.Long.numberOfTrailingZeros(lo) else 64 + java.lang.Long.numberOfTrailingZeros(hi)

/** Comme `CellSet.forEachCell`, sans créer l'ensemble. */
private inline fun eachCell(lo: Long, hi: Long, body: (Int) -> Unit) {
    var m = lo
    while (m != 0L) { val c = java.lang.Long.numberOfTrailingZeros(m); m = m and (m - 1); body(c) }
    m = hi
    while (m != 0L) { val c = 64 + java.lang.Long.numberOfTrailingZeros(m); m = m and (m - 1); body(c) }
}

/** Motif impossible à `k` chiffres (3 ou 4) : celui dont la preuve est la plus courte. */
internal fun CoachBoard.impossiblePattern(k: Int): CoachStep? {
    var best: ProofOutcome? = null
    var result: GuardianResult? = null
    val named = if (k == 3) tridagons(limit = 4).map { CellSet.of(it.cells) } else emptyList()
    val search = ImpossibleSearch(this)
    for (mask in growingMasks(k)) {
        search.each(mask) { floor, roof ->
            val cells = search.minimal(floor, roof)
            val list = cells.cells
            if (list.size < 8 || union(list) and mask != mask || named.any { cells.isSubsetOf(it) } || guardianResult(list, mask) == null) return@each
            val proof = PatternProof(cells, search.filler.digits, mask).shortest(below = best?.count ?: LONGEST_PROOF) ?: return@each
            val g = guardianResult(proof.cells, mask) ?: return@each
            best = proof
            result = g
        }
    }
    return best?.let { patternStep(it, result!!) }
}

/** Les trios ou quatuors de chiffres, dans l'ordre de `combinations` (1 2 3, 1 2 4…), et non dans celui des masques. */
private fun growingMasks(k: Int): List<Int> =
    combinations((1..9).toList(), k).map { it.fold(0) { acc, d -> acc or Sudoku.bit(d) } }

private fun CoachBoard.patternStep(proof: ProofOutcome, g: GuardianResult): CoachStep {
    val cells = proof.cells
    val mask = proof.mask
    val digits = digitList(mask)
    val roof = cells.filter { cand[it] and mask.inv() != 0 }
    val floor = cells.filter { it !in roof }
    val on = refs(cells, mask)
    val guards = refs(roof, mask.inv())
    val beats = ArrayList<Beat>()
    beats.add(Beat(LOOK, Say("Regarde ces %1\$@ cases : %2\$@. Leurs seuls candidats sont %3\$@, sauf en %4\$@, où il y a des candidats en plus (en bleu).", Count(cells.size), Cells(cells), Digits(digits), Cells(roof)),
        paint = Paint(cells = floor, otherCells = roof, on = on, off = guards)))
    beats.add(Beat(WHY, Say("Suppose qu'aucun candidat en plus ne soit vrai. Chaque case prendrait alors un des chiffres %1\$@. Essaie de les remplir toutes : tu vas arriver à une impossibilité.", Digits(digits)), paint = Paint(cells = cells, on = on, faded = guards)))
    beats.addAll(proof.beats(this))
    beats.add(Beat(WHY, Say("Ces cases ne peuvent donc pas se remplir avec les seuls chiffres %1\$@. Au moins un des candidats en plus est vrai.", Digits(digits)), paint = Paint(cells = floor, otherCells = roof, off = guards)))
    beats.addAll(guardianBeats(g, cells) { mask })
    return CoachStep(if (digits.size == 3) Tactic.THREE_DIGIT_PATTERN else Tactic.FOUR_DIGIT_PATTERN, eliminations = g.eliminations, beats = beats,
        overview = Paint(units = g.units, cells = cells, otherCells = g.otherCells, on = on, off = guards))
}

/**
 * Les choix de cases gardiennes, `MOST_GUARDS` au plus, qui rendent impossible le remplissage des cases sans autre candidat.
 * Méthode : on remplit les cases retenues, puis autant d'autres que possible. Un motif impossible contient forcément une
 * case que ce remplissage laisse vide, sinon le remplissage lui conviendrait : on n'essaie que celles-là.
 * Un seul objet sert à tous les groupes de chiffres : ses tableaux sont réutilisés.
 */
private class ImpossibleSearch(private val board: CoachBoard) {
    val filler = PatternFiller()
    private val digits = filler.digits
    private var mask = 0
    private var floorLo = 0L
    private var floorHi = 0L
    private var poolLo = 0L
    private var poolHi = 0L
    private val roof = IntArray(MOST_GUARDS)

    /** Pour chaque case du motif, celles qu'elle voit et qui ont un chiffre en commun avec elle. */
    private val rivalsLo = LongArray(81)
    private val rivalsHi = LongArray(81)

    /** Les cases remplies ensemble, deux mots par groupe. */
    private var known = LongArray(64)
    private var knownCount = 0
    private var doneLo = 0L
    private var doneHi = 0L

    fun each(mask: Int, visit: (floor: CellSet, roof: List<Int>) -> Unit) {
        this.mask = mask
        prepare()
        if (floorLo or floorHi == 0L || poolLo or poolHi == 0L) return
        knownCount = 0
        if (filled(floorLo, floorHi)) grow(0, poolLo, poolHi, visit)
    }

    private fun prepare() {
        digits.fill(0)
        floorLo = 0; floorHi = 0; poolLo = 0; poolHi = 0
        val cand = board.cand
        board.empty.forEachCell { c ->
            digits[c] = cand[c] and mask
            if (digits[c] != 0) {
                if (cand[c] and mask.inv() == 0) { floorLo = floorLo or loOf(c); floorHi = floorHi or hiOf(c) } else { poolLo = poolLo or loOf(c); poolHi = poolHi or hiOf(c) }
            }
        }
        filler.prepare(mask)
        eachCell(floorLo or poolLo, floorHi or poolHi) { x ->
            rivalsLo[x] = peersLo[x] and filler.spotsLo(digits[x])
            rivalsHi[x] = peersHi[x] and filler.spotsHi(digits[x])
        }
        // Une case qui a plus de chiffres que de rivales dans le motif se remplit toujours, en dernier : on l'ôte.
        var moved = true
        while (moved) {
            moved = false
            eachCell(floorLo or poolLo, floorHi or poolHi) { x ->
                val isRoof = has(poolLo, poolHi, x)
                val sure = java.lang.Long.bitCount(rivalsLo[x] and floorLo) + java.lang.Long.bitCount(rivalsHi[x] and floorHi)
                val maybe = java.lang.Long.bitCount(rivalsLo[x] and poolLo) + java.lang.Long.bitCount(rivalsHi[x] and poolHi)
                if (sure + minOf(maybe, MOST_GUARDS - (if (isRoof) 1 else 0)) < popcount(digits[x])) {
                    val lo = loOf(x).inv()
                    val hi = hiOf(x).inv()
                    if (isRoof) { poolLo = poolLo and lo; poolHi = poolHi and hi } else { floorLo = floorLo and lo; floorHi = floorHi and hi }
                    moved = true
                }
            }
        }
    }

    /**
     * On ôte chaque case dont on peut se passer, dans l'ordre : le motif restant est minimal, et la preuve le lit en entier.
     * `core` : les mêmes cases, sans celles qui se remplissent toujours. L'un se remplit si et seulement si l'autre se remplit.
     */
    fun minimal(floor: CellSet, roof: List<Int>): CellSet {
        var cells = floor or CellSet.of(roof)
        var core = peel(cells)
        for (c in floor.cells + roof) {
            val single = CellSet.single(c)
            if (c in core) {
                val less = peel(core - single)
                if (less.isEmpty || filler.fill(less.lo, less.hi)) continue
                core = less
            }
            cells -= single
        }
        return cells
    }

    /** Une case qui a plus de chiffres que de rivales se remplit toujours, en dernier : on l'ôte, et on recommence. */
    private fun peel(cells: CellSet): CellSet {
        var lo = cells.lo
        var hi = cells.hi
        do {
            val oldLo = lo
            val oldHi = hi
            eachCell(lo, hi) { x ->
                if (java.lang.Long.bitCount(rivalsLo[x] and lo) + java.lang.Long.bitCount(rivalsHi[x] and hi) < popcount(digits[x])) { lo = lo and loOf(x).inv(); hi = hi and hiOf(x).inv() }
            }
        } while (lo != oldLo || hi != oldHi)
        return CellSet(lo, hi)
    }

    /** Vrai si ces cases se remplissent ensemble ; `done` reçoit alors un groupe rempli qui les contient. */
    private fun filled(lo: Long, hi: Long): Boolean {
        for (i in knownCount - 1 downTo 0) {
            if ((lo and known[2 * i].inv()) or (hi and known[2 * i + 1].inv()) != 0L) continue
            doneLo = known[2 * i]
            doneHi = known[2 * i + 1]
            return true
        }
        if (!filler.fill(lo, hi)) return false
        val value = filler.value
        var setLo = lo
        var setHi = hi
        eachCell(poolLo and lo.inv(), poolHi and hi.inv()) { y ->
            var left = digits[y]
            eachCell(peersLo[y] and setLo, peersHi[y] and setHi) { left = left and value[it].inv() }
            if (left != 0) { value[y] = left and -left; setLo = setLo or loOf(y); setHi = setHi or hiOf(y) }
        }
        if (2 * knownCount == known.size) known = known.copyOf(2 * known.size)
        known[2 * knownCount] = setLo
        known[2 * knownCount + 1] = setHi
        knownCount++
        doneLo = setLo
        doneHi = setHi
        return true
    }

    /** `count` cases gardiennes sont choisies, `open` peut encore servir. */
    private fun grow(count: Int, open0Lo: Long, open0Hi: Long, visit: (CellSet, List<Int>) -> Unit) {
        var lo = floorLo
        var hi = floorHi
        for (i in 0 until count) { lo = lo or loOf(roof[i]); hi = hi or hiOf(roof[i]) }
        if (!filled(lo, hi)) return visit(CellSet(floorLo, floorHi), List(count) { roof[it] })
        if (count == MOST_GUARDS) return
        var openLo = open0Lo
        var openHi = open0Hi
        eachCell(openLo and doneLo.inv(), openHi and doneHi.inv()) { y ->
            openLo = openLo and loOf(y).inv()
            openHi = openHi and hiOf(y).inv()
            roof[count] = y
            if (mayConclude(count + 1)) grow(count + 1, openLo, openHi, visit)
        }
    }

    /**
     * Des gardiens dans ces cases peuvent-ils encore donner une conclusion ? Ajouter une case n'en crée jamais : la coupe est
     * sûre. Une case ; un seul chiffre en plus, vu par toutes ; ou une zone commune (deux cases, ou cinq chiffres au plus).
     */
    private fun mayConclude(count: Int): Boolean {
        if (count == 1) return true
        var extra = 0
        var seenLo = -1L
        var seenHi = -1L
        for (i in 0 until count) { extra = extra or board.cand[roof[i]]; seenLo = seenLo and peersLo[roof[i]]; seenHi = seenHi and peersHi[roof[i]] }
        extra = extra and mask.inv()
        if (popcount(extra) == 1) {
            val spots = board.places[lowestDigit(extra)]
            if ((spots.lo and seenLo) or (spots.hi and seenHi) != 0L) return true
        }
        val first = roof[0]
        return (count == 2 || popcount(extra) <= 5) && ((1 until count).all { Sudoku.row(roof[it]) == Sudoku.row(first) } ||
            (1 until count).all { Sudoku.col(roof[it]) == Sudoku.col(first) } || (1 until count).all { Sudoku.box(roof[it]) == Sudoku.box(first) })
    }
}

/**
 * Remplit des cases, chacune avec un de ses `digits`, sans deux fois le même chiffre dans une zone. Swift garde les chiffres
 * de chaque case ; ici, les cases de chaque chiffre : mêmes choix, dans le même ordre, mais huit mots à copier par essai au lieu de 81.
 */
private class PatternFiller {
    val digits = IntArray(81)
    /** Le chiffre (bit) de chaque case, valable pour les seules cases du dernier `fill` réussi. */
    val value = IntArray(81)
    private val bits = IntArray(4)
    private var k = 0
    /** Par chiffre du motif, les cases où il est possible au départ (deux mots). */
    private val spots = LongArray(8)
    /** La même chose à chaque profondeur, pour les cases pas encore remplies. */
    private val stack = LongArray(82 * 8)

    /** À appeler quand `digits` a changé. */
    fun prepare(mask: Int) {
        k = 0
        var m = mask
        while (m != 0) { bits[k++] = m and -m; m = m and (m - 1) }
        spots.fill(0)
        for (c in 0 until 81) if (digits[c] != 0) for (i in 0 until k) {
            if (digits[c] and bits[i] != 0) { spots[2 * i] = spots[2 * i] or loOf(c); spots[2 * i + 1] = spots[2 * i + 1] or hiOf(c) }
        }
    }

    /** Les cases où un de ces chiffres est possible au départ. */
    fun spotsLo(mask: Int): Long { var out = 0L; for (i in 0 until k) if (mask and bits[i] != 0) out = out or spots[2 * i]; return out }
    fun spotsHi(mask: Int): Long { var out = 0L; for (i in 0 until k) if (mask and bits[i] != 0) out = out or spots[2 * i + 1]; return out }

    /** Vrai si toutes ces cases se remplissent ensemble ; `value` donne alors le chiffre de chacune. Tous les cas sont essayés. */
    fun fill(lo: Long, hi: Long): Boolean {
        for (i in 0 until k) { stack[2 * i] = spots[2 * i] and lo; stack[2 * i + 1] = spots[2 * i + 1] and hi }
        return go(lo, hi, 0)
    }

    private fun go(openLo: Long, openHi: Long, now: Int): Boolean {
        if (openLo or openHi == 0L) return true
        // Les cases qui ont au moins 1, 2, 3, 4 chiffres.
        var lo1 = 0L; var lo2 = 0L; var lo3 = 0L; var lo4 = 0L
        var hi1 = 0L; var hi2 = 0L; var hi3 = 0L; var hi4 = 0L
        for (i in 0 until k) {
            val lo = stack[now + 2 * i]
            val hi = stack[now + 2 * i + 1]
            lo4 = lo4 or (lo3 and lo); lo3 = lo3 or (lo2 and lo); lo2 = lo2 or (lo1 and lo); lo1 = lo1 or lo
            hi4 = hi4 or (hi3 and hi); hi3 = hi3 or (hi2 and hi); hi2 = hi2 or (hi1 and hi); hi1 = hi1 or hi
        }
        if (lo1 != openLo || hi1 != openHi) return false // une case n'a plus de chiffre
        // La première des cases qui ont le moins de chiffres.
        val best = when {
            lo1 and lo2.inv() or (hi1 and hi2.inv()) != 0L -> lowest(lo1 and lo2.inv(), hi1 and hi2.inv())
            lo2 and lo3.inv() or (hi2 and hi3.inv()) != 0L -> lowest(lo2 and lo3.inv(), hi2 and hi3.inv())
            lo3 and lo4.inv() or (hi3 and hi4.inv()) != 0L -> lowest(lo3 and lo4.inv(), hi3 and hi4.inv())
            else -> lowest(lo4, hi4)
        }
        val next = now + 8
        val lo = loOf(best).inv()
        val hi = hiOf(best).inv()
        for (i in 0 until k) {
            if (!has(stack[now + 2 * i], stack[now + 2 * i + 1], best)) continue
            for (j in 0 until k) { stack[next + 2 * j] = stack[now + 2 * j] and lo; stack[next + 2 * j + 1] = stack[now + 2 * j + 1] and hi }
            stack[next + 2 * i] = stack[next + 2 * i] and peersLo[best].inv()
            stack[next + 2 * i + 1] = stack[next + 2 * i + 1] and peersHi[best].inv()
            if (go(openLo and lo, openHi and hi, next)) { value[best] = bits[i]; return true }
        }
        return false
    }
}

/** Pourquoi un chiffre est posé : voir `PatternProof`. */
private sealed interface ProofReason {
    class Role(val digits: List<Int>) : ProofReason
    data object Only : ProofReason
    class Zone(val unit: Int) : ProofReason
    /** `first` : premier essai de la case. `same` : chiffres dont l'essai serait identique. */
    class Attempt(val options: List<Int>, val first: Boolean, val same: List<Int>) : ProofReason
}

/** `premises` : les coups dont celui-ci dépend, par leur rang (un coup par case : 81 au plus, d'où `CellSet`). */
private class ProofMove(val cell: Int, val digit: Int, val reason: ProofReason, val premises: CellSet)

/** La contradiction : une case sans chiffre (`unit` = -1), ou une zone où le chiffre n'a plus de place. */
private class ProofEnd(val cell: Int, val unit: Int, val digit: Int)

/** Un essai, du début à sa contradiction. `from` : premier coup qui n'était pas déjà dans l'essai précédent. */
private class ProofLine(val moves: List<ProofMove>, val from: Int, val end: ProofEnd)

private class ProofOutcome(val cells: List<Int>, val lines: List<ProofLine>, val mask: Int) {
    val count: Int = lines.sumOf { it.moves.size - it.from + 1 }

    /** Un temps par chiffre posé, avec la grille du moment. */
    fun beats(board: CoachBoard): List<Beat> {
        val guards = board.refs(cells, mask.inv())
        val k = popcount(mask)
        val out = ArrayList<Beat>()
        for (line in lines) {
            val all = line.moves.map { CandidateRef(it.cell, it.digit) }
            for (i in line.from until line.moves.size) {
                val m = line.moves[i]
                val done = all.subList(0, i + 1).toList()
                val paint = Paint(cells = listOf(m.cell), otherCells = cells.filter { it != m.cell }, on = done, faded = guards)
                out.add(when (val r = m.reason) {
                    is ProofReason.Role -> Beat(WHY, Say("Les chiffres %1\$@ sont possibles dans exactement les mêmes cases du motif : ils jouent le même rôle. Choisis-en un, le %2\$@, et mets-le en %3\$@. Avec un autre, la suite serait la même.", Digits(r.digits), Digit(m.digit), Cell(m.cell)), paint = paint)
                    ProofReason.Only -> Beat(WHY, Say("%1\$@ prend le %2\$@ : c'est le seul chiffre du motif qui lui reste.", Cell(m.cell), Digit(m.digit)),
                        paint = paint.copy(excluded = board.refs(listOf(m.cell), mask and Sudoku.bit(m.digit).inv())))
                    is ProofReason.Zone -> Beat(WHY, Say("Le motif a %2\$@ cases dans %1\$@ : elles se partagent les %2\$@ chiffres. Le %3\$@ n'a plus qu'une place : %4\$@.", Zone(r.unit), Count(k), Digit(m.digit), Cell(m.cell)),
                        paint = paint.copy(units = listOf(r.unit), excluded = board.refs(cells.filter { c -> c in CellSet.units[r.unit] && done.none { it.cell == c } }, Sudoku.bit(m.digit))))
                    is ProofReason.Attempt -> {
                        val text = arrayListOf(if (r.first) Say("Il reste plusieurs chiffres pour %1\$@ : %2\$@. Essaie d'abord le %3\$@.", Cell(m.cell), Digits(r.options), Digit(m.digit)) else Say("Reviens à %1\$@ : efface le chiffre essayé et tout ce qui a suivi. Essaie maintenant le %2\$@.", Cell(m.cell), Digit(m.digit)))
                        if (r.same.size > 1) text.add(Say("Les chiffres %1\$@ jouent encore le même rôle : un seul essai suffit pour eux.", Digits(r.same)))
                        Beat(WHY, text, paint)
                    }
                })
            }
            val end = line.end
            out.add(if (end.unit < 0) {
                Beat(WHY, Say("%1\$@ ne peut plus recevoir aucun chiffre du motif : impossible.", Cell(end.cell)),
                    paint = Paint(cells = listOf(end.cell), otherCells = cells.filter { it != end.cell }, on = all, excluded = board.refs(listOf(end.cell), mask), faded = guards))
            } else {
                val here = cells.filter { it in CellSet.units[end.unit] }
                Beat(WHY, Say("Dans %1\$@, les %2\$@ cases du motif devraient prendre les %2\$@ chiffres, un par case. Mais le %3\$@ n'y a plus de place : impossible.", Zone(end.unit), Count(k), Digit(end.digit)),
                    paint = Paint(units = listOf(end.unit), cells = here, otherCells = cells.filter { it !in here }, on = all,
                        excluded = board.refs(here.filter { c -> all.none { it.cell == c } }, Sudoku.bit(end.digit)), faded = guards))
            })
        }
        return out
    }
}

/**
 * La preuve qu'on ne peut pas remplir les cases d'un motif, comme on la ferait au crayon : un chiffre à la fois, forcé, et
 * trois essais au plus. Quatre raisons de poser un chiffre :
 * - rôle : des chiffres possibles dans exactement les mêmes cases du motif, et pas encore posés, sont interchangeables. Un
 *   remplissage où la case prend l'un en donne un autre où elle prend l'autre : il suffit d'essayer le premier ;
 * - seul : la case n'a plus qu'un chiffre ;
 * - zone : k cases du motif dans une zone, pour k chiffres : elles les prennent tous, et ce chiffre n'y a plus qu'une place ;
 * - essai : tous les chiffres qui restent à la case sont essayés l'un après l'autre.
 * Fin d'un essai : une case sans chiffre, ou une zone de k cases où un chiffre n'a plus de place.
 */
private class PatternProof(private val cells: CellSet, private val digits: IntArray, private val mask: Int) {
    /** Les essais d'une case : ses chiffres (bits), et pour chacun la suite (`null` : contradiction immédiate). */
    private class Split(val cell: Int, val bits: IntArray, val then: Array<Split?>)
    private class Cut(val tree: Split, val leaves: Int, val steps: Int)

    /**
     * Par chiffre du motif (rang i, de 0 à 3) : les cases sans chiffre où il reste possible (`sets[4 * i]`, `[4 * i + 1]`), et
     * celles qui l'ont pris (`[4 * i + 2]`, `[4 * i + 3]`). À la fin, les cases sans chiffre.
     */
    private class State(val sets: LongArray = LongArray(18)) {
        var used = 0
        var steps = 0
        val openLo: Long get() = sets[16]
        val openHi: Long get() = sets[17]
        fun copy() = State(sets.copyOf()).also { it.used = used; it.steps = steps }
    }

    private val bits = digitList(mask).map { Sudoku.bit(it) }.toIntArray()
    private val k = bits.size
    /** Les zones où le motif a k cases, et ces cases. */
    private val zones = (0 until 27).filter { (CellSet.units[it] and cells).count == k }.toIntArray()
    private val zoneCells = Array(zones.size) { CellSet.units[zones[it]] and cells }
    /** Pour chaque chiffre (0…8), ceux qui sont possibles dans exactement les mêmes cases, lui compris. */
    private val twins = IntArray(9)

    init {
        val spots = Array(9) { d -> CellSet.of(cells.cells.filter { digits[it] shr d and 1 == 1 }) }
        for (a in 0 until 9) if (!spots[a].isEmpty) for (b in 0 until 9) if (spots[a] == spots[b]) twins[a] = twins[a] or (1 shl b)
    }

    // Recherche

    private fun start(): State {
        val s = State()
        cells.forEachCell { c ->
            for (i in 0 until k) if (digits[c] and bits[i] != 0) { s.sets[4 * i] = s.sets[4 * i] or loOf(c); s.sets[4 * i + 1] = s.sets[4 * i + 1] or hiOf(c) }
        }
        s.sets[16] = cells.lo
        s.sets[17] = cells.hi
        return s
    }

    /** Les chiffres qui restent à une case. */
    private fun left(s: State, c: Int): Int {
        var out = 0
        for (i in 0 until k) if (has(s.sets[4 * i], s.sets[4 * i + 1], c)) out = out or bits[i]
        return out
    }

    private fun put(s: State, c: Int, bit: Int) {
        val t = s.sets
        val lo = loOf(c)
        val hi = hiOf(c)
        for (i in 0 until k) {
            t[4 * i] = t[4 * i] and lo.inv()
            t[4 * i + 1] = t[4 * i + 1] and hi.inv()
            if (bits[i] != bit) continue
            t[4 * i] = t[4 * i] and peersLo[c].inv()
            t[4 * i + 1] = t[4 * i + 1] and peersHi[c].inv()
            t[4 * i + 2] = t[4 * i + 2] or lo
            t[4 * i + 3] = t[4 * i + 3] or hi
        }
        t[16] = t[16] and lo.inv()
        t[17] = t[17] and hi.inv()
        s.used = s.used or bit
        s.steps++
    }

    // Ce que `next` a trouvé : la case, le chiffre, et la zone (-1 : la case elle-même).
    private var cell = 0
    private var bit = 0
    private var unit = -1

    /** Un chiffre forcé (`MOVE`), une contradiction (`END`), ou rien (`NONE`). */
    private fun next(s: State): Int {
        val t = s.sets
        var onceLo = 0L
        var onceHi = 0L
        var twiceLo = 0L
        var twiceHi = 0L
        for (i in 0 until k) {
            twiceLo = twiceLo or (onceLo and t[4 * i])
            twiceHi = twiceHi or (onceHi and t[4 * i + 1])
            onceLo = onceLo or t[4 * i]
            onceHi = onceHi or t[4 * i + 1]
        }
        val deadLo = s.openLo and onceLo.inv()
        val deadHi = s.openHi and onceHi.inv()
        if (deadLo or deadHi != 0L) { cell = lowest(deadLo, deadHi); bit = 0; unit = -1; return END }
        val singleLo = onceLo and twiceLo.inv()
        val singleHi = onceHi and twiceHi.inv()
        var found = false
        if (singleLo or singleHi != 0L) { cell = lowest(singleLo, singleHi); bit = left(s, cell); unit = -1; found = true }
        for (z in zones.indices) {
            val zone = zoneCells[z]
            for (i in 0 until k) {
                if ((t[4 * i + 2] and zone.lo) or (t[4 * i + 3] and zone.hi) != 0L) continue
                val lo = t[4 * i] and zone.lo
                val hi = t[4 * i + 1] and zone.hi
                if (lo or hi == 0L) { bit = bits[i]; unit = zones[z]; return END }
                if (!found && java.lang.Long.bitCount(lo) + java.lang.Long.bitCount(hi) == 1) { cell = lowest(lo, hi); bit = bits[i]; unit = zones[z]; found = true }
            }
        }
        return if (found) MOVE else NONE
    }

    /** Pose tout ce qui est forcé. Faux si une contradiction apparaît. */
    private fun run(s: State): Boolean {
        while (true) when (next(s)) { END -> return false; NONE -> return true; else -> put(s, cell, bit) }
    }

    private fun same(bit: Int, used: Int): Int = if (used and bit != 0) bit else twins[Integer.numberOfTrailingZeros(bit)] and used.inv()

    /** Les chiffres à essayer dans la case, en masque : un seul par groupe de chiffres interchangeables. */
    private fun choices(s: State, c: Int): Int {
        var out = 0
        var m = left(s, c)
        while (m != 0) {
            val b = m and -m
            out = out or b
            m = m and same(b, s.used).inv()
        }
        return out
    }

    private fun split(s: State, leaves: Int): Cut? {
        if (leaves < 2) return null
        var best: Cut? = null
        cell@ for (c in CellSet(s.openLo, s.openHi).cells) {
            val options = choices(s, c)
            val count = popcount(options)
            if (count < 2 || count > leaves) continue
            var spent = 0
            var steps = 0
            val tried = IntArray(count)
            val then = arrayOfNulls<Split>(count)
            val open = arrayOfNulls<State>(count)
            var opened = 0
            var m = options
            for (i in 0 until count) {
                val b = m and -m
                m = m xor b
                tried[i] = b
                val t = s.copy()
                t.steps = 0
                put(t, c, b)
                if (run(t)) { open[i] = t; opened++ } else { spent++; steps += t.steps }
                // Un essai sans contradiction immédiate en demande au moins deux : inutile d'aller plus loin s'il y en a trop.
                if (spent + 2 * opened + count - 1 - i > leaves) continue@cell
            }
            for (i in 0 until count) {
                val t = open[i] ?: continue
                opened--
                val r = split(t, leaves - spent - opened) ?: continue@cell
                spent += r.leaves
                steps += t.steps + r.steps
                then[i] = r.tree
            }
            if (spent < (best?.leaves ?: 99) || (spent == best!!.leaves && steps < best.steps)) best = Cut(Split(c, tried, then), spent, steps)
        }
        return best
    }

    /** Un début de preuve sans essai : les cases et chiffres choisis par leur rôle, et l'état où ils mènent. */
    private class Ready(val state: State, val cells: List<Int>, val bits: List<Int>)

    /** La preuve la plus courte, si elle tient en trois essais et en moins de `below` temps. */
    fun shortest(below: Int): ProofOutcome? {
        // Chiffres interchangeables : on remplit d'abord une zone, ou une case et ses voisines.
        val starts = ArrayList<List<Int>>()
        starts.add(emptyList())
        if (zones.isEmpty()) for (c in cells.cells) starts.add(listOf(c) + (CellSet.peers[c] and cells).cells) else for (z in zoneCells) starts.add(z.cells)
        val ready = ArrayList<Ready>()
        var best: ProofOutcome? = null
        fun keep(r: Ready, tree: Split?) {
            val o = write(r, tree)
            if (o.count < (best?.count ?: below)) best = o
        }
        for (order in starts) {
            val s = start()
            val where = ArrayList<Int>()
            val what = ArrayList<Int>()
            for (c in order) {
                if (popcount(left(s, c)) <= 1) continue
                val options = choices(s, c)
                if (popcount(options) == 1) { where.add(c); what.add(options); put(s, c, options) }
            }
            val r = Ready(s, where, what)
            if (run(s)) ready.add(r) else keep(r, null)
        }
        for (leaves in 2..3) {
            if (best != null) break
            for (r in ready) split(r.state, leaves)?.let { keep(r, it.tree) }
        }
        return best
    }

    // Écriture

    /** Un essai en cours d'écriture : tous ses coups, et ceux qui servent (par leur rang). */
    private class Draft(val path: List<ProofMove>, var used: CellSet, val end: ProofEnd)
    /** Ce qu'une partie de la preuve utilise : des coups posés AVANT elle (par leur rang), des cases, et ses essais. */
    private class Part(var needed: CellSet, var cells: CellSet, val lines: ArrayList<Draft>)

    private val moves = ArrayList<ProofMove>()

    private fun apply(s: State, cause: IntArray, m: ProofMove) {
        val b = Sudoku.bit(m.digit)
        for (d in Sudoku.digits(left(s, m.cell))) if (d != m.digit) cause[m.cell * 9 + d - 1] = moves.size
        eachCell(peersLo[m.cell] and s.openLo, peersHi[m.cell] and s.openHi) { p -> if (left(s, p) and b != 0) cause[p * 9 + m.digit - 1] = moves.size }
        put(s, m.cell, b)
        moves.add(m)
    }

    /** Les coups qui ont ôté à la case ses chiffres, sauf `keep`. */
    private fun lost(cause: IntArray, c: Int, keep: Int): CellSet {
        var out = CellSet.EMPTY
        for (d in Sudoku.digits(digits[c] and keep.inv())) { val i = cause[c * 9 + d - 1]; if (i >= 0) out = out or CellSet.single(i) }
        return out
    }

    /** Les coups qui ont ôté le chiffre aux cases de la zone, sauf `keep`. */
    private fun gone(cause: IntArray, u: Int, b: Int, keep: Int): CellSet {
        var out = CellSet.EMPTY
        inZone(u).forEachCell { c ->
            if (c != keep && digits[c] and b != 0) { val i = cause[c * 9 + lowestDigit(b) - 1]; if (i >= 0) out = out or CellSet.single(i) }
        }
        return out
    }

    private fun inZone(u: Int): CellSet = zoneCells[zones.indexOf(u)]

    /** Remonte aux raisons des coups de rang `from` et plus, et les range dans chaque essai. */
    private fun close(part: Part, from: Int): Part {
        var own = CellSet.EMPTY
        for (i in moves.size - 1 downTo from) {
            if (i !in part.needed) continue
            val m = moves[i]
            own = own or CellSet.single(i)
            part.needed = (part.needed - CellSet.single(i)) or m.premises
            part.cells = part.cells or CellSet.single(m.cell)
            if (m.reason is ProofReason.Zone) part.cells = part.cells or inZone(m.reason.unit)
        }
        for (l in part.lines) l.used = l.used or own
        return part
    }

    /** `s` et `cause` sont modifiés : l'appelant donne des copies. */
    private fun prove(s: State, cause: IntArray, tree: Split?): Part {
        val from = moves.size
        var found = next(s)
        while (found == MOVE) {
            val c = cell
            val premises = if (unit >= 0) gone(cause, unit, bit, keep = c) else lost(cause, c, keep = bit)
            apply(s, cause, ProofMove(c, lowestDigit(bit), if (unit >= 0) ProofReason.Zone(unit) else ProofReason.Only, premises))
            found = next(s)
        }
        val part: Part
        if (found == END) {
            part = if (unit < 0) Part(lost(cause, cell, keep = 0), CellSet.single(cell), arrayListOf(Draft(moves.toList(), CellSet.EMPTY, ProofEnd(cell, -1, 0))))
            else Part(gone(cause, unit, bit, keep = -1), inZone(unit), arrayListOf(Draft(moves.toList(), CellSet.EMPTY, ProofEnd(-1, unit, lowestDigit(bit)))))
        } else {
            checkNotNull(tree) { "preuve incomplète" }
            val c = tree.cell
            val open = left(s, c)
            val here = moves.size
            part = Part(lost(cause, c, keep = open), CellSet.single(c), ArrayList())
            for (i in tree.bits.indices) {
                val b = tree.bits[i]
                val t = s.copy()
                val k = cause.copyOf()
                apply(t, k, ProofMove(c, lowestDigit(b), ProofReason.Attempt(digitList(open), i == 0, digitList(same(b, s.used) and open)), CellSet.EMPTY))
                val sub = prove(t, k, tree.then[i])
                moves.removeAt(here)
                // L'essai sert toujours : sinon une preuve avec moins d'essais existerait, et elle passe avant.
                for (l in sub.lines) l.used = l.used or CellSet.single(here)
                part.needed = part.needed or (sub.needed - CellSet.single(here))
                part.cells = part.cells or sub.cells
                part.lines.addAll(sub.lines)
            }
        }
        close(part, from)
        while (moves.size > from) moves.removeAt(moves.size - 1)
        return part
    }

    /** Refait la preuve en notant ce dont chaque coup dépend, et ne garde que ce qui sert. */
    private fun write(r: Ready, tree: Split?): ProofOutcome {
        moves.clear()
        val s = start()
        val cause = IntArray(729) { -1 }
        for (i in r.cells.indices) {
            val c = r.cells[i]
            val b = r.bits[i]
            val open = left(s, c)
            apply(s, cause, ProofMove(c, lowestDigit(b), ProofReason.Role(digitList(same(b, s.used) and open)), lost(cause, c, keep = open)))
        }
        val whole = close(prove(s, cause, tree), from = 0)
        val lines = ArrayList<ProofLine>()
        for (l in whole.lines) {
            val kept = l.used.cells.map { l.path[it] }
            var shared = 0
            val last = lines.lastOrNull()?.moves
            if (last != null) while (shared < minOf(last.size, kept.size) && last[shared].cell == kept[shared].cell && last[shared].digit == kept[shared].digit) shared++
            lines.add(ProofLine(kept, shared, l.end))
        }
        return ProofOutcome(whole.cells.cells, lines, mask)
    }

    private companion object {
        const val NONE = 0
        const val MOVE = 1
        const val END = 2
    }
}

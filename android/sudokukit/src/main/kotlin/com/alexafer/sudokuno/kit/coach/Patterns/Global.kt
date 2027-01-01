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
 * Lot Global : analyse des tresses, égalité d'ensembles (anneau de Phistomefel), exclusion alignée par trois.
 * Aucune ne suppose que la grille n'a qu'une solution. Traduction de Coach/Patterns/Global.swift : l'ordre de parcours fait
 * partie du contrat.
 */

// --- Tresses ---

/**
 * Une bande : trois rangées voisines (lignes, ou colonnes si `turned`) et leurs trois blocs, tous numérotés 0, 1, 2.
 *
 * PARCOURS. Un chiffre va une fois dans chaque bloc et une fois sur chaque rangée : d'un bloc au suivant il change de rangée, et il les
 * prend toutes les trois. Il « avance » (r, r + 1, r + 2, en revenant à la première après la dernière) ou il « recule »
 * (r, r − 1, r − 2). Parcours 0, 1, 2 : avancer depuis la rangée 0, 1, 2 du premier bloc. Parcours 3, 4, 5 : reculer depuis elle.
 *
 * THÉORÈME. Le nombre de chiffres qui avancent est le même pour les trois rangées de départ.
 * Preuve. x(r) chiffres avancent depuis la rangée r du premier bloc, donc 3 − x(r) reculent. Dans le deuxième bloc, la rangée r
 * reçoit ceux qui avancent depuis r − 1 et ceux qui reculent depuis r + 1 : x(r − 1) + 3 − x(r + 1) = 3, ses trois cases.
 * Donc x(r − 1) = x(r + 1), pour chaque r modulo 3 : les trois sont égaux. ∎
 * Avec n pour ce nombre (0 à 3), chaque parcours qui avance prend n chiffres, et chaque parcours qui recule 3 − n.
 *
 * CE QU'ON EN TIRE. Pour chacun des quatre n, il faut répartir les neuf chiffres entre les six parcours sans dépasser ces nombres.
 * Le total des places vaut 9. D'après le théorème de Hall, c'est possible si et seulement si aucun groupe de parcours n'a plus de
 * chiffres obligés d'y aller que de places. Une place qui rend les quatre n impossibles est fausse. La recherche essaie les 63
 * groupes de parcours : elle est complète pour ce que disent les rangées et les blocs d'UNE bande.
 * Ce qu'elle ne voit pas : la case précise où va un chiffre, et les autres bandes.
 * Source : http://sudopedia.enjoysudoku.com/Braid_Analysis.html
 */
private class Chute(val turned: Boolean, val band: Int) {
    private val trios = List(9) { n -> List(3) { k -> if (turned) (n % 3 * 3 + k) * 9 + band * 3 + n / 3 else (band * 3 + n / 3) * 9 + n % 3 * 3 + k } }
    private val trioSets = trios.map { CellSet.of(it) }

    /** La rangée r, comme numéro de zone. */
    fun line(r: Int): Int = (if (turned) 9 else 0) + band * 3 + r
    /** Les trois cases de la rangée r dans le bloc b. */
    fun cells(r: Int, b: Int): List<Int> = trios[r * 3 + b]
    fun set(r: Int, b: Int): CellSet = trioSets[r * 3 + b]
    fun box(b: Int): Int = 18 + if (turned) b * 3 + band else band * 3 + b

    companion object {
        /** La rangée où passe le parcours t dans le bloc b. */
        fun row(t: Int, b: Int): Int = if (t < 3) (t + b) % 3 else (t - b) % 3
        /** Les deux parcours qui passent par la rangée r du bloc b, en masque. */
        fun through(r: Int, b: Int): Int = (1 shl ((r + 3 - b) % 3)) or (1 shl (3 + (r + b) % 3))
        /** Places de ce groupe de parcours quand n chiffres avancent depuis chaque rangée. */
        fun room(tracks: Int, n: Int): Int = popcount(tracks and 7) * n + popcount(tracks shr 3) * (3 - n)
        val all: List<Chute> by lazy { listOf(false, true).flatMap { t -> List(3) { Chute(t, it) } } }
    }
}

/**
 * Pourquoi une répartition échoue. Trop de chiffres : ceux-ci n'ont que ces parcours, qui ont une place de moins. Ou l'inverse,
 * trop de places (`isGap`) : ces parcours attendent `room` chiffres, et seuls ceux-ci peuvent les suivre.
 * C'est le même fait, vu depuis les parcours ou depuis les autres : on garde la version qui cite le moins de chiffres.
 */
private class Crowd(val tracks: Int, val digits: List<Int>, val isGap: Boolean, val room: Int) {
    val cost: Int get() = if (isGap) digits.size + 2 else digits.size
}

/** Pour chaque chiffre (rang d − 1), les parcours où il a encore une place dans chacun des trois blocs. */
private fun CoachBoard.tracks(c: Chute): IntArray {
    val open = IntArray(9) // par rangée et bloc : les chiffres posés ou possibles
    for (r in 0 until 3) for (b in 0 until 3) for (x in c.cells(r, b)) {
        open[r * 3 + b] = open[r * 3 + b] or if (values[x] != 0) Sudoku.bit(values[x]) else cand[x]
    }
    val out = IntArray(9)
    for (t in 0 until 6) {
        var m = open[Chute.row(t, 0) * 3] and open[Chute.row(t, 1) * 3 + 1] and open[Chute.row(t, 2) * 3 + 2]
        while (m != 0) { val i = Integer.numberOfTrailingZeros(m); out[i] = out[i] or (1 shl t); m = m and (m - 1) }
    }
    return out
}

/** La raison la plus courte de refuser ce nombre n, s'il y en a une. */
private fun crowd(options: IntArray, n: Int): Crowd? {
    var tracks = 0
    var least = Int.MAX_VALUE
    var isGap = false
    for (t in 1 until 63) {
        val room = Chute.room(t, n)
        var forced = 0
        for (o in options) if (o and t.inv() == 0) forced++
        if (forced <= room) continue
        // Trouver un manque demande de vérifier que les autres chiffres n'y vont pas : deux de plus.
        val gap = 9 - forced + 2
        val cost = minOf(room + 1, gap)
        if (cost < least) { tracks = t; least = cost; isGap = gap < room + 1 }
    }
    if (tracks == 0) return null
    val room = Chute.room(tracks, n)
    val (forced, others) = (1..9).partition { options[it - 1] and tracks.inv() == 0 }
    return if (isGap) Crowd(63 and tracks.inv(), others, isGap = true, room = 9 - room)
    // Les chiffres qui ont le moins de parcours d'abord : ce sont les plus faciles à vérifier. Tri stable : à égalité, le plus petit.
    else Crowd(tracks, forced.sortedBy { popcount(options[it - 1]) }.take(room + 1).sorted(), isGap = false, room = room)
}

private class Braid(val cost: Int, val chute: Chute, val digit: Int, val assumed: Int, val cells: List<Int>, val base: List<Crowd?>, val then: List<Crowd?>)

/** Analyse des tresses. */
internal fun CoachBoard.braidAnalysis(): CoachStep? {
    var best: Braid? = null
    for (c in Chute.all) {
        val options = tracks(c)
        if (options.any { it == 0 }) continue
        val base = List(4) { crowd(options, it) }
        for (d in 1..9) {
            val mine = options[d - 1]
            if (popcount(mine) <= 1) continue
            var tried = 0L // un bit par groupe de parcours
            for (b in 0 until 3) for (r in 0 until 3) {
                val a = Chute.through(r, b) and mine
                // Aucun parcours : ce sont des candidats verrouillés, pas une tresse.
                if (a == 0 || a == mine || tried and (1L shl a) != 0L) continue
                tried = tried or (1L shl a)
                options[d - 1] = a
                val then = arrayOfNulls<Crowd>(4)
                val fails = (0..3).all { n -> base[n] != null || crowd(options, n)?.also { then[n] = it } != null }
                options[d - 1] = mine
                if (!fails) continue
                val cost = (0..3).sumOf { (base[it] ?: then[it]!!).cost }
                if (cost >= (best?.cost ?: Int.MAX_VALUE)) continue
                // Toutes les places de d qui n'ont que ces parcours-là.
                val cells = ArrayList<Int>()
                for (b2 in 0 until 3) for (r2 in 0 until 3) {
                    val way = Chute.through(r2, b2) and mine
                    if (way != 0 && way and a.inv() == 0) cells.addAll((c.set(r2, b2) and places[d]).cells)
                }
                if (cells.isEmpty()) continue
                best = Braid(cost, c, d, a, cells.sorted(), base, then.asList())
            }
        }
    }
    return best?.let { braidStep(it) }
}

private fun CoachBoard.braidStep(best: Braid): CoachStep {
    val c = best.chute
    val d = best.digit
    val all = tracks(c)
    val out = best.cells.map { CandidateRef(it, d) }
    val rows = List(3) { c.line(it) }
    fun lines(m: Int): List<Int> = (0 until 3).filter { m and (1 shl it) != 0 }.map { c.line(it) }
    fun way(t: Int): List<Int> = (0 until 3).flatMap { c.cells(Chute.row(t, it), it) }

    // L'exemple du premier temps : les deux parcours qui partent de la première rangée.
    val start = c.cells(0, 0)
    val beats = arrayListOf(
        Beat(LOOK, Say("Prends %1\$@, puis %2\$@ : ces trois rangées traversent les trois mêmes blocs.", Zones(rows), Zones(List(3) { c.box(it) })), paint = Paint(units = rows)),
        Beat(LOOK, Say("Un chiffre va une fois dans chaque bloc et une fois sur chaque rangée. Depuis %1\$@, il a donc deux parcours. Soit il avance : %2\$@, puis %3\$@. Soit il recule (en bleu) : %3\$@, puis %2\$@.", Zone(rows[0]), Zone(rows[1]), Zone(rows[2])), paint = Paint(cells = way(0), otherCells = way(3).filter { it !in start })),
        Beat(LOOK, Say("C'est pareil depuis les deux autres rangées ; après la dernière, on revient à la première. Dans ce premier bloc, compte les chiffres qui avancent depuis chaque rangée."), paint = Paint(cells = (0 until 3).flatMap { c.cells(it, 0) })),
        Beat(WHY, Say("Regarde maintenant ces trois cases du bloc suivant : %1\$@. Leurs chiffres avancent depuis %2\$@, ou reculent (en bleu) depuis %3\$@. Il en faut trois.", Cells(c.cells(1, 1)), Zone(rows[0]), Zone(rows[2])),
            paint = Paint(cells = c.cells(1, 1) + start, otherCells = c.cells(2, 0))),
        Beat(WHY, Say("S'il en avance 1 depuis %1\$@, il en recule 2 depuis %2\$@, dont le troisième chiffre avance. Les deux rangées font donc avancer autant de chiffres. Avec 0, 2 ou 3, et pour l'autre rangée, c'est pareil : un seul nombre pour les trois.", Zone(rows[0]), Zone(rows[2])), paint = Paint(cells = start, otherCells = c.cells(2, 0))),
    )
    fun tell(n: Int, w: Crowd, assumed: Boolean): Beat {
        // Les places de ces chiffres dans la bande ; celles du chiffre supposé, seulement dans les cases visées.
        val on = ArrayList<CandidateRef>()
        val cells = ArrayList<Int>()
        for (e in w.digits) {
            val target = assumed && e == d
            val may = if (target) best.assumed else all[e - 1]
            for (b in 0 until 3) for (r in 0 until 3) {
                if (Chute.through(r, b) and may == 0) continue
                for (x in c.cells(r, b)) if (values[x] == e) cells.add(x) else if (x in places[e] && !(target && x !in best.cells)) on.add(CandidateRef(x, e))
            }
        }
        val go = lines(w.tracks and 7)
        val turn = lines(w.tracks shr 3)
        val shown = (cells + on.map { it.cell }).distinct().sorted()
        val paint = Paint(units = (go + turn).distinct().sorted(), cells = shown, on = on,
            // Un seul parcours à remplir : on montre ses neuf cases.
            otherCells = if (w.isGap && popcount(w.tracks) == 1) way(Integer.numberOfTrailingZeros(w.tracks)).filter { it !in shown } else emptyList())
        val number = Count(n)
        val room = Count(w.room)
        val digits = Digits(w.digits)
        val count = Count(w.digits.size)
        val say = when {
            n == 0 && turn.isEmpty() && !w.isGap -> Say("Et si ce nombre était 0 ? Aucun chiffre n'avancerait. Or le %1\$@ ne peut qu'avancer : impossible.", Digit(w.digits[0]))
            n == 3 && go.isEmpty() && !w.isGap -> Say("Et si ce nombre était 3 ? Tous les chiffres avanceraient. Or le %1\$@ ne peut que reculer : impossible.", Digit(w.digits[0]))
            w.isGap && w.digits.isEmpty() -> when {
                turn.isEmpty() -> Say("Et si ce nombre était %1\$@ ? Il faudrait en faire avancer %2\$@ depuis %3\$@. Or aucun chiffre ne le peut.", number, room, Zones(go))
                go.isEmpty() -> Say("Et si ce nombre était %1\$@ ? Il faudrait en faire reculer %2\$@ depuis %3\$@. Or aucun chiffre ne le peut.", number, room, Zones(turn))
                else -> Say("Et si ce nombre était %1\$@ ? Il faudrait %2\$@ chiffres pour avancer depuis %3\$@ ou reculer depuis %4\$@. Or aucun chiffre ne le peut.", number, room, Zones(go), Zones(turn))
            }
            w.isGap -> when {
                turn.isEmpty() -> Say("Et si ce nombre était %1\$@ ? Il faudrait en faire avancer %2\$@ depuis %3\$@. Or, parmi les chiffres, seuls ceux-ci le peuvent encore : %4\$@. Il en manque.", number, room, Zones(go), digits)
                go.isEmpty() -> Say("Et si ce nombre était %1\$@ ? Il faudrait en faire reculer %2\$@ depuis %3\$@. Or, parmi les chiffres, seuls ceux-ci le peuvent encore : %4\$@. Il en manque.", number, room, Zones(turn), digits)
                else -> Say("Et si ce nombre était %1\$@ ? Il faudrait %2\$@ chiffres pour avancer depuis %3\$@ ou reculer depuis %4\$@. Or, parmi les chiffres, seuls ceux-ci le peuvent encore : %5\$@. Il en manque.", number, room, Zones(go), Zones(turn), digits)
            }
            turn.isEmpty() -> Say("Et si ce nombre était %1\$@ ? Il n'en avancerait que %5\$@ depuis %2\$@. Or ces chiffres n'ont pas d'autre parcours : %3\$@. Cela en fait %4\$@ : un de trop.", number, Zones(go), digits, count, room)
            go.isEmpty() -> Say("Et si ce nombre était %1\$@ ? Il n'en reculerait que %5\$@ depuis %2\$@. Or ces chiffres n'ont pas d'autre parcours : %3\$@. Cela en fait %4\$@ : un de trop.", number, Zones(turn), digits, count, room)
            else -> Say("Et si ce nombre était %1\$@ ? Pour avancer depuis %2\$@ ou reculer depuis %3\$@, il y aurait %6\$@ places. Or ces chiffres n'ont pas d'autre parcours : %4\$@. Cela en fait %5\$@ : un de trop.", number, Zones(go), Zones(turn), digits, count, room)
        }
        return Beat(WHY, say, paint = paint)
    }
    for (n in 0..3) best.base[n]?.let { beats.add(tell(n, it, assumed = false)) }
    val go = lines(best.assumed and 7)
    val turn = lines(best.assumed shr 3)
    val here = Cells(best.cells)
    beats.add(Beat(WHY, when {
        turn.isEmpty() -> Say("Suppose maintenant que le %1\$@ soit ici : %2\$@. Il avance alors forcément depuis %3\$@.", Digit(d), here, Zones(go))
        go.isEmpty() -> Say("Suppose maintenant que le %1\$@ soit ici : %2\$@. Il recule alors forcément depuis %3\$@.", Digit(d), here, Zones(turn))
        go == turn -> Say("Suppose maintenant que le %1\$@ soit ici : %2\$@. Il avance ou recule alors depuis %3\$@.", Digit(d), here, Zones(go))
        else -> Say("Suppose maintenant que le %1\$@ soit ici : %2\$@. Il avance alors depuis %3\$@, ou recule depuis %4\$@.", Digit(d), here, Zones(go), Zones(turn))
    }, paint = Paint(units = (go + turn).distinct().sorted(), cells = best.cells, on = out)))
    for (n in 0..3) best.then[n]?.let { beats.add(tell(n, it, assumed = true)) }
    return CoachStep(Tactic.BRAID_ANALYSIS, eliminations = out, beats = beats, overview = Paint(units = rows, cells = best.cells),
        conclusion = listOf(Say("Aucun des quatre nombres ne convient : la supposition était fausse.")))
}

// --- Égalité d'ensembles ---

/**
 * ÉGALITÉ D'ENSEMBLES. n zones d'un côté, n zones de l'autre. Chaque zone contient chaque chiffre une fois : en comptant une case autant
 * de fois qu'elle est couverte, chaque côté contient n fois chaque chiffre. On efface ce qui est commun. Les cases qui restent d'un
 * côté et celles qui restent de l'autre contiennent donc les mêmes chiffres, autant de fois chacun. ∎
 *
 * Une seule famille est cherchée : deux lignes de deux bandes, deux colonnes de deux bandes verticales, contre les quatre blocs où
 * elles se croisent. Il y en a (3 × 9) × (3 × 9) = 729. L3, L7, C3, C7 donnent l'anneau de Phistomefel. Il reste toujours seize cases de
 * chaque côté : quatre croisements (comptés deux fois, retirés une fois) et douze cases hors des blocs, contre quatre cases par bloc.
 *
 * Pour UN chiffre, l'égalité vaut dans chacun de ses gabarits : elle ne peut rien donner que `digitTemplates` ne donne déjà. C'est aussi
 * le lemme des poissons (`Poissons.kt`), avec les lignes et colonnes au départ et les blocs à l'arrivée, ou l'inverse. Un retrait
 * garde donc son nom de poisson : cette technique ne sort que si on la demande (fiche, exercices). Voir tools/coach/lots/Global.md.
 * Source : http://forum.enjoysudoku.com/list-of-acronyms-t37137.html (nom et idée).
 */
private class Ring(r1: Int, r2: Int, c1: Int, c2: Int) {
    /** Les deux lignes, puis les deux colonnes. */
    val plus: List<Int> = listOf(r1, r2, 9 + c1, 9 + c2)
    val boxes: List<Int> = listOf(r1, r2).flatMap { r -> listOf(c1, c2).map { 18 + r / 3 * 3 + it / 3 } }
    /** Cases des lignes et des colonnes, puis cases des blocs, une fois la partie commune effacée. */
    val ring: CellSet
    val corners: CellSet
    /** L'anneau connu d'abord, puis ceux qui entourent le bloc central, puis les autres. */
    val rank: Int = if (r1 == 2 && r2 == 6 && c1 == 2 && c2 == 6) 0 else if (r1 < 3 && r2 > 5 && c1 < 3 && c2 > 5) 1 else 2

    init {
        val w = balance(plus, boxes)
        ring = CellSet.of((0 until 81).filter { w[it] > 0 })
        corners = CellSet.of((0 until 81).filter { w[it] < 0 })
    }

    companion object {
        /** Combien de fois chaque case est comptée, les zones de `plus` ajoutées et celles de `minus` retirées. */
        fun balance(plus: List<Int>, minus: List<Int>): IntArray {
            val w = IntArray(81)
            for (u in plus) for (x in Sudoku.units[u]) w[x]++
            for (u in minus) for (x in Sudoku.units[u]) w[x]--
            return w
        }

        val all: List<Ring> by lazy {
            buildList {
                for (r1 in 0 until 6) for (r2 in r1 / 3 * 3 + 3 until 9) for (c1 in 0 until 6) for (c2 in c1 / 3 * 3 + 3 until 9) add(Ring(r1, r2, c1, c2))
            }
        }
    }
}

private fun meets(a: CellSet, b: CellSet): Boolean = (a.lo and b.lo) or (a.hi and b.hi) != 0L
private fun common(a: CellSet, b: CellSet): Int = java.lang.Long.bitCount(a.lo and b.lo) + java.lang.Long.bitCount(a.hi and b.hi)

/**
 * Égalité d'ensembles. Ne sort que sur demande. Un chiffre dont le nombre est connu d'un côté : il y est posé k fois et n'y a
 * plus d'autre place. L'autre côté en a k aussi. S'il les a déjà, ses autres places sont fausses.
 * Démontré mais non codé : s'il lui en manque autant qu'il a de places, elles sont toutes vraies (sorti 2 fois en 780 essais).
 */
internal fun CoachBoard.setEquivalence(): CoachStep? {
    val placed = Array(10) { d -> CellSet.of((0 until 81).filter { d > 0 && values[it] == d }) }
    var best: Ring? = null
    var digit = 0
    var fromRing = false
    // Le coût : rang de l'anneau, puis nombre de fois où le chiffre est posé, puis le plus de retraits.
    var count = 0
    var gain = 0
    for (r in Ring.all) for (d in 1..9) {
        if (places[d].isEmpty) continue
        for (turn in 0..1) {
            val side = if (turn == 0) r.ring else r.corners
            val other = if (turn == 0) r.corners else r.ring
            if (meets(places[d], side) || !meets(places[d], other)) continue
            val k = common(placed[d], side)
            if (common(placed[d], other) != k) continue
            val left = common(places[d], other)
            if (best != null && (r.rank > best.rank || (r.rank == best.rank && (k > count || (k == count && left <= gain))))) continue
            best = r
            digit = d
            fromRing = turn == 0
            count = k
            gain = left
        }
    }
    return best?.let { equivalenceStep(it, digit, fromRing, count, placed[digit]) }
}

private fun CoachBoard.equivalenceStep(r: Ring, d: Int, fromRing: Boolean, count: Int, placed: CellSet): CoachStep {
    fun cells(p: List<Int>, m: List<Int>, keep: (Int) -> Boolean): List<Int> { val w = Ring.balance(p, m); return (0 until 81).filter { keep(w[it]) } }
    val beats = ArrayList<Beat>()
    // Une zone par temps : quatre qu'on ajoute, quatre qu'on retire.
    for (i in 0 until 4) {
        val now = r.plus.take(i + 1)
        val twice = Cells(cells(now, emptyList()) { it > 1 })
        beats.add(Beat(LOOK, when (i) {
            0 -> Say("On va compter des zones entières. Commence par %1\$@ : chaque chiffre y est une fois.", Zone(r.plus[0]))
            1 -> Say("Ajoute %1\$@. En tout, chaque chiffre est compté deux fois.", Zone(r.plus[1]))
            2 -> Say("Ajoute %1\$@ : trois fois chaque chiffre. Les croisements sont dans deux zones, ils comptent double : %2\$@.", Zone(r.plus[2]), twice)
            else -> Say("Ajoute %1\$@ : quatre fois chaque chiffre. Les croisements qui comptent double sont maintenant : %2\$@.", Zone(r.plus[3]), twice)
        }, paint = Paint(units = now, cells = cells(now, emptyList()) { it > 0 })))
    }
    for (i in 0 until 4) {
        val box = r.boxes[i]
        val gone = r.boxes.take(i + 1)
        val blue = cells(r.plus, gone) { it < 0 }
        val new = Cells(blue.filter { it in CellSet.units[box] })
        val cross = Cell((CellSet.units[box] and r.ring).first)
        val paint = Paint(cells = cells(r.plus, gone) { it > 0 }, otherCells = blue, otherUnits = listOf(box))
        if (i == 0) {
            beats.add(Beat(LOOK, Say("Retire maintenant %1\$@. Ses cases déjà comptées s'annulent, sauf %2\$@, qui comptait double.", Zone(box), cross), paint = paint.copy(otherCells = emptyList())))
            beats.add(Beat(LOOK, Say("Ses autres cases sont retirées sans avoir été comptées. Note-les en bleu : %1\$@.", new), paint = paint))
        } else {
            beats.add(Beat(LOOK, Say("Retire de même %1\$@. Il reste %2\$@, et ces cases passent en bleu : %3\$@.", Zone(box), cross, new), paint = paint))
        }
    }
    val whole = Paint(cells = r.ring.cells, otherCells = r.corners.cells)
    beats.add(Beat(WHY, Say("Quatre zones ajoutées, quatre zones retirées : le total est de zéro pour chaque chiffre. Les 16 cases qui restent et les 16 cases en bleu contiennent donc les mêmes chiffres, autant de fois chacun."), paint = whole))
    if (r.rank == 0) beats.add(Beat(LOOK, Say("C'est l'anneau de Phistomefel : le tour du bloc central d'un côté, les quatre coins de la grille de l'autre."), paint = whole))

    val side = if (fromRing) r.ring else r.corners
    val other = if (fromRing) r.corners else r.ring
    val here = (placed and side).cells
    val there = (placed and other).cells
    fun groups(a: List<Int>, b: List<Int>) = if (fromRing) Paint(cells = a, otherCells = b) else Paint(cells = b, otherCells = a)
    beats.add(if (count == 0) {
        Beat(LOOK, if (fromRing) Say("Cherche le %1\$@ dans les 16 premières cases : il n'y est pas posé, et il n'y est plus possible. Il y est donc zéro fois.", Digit(d)) else Say("Cherche le %1\$@ dans les 16 cases en bleu : il n'y est pas posé, et il n'y est plus possible. Il y est donc zéro fois.", Digit(d)), paint = groups(side.cells, emptyList()))
    } else {
        Beat(LOOK, if (fromRing) Say("Cherche le %1\$@ dans les 16 premières cases : il est posé en %2\$@, et il n'est plus possible ailleurs. Nombre de %1\$@ : %3\$@.", Digit(d), Cells(here), Count(count)) else Say("Cherche le %1\$@ dans les 16 cases en bleu : il est posé en %2\$@, et il n'est plus possible ailleurs. Nombre de %1\$@ : %3\$@.", Digit(d), Cells(here), Count(count)),
            paint = groups(here, emptyList()))
    })
    val targets = places[d] and other
    val left = targets.cells
    beats.add(Beat(WHY, if (there.isEmpty()) Say("L'autre groupe n'en a donc aucun non plus : le %1\$@ est impossible en %2\$@.", Digit(d), Cells(left)) else Say("L'autre groupe en a autant, et ils y sont déjà : %1\$@. Le %2\$@ est donc impossible en %3\$@.", Cells(there), Digit(d), Cells(left)),
        paint = groups(here, there + left).copy(excluded = refs(targets, d))))
    return CoachStep(Tactic.SET_EQUIVALENCE, eliminations = refs(targets, d), beats = beats, overview = whole)
}

// --- Exclusion par trois ---

/** Au-delà de ce nombre de raisons, l'explication ne se suit plus. */
private const val MOST_REASONS = 6

/** Groupe de N cases à N + 1 ou N + 2 chiffres, et pour chacun de ses chiffres les cases qui voient toutes ses places. */
private class Pack(board: CoachBoard, set: LockedSet) {
    val cells: CellSet = set.cells
    val size = set.size
    val digits: IntArray = Sudoku.digits(set.mask)
    val seen: Array<CellSet> = Array(10) { CellSet.EMPTY }

    init { for (d in digits) seen[d] = ((board.places[d] and cells).seenByAll and board.empty) - cells }

    fun loses(d: Int, c: Int): Boolean = c in seen[d]
    /** Aucune de ces cases n'est dans le groupe. */
    fun avoids(p: Int, q: Int, r: Int): Boolean = p !in cells && q !in cells && r !in cells
}

/** Groupes de 1 à `upTo` cases d'une zone, avec deux chiffres de plus que de cases. */
private fun CoachBoard.wideSets(upTo: Int): List<LockedSet> {
    val out = ArrayList<LockedSet>()
    val known = HashSet<CellSet>()
    for (n in 1..upTo) for (u in 0 until 27) {
        val free = (empty and CellSet.units[u]).cells.filter { popcount(cand[it]) <= n + 2 }
        for (combo in combinations(free, n)) {
            val mask = union(combo)
            if (popcount(mask) != n + 2) continue
            val cells = CellSet.of(combo)
            if (known.add(cells)) out.add(LockedSet(cells, mask))
        }
    }
    return out
}

/** Pourquoi un essai échoue : les chiffres essayés en q et en r (0 : la case n'est pas en cause), et le groupe vidé (`null` : deux cases se voient). */
private class Refusal(val b: Int, val c: Int, val pack: Pack?)

private class Trio(val why: List<Refusal>, val p: Int, val a: Int, val q: Int, val r: Int)

/** Les trois lignes (ou colonnes) voisines qui contiennent la case. */
private fun bandOf(c: Int, columns: Boolean): CellSet {
    val first = if (columns) 9 + Sudoku.col(c) / 3 * 3 else Sudoku.row(c) / 3 * 3
    return CellSet.units[first] or CellSet.units[first + 1] or CellSet.units[first + 2]
}

/**
 * Exclusion par trois. Trois cases d'une même bande (de lignes ou de colonnes). On met a dans la première et on essaie tous les
 * couples de chiffres des deux autres. Un essai est impossible si deux cases qui se voient ont le même chiffre ; si un groupe de
 * N cases d'une zone, à N + 1 chiffres, en perd deux ; ou si un tel groupe à N + 2 chiffres en perd trois. Un groupe ne contient
 * aucune des trois cases, et perd un chiffre quand la case qui l'a pris voit toutes ses places dans le groupe : il lui reste
 * N − 1 chiffres pour N cases. Si tous les couples sont impossibles, a est faux.
 * Preuve : la solution donne un chiffre à chacune des trois cases, et ce trio-là n'est pas impossible. ∎
 *
 * On ne liste pas les couples un par un : un chiffre que a interdit déjà tout seul se barre une fois pour toutes. Une raison par
 * chiffre barré, puis une par couple restant. Au-delà de `MOST_REASONS` raisons, on renonce.
 * Si deux cases suffisent, c'est `alignedPairExclusion`.
 * Sources : http://sudopedia.enjoysudoku.com/Aligned_Triple_Exclusion.html, http://sudopedia.enjoysudoku.com/Subset_Exclusion.html
 */
internal fun CoachBoard.alignedTriple(): CoachStep? {
    // Rangés par taille : ceux de 1 à 4 cases sont en tête.
    val narrow = almostLockedSets.takeWhile { it.size <= 4 }.map { Pack(this, it) }
    val wide = wideSets(upTo = 3).map { Pack(this, it) }
    val free = empty.cells
    // Filtre rapide ; les raisons exactes, sans aucune des trois cases dans un groupe, viennent de `tripleReasons`.
    // `out[p * 9 + a − 1][q]` : les chiffres de q que a en p interdit à lui seul.
    val out = arrayOfNulls<IntArray>(729)
    for (p in free) for (a in Sudoku.digits(cand[p])) {
        val row = IntArray(81)
        for (q in Sudoku.peers[p]) if (values[q] == 0) row[q] = Sudoku.bit(a) and cand[q]
        out[p * 9 + a - 1] = row
    }
    for (s in narrow) for (a in s.digits) (s.seen[a] and places[a]).forEachCell { p ->
        val row = out[p * 9 + a - 1]!!
        for (b in s.digits) if (b != a) (s.seen[b] and places[b]).forEachCell { q -> if (q != p) row[q] = row[q] or Sudoku.bit(b) }
    }
    var best: Trio? = null
    var limit = MOST_REASONS + 1
    val threes = arrayOfNulls<Pack>(wide.size)
    for (p in free) {
        val zones = Array(2) { ((empty and bandOf(p, columns = it == 1)) - CellSet.single(p)).cells.toIntArray() }
        for (a in Sudoku.digits(cand[p])) {
            val gone = out[p * 9 + a - 1]!!
            // Une seconde case suffit : c'est une exclusion par paire.
            if (zones.any { zone -> zone.any { cand[it] and gone[it].inv() == 0 } }) continue
            var near = 0
            for (w in wide) if (w.loses(a, p)) threes[near++] = w
            for (zone in zones) for (i in zone.indices) {
                val q = zone[i]
                if (popcount(cand[q]) >= limit) continue
                val left = Sudoku.digits(cand[q] and gone[q].inv())
                for (j in i + 1 until zone.size) {
                    val r = zone[j]
                    val other = cand[r] and gone[r].inv()
                    if (popcount(cand[q] and gone[q]) + popcount(cand[r] and gone[r]) + left.size * popcount(other) >= limit) continue
                    val dead = left.all { b ->
                        var m = other and out[q * 9 + b - 1]!![r].inv()
                        while (m != 0) {
                            val c = lowestDigit(m)
                            m = m and (m - 1)
                            if (a == b || a == c || b == c) return@all false
                            var n = 0
                            while (n < near) { val w = threes[n]!!; if (w.loses(b, q) && w.loses(c, r) && q !in w.cells && r !in w.cells) break; n++ }
                            if (n == near) return@all false
                        }
                        true
                    }
                    if (!dead) continue
                    val why = tripleReasons(p, a, q, r, narrow, wide) ?: continue
                    if (best != null && why.size >= limit) continue
                    best = Trio(why, p, a, q, r)
                    limit = why.size
                }
            }
        }
    }
    return best?.let { tripleStep(it) }
}

private fun CoachBoard.tripleReasons(p: Int, a: Int, q: Int, r: Int, narrow: List<Pack>, wide: List<Pack>): List<Refusal>? {
    /** « d en x, e en y » est-il impossible à lui seul ? `b`, `c` : ce que la raison cite. */
    fun pair(x: Int, d: Int, y: Int, e: Int, b: Int, c: Int): Refusal? {
        if (d == e) return if (Sudoku.sees(x, y)) Refusal(b, c, null) else null
        return narrow.firstOrNull { it.loses(d, x) && it.loses(e, y) && it.avoids(p, q, r) }?.let { Refusal(b, c, it) }
    }
    val out = ArrayList<Refusal>()
    var bs = 0
    var cs = 0
    for (b in Sudoku.digits(cand[q])) { val w = pair(p, a, q, b, b, 0); if (w != null) out.add(w) else bs = bs or Sudoku.bit(b) }
    for (c in Sudoku.digits(cand[r])) { val w = pair(p, a, r, c, 0, c); if (w != null) out.add(w) else cs = cs or Sudoku.bit(c) }
    for (b in Sudoku.digits(bs)) for (c in Sudoku.digits(cs)) {
        val two = pair(q, b, r, c, b, c)
        if (two != null) { out.add(two); continue }
        if (a == b || a == c || b == c) return null
        val w = wide.firstOrNull { it.loses(a, p) && it.loses(b, q) && it.loses(c, r) && it.avoids(p, q, r) } ?: return null
        out.add(Refusal(b, c, w))
    }
    return if (out.size <= MOST_REASONS) out else null
}

private fun CoachBoard.tripleStep(t: Trio): CoachStep {
    val p = t.p
    val a = t.a
    val q = t.q
    val r = t.r
    val trio = listOf(p, q, r)
    val tried = CandidateRef(p, a)
    val on = listOf(tried)
    val shape = Paint(cells = trio, on = on, off = refs(listOf(q, r), cand[q] or cand[r]))
    val beats = arrayListOf(Beat(LOOK, if (trio.all { Sudoku.row(it) / 3 == Sudoku.row(p) / 3 }) Say("Prends trois cases dans trois lignes voisines : %1\$@. Mets le %2\$@ en %3\$@ pour voir, puis essaie les candidats des deux autres.", Cells(trio), Digit(a), Cell(p))
        else Say("Prends trois cases dans trois colonnes voisines : %1\$@. Mets le %2\$@ en %3\$@ pour voir, puis essaie les candidats des deux autres.", Cells(trio), Digit(a), Cell(p)), paint = shape))
    // D'abord ce que le chiffre essayé interdit à lui seul.
    val barred = ArrayList<CandidateRef>()
    for (w in t.why) {
        if (w.b != 0 && w.c != 0) continue
        val o = if (w.b == 0) r else q
        val b = if (w.b == 0) w.c else w.b
        val other = CandidateRef(o, b)
        barred.add(other)
        if (w.pack == null) {
            beats.add(Beat(WHY, Say("Le %1\$@ aussi en %2\$@ ? Impossible : les deux cases se voient.", Digit(b), Cell(o)), paint = Paint(cells = listOf(p, o), on = on, excluded = listOf(other))))
            continue
        }
        val group = w.pack.cells.cells
        beats.add(Beat(WHY, if (group.size == 1) Say("Avec le %1\$@ en %2\$@, la case %3\$@ voit les deux chiffres essayés et perd ses deux candidats : impossible.", Digit(b), Cell(o), Cell(group[0]))
            else Say("Avec le %1\$@ en %2\$@, les %3\$@ cases %4\$@ perdent les deux chiffres essayés. Il ne leur reste pas assez de chiffres (%5\$@ pour %3\$@ cases) : impossible.", Digit(b), Cell(o), Count(group.size), Cells(group), Count(group.size - 1)),
            paint = Paint(cells = listOf(p, o), otherCells = group, on = on + other, excluded = refs(group, Sudoku.bit(a) or Sudoku.bit(b)))))
    }
    val pairs = t.why.filter { it.b != 0 && it.c != 0 }
    if (barred.isNotEmpty()) {
        val bs = pairs.map { it.b }.distinct()
        val cs = pairs.map { it.c }.distinct()
        val left = refs(listOf(q), bs.fold(0) { acc, d -> acc or Sudoku.bit(d) }) + refs(listOf(r), cs.fold(0) { acc, d -> acc or Sudoku.bit(d) })
        beats.add(Beat(LOOK, Say("Avec le %1\$@ en %2\$@, il ne reste donc que %3\$@ en %4\$@, et %5\$@ en %6\$@.", Digit(a), Cell(p), Digits(bs), Cell(q), Digits(cs), Cell(r)),
            paint = Paint(cells = trio, on = on, off = left, excluded = barred)))
    }
    // Puis les couples qui restent.
    for (w in pairs) {
        val b = w.b
        val c = w.c
        val two = listOf(CandidateRef(q, b), CandidateRef(r, c))
        if (w.pack == null) {
            beats.add(Beat(WHY, Say("Le %1\$@ en %2\$@ et en %3\$@ ? Impossible : ces deux cases se voient.", Digit(b), Cell(q), Cell(r)), paint = Paint(cells = listOf(q, r), on = on, excluded = two)))
            continue
        }
        val group = w.pack.cells.cells
        val n = group.size
        val all = w.pack.digits.size == n + 2
        val lost = Sudoku.bit(b) or Sudoku.bit(c) or if (all) Sudoku.bit(a) else 0
        val say = when {
            all && n == 1 -> Say("Mets le %1\$@ en %2\$@ et le %3\$@ en %4\$@. Avec le %5\$@ de départ, la case %6\$@ perd ses trois candidats : impossible.", Digit(b), Cell(q), Digit(c), Cell(r), Digit(a), Cell(group[0]))
            all -> Say("Mets le %1\$@ en %2\$@ et le %3\$@ en %4\$@. Avec le %5\$@ de départ, les %6\$@ cases %7\$@ perdent trois chiffres. Il ne leur en reste pas assez (%8\$@ pour %6\$@ cases) : impossible.", Digit(b), Cell(q), Digit(c), Cell(r), Digit(a), Count(n), Cells(group), Count(n - 1))
            n == 1 -> Say("Mets le %1\$@ en %2\$@ et le %3\$@ en %4\$@. La case %5\$@ perd ses deux candidats : impossible.", Digit(b), Cell(q), Digit(c), Cell(r), Cell(group[0]))
            else -> Say("Mets le %1\$@ en %2\$@ et le %3\$@ en %4\$@. Les %5\$@ cases %6\$@ perdent ces deux chiffres. Il ne leur en reste pas assez (%7\$@ pour %5\$@ cases) : impossible.", Digit(b), Cell(q), Digit(c), Cell(r), Count(n), Cells(group), Count(n - 1))
        }
        beats.add(Beat(WHY, say, paint = Paint(cells = if (all) trio else listOf(q, r), otherCells = group, on = on + two, excluded = refs(group, lost))))
    }
    val used = t.why.fold(CellSet.EMPTY) { acc, w -> if (w.pack == null) acc else acc or w.pack.cells }
    return CoachStep(Tactic.ALIGNED_TRIPLE, eliminations = on, beats = beats, overview = shape.copy(otherCells = used.cells),
        conclusion = listOf(Say("Aucun essai ne marche : le %1\$@ ne peut donc pas être en %2\$@.", Digit(a), Cell(p))))
}

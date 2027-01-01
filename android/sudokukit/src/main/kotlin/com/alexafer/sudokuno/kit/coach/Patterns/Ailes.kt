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
 * Lot Ailes : paire et triplet presque verrouillés, paires à distance dans une bande, et noms des ailes M, S, H, L et ALS-W.
 * Traduction de Coach/Patterns/Ailes.swift.
 *
 * Les ailes nommées n'ont pas de recherche à elles : ce sont des chaînes de trois liens forts que `chain` trouve déjà.
 * Ce fichier dit comment les reconnaître (`wing`) et comment les présenter (`wingIntro`).
 */

// --- Paire et triplet presque verrouillés ---

/**
 * Une ligne ou colonne et un bloc qui se croisent. n = 2 ou 3 chiffres T, encore à placer dans les deux zones.
 * - A : n - 1 cases d'une des deux zones (`near`), hors du croisement, dont les candidats sont exactement T ;
 * - Q : dans l'autre zone (`far`), hors du croisement, les places des chiffres de T tiennent dans n - 1 cases.
 *
 * Preuve. Dans `near`, chaque chiffre de T est pris une fois. A en prend n - 1 : le croisement en a donc au plus un.
 * Dans `far`, les n chiffres de T sont dans Q ou dans le croisement. Q n'a que n - 1 cases : le croisement en a au moins
 * un. Il en a donc exactement un, et ce n'est pas un chiffre de A. D'où :
 * - les chiffres de T sont tous pris par A et le croisement : les autres cases de `near` les perdent ;
 * - les n - 1 autres sont dans Q, qui est donc rempli : Q perd tout chiffre hors de T.
 * Les deux rôles s'échangent sans rien changer à la preuve.
 *
 * Sources : http://sudopedia.enjoysudoku.com/Almost_Locked_Candidates.html, http://forum.enjoysudoku.com/almost-locked-pair-and-almost-locked-triple-t39348.html
 * et https://www.sudokuwiki.org/Almost_Locked_Pair (types 1 et 2 : la case est dans la ligne, ou dans le bloc).
 */
internal fun CoachBoard.almostLocked(n: Int): CoachStep? {
    for (b in 18 until 27) for (line in 0 until 18) {
        val cross = CellSet.units[b] and CellSet.units[line]
        if (cross.isEmpty) continue
        for (swap in 0..1) {
            val near = if (swap == 0) line else b
            val far = if (swap == 0) b else line
            val beside = (empty and CellSet.units[near]) - cross
            val rest = (empty and CellSet.units[far]) - cross
            for (a in combinations(beside.cells.filter { popcount(cand[it]) <= n }, n - 1)) {
                val mask = union(a)
                if (popcount(mask) != n) continue
                val digits = digitList(mask)
                // Un chiffre déjà posé dans l'autre zone n'y a plus aucune place : le compte serait faux.
                if (digits.any { inUnit(far, it).isEmpty }) continue
                val spots = digits.fold(CellSet.EMPTY) { acc, d -> acc or places[d] }
                val q = spots and rest
                val middle = spots and cross
                if (q.count != n - 1 || middle.isEmpty) continue
                val lost = refs((beside - CellSet.of(a)).cells, mask)
                val extra = refs(q.cells, mask.inv())
                if (lost.isEmpty() && extra.isEmpty()) continue
                return almostLockedStep(n, digits, near, far, a, q.cells, middle.cells, lost, extra)
            }
        }
    }
    return null
}

private fun CoachBoard.almostLockedStep(
    n: Int, digits: List<Int>, near: Int, far: Int, a: List<Int>, q: List<Int>, middle: List<Int>,
    lost: List<CandidateRef>, extra: List<CandidateRef>,
): CoachStep {
    val mask = digits.fold(0) { acc, d -> acc or Sudoku.bit(d) }
    val pair = n == 2
    val inA = refs(a, mask)
    val inQ = refs(q, mask)
    val inMiddle = refs(middle, mask)
    val beats = arrayListOf(
        Beat(LOOK, if (pair) Say("Dans %1\$@, la case %2\$@ n'a que deux candidats : %3\$@.", Zone(near), Cell(a[0]), Digits(digits))
            else Say("Dans %1\$@, les deux cases %2\$@ n'ont à elles deux que trois chiffres : %3\$@.", Zone(near), Cells(a), Digits(digits)),
            paint = Paint(units = listOf(near), cells = a, on = inA)),
        Beat(LOOK, Say("Cherche le croisement de deux zones, %1\$@ et %2\$@. Dans ce croisement, ces chiffres sont possibles ici : %3\$@.", Zone(near), Zone(far), Cells(middle)),
            paint = Paint(units = listOf(near), cells = a + middle, on = inA + inMiddle, otherUnits = listOf(far))),
        Beat(LOOK, if (pair) Say("Dans %1\$@, en dehors du croisement, ces deux chiffres n'ont qu'une seule case, en bleu : %2\$@.", Zone(far), Cell(q[0]))
            else Say("Dans %1\$@, en dehors du croisement, ces trois chiffres n'ont que deux cases, en bleu : %2\$@.", Zone(far), Cells(q)),
            paint = Paint(units = listOf(far), cells = middle, otherCells = q, on = inMiddle, off = inQ)),
        Beat(WHY, if (pair) Say("%1\$@ prend l'un de ces deux chiffres. Dans %2\$@, il n'en reste qu'un. Le croisement, %3\$@, en a donc au plus un.", Cell(a[0]), Zone(near), Cells(middle))
            else Say("Les deux cases %1\$@ prennent deux de ces trois chiffres. Dans %2\$@, il n'en reste qu'un. Le croisement, %3\$@, en a donc au plus un.", Cells(a), Zone(near), Cells(middle)),
            paint = Paint(units = listOf(near), cells = a + middle, on = inA + inMiddle)),
        Beat(WHY, if (pair) Say("Dans %1\$@, il faut aussi placer ces deux chiffres. %2\$@ n'en prend qu'un au plus. Le croisement, %3\$@, en a donc au moins un.", Zone(far), Cell(q[0]), Cells(middle))
            else Say("Dans %1\$@, il faut aussi placer ces trois chiffres. Les deux cases %2\$@ en prennent deux au plus. Le croisement, %3\$@, en a donc au moins un.", Zone(far), Cells(q), Cells(middle)),
            paint = Paint(units = listOf(far), cells = middle, otherCells = q, on = inMiddle, off = inQ)),
    )
    // Au plus un et au moins un : exactement un. Chaque zone en tire sa propre conclusion.
    val one = Say("Au plus un et au moins un : le croisement, %1\$@, a exactement un de ces chiffres.", Cells(middle))
    if (lost.isNotEmpty()) {
        beats.add(Beat(WHY, one, Say("Le croisement et %1\$@ prennent donc tous ces chiffres dans %2\$@. Les autres cases de cette zone les perdent.", Cells(a), Zone(near)),
            paint = Paint(units = listOf(near), cells = a + middle, on = inA + inMiddle, excluded = lost)))
    }
    if (extra.isNotEmpty()) {
        val full = if (pair) Say("L'autre chiffre est donc en %1\$@. Cette case perd tous ses autres candidats.", Cell(q[0]))
        else Say("Les deux autres chiffres sont donc en %1\$@. Ces deux cases sont prises : elles perdent tous leurs autres candidats.", Cells(q))
        beats.add(Beat(WHY, if (lost.isEmpty()) listOf(one, full) else listOf(full),
            Paint(units = listOf(far), cells = middle, otherCells = q, on = inMiddle, off = inQ, excluded = extra)))
    }
    return CoachStep(if (pair) Tactic.ALMOST_LOCKED_PAIR else Tactic.ALMOST_LOCKED_TRIPLE, eliminations = lost + extra, beats = beats,
        overview = Paint(units = listOf(near), cells = a + middle, otherCells = q, on = inA + inMiddle, off = inQ, otherUnits = listOf(far)))
}

// --- Paires à distance dans une bande ---

/**
 * Deux cases x et y à deux candidats, les mêmes, a et b, qui ne se voient pas ; un bloc B sans aucune des deux. L'alignement
 * de x (ligne ou colonne) traverse B, celui de y aussi. Le pont : dans B, a n'a de place que sur ces deux alignements.
 * - Bande (`crossed` = false) : les deux alignements sont parallèles, donc x, y et B sont trois blocs alignés. Le pont se lit
 *   sur les trois cases de B qui ne sont sur aucun des deux : a n'y est ni posé ni possible.
 * - Croix (`crossed` = true) : l'un est une ligne, l'autre une colonne. Avec deux ponts, c'est l'« Empty Rectangle Intersection
 *   Pair » de Sudoku Studio ; avec un seul, le W-Wing relié par un rectangle vide.
 *
 * Preuve, un pont. a va dans B sur l'alignement de x ou sur celui de y : cette case-là perd a et vaut b. Au moins une des deux
 * vaut donc b, et une case qui voit x et y n'est pas b.
 * Preuve, deux ponts. Si x et y valaient toutes les deux a, a n'aurait plus de place dans B ; même chose pour b. Donc l'une
 * vaut a et l'autre b. Si x = a et y = b, alors dans B le a est sur l'alignement de y seul et le b sur celui de x seul :
 * chacun des deux alignements a ses deux chiffres dans B et en x ou y. L'autre cas est symétrique. Toutes les autres
 * cases des deux alignements, y compris leur croisement s'il existe, perdent a et b.
 *
 * C'est un W-Wing dont le lien fort est un bloc à deux groupes. Source : https://www.sudokuwiki.org/Chute_Remote_Pairs
 */
internal fun CoachBoard.bridgedPair(crossed: Boolean, tactic: Tactic, single: Boolean = true): CoachStep? {
    for (i in bivalue.indices) for (j in i + 1 until bivalue.size) {
        val x = bivalue[i]
        val y = bivalue[j]
        if (cand[x] != cand[y] || Sudoku.sees(x, y)) continue
        val ds = digitList(cand[x])
        for (b in 18 until 27) {
            val block = CellSet.units[b]
            if (x in block || y in block) continue
            val r = lineThrough(x, block)
            val s = lineThrough(y, block)
            if (r < 0 || s < 0 || ((r < 9) != (s < 9)) != crossed) continue
            val rowX = CellSet.units[r]
            val rowY = CellSet.units[s]
            val bridges = ds.filter { d ->
                val spots = inUnit(b, d)
                spots.isSubsetOf(rowX or rowY) && !((spots and rowX) - rowY).isEmpty && !((spots and rowY) - rowX).isEmpty
            }
            if (bridges.isEmpty()) continue
            val both = CellSet.peers[x] and CellSet.peers[y]
            if (bridges.size == 2) {
                val away = ((rowX or rowY) - block) or both or (rowX and rowY)
                val elim = refs(((empty and away) - CellSet.of(listOf(x, y))).cells, cand[x])
                if (elim.isNotEmpty()) return doubleBridge(tactic, x, y, b, r, s, ds, elim)
            }
            if (!single) continue
            for (d in bridges) {
                val z = if (d == ds[0]) ds[1] else ds[0]
                val elim = places[z] and both
                if (!elim.isEmpty) return singleBridge(tactic, x, y, b, r, s, d, z, refs(elim, z))
            }
        }
    }
    return null
}

/** La ligne de cette case si elle traverse ce bloc, sinon sa colonne, sinon -1. */
private fun lineThrough(c: Int, block: CellSet): Int {
    val row = Sudoku.row(c)
    val col = 9 + Sudoku.col(c)
    return if (!(CellSet.units[row] and block).isEmpty) row else if (!(CellSet.units[col] and block).isEmpty) col else -1
}

/** Les deux cases jumelles, puis les cases du bloc qui font le pont. */
private fun CoachBoard.bridgeLook(x: Int, y: Int, b: Int, r: Int, s: Int, ds: List<Int>, bridges: List<Int>): List<Beat> {
    val twins = listOf(x, y)
    val on = refs(twins, cand[x])
    val away = (CellSet.units[b] - CellSet.units[r] - CellSet.units[s]).cells
    val block = if ((r < 9) == (s < 9)) Say("Elles sont dans deux blocs alignés. Le troisième est %1\$@. Trois de ses cases ne sont ni dans %2\$@, ni dans %3\$@ : %4\$@.", Zone(b), Zone(r), Zone(s), Cells(away))
    else Say("Regarde %1\$@. Deux zones s'y croisent : %2\$@, où se trouve %3\$@, et %4\$@, où se trouve %5\$@. Quatre cases du bloc sont en dehors de cette croix : %6\$@.", Zone(b), Zone(r), Cell(x), Zone(s), Cell(y), Cells(away))
    val none = if (bridges.size == 2) Say("Aucun de ces deux chiffres n'y est posé ni possible.") else Say("Le %1\$@ n'y est ni posé ni possible.", Digit(bridges[0]))
    return listOf(
        Beat(LOOK, Say("Les cases %1\$@ et %2\$@ ont les deux mêmes candidats : %3\$@.", Cell(x), Cell(y), Digits(ds)), paint = Paint(cells = twins, on = on)),
        Beat(LOOK, block, none, paint = Paint(units = listOf(b), cells = twins, otherCells = away, on = on, otherUnits = listOf(r, s))),
    )
}

private fun CoachBoard.singleBridge(tactic: Tactic, x: Int, y: Int, b: Int, r: Int, s: Int, d: Int, z: Int, elim: List<CandidateRef>): CoachStep {
    val spots = inUnit(b, d)
    /** Le chiffre du pont est sur l'alignement de cette case : elle le perd. */
    fun side(c: Int, line: Int): Beat {
        val here = spots and CellSet.units[line]
        return Beat(WHY,
            if (here.count == 1) Say("Si le %1\$@ est en %2\$@, alors %3\$@ le perd et prend le %4\$@.", Digit(d), Cell(here.first), Cell(c), Digit(z))
            else Say("Si le %1\$@ est dans l'une de ces cases, %2\$@, alors %3\$@ le perd et prend le %4\$@.", Digit(d), Cells(here.cells), Cell(c), Digit(z)),
            paint = Paint(units = listOf(b), cells = listOf(c), otherCells = here.cells, on = refs(here, d) + CandidateRef(c, z),
                otherUnits = listOf(line), excluded = listOf(CandidateRef(c, d)), faded = refs(spots - here, d)))
    }
    val pair = listOf(x, y)
    val twins = CellSet.of(pair)
    val off = refs(spots or twins, d)
    return CoachStep(tactic, eliminations = elim, beats = bridgeLook(x, y, b, r, s, digitList(cand[x]), listOf(d)) + listOf(
        Beat(LOOK, Say("Dans %1\$@, le %2\$@ n'a donc que ces places : %3\$@. Chacune voit %4\$@ ou %5\$@.", Zone(b), Digit(d), Cells(spots.cells), Cell(x), Cell(y)),
            paint = Paint(units = listOf(b), cells = pair, otherCells = spots.cells, off = off, otherUnits = listOf(r, s))),
        side(x, r), side(y, s),
    ), overview = Paint(units = listOf(b), cells = pair, otherCells = spots.cells, on = refs(twins, z), off = off, otherUnits = listOf(r, s)),
        conclusion = listOf(Say("Au moins une des deux cases contient donc le %1\$@ : une case qui voit les deux ne peut pas l'avoir.", Digit(z))))
}

private fun CoachBoard.doubleBridge(tactic: Tactic, x: Int, y: Int, b: Int, r: Int, s: Int, ds: List<Int>, elim: List<CandidateRef>): CoachStep {
    val (p, q) = ds
    val pair = listOf(x, y)
    val lineX = CellSet.units[r]
    val lineY = CellSet.units[s]
    val spots = inUnit(b, p) or inUnit(b, q)
    /** Une des deux façons de remplir : x prend `d`, y prend `e`. */
    fun filled(d: Int, e: Int): Beat {
        val dSpots = (inUnit(b, d) and lineY) - lineX
        val eSpots = (inUnit(b, e) and lineX) - lineY
        return Beat(WHY, Say("Si %1\$@ prend le %2\$@, %3\$@ prend le %4\$@. Dans %5\$@, le %2\$@ est alors du côté de %3\$@ : %6\$@. Le %4\$@ est du côté de %1\$@ : %7\$@.", Cell(x), Digit(d), Cell(y), Digit(e), Zone(b), Cells(dSpots.cells), Cells(eSpots.cells)),
            paint = Paint(units = listOf(b), cells = listOf(x) + eSpots.cells, otherCells = listOf(y) + dSpots.cells,
                on = listOf(CandidateRef(x, d), CandidateRef(y, e)) + refs(dSpots, d) + refs(eSpots, e), otherUnits = listOf(r, s)))
    }
    // Deux raisons possibles : être sur un des deux alignements, ou voir les deux cases jumelles sans y être.
    val aside = elim.map { it.cell }.filter { it !in (lineX or lineY) }.distinct()
    val conclusion = ArrayList<Say>()
    if (elim.any { it.cell !in aside }) {
        conclusion.add(Say("Dans les deux cas, %1\$@ ont leurs deux chiffres dans ces cases. Leurs autres cases ne peuvent avoir ni le %2\$@ ni le %3\$@.", Zones(listOf(r, s).sorted()), Digit(p), Digit(q)))
    }
    if (aside.isNotEmpty()) {
        conclusion.add(Say("%1\$@ et %2\$@ prennent toujours un %3\$@ et un %4\$@ à elles deux. Une case qui les voit toutes les deux ne peut avoir ni l'un ni l'autre : %5\$@.", Cell(x), Cell(y), Digit(p), Digit(q), Cells(aside)))
    }
    return CoachStep(tactic, eliminations = elim, beats = bridgeLook(x, y, b, r, s, ds, ds) + listOf(
        Beat(WHY, Say("Si %1\$@ et %2\$@ prenaient toutes les deux le %3\$@, ce chiffre n'aurait plus aucune place dans %4\$@. C'est impossible, et c'est pareil pour le %5\$@ : ces deux cases ont donc des chiffres différents.", Cell(x), Cell(y), Digit(p), Zone(b), Digit(q)),
            paint = Paint(units = listOf(b), cells = pair, otherCells = inUnit(b, p).cells, on = refs(CellSet.of(pair), p), otherUnits = listOf(r, s), excluded = refs(inUnit(b, p), p))),
        filled(p, q), filled(q, p),
    ), overview = Paint(units = listOf(b), cells = pair, otherCells = spots.cells, on = refs(pair + spots.cells, cand[x]), otherUnits = listOf(r, s)),
        conclusion = conclusion)
}

// --- Noms des ailes ---

/**
 * Le nom d'une chaîne ouverte de trois liens forts et deux liens faibles. Un lien fort est une CASE à deux candidats, ou une
 * ZONE où un chiffre n'a que deux places. Les cinq noms ne se recouvrent pas et couvrent toutes les suites possibles :
 *
 * | Liens forts                | Nom    | Forme |
 * |----------------------------|--------|-------|
 * | case, zone, case           | W-Wing | (a=b) - b=b - (b=a) |
 * | zone, case, zone           | S-Wing | a=a - (a=b) - b=b |
 * | zone, zone, zone           | L-Wing | a=(a-b)=b - b=b ; a=(a-b)=(b-a)=a ; a=(a-b)=(b-c)=c |
 * | case, zone, zone, retour à a en passant par une case | M-Wing | (a=b) - b=(b-a)=a |
 * | case à un bout, zone à l'autre, tout le reste        | H-Wing | (a=b) - b=(b-c)=c ; (a=b) - (b=c) - c=c ou a=a ; (a=b) - b=b - b=b |
 *
 * `null` : pas une aile (autre longueur, départ et arrivée identiques). L'appelant écarte les boucles et les chaînes
 * groupées. Sources et choix des noms : Patterns/Ailes.swift.
 */
internal fun wing(links: List<InferenceLink>): Tactic? {
    if (links.size != 5 || links[0].from == links[4].to) return null
    var sets = 0
    val cell = List(3) { i ->
        when (links[2 * i].reason) {
            is LinkReason.LockedSet -> { sets++; true }
            is LinkReason.Cell -> true
            else -> false
        }
    }
    val (first, middle, last) = cell
    val sameEnds = links[0].from.digit == links[4].to.digit
    if (sets > 0) {
        // ALS-W : W-Wing où au moins une des deux cases jumelles est un groupe.
        val digits = sameEnds && links[1].from.digit == links[1].to.digit && links[3].from.digit == links[3].to.digit
        return if (first && !middle && last && digits) Tactic.ALS_W_WING else null
    }
    return when {
        first && middle && last -> null
        first && !middle && last -> Tactic.W_WING
        !first && middle && !last -> Tactic.S_WING
        !first && !middle && !last -> Tactic.L_WING
        else -> {
            // Le lien faible entre les deux zones passe-t-il par une case ?
            val turn = if (first) links[3] else links[1]
            if (!middle && turn.from.digit != turn.to.digit && sameEnds) Tactic.M_WING else Tactic.H_WING
        }
    }
}

/** Un M-Wing ou un H-Wing se lit toujours depuis sa case à deux candidats : au besoin, la chaîne est retournée. */
internal fun fromItsCell(links: List<InferenceLink>, tactic: Tactic): List<InferenceLink> {
    if ((tactic != Tactic.M_WING && tactic != Tactic.H_WING) || links[0].reason is LinkReason.Cell) return links
    return links.reversed().map { InferenceLink(it.to, it.from, it.isStrong, it.reason) }
}

/** La forme de l'aile, puis ses trois appuis, un par image. */
internal fun wingIntro(t: Tactic, links: List<InferenceLink>, whole: Paint): List<Beat> {
    val shape = when (t) {
        Tactic.M_WING -> Say("Un M-Wing a trois appuis : une case à deux candidats, puis deux zones où un chiffre n'a que deux places. Ses deux bouts portent le même chiffre, le %1\$@.", Digit(links[0].from.digit))
        Tactic.S_WING -> Say("Un S-Wing a trois appuis. Au milieu, une case à deux candidats. De chaque côté, une zone où l'un de ces deux chiffres n'a que deux places.")
        Tactic.H_WING -> Say("Un H-Wing a trois appuis. Il part d'une case à deux candidats et finit par une zone où un chiffre n'a que deux places.")
        Tactic.L_WING -> Say("Un L-Wing a trois appuis, tous du même genre : une zone où un chiffre n'a que deux places.")
        else -> Say("Un ALS-W-Wing est un W-Wing où une des deux cases jumelles, ou les deux, est remplacée par un groupe « presque verrouillé » : juste un chiffre de plus que de cases. Une zone fait le pont entre les deux.")
    }
    return listOf(Beat(LOOK, shape, paint = whole)) + links.filter { it.isStrong }.mapIndexed { i, l ->
        val ends = l.from.cells or l.to.cells
        val paint = Paint(cells = ends.cells, on = (l.from.candidates + l.to.candidates).distinct())
        when (val r = l.reason) {
            is LinkReason.Cell -> Beat(LOOK, Say("Appui %1\$@ : la case %2\$@ n'a que deux candidats, %3\$@.", Count(i + 1), Cell(r.cell), Digits(listOf(l.from.digit, l.to.digit).sorted())), paint = paint)
            is LinkReason.Zone -> Beat(LOOK,
                if (ends.count == 2) Say("Appui %1\$@ : dans %2\$@, le %3\$@ n'a que deux places, %4\$@.", Count(i + 1), Zone(r.unit), Digit(l.from.digit), Cells(ends.cells))
                else Say("Appui %1\$@ : dans %2\$@, le %3\$@ n'a que ces places, en deux paquets : %4\$@.", Count(i + 1), Zone(r.unit), Digit(l.from.digit), Cells(ends.cells)),
                paint = paint.copy(units = listOf(r.unit)))
            is LinkReason.LockedSet -> Beat(LOOK, Say("Appui %1\$@ : le groupe %2\$@ n'a que ces chiffres, %3\$@. S'il en perd un, il utilise tous les autres.", Count(i + 1), Cells(r.cells.cells), Digits(r.digits)),
                paint = paint.copy(cells = r.cells.cells))
            else -> Beat(LOOK, shape, paint = whole)
        }
    }
}

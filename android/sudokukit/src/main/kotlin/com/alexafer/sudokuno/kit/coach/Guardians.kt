package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.CandidateRef
import com.alexafer.sudokuno.kit.Sudoku
import com.alexafer.sudokuno.kit.coach.Beat.Role.WHY
import com.alexafer.sudokuno.kit.coach.Say.Arg.Cell
import com.alexafer.sudokuno.kit.coach.Say.Arg.Cells
import com.alexafer.sudokuno.kit.coach.Say.Arg.Count
import com.alexafer.sudokuno.kit.coach.Say.Arg.Digit
import com.alexafer.sudokuno.kit.coach.Say.Arg.Digits
import com.alexafer.sudokuno.kit.coach.Say.Arg.Zone
import com.alexafer.sudokuno.kit.combinations
import com.alexafer.sudokuno.kit.popcount

/**
 * Ce qu'on tire d'un motif impossible quand ses cases ne contiennent que certains chiffres gardés (Guardians.swift, et
 * `guardianResult(_:keep:)` de Patterns/Boucles.swift). Leurs autres candidats sont les « gardiens » : au moins un est vrai
 * (jamais « exactement un »). Partagé par les boucles, BUG, rectangles, matrices, symétries et motifs à trois chiffres.
 */
internal class GuardianResult(
    /** 1 : une seule case gardienne. 2 : exclusion commune. 3 : ensemble nu virtuel. 4 : chiffre enfermé. */
    val type: Int,
    val eliminations: List<CandidateRef>,
    val why: List<Say>,
    val units: List<Int> = emptyList(),
    val otherCells: List<Int> = emptyList(),
)

/** La première conclusion utile, dans l'ordre des types. `cells` : cases vides du motif, `mask` : chiffres gardés. */
internal fun CoachBoard.guardianResult(cells: List<Int>, mask: Int, types: IntRange = 1..4): GuardianResult? {
    val roof = cells.filter { cand[it] and mask.inv() != 0 }
    if (roof.isEmpty()) return null
    return types.firstNotNullOfOrNull { t ->
        when (t) {
            1 -> singleGuardian(roof, mask)
            2 -> commonExclusion(roof, mask)
            3 -> virtualSubset(roof, union(roof) and mask.inv())
            else -> lockedDigit(roof, mask)
        }
    }
}

/** Une seule case porte des gardiens : elle en prend un, donc aucun chiffre du motif. */
private fun CoachBoard.singleGuardian(roof: List<Int>, mask: Int): GuardianResult? {
    if (roof.size != 1) return null
    val elim = refs(roof, mask)
    return if (elim.isEmpty()) null else GuardianResult(1, elim, listOf(onlyWayOut(roof[0], mask)))
}

/** Une seule case gardienne : ce qu'elle prend, hors des chiffres `mask`. */
internal fun CoachBoard.onlyWayOut(c: Int, mask: Int): Say {
    val extra = digitList(cand[c] and mask.inv())
    return if (extra.size == 1) Say("Seule %1\$@ peut éviter cela : elle prend forcément le %2\$@.", Cell(c), Digit(extra[0]))
    else Say("Seule %1\$@ peut éviter cela : elle prend forcément un de ses autres candidats, %2\$@.", Cell(c), Digits(extra))
}

/** Au moins un gardien est vrai : un candidat que chacun d'eux exclut est faux. */
private fun CoachBoard.commonExclusion(roof: List<Int>, mask: Int): GuardianResult? {
    val guards = refs(roof, mask.inv())
    val elim = ArrayList<CandidateRef>()
    empty.forEachCell { c ->
        for (d in Sudoku.digits(cand[c])) {
            if (guards.all { g -> if (g.cell == c) g.digit != d else g.digit == d && Sudoku.sees(g.cell, c) }) elim.add(CandidateRef(c, d))
        }
    }
    if (elim.isEmpty()) return null
    val why = if (guards.all { it.digit == guards[0].digit }) {
        Say("Pour l'éviter, au moins une de ces cases contient le %1\$@ : %2\$@. Une case qui les voit toutes ne peut donc pas l'avoir.", Digit(guards[0].digit), Cells(roof))
    } else {
        Say("Pour l'éviter, au moins un des candidats en plus est vrai. Chacun d'eux, s'il est vrai, exclut les candidats retirés ici : ils sont donc faux.")
    }
    return GuardianResult(2, elim, listOf(why))
}

/**
 * Les cases gardiennes, dans une même zone, comptent pour une case qui n'aurait que les gardiens (`extra`). Avec k autres
 * cases de la zone et k + 1 chiffres en tout, ces chiffres sont tous utilisés là.
 */
private fun CoachBoard.virtualSubset(roof: List<Int>, extra: Int): GuardianResult? {
    if (roof.size < 2) return null
    val set = CellSet.of(roof)
    for (u in set.commonUnits) {
        val free = ((empty and CellSet.units[u]) - set).cells
        for (k in 1..minOf(4, free.size - 1)) for (combo in combinations(free, k)) {
            val all = extra or union(combo)
            if (popcount(all) != k + 1) continue
            val elim = refs(free.filter { it !in combo }, all)
            if (elim.isEmpty()) continue
            return GuardianResult(3, elim, listOf(
                Say("Au moins une des cases %1\$@ prend donc un des candidats en plus : %2\$@. Traite-les comme une seule case qui n'aurait que ceux-là.", Cells(roof), Digits(digitList(extra))),
                Say("Avec %1\$@, cela fait %2\$@ cases pour les %2\$@ chiffres %3\$@ dans %4\$@ : ils y sont tous utilisés, et les autres cases de la zone les perdent.", Cells(combo), Count(k + 1), Digits(digitList(all)), Zone(u)),
            ), units = listOf(u), otherCells = combo)
        }
    }
    return null
}

/**
 * Deux cases gardiennes, seules places d'un chiffre du motif dans leur zone : l'une l'a, l'autre ne peut donc prendre
 * aucun chiffre du motif, sinon il serait complet.
 */
private fun CoachBoard.lockedDigit(roof: List<Int>, mask: Int): GuardianResult? {
    if (roof.size != 2) return null
    val set = CellSet.of(roof)
    for (u in set.commonUnits) for (d in Sudoku.digits(mask)) {
        if (inUnit(u, d) != set) continue
        val others = mask and Sudoku.bit(d).inv()
        val elim = refs(roof, others)
        if (elim.isEmpty()) continue
        return GuardianResult(4, elim, listOf(
            Say("Dans %1\$@, le %2\$@ n'a de place qu'en %3\$@ : une des deux le contient.", Zone(u), Digit(d), Cells(roof)),
            Say("L'autre ne peut pas prendre un autre chiffre du motif, sinon il serait complet. Aucune des deux ne garde donc ces chiffres : %1\$@.", Digits(digitList(others))),
        ), units = listOf(u))
    }
    return null
}

// --- Chiffres gardés propres à chaque case ---

/**
 * Ce que ces cases gardiennes peuvent encore donner. Ajouter un gardien ne crée jamais de conclusion : une case unique,
 * une exclusion commune, ou une zone commune (types 3 et 4, cinq chiffres au plus). Sert à couper la recherche.
 */
internal fun CoachBoard.usefulRoof(roof: List<Int>, keep: (Int) -> Int): Boolean {
    if (roof.size == 1) return true
    val extra = roof.fold(0) { acc, c -> acc or (cand[c] and keep(c).inv()) }
    return (popcount(extra) <= 5 && CellSet.of(roof).firstCommonUnit >= 0) || excludedByAll(roof, keep).isNotEmpty()
}

/**
 * Les candidats que CHAQUE gardien exclut : le même chiffre dans une case qui les voit tous, ou un autre chiffre de la
 * même case. Il faut donc que toutes les cases gardiennes, sauf peut-être celle qu'on vise, aient d pour seul gardien.
 */
private fun CoachBoard.excludedByAll(roof: List<Int>, keep: (Int) -> Int): List<CandidateRef> {
    val out = ArrayList<CandidateRef>()
    for (target in listOf(-1) + roof) { // -1 : hors des cases gardiennes
        val others = roof.filter { it != target }
        val first = others.firstOrNull() ?: continue
        val extra = cand[first] and keep(first).inv()
        if (popcount(extra) != 1 || others.any { cand[it] and keep(it).inv() != extra }) continue
        val d = lowestDigit(extra)
        val seen = places[d] and CellSet.of(others).seenByAll
        if (target < 0) out.addAll(refs(seen, d)) else if (target in seen && keep(target) and extra != 0) out.add(CandidateRef(target, d))
    }
    return out
}

/**
 * Même rôle que `guardianResult`, quand les chiffres gardés changent d'une case à l'autre. O = cases gardiennes,
 * K(x) = chiffres gardés de la case x. Un gardien au moins est vrai, c'est-à-dire : une case de O ne prend pas un
 * chiffre de son K. Rien d'autre n'est supposé.
 * 1. O n'a qu'une case : elle ne prend aucun chiffre de son K.
 * 2. Ce que chaque gardien exclut est faux. Avec des K différents, la case visée peut être une case de O : le chiffre
 *    en plus d'une autre case peut être un chiffre gardé de celle-ci.
 * 3. O dans une zone, E = tous les gardiens. Une case de O prend un chiffre de E. Avec k autres cases de la zone qui
 *    n'ont, avec E, que k + 1 chiffres, ce sont k + 1 cases pour k + 1 chiffres : ils sont tous utilisés là.
 * 4. O = {x, y}, a dans K(x) et dans K(y), et a sans autre place dans une zone commune. Si x prenait l'autre chiffre
 *    de K(x), y prendrait a : toutes les cases auraient un chiffre gardé, ce qui est exclu. De même pour y. Les deux
 *    paires n'ont pas besoin d'être égales.
 */
internal fun CoachBoard.guardianResult(cells: List<Int>, keep: (Int) -> Int): GuardianResult? {
    val roof = cells.filter { cand[it] and keep(it).inv() != 0 }
    val x = roof.firstOrNull() ?: return null
    if (roof.size == 1) return GuardianResult(1, refs(roof, keep(x)), listOf(onlyWayOut(x, keep(x))))
    val common = excludedByAll(roof, keep)
    val extra = roof.fold(0) { acc, c -> acc or (cand[c] and keep(c).inv()) }
    if (common.isNotEmpty()) {
        if (popcount(extra) == 1) {
            return GuardianResult(2, common, listOf(
                Say("Pour l'éviter, au moins une de ces cases contient le %1\$@ : %2\$@. Une case qui les voit toutes ne peut donc pas l'avoir.", Digit(lowestDigit(extra)), Cells(roof))))
        }
        // Plusieurs chiffres en plus : seules des cases gardiennes sont visées. Une phrase par candidat retiré.
        return GuardianResult(2, common, common.map { e ->
            val others = roof.filter { it != e.cell }
            if (others.size == 1) Say("Ou bien %1\$@ prend un de ses candidats en plus, ou bien %2\$@ prend le sien, le %3\$@. Dans les deux cas, %1\$@ ne contient pas le %3\$@.", Cell(e.cell), Cell(others[0]), Digit(e.digit))
            else Say("Ou bien %1\$@ prend un de ses candidats en plus, ou bien une des cases %2\$@ prend le sien, le %3\$@. Elles voient toutes %1\$@. Dans les deux cas, %1\$@ ne contient pas le %3\$@.", Cell(e.cell), Cells(others), Digit(e.digit))
        })
    }
    if (roof.size == 2) {
        val y = roof[1]
        val set = CellSet.of(roof)
        for (u in set.commonUnits) for (d in Sudoku.digits(keep(x) and keep(y))) {
            if (inUnit(u, d) != set) continue
            val p = keep(x) and Sudoku.bit(d).inv()
            val q = keep(y) and Sudoku.bit(d).inv()
            return GuardianResult(4, refs(listOf(x), p) + refs(listOf(y), q), listOf(
                Say("Dans %1\$@, le %2\$@ n'a de place qu'en %3\$@ : une des deux le contient.", Zone(u), Digit(d), Cells(roof)),
                Say("Si %1\$@ prenait le %2\$@, %3\$@ prendrait le %4\$@ : toutes les cases auraient un chiffre gardé, le cas impossible. De même, %3\$@ ne peut pas prendre le %5\$@.", Cell(x), Digit(lowestDigit(p)), Cell(y), Digit(d), Digit(lowestDigit(q))),
            ), units = listOf(u))
        }
    }
    return if (popcount(extra) > 1) virtualSubset(roof, extra) else null // un seul chiffre : type 2, puis ensemble nu
}

/** Un temps par phrase de `GuardianResult`. L'image montre les cases gardiennes, leurs candidats en plus, et ce qui tombe. */
internal fun CoachBoard.guardianBeats(g: GuardianResult, cells: List<Int>, outline: List<Int> = emptyList(), keep: (Int) -> Int): List<Beat> {
    val roof = cells.filter { cand[it] and keep(it).inv() != 0 }
    val floor = cells.filter { it !in roof }
    val guards = roof.flatMap { refs(listOf(it), keep(it).inv()) }
    val locked = roof.flatMap { refs(listOf(it), keep(it)) }.filter { it !in g.eliminations }
    return g.why.mapIndexed { i, line ->
        val last = i == g.why.size - 1
        val excluded = if (g.type == 2 && g.why.size > 1) listOf(g.eliminations[i]) else if (last) g.eliminations else emptyList()
        val p = Paint(units = g.units, cells = floor, otherCells = roof, off = guards, excluded = excluded, path = outline)
        val shown = when {
            g.type == 3 && last -> p.copy(cells = g.otherCells, off = guards + refs(g.otherCells, Sudoku.ALL_DIGITS))
            g.type == 4 -> p.copy(cells = roof, otherCells = if (last) floor else emptyList(), on = locked, off = emptyList(), faded = guards)
            else -> p
        }
        Beat(WHY, line, paint = shown.copy(off = shown.off.filter { it !in excluded }))
    }
}

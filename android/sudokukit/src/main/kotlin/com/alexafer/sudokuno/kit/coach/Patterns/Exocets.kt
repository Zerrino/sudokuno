package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.CandidateRef
import com.alexafer.sudokuno.kit.Sudoku
import com.alexafer.sudokuno.kit.coach.Beat.Role.LOOK
import com.alexafer.sudokuno.kit.coach.Beat.Role.WHY
import com.alexafer.sudokuno.kit.coach.Say.Arg.Cell
import com.alexafer.sudokuno.kit.coach.Say.Arg.Cells
import com.alexafer.sudokuno.kit.coach.Say.Arg.Digit
import com.alexafer.sudokuno.kit.coach.Say.Arg.Digits
import com.alexafer.sudokuno.kit.coach.Say.Arg.Zone
import com.alexafer.sudokuno.kit.coach.Say.Arg.Zones
import com.alexafer.sudokuno.kit.combinations
import com.alexafer.sudokuno.kit.popcount

/*
 * Les Exocets : cibles en diagonale (le Junior Exocet), cibles alignées, une seule cible, Senior, double.
 * Traduction de Coach/Patterns/Exocets.swift : l'ordre de parcours et l'ordre des règles font partie du contrat.
 *
 * DÉCOR. On tourne la grille si besoin : `line` et `column` ci-dessous sont des lignes et des colonnes, ou l'inverse.
 * - Bande : trois lignes voisines, donc trois blocs.
 * - Base : deux cases vides d'une même ligne L et d'un même bloc b. D : leurs candidats, trois ou quatre chiffres.
 * - Zones suivies : trois colonnes, une par bloc. k0 est celle de b qui n'a pas de case de base.
 * - S : les 18 cases de ces trois colonnes hors de la bande.
 * - Proches : les quatre cases de k1 et k2 dans la bande, hors de L. Celles qui ne peuvent avoir aucun chiffre de D, ni
 *   posé ni candidat, sont les compagnes. TOUTES les autres sont des cibles.
 *
 * LEMME 1 (trois zones). Soit d un chiffre juste de la base. d va une fois dans chacune des trois colonnes. Dans la bande,
 * L et b lui sont fermés (la base les a déjà), donc k0 aussi, et les compagnes ne l'ont pas : il n'y va que dans une cible.
 * Ses trois places sont donc trois cases, une par colonne, sur trois lignes différentes, prises dans les cibles et S.
 * Une telle disposition existe si et seulement si `complete` est vrai (théorème de Hall sur trois ensembles). Deux cases
 * de colonnes suivies différentes sont dans des blocs différents : la ligne est leur seule zone commune possible.
 *
 * CONDITION C pour un chiffre d de D : S sans les cibles ne contient pas de disposition complète de d. Alors d, s'il est
 * juste, est dans une cible au moins. Un tel chiffre est « limité », les autres sont « libres ».
 *
 * DEUX CIBLES (alignées, Senior), C vraie pour tout D. Les deux chiffres justes, différents, occupent chacun au moins une
 * des deux cibles : une chacun. Les cibles contiennent exactement les deux chiffres de la base. La preuve ne dit rien de
 * la place des cibles : elle vaut pour les deux cibles sur la même ligne, dans la même colonne, ou dans S.
 *
 * UNE CIBLE t, un seul chiffre libre w. Deux chiffres justes limités devraient être tous deux en t : impossible. La base
 * contient donc w et un chiffre limité, et celui-ci est en t. w n'est pas en t : ses trois places sont dans S.
 *
 * DOUBLE. Deux Exocets à deux cibles dans la bande, mêmes trois colonnes, bases sur deux lignes et dans deux blocs, cibles
 * toutes différentes, quatre chiffres en tout, et chaque cible du premier voit les deux cases de la seconde base. Un chiffre
 * juste de la première base est dans une de ses cibles, donc pas dans la seconde base. Deux chiffres et deux autres parmi
 * quatre : les bases contiennent les quatre chiffres, chacun une fois. Chacun est « sûr ».
 *
 * RETRAITS, dans l'ordre de `ExocetRule` ; chacun est démontré à côté de son code, dans `exocetHits`.
 * Pas de retrait dans les compagnes : elles n'ont, par définition, aucun chiffre de D.
 *
 * Sources : David P Bird, « JExocet Compendium », http://forum.enjoysudoku.com/jexocet-compendium-t32370.html (pièces 02,
 * 12, 14) ; https://www.sudokuwiki.org/Double_Exocet. Aucune règle n'est reprise sans sa preuve.
 */

/** Pourquoi un candidat tombe. L'ordre compte (`ordinal`). */
internal enum class ExocetRule {
    TARGET_OUTSIDER, TARGET_WILD, TARGET_CROSSING, TARGET_MIRROR, TARGET_PAIRING,
    BASE_GONE, BASE_PAIRING,
    MIRROR_TWIN, MIRROR_LOCKED,
    OUTSIDE_BASE, OUTSIDE_TARGETS, OUTSIDE_LINES,
}

internal enum class ExocetForm {
    /** Cibles en diagonale : le Junior Exocet. */
    DIAGONAL,
    /** Cibles sur la même ligne, puis cibles dans la même colonne (donc le même bloc). */
    ALIGNED, STACKED,
    SINGLE, SENIOR, DOUBLE,
}

internal class ExocetHit(val rule: ExocetRule, val refs: List<CandidateRef>, val lines: List<Say>, val paint: Paint)

/** Le miroir d'une cible (deux cases), et la case suivie du même bloc que lui (compagne ou autre cible). */
internal class ExocetMirror(val cells: List<Int>, val followed: Int)

/** Une base, ses trois colonnes, ses cibles. */
internal class Exocet(
    val turned: Boolean,
    val line: Int,
    /** k0 (bloc de la base), k1, k2. */
    val columns: List<Int>,
    val base: List<Int>,
    val mask: Int,
    val targets: List<Int>,
    val mates: List<Int>,
    val form: ExocetForm,
    /** Le chiffre libre de l'Exocet à une cible, 0 sinon. */
    val wild: Int,
    /** `rest[d * 3 + j]` : dans la j-ième colonne, les lignes de S, sans les cibles, où d est posé ou candidat (un bit par ligne). */
    private val rest: IntArray,
) {
    fun at(l: Int, k: Int): Int = if (turned) k * 9 + l else l * 9 + k
    fun lineOf(c: Int): Int = if (turned) c % 9 else c / 9
    fun columnOf(c: Int): Int = if (turned) c / 9 else c % 9
    fun lineUnit(l: Int): Int = if (turned) 9 + l else l
    fun columnUnit(k: Int): Int = if (turned) k else 9 + k
    val columnUnits: List<Int> get() = columns.sorted().map { columnUnit(it) }
    /** Les trois blocs alignés. */
    val boxes: List<Int> get() = List(3) { 18 + Sudoku.box(at(line, it * 3)) }
    fun inBand(c: Int): Boolean = lineOf(c) / 3 == line / 3

    /** Les places de d hors des cibles, une colonne par élément. */
    fun restOf(d: Int): IntArray = intArrayOf(rest[d * 3], rest[d * 3 + 1], rest[d * 3 + 2])

    /** Les places de d s'il est dans la cible t : t dans sa colonne, S dans les deux autres. L'autre cible a un autre chiffre. */
    fun pattern(d: Int, t: Int): IntArray {
        val m = restOf(d)
        m[columns.indexOf(columnOf(t))] = 1 shl lineOf(t)
        return m
    }

    /**
     * Le miroir d'une cible t de la bande, `null` hors de la bande.
     * Le chiffre de t est juste dans la base. Dans le bloc sans t ni base, il n'est ni sur L, ni sur la ligne de t, ni dans
     * la case suivie de la troisième ligne : une compagne ne l'a pas, et l'autre cible a l'autre chiffre. Restent deux cases.
     */
    fun mirror(t: Int): ExocetMirror? {
        if (!inBand(t)) return null
        val k = columns.first { it / 3 != columnOf(base[0]) / 3 && it / 3 != columnOf(t) / 3 }
        val top = line / 3 * 3
        val l = (top until top + 3).first { it != line && it != lineOf(t) }
        return ExocetMirror((0 until 3).map { at(l, k / 3 * 3 + it) }.filter { it != at(l, k) }, at(l, k))
    }

    /** La disposition m de d peut-elle coexister avec d dans la case x ? */
    fun allows(x: Int, m: IntArray): Boolean {
        val l = lineOf(x)
        val k = columnOf(x)
        val own = columns.indexOf(k)
        // x est alors LA place de d dans sa colonne.
        if (own >= 0 && m[own] shr l and 1 == 0) return false
        fun left(j: Int): Int = when {
            own == j -> 1 shl l
            own >= 0 -> m[j]
            // x ferme sa ligne partout, et son bloc, qui ne touche que la colonne suivie du même groupe de trois.
            columns[j] / 3 == k / 3 -> m[j] and (1 shl l).inv() and (7 shl (l / 3 * 3)).inv()
            else -> m[j] and (1 shl l).inv()
        }
        return complete(left(0), left(1), left(2))
    }

    companion object {
        /**
         * Une case de chaque colonne, sur trois lignes différentes : possible si et seulement si (Hall) k colonnes offrent
         * toujours au moins k lignes.
         */
        fun complete(a: Int, b: Int, c: Int): Boolean =
            a != 0 && b != 0 && c != 0 && popcount(a or b) >= 2 && popcount(a or c) >= 2 && popcount(b or c) >= 2 && popcount(a or b or c) >= 3

        fun complete(m: IntArray): Boolean = complete(m[0], m[1], m[2])
    }
}

/** Ce qui reste possible dans les cibles et la base, une fois tous les cas essayés. */
internal class ExocetReading(
    val form: ExocetForm,
    val parts: List<Exocet>,
    val targets: List<Int>,
    val inTarget: IntArray,
    val base: List<Int>,
    val inBase: IntArray,
    /** Chiffres certainement justes dans une base. */
    val sure: Int,
) {
    val mask: Int get() = parts.fold(0) { acc, e -> acc or e.mask }
}

private val exocetForms = listOf(
    Tactic.EXOCET to listOf(ExocetForm.DIAGONAL),
    Tactic.ALIGNED_EXOCET to listOf(ExocetForm.ALIGNED, ExocetForm.STACKED),
    Tactic.SINGLE_TARGET_EXOCET to listOf(ExocetForm.SINGLE),
    Tactic.SENIOR_EXOCET to listOf(ExocetForm.SENIOR),
    Tactic.DOUBLE_EXOCET to listOf(ExocetForm.DOUBLE),
)

/** Le premier Exocet utile, dans l'ordre : diagonale, cibles alignées, une cible, Senior, double. */
internal fun CoachBoard.exocets(only: Tactic?): CoachStep? {
    for ((tactic, forms) in exocetForms) {
        if (only != null && only != tactic) continue
        for (r in exocetReadings(forms)) {
            val hits = exocetHits(r)
            if (hits.isNotEmpty()) return exocetStep(tactic, r, hits)
        }
    }
    return null
}

/** Tous les Exocets de ces formes, utiles ou non, dans un ordre fixe. */
internal fun CoachBoard.exocetReadings(forms: List<ExocetForm>): List<ExocetReading> {
    val double = ExocetForm.DOUBLE in forms
    val out = ArrayList<ExocetReading>()
    for (turned in listOf(false, true)) for (band in 0 until 3) {
        val all = exocetsInBand(turned, band, if (double) listOf(ExocetForm.DIAGONAL, ExocetForm.ALIGNED, ExocetForm.STACKED) else forms)
        if (double) out.addAll(doubles(all)) else all.mapNotNullTo(out) { reading(it) }
    }
    return out
}

// --- Recherche ---

/** Le chiffre posé dans cette case, ou ses candidats. */
private fun CoachBoard.holds(c: Int): Int = if (values[c] != 0) Sudoku.bit(values[c]) else cand[c]

internal fun CoachBoard.exocetsInBand(turned: Boolean, band: Int, forms: List<ExocetForm>): List<Exocet> {
    fun at(l: Int, k: Int) = if (turned) k * 9 + l else l * 9 + k
    val top = band * 3
    // `spots[d * 9 + k]` : lignes hors de la bande où d est posé ou candidat dans la colonne k.
    val spots = IntArray(90)
    for (l in 0 until 9) {
        if (l / 3 == band) continue
        for (k in 0 until 9) {
            var m = holds(at(l, k))
            while (m != 0) {
                val i = lowestDigit(m) * 9 + k
                spots[i] = spots[i] or (1 shl l)
                m = m and (m - 1)
            }
        }
    }
    val out = ArrayList<Exocet>()
    val around = IntArray(4)
    for (line in top until top + 3) for (stack in 0 until 3) for (skip in 0 until 3) {
        val b0 = at(line, stack * 3 + if (skip == 0) 1 else 0)
        val b1 = at(line, stack * 3 + if (skip == 2) 1 else 2)
        if (values[b0] != 0 || values[b1] != 0) continue
        val mask = cand[b0] or cand[b1]
        if (popcount(mask) !in 3..4) continue
        val digits = Sudoku.digits(mask)
        // Les deux autres lignes de la bande, les deux autres blocs.
        val l1 = if (line == top) top + 1 else top
        val l2 = if (line == top + 2) top + 1 else top + 2
        val far1 = if (stack == 0) 1 else 0
        val far2 = if (stack == 2) 1 else 2
        for (i in 0 until 9) {
            val k0 = stack * 3 + skip
            val k1 = far1 * 3 + i / 3
            val k2 = far2 * 3 + i % 3
            around[0] = at(l1, k1); around[1] = at(l1, k2); around[2] = at(l2, k1); around[3] = at(l2, k2)
            var nearCount = 0
            var filled = false
            for (c in around) if (holds(c) and mask != 0) { nearCount++; if (values[c] != 0) filled = true }
            if (nearCount > 2 || filled) continue
            var free = 0
            for (d in digits) if (Exocet.complete(spots[d * 9 + k0], spots[d * 9 + k1], spots[d * 9 + k2])) free = free or Sudoku.bit(d)
            if (nearCount == 2 && free != 0) continue
            val single = nearCount == 1 && popcount(free) == 1 && ExocetForm.SINGLE in forms
            val senior = nearCount < 2 && popcount(free) >= 2 && ExocetForm.SENIOR in forms
            if (nearCount < 2 && !single && !senior) continue

            val columns = listOf(k0, k1, k2)
            val near = around.filter { holds(it) and mask != 0 }
            val rest = IntArray(30)
            for (d in digits) for (j in 0 until 3) rest[d * 3 + j] = spots[d * 9 + columns[j]]
            fun add(form: ExocetForm, targets: List<Int>, rest: IntArray, wild: Int = 0) {
                if (form !in forms) return
                out.add(Exocet(turned, line, columns, listOf(b0, b1), mask, targets, around.filter { it !in near }.sorted(), form, wild, rest))
            }
            if (nearCount == 2) {
                val (a, b) = near
                val sameLine = if (turned) a % 9 == b % 9 else a / 9 == b / 9
                add(if (sameLine) ExocetForm.ALIGNED else if (Sudoku.box(a) == Sudoku.box(b)) ExocetForm.STACKED else ExocetForm.DIAGONAL, near, rest)
                continue
            }
            if (single) add(ExocetForm.SINGLE, near, rest, wild = lowestDigit(free))
            // Senior : les cibles qui manquent sont dans S. Avec un seul chiffre libre, l'Exocet à une cible dit déjà tout.
            if (!senior) continue
            val inner = columns.flatMap { k -> (0 until 9).filter { it / 3 != band }.map { at(it, k) } }.sorted()
                .filter { values[it] == 0 && cand[it] and mask != 0 }
            for (extra in combinations(inner, 2 - nearCount)) {
                if (union(extra) and free != free) continue
                val left = rest.copyOf()
                for (c in extra) {
                    val l = if (turned) c % 9 else c / 9
                    val j = columns.indexOf(if (turned) c / 9 else c % 9)
                    for (d in digits) left[d * 3 + j] = left[d * 3 + j] and (1 shl l).inv()
                }
                if (digits.any { Exocet.complete(left[it * 3], left[it * 3 + 1], left[it * 3 + 2]) }) continue
                add(ExocetForm.SENIOR, near + extra, left)
            }
        }
    }
    return out
}

// --- Les cas possibles ---

/** d peut-il être le chiffre de la cible t ? Il lui faut une disposition complète, et une place dans le miroir (`mirrored`). */
private fun CoachBoard.crosses(e: Exocet, d: Int, t: Int): Boolean = cand[t] and Sudoku.bit(d) != 0 && Exocet.complete(e.pattern(d, t))

private fun CoachBoard.mirrored(d: Int, m: ExocetMirror?): Boolean = m == null || m.cells.any { holds(it) and Sudoku.bit(d) != 0 }

/** Un chiffre par cible (un seul pour l'Exocet à une cible), un chiffre par case de base. */
private class ExocetCase(val targets: IntArray, val base: IntArray) {
    val digits: Int get() = Sudoku.bit(base[0]) or Sudoku.bit(base[1])
}

/** Tous les cas : un chiffre par cible, les deux chiffres dans la base, dans un sens ou dans l'autre. */
private fun CoachBoard.cases(e: Exocet): List<ExocetCase> {
    val digits = Sudoku.digits(e.mask)
    val fits = e.targets.map { t ->
        val m = e.mirror(t)
        digits.filter { it != e.wild && crosses(e, it, t) && mirrored(it, m) }
    }
    val out = ArrayList<ExocetCase>()
    fun add(p: Int, q: Int, x: Int, y: Int) {
        if (cand[e.base[0]] and Sudoku.bit(x) == 0 || cand[e.base[1]] and Sudoku.bit(y) == 0) return
        out.add(ExocetCase(if (e.wild == 0) intArrayOf(p, q) else intArrayOf(p), intArrayOf(x, y)))
    }
    val second = if (e.wild != 0) listOf(e.wild) else fits[1]
    for (p in fits[0]) for (q in second) {
        if (p == q) continue
        add(p, q, p, q)
        add(p, q, q, p)
    }
    return out
}

internal fun CoachBoard.reading(e: Exocet): ExocetReading? {
    val all = cases(e)
    if (all.isEmpty()) return null
    val inTarget = IntArray(e.targets.size)
    val inBase = IntArray(2)
    var sure = e.mask
    for (c in all) {
        for (i in c.targets.indices) inTarget[i] = inTarget[i] or Sudoku.bit(c.targets[i])
        for (i in c.base.indices) inBase[i] = inBase[i] or Sudoku.bit(c.base[i])
        sure = sure and c.digits
    }
    return ExocetReading(e.form, listOf(e), e.targets, inTarget, e.base, inBase, sure)
}

private fun CoachBoard.doubles(all: List<Exocet>): List<ExocetReading> {
    val out = ArrayList<ExocetReading>()
    for (i in all.indices) for (k in i + 1 until all.size) {
        val a = all[i]
        val b = all[k]
        if (a.line == b.line || Sudoku.box(a.base[0]) == Sudoku.box(b.base[0]) || popcount(a.mask or b.mask) != 4 || a.columnUnits != b.columnUnits ||
            a.targets.any { it in b.targets } || !a.targets.all { t -> b.base.all { Sudoku.sees(t, it) } }) continue
        val inTarget = IntArray(4)
        val inBase = IntArray(4)
        var any = false
        val second = cases(b)
        for (x in cases(a)) for (y in second) {
            if (x.digits and y.digits != 0) continue
            any = true
            for (n in 0 until 2) {
                inTarget[n] = inTarget[n] or Sudoku.bit(x.targets[n])
                inTarget[2 + n] = inTarget[2 + n] or Sudoku.bit(y.targets[n])
                inBase[n] = inBase[n] or Sudoku.bit(x.base[n])
                inBase[2 + n] = inBase[2 + n] or Sudoku.bit(y.base[n])
            }
        }
        if (!any) continue
        val r = ExocetReading(ExocetForm.DOUBLE, listOf(a, b), a.targets + b.targets, inTarget, a.base + b.base, inBase, a.mask or b.mask)
        // Un double qui ne dit rien de plus que ses deux moitiés n'en est pas un pour le joueur.
        val alone = HashSet<CandidateRef>()
        for (e in r.parts) reading(e)?.let { half -> exocetHits(half).forEach { alone.addAll(it.refs) } }
        if (exocetHits(r).any { h -> h.refs.any { it !in alone } }) out.add(r)
    }
    return out
}

// --- Retraits ---

/** Un candidat n'est compté qu'une fois, pour la première règle qui l'exclut. Phrases et image ne sont faites que s'il en reste. */
private class ExocetHits {
    val list = ArrayList<ExocetHit>()
    private val taken = BooleanArray(810)

    fun isTaken(c: Int, d: Int): Boolean = taken[c * 10 + d]
    fun take(refs: List<CandidateRef>): List<CandidateRef> = refs.filter { r ->
        val i = r.cell * 10 + r.digit
        !taken[i].also { taken[i] = true }
    }

    inline fun add(rule: ExocetRule, refs: List<CandidateRef>, lines: () -> List<Say>, paint: () -> Paint) {
        val new = take(refs)
        if (new.isEmpty()) return
        val p = paint()
        list.add(ExocetHit(rule, new, lines(), p.copy(on = p.on.filter { it !in new }, off = p.off.filter { it !in new }, excluded = new)))
    }
}

/** Un chiffre juste dans une base, ses cases de base et ses cibles possibles, et ce qu'il perd hors du motif, par règle. */
private class ExocetFar(val digit: Int, val homes: List<Int>, val goals: List<Int>, val byBase: CellSet, val byTargets: CellSet, val byLines: CellSet)

/** Les retraits d'un Exocet, règle par règle. */
internal fun CoachBoard.exocetHits(r: ExocetReading): List<ExocetHit> {
    val hits = ExocetHits()
    val first = r.parts[0]
    val zones = first.columnUnits
    val inside by lazy(LazyThreadSafetyMode.NONE) {
        Paint(units = zones, cells = r.base, otherCells = r.targets, on = r.base.indices.flatMap { refs(listOf(r.base[it]), r.inBase[it]) },
            off = r.targets.indices.flatMap { refs(listOf(r.targets[it]), r.inTarget[it]) })
    }
    var i = 0
    for (e in r.parts) for (t in e.targets) {
        val allowed = r.inTarget[i++]
        val here = listOf(t)
        // Une cible prend un chiffre juste de sa base, donc de D.
        hits.add(ExocetRule.TARGET_OUTSIDER, refs(here, e.mask.inv()), { emptyList() }, { inside })
        // Une cible, chiffre libre w : la cible prend l'autre chiffre de la base.
        if (e.wild != 0) hits.add(ExocetRule.TARGET_WILD, refs(here, Sudoku.bit(e.wild)), { emptyList() }, { inside })
        for (d in Sudoku.digits(cand[t] and e.mask and allowed.inv())) {
            val bit = Sudoku.bit(d)
            val m = e.mirror(t)
            if (!crosses(e, d, t)) {
                // Lemme 1 : d en t demande encore une place dans chacune des deux autres colonnes, hors de l'autre cible.
                hits.add(ExocetRule.TARGET_CROSSING, refs(here, bit), {
                    listOf(Say("Si %2\$@ prenait le %1\$@, ce chiffre n'aurait plus assez de places hors de ces blocs pour les deux autres zones : %2\$@ perd donc le %1\$@.", Digit(d), Cell(t)))
                }, {
                    val rest = first.columns.flatMap { k -> (0 until 9).map { first.at(it, k) } }.sorted().filter { !first.inBand(it) && it !in e.targets }
                    Paint(units = zones, cells = here, on = refs(rest, bit))
                })
            } else if (m != null && !mirrored(d, m)) {
                hits.add(ExocetRule.TARGET_MIRROR, refs(here, bit), {
                    mirrorLines(e, t, m) + Say("Le miroir ne peut pas avoir le %1\$@ : %2\$@ le perd donc aussi.", Digit(d), Cell(t))
                }, { Paint(units = listOf(18 + Sudoku.box(m.followed)), cells = here, otherCells = m.cells + m.followed) })
            } else {
                // Aucun des cas essayés n'a d en t.
                hits.add(ExocetRule.TARGET_PAIRING, refs(here, bit), { listOf(pairingLine(r, d, t)) }, { inside })
            }
        }
    }
    // Base : elle contient les chiffres des cibles (et w). Ce qu'aucun cas n'y met est faux.
    for ((n, e) in r.parts.withIndex()) {
        val left = r.inBase[2 * n] or r.inBase[2 * n + 1]
        val gone = union(e.base) and left.inv()
        if (gone != 0) {
            hits.add(ExocetRule.BASE_GONE, refs(e.base, gone), {
                listOf(
                    if (r.form == ExocetForm.DOUBLE) Say("Aucune répartition possible ne met ces chiffres dans la base %1\$@ : %2\$@.", Cells(e.base), Digits(digitList(gone)))
                    else if (e.wild != 0) Say("La base prend le %1\$@ et le chiffre de la cible. Un chiffre qui ne peut plus aller dans la cible n'est donc pas dans la base : %2\$@.", Digit(e.wild), Digits(digitList(gone)))
                    else Say("Les deux bons chiffres de la base sont dans les cibles. Un chiffre qui n'a plus de cible possible n'est donc pas dans la base : %1\$@.", Digits(digitList(gone))),
                )
            }, { inside })
        }
        for ((j, c) in e.base.withIndex()) for (d in Sudoku.digits(cand[c] and left and r.inBase[2 * n + j].inv())) {
            hits.add(ExocetRule.BASE_PAIRING, refs(listOf(c), Sudoku.bit(d)), { listOf(pairingLine(r, d, c)) }, { inside })
        }
    }
    // Miroirs. Le chiffre de la cible, un de `allowed`, est dans une des deux cases du miroir.
    i = 0
    for (e in r.parts) for (t in e.targets) {
        val allowed = r.inTarget[i++]
        val m = e.mirror(t) ?: continue
        val can = m.cells.filter { holds(it) and allowed != 0 }
        fun paint() = Paint(units = listOf(18 + Sudoku.box(m.followed)), cells = listOf(t), otherCells = m.cells + m.followed, on = refs(listOf(t), allowed), off = refs(m.cells, allowed))
        if (can.size == 1 && values[can[0]] == 0) {
            // Une seule des deux peut l'avoir : elle l'a, et n'a donc que les candidats de la cible.
            hits.add(ExocetRule.MIRROR_TWIN, refs(can, allowed.inv()), {
                mirrorLines(e, t, m) + Say("%1\$@ ne peut avoir aucun des chiffres possibles de %2\$@. C'est donc %3\$@ qui prend le même chiffre que %2\$@ : elle ne garde que %4\$@.",
                    Cell(m.cells.first { it != can[0] }), Cell(t), Cell(can[0]), Digits(digitList(allowed)))
            }, { paint() })
        } else if (can.size == 2 && m.cells.all { values[it] == 0 }) {
            // z, hors de `allowed`, n'a que ces deux cases dans une zone : l'une a z, l'autre a le chiffre de la cible.
            val pair = CellSet.of(m.cells)
            for (z in Sudoku.digits(union(m.cells) and allowed.inv())) {
                val u = pair.commonUnits.firstOrNull { val s = inUnit(it, z); !s.isEmpty && s.isSubsetOf(pair) } ?: continue
                hits.add(ExocetRule.MIRROR_LOCKED, refs(m.cells, (allowed or Sudoku.bit(z)).inv()), {
                    mirrorLines(e, t, m) + Say("Dans %1\$@, le %2\$@ n'a de place que dans ce miroir. Une des deux cases a donc le %2\$@, l'autre a le chiffre de %3\$@ : tout autre candidat y est impossible.", Zone(u), Digit(z), Cell(t))
                }, { paint() })
                break
            }
        }
    }
    // Hors du motif, seulement pour un chiffre certainement juste dans une base.
    val pattern = CellSet.of(r.base + r.targets)
    val far = Sudoku.digits(r.sure).map { d ->
        val bit = Sudoku.bit(d)
        val homes = r.base.filterIndexed { n, _ -> r.inBase[n] and bit != 0 }
        val goals = r.targets.filterIndexed { n, _ -> r.inTarget[n] and bit != 0 }
        val others = places[d] - pattern
        // d est dans une des cases `homes` : une case qui les voit toutes ne l'a pas.
        val a = others and CellSet.of(homes).seenByAll
        // d est dans une des cases `goals` : de même. Le chiffre libre w, lui, n'a pas de cible.
        val b = if (goals.isEmpty()) CellSet.EMPTY else (others and CellSet.of(goals).seenByAll) - a
        // Lemme 1 : d suit une des dispositions `ways`. Une case qui n'en laisse aucune ne l'a pas.
        val ways = ArrayList<Pair<Exocet, IntArray>>()
        if (first.wild == d) ways.add(first to first.restOf(d))
        var k = 0
        for (e in r.parts) for (t in e.targets) if (r.inTarget[k++] and bit != 0) ways.add(e to e.pattern(d, t))
        val c = CellSet.of((others - a - b).cells.filter { x -> ways.none { it.first.allows(x, it.second) } })
        ExocetFar(d, homes, goals, a, b, c)
    }
    /** Ce qu'une règle plus haut n'a pas déjà retiré : une phrase ne cite que ce que son temps montre. */
    fun fresh(cells: CellSet, d: Int): List<Int> = cells.cells.filter { !hits.isTaken(it, d) }
    /** Les places de d dans les trois zones, sans celles qu'on retire ni les cases de la bande qui ne sont pas ses cibles. */
    fun zonePlaces(x: ExocetFar): List<CandidateRef> {
        val followed = zones.fold(CellSet.EMPTY) { acc, u -> acc or CellSet.units[u] }
        return refs(((places[x.digit] and followed) - x.byLines).cells.filter { !first.inBand(it) || it in x.goals }, Sudoku.bit(x.digit))
    }
    if (r.form == ExocetForm.DOUBLE) {
        // Même raison pour les quatre chiffres : un seul temps par règle.
        fun each(rule: ExocetRule, line: Say, set: (ExocetFar) -> CellSet, paint: () -> Paint) {
            val lost = far.map { it.digit to fresh(set(it), it.digit) }.filter { it.second.isNotEmpty() }
            hits.add(rule, lost.flatMap { refs(it.second, Sudoku.bit(it.first)) },
                { listOf(line) + lost.map { Say("Pour le %1\$@ : %2\$@.", Digit(it.first), Cells(it.second)) } }, paint)
        }
        each(ExocetRule.OUTSIDE_BASE, Say("Chacun des quatre chiffres est dans l'une des deux bases. Une case qui voit toutes les cases de base où un chiffre reste possible ne peut donc pas l'avoir."),
            { it.byBase }) { Paint(cells = r.base, on = far.flatMap { refs(it.homes, Sudoku.bit(it.digit)) }) }
        each(ExocetRule.OUTSIDE_TARGETS, Say("Chacun est aussi dans l'une des quatre cibles. Une case qui voit toutes les cibles où un chiffre reste possible ne peut pas l'avoir."),
            { it.byTargets }) { Paint(cells = r.targets, on = far.flatMap { refs(it.goals, Sudoku.bit(it.digit)) }) }
        each(ExocetRule.OUTSIDE_LINES, Say("Enfin, chacun va une fois dans chacune des trois zones : une fois dans une cible, et deux fois ailleurs, hors des trois blocs. Une case qui lui fermerait une de ces places ne peut pas l'avoir."),
            { it.byLines }) { Paint(units = zones, otherCells = r.targets, on = far.flatMap { zonePlaces(it) }) }
        return hits.list
    }
    for (x in far) {
        val d = Digit(x.digit)
        val bit = Sudoku.bit(x.digit)
        val isWild = first.wild == x.digit
        val known = if (isWild) emptyList() else listOf(Say("Le %1\$@ est dans tous les cas possibles : il est forcément dans la base.", d))
        hits.add(ExocetRule.OUTSIDE_BASE, refs(x.byBase, x.digit), {
            known + if (x.homes.size == 1) Say("Dans la base, le %1\$@ ne peut aller qu'en %2\$@ : les cases qui voient %2\$@ le perdent.", d, Cell(x.homes[0]))
            else Say("Le %1\$@ est dans l'une de ces cases : %2\$@. Une case qui les voit toutes ne peut pas l'avoir.", d, Cells(x.homes))
        }, { Paint(cells = x.homes, on = refs(x.homes, bit)) })
        hits.add(ExocetRule.OUTSIDE_TARGETS, refs(x.byTargets, x.digit), {
            known + if (x.goals.size == 1) Say("La seule cible possible du %1\$@ est %2\$@ : il y va, et les cases qui voient %2\$@ le perdent.", d, Cell(x.goals[0]))
            else Say("Le %1\$@ est dans l'une de ces cibles : %2\$@. Une case qui les voit toutes ne peut pas l'avoir.", d, Cells(x.goals))
        }, { Paint(cells = x.goals, on = refs(x.goals, bit)) })
        val lost = fresh(x.byLines, x.digit)
        hits.add(ExocetRule.OUTSIDE_LINES, refs(x.byLines, x.digit), {
            known + listOf(
                if (isWild) Say("Le %1\$@ va une fois dans chacune des trois zones, toujours hors des trois blocs.", d)
                else if (first.targets.any { !first.inBand(it) }) Say("Le %1\$@ va une fois dans chacune des trois zones : une fois dans une cible, et deux fois dans les autres cases hors des trois blocs.", d)
                else Say("Le %1\$@ va une fois dans chacune des trois zones : une fois dans une cible, et deux fois ailleurs, hors des trois blocs.", d),
                if (lost.size == 1) Say("Placé en %2\$@, le %1\$@ perdrait une de ces places : cette case ne peut pas l'avoir.", d, Cell(lost[0]))
                else Say("Placé dans une de ces cases, le %1\$@ perdrait une de ces places : %2\$@. Elles ne peuvent pas l'avoir.", d, Cells(lost)),
            )
        }, { Paint(units = zones, otherCells = x.goals, on = zonePlaces(x)) })
    }
    return hits.list
}

private fun pairingLine(r: ExocetReading, d: Int, c: Int): Say = when (r.form) {
    ExocetForm.DOUBLE -> Say("Les deux bases se partagent les quatre chiffres. Aucune répartition possible ne met le %1\$@ en %2\$@.", Digit(d), Cell(c))
    ExocetForm.SINGLE -> Say("Une case de la base prend le %1\$@, l'autre prend le chiffre de la cible. Aucun cas possible ne met le %2\$@ en %3\$@.", Digit(r.parts[0].wild), Digit(d), Cell(c))
    else -> Say("Les deux cibles ont des chiffres différents, et la base doit pouvoir prendre les deux. Aucun couple possible ne met le %1\$@ en %2\$@.", Digit(d), Cell(c))
}

private fun mirrorLines(e: Exocet, t: Int, m: ExocetMirror): List<Say> {
    val box = Zone(18 + Sudoku.box(m.followed))
    return listOf(
        if (m.followed in e.targets) Say("Le chiffre de %1\$@ doit aussi aller dans %2\$@. La base et %1\$@ lui ferment deux rangées de ce bloc, et %3\$@ prend l'autre chiffre. Il ne lui reste que ces deux cases, le miroir de %1\$@ : %4\$@.", Cell(t), box, Cell(m.followed), Cells(m.cells))
        else Say("Le chiffre de %1\$@ doit aussi aller dans %2\$@. La base et %1\$@ lui ferment deux rangées de ce bloc, et %3\$@ ne peut pas l'avoir. Il ne lui reste que ces deux cases, le miroir de %1\$@ : %4\$@.", Cell(t), box, Cell(m.followed), Cells(m.cells)),
    )
}

// --- Explication ---

/**
 * Deux zones au plus qui contiennent toutes les places de d hors des cibles (Kőnig : elles existent quand la
 * disposition complète n'existe pas). Lignes d'abord, puis mélange, puis colonnes suivies.
 */
private fun cover(e: Exocet, d: Int): List<Int> {
    val m = e.restOf(d)
    val all = m[0] or m[1] or m[2]
    if (popcount(all) <= 2) return (0 until 9).filter { all shr it and 1 != 0 }.map { e.lineUnit(it) }
    for (j in 0 until 3) {
        var left = 0
        for (n in 0 until 3) if (n != j) left = left or m[n]
        if (popcount(left) <= 1) return (if (left == 0) emptyList() else listOf(e.lineUnit(Integer.numberOfTrailingZeros(left)))) + e.columnUnit(e.columns[j])
    }
    return (0 until 3).filter { m[it] != 0 }.map { e.columnUnit(e.columns[it]) }
}

internal fun CoachBoard.exocetStep(tactic: Tactic, r: ExocetReading, hits: List<ExocetHit>): CoachStep {
    val e = r.parts[0]
    val digits = digitList(r.mask)
    val zones = e.columnUnits
    val inBase = refs(r.base, r.mask)
    val inTargets = refs(r.targets, r.mask)
    val all = Paint(units = zones, cells = r.base, otherCells = r.targets, on = inBase, off = inTargets)
    val beats = ArrayList<Beat>()

    // 1. La base, puis les trois zones.
    beats.add(Beat(LOOK,
        if (r.form == ExocetForm.DOUBLE) Say("D'abord deux bases, chacune de deux cases alignées d'un bloc : %1\$@, puis %2\$@. Ces quatre cases n'ont que quatre candidats en tout : %3\$@.", Cells(e.base), Cells(r.parts[1].base), Digits(digits))
        else Say("D'abord la base, deux cases alignées d'un bloc : %1\$@. Elles n'ont que ces candidats : %2\$@. Deux d'entre eux sont les bons.", Cells(e.base), Digits(digits)),
        paint = Paint(cells = r.base, on = inBase)))
    beats.add(Beat(LOOK, Say("Suis maintenant trois zones : %1\$@. Elles traversent chacune un de ces trois blocs alignés : %2\$@.", Zones(zones), Zones(e.boxes)),
        paint = Paint(units = zones, cells = r.base)))

    // 2. Les cibles et les compagnes.
    val mates = r.parts.flatMap { it.mates }.distinct().sorted()
    val t0 = e.targets[0]
    val look = when (r.form) {
        ExocetForm.DOUBLE -> {
            val f = r.parts[1]
            listOf(
                Say("Chaque base a deux cibles, les seules cases de ces zones qui restent à ses chiffres dans les trois blocs. Celles de %1\$@ : %2\$@. Celles de %3\$@ : %4\$@.", Cells(e.base), Cells(e.targets), Cells(f.base), Cells(f.targets)),
                Say("Les compagnes des premières cibles, %1\$@, n'ont aucun chiffre de la première base. Celles des secondes, %2\$@, n'ont aucun chiffre de la seconde.", Cells(e.mates), Cells(f.mates)),
            )
        }
        ExocetForm.SINGLE -> listOf(
            Say("Il n'y a qu'une cible : %1\$@. Dans les deux blocs voisins, c'est la seule case de ces zones qui peut avoir un chiffre de la base, hors de la rangée de la base.", Cell(t0)),
            Say("Les autres, les compagnes, n'en ont aucun : %1\$@.", Cells(mates)),
        )
        ExocetForm.SENIOR -> listOf(
            if (e.inBand(t0)) Say("Puis deux cibles. La première est dans un bloc voisin : %1\$@. La seconde est plus loin, hors des trois blocs : %2\$@.", Cell(t0), Cell(e.targets[1]))
            else Say("Puis deux cibles, hors des trois blocs : %1\$@ et %2\$@.", Cell(t0), Cell(e.targets[1])),
            Say("Dans les deux blocs voisins, les autres cases de ces zones, hors de la rangée de la base, sont les compagnes. Elles n'ont aucun chiffre de la base : %1\$@.", Cells(mates)),
        )
        ExocetForm.STACKED -> listOf(
            Say("Puis les cibles, deux cases d'un même bloc voisin, toutes deux dans %3\$@ : %1\$@ et %2\$@.", Cell(t0), Cell(e.targets[1]), Zone(e.columnUnit(e.columnOf(t0)))),
            Say("Dans l'autre bloc voisin, les cases qui leur font face, les compagnes, n'ont aucun chiffre de la base : %1\$@.", Cells(mates)),
        )
        ExocetForm.DIAGONAL -> listOf(
            Say("Puis les cibles, une dans chacun des deux blocs voisins : %1\$@ et %2\$@. À côté de chaque cible, une case ne doit avoir aucun chiffre de la base, sa compagne : %3\$@.", Cell(t0), Cell(e.targets[1]), Cells(mates)),
        )
        ExocetForm.ALIGNED -> listOf(
            Say("Puis les cibles, une dans chacun des deux blocs voisins, toutes deux dans %3\$@ : %1\$@ et %2\$@.", Cell(t0), Cell(e.targets[1]), Zone(e.lineUnit(e.lineOf(t0)))),
            Say("À côté de chaque cible, une case ne doit avoir aucun chiffre de la base, sa compagne : %1\$@.", Cells(mates)),
        )
    }
    beats.add(Beat(LOOK, look, Paint(units = zones, cells = r.targets, otherCells = mates, on = inBase, off = inTargets)))

    // 3. Le compte hors des trois blocs.
    val covers = ArrayList<Int>()
    val apart = r.targets.filter { !e.inBand(it) }
    val count = arrayListOf(
        if (apart.isEmpty()) Say("Regarde enfin le reste de ces trois zones, hors des trois blocs.")
        else Say("Regarde enfin le reste de ces trois zones, hors des trois blocs et sans compter %1\$@.", Cells(apart)),
    )
    for (d in digits) {
        if (e.wild == d) { count.add(Say("Seul le %1\$@ peut y aller trois fois.", Digit(d))); continue }
        // Dans un double, le chiffre peut manquer à la première base : `rest` n'est rempli que pour ses propres chiffres.
        val two = cover(r.parts.first { it.mask and Sudoku.bit(d) != 0 }, d)
        for (u in two) if (u !in zones && u !in covers) covers.add(u)
        count.add(when (two.size) {
            0 -> Say("Le %1\$@ n'y a aucune place.", Digit(d))
            1 -> Say("Le %1\$@ n'y a de place que dans %2\$@ : il y va une fois au plus.", Digit(d), Zone(two[0]))
            else -> Say("Le %1\$@ n'y a de place que dans %2\$@ et %3\$@ : il y va deux fois au plus.", Digit(d), Zone(two[0]), Zone(two[1]))
        })
    }
    val far = CellSet.of(e.columns.flatMap { k -> (0 until 9).map { e.at(it, k) } }.filter { !e.inBand(it) && it !in apart }) and empty
    beats.add(Beat(LOOK, count, Paint(units = zones, otherCells = r.targets, on = refs(far.cells, r.mask), otherUnits = covers)))

    // 4. Pourquoi les cibles prennent les chiffres de la base.
    val why = arrayListOf(Say("Un bon chiffre de la base va une fois dans chacune des trois zones. Dans les trois blocs, il n'y a de place que dans une cible : ailleurs, la base l'exclut ou la compagne ne l'a pas."))
    if (e.wild != 0) {
        why.add(Say("Ailleurs, un chiffre autre que le %1\$@ va au plus deux fois : s'il est bon, il lui faut la cible. Or la cible n'a qu'un chiffre, et la base en a deux.", Digit(e.wild)))
        why.add(Say("Le second bon chiffre est donc forcément le %1\$@. L'autre est dans la cible %2\$@, qui ne garde que des chiffres de la base, sans le %1\$@.", Digit(e.wild), Cell(t0)))
    } else {
        why.add(Say("Ailleurs, il va au plus deux fois. Il occupe donc au moins une cible."))
        why.add(if (r.form == ExocetForm.DOUBLE) Say("Chaque base a deux bons chiffres et deux cibles : ses cibles les prennent, un chacune. Tout autre candidat y est impossible.")
            else Say("Les deux bons chiffres de la base occupent chacun au moins une cible, et il y a deux cibles : une chacun. Tout autre candidat y est impossible."))
    }
    beats.add(Beat(WHY, why.take(2), all))
    // Ce que ce seul raisonnement exclut : les règles sans phrase propre.
    val excluded = hits.filter { it.lines.isEmpty() }.flatMap { it.refs }
    beats.add(Beat(WHY, why.drop(2), Paint(cells = r.base, otherCells = r.targets, on = inBase, off = inTargets.filter { it !in excluded }, excluded = excluded)))
    if (r.form == ExocetForm.DOUBLE) {
        val other = r.parts[1].base
        beats.add(Beat(WHY,
            Say("Les cibles %1\$@ voient les deux cases de l'autre base, %2\$@. Celle-ci ne peut donc pas avoir les mêmes chiffres.", Cells(e.targets), Cells(other)),
            Say("Les deux bases se partagent ainsi les quatre chiffres : chacun est le bon chiffre d'exactement une case de base et d'exactement une cible."),
            paint = Paint(cells = e.targets, otherCells = other, on = refs(e.targets, r.mask), off = refs(other, r.mask))))
    }

    // 5. Un temps par règle. Une phrase déjà dite n'est pas répétée.
    val said = HashSet<Say>()
    for (h in hits) {
        val lines = h.lines.filter { said.add(it) }
        if (lines.isNotEmpty()) beats.add(Beat(WHY, lines, h.paint))
    }
    return CoachStep(tactic, eliminations = hits.flatMap { it.refs }, beats = beats, overview = all)
}

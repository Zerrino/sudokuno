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
import com.alexafer.sudokuno.kit.coach.Say.Arg.Node
import com.alexafer.sudokuno.kit.coach.Say.Arg.Zone
import com.alexafer.sudokuno.kit.popcount

/*
 * Lot Fleur, traduction de Coach/Patterns/Fleur.swift : la boucle à fleur (Blossom Loop). Ne suppose pas que la grille n'a
 * qu'une solution.
 *
 * ÉNONCÉ. Des départs a1 … ak (k ≥ 3), dont AU MOINS UN est vrai : tous les candidats d'une case, ou toutes les places d'un
 * chiffre dans une zone (deux ou trois places alignées dans un bloc peuvent former un seul départ). De chaque ai part une
 * branche : lien faible, lien fort, faible, fort…, jusqu'à une arrivée bi. Les arrivées sont deux à deux incompatibles : des
 * candidats différents d'une même case, ou des places du même chiffre dans une même zone, sans case commune. Une branche peut
 * être vide (ai = bi).
 *
 * PREUVE. Prends un départ vrai, aj. Sa branche se lit à l'endroit : dans chaque lien faible p – q, p est vrai et q faux ; dans
 * chaque lien fort p = q, p est faux et q vrai ; bj est vraie. Toute autre arrivée bi est donc fausse. La branche i se lit à
 * l'envers depuis bi : un lien fort p = q dont q est faux donne p vrai ; un lien faible p – q dont q est vrai donne p faux.
 * Donc p est faux et q vrai dans chaque lien faible, p vrai et q faux dans chaque lien fort, et ai est faux. Quel que soit j :
 * CHAQUE lien, fort ou faible, de CHAQUE branche a exactement un bout vrai, et exactement une arrivée est vraie. ∎
 * Deux conditions portent tout. S'il manque un départ, aj peut ne pas exister. Si deux arrivées peuvent être vraies ensemble,
 * ou sont la même, la branche i ne se lit plus à l'envers : ses liens faibles peuvent avoir leurs deux bouts faux, et rien ne
 * se retire le long d'elle.
 *
 * CE QU'ON RETIRE, et rien d'autre :
 * - lien faible : tout candidat exclu par chacun des deux bouts (`Gain.ZONE`, `Gain.CELL`) ;
 * - ensemble presque verrouillé traversé : il perd exactement un des deux chiffres du lien, donc garde tous les autres (`Gain.SET`) ;
 * - arrivées : tout candidat exclu par chacune d'elles (`Gain.END_ZONE`, `Gain.END_CELL`) ;
 * - lien fort entre deux paquets d'un bloc qui se croisent : la case commune les rendrait vrais tous les deux (`Gain.CROSSING`).
 *
 * AUCUNE PUISSANCE EN PLUS. Chacun de ces retraits a une chaîne forcée depuis les mêmes départs : ajouter au bout de chaque
 * lecture ci-dessus le lien qui exclut le candidat. La boucle réunit en une image des retraits que CELL_FORCING_CHAIN et
 * UNIT_FORCING_CHAIN donnent un par un.
 *
 * UN SEUL CHIFFRE : refusé. Une telle boucle ne parle que des places d'un chiffre, et `digitTemplates` retire déjà tout ce
 * qu'on peut en tirer.
 *
 * Source : https://github.com/kyoyama-kazusa/Sudoku, docs/tutorial/construction/05-blossoming.md (lu ; exemples en images seulement).
 */
private class BlossomLoop(
    val options: List<InferenceNode>,
    /** Départs et arrivées : une case (-1 : aucune), ou une zone (`Sudoku.units`). */
    val startCell: Int, val startUnit: Int,
    val endCell: Int, val endUnit: Int,
    val branches: List<List<InferenceLink>>,
    val ends: List<InferenceNode>,
    /** Chaque retrait une seule fois, sous sa première raison. */
    val proofs: List<Proof>,
) {
    enum class Gain { ZONE, CELL, SET, CROSSING, END_ZONE, END_CELL }
    class Proof(val gain: Gain, val branch: Int, val link: Int, val eliminations: List<CandidateRef>)

    val links: Int = branches.sumOf { it.size }
    val eliminations: List<CandidateRef> = proofs.flatMap { it.eliminations }
}

// Bornes de lecture : branches, liens par branche, liens en tout.
private const val BLOSSOM_BRANCHES = 4
private const val BLOSSOM_REACH = 6
private const val BLOSSOM_LINKS = 14

/** Arrivées possibles : 0…242 = chiffre dans une zone, 243…323 = case. */
private const val CELL_HOMES = 243
private const val HOMES = CELL_HOMES + 81

/** Dans `near` : aucune branche. */
private const val UNREACHED: Byte = Byte.MAX_VALUE

private fun allCells(nodes: List<InferenceNode>): CellSet = nodes.fold(CellSet.EMPTY) { acc, n -> acc or n.cells }

/** Retraits d'une boucle à fleur : chaque preuve de l'en-tête, dans l'ordre des branches. */
private fun CoachBoard.blossomProofs(branches: List<List<InferenceLink>>, ends: List<InferenceNode>, endCell: Int): List<BlossomLoop.Proof> {
    val known = HashSet<CandidateRef>()
    val out = ArrayList<BlossomLoop.Proof>()
    fun add(gain: BlossomLoop.Gain, b: Int, l: Int, refs: List<CandidateRef>) {
        val new = refs.filter { known.add(it) }
        if (new.isNotEmpty()) out.add(BlossomLoop.Proof(gain, b, l, new))
    }
    for ((i, b) in branches.withIndex()) for ((k, l) in b.withIndex()) {
        val reason = l.reason
        if (!l.isStrong) {
            add(if (l.from.digit == l.to.digit) BlossomLoop.Gain.ZONE else BlossomLoop.Gain.CELL, i, k, incompatible(l.from, l.to))
        } else if (reason is LinkReason.LockedSet) {
            for (d in reason.digits) {
                if (d == l.from.digit || d == l.to.digit) continue
                add(BlossomLoop.Gain.SET, i, k, refs(places[d] and (places[d] and reason.cells).seenByAll, d))
            }
        } else if (l.from.digit == l.to.digit) {
            add(BlossomLoop.Gain.CROSSING, i, k, refs(l.from.cells and l.to.cells, l.from.digit))
        }
    }
    if (endCell >= 0) {
        val kept = ends.fold(0) { acc, n -> acc or Sudoku.bit(n.digit) }
        add(BlossomLoop.Gain.END_CELL, 0, 0, refs(listOf(endCell), kept.inv()))
    } else {
        add(BlossomLoop.Gain.END_ZONE, 0, 0, refs(places[ends[0].digit] and allCells(ends).seenByAll, ends[0].digit))
    }
    return out
}

/**
 * La boucle à fleur qui a le moins de liens ; à égalité, la première trouvée. Pour chaque couple départ-arrivée, une seule branche
 * est essayée, la plus courte (la première à égalité) : une boucle qui ne servirait qu'avec une autre branche est manquée.
 */
private class BlossomSearch(private val board: CoachBoard) {
    private class Start(val options: IntArray, val home: Int)

    private val g = board.graph(InferenceGraph.Kind.EVERYTHING)
    private val n = g.size
    /** Les arrivées dont chaque nœud fait partie ; les nœuds de chaque arrivée, dans l'ordre du graphe. */
    private val homes: Array<IntArray>
    private val members: Array<IntArray>
    private val starts = ArrayList<Start>()
    /** L'arbre de chaque départ, ou -1. */
    private val tree = IntArray(n) { -1 }
    /** Un arbre par départ : distance en maillons (départ = 1), parent. États : nœud * 2, + 1 si vrai. */
    private val dist: ByteArray
    private val near: ByteArray
    private val parent: IntArray

    private val ends = IntArray(BLOSSOM_BRANCHES)
    private var best: BlossomLoop? = null
    /** Une boucle doit avoir moins de liens que ceci. */
    private var below = BLOSSOM_LINKS + 1

    init {
        val lists = Array(HOMES) { IntList(4) }
        homes = Array(n) { i ->
            val v = g.nodes[i]
            val units = v.cells.commonUnits
            val cell = g.cellOf[i]
            val out = IntArray(units.size + if (cell >= 0) 1 else 0) { if (it < units.size) units[it] * 9 + v.digit - 1 else CELL_HOMES + cell }
            for (h in out) lists[h].add(i)
            out
        }
        members = Array(HOMES) { lists[it].items.copyOf(lists[it].size) }
        findStarts()

        var count = 0
        for (s in starts) for (o in s.options) if (tree[o] < 0) tree[o] = count++
        dist = ByteArray(count * n * 2)
        near = ByteArray(count * HOMES) { UNREACHED }
        parent = IntArray(count * n * 2) { -1 }
        val queue = IntArray(n * 2)
        for (a in 0 until n) if (tree[a] >= 0) spread(a, queue)
    }

    private fun findStarts() {
        board.empty.forEachCell { c ->
            if (popcount(board.cand[c]) in 3..BLOSSOM_BRANCHES) {
                starts.add(Start(Sudoku.digits(board.cand[c]).map { g.find(it, c) }.toIntArray(), CELL_HOMES + c))
            }
        }
        for (u in 0 until 27) for (d in 1..9) {
            val spots = board.inUnit(u, d)
            val home = u * 9 + d - 1
            if (spots.count < 3) continue
            /** Chaque paquet, entier ou case par case. */
            fun split(parts: List<CellSet>, k: Int, got: List<Int>) {
                if (k == parts.size) {
                    if (got.size in 3..BLOSSOM_BRANCHES) starts.add(Start(got.toIntArray(), home))
                    return
                }
                val part = parts[k]
                if (part.count >= 2) {
                    val whole = members[home].firstOrNull { g.nodes[it].cells == part }
                    if (whole != null) split(parts, k + 1, got + whole)
                }
                split(parts, k + 1, got + part.cells.map { g.find(d, it) })
            }
            fun parts(r: IntRange): List<CellSet> = r.map { spots and CellSet.units[it] }.filter { !it.isEmpty }
            if (u < 18) {
                split(parts(18 until 27), 0, emptyList())
            } else {
                val first = starts.size
                split(parts(0 until 9), 0, emptyList())
                val before = starts.size
                split(parts(9 until 18), 0, emptyList())
                // Toutes les cases séparées : déjà vu avec les lignes.
                val known = HashSet<List<Int>>()
                for (i in first until before) known.add(starts[i].options.sorted())
                val added = starts.subList(before, starts.size)
                val kept = added.filter { it.options.sorted() !in known }
                added.clear()
                starts.addAll(kept)
            }
        }
    }

    /** Tout ce qui découle du départ a, en `BLOSSOM_REACH` liens au plus. */
    private fun spread(a: Int, queue: IntArray) {
        val base = tree[a] * n * 2
        val row = tree[a] * HOMES
        var size = 0
        queue[size++] = a * 2 + 1
        dist[base + a * 2 + 1] = 1
        var head = 0
        while (head < size) {
            val s = queue[head++]
            val node = s / 2
            val k = dist[base + s]
            val next = (k + 1).toByte()
            if (s % 2 == 1) for (h in homes[node]) if (near[row + h] > k) near[row + h] = k
            if (k > BLOSSOM_REACH) continue
            if (s % 2 == 0) {
                val edges = g.strong[node]
                for (i in 0 until edges.size step 2) {
                    val t = edges[i] * 2 + 1
                    if (dist[base + t] == 0.toByte()) { dist[base + t] = next; parent[base + t] = s; queue[size++] = t }
                }
            } else {
                for (i in g.weakStart[node] until g.weakStart[node + 1]) {
                    val t = g.weakTo[i] * 2
                    if (dist[base + t] == 0.toByte()) { dist[base + t] = next; parent[base + t] = s; queue[size++] = t }
                }
            }
        }
    }

    private fun branch(a: Int, b: Int): List<InferenceLink> {
        val base = tree[a] * n * 2
        val states = ArrayList<Int>()
        var s = b * 2 + 1
        while (s >= 0) { states.add(s); s = parent[base + s] }
        states.reverse()
        return g.links(states)
    }

    fun run(): BlossomLoop? {
        for (s in starts) {
            val k = s.options.size
            for (home in 0 until HOMES) {
                if (home == s.home || members[home].size < k) continue
                var least = -k
                for (o in s.options) { val d = near[tree[o] * HOMES + home]; least += if (d == UNREACHED) 999 else d.toInt() }
                if (least < below) assign(s, home, 0, 0L, 0L, 0, 0)
            }
        }
        return best
    }

    /** Une arrivée par départ, sans case commune (ou de chiffres différents dans la case). `sum` : liens déjà pris. */
    private fun assign(s: Start, home: Int, i: Int, usedLo: Long, usedHi: Long, sum: Int, empty: Int) {
        if (sum >= below) return
        if (i == s.options.size) return finish(s, home)
        val o = s.options[i]
        val base = tree[o] * n * 2
        for (e in members[home]) {
            val far = dist[base + e * 2 + 1].toInt()
            // Deux branches vides ne feraient qu'un seul départ : la boucle serait ordinaire.
            if (far == 0 || (e == o && empty > 0)) continue
            if (home >= CELL_HOMES) {
                var taken = false
                for (j in 0 until i) if (ends[j] == e) taken = true
                if (taken) continue
            } else if ((usedLo and g.lo[e]) or (usedHi and g.hi[e]) != 0L) continue
            ends[i] = e
            assign(s, home, i + 1, usedLo or g.lo[e], usedHi or g.hi[e], sum + far - 1, if (e == o) empty + 1 else empty)
        }
    }

    private fun finish(s: Start, home: Int) {
        val branches = s.options.mapIndexed { i, o -> branch(o, ends[i]) }
        val nodes = s.options.indices.map { g.nodes[ends[it]] }
        val cell = if (home >= CELL_HOMES) home - CELL_HOMES else -1
        if (s.home < CELL_HOMES && cell < 0 && branches.all { b -> b.all { it.from.digit == it.to.digit } }) return
        val proofs = board.blossomProofs(branches, nodes, cell)
        if (proofs.isEmpty()) return
        val found = BlossomLoop(
            s.options.map { g.nodes[it] }, startCell = if (s.home >= CELL_HOMES) s.home - CELL_HOMES else -1, startUnit = s.home / 9,
            endCell = cell, endUnit = home / 9, branches = branches, ends = nodes, proofs = proofs)
        best = found
        below = found.links
    }
}

// --- Explication ---

/** Boucle à fleur. Ne sort que sur demande. */
internal fun CoachBoard.blossomLoop(only: Tactic?): CoachStep? = BlossomSearch(this).run()?.let { blossomStep(it) }

private fun CoachBoard.blossomStep(f: BlossomLoop): CoachStep {
    val d = f.options[0].digit
    val z = f.ends[0].digit
    val startCells = allCells(f.options).cells
    val endCells = allCells(f.ends).cells
    val starts = f.options.flatMap { it.candidates }
    val ends = f.ends.flatMap { it.candidates }

    // Les départs, puis les arrivées.
    val opening = Paint(units = if (f.startCell < 0) listOf(f.startUnit) else emptyList(), cells = startCells, on = starts)
    val first = arrayListOf(
        if (f.startCell >= 0) Say("La case %1\$@ prend forcément l'un de ces chiffres : %2\$@. Chacun est le départ d'une branche.", Cell(f.startCell), Digits(f.options.map { it.digit }))
        else Say("Dans %1\$@, le %2\$@ est forcément dans l'une de ces cases : %3\$@. Il y a %4\$@ départs, un par branche.", Zone(f.startUnit), Digit(d), Cells(startCells), Count(f.options.size)))
    for (p in f.options) if (!p.isSingle) first.add(Say("Ces cases, alignées dans un bloc, comptent pour un seul départ, « le %1\$@ est dans l'une d'elles » : %2\$@.", Digit(d), Cells(p.cells.cells)))
    val arrival = opening.copy(
        otherCells = endCells.filter { it !in startCells }, off = ends.filter { it !in starts },
        otherUnits = if (f.endCell < 0) listOf(f.endUnit) else emptyList())
    val second = if (f.endCell >= 0) Say("Chaque branche va mener à une arrivée différente. Elles sont toutes dans la même case, %1\$@ : %2\$@. Une seule peut donc être vraie.", Cell(f.endCell), Digits(f.ends.map { it.digit }.sorted()))
    else Say("Chaque branche va mener à une arrivée différente. Ce sont toutes des places du %1\$@ dans %2\$@ : %3\$@. Une seule peut donc être vraie.", Digit(z), Zone(f.endUnit), Cells(endCells))
    val all = arrayListOf(Beat(LOOK, first, opening), Beat(LOOK, second, paint = arrival))

    // Chaque branche à l'endroit.
    val says = openings(f.options)
    for ((i, b) in f.branches.withIndex()) {
        if (b.isEmpty()) {
            all.add(Beat(WHY, says[i], Say("Ce départ est lui-même une arrivée : cette branche n'a aucune étape."), paint = Paint(cells = f.options[i].cells.cells, on = f.options[i].candidates)))
        }
        for ((k, beat) in beats(b).withIndex()) all.add(if (k == 0) Beat(WHY, listOf(says[i]) + beat.lines, beat.paint) else beat)
    }

    // Exactement une arrivée est vraie, donc les autres branches se lisent à l'envers.
    all.add(Beat(WHY, Say("Un des départs est vrai, donc l'arrivée de sa branche aussi. Comme une seule arrivée peut être vraie, exactement une l'est."),
        paint = Paint(units = if (f.endCell < 0) listOf(f.endUnit) else emptyList(), cells = endCells, on = ends)))
    val shown = f.proofs.firstOrNull { it.gain < BlossomLoop.Gain.END_ZONE }?.branch ?: f.branches.indexOfFirst { it.isNotEmpty() }
    val back = f.branches[shown]
    val weak = back.filter { !it.isStrong }
    val off = (weak.flatMap { it.from.candidates } + f.ends[shown].candidates).distinct()
    all.add(Beat(WHY, Say("Les autres arrivées sont fausses. Remonte alors leur branche à l'envers : tout y est inversé, ce qui était vrai devient faux, et ce qui était faux devient vrai. Voici par exemple une branche relue ainsi, à partir de son arrivée fausse : %1\$@.", Node(f.ends[shown])),
        paint = Paint(
            cells = back.fold(CellSet.EMPTY) { acc, l -> acc or l.from.cells or l.to.cells }.cells,
            on = weak.flatMap { it.to.candidates }.distinct().filter { it !in off }, off = off, links = back)))
    val links = f.branches.flatten().distinct()
    all.add(Beat(WHY, Say("Chaque branche se lit donc toujours dans un sens ou dans l'autre. Entre deux de ses étapes qui se suivent, exactement une est vraie. Un candidat que chacune des deux exclut est donc faux."),
        paint = Paint(cells = arrival.cells, otherCells = arrival.otherCells, links = links)))
    for (p in f.proofs) all.add(gainBeat(p, f))

    // Un candidat retiré n'a pas aussi la couleur du motif.
    val whole = arrival.copy(links = links, on = arrival.on.filter { it !in f.eliminations }, off = arrival.off.filter { it !in f.eliminations })
    val step = CoachStep(Tactic.BLOSSOM_LOOP, eliminations = f.eliminations, beats = all, overview = whole)
    step.branches = f.branches
    return step
}

/** Un retrait et sa raison : ce qui reste vrai quel que soit le bon départ. */
private fun CoachBoard.gainBeat(p: BlossomLoop.Proof, f: BlossomLoop): Beat {
    val out = p.eliminations
    val cells = out.map { it.cell }.distinct()
    val d = out[0].digit
    fun beat(say: Say, paint: Paint) = Beat(WHY, say, paint = paint.copy(excluded = out, on = paint.on.filter { it !in out }, off = paint.off.filter { it !in out }))
    when (p.gain) {
        BlossomLoop.Gain.END_CELL ->
            return beat(Say("La case %1\$@ prend le chiffre d'une des arrivées, %2\$@ : ses autres candidats sont impossibles.", Cell(f.endCell), Digits(f.ends.map { it.digit }.sorted())),
                Paint(cells = listOf(f.endCell), on = f.ends.flatMap { it.candidates }))
        BlossomLoop.Gain.END_ZONE -> {
            val ends = allCells(f.ends).cells
            return beat(Say("Une des arrivées a le %1\$@ : %2\$@. Une case qui les voit toutes ne peut donc pas l'avoir : %3\$@.", Digit(d), Cells(ends), Cells(cells)),
                Paint(units = listOf(f.endUnit), cells = ends, on = f.ends.flatMap { it.candidates }))
        }
        else -> {}
    }
    val l = f.branches[p.branch][p.link]
    val on = l.from.candidates
    val paint = Paint(cells = (l.from.cells or l.to.cells).cells, on = on, off = l.to.candidates.filter { it !in on }, links = listOf(l))
    return when (p.gain) {
        BlossomLoop.Gain.CELL ->
            beat(Say("La case %1\$@ prend donc toujours l'un de ces deux chiffres, %2\$@ : ses autres candidats sont impossibles.", Cell(cells[0]), Digits(listOf(l.from.digit, l.to.digit).sorted())), paint)
        BlossomLoop.Gain.SET -> {
            val set = (l.reason as LinkReason.LockedSet).cells
            val inside = (places[d] and set).cells
            beat(
                if (inside.size == 1) Say("Le groupe %1\$@ perd exactement un chiffre, le %2\$@ ou le %3\$@. Il contient donc toujours le %4\$@, qui n'y a qu'une place : %5\$@. Une case qui la voit ne peut pas l'avoir : %6\$@.",
                    Cells(set.cells), Digit(l.from.digit), Digit(l.to.digit), Digit(d), Cell(inside[0]), Cells(cells))
                else Say("Le groupe %1\$@ perd exactement un chiffre, le %2\$@ ou le %3\$@. Il contient donc toujours le %4\$@, dans l'une de ces cases : %5\$@. Une case qui les voit toutes ne peut pas l'avoir : %6\$@.",
                    Cells(set.cells), Digit(l.from.digit), Digit(l.to.digit), Digit(d), Cells(inside), Cells(cells)),
                paint.copy(cells = set.cells))
        }
        BlossomLoop.Gain.CROSSING ->
            beat(Say("Une seule de ces deux étapes est vraie : %1\$@, ou bien %2\$@. Une case commune aux deux les rendrait vraies ensemble, elle n'a donc pas le %3\$@ : %4\$@.", Node(l.from), Node(l.to), Digit(d), Cells(cells)), paint)
        else ->
            beat(Say("Une de ces deux étapes est toujours vraie : %1\$@, ou bien %2\$@. Une case qui voit toutes ces places ne peut donc pas avoir le %3\$@ : %4\$@.", Node(l.from), Node(l.to), Digit(d), Cells(cells)), paint)
    }
}

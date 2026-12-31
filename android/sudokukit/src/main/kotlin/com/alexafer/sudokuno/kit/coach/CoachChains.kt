package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.CandidateRef
import com.alexafer.sudokuno.kit.Placement
import com.alexafer.sudokuno.kit.Sudoku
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

/** Taille maximale d'un ensemble presque verrouillé : au-delà, personne ne le repère. */
internal const val MAX_LOCKED_SET = 5

/** Liste d'entiers sans objet par élément : les graphes ont des dizaines de milliers de liens. */
internal class IntList(capacity: Int = 8) {
    var items = IntArray(capacity)
        private set
    var size = 0
        private set

    operator fun get(i: Int): Int = items[i]
    fun add(v: Int) {
        if (size == items.size) items = items.copyOf(size * 2)
        items[size++] = v
    }
}

/**
 * Les chaînes d'inférences, toutes issues d'un même graphe (CoachChains.swift).
 *
 * Un maillon est un chiffre dans une case ou un groupe de cases ; il est VRAI si le chiffre est dans l'une d'elles.
 * - lien fort A = B : si A est faux, B est vrai ;
 * - lien faible A – B : si A est vrai, B est faux.
 * Chaque lien est une implication prouvée par une seule règle visible (une case, une unité, un ensemble presque verrouillé
 * ou un rectangle) : toute chaîne trouvée est donc une preuve, quels que soient les liens empruntés.
 *
 * L'ordre des nœuds, des liens et des raisons décide de la chaîne trouvée : il doit rester celui de Swift.
 */
internal class InferenceGraph(b: CoachBoard, kind: Kind) {
    /** Quels liens admettre. Chaque famille de chaînes a son graphe, le plus petit possible. */
    enum class Kind(val groups: Boolean, val units: Boolean, val cells: Boolean, val sets: Boolean, val rectangles: Boolean) {
        DIGIT(false, true, false, false, false),
        GROUPED_DIGIT(true, true, false, false, false),
        BIVALUE(false, false, true, false, false),
        BASIC(false, true, true, false, false),
        GROUPED(true, true, true, false, false),
        LOCKED_SETS(false, false, true, true, false),
        EVERYTHING(true, true, true, true, false),
        EVERYTHING_AND_RECTANGLES(true, true, true, true, true),
    }

    val nodes = ArrayList<InferenceNode>()
    val reasons = ArrayList<LinkReason>()
    /** Liens forts de chaque nœud : arrivée, raison, arrivée, raison… */
    val strong = ArrayList<IntList>()
    /** Liens faibles du nœud i : `weakTo`, de `weakStart[i]` à `weakStart[i + 1]`. */
    val weakStart: IntArray
    val weakTo: IntArray
    /** Liens faibles à l'intérieur d'une case. */
    val cellWeak = kind.units && kind.cells

    val size: Int get() = nodes.size
    // Les nœuds à plat, pour les recherches en largeur.
    val digit: IntArray
    val lo: LongArray
    val hi: LongArray
    /** Cases vues par toutes celles du nœud. */
    val seenLo: LongArray
    val seenHi: LongArray
    /** La case d'un nœud simple, -1 pour un groupe. */
    val cellOf: IntArray

    private val singles = IntArray(81 * 9) { -1 }
    private val groups = HashMap<InferenceNode, Int>()

    init {
        b.empty.forEachCell { c -> for (d in Sudoku.digits(b.cand[c])) node(d, CellSet.single(c)) }
        if (kind.units) for (u in 0 until 27) for (d in 1..9) unitLinks(b, u, d, kind.groups)
        if (kind.cells) {
            for (c in b.bivalue) {
                val ds = Sudoku.digits(b.cand[c])
                reasons.add(LinkReason.Cell(c))
                connect(node(ds[0], CellSet.single(c)), node(ds[1], CellSet.single(c)), reasons.size - 1)
            }
        }
        if (kind.sets) {
            for (s in b.almostLockedSets) {
                if (s.size < 2) continue
                val ds = Sudoku.digits(s.mask)
                reasons.add(LinkReason.LockedSet(s.cells, ds.asList()))
                val r = reasons.size - 1
                val ends = IntArray(ds.size) { node(ds[it], b.places[ds[it]] and s.cells) }
                for (i in ends.indices) for (j in i + 1 until ends.size) connect(ends[i], ends[j], r)
            }
        }
        if (kind.rectangles) {
            for (o in b.openRectangles()) {
                val extra = Sudoku.digits(b.union(o.cells) and (Sudoku.bit(o.a) or Sudoku.bit(o.b)).inv())
                if (extra.size != 2) continue
                val cells = CellSet.of(o.cells)
                reasons.add(LinkReason.Rectangle(cells, listOf(o.a, o.b)))
                connect(node(extra[0], b.places[extra[0]] and cells), node(extra[1], b.places[extra[1]] and cells), reasons.size - 1)
            }
        }

        val n = nodes.size
        digit = IntArray(n) { nodes[it].digit }
        lo = LongArray(n) { nodes[it].cells.lo }
        hi = LongArray(n) { nodes[it].cells.hi }
        cellOf = IntArray(n) { if (nodes[it].isSingle) nodes[it].cells.first else -1 }
        seenLo = LongArray(n)
        seenHi = LongArray(n)
        for (i in 0 until n) { val s = nodes[i].cells.seenByAll; seenLo[i] = s.lo; seenHi[i] = s.hi }

        // Liens faibles : même chiffre, sans case commune, chaque case de l'un voit chaque case de l'autre.
        val byDigit = Array(10) { IntList(64) }
        for (i in 0 until n) byDigit[digit[i]].add(i)
        val to = IntList(n * 8 + 8)
        weakStart = IntArray(n + 1)
        for (i in 0 until n) {
            weakStart[i] = to.size
            val list = byDigit[digit[i]]
            for (k in 0 until list.size) {
                val j = list[k]
                if ((lo[j] and seenLo[i].inv()) or (hi[j] and seenHi[i].inv()) == 0L) to.add(j)
            }
            val c = cellOf[i]
            if (cellWeak && c >= 0) for (d in Sudoku.digits(b.cand[c])) if (d != digit[i]) to.add(singles[c * 9 + d - 1])
        }
        weakStart[n] = to.size
        weakTo = to.items
    }

    /** Dans cette unité, deux maillons qui couvrent à eux deux toutes les places du chiffre. */
    private fun unitLinks(b: CoachBoard, u: Int, d: Int, withGroups: Boolean) {
        val spots = b.inUnit(u, d)
        val count = spots.count
        if (count < 2 || (!withGroups && count > 2)) return
        val members = ArrayList<CellSet>(15)
        spots.forEachCell { members.add(CellSet.single(it)) }
        if (withGroups) {
            for (crossing in if (u < 18) 18 until 27 else 0 until 18) {
                val group = spots and CellSet.units[crossing]
                if (group.count >= 2 && group != spots) members.add(group)
            }
        }
        var reason = -1
        for (i in members.indices) for (j in i + 1 until members.size) {
            val x = members[i]
            val y = members[j]
            if ((x.lo or y.lo) != spots.lo || (x.hi or y.hi) != spots.hi) continue
            if (reason < 0) { reasons.add(LinkReason.Zone(u)); reason = reasons.size - 1 }
            connect(node(d, x), node(d, y), reason)
        }
    }

    private fun node(d: Int, cells: CellSet): Int {
        val single = if (cells.count == 1) cells.first * 9 + d - 1 else -1
        val known = if (single >= 0) singles[single] else groups[InferenceNode(d, cells)] ?: -1
        if (known >= 0) return known
        val n = InferenceNode(d, cells)
        nodes.add(n)
        strong.add(IntList(4))
        if (single >= 0) singles[single] = nodes.size - 1 else groups[n] = nodes.size - 1
        return nodes.size - 1
    }

    private fun connect(a: Int, b: Int, reason: Int) {
        // Un même lien peut avoir plusieurs raisons : la première, la plus simple, suffit.
        if (a == b || strongReason(a, b) >= 0) return
        strong[a].add(b); strong[a].add(reason)
        strong[b].add(a); strong[b].add(reason)
    }

    /** La raison du lien fort de `a` vers `b`, ou -1. */
    private fun strongReason(a: Int, b: Int): Int {
        val list = strong[a]
        for (k in 0 until list.size step 2) if (list[k] == b) return list[k + 1]
        return -1
    }

    fun find(d: Int, cell: Int): Int = singles[cell * 9 + d - 1]

    /** Les liens d'un chemin d'états (`nœud * 2 + 1` = vrai). */
    fun links(states: List<Int>): List<InferenceLink> = (0 until states.size - 1).map { i ->
        val a = states[i] / 2
        val b = states[i + 1] / 2
        val isStrong = states[i] % 2 == 0
        InferenceLink(nodes[a], nodes[b], isStrong, if (isStrong) reasons[strongReason(a, b)] else weakReason(nodes[a], nodes[b]))
    }
}

/** Pourquoi `a` et `b` s'excluent. */
private fun weakReason(a: InferenceNode, b: InferenceNode): LinkReason {
    if (a.digit != b.digit) return LinkReason.Cell(a.cells.first)
    val u = (a.cells or b.cells).firstCommonUnit
    return if (u >= 0) LinkReason.Zone(u) else LinkReason.Sight
}

/** Le chemin qui mène à `end`, du départ à l'arrivée. */
private fun path(parent: IntArray, end: Int): List<Int> {
    val states = ArrayList<Int>()
    var t = end
    while (t >= 0) { states.add(t); t = parent[t] }
    states.reverse()
    return states
}

/** Un ensemble presque verrouillé : N cases d'une même unité, N + 1 chiffres. */
internal class LockedSet(val cells: CellSet, val mask: Int) {
    val size = cells.count
    private var seen: LongArray? = null

    /** Pour chaque chiffre d (indices 2d et 2d + 1) : les cases qui voient toutes ses places dans l'ensemble. */
    fun seen(b: CoachBoard): LongArray = seen ?: LongArray(20).also { out ->
        for (d in Sudoku.digits(mask)) {
            val s = (b.places[d] and cells).seenByAll
            out[2 * d] = s.lo
            out[2 * d + 1] = s.hi
        }
        seen = out
    }
}

/** Les ensembles presque verrouillés, du plus petit au plus grand. */
internal fun CoachBoard.lockedSets(upTo: Int): List<LockedSet> {
    val out = ArrayList<LockedSet>()
    val known = HashSet<CellSet>()
    val free = IntArray(9)
    val idx = IntArray(upTo)
    for (n in 1..upTo) for (u in 0 until 27) {
        var count = 0
        for (c in Sudoku.units[u]) if (values[c] == 0 && popcount(cand[c]) <= n + 1) free[count++] = c
        if (count < n) continue
        // Combinaisons de n cases, dans le même ordre que `combinations`, sans créer de liste.
        for (i in 0 until n) idx[i] = i
        while (true) {
            var mask = 0
            for (i in 0 until n) mask = mask or cand[free[idx[i]]]
            if (popcount(mask) == n + 1) {
                var lo = 0L
                var hi = 0L
                for (i in 0 until n) { val c = free[idx[i]]; if (c < 64) lo = lo or (1L shl c) else hi = hi or (1L shl (c - 64)) }
                val cells = CellSet(lo, hi)
                if (known.add(cells)) out.add(LockedSet(cells, mask))
            }
            var i = n - 1
            while (i >= 0 && idx[i] == count - n + i) i--
            if (i < 0) break
            idx[i]++
            for (j in i + 1 until n) idx[j] = idx[j - 1] + 1
        }
    }
    return out
}

// --- Ce qu'une chaîne prouve ---

/** « A ou Z est vrai » : tout candidat incompatible avec les deux est faux. */
private fun CoachBoard.incompatible(a: InferenceNode, z: InferenceNode): List<CandidateRef> {
    if (a.digit == z.digit) return refs(places[a.digit] and (a.cells or z.cells).seenByAll, a.digit)
    if (a.isSingle && a.cells == z.cells) {
        return refs(a.cells.cells, Sudoku.bit(a.digit).inv() and Sudoku.bit(z.digit).inv())
    }
    val out = ArrayList<CandidateRef>()
    for (turn in 0..1) {
        // Si x est vrai, sa case est prise ; si y est vrai, il exclut son chiffre de cette case.
        val x = if (turn == 0) a else z
        val y = if (turn == 0) z else a
        if (!x.isSingle) continue
        val c = x.cells.first
        if (cand[c] and Sudoku.bit(y.digit) != 0 && y.cells.isSubsetOf(CellSet.peers[c])) out.add(CandidateRef(c, y.digit))
    }
    return out
}

/** Même question que `incompatible`, en oui ou non et sans rien allouer (posée des centaines de milliers de fois). */
private fun CoachBoard.excludesSomething(g: InferenceGraph, a: Int, z: Int): Boolean {
    val da = g.digit[a]
    val dz = g.digit[z]
    if (da == dz) {
        val p = places[da]
        return (p.lo and g.seenLo[a] and g.seenLo[z]) or (p.hi and g.seenHi[a] and g.seenHi[z]) != 0L
    }
    val ca = g.cellOf[a]
    val cz = g.cellOf[z]
    if (ca >= 0 && ca == cz) return cand[ca] and (Sudoku.bit(da) or Sudoku.bit(dz)).inv() != 0
    if (ca >= 0 && cand[ca] and Sudoku.bit(dz) != 0 && (g.lo[z] and g.seenLo[a].inv()) or (g.hi[z] and g.seenHi[a].inv()) == 0L) return true
    return cz >= 0 && cand[cz] and Sudoku.bit(da) != 0 && (g.lo[a] and g.seenLo[z].inv()) or (g.hi[a] and g.seenHi[z].inv()) == 0L
}

/**
 * Dans une boucle, tous les liens comptent : chaque lien faible est « l'un ou l'autre, exactement »,
 * et chaque ensemble traversé contient tous ses autres chiffres.
 */
private fun CoachBoard.ringEliminations(links: List<InferenceLink>): List<CandidateRef> {
    val out = LinkedHashSet<CandidateRef>()
    for (l in links) {
        if (!l.isStrong) out.addAll(incompatible(l.from, l.to))
        val reason = l.reason
        if (l.isStrong && reason is LinkReason.LockedSet) {
            for (d in reason.digits) {
                if (d != l.from.digit && d != l.to.digit) out.addAll(refs(places[d] and (places[d] and reason.cells).seenByAll, d))
            }
        }
    }
    return out.toList()
}

// --- Recherche ---

/** La chaîne la plus courte de ce graphe qui sert à quelque chose, si elle porte le nom demandé. */
internal fun CoachBoard.chain(kind: InferenceGraph.Kind, only: Tactic, maxNodes: Int = 24): CoachStep? {
    val g = graph(kind)
    val n = g.size
    val dist = IntArray(n * 2)
    val parent = IntArray(n * 2)
    val queue = IntArray(n * 2)
    var size = 0
    var bestLinks: List<InferenceLink>? = null
    var bestElim: List<CandidateRef> = emptyList()
    var bestPlacement: Placement? = null
    var bestRing = false
    var bestLength = maxNodes + 1
    // Un rectangle conclut parfois avec un seul lien ; ailleurs, un lien seul n'apprend rien de neuf.
    val minNodes = if (only == Tactic.RECTANGLE_AIC) 2 else 4

    for (a in 0 until n) {
        if (g.strong[a].size == 0) continue
        for (q in 0 until size) dist[queue[q]] = 0
        size = 0
        val start = a * 2
        dist[start] = 1
        parent[start] = -1
        queue[size++] = start
        var head = 0
        val firstCell = g.cellOf[a]
        while (head < size) {
            val s = queue[head++]
            val node = s / 2
            val length = dist[s]
            if (s % 2 == 1 && length >= minNodes) {
                val closes = node != a && if (g.digit[a] == g.digit[node]) {
                    (g.lo[node] and g.seenLo[a].inv()) or (g.hi[node] and g.seenHi[a].inv()) == 0L
                } else {
                    g.cellWeak && firstCell >= 0 && firstCell == g.cellOf[node]
                }
                val proven = node == a && firstCell >= 0
                if (closes || proven || excludesSomething(g, a, node)) {
                    val first = g.nodes[a]
                    val last = g.nodes[node]
                    var links = g.links(path(parent, s))
                    if (closes) links = links + InferenceLink(last, first, false, weakReason(last, first))
                    val elim = if (closes) ringEliminations(links) else if (proven) emptyList() else incompatible(first, last)
                    if ((proven || elim.isNotEmpty()) && chainName(links, closes) == only) {
                        bestLinks = links
                        bestElim = elim
                        bestPlacement = if (proven) Placement(firstCell, first.digit) else null
                        bestRing = closes
                        bestLength = length
                        break
                    }
                }
            }
            if (length + 1 >= bestLength) continue
            if (s % 2 == 0) {
                val edges = g.strong[node]
                for (k in 0 until edges.size step 2) {
                    val next = edges[k] * 2 + 1
                    if (dist[next] == 0) { dist[next] = length + 1; parent[next] = s; queue[size++] = next }
                }
            } else {
                for (k in g.weakStart[node] until g.weakStart[node + 1]) {
                    val next = g.weakTo[k] * 2
                    if (dist[next] == 0) { dist[next] = length + 1; parent[next] = s; queue[size++] = next }
                }
            }
        }
    }
    return chainStep(only, bestLinks ?: return null, bestElim, bestPlacement, bestRing)
}

/** Le nom d'une chaîne se lit dans ses liens. */
internal fun chainName(links: List<InferenceLink>, ring: Boolean): Tactic {
    var strong = 0
    var sets = 0
    var cellLinks = 0
    var setCells = 0
    var rows = 0
    var cols = 0
    var boxes = 0
    // Rectangle vide : un bloc dont les places forment une croix.
    var cross = false
    var sameDigitWeak = true
    var firstWeak: InferenceLink? = null
    for (l in links) {
        if (!l.isStrong) {
            if (firstWeak == null) firstWeak = l
            if (l.from.digit != l.to.digit) sameDigitWeak = false
            continue
        }
        strong++
        when (val r = l.reason) {
            is LinkReason.Rectangle -> return Tactic.RECTANGLE_AIC
            is LinkReason.LockedSet -> { sets++; setCells += r.cells.count }
            is LinkReason.Cell -> { cellLinks++; setCells++ }
            is LinkReason.Zone -> when {
                r.unit < 9 -> rows++
                r.unit < 18 -> cols++
                else -> { boxes++; if (!l.from.isSingle || !l.to.isSingle) cross = true }
            }
            LinkReason.Sight -> {}
        }
    }
    if (sets > 0) {
        if (sets + cellLinks != strong || !sameDigitWeak) return Tactic.ALS_AIC
        return when (strong) {
            2 -> if (setCells == 4) Tactic.WXYZ_WING else Tactic.ALS_XZ
            3 -> Tactic.ALS_XY_WING
            else -> Tactic.ALS_CHAIN
        }
    }
    val oneDigit = links.all { it.from.digit == links[0].from.digit && it.to.digit == links[0].from.digit }
    val grouped = links.any { !it.from.isSingle || !it.to.isSingle }
    if (oneDigit) {
        // Rectangle vide : cette croix, et une ligne où le chiffre n'a que deux places.
        if (grouped) return if (strong == 2 && boxes == 1 && cross && !ring) Tactic.EMPTY_RECTANGLE else Tactic.GROUPED_X_CHAIN
        if (strong == 2 && !ring) {
            /** Les deux maillons reliés par le lien faible partagent-ils une unité de ce genre ? */
            val shared = firstWeak?.let { (it.from.cells or it.to.cells).commonUnits } ?: emptyList()
            if ((rows == 2 && shared.any { it in 9 until 18 }) || (cols == 2 && shared.any { it < 9 })) return Tactic.SKYSCRAPER
            if (rows == 1 && cols == 1 && shared.any { it >= 18 }) return Tactic.TWO_STRING_KITE
            return Tactic.CRANE
        }
        return Tactic.X_CHAIN
    }
    if (grouped) return Tactic.GROUPED_AIC
    return if (cellLinks == strong && sameDigitWeak) Tactic.XY_CHAIN else Tactic.AIC
}

// --- ALS-XZ ---

/** Deux ensembles presque verrouillés (dont une case à deux candidats au besoin) qui totalisent ce nombre de cases. */
internal fun CoachBoard.alsXZ(totals: IntProgression, tactic: Tactic): CoachStep? {
    val bySize = Array(MAX_LOCKED_SET + 1) { ArrayList<LockedSet>() }
    for (s in almostLockedSets) bySize[s.size].add(s)
    for (total in totals) for (small in 1..total / 2) {
        val large = total - small
        if (large > MAX_LOCKED_SET) continue
        val left = bySize[small]
        val right = bySize[large]
        for (i in left.indices) {
            val a = left[i]
            val seenA = a.seen(this)
            for (j in (if (small == large) i + 1 else 0) until right.size) {
                val b = right[j]
                val common = a.mask and b.mask
                if (popcount(common) < 2 || (a.cells.lo and b.cells.lo) or (a.cells.hi and b.cells.hi) != 0L) continue
                // Chiffres « restreints » : jamais dans les deux ensembles à la fois.
                var restricted = 0
                var m = common
                while (m != 0) {
                    val d = lowestDigit(m)
                    val p = places[d]
                    if ((p.lo and b.cells.lo and seenA[2 * d].inv()) or (p.hi and b.cells.hi and seenA[2 * d + 1].inv()) == 0L) restricted = restricted or Sudoku.bit(d)
                    m = m and (m - 1)
                }
                if (restricted == 0) continue
                val seenB = b.seen(this)
                for (x in Sudoku.digits(restricted)) for (z in Sudoku.digits(common)) {
                    if (z == x) continue
                    val ring = restricted and Sudoku.bit(z) != 0
                    val open = CellSet(places[z].lo and seenA[2 * z] and seenB[2 * z], places[z].hi and seenA[2 * z + 1] and seenB[2 * z + 1])
                    if (!ring && open.isEmpty) continue
                    val za = InferenceNode(z, places[z] and a.cells)
                    val xa = InferenceNode(x, places[x] and a.cells)
                    val xb = InferenceNode(x, places[x] and b.cells)
                    val zb = InferenceNode(z, places[z] and b.cells)
                    val links = arrayListOf(
                        InferenceLink(za, xa, true, inside(a)),
                        InferenceLink(xa, xb, false, weakReason(xa, xb)),
                        InferenceLink(xb, zb, true, inside(b)),
                    )
                    if (ring) links.add(InferenceLink(zb, za, false, weakReason(zb, za)))
                    val elim = if (ring) ringEliminations(links) else refs(open, z)
                    if (elim.isNotEmpty()) return chainStep(tactic, links, elim, null, ring)
                }
            }
        }
    }
    return null
}

private fun inside(s: LockedSet): LinkReason =
    if (s.size == 1) LinkReason.Cell(s.cells.first) else LinkReason.LockedSet(s.cells, digitList(s.mask))

// --- Explication d'une chaîne ---

/** Une phrase par lien, qui se lit comme un raisonnement : « si … n'est pas là, alors … ». */
private fun sentence(l: InferenceLink): Say {
    val from = Digit(l.from.digit)
    val to = Digit(l.to.digit)
    val r = l.reason
    if (l.isStrong) {
        when (r) {
            is LinkReason.Cell -> return Say("Sans le %1\$@, la case %2\$@ n'a plus qu'un candidat : elle prend le %3\$@.", from, Cell(r.cell), to)
            is LinkReason.Zone -> return Say("Dans %2\$@, le %1\$@ n'a alors plus qu'un endroit possible : %3\$@ est vrai.", to, Zone(r.unit), Node(l.to))
            is LinkReason.LockedSet ->
                return Say("Les %1\$@ cases %2\$@ se partagent les chiffres %3\$@. Sans le %4\$@, il reste autant de chiffres que de cases : elles les prennent tous, donc aussi le %5\$@.", Count(r.cells.count), Cells(r.cells.cells), Digits(r.digits), from, to)
            is LinkReason.Rectangle ->
                return Say("Le rectangle %1\$@ ne doit pas contenir seulement %2\$@, sinon la grille aurait deux solutions. Sans le %3\$@, c'est donc que %4\$@ est vrai.", Cells(r.cells.cells), Digits(r.digits), from, Node(l.to))
            LinkReason.Sight -> {}
        }
    }
    if (r is LinkReason.Cell) return Say("La case %1\$@ est donc prise par le %2\$@ : le %3\$@ n'y est pas.", Cell(r.cell), from, to)
    if (r is LinkReason.Zone) return Say("Il ne peut pas y avoir deux %1\$@ dans %2\$@ : %3\$@ est donc faux.", from, Zone(r.unit), Node(l.to))
    return Say("%1\$@ voit %2\$@ : le %3\$@ ne peut pas être aux deux endroits, donc %2\$@ est faux.", Node(l.from), Node(l.to), from)
}

/** Surlignage au moment du lien `k` : ce qui est établi jusqu'ici, et la zone qui justifie le lien. */
private fun paint(links: List<InferenceLink>, k: Int): Paint {
    val on = LinkedHashSet<CandidateRef>()
    val off = LinkedHashSet<CandidateRef>()
    val shown = links.subList(0, k + 1).toList()
    for (l in shown) {
        (if (l.isStrong) off else on).addAll(l.from.candidates)
        (if (l.isStrong) on else off).addAll(l.to.candidates)
    }
    val l = links[k]
    val cells = when (val r = l.reason) {
        is LinkReason.LockedSet -> r.cells
        is LinkReason.Rectangle -> r.cells
        else -> l.from.cells or l.to.cells
    }
    val units = (l.reason as? LinkReason.Zone)?.let { listOf(it.unit) } ?: emptyList()
    return Paint(units = units, cells = cells.cells, on = on.toList(), off = off.toList(), links = shown)
}

private fun beats(links: List<InferenceLink>): List<Beat> =
    links.mapIndexed { i, l -> Beat(Beat.Role.WHY, listOf(sentence(l)), paint(links, i)) }

private fun chainStep(tactic: Tactic, links: List<InferenceLink>, elim: List<CandidateRef>, placement: Placement?, ring: Boolean): CoachStep {
    val first = links[0].from
    val last = if (ring) links[links.size - 2].to else links[links.size - 1].to
    val strong = links.filter { it.isStrong }
    // Vue d'ensemble : maillons de départ et d'arrivée de chaque lien fort, en deux couleurs.
    val whole = Paint(
        cells = links.fold(CellSet.EMPTY) { set, l ->
            when (val r = l.reason) {
                is LinkReason.LockedSet -> set or r.cells
                is LinkReason.Rectangle -> set or r.cells
                else -> set or l.from.cells or l.to.cells
            }
        }.cells,
        on = strong.flatMap { it.to.candidates }.distinct(),
        off = strong.flatMap { it.from.candidates }.distinct(),
        links = links,
    )
    val opening = Paint(cells = first.cells.cells, off = first.candidates)
    val all = listOf(Beat(Beat.Role.LOOK, listOf(intro(tactic, links), Say("Pars de ce point : que se passe-t-il si %1\$@ est faux ?", Node(first))), opening)) + beats(links)

    val end = ArrayList<Say>()
    if (ring) {
        end.add(Say("La chaîne revient à son point de départ : c'est une boucle. Dans chaque lien, exactement un des deux maillons est vrai, même si on ne sait pas encore lequel."))
        end.add(Say("Tout candidat qui gêne les deux maillons d'un même lien est donc impossible."))
        if (links.any { it.reason is LinkReason.LockedSet }) {
            end.add(Say("Les ensembles traversés gardent aussi tous leurs autres chiffres : ces chiffres sont exclus des cases qui voient toutes leurs places."))
        }
    } else if (placement != null || first == last) {
        end.add(Say("Supposer que %1\$@ est faux oblige à ce qu'il soit vrai : c'est impossible, donc il est vrai.", Node(first)))
    } else {
        end.add(Say("Donc si %1\$@ est faux, %2\$@ est vrai : l'un des deux est toujours vrai.", Node(first), Node(last)))
        end.addAll(consequence(first, last, elim))
    }
    val step = CoachStep(tactic, listOfNotNull(placement), elim, all, whole, end)
    step.links = links
    step.isRing = ring
    return step
}

/** Pourquoi « l'un des deux est vrai » exclut ces candidats-là. */
private fun consequence(a: InferenceNode, z: InferenceNode, elim: List<CandidateRef>): List<Say> {
    if (a.digit == z.digit) return listOf(Say("Une case qui voit ces deux endroits à la fois ne peut donc pas contenir le %1\$@.", Digit(a.digit)))
    if (a.cells == z.cells) return listOf(Say("La case %1\$@ prendra donc l'un de ces deux chiffres : ses autres candidats sont impossibles.", Cell(a.cells.first)))
    return elim.map { e ->
        val startsHere = a.isSingle && a.cells.first == e.cell
        val own = if (startsHere) a else z
        val other = if (startsHere) z else a
        Say("En %1\$@, le %2\$@ est donc impossible : soit la case est prise par le %3\$@, soit %4\$@ l'exclut.", Cell(e.cell), Digit(e.digit), Digit(own.digit), Node(other))
    }
}

/** Ce que le joueur doit repérer, technique par technique. */
private fun intro(t: Tactic, links: List<InferenceLink>): Say {
    val d = Digit(links[0].from.digit)
    val units = Zones(links.mapNotNull { l -> if (l.isStrong) (l.reason as? LinkReason.Zone)?.unit else null })
    return when (t) {
        Tactic.SKYSCRAPER -> Say("Ne regarde que le %1\$@. Il n'a que deux places dans %2\$@, et deux de ces places sont alignées : c'est la base du gratte-ciel.", d, units)
        Tactic.TWO_STRING_KITE -> Say("Ne regarde que le %1\$@. Il n'a que deux places dans %2\$@, et une place de chaque se retrouve dans le même bloc : ce sont les deux cordes du cerf-volant.", d, units)
        Tactic.CRANE -> Say("Ne regarde que le %1\$@. Il n'a que deux places dans %2\$@, et deux de ces places se voient.", d, units)
        Tactic.EMPTY_RECTANGLE -> Say("Ne regarde que le %1\$@. Dans un des blocs, ses places tiennent sur une ligne et une colonne qui se croisent. Regarde %2\$@.", d, units)
        Tactic.X_CHAIN -> Say("Ne regarde que le %1\$@, et suis les lignes, colonnes et blocs où il n'a que deux places.", d)
        Tactic.GROUPED_X_CHAIN -> Say("Ne regarde que le %1\$@. Ses places peuvent aller par groupes de deux ou trois cases alignées dans un bloc : on les traite comme une seule.", d)
        Tactic.XY_CHAIN -> Say("Suis des cases à deux candidats : chacune partage un chiffre avec la suivante, et la voit.")
        Tactic.WXYZ_WING, Tactic.ALS_XZ -> Say("Repère deux ensembles de cases où il y a juste un chiffre de plus que de cases. On les appelle « presque verrouillés » : retire un chiffre, et tous les autres sont fixés.")
        Tactic.ALS_XY_WING, Tactic.ALS_CHAIN -> Say("Suis des ensembles « presque verrouillés » : des cases avec juste un chiffre de plus que de cases. Retire un chiffre à l'un, et tous ses autres chiffres sont fixés.")
        Tactic.ALS_AIC -> Say("Suis une chaîne qui passe par un ensemble « presque verrouillé » : des cases avec juste un chiffre de plus que de cases.")
        Tactic.RECTANGLE_AIC -> Say("Suis une chaîne qui passe par un rectangle : ses quatre cases ne peuvent pas contenir seulement deux chiffres, car la grille n'a qu'une solution.")
        Tactic.GROUPED_AIC -> Say("Suis une chaîne de « soit l'un, soit l'autre ». Un maillon peut être un groupe de cases alignées dans un bloc.")
        else -> Say("Suis une chaîne de « soit l'un, soit l'autre » : un chiffre qui n'a que deux places dans une ligne, une colonne ou un bloc, ou une case à deux candidats.")
    }
}

// --- Chaînes forcées ---

/** Les conséquences d'un candidat supposé vrai : distance (0 = pas atteint) et état précédent de chaque état. */
private class Tree(val dist: IntArray, val parent: IntArray)

/** Un départ (au moins deux possibilités) : les candidats d'une case, ou les places d'un chiffre dans une unité (`cell` = -1). */
private class Start(val options: IntArray, val cell: Int, val unit: Int, val digit: Int)

/** Un motif « l'un de ces candidats est vrai » dont toutes les possibilités (`options`) excluent `target`. */
private class Motif(val tactic: Tactic, val cost: Int, val options: IntArray, val target: Int, val look: List<Say>, val paint: Paint)

/**
 * Toutes les possibilités d'une case (ou d'un chiffre dans une unité) mènent à la même conclusion.
 * Ou bien une seule possibilité mène à deux conclusions contraires : elle est fausse.
 */
internal fun CoachBoard.forcing(only: Tactic?): CoachStep? {
    val g = graph(InferenceGraph.Kind.EVERYTHING)
    val n = g.size
    val queue = IntArray(n * 2)
    // Les nœuds simples viennent en tête, un par candidat : ce sont aussi les seules conclusions possibles.
    var singles = 0
    while (singles < n && g.cellOf[singles] >= 0) singles++
    val trees = Array(singles) { a -> consequences(g, a, queue) }

    fun branch(start: Int, end: Int): List<InferenceLink> = g.links(path(trees[start].parent, end))

    val starts = ArrayList<Start>()
    for (c in empty.cells) {
        if (popcount(cand[c]) > 1) starts.add(Start(Sudoku.digits(cand[c]).let { ds -> IntArray(ds.size) { g.find(ds[it], c) } }, c, 0, 0))
    }
    for (u in 0 until 27) for (d in 1..9) {
        val spots = inUnit(u, d).cells
        if (spots.size >= 2) starts.add(Start(IntArray(spots.size) { g.find(d, spots[it]) }, -1, u, d))
    }

    /** Une fleur : chaque candidat de la tige mène à la conclusion par un seul ensemble. */
    fun isBlossom(options: IntArray, target: Int): Boolean = options.all { o ->
        val b = branch(o, target)
        b.size == 3 && b[1].isStrong && (b[1].reason is LinkReason.LockedSet || b[1].reason is LinkReason.Cell) &&
            b[0].from.digit == b[0].to.digit && b[2].from.digit == b[2].to.digit
    }

    var best: Start? = null
    var bestTactic = Tactic.CELL_FORCING_CHAIN
    var bestTarget = 0
    var bestCost = Int.MAX_VALUE
    val motifOnly = only == Tactic.KRAKEN_FISH || only == Tactic.TRIDAGON_CHAIN
    if (!motifOnly) for (s in starts) for (state in 0 until singles * 2) {
        if (state % 2 == 0 && state / 2 in s.options) continue
        var cost = 0
        var reached = true
        for (o in s.options) {
            val dist = trees[o].dist[state]
            if (dist == 0) { reached = false; break }
            cost += dist
        }
        if (!reached || cost >= bestCost) continue
        var tactic = if (s.cell >= 0) Tactic.CELL_FORCING_CHAIN else Tactic.UNIT_FORCING_CHAIN
        if (s.cell >= 0 && state % 2 == 0 && cost == s.options.size * 4 && isBlossom(s.options, state)) tactic = Tactic.DEATH_BLOSSOM
        if (only != null && only != tactic) continue
        best = s
        bestTactic = tactic
        bestTarget = state
        bestCost = cost
    }
    // Motifs « l'un de ces candidats est vrai » : nageoires d'un poisson, gardiens d'un tridagone.
    var motif: Motif? = null
    /** Longueur totale des chemins qui excluent `target`, ou `Int.MAX_VALUE` si une possibilité ne l'exclut pas. */
    fun reach(options: IntArray, target: Int): Int {
        var cost = 0
        for (o in options) { val k = trees[o].dist[target * 2]; if (k == 0) return Int.MAX_VALUE; cost += k }
        return cost
    }
    if (only == null || only == Tactic.TRIDAGON_CHAIN) {
        for (t in tridagons(limit = 4)) {
            val extra = refs(t.guards, t.mask.inv())
            if (extra.size > 5) continue
            val options = IntArray(extra.size) { g.find(extra[it].digit, extra[it].cell) }
            for (node in 0 until singles) {
                if (node in options) continue
                val cost = reach(options, node)
                if (cost >= (motif?.cost ?: Int.MAX_VALUE)) continue
                motif = Motif(Tactic.TRIDAGON_CHAIN, cost, options, node,
                    tridagonLook(t) + listOf(tridagonRule, Say("L'un des candidats en plus est donc vrai. Essaie-les tous.")),
                    Paint(cells = t.cells, on = refs(t.cells, t.mask), off = refs(t.guards, t.mask.inv())))
            }
        }
    }
    if (only == null || only == Tactic.KRAKEN_FISH) krakenFish(g, motif, ::reach)?.let { motif = it }

    // Une seule hypothèse, deux conclusions contraires.
    var clashCost = Int.MAX_VALUE
    var clashStart = -1
    var clashNode = -1
    if (only == null || only == Tactic.CONTRADICTION_CHAIN) {
        for (a in 0 until singles) {
            val dist = trees[a].dist
            for (m in 0 until n) {
                val no = dist[m * 2]
                val yes = dist[m * 2 + 1]
                if (no > 0 && yes > 0 && no + yes < clashCost) { clashCost = no + yes; clashStart = a; clashNode = m }
            }
        }
    }

    val m = motif
    if (m != null && (m.tactic == only || (m.cost < bestCost && m.cost < clashCost))) {
        val target = g.nodes[m.target]
        return forcingStep(m.tactic, m.options.map { branch(it, m.target * 2) }, eliminations = target.candidates, placements = emptyList(),
            look = m.look, openings = m.options.map { Say("Si %1\$@ est vrai :", Node(g.nodes[it])) },
            end = Say("Toutes les possibilités mènent à la même conclusion : %1\$@ est faux.", Node(target)), start = m.paint)
    }
    if (clashStart >= 0 && (only == Tactic.CONTRADICTION_CHAIN || clashCost < bestCost)) {
        val assumed = g.nodes[clashStart]
        return forcingStep(Tactic.CONTRADICTION_CHAIN, listOf(branch(clashStart, clashNode * 2 + 1), branch(clashStart, clashNode * 2)),
            eliminations = assumed.candidates, placements = emptyList(),
            look = listOf(Say("Essaie %1\$@ : on va montrer que c'est impossible.", Node(assumed))),
            openings = listOf(Say("Première conséquence, si %1\$@ est vrai :", Node(assumed)), Say("Seconde conséquence, toujours si %1\$@ est vrai :", Node(assumed))),
            end = Say("%1\$@ serait à la fois vrai et faux : c'est impossible. L'hypothèse de départ est donc fausse.", Node(g.nodes[clashNode])),
            start = Paint(cells = assumed.cells.cells, on = assumed.candidates))
    }
    if (best == null) return null
    val target = g.nodes[bestTarget / 2]
    val isTrue = bestTarget % 2 == 1
    val options = best.options.map { g.nodes[it] }
    val cells = options.map { it.cells.first }
    val look = when {
        best.cell < 0 -> Say("Dans %1\$@, le %2\$@ est forcément dans l'une de ces cases : %3\$@. Essaie-les toutes.", Zone(best.unit), Digit(best.digit), Cells(cells))
        bestTactic == Tactic.DEATH_BLOSSOM -> Say("La case %1\$@ est la tige : ses candidats sont %2\$@. Chacun d'eux touche un ensemble « presque verrouillé », un pétale.", Cell(best.cell), Digits(digitList(cand[best.cell])))
        else -> Say("La case %1\$@ contient forcément l'un de ces chiffres : %2\$@. Essaie-les tous.", Cell(best.cell), Digits(digitList(cand[best.cell])))
    }
    return forcingStep(bestTactic, best.options.map { branch(it, bestTarget) },
        eliminations = if (isTrue) emptyList() else target.candidates,
        placements = if (isTrue) listOf(Placement(target.cells.first, target.digit)) else emptyList(),
        look = listOf(look), openings = options.map { Say("Si %1\$@ est vrai :", Node(it)) },
        end = if (isTrue) Say("Toutes les possibilités mènent à la même conclusion : %1\$@ est vrai.", Node(target))
        else Say("Toutes les possibilités mènent à la même conclusion : %1\$@ est faux.", Node(target)),
        start = Paint(units = if (best.cell < 0) listOf(best.unit) else emptyList(), cells = cells.distinct(), on = options.flatMap { it.candidates }))
}

/**
 * Poisson Kraken : sans ses nageoires, le motif retire un candidat ; chaque nageoire, si elle est vraie, le retire aussi.
 * Rend le meilleur motif s'il coûte moins que `known`, sinon `null`.
 */
private inline fun CoachBoard.krakenFish(g: InferenceGraph, known: Motif?, reach: (IntArray, Int) -> Int): Motif? {
    var bestCost = known?.cost ?: Int.MAX_VALUE
    var best: Motif? = null
    for (size in 2..3) for (d in 1..9) for (turn in 0..1) {
        val lines = (9 * turn until 9 * turn + 9).filter { inUnit(it, d).count in 2..size + 2 }
        val columns = (9 - 9 * turn until 18 - 9 * turn).filter { !inUnit(it, d).isEmpty }
        if (lines.size < size || columns.size <= size) continue
        val covers = Covers(columns, size)
        for (combo in combinations(lines, size)) {
            val cells = combo.fold(CellSet.EMPTY) { acc, u -> acc or inUnit(u, d) }
            for (k in 0 until covers.size) {
                val finLo = cells.lo and covers.lo[k].inv()
                val finHi = cells.hi and covers.hi[k].inv()
                if (java.lang.Long.bitCount(finLo) + java.lang.Long.bitCount(finHi) !in 1..3) continue
                val outLo = places[d].lo and covers.lo[k] and cells.lo.inv()
                val outHi = places[d].hi and covers.hi[k] and cells.hi.inv()
                if (outLo or outHi == 0L) continue
                val fins = CellSet(finLo, finHi)
                val spots = fins.cells
                val options = IntArray(spots.size) { g.find(d, spots[it]) }
                for (x in CellSet(outLo, outHi).cells) {
                    val node = g.find(d, x)
                    val paths = reach(options, node)
                    if (paths == Int.MAX_VALUE || paths + 2 * size >= bestCost) continue
                    bestCost = paths + 2 * size
                    val cover = covers.units(k)
                    val shape = cells - fins
                    best = Motif(Tactic.KRAKEN_FISH, bestCost, options, node,
                        listOf(
                            Say("Ne regarde que le %1\$@. Dans %2\$@, presque toutes ses places tombent dans %3\$@.", Digit(d), Zones(combo), Zones(cover)),
                            Say("Seule exception, la nageoire : %1\$@.", Cells(spots)),
                            Say("Sans la nageoire, le motif est complet et retire le %1\$@ de %2\$@. Reste à voir ce que donne la nageoire.", Digit(d), Cell(x)),
                        ),
                        Paint(units = combo + cover, cells = shape.cells, otherCells = spots, on = refs(shape, d), off = refs(fins, d)))
                }
            }
        }
    }
    return best
}

/** Tout ce qui découle du candidat `a` supposé vrai. `queue` : tableau de travail, au moins deux fois le nombre de nœuds. */
private fun consequences(g: InferenceGraph, a: Int, queue: IntArray): Tree {
    val dist = IntArray(g.size * 2)
    val parent = IntArray(g.size * 2)
    var size = 0
    val start = a * 2 + 1
    dist[start] = 1
    parent[start] = -1
    queue[size++] = start
    var head = 0
    while (head < size) {
        val s = queue[head++]
        val next = dist[s] + 1
        if (s % 2 == 0) {
            val edges = g.strong[s / 2]
            for (k in 0 until edges.size step 2) {
                val t = edges[k] * 2 + 1
                if (dist[t] == 0) { dist[t] = next; parent[t] = s; queue[size++] = t }
            }
        } else {
            for (k in g.weakStart[s / 2] until g.weakStart[s / 2 + 1]) {
                val t = g.weakTo[k] * 2
                if (dist[t] == 0) { dist[t] = next; parent[t] = s; queue[size++] = t }
            }
        }
    }
    return Tree(dist, parent)
}

private fun forcingStep(
    tactic: Tactic, branches: List<List<InferenceLink>>, eliminations: List<CandidateRef>, placements: List<Placement>,
    look: List<Say>, openings: List<Say>, end: Say, start: Paint,
): CoachStep {
    val all = arrayListOf(Beat(Beat.Role.LOOK, look, start))
    branches.forEachIndexed { i, b ->
        if (b.isEmpty()) { // la conclusion est l'une des possibilités de départ
            all.add(Beat(Beat.Role.WHY, listOf(openings[i], Say("C'est directement la conclusion.")), start))
        }
        beats(b).forEachIndexed { k, beat -> all.add(if (k == 0) beat.copy(lines = listOf(openings[i]) + beat.lines) else beat) }
    }
    val step = CoachStep(tactic, placements, eliminations, all, start.copy(links = branches.flatten().distinct()), listOf(end))
    step.branches = branches
    return step
}

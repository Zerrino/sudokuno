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

/** Tout ce qui découle de chaque candidat supposé vrai, par le chemin le plus court. États : `nœud * 2 + 1` = vrai, `nœud * 2` = faux. */
internal class ForcingTrees(b: CoachBoard) {
    val g: InferenceGraph = b.graph(InferenceGraph.Kind.EVERYTHING)
    /** Les nœuds simples viennent en tête, un par candidat : ce sont les seuls départs, et les seules conclusions possibles. */
    val singles: Int
    private val dists: Array<IntArray>
    private val parents: Array<IntArray>

    init {
        var n = 0
        while (n < g.size && g.cellOf[n] >= 0) n++
        singles = n
        parents = Array(n) { IntArray(g.size * 2) }
        val queue = IntArray(g.size * 2)
        dists = Array(n) { a -> consequences(a, parents[a], queue) }
    }

    /** Pour chaque état, sa distance depuis le départ `start` supposé vrai (1 = le départ), ou 0 s'il n'en découle pas. */
    fun dist(start: Int): IntArray = dists[start]

    /** Les liens qui mènent du départ (un nœud, supposé vrai) à cet état. */
    fun branch(start: Int, end: Int): List<InferenceLink> = g.links(path(parents[start], end))

    private fun consequences(a: Int, parent: IntArray, queue: IntArray): IntArray {
        val dist = IntArray(g.size * 2)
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
        return dist
    }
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
internal fun CoachBoard.incompatible(a: InferenceNode, z: InferenceNode): List<CandidateRef> {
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
internal fun CoachBoard.chain(kind: InferenceGraph.Kind, only: Tactic, maxNodes: Int = 24): CoachStep? = chain(kind, listOf(only), maxNodes)

/** La même recherche, si la chaîne porte l'un de ces noms. */
internal fun CoachBoard.chain(kind: InferenceGraph.Kind, names: List<Tactic>, maxNodes: Int = 24): CoachStep? {
    val g = graph(kind)
    val n = g.size
    val dist = IntArray(n * 2)
    val parent = IntArray(n * 2)
    val queue = IntArray(n * 2)
    var size = 0
    var bestTactic = names[0]
    var bestLinks: List<InferenceLink>? = null
    var bestElim: List<CandidateRef> = emptyList()
    var bestPlacement: Placement? = null
    var bestRing = false
    var bestLength = maxNodes + 1
    // Un rectangle conclut parfois avec un seul lien ; ailleurs, un lien seul n'apprend rien de neuf.
    val minNodes = if (names.size == 1 && names[0] == Tactic.RECTANGLE_AIC) 2 else 4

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
                    val name = chainName(links, closes)
                    if ((proven || elim.isNotEmpty()) && name in names) {
                        bestTactic = name
                        bestLinks = fromItsCell(links, name)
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
    return chainStep(bestTactic, bestLinks ?: return null, bestElim, bestPlacement, bestRing)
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
        if (sets + cellLinks != strong || !sameDigitWeak) return (if (ring) null else wing(links)) ?: Tactic.ALS_AIC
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
    if (cellLinks == strong && sameDigitWeak) return Tactic.XY_CHAIN
    return (if (ring) null else wing(links)) ?: Tactic.AIC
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
internal fun sentence(l: InferenceLink): Say {
    val from = Digit(l.from.digit)
    val to = Digit(l.to.digit)
    val r = l.reason
    if (l.isStrong) {
        when (r) {
            is LinkReason.Cell -> return Say("Sans le %1\$@, la case %2\$@ n'a plus qu'un candidat : elle prend le %3\$@.", from, Cell(r.cell), to)
            is LinkReason.Zone -> {
                // Dans un bloc en croix, les deux paquets peuvent partager le croisement : il vient d'être exclu.
                val left = l.to.cells - l.from.cells
                return if (left.count == 1) Say("Dans %2\$@, le %1\$@ n'a alors plus que cette place : %3\$@ est vrai.", to, Zone(r.unit), Node(InferenceNode(l.to.digit, left)))
                else Say("Dans %2\$@, le %1\$@ n'a alors plus que ces places : %3\$@. Il est dans l'une d'elles.", to, Zone(r.unit), Cells(left.cells))
            }
            is LinkReason.LockedSet ->
                return Say("Les %1\$@ cases %2\$@ n'ont que ces chiffres : %3\$@, un de plus que de cases. Sans le %4\$@, il en reste juste assez : elles les prennent tous, donc aussi le %5\$@.", Count(r.cells.count), Cells(r.cells.cells), Digits(r.digits), from, to)
            is LinkReason.Rectangle ->
                return if (l.to.isSingle) Say("Le rectangle %1\$@ ne peut pas se remplir avec %2\$@ seulement, sinon la grille aurait deux solutions. Il n'a que deux chiffres en plus. Sans le %3\$@, il reste l'autre : %4\$@ est vrai.", Cells(r.cells.cells), Digits(r.digits), from, Node(l.to))
                else Say("Le rectangle %1\$@ ne peut pas se remplir avec %2\$@ seulement, sinon la grille aurait deux solutions. Il n'a que deux chiffres en plus. Sans le %3\$@, il reste l'autre, le %4\$@ : au moins une de ces cases l'a, %5\$@.", Cells(r.cells.cells), Digits(r.digits), from, to, Cells(l.to.cells.cells))
            LinkReason.Sight -> {}
        }
    }
    if (r is LinkReason.Cell) return Say("La case %1\$@ est donc prise par le %2\$@ : le %3\$@ n'y est pas.", Cell(r.cell), from, to)
    if (r is LinkReason.Zone) {
        return if (l.to.isSingle) Say("Il ne peut pas y avoir deux %1\$@ dans %2\$@ : %3\$@ est donc faux.", from, Zone(r.unit), Node(l.to))
        else Say("Il ne peut pas y avoir deux %1\$@ dans %2\$@. Aucune de ces cases n'a donc le %1\$@ : %3\$@.", from, Zone(r.unit), Cells(l.to.cells.cells))
    }
    return when {
        l.from.isSingle && l.to.isSingle -> Say("%1\$@ voit %2\$@ : le %3\$@ ne peut pas être aux deux endroits, donc %2\$@ est faux.", Node(l.from), Node(l.to), from)
        l.to.isSingle -> Say("Une de ces cases a le %1\$@ : %2\$@. %3\$@ les voit toutes et ne peut donc pas l'avoir.", from, Cells(l.from.cells.cells), Cell(l.to.cells.first))
        l.from.isSingle -> Say("%1\$@ a le %2\$@ et voit toutes ces cases, qui le perdent : %3\$@.", Cell(l.from.cells.first), from, Cells(l.to.cells.cells))
        else -> Say("Une de ces cases a le %1\$@ : %2\$@. Chacune voit toutes les cases suivantes, qui le perdent donc : %3\$@.", from, Cells(l.from.cells.cells), Cells(l.to.cells.cells))
    }
}

/** Surlignage au moment du lien `k` : ce qui est établi jusqu'ici, et la zone qui justifie le lien. */
private fun paint(links: List<InferenceLink>, k: Int): Paint {
    val on = LinkedHashSet<CandidateRef>()
    val off = LinkedHashSet<CandidateRef>()
    val shown = links.subList(0, k + 1).toList()
    for (l in shown) {
        // Deux ensembles peuvent partager une case : le dernier état établi l'emporte, un candidat n'a jamais deux couleurs.
        val from = l.from.candidates
        val to = l.to.candidates
        val isTrue = if (l.isStrong) to.filter { it !in from } else from.filter { it !in off }
        val isFalse = if (l.isStrong) from else to
        off.removeAll(isTrue.toSet())
        on.removeAll(isFalse.toSet())
        on.addAll(isTrue)
        off.addAll(isFalse)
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

internal fun beats(links: List<InferenceLink>): List<Beat> =
    links.mapIndexed { i, l -> Beat(Beat.Role.WHY, listOf(sentence(l)), paint(links, i)) }

/** Techniques faites de groupes de cases : un sur deux dans la seconde teinte, pour les distinguer. */
private val groupTactics = setOf(Tactic.WXYZ_WING, Tactic.ALS_XZ, Tactic.ALS_XY_WING, Tactic.ALS_W_WING, Tactic.ALS_CHAIN)

private fun CoachBoard.chainStep(tactic: Tactic, links: List<InferenceLink>, elim: List<CandidateRef>, placement: Placement?, ring: Boolean): CoachStep {
    val first = links[0].from
    val last = if (ring) links[links.size - 2].to else links[links.size - 1].to
    val groups = crossedGroups(links)
    val cells = if (tactic in groupTactics) groups.filterIndexed { i, _ -> i % 2 == 0 }.flatMap { it.cells }.distinct() else {
        links.fold(CellSet.EMPTY) { set, l ->
            when (val r = l.reason) {
                is LinkReason.LockedSet -> set or r.cells
                is LinkReason.Rectangle -> set or r.cells
                else -> set or l.from.cells or l.to.cells
            }
        }.cells
    }
    val others = if (tactic in groupTactics) groups.filterIndexed { i, _ -> i % 2 == 1 }.flatMap { it.cells }.distinct().filter { it !in cells } else emptyList()
    val whole = paint(links, links.size - 1).copy(units = emptyList(), cells = cells, otherCells = others)

    // Première image : toute la chaîne. Seconde : son départ.
    val truth = Say("« Vrai » veut dire que le chiffre est dans la case, « faux » qu'il n'y est pas.")
    val start = if (first.isSingle) Say("Pars d'ici : que se passe-t-il si %1\$@ est faux ?", Node(first))
    else Say("Pars d'ici : que se passe-t-il si aucune de ces cases n'a le %1\$@ ? %2\$@.", Digit(first.digit), Cells(first.cells.cells))
    val all = intro(tactic, links, groups, whole) + Beat(LOOK, truth, start, paint = Paint(cells = first.cells.cells, off = first.candidates)) + beats(links)

    val end = when {
        ring -> listOf(
            Say("La chaîne revient à son point de départ : c'est une boucle, et on peut la suivre dans les deux sens. Entre deux étapes qui se suivent, exactement une est vraie, même si on ne sait pas encore laquelle."),
            Say("Un candidat qui ne peut être vrai avec aucune de ces deux étapes est donc faux."),
        ) + if (links.none { it.reason is LinkReason.LockedSet }) emptyList() else {
            listOf(Say("Chaque groupe traversé contient aussi tous ses autres chiffres. Une case qui voit toutes les places d'un tel chiffre dans le groupe le perd donc."))
        }
        placement != null -> listOf(absurd(InferenceNode(placement.digit, placement.cell)))
        first == last && first.isSingle -> listOf(absurd(first))
        first == last ->
            listOf(Say("En supposant qu'aucune de ces cases n'a le %1\$@, on arrive à ce que l'une d'elles l'ait : %2\$@. La supposition était donc fausse : une case qui les voit toutes ne peut pas avoir le %1\$@.", Digit(first.digit), Cells(first.cells.cells)))
        else -> listOf(
            if (first.isSingle && last.isSingle) Say("Donc si %1\$@ est faux, %2\$@ est vrai. Au moins un des deux est vrai, peut-être les deux.", Node(first), Node(last))
            else Say("Donc sans %1\$@, on a forcément %2\$@. Au moins un des deux est vrai, peut-être les deux.", Node(first), Node(last)),
        ) + consequence(first, last, elim)
    }
    val step = CoachStep(tactic, listOfNotNull(placement), elim, all, whole, end)
    step.links = links
    step.isRing = ring
    return step
}

private fun absurd(n: InferenceNode): Say =
    Say("En supposant que %1\$@ est faux, on arrive à ce qu'il soit vrai. La supposition était donc fausse : %1\$@ est vrai.", Node(n))

/** Un groupe de cases traversé par une chaîne, et ses chiffres. */
private class CellGroup(val cells: List<Int>, val digits: List<Int>)

/** Les ensembles presque verrouillés traversés, dans l'ordre (une case à deux candidats en est un). */
private fun crossedGroups(links: List<InferenceLink>): List<CellGroup> = links.filter { it.isStrong }.mapNotNull { l ->
    when (val r = l.reason) {
        is LinkReason.LockedSet -> CellGroup(r.cells.cells, r.digits)
        is LinkReason.Cell -> CellGroup(listOf(r.cell), listOf(l.from.digit, l.to.digit).sorted())
        else -> null
    }
}

/** Pourquoi « au moins un des deux est vrai » exclut ces candidats-là. */
private fun consequence(a: InferenceNode, z: InferenceNode, elim: List<CandidateRef>): List<Say> {
    if (a.digit == z.digit) {
        return listOf(
            if (a.isSingle && z.isSingle) Say("Une case qui voit les deux bouts de la chaîne ne peut donc pas contenir le %1\$@.", Digit(a.digit))
            else Say("Une case qui voit toutes les cases des deux bouts ne peut donc pas contenir le %1\$@.", Digit(a.digit)),
        )
    }
    if (a.cells == z.cells) return listOf(Say("La case %1\$@ prendra donc l'un de ces deux chiffres : ses autres candidats sont impossibles.", Cell(a.cells.first)))
    return elim.map { e ->
        val startsHere = a.isSingle && a.cells.first == e.cell
        val own = if (startsHere) a else z
        val other = if (startsHere) z else a
        Say("En %1\$@, le %2\$@ est donc impossible : soit la case est prise par le %3\$@, soit %4\$@ l'exclut.", Cell(e.cell), Digit(e.digit), Digit(own.digit), Node(other))
    }
}

/** Ce que le joueur doit repérer, technique par technique. La première image montre toute la chaîne. */
private fun CoachBoard.intro(t: Tactic, links: List<InferenceLink>, groups: List<CellGroup>, whole: Paint): List<Beat> {
    val digit = links[0].from.digit
    val d = Digit(digit)
    val units = links.mapNotNull { l -> if (l.isStrong) (l.reason as? LinkReason.Zone)?.unit else null }.sorted()
    fun one(vararg lines: Say) = listOf(Beat(LOOK, lines.asList(), whole))
    return when (t) {
        Tactic.SKYSCRAPER, Tactic.TWO_STRING_KITE, Tactic.CRANE -> {
            // Deux zones, quatre places : celles du milieu se voient, les deux autres vont conclure.
            val middle = listOf(links[0].to.cells.first, links[1].to.cells.first).sorted()
            val ends = listOf(links[0].from.cells.first, links[2].to.cells.first).sorted()
            val lines = when (t) {
                Tactic.SKYSCRAPER -> listOf(
                    Say("Ne regarde que le %1\$@. Il n'a que deux places dans chacune de ces zones : %2\$@. Une place de chacune est dans le même alignement : c'est la base du gratte-ciel. Les deux autres sont les toits.", d, Zones(units)),
                    Say("La base : %1\$@. Les toits, en bleu : %2\$@.", Cells(middle), Cells(ends)))
                Tactic.TWO_STRING_KITE -> listOf(
                    Say("Ne regarde que le %1\$@. Il n'a que deux places dans chacune de ces zones, les deux cordes : %2\$@. Un bout de chaque corde est dans le même bloc. Les deux autres bouts vont conclure.", d, Zones(units)),
                    Say("Dans le même bloc : %1\$@. Les deux autres bouts, en bleu : %2\$@.", Cells(middle), Cells(ends)))
                else -> listOf(
                    Say("Ne regarde que le %1\$@. Il n'a que deux places dans chacune de ces zones : %2\$@. Une place de l'une voit une place de l'autre. Les deux autres places vont conclure.", d, Zones(units)),
                    Say("Celles qui se voient : %1\$@. Les deux autres, en bleu : %2\$@.", Cells(middle), Cells(ends)))
            }
            listOf(Beat(LOOK, lines, whole.copy(units = listOf(units[0]), otherUnits = listOf(units[1]), cells = middle, otherCells = ends)))
        }
        Tactic.EMPTY_RECTANGLE -> {
            val box = units.last()
            val line = units[0]
            val cross = inUnit(box, digit)
            val pair = inUnit(line, digit)
            listOf(Beat(LOOK,
                Say("Ne regarde que le %1\$@ dans %2\$@. Dans le bloc, ses places forment une croix : elles sont toutes sur une ligne et une colonne qui se coupent. Dans l'autre zone, il n'a que deux places.", d, Zones(listOf(box, line))),
                Say("La croix : %1\$@. Les deux places, en bleu : %2\$@.", Cells(cross.cells), Cells(pair.cells)),
                paint = whole.copy(units = listOf(box), otherUnits = listOf(line), cells = cross.cells, otherCells = pair.cells, on = refs(cross, digit), off = refs(pair - cross, digit))))
        }
        Tactic.X_CHAIN -> one(Say("Ne regarde que le %1\$@. La chaîne passe par des lignes, des colonnes ou des blocs où il n'a que deux places : si l'une est fausse, l'autre est vraie.", d))
        Tactic.GROUPED_X_CHAIN -> one(Say("Ne regarde que le %1\$@. Deux ou trois cases alignées dans un bloc comptent ici comme une seule place : « le %1\$@ est dans l'une d'elles ».", d))
        Tactic.XY_CHAIN -> one(Say("Suis des cases à deux candidats. Chacune voit la suivante et partage un chiffre avec elle : quand l'une prend ce chiffre, l'autre le perd et prend son autre candidat."))
        Tactic.WXYZ_WING, Tactic.ALS_XZ -> {
            val lines = arrayListOf(Say("Repère deux groupes de cases « presque verrouillés » : dans une même ligne, colonne ou bloc, juste un chiffre de plus que de cases. Si un groupe perd un chiffre, il doit utiliser tous les autres."))
            if (groups.any { it.cells.size == 1 }) lines.add(Say("Une case à deux candidats est déjà un tel groupe."))
            listOf(Beat(LOOK, lines, whole), Beat(LOOK,
                Say("Premier groupe : %1\$@ (%2\$@). Second groupe, en bleu : %3\$@ (%4\$@). Le %5\$@ les relie : il ne peut pas être dans les deux à la fois.",
                    Cells(groups[0].cells), Digits(groups[0].digits), Cells(groups[1].cells), Digits(groups[1].digits), Digit(links[1].from.digit)), paint = whole))
        }
        Tactic.ALS_XY_WING, Tactic.ALS_CHAIN ->
            one(Say("Suis des groupes de cases « presque verrouillés » : dans une même ligne, colonne ou bloc, juste un chiffre de plus que de cases. Quand un groupe perd un chiffre, il utilise tous les autres et exclut l'un d'eux chez le suivant.")) +
                groups.mapIndexed { i, g ->
                    Beat(LOOK, Say("Groupe %1\$@ : %2\$@ (%3\$@).", Count(i + 1), Cells(g.cells), Digits(g.digits)), paint = whole.copy(cells = g.cells, otherCells = emptyList()))
                }
        Tactic.M_WING, Tactic.S_WING, Tactic.H_WING, Tactic.L_WING, Tactic.ALS_W_WING -> wingIntro(t, links, whole)
        Tactic.ALS_AIC ->
            one(Say("Suis une chaîne qui traverse un groupe « presque verrouillé » : dans une même ligne, colonne ou bloc, juste un chiffre de plus que de cases. S'il perd un chiffre, il utilise tous les autres.")) +
                groups.filter { it.cells.size > 1 }.map { g ->
                    Beat(LOOK, Say("Groupe traversé : %1\$@ (%2\$@).", Cells(g.cells), Digits(g.digits)), paint = whole.copy(cells = g.cells))
                }
        Tactic.RECTANGLE_AIC -> one(Say("Suis une chaîne qui passe par un rectangle de quatre cases sur deux blocs. Avec deux chiffres seulement, on pourrait les échanger et la grille aurait deux solutions. Au moins un des candidats en plus est donc vrai."))
        Tactic.GROUPED_AIC -> one(Say("Suis une chaîne : chaque fois qu'un candidat est faux, un autre est vrai. Ici, deux ou trois cases alignées dans un bloc peuvent compter comme une seule place."))
        else -> one(Say("Suis une chaîne : chaque fois qu'un candidat est faux, un autre est vrai. Cela arrive quand un chiffre n'a que deux places dans une ligne, une colonne ou un bloc, ou quand une case n'a que deux candidats."))
    }
}

// --- Chaînes forcées ---

/** Un départ (au moins deux possibilités) : les candidats d'une case, ou les places d'un chiffre dans une unité (`cell` = -1). */
private class Start(val options: IntArray, val cell: Int, val unit: Int, val digit: Int)

/** Un motif « l'un de ces candidats est vrai » dont toutes les possibilités (`options`) excluent `target`. */
private class Motif(val tactic: Tactic, val cost: Int, val options: IntArray, val target: Int, val look: List<Beat>, val paint: Paint)

/**
 * Toutes les possibilités d'une case (ou d'un chiffre dans une unité) mènent à la même conclusion.
 * Ou bien une seule possibilité mène à deux conclusions contraires : elle est fausse.
 */
internal fun CoachBoard.forcing(only: Tactic?): CoachStep? {
    if (only != null && only in guardianChains) return guardianChain(only, forcingTrees)
    // Demandée seule, une autre technique ne change pas. Dans une résolution, l'explication la plus courte gagne.
    val usual = forcing(only, forcingTrees)
    if (only != null) return usual
    return guardianChain(null, forcingTrees, below = usual?.beats?.size ?: LONGEST_GUARDIAN) ?: usual
}

private fun CoachBoard.forcing(only: Tactic?, trees: ForcingTrees): CoachStep? {
    val g = trees.g
    val n = g.size
    val singles = trees.singles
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
        val b = trees.branch(o, target)
        b.size == 3 && b[1].isStrong && (b[1].reason is LinkReason.LockedSet || b[1].reason is LinkReason.Cell) &&
            b[0].from.digit == b[0].to.digit && b[2].from.digit == b[2].to.digit
    }

    var best: Start? = null
    var bestTactic = Tactic.CELL_FORCING_CHAIN
    var bestTarget = 0
    var bestCost = Int.MAX_VALUE
    val motifOnly = only == Tactic.KRAKEN_FISH || only == Tactic.KRAKEN_JELLYFISH || only == Tactic.TRIDAGON_CHAIN
    if (!motifOnly) for (s in starts) for (state in 0 until singles * 2) {
        if (state % 2 == 0 && state / 2 in s.options) continue
        var cost = 0
        var reached = true
        for (o in s.options) {
            val dist = trees.dist(o)[state]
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
        for (o in options) { val k = trees.dist(o)[target * 2]; if (k == 0) return Int.MAX_VALUE; cost += k }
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
                motif = Motif(Tactic.TRIDAGON_CHAIN, cost, options, node, tridagonLook(t) + listOf(
                    Beat(LOOK, tridagonRule(t), paint = tridagonPaint(t)),
                    Beat(LOOK, Say("Au moins un des candidats en plus est donc juste. Essaie-les tous."), paint = Paint(cells = t.guards, off = extra)),
                ), tridagonPaint(t))
            }
        }
    }
    // Taille 4 : seulement quand on la demande. Dans une résolution, elle n'a jamais été la plus courte (tools/coach/lots/Poissons.md).
    if (only == null || only == Tactic.KRAKEN_FISH) krakenFish(g, 2..3, motif, ::reach)?.let { motif = it }
    if (only == Tactic.KRAKEN_JELLYFISH) motif = krakenFish(g, 4..4, null, ::reach)

    // Une seule hypothèse, deux conclusions contraires.
    var clashCost = Int.MAX_VALUE
    var clashStart = -1
    var clashNode = -1
    if (only == null || only == Tactic.CONTRADICTION_CHAIN) {
        for (a in 0 until singles) {
            val dist = trees.dist(a)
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
        return forcingStep(m.tactic, m.options.map { trees.branch(it, m.target * 2) }, eliminations = target.candidates,
            look = m.look, openings = openings(m.options.map { g.nodes[it] }),
            end = listOf(Say("Toutes les possibilités mènent à la même conclusion : %1\$@ est faux.", Node(target))), start = m.paint)
    }
    if (clashStart >= 0 && (only == Tactic.CONTRADICTION_CHAIN || clashCost < bestCost)) {
        val assumed = g.nodes[clashStart]
        val node = g.nodes[clashNode]
        val start = Paint(cells = assumed.cells.cells, on = assumed.candidates)
        return forcingStep(Tactic.CONTRADICTION_CHAIN, listOf(trees.branch(clashStart, clashNode * 2 + 1), trees.branch(clashStart, clashNode * 2)),
            eliminations = assumed.candidates,
            look = listOf(Beat(LOOK, Say("Suppose que %1\$@ est vrai. Deux suites de conséquences vont se contredire.", Node(assumed)), paint = start)),
            openings = listOf(Say("Première conséquence, si %1\$@ est vrai :", Node(assumed)), Say("Seconde conséquence, toujours si %1\$@ est vrai :", Node(assumed))),
            end = listOf(Say("%1\$@ serait à la fois vrai et faux : c'est impossible. La supposition de départ est donc fausse.", Node(node))),
            start = start.copy(otherCells = node.cells.cells))
    }
    if (best == null) return null
    val target = g.nodes[bestTarget / 2]
    val isTrue = bestTarget % 2 == 1
    val branches = best.options.map { trees.branch(it, bestTarget) }
    val options = best.options.map { g.nodes[it] }
    val cells = options.map { it.cells.first }
    val paint = Paint(units = if (best.cell < 0) listOf(best.unit) else emptyList(), cells = cells.distinct(), on = options.flatMap { it.candidates })
    // Dès le départ, la case visée est montrée (seconde teinte) et nommée.
    val aim = paint.copy(otherCells = target.cells.cells, on = if (isTrue) paint.on + target.candidates else paint.on, excluded = if (isTrue) emptyList() else target.candidates)
    val say = when {
        best.cell < 0 -> Say("Dans %1\$@, le %2\$@ est forcément dans l'une de ces cases : %3\$@. Essaie-les toutes.", Zone(best.unit), Digit(best.digit), Cells(cells))
        bestTactic == Tactic.DEATH_BLOSSOM -> Say("La case %1\$@ est la tige. Ses candidats : %2\$@. Pour chacun, il y a un pétale : un groupe de cases avec juste un chiffre de plus que de cases, qui perd ce chiffre si la tige le prend.", Cell(best.cell), Digits(digitList(cand[best.cell])))
        else -> Say("La case %1\$@ contient forcément l'un de ces chiffres : %2\$@. Essaie-les tous.", Cell(best.cell), Digits(digitList(cand[best.cell])))
    }
    val look = arrayListOf(Beat(LOOK, say, paint = paint))
    if (bestTactic == Tactic.DEATH_BLOSSOM) for (b in branches) {
        val petal = crossedGroups(listOf(b[1]))[0]
        look.add(Beat(LOOK, Say("Le pétale du %1\$@ : %2\$@ (%3\$@).", Digit(b[0].from.digit), Cells(petal.cells), Digits(petal.digits)),
            paint = Paint(cells = paint.cells, otherCells = petal.cells, on = b[0].from.candidates, off = b[1].from.candidates)))
    }
    look.add(Beat(LOOK, goalSay(target, isTrue), paint = aim))
    return forcingStep(bestTactic, branches,
        eliminations = if (isTrue) emptyList() else target.candidates,
        placements = if (isTrue) listOf(Placement(target.cells.first, target.digit)) else emptyList(),
        look = look, openings = openings(options),
        end = listOf(
            if (isTrue) Say("Toutes les possibilités mènent à la même conclusion : %1\$@ est vrai.", Node(target))
            else Say("Toutes les possibilités mènent à la même conclusion : %1\$@ est faux.", Node(target)),
        ), start = paint)
}

/** « Si ceci est vrai : ». Après le premier essai, rappeler que l'on repart de la grille de départ. */
internal fun openings(options: List<InferenceNode>): List<Say> = options.mapIndexed { i, n ->
    if (i == 0) Say("Si %1\$@ est vrai :", Node(n)) else Say("Reviens à la grille de départ. Si %1\$@ est vrai :", Node(n))
}

/** Le but annoncé avant les essais (`goal` en Swift). */
internal fun goalSay(target: InferenceNode, isTrue: Boolean): Say =
    if (isTrue) Say("Le but : montrer que %1\$@ est vrai dans tous les cas.", Node(target)) else Say("Le but : montrer que %1\$@ est faux dans tous les cas.", Node(target))

/**
 * Poisson Kraken : sans ses nageoires, le motif retire un candidat ; chaque nageoire, si elle est vraie, le retire aussi.
 * Rend le meilleur motif s'il coûte moins que `known`, sinon `null`.
 */
private inline fun CoachBoard.krakenFish(g: InferenceGraph, sizes: IntRange, known: Motif?, reach: (IntArray, Int) -> Int): Motif? {
    var bestCost = known?.cost ?: Int.MAX_VALUE
    var best: Motif? = null
    for (size in sizes) for (d in 1..9) for (turn in 0..1) {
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
                    if (paths == Int.MAX_VALUE || paths + 2 * size >= bestCost || (size == 4 && !isKrakenJellyfish(d, x, fins))) continue
                    bestCost = paths + 2 * size
                    val cover = covers.units(k)
                    val shape = cells - fins
                    val paint = fishPaint(d, combo, cover, shape, fins)
                    val without = Paint(units = combo, cells = shape.cells, on = refs(shape, d), otherUnits = cover, excluded = listOf(CandidateRef(x, d)), faded = refs(fins, d))
                    best = Motif(if (size == 4) Tactic.KRAKEN_JELLYFISH else Tactic.KRAKEN_FISH, bestCost, options, node, listOf(
                        Beat(LOOK, finnedLook(d, combo, cover), finSay(fins), paint = paint),
                        Beat(LOOK, Say("Si aucune case de la nageoire n'a le %1\$@, le motif est complet et %2\$@ perd le %1\$@. Il reste à vérifier que chaque case de la nageoire donne le même résultat.", Digit(d), Cell(x)), paint = without),
                    ), paint)
                }
            }
        }
    }
    return best
}

internal fun forcingStep(
    tactic: Tactic, branches: List<List<InferenceLink>>, eliminations: List<CandidateRef> = emptyList(), placements: List<Placement> = emptyList(),
    look: List<Beat>, openings: List<Say>, end: List<Say>, start: Paint,
): CoachStep {
    val all = ArrayList(look)
    branches.forEachIndexed { i, b ->
        if (b.isEmpty()) { // la conclusion est l'une des possibilités de départ
            all.add(Beat(WHY, openings[i], Say("Cette possibilité est elle-même la conclusion : rien à démontrer."), paint = start))
        }
        beats(b).forEachIndexed { k, beat -> all.add(if (k == 0) beat.copy(lines = listOf(openings[i]) + beat.lines) else beat) }
    }
    val step = CoachStep(tactic, placements, eliminations, all, start.copy(links = branches.flatten().distinct()), end)
    step.branches = branches
    return step
}

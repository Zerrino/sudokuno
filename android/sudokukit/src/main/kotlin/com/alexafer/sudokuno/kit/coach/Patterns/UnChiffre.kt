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
import com.alexafer.sudokuno.kit.coach.Say.Arg.Zone
import com.alexafer.sudokuno.kit.coach.Say.Arg.Zones

/*
 * Lot UnChiffre : aile brisée (gardiens d'une boucle impaire) et gabarits à un chiffre. Aucune des deux ne suppose que la
 * grille n'a qu'une solution. Traduction de Coach/Patterns/UnChiffre.swift : l'ordre de parcours fait partie du contrat.
 */

// --- Aile brisée ---

/**
 * Cherche les boucles de `length` places d'un chiffre. `limit` : nombre de gardiens encore permis, abaissé à chaque boucle
 * trouvée. Tableaux plats : parcourus des millions de fois.
 */
private class BrokenLoops(val b: CoachBoard, val length: Int) {
    var limit = 4
    var digit = 0
    var cells = emptyList<Int>()
    var units = emptyList<Int>()
    var guards = CellSet.EMPTY

    // Les pas possibles : ceux de la case a sont de `start[a]` à `start[a + 1]`. Une case en voit 20, par deux zones au plus.
    private val start = IntArray(82)
    private val to = IntArray(81 * 40)
    private val unit = IntArray(81 * 40)
    private val lo = LongArray(81 * 40)
    private val hi = LongArray(81 * 40)
    private val path = IntArray(length)
    private val through = IntArray(length)

    fun search(d: Int) {
        val all = b.places[d]
        var n = 0
        for (a in 0 until 81) {
            start[a] = n
            if (a !in all) continue
            (all and CellSet.peers[a]).forEachCell { c ->
                val pair = CellSet.single(a) or CellSet.single(c)
                val first = n
                // Entre deux zones, on garde celle dont les gardiens sont inclus dans l'autre.
                zone@ for (u in pair.commonUnits) {
                    val more = b.inUnit(u, d) - pair
                    if (more.count > limit) continue
                    for (k in first until n) if (CellSet(lo[k], hi[k]).isSubsetOf(more)) continue@zone
                    var kept = first
                    for (k in first until n) {
                        if (more.isSubsetOf(CellSet(lo[k], hi[k]))) continue
                        to[kept] = to[k]; unit[kept] = unit[k]; lo[kept] = lo[k]; hi[kept] = hi[k]
                        kept++
                    }
                    to[kept] = c; unit[kept] = u; lo[kept] = more.lo; hi[kept] = more.hi
                    n = kept + 1
                }
            }
        }
        start[81] = n
        all.forEachCell { c ->
            if (limit > 0) { path[0] = c; extend(d, 1, 0L, 0L, all.lo, all.hi) }
        }
    }

    /** `gLo`, `gHi` : les gardiens. `tLo`, `tHi` : les places qui les voient tous. */
    private fun extend(d: Int, size: Int, gLo: Long, gHi: Long, tLo: Long, tHi: Long) {
        val from = path[size - 1]
        val closing = size == length
        step@ for (s in start[from] until start[from + 1]) {
            val c = to[s]
            // Chaque boucle est lue une seule fois : depuis sa plus petite case, vers la plus petite de ses voisines.
            if (closing) {
                if (c != path[0] || path[1] >= path[length - 1]) continue
            } else {
                if (c <= path[0]) continue
                for (k in 1 until size) if (path[k] == c) continue@step
                // L'avant-dernier pas doit arriver sur une case qui voit le départ.
                if (size == length - 1 && !Sudoku.sees(path[0], c)) continue
            }
            // Repasser par la même zone donnerait des gardiens dans la boucle, et un dessin illisible.
            for (k in 0 until size - 1) if (through[k] == unit[s]) continue@step
            val l = gLo or lo[s]
            val h = gHi or hi[s]
            val count = java.lang.Long.bitCount(l) + java.lang.Long.bitCount(h)
            if (count > limit) continue
            var nextLo = tLo
            var nextHi = tHi
            CellSet(lo[s] and gLo.inv(), hi[s] and gHi.inv()).forEachCell { g ->
                val p = CellSet.peers[g]
                nextLo = nextLo and p.lo
                nextHi = nextHi and p.hi
            }
            if (count > 1 && nextLo or nextHi == 0L) continue
            through[size - 1] = unit[s]
            if (!closing) {
                path[size] = c
                extend(d, size + 1, l, h, nextLo, nextHi)
            } else if (count > 0) {
                digit = d
                cells = path.toList()
                units = through.toList()
                guards = CellSet(l, h)
                limit = count - 1
            }
        }
    }
}

/**
 * Un chiffre d et une boucle fermée de 5 ou 7 de ses places. Chacune voit la suivante, par une zone choisie, chaque fois une
 * autre (la preuve n'en a pas besoin, le dessin si). Gardiens : toutes les autres places de d dans ces zones, y compris une
 * case de la boucle qui se trouve dans la zone d'un autre pas.
 *
 * Preuve. Si aucun gardien n'était vrai, chaque zone choisie n'aurait que les deux cases de son pas : exactement une des deux
 * contiendrait d. Vrai et faux alterneraient donc tout au long d'une boucle impaire, ce qui est impossible. Au moins un
 * gardien est donc vrai (jamais « exactement un »). D'où :
 * - un seul gardien : il est vrai ;
 * - sinon, une place de d qui voit tous les gardiens est fausse, qu'elle soit dans la boucle ou non.
 *
 * Neuf cases : aussi vrai, mais jamais utile sur 2 387 états mesurés, et illisible.
 * On rend la boucle la plus courte, puis celle qui a le moins de gardiens (quatre au plus), puis la première trouvée.
 * Sources : https://www.sudokuwiki.org/Guardians ; « Broken Wing », idée de Rod Hagglund.
 */
internal fun CoachBoard.brokenWing(): CoachStep? {
    for (length in 5..7 step 2) {
        val loops = BrokenLoops(this, length)
        for (d in 1..9) if (places[d].count >= length) loops.search(d)
        if (loops.digit != 0) return brokenWingStep(loops.digit, loops.cells, loops.units, loops.guards)
    }
    return null
}

private fun CoachBoard.brokenWingStep(d: Int, cells: List<Int>, units: List<Int>, guards: CellSet): CoachStep? {
    val loop = cells + cells[0]
    val n = cells.size
    val own = CellSet.of(cells)
    val inside = guards and own
    val on = refs(own - guards, d)
    val off = refs(guards, d)
    val open = units.filter { !(inUnit(it, d) and guards).isEmpty && inUnit(it, d).count > 2 }.distinct().sorted()
    val closed = units.distinct().filter { it !in open }.sorted()
    var eliminations = emptyList<CandidateRef>()
    var why = listOf(Say("Au moins un gardien contient le %1\$@. Il n'y en a qu'un, %2\$@ : c'est donc lui.", Digit(d), Cell(guards.first)))
    if (guards.count > 1) {
        // Pour les gardiens, chaque case gardienne est vue comme une case dont le seul chiffre « en plus » est d.
        val r = guardianResult(guards.cells, Sudoku.bit(d).inv(), types = 2..2) ?: return null
        eliminations = r.eliminations
        why = r.why
    }
    val whole = refs(own, d)
    val beats = arrayListOf(
        Beat(LOOK, Say("Ne regarde que le %1\$@. Suis la boucle %2\$@ : chaque case voit la suivante, et la dernière voit la première. Elle a %3\$@ cases, un nombre impair.", Digit(d), Cells(cells), Count(n)),
            paint = Paint(cells = cells, on = whole, path = loop)),
    )
    if (closed.isNotEmpty()) {
        beats.add(Beat(LOOK, Say("Chaque pas de la boucle suit une ligne, une colonne ou un bloc. Zones où le %1\$@ n'a que les deux cases du pas : %2\$@.", Digit(d), Zones(closed)),
            paint = Paint(units = closed, cells = cells, on = whole, path = loop)))
    }
    val look = arrayListOf(
        if (guards.count == 1) Say("La boucle passe aussi par ici : %1\$@. Le %2\$@ y a une place de plus, en bleu : %3\$@. On l'appelle un gardien.", Zones(open), Digit(d), Cells(guards.cells))
        else Say("La boucle passe aussi par ici : %1\$@. Le %2\$@ y a des places de plus, en bleu : %3\$@. On les appelle des gardiens.", Zones(open), Digit(d), Cells(guards.cells)),
    )
    if (!inside.isEmpty) look.add(Say("Une case de la boucle peut être gardienne d'un autre pas : c'est le cas de %1\$@.", Cells(inside.cells)))
    beats.add(Beat(LOOK, look, Paint(cells = cells, on = on, off = off, otherUnits = open, path = loop)))
    val turn = cells.map { CandidateRef(it, d) }
    beats.add(Beat(WHY, Say("Suppose qu'aucun gardien ne contienne le %1\$@. À chaque pas, une des deux cases l'aurait et l'autre non : il faudrait alterner. Avec %2\$@ cases, %3\$@ et %4\$@ seraient pareilles, alors qu'elles se suivent aussi. C'est impossible.", Digit(d), Count(n), Cell(cells[0]), Cell(cells[n - 1])),
        paint = Paint(units = listOf(units[n - 1]), cells = listOf(cells[0], cells[n - 1]), on = turn.filterIndexed { i, _ -> i % 2 == 0 },
            excluded = refs(guards - inside, d), faded = turn.filterIndexed { i, _ -> i % 2 == 1 }, path = loop)))
    beats.add(Beat(WHY, why, Paint(otherCells = guards.cells, off = off, excluded = eliminations, path = loop)))
    return CoachStep(Tactic.BROKEN_WING, placements = if (guards.count == 1) listOf(Placement(guards.first, d)) else emptyList(), eliminations = eliminations,
        beats = beats, overview = Paint(cells = cells, otherCells = (guards - inside).cells, on = on, off = off, path = loop))
}

// --- Gabarits à un chiffre ---

/**
 * Toutes les façons de placer un chiffre dans la grille entière : nombre de gabarits (0 : la grille est contradictoire),
 * cases vides prises par au moins un gabarit, cases vides prises par tous.
 */
internal data class DigitPatterns(val count: Int, val possible: CellSet, val certain: CellSet)

/**
 * Les gabarits de `d` : neuf cases, une par ligne, par colonne et par bloc, dont toutes celles où d est posé, les autres
 * parmi ses places encore possibles.
 *
 * Preuve. Les neuf d de la solution forment un gabarit. Une place qui n'est dans aucun est donc fausse, une place qui
 * est dans tous est vraie. C'est tout ce qu'un chiffre seul peut donner : tout retrait d'une autre technique à un chiffre
 * (poisson, coloriage, X-Chain, aile brisée) est hors de `possible`.
 *
 * Calcul : ligne après ligne. Ce qui reste à faire ne dépend que des colonnes prises et des blocs pris dans la bande en
 * cours : chaque situation n'est comptée qu'une fois.
 */
internal fun CoachBoard.digitPatterns(d: Int): DigitPatterns {
    val rows = List(9) { r ->
        val fixed = (0 until 9).firstOrNull { values[r * 9 + it] == d }
        if (fixed != null) listOf(fixed) else (0 until 9).filter { r * 9 + it in places[d] }
    }
    // La ligne n'est pas dans la clé : c'est le nombre de colonnes prises.
    val known = IntArray(4096) { -1 }
    val used = BooleanArray(81)
    fun count(r: Int, columns: Int, boxes: Int): Int {
        if (r == 9) return 1
        val key = columns * 8 + boxes
        if (known[key] >= 0) return known[key]
        var total = 0
        for (c in rows[r]) {
            if (columns shr c and 1 != 0 || boxes shr (c / 3) and 1 != 0) continue
            val below = count(r + 1, columns or (1 shl c), if (r % 3 == 2) 0 else boxes or (1 shl (c / 3)))
            if (below > 0) { used[r * 9 + c] = true; total += below }
        }
        known[key] = total
        return total
    }
    val total = count(0, 0, 0)
    val all = CellSet.of(used.indices.filter { used[it] })
    val possible = all and empty
    // Un gabarit a une case par ligne : une case est dans tous quand elle est la seule utilisée de sa ligne.
    val certain = CellSet.of(possible.cells.filter { (all and CellSet.units[Sudoku.row(it)]).count == 1 })
    return DigitPatterns(total, possible, certain)
}

/** Une case imposée : `unit` n'a plus que cette place. */
private class Forced(val cell: Int, val unit: Int)

/** Une place essayée, et ce qui la rend impossible. */
private class Trial(val cell: Int, val then: DigitRefutation)

/**
 * Pourquoi une supposition sur un chiffre échoue, écrit pour être suivi à la main : des cases imposées l'une après l'autre,
 * puis une zone sans aucune place, ou une zone dont chaque place échoue à son tour.
 */
private class DigitRefutation(
    val unit: Int,
    /** Cases imposées, dans l'ordre. */
    val forced: List<Forced>,
    /** Vide : `unit` n'a plus de place. Sinon, une suite par place qui lui reste. */
    val trials: List<Trial>,
    /** Places absentes au départ et dont l'absence sert. */
    val relies: CellSet,
) {
    val length: Int = forced.size + 1 + trials.sumOf { 1 + it.then.length }
}

/** Les zones d'une case, un bit par zone. */
private val unitBits = IntArray(81) { c -> Sudoku.unitsOfCell[c].fold(0) { acc, u -> acc or (1 shl u) } }

/**
 * Cherche une impossibilité à partir des places `start`. `closed` : zones qui ont déjà le chiffre (un bit par zone). `depth` :
 * essais imbriqués permis. Ne garde que les cases imposées qui servent.
 */
private fun CoachBoard.refute(d: Int, start: CellSet, closed: Int, depth: Int): DigitRefutation? {
    var alive = start
    var done = closed
    val forced = ArrayList<Forced>()
    val remover = IntArray(81) { -1 }

    /** Les cases imposées dont dépend l'absence de ces places, et les absences qui datent d'avant. */
    fun trace(gone: CellSet, unit: Int, trials: List<Trial>): DigitRefutation {
        var relies = CellSet.EMPTY
        val needed = BooleanArray(forced.size)
        val queue = ArrayList(gone.cells)
        while (queue.isNotEmpty()) {
            val c = queue.removeAt(queue.size - 1)
            if (c !in start) { relies = relies or CellSet.single(c); continue }
            val j = remover[c]
            if (needed[j]) continue
            needed[j] = true
            queue.addAll((inUnit(forced[j].unit, d) - CellSet.single(forced[j].cell)).cells)
        }
        return DigitRefutation(unit, forced.filterIndexed { i, _ -> needed[i] }, trials, relies)
    }
    while (true) {
        var shortest: DigitRefutation? = null
        var next = -1
        for (u in 0 until 27) {
            if (done shr u and 1 != 0) continue
            val n = (alive and CellSet.units[u]).count
            if (n == 0) {
                val dead = trace(inUnit(u, d), u, emptyList())
                if (shortest == null || dead.forced.size < shortest.forced.size) shortest = dead
            } else if (n == 1 && next < 0) next = u
        }
        if (shortest != null) return shortest
        if (next < 0) break
        val c = (alive and CellSet.units[next]).first
        (alive and CellSet.peers[c]).forEachCell { remover[it] = forced.size }
        forced.add(Forced(c, next))
        alive = alive - CellSet.peers[c] - CellSet.single(c)
        done = done or unitBits[c]
    }
    if (depth == 0) return null
    var best: DigitRefutation? = null
    for (n in 2..9) {
        unit@ for (u in 0 until 27) {
            if (done shr u and 1 != 0) continue
            val left = alive and CellSet.units[u]
            if (left.count != n) continue
            val trials = ArrayList<Trial>(n)
            var gone = inUnit(u, d) - alive
            for (c in left.cells) {
                val then = refute(d, alive - CellSet.peers[c] - CellSet.single(c), done or unitBits[c], depth - 1) ?: continue@unit
                trials.add(Trial(c, then))
                gone = gone or (then.relies - CellSet.peers[c] - CellSet.single(c))
            }
            val found = trace(gone and places[d], u, trials)
            if (best == null || found.length < best.length) best = found
        }
        if (best != null) return best
    }
    return null
}

/** Le raisonnement le plus court trouvé contre « d est en `cell` » ou, avec `absent`, contre « d n'est pas en `cell` ». */
private fun CoachBoard.refutation(d: Int, cell: Int, absent: Boolean, depth: Int): DigitRefutation? {
    val left = places[d] - CellSet.single(cell)
    var done = if (absent) 0 else unitBits[cell]
    for (c in 0 until 81) if (values[c] == d) done = done or unitBits[c]
    return refute(d, if (absent) left else left - CellSet.peers[cell], done, depth)
}

/** « d est en `cell` » (`absent` : sa négation est réfutée) ou « d n'est pas en `cell` ». */
private class DigitClaim(val digit: Int, val cell: Int, val absent: Boolean)

/**
 * Voir `digitPatterns`. Une case commune à tous les gabarits est placée ; sinon, les places hors de tout gabarit sont retirées,
 * en commençant par celle dont l'impossibilité se montre le plus vite. Un raisonnement sans essais passe avant tout. On
 * n'annonce que ce que l'explication montre : quatre retraits au plus, les suivants viennent au coup d'après.
 * Sources : HoDoKu, « Templates » ; https://www.sudokuwiki.org/Pattern_Overlay (règle 1).
 */
internal fun CoachBoard.digitTemplates(): CoachStep? {
    val claims = ArrayList<DigitClaim>()
    val counts = IntArray(10)
    for (d in 1..9) {
        if (places[d].isEmpty) continue
        val p = digitPatterns(d)
        if (p.count == 0) return null
        counts[d] = p.count
        p.certain.forEachCell { claims.add(DigitClaim(d, it, absent = true)) }
        (places[d] - p.possible).forEachCell { claims.add(DigitClaim(d, it, absent = false)) }
    }
    if (claims.isEmpty()) return null
    for (depth in 0..9) {
        var best: DigitClaim? = null
        var proof: DigitRefutation? = null
        for (c in claims) {
            val r = refutation(c.digit, c.cell, c.absent, depth) ?: continue
            if (best == null || proof == null || (c.absent && !best.absent) || (c.absent == best.absent && r.length < proof.length)) { best = c; proof = r }
        }
        if (best == null || proof == null) continue
        val more = ArrayList<Trial>()
        if (!best.absent) {
            for (c in claims) {
                if (c.digit != best.digit || c.absent || c.cell == best.cell || more.size == 3) continue
                refutation(c.digit, c.cell, absent = false, depth = 0)?.let { more.add(Trial(c.cell, it)) }
            }
        }
        return templateStep(best, proof, more, counts[best.digit])
    }
    return null
}

private fun CoachBoard.templateStep(claim: DigitClaim, proof: DigitRefutation, more: List<Trial>, count: Int): CoachStep {
    val d = claim.digit
    val cell = claim.cell
    val absent = claim.absent
    val all = places[d]
    val here = CellSet.single(cell)
    val out = if (absent) CellSet.EMPTY else CellSet.of(listOf(cell) + more.map { it.cell })
    /** Vert : d y est. Bleu : encore possible. Barré : exclu à cet instant. Effacé : exclu avant. */
    fun paint(on: CellSet, alive: CellSet, before: CellSet, units: List<Int> = emptyList(), cells: List<Int> = emptyList()) =
        Paint(units = units, cells = cells, on = refs(on, d), off = refs(alive, d), excluded = refs(before - alive - on, d), faded = refs(all - before - on, d))
    /** La zone `u` n'a plus aucune place. */
    fun deadEnd(u: Int, on: CellSet, alive: CellSet, cells: List<Int> = emptyList()) =
        Paint(units = listOf(u), cells = cells, on = refs(on, d), off = refs(alive, d), excluded = refs(inUnit(u, d), d), faded = refs(all - alive - on - CellSet.units[u], d))

    val beats = arrayListOf(
        Beat(LOOK, Say("Ne regarde que le %1\$@. Il lui faut une case, et une seule, dans chaque ligne, chaque colonne et chaque bloc. Voici toutes ses places encore possibles.", Digit(d)), paint = Paint(off = refs(all, d))),
        Beat(LOOK, Say("C'est une vue d'ensemble : le Coach a compté toutes les façons de placer d'un coup les %1\$@ qui manquent, on les appelle des gabarits. Leur nombre : %2\$@. À la main, cette liste est presque toujours trop longue à faire.", Digit(d), Count(count)),
            if (absent) Say("Tous passent par %1\$@. Voici comment le vérifier sans la liste.", Cell(cell)) else Say("Aucun ne passe par %1\$@. Voici comment le vérifier sans la liste.", Cells(out.cells)),
            paint = Paint(cells = if (absent) listOf(cell) else emptyList(), off = refs(all - out, d), excluded = refs(out, d))),
    )
    /** Déroule une suite de cases imposées, puis ses essais. */
    fun unroll(r: DigitRefutation, onStart: CellSet, aliveStart: CellSet) {
        var on = onStart
        var alive = aliveStart
        for (f in r.forced) {
            val before = alive
            on = on or CellSet.single(f.cell)
            alive = alive - CellSet.peers[f.cell] - CellSet.single(f.cell)
            beats.add(Beat(WHY, Say("Dans %1\$@, il ne reste alors qu'une place pour le %2\$@ : %3\$@.", Zone(f.unit), Digit(d), Cell(f.cell)), paint = paint(on, alive, before, listOf(f.unit), listOf(f.cell))))
        }
        if (r.trials.isEmpty()) {
            beats.add(Beat(WHY, Say("Regarde maintenant %1\$@ : le %2\$@ n'y a plus aucune place. C'est impossible.", Zone(r.unit), Digit(d)), paint = deadEnd(r.unit, on, alive)))
            return
        }
        val tried = r.trials.map { it.cell }
        beats.add(Beat(WHY, Say("Dans %1\$@, le %2\$@ peut encore aller ici : %3\$@. Essaie ces places l'une après l'autre : aucune ne marche.", Zone(r.unit), Digit(d), Cells(tried)),
            paint = paint(on, alive, alive, listOf(r.unit), tried)))
        for (t in r.trials) {
            val next = on or CellSet.single(t.cell)
            val left = alive - CellSet.peers[t.cell] - CellSet.single(t.cell)
            beats.add(Beat(WHY, Say("Essai avec le %1\$@ en %2\$@ : il disparaît de toutes les cases que %2\$@ voit.", Digit(d), Cell(t.cell)), paint = paint(next, left, alive, cells = listOf(t.cell))))
            unroll(t.then, next, left)
        }
    }
    val on = if (absent) CellSet.EMPTY else here
    val left = if (absent) all - here else all - CellSet.peers[cell] - here
    beats.add(Beat(WHY,
        if (absent) Say("Suppose que le %1\$@ ne soit pas en %2\$@.", Digit(d), Cell(cell))
        else Say("Suppose que le %1\$@ soit en %2\$@. Il disparaît de toutes les cases que %2\$@ voit.", Digit(d), Cell(cell)),
        paint = paint(on, left, all, cells = listOf(cell))))
    unroll(proof, on, left)
    for (m in more) {
        val forced = m.then.forced.map { it.cell }
        val placed = CellSet.of(forced + m.cell)
        val alive = placed.cells.fold(all) { acc, c -> acc - CellSet.peers[c] } - placed
        val end = if (forced.isEmpty()) Say("Même chose pour %1\$@ : avec le %2\$@ dans cette case, il n'aurait plus aucune place dans %3\$@.", Cell(m.cell), Digit(d), Zone(m.then.unit))
            else Say("Même chose pour %1\$@ : avec le %2\$@ dans cette case, ces places s'imposent l'une après l'autre : %3\$@. Il n'en a alors plus aucune dans %4\$@.", Cell(m.cell), Digit(d), Cells(forced), Zone(m.then.unit))
        beats.add(Beat(WHY, end, paint = deadEnd(m.then.unit, placed, alive, listOf(m.cell))))
    }
    return CoachStep(Tactic.DIGIT_TEMPLATES, placements = if (absent) listOf(Placement(cell, d)) else emptyList(), eliminations = refs(out, d), beats = beats,
        overview = Paint(off = refs(all - out - (if (absent) here else CellSet.EMPTY), d)),
        conclusion = listOf(if (absent) Say("Le %1\$@ est donc forcément en %2\$@.", Digit(d), Cell(cell)) else Say("Aucune façon de placer le %1\$@ ne passe par là.", Digit(d))))
}

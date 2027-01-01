package com.alexafer.sudokuno.kit.coach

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
 * Lot Poissons : Jellyfish Franken et Jellyfish mutant (quatre zones de départ, lignes, colonnes et blocs mêlés).
 * Traduction de Coach/Patterns/Poissons.swift : l'ordre de parcours fait partie du contrat.
 * Aucun ne suppose que la grille n'a qu'une solution.
 *
 * LEMME DU POISSON. Un chiffre d, n zones de départ et n zones d'arrivée, sans zone commune. Pour une place p de d, b(p) et
 * c(p) comptent les zones de départ et d'arrivée qui la contiennent. Nageoire : place où b > c. Alors toute place x où c > b
 * et qui voit toutes les nageoires est fausse.
 *
 * Preuve. Chaque zone de départ contient un d et un seul : la somme des b sur les places vraies vaut n. Chaque zone d'arrivée
 * en contient au plus un : la somme des c vaut au plus n. La somme des c − b sur les places vraies est donc au plus 0. Si x
 * était vraie, aucune nageoire ne le serait, puisque x les voit toutes : chaque terme serait au moins 0, et celui de x au
 * moins 1. Contradiction. ∎
 * Une case n'a que trois zones, donc b + c ≤ 3 : si b = 2, alors c ≤ 1. Une place commune à deux zones de départ est donc
 * TOUJOURS une nageoire (« interne » si c = 1). La compter comme une place ordinaire est l'erreur classique.
 *
 * LE CANNIBALISME N'APPORTE RIEN. Si b(x) = j > 0, enlever les j zones de départ de x et j de ses zones d'arrivée donne un
 * poisson plus petit qui retire x lui aussi : les places que x ne voit pas n'étaient dans aucune de ces zones. On ne cherche
 * donc que b(x) = 0.
 *
 * CE QUE LE CODE TESTE. x supposée vraie fait disparaître toutes les places qu'elle voit, nageoires comprises, et occupe ses
 * zones d'arrivée. Avec b(x) = 0, le lemme équivaut à ceci : m zones de départ sans x, et m − 1 zones d'arrivée sans x, telles
 * que toute place RESTANTE d'une zone de départ soit dans une zone d'arrivée, et jamais dans deux zones de départ. La dernière
 * zone d'arrivée est une zone de x. La recherche ne pose aucune autre borne : elle est complète jusqu'à la taille 4.
 *
 * Sources : HoDoKu, reglib-1.3.txt, codes 0332, 0342, 0362.
 */

/** Un poisson qui retire d de `target`. */
internal class FishAgainst(
    val digit: Int,
    val target: Int,
    val bases: List<Int>,
    /** Zones d'arrivée sans `target`, puis celle que `target` occupe. */
    val covers: List<Int>,
    /** Places communes à deux zones de départ : toutes dans la nageoire. */
    val shared: CellSet,
    val fins: CellSet,
    /**
     * Du plus lisible au moins lisible : genre (0 lignes contre colonnes, 1 Franken, 2 mutant), places communes, nageoires,
     * places. Sept bits chacun (81 places au plus) : l'ordre des nombres est celui des quatre valeurs l'une après l'autre.
     */
    val cost: Int,
) {
    val tactic: Tactic?
        get() = if (bases.size != 4) null else when (cost shr 21) { 0 -> null; 1 -> Tactic.FRANKEN_JELLYFISH; else -> Tactic.MUTANT_JELLYFISH }
}

private const val ROW_BITS = 0x1FF
private const val COLUMN_BITS = 0x1FF shl 9
private const val BOX_BITS = 0x1FF shl 18

/** 0 : des lignes contre des colonnes. 1 : Franken, les mêmes avec des blocs. 2 : mutant, lignes et colonnes du même côté. Un bit par zone. */
private fun fishKind(bases: Int, covers: Int): Int {
    val crossed = (bases and ROW_BITS) or (covers and COLUMN_BITS) != 0 && (bases and COLUMN_BITS) or (covers and ROW_BITS) != 0
    return if (crossed) 2 else if ((bases or covers) and BOX_BITS != 0) 1 else 0
}

/** Places d'un chiffre dans au moins une, au moins deux, au moins trois des zones ajoutées. */
private class ZoneCount(val places: CellSet) {
    var lo1 = 0L; var hi1 = 0L
    var lo2 = 0L; var hi2 = 0L
    var lo3 = 0L; var hi3 = 0L
    /** Les zones ajoutées, un bit chacune. */
    var units = 0

    fun clear() { lo1 = 0L; hi1 = 0L; lo2 = 0L; hi2 = 0L; lo3 = 0L; hi3 = 0L; units = 0 }
    fun add(u: Int) {
        val l = places.lo and CellSet.units[u].lo
        val h = places.hi and CellSet.units[u].hi
        lo3 = lo3 or (lo2 and l); hi3 = hi3 or (hi2 and h)
        lo2 = lo2 or (lo1 and l); hi2 = hi2 or (hi1 and h)
        lo1 = lo1 or l; hi1 = hi1 or h
        units = units or (1 shl u)
    }
}

/**
 * La recherche de `fishAgainst`, sur des tableaux plats : elle essaie un très grand nombre de choix de zones.
 * `first` : s'arrêter au premier poisson trouvé, quand seule son existence compte.
 */
private class FishSearch(b: CoachBoard, val d: Int, val x: Int, gone: CellSet, val first: Boolean) {
    /** Une zone où d n'a aucune place l'a déjà : rien à y demander. */
    val zones = (0 until 27).filter { !b.inUnit(it, d).isEmpty && x !in CellSet.units[it] }.toIntArray()
    /** Par zone, les places qui restent si x est vraie. */
    val leftLo = LongArray(zones.size)
    val leftHi = LongArray(zones.size)
    val covers = IntArray(3)
    val inside = IntArray(27)
    var insideCount = 0
    val got = IntArray(4)
    val starts = ZoneCount(b.places[d])
    val arrivals = ZoneCount(b.places[d])
    var best: FishAgainst? = null

    init {
        val alive = b.places[d] - gone - CellSet.single(x)
        for (i in zones.indices) { val s = alive and CellSet.units[zones[i]]; leftLo[i] = s.lo; leftHi[i] = s.hi }
    }

    /** Choisit les zones d'arrivée à partir de la n-ième, dans l'ordre croissant. `lo`, `hi` : les cases qu'elles couvrent. */
    fun cover(m: Int, n: Int, from: Int, lo: Long, hi: Long) {
        if (n == m - 1) {
            insideCount = 0
            zone@ for (i in zones.indices) {
                if ((leftLo[i] and lo.inv()) or (leftHi[i] and hi.inv()) != 0L) continue
                for (k in 0 until n) if (covers[k] == i) continue@zone
                inside[insideCount++] = i
            }
            if (insideCount >= m) pick(m, 0, 0, 0L, 0L)
            return
        }
        for (i in from..zones.size - (m - 1 - n)) {
            covers[n] = i
            val u = CellSet.units[zones[i]]
            cover(m, n + 1, i + 1, lo or u.lo, hi or u.hi)
            if (first && best != null) return
        }
    }

    /** Choisit les zones de départ parmi `inside`, sans place restante commune. */
    private fun pick(m: Int, n: Int, from: Int, lo: Long, hi: Long) {
        if (n == m) {
            for (last in Sudoku.unitsOfCell[x]) keep(m, last)
            return
        }
        for (k in from..insideCount - (m - n)) {
            val i = inside[k]
            if ((lo and leftLo[i]) or (hi and leftHi[i]) != 0L) continue
            got[n] = i
            pick(m, n + 1, k + 1, lo or leftLo[i], hi or leftHi[i])
            if (first && best != null) return
        }
    }

    /** Garde ce poisson s'il est plus lisible que le meilleur. À égalité, le premier trouvé reste. */
    private fun keep(m: Int, last: Int) {
        val s = starts
        val c = arrivals
        s.clear()
        c.clear()
        for (k in 0 until m) s.add(zones[got[k]])
        for (k in 0 until m - 1) c.add(zones[covers[k]])
        c.add(last)
        val fins = CellSet(
            (s.lo1 and c.lo1.inv()) or (s.lo2 and c.lo2.inv()) or (s.lo3 and c.lo3.inv()),
            (s.hi1 and c.hi1.inv()) or (s.hi2 and c.hi2.inv()) or (s.hi3 and c.hi3.inv()),
        )
        val shared = CellSet(s.lo2, s.hi2)
        val cost = (fishKind(s.units, c.units) shl 21) or (shared.count shl 14) or (fins.count shl 7) or CellSet(s.lo1, s.hi1).count
        val known = best
        if (known != null && cost >= known.cost) return
        best = FishAgainst(d, x, List(m) { zones[got[it]] }.sorted(), List(m) { if (it < m - 1) zones[covers[it]] else last }, shared, fins, cost)
    }
}

/**
 * Le plus petit poisson, de taille 1 à `size`, qui retire d de x ; à taille égale, le plus lisible. Recherche complète, voir
 * l'en-tête. `gone` : places fausses si x est vraie. Elles sont vues par x, ou exclues par une chaîne partie de x.
 */
internal fun CoachBoard.fishAgainst(d: Int, x: Int, gone: CellSet, size: Int, first: Boolean = false): FishAgainst? {
    val search = FishSearch(this, d, x, gone, first)
    for (m in 1..size) {
        search.cover(m, 0, 0, 0L, 0L)
        search.best?.let { return it }
    }
    return null
}

/**
 * Jellyfish Franken ou mutant. On n'essaie que les places hors de tout gabarit : une place qui est dans un gabarit ne peut être
 * retirée par aucun poisson, donc rien n'est perdu. Une case que retire un poisson plus petit n'est pas annoncée ici.
 */
internal fun CoachBoard.complexJellyfish(only: Tactic?): CoachStep? {
    var best: FishAgainst? = null
    for (d in 1..9) {
        if (places[d].isEmpty) continue
        val patterns = digitPatterns(d)
        if (patterns.count == 0) return null
        for (x in (places[d] - patterns.possible).cells) {
            val f = fishAgainst(d, x, CellSet.peers[x], 4) ?: continue
            val t = f.tactic ?: continue
            if ((only == null || only == t) && (best == null || f.cost < best.cost)) best = f
        }
    }
    return best?.let { jellyfishStep(it) }
}

/**
 * Jellyfish Kraken : quatre lignes contre quatre colonnes, ou l'inverse, et une nageoire que x ne voit pas toute entière. Chaque
 * place de la nageoire exclut x, directement ou par une chaîne : x vraie rend donc fausse toute la nageoire, et le lemme
 * s'applique. Refusé si trois zones de départ suffisent avec la même nageoire. La recherche est celle de `krakenFish`, dans `forcing`.
 */
internal fun CoachBoard.isKrakenJellyfish(d: Int, x: Int, fins: CellSet): Boolean =
    !fins.isSubsetOf(CellSet.peers[x]) && fishAgainst(d, x, CellSet.peers[x] or fins, 3, first = true) == null

/** On suppose d dans la case visée, puis on compte les zones de départ une par une : il y en a une de trop pour les zones d'arrivée. */
private fun CoachBoard.jellyfishStep(f: FishAgainst): CoachStep {
    val d = f.digit
    val x = f.target
    val here = CellSet.single(x)
    val all = places[d]
    val cells = f.bases.fold(CellSet.EMPTY) { acc, u -> acc or inUnit(u, d) }
    val covered = f.covers.fold(CellSet.EMPTY) { acc, u -> acc or inUnit(u, d) }
    val shape = cells - f.fins
    val inner = f.fins and covered
    // Les autres retraits : mêmes conditions que x, donc le même compte.
    val others = (covered - cells - here) and (if (f.fins.isEmpty) CellSet.ALL else f.fins.seenByAll)
    val whole = fishPaint(d, f.bases, f.covers, shape, f.fins)

    val first = arrayListOf(Say("Ne regarde que le %1\$@. Prends quatre zones de départ : %2\$@. Chacune doit recevoir un %1\$@.", Digit(d), Zones(f.bases)))
    if (!f.shared.isEmpty) first.add(Say("Deux zones de départ peuvent se croiser. Ici, le %1\$@ y a une place commune : %2\$@.", Digit(d), Cells(f.shared.cells)))
    val second = arrayListOf(Say("Prends maintenant quatre zones d'arrivée : %1\$@. Chacune n'accepte qu'un %2\$@.", Zones(f.covers), Digit(d)))
    if (!f.fins.isEmpty) second.add(Say("Presque toutes les places de départ y tombent. Le reste, c'est la nageoire (en bleu) : %1\$@.", Cells(f.fins.cells)))
    if (!inner.isEmpty) second.add(Say("Une place commune à deux zones de départ compte dans la nageoire, même si une zone d'arrivée la contient : %1\$@.", Cells(inner.cells)))
    val beats = arrayListOf(
        Beat(LOOK, first, Paint(units = f.bases, cells = f.shared.cells, on = refs(cells, d))),
        Beat(LOOK, second, whole),
    )

    val seen = all and CellSet.peers[x]
    val alive = all - seen - here
    val rest = f.covers.dropLast(1)
    val last = f.covers[3]
    beats.add(Beat(WHY,
        if (f.fins.isEmpty) Say("Suppose que le %1\$@ soit en %2\$@. Il disparaît de toutes les cases que %2\$@ voit.", Digit(d), Cell(x))
        else Say("Suppose que le %1\$@ soit en %2\$@. Il disparaît de toutes les cases que %2\$@ voit, donc de toute la nageoire.", Digit(d), Cell(x)),
        Say("Il occupe aussi une zone d'arrivée : %1\$@. Il en reste trois : %2\$@.", Zone(last), Zones(rest)),
        paint = Paint(units = listOf(last), cells = listOf(x), on = refs(here, d), off = refs(alive, d), otherUnits = rest, excluded = refs(seen, d))))
    f.bases.forEachIndexed { i, u ->
        val now = alive and CellSet.units[u]
        val into = now.cells.map { c -> rest.first { c in CellSet.units[it] } }.distinct().sorted()
        val line = if (now.count == 1) Say("Zone de départ %1\$@ sur 4 : dans %2\$@, le %3\$@ n'a plus qu'une place, %4\$@. Elle est dans une zone d'arrivée restante : %5\$@.", Count(i + 1), Zone(u), Digit(d), Cells(now.cells), Zones(into))
            else Say("Zone de départ %1\$@ sur 4 : dans %2\$@, le %3\$@ n'a plus que ces places : %4\$@. Elles sont toutes dans les zones d'arrivée restantes : %5\$@.", Count(i + 1), Zone(u), Digit(d), Cells(now.cells), Zones(into))
        val out = seen and CellSet.units[u]
        beats.add(Beat(WHY, line, paint = Paint(units = listOf(u), cells = now.cells, on = refs(here, d), off = refs(now, d), otherUnits = into,
            excluded = refs(out, d), faded = refs(all - here - now - out, d))))
    }
    val counted = alive and cells
    beats.add(Beat(WHY, Say("Compte : quatre zones de départ attendent chacune un %1\$@, et aucune des places qui restent ne sert à deux d'entre elles. Il faut donc quatre %1\$@ dans trois zones d'arrivée, qui n'en acceptent qu'un chacune. C'est impossible : %2\$@ a pris une place de trop.", Digit(d), Cell(x)),
        paint = Paint(units = f.bases, cells = listOf(x), on = refs(here, d), off = refs(counted, d), otherUnits = rest, faded = refs(all - here - counted, d))))
    if (!others.isEmpty) {
        val say = if (f.fins.isEmpty) Say("Le même compte se refait pour : %1\$@. Ces cases sont elles aussi dans une zone d'arrivée, et hors des zones de départ.", Cells(others.cells))
            else Say("Le même compte se refait pour : %1\$@. Ces cases sont elles aussi dans une zone d'arrivée, hors des zones de départ, et voient toute la nageoire.", Cells(others.cells))
        beats.add(Beat(WHY, say, paint = Paint(units = f.bases, cells = others.cells, otherCells = f.fins.cells, on = refs(shape, d), off = refs(f.fins, d),
            otherUnits = f.covers, excluded = refs(others, d))))
    }
    return CoachStep(f.tactic!!, eliminations = refs(here or others, d), beats = beats, overview = whole)
}

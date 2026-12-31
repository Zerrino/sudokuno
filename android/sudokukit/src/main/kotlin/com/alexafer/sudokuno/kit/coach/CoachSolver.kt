package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.LogicalSolver
import com.alexafer.sudokuno.kit.Sudoku
import com.alexafer.sudokuno.kit.popcount

/**
 * Le moteur du Coach : trouve le coup logique le plus simple de tout le catalogue `Tactic`, et l'explique.
 *
 * Séparé de `LogicalSolver`, qui est figé (classement des grilles, codes partagés, score) : rien de ce que fait ce
 * moteur n'influence une grille générée. Traduction de CoachSolver.swift, à garder identique (mêmes coups, mêmes
 * explications, dans le même ordre) : le corpus `tools/coach-corpus.txt` le vérifie des deux côtés.
 *
 * Ce constructeur part d'un état précis (exercice, test). `givens` : chiffres de départ (nécessaires au seul rectangle
 * évitable), `null` si inconnus. `uniqueness` : autoriser les techniques qui supposent une solution unique, à n'activer
 * que sur une grille vérifiée.
 */
class CoachSolver(values: IntArray, candidates: IntArray, val givens: Grid?, val uniqueness: Boolean = true) {
    val values: IntArray = values.copyOf()
    val candidates: IntArray = candidates.copyOf()

    /** Depuis une partie en cours : `values` = chiffres posés (supposés justes). */
    constructor(values: IntArray, givens: Grid?, uniqueness: Boolean = true) :
        this(values, LogicalSolver(Grid(values)).candidates, givens, uniqueness)

    constructor(grid: Grid, uniqueness: Boolean = true) : this(grid.cells, grid.copy(), uniqueness)

    val isSolved: Boolean get() = values.none { it == 0 }

    /** Première case vide ayant le moins de candidats : celle qu'on révèle quand la logique est à court. */
    fun mostConstrainedCell(): Int = (0 until 81).filter { values[it] == 0 }.minBy { popcount(candidates[it]) }

    fun apply(step: CoachStep) {
        for (p in step.placements) place(p.cell, p.digit)
        for (e in step.eliminations) candidates[e.cell] = candidates[e.cell] and Sudoku.bit(e.digit).inv()
    }

    fun place(cell: Int, digit: Int) {
        values[cell] = digit
        candidates[cell] = 0
        val b = Sudoku.bit(digit).inv()
        for (p in Sudoku.peers[cell]) candidates[p] = candidates[p] and b
    }

    /**
     * Le coup le plus simple. `limit` : ne pas chercher au-delà de cette technique.
     * `solution` sert seulement à ne pas essayer des hypothèses justes dans les preuves par l'absurde ; sans elle,
     * ces preuves (FORCING_CHAIN et FORCING_NET) ne sont pas cherchées.
     */
    fun nextStep(limit: Tactic = Tactic.FORCING_NET, solution: Grid? = null): CoachStep? {
        val board = CoachBoard(this)
        if (board.isBroken) return null
        for (stage in CoachBoard.stages) {
            if (stage.first > limit) continue
            val step = stage.find(board, null)
            if (step != null && step.tactic <= limit) return step
        }
        return board.lastResort(limit, solution)
    }

    /** Un coup de cette technique précise, si la grille en contient un (exercices, campagne). */
    fun step(tactic: Tactic, solution: Grid? = null): CoachStep? {
        val board = CoachBoard(this)
        if (board.isBroken || (tactic.needsUniqueness && !uniqueness)) return null
        for (stage in CoachBoard.stages) {
            if (tactic !in stage.tactics) continue
            val step = stage.find(board, tactic)
            if (step != null && step.tactic == tactic) return step
        }
        return when (tactic) {
            Tactic.CELL_FORCING_NET, Tactic.REGION_FORCING_NET -> board.forcingNet(tactic)
            Tactic.FORCING_CHAIN, Tactic.FORCING_NET ->
                if (solution == null) null else board.proofStep(solution, nested = tactic == Tactic.FORCING_NET)?.takeIf { it.tactic == tactic }
            else -> null
        }
    }
}

/**
 * État d'une grille préparé pour la recherche : places de chaque chiffre, nombre de candidats…
 * Lit les tableaux du solveur sans les copier : ne vit que le temps d'une recherche, dans un seul fil d'exécution.
 */
internal class CoachBoard(s: CoachSolver) {
    val values: IntArray = s.values
    val cand: IntArray = s.candidates
    val givens: Grid? = s.givens
    val uniqueness: Boolean = s.uniqueness
    /** `places[d]` : cases où le chiffre d (1…9) est encore possible. */
    val places: Array<CellSet>
    val empty: CellSet
    val bivalue: List<Int>

    init {
        val lo = LongArray(10)
        val hi = LongArray(10)
        val free = ArrayList<Int>(81)
        val two = ArrayList<Int>()
        for (c in 0 until 81) {
            if (values[c] != 0) continue
            free.add(c)
            for (d in Sudoku.digits(cand[c])) if (c < 64) lo[d] = lo[d] or (1L shl c) else hi[d] = hi[d] or (1L shl (c - 64))
            if (popcount(cand[c]) == 2) two.add(c)
        }
        places = Array(10) { CellSet(lo[it], hi[it]) }
        empty = CellSet.of(free)
        bivalue = two
    }

    val isBroken: Boolean get() = empty.cells.any { cand[it] == 0 }

    /** Quand aucun motif ni aucune chaîne ne suffit, du plus lisible au plus long. */
    fun lastResort(limit: Tactic, solution: Grid?): CoachStep? {
        if (limit >= Tactic.FORCING_CHAIN && solution != null) proofStep(solution, nested = false)?.let { return it }
        if (limit >= Tactic.CELL_FORCING_NET) forcingNet(null)?.let { if (it.tactic <= limit) return it }
        if (limit >= Tactic.FORCING_NET && solution != null) return proofStep(solution, nested = true)
        return null
    }

    // Calculés au premier besoin, puis réutilisés par les étapes suivantes de la même recherche.
    private val graphs = arrayOfNulls<InferenceGraph>(InferenceGraph.Kind.entries.size)
    fun graph(kind: InferenceGraph.Kind): InferenceGraph =
        graphs[kind.ordinal] ?: InferenceGraph(this, kind).also { graphs[kind.ordinal] = it }

    /** Les ensembles presque verrouillés de 1 à `MAX_LOCKED_SET` cases. */
    val almostLockedSets: List<LockedSet> by lazy(LazyThreadSafetyMode.NONE) { lockedSets(MAX_LOCKED_SET) }

    /**
     * Une étape de recherche : les techniques qu'elle peut trouver, de la plus simple à la plus difficile.
     * Avec une technique en second argument, `find` ne rend que celle-là.
     */
    class Stage(vararg val tactics: Tactic, val find: (CoachBoard, Tactic?) -> CoachStep?) {
        val first: Tactic get() = tactics[0]
    }

    companion object {
        /** Longueur (en maillons) d'une chaîne qu'on suit encore sans se perdre. */
        private const val READABLE = 10

        private val ROWS_AND_COLUMNS = 0 until 18
        private val BOXES = 18 until 27
        private val singleDigitChains = listOf(Tactic.SKYSCRAPER, Tactic.TWO_STRING_KITE, Tactic.CRANE)

        /** L'ordre de recherche. Une technique plus simple passe toujours avant. */
        val stages: List<Stage> = listOf(
            Stage(Tactic.FULL_HOUSE) { b, _ -> b.fullHouse() },
            Stage(Tactic.HIDDEN_SINGLE_BOX) { b, _ -> b.hiddenSingle(BOXES, Tactic.HIDDEN_SINGLE_BOX) },
            Stage(Tactic.HIDDEN_SINGLE_LINE) { b, _ -> b.hiddenSingle(ROWS_AND_COLUMNS, Tactic.HIDDEN_SINGLE_LINE) },
            Stage(Tactic.NAKED_SINGLE) { b, _ -> b.nakedSingle() },
            Stage(Tactic.POINTING) { b, _ -> b.lockedCandidates(BOXES, Tactic.POINTING) },
            Stage(Tactic.CLAIMING) { b, _ -> b.lockedCandidates(ROWS_AND_COLUMNS, Tactic.CLAIMING) },
            Stage(Tactic.LOCKED_PAIR) { b, _ -> b.lockedSubset(2) },
            Stage(Tactic.NAKED_PAIR) { b, _ -> b.nakedSubset(2, Tactic.NAKED_PAIR) },
            Stage(Tactic.HIDDEN_PAIR) { b, _ -> b.hiddenSubset(2, Tactic.HIDDEN_PAIR) },
            Stage(Tactic.LOCKED_TRIPLE) { b, _ -> b.lockedSubset(3) },
            Stage(Tactic.NAKED_TRIPLE) { b, _ -> b.nakedSubset(3, Tactic.NAKED_TRIPLE) },
            Stage(Tactic.HIDDEN_TRIPLE) { b, _ -> b.hiddenSubset(3, Tactic.HIDDEN_TRIPLE) },
            Stage(Tactic.X_WING) { b, _ -> b.fish(2) },
            Stage(Tactic.SKYSCRAPER, Tactic.TWO_STRING_KITE, Tactic.CRANE) { b, only ->
                // Trois motifs cousins, trouvés par la même recherche : on garde le plus simple des trois.
                (if (only != null) listOf(only) else singleDigitChains)
                    .firstNotNullOfOrNull { b.chain(InferenceGraph.Kind.DIGIT, it, maxNodes = 4) }
            },
            Stage(Tactic.EMPTY_RECTANGLE) { b, _ -> b.chain(InferenceGraph.Kind.GROUPED_DIGIT, Tactic.EMPTY_RECTANGLE, maxNodes = 4) },
            Stage(Tactic.XY_WING) { b, _ -> b.xyWing() },
            Stage(Tactic.W_WING) { b, _ -> b.wWing() },
            Stage(Tactic.XYZ_WING) { b, _ -> b.xyzWing() },
            Stage(Tactic.SWORDFISH) { b, _ -> b.fish(3) },
            Stage(Tactic.NAKED_QUAD) { b, _ -> b.nakedSubset(4, Tactic.NAKED_QUAD) },
            Stage(Tactic.SIMPLE_COLORING) { b, _ -> b.coloring(multiDigit = false) },
            Stage(Tactic.REMOTE_PAIR) { b, _ -> b.remotePair() },
            Stage(
                Tactic.UNIQUE_RECTANGLE_1, Tactic.UNIQUE_RECTANGLE_2, Tactic.UNIQUE_RECTANGLE_4, Tactic.UNIQUE_RECTANGLE_5,
                Tactic.UNIQUE_RECTANGLE_6, Tactic.UNIQUE_RECTANGLE_3, Tactic.HIDDEN_RECTANGLE,
            ) { b, only -> b.uniqueRectangle(only) },
            Stage(Tactic.AVOIDABLE_RECTANGLE) { b, _ -> b.avoidableRectangle() },
            Stage(Tactic.BUG_PLUS_ONE) { b, _ -> b.bugPlusOne() },
            Stage(Tactic.EXTENDED_RECTANGLE) { b, _ -> b.extendedRectangle() },
            Stage(Tactic.HIDDEN_QUAD) { b, _ -> b.hiddenSubset(4, Tactic.HIDDEN_QUAD) },
            Stage(Tactic.FINNED_X_WING) { b, _ -> b.finnedFish(2, sashimi = false) },
            Stage(Tactic.SASHIMI_X_WING) { b, _ -> b.finnedFish(2, sashimi = true) },
            Stage(Tactic.JELLYFISH) { b, _ -> b.fish(4) },
            Stage(Tactic.FINNED_SWORDFISH) { b, _ -> b.finnedFish(3, sashimi = false) },
            Stage(Tactic.SASHIMI_SWORDFISH) { b, _ -> b.finnedFish(3, sashimi = true) },
            Stage(Tactic.FINNED_JELLYFISH) { b, _ -> b.finnedFish(4, sashimi = false) },
            Stage(Tactic.SASHIMI_JELLYFISH) { b, _ -> b.finnedFish(4, sashimi = true) },
            Stage(Tactic.WXYZ_WING) { b, _ -> b.alsXZ(4..4 step 1, Tactic.WXYZ_WING) },
            Stage(Tactic.ALS_XZ) { b, _ -> b.alsXZ(3..5 step 2, Tactic.ALS_XZ) },
            Stage(Tactic.SUE_DE_COQ) { b, _ -> b.sueDeCoq() },
            Stage(Tactic.FIREWORK_TRIPLE) { b, _ -> b.fireworkTriple() },
            Stage(Tactic.FIREWORK_QUAD) { b, _ -> b.fireworkQuad() },
            Stage(Tactic.ALIGNED_PAIR) { b, _ -> b.alignedPairExclusion() },
            Stage(Tactic.BIVALUE_ODDAGON) { b, _ -> b.bivalueOddagon() },
            Stage(Tactic.X_CHAIN) { b, _ -> b.chain(InferenceGraph.Kind.DIGIT, Tactic.X_CHAIN) },
            Stage(Tactic.GROUPED_X_CHAIN) { b, _ -> b.chain(InferenceGraph.Kind.GROUPED_DIGIT, Tactic.GROUPED_X_CHAIN) },
            Stage(Tactic.XY_CHAIN) { b, _ -> b.chain(InferenceGraph.Kind.BIVALUE, Tactic.XY_CHAIN) },
            Stage(Tactic.MEDUSA) { b, _ -> b.coloring(multiDigit = true) },
            Stage(Tactic.AIC) { b, _ -> b.chain(InferenceGraph.Kind.BASIC, Tactic.AIC, maxNodes = READABLE) },
            Stage(Tactic.GROUPED_AIC) { b, _ -> b.chain(InferenceGraph.Kind.GROUPED, Tactic.GROUPED_AIC, maxNodes = READABLE) },
            // Grands ensembles, puis chaînes longues : plus pénibles à suivre que ce qui précède.
            Stage(Tactic.ALS_XZ) { b, _ -> b.alsXZ(6..10 step 1, Tactic.ALS_XZ) },
            Stage(Tactic.ALS_XY_WING) { b, _ -> b.chain(InferenceGraph.Kind.LOCKED_SETS, Tactic.ALS_XY_WING, maxNodes = 6) },
            Stage(Tactic.AIC) { b, _ -> b.chain(InferenceGraph.Kind.BASIC, Tactic.AIC) },
            Stage(Tactic.GROUPED_AIC) { b, _ -> b.chain(InferenceGraph.Kind.GROUPED, Tactic.GROUPED_AIC) },
            Stage(Tactic.ALS_CHAIN) { b, _ -> b.chain(InferenceGraph.Kind.LOCKED_SETS, Tactic.ALS_CHAIN) },
            Stage(Tactic.ALS_AIC) { b, _ -> b.chain(InferenceGraph.Kind.EVERYTHING, Tactic.ALS_AIC) },
            Stage(Tactic.RECTANGLE_AIC) { b, _ ->
                if (b.uniqueness) b.chain(InferenceGraph.Kind.EVERYTHING_AND_RECTANGLES, Tactic.RECTANGLE_AIC) else null
            },
            Stage(Tactic.FRANKEN_SWORDFISH) { b, _ -> b.frankenFish() },
            Stage(Tactic.MUTANT_FISH) { b, _ -> b.mutantFish() },
            Stage(Tactic.TRIDAGON) { b, _ -> b.tridagon() },
            Stage(Tactic.SK_LOOP) { b, _ -> b.skLoopStep() },
            Stage(Tactic.EXOCET) { b, _ -> b.exocet() },
            Stage(Tactic.MULTI_SECTOR) { b, _ -> b.multiSectorLockedSet() },
            Stage(
                Tactic.DEATH_BLOSSOM, Tactic.KRAKEN_FISH, Tactic.TRIDAGON_CHAIN, Tactic.CELL_FORCING_CHAIN,
                Tactic.UNIT_FORCING_CHAIN, Tactic.CONTRADICTION_CHAIN,
            ) { b, only -> b.forcing(only) },
        )
    }
}

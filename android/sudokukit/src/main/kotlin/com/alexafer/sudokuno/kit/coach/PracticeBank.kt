package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.CandidateRef
import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.Placement
import com.alexafer.sudokuno.kit.SeededRandom
import com.alexafer.sudokuno.kit.Solver
import com.alexafer.sudokuno.kit.Sudoku

// Exercices par technique du Coach. Les grilles sont trouvées et vérifiées À L'AVANCE (`tools/coach/forge`), puis livrées dans
// un fichier texte commun à iOS et Android (`practice-bank.txt`, dans les ressources du moteur Swift). L'app ne fait que tirer une ligne, la
// transformer (chiffres, lignes, colonnes, transposition) et vérifier le résultat par UNE recherche du Coach.
//
// Traduction de PracticeBank.swift, à garder identique (mêmes tirages, dans le même ordre) : le corpus
// `tools/exercices-corpus.txt` le vérifie des deux côtés.
//
// À part du générateur figé : rien ici n'appelle `Generator`, `LogicalSolver.nextStep`, `Grader` ni `Scoring`. Aucun code de grille
// partagé ne doit dépendre de ce tirage : pour partager un exercice, mettre la grille dans le code.

private val practiceOrder: List<Tactic> =
    (CoachBoard.stages.flatMap { it.tactics.asList() } +
        listOf(Tactic.FORCING_CHAIN, Tactic.CELL_FORCING_NET, Tactic.REGION_FORCING_NET, Tactic.FORCING_NET)).distinct()

private val practiceRanks: IntArray = IntArray(Tactic.entries.size) { practiceOrder.indexOf(Tactic.entries[it]) }

private val practiceOnDemand: List<Tactic> = listOf(Tactic.MUTANT_JELLYFISH, Tactic.SET_EQUIVALENCE, Tactic.BLOSSOM_LOOP)

private val practiceTied: List<Tactic> = CoachBoard.stages.last().tactics.asList()

/**
 * Les techniques dans l'ordre où le moteur les essaie vraiment (`CoachBoard.stages`, puis les derniers recours). Ce n'est
 * pas l'ordre du catalogue : `CLUE_COVER`, par exemple, est essayée avant `X_WING`. Une technique essayée deux fois (petits
 * ensembles, puis grands) compte à sa première place.
 */
val Tactic.Companion.searchOrder: List<Tactic> get() = practiceOrder

val Tactic.searchRank: Int get() = practiceRanks[ordinal]

/** Le moteur ne les joue jamais de lui-même (`CoachBoard.stages`) : il faut les demander par `CoachSolver.step`. */
val Tactic.Companion.onDemand: List<Tactic> get() = practiceOnDemand

/**
 * La dernière étape du moteur (fleurs, poissons et motifs à chaînes, chaînes forcées) garde le coup le plus court de toutes ses
 * techniques. À longueur égale, la place des cases décide : transformer la grille peut donc changer la gagnante.
 */
internal val Tactic.Companion.tiedTogether: List<Tactic> get() = practiceTied

/** Les mouvements de lignes et de colonnes cassent une symétrie : ces techniques n'acceptent que ceux qui la gardent. */
internal val Tactic.needsSymmetry: Boolean get() = this == Tactic.GURTH_SYMMETRY || this == Tactic.ANTI_GURTH

/** À quoi sert la technique dans un exercice. `id` : la lettre écrite dans la banque (`rawValue` en Swift). */
enum class PracticeUsage(val id: String) {
    /**
     * Depuis le départ, le Coach arrive à cet état avec les seules techniques qui la précèdent (et elle-même), et aucune de
     * celles-là n'y trouve plus rien. Elle, si. (Exception : une chaîne de gardiens trop longue, que le Coach refuse de jouer.)
     */
    NECESSARY("n"),

    /**
     * Elle sort ici dans la résolution normale, mais une technique plus difficile a déjà servi avant. Rien de plus simple
     * n'est disponible dans cet état.
     */
    USED("u"),

    /**
     * Le coup existe dans un état que la résolution normale atteint, mais le Coach peut en choisir un autre. L'exercice doit
     * demander cette technique. Voir `PracticeExercise.simpler`.
     */
    PRESENT("p");

    companion object {
        fun fromId(id: String): PracticeUsage? = entries.firstOrNull { it.id == id }
    }
}

/** Un exercice : une grille, l'état où la technique s'applique, et le coup attendu. Ne pas modifier ses tableaux. */
class PracticeExercise(
    val tactic: Tactic,
    val usage: PracticeUsage,
    /** Usage `PRESENT` seulement : la technique plus simple que le Coach jouerait dans cet état. `null` : il n'y en a pas. */
    val simpler: Tactic?,
    val givens: Grid,
    val values: IntArray,
    val candidates: IntArray,
    /** Le coup que le moteur trouve dans cet état. Un autre coup juste de la même technique peut exister. */
    val placements: List<Placement>,
    val eliminations: List<CandidateRef>,
) {
    val solver: CoachSolver get() = CoachSolver(values, candidates, givens)

    /**
     * Le coup et son explication, en une recherche. `null` : l'exercice ne tient pas sa promesse.
     * Usage `NECESSARY` ou `USED` : c'est le coup que le Coach joue de lui-même ici, donc rien de plus simple n'existe. Sinon,
     * le coup de la technique demandée. `solution` ne sert qu'aux preuves par l'absurde (`FORCING_CHAIN`, `FORCING_NET`).
     */
    fun step(solution: Grid): CoachStep? {
        if (usage == PracticeUsage.PRESENT || tactic in practiceOnDemand) return solver.step(tactic, solution)
        val proofs = tactic >= Tactic.FORCING_CHAIN
        return solver.nextStep(if (proofs) Tactic.FORCING_NET else Tactic.CONTRADICTION_CHAIN, if (proofs) solution else null)
            ?.takeIf { it.tactic == tactic }
    }

    internal fun with(step: CoachStep): PracticeExercise =
        PracticeExercise(tactic, usage, simpler, givens, values, candidates, step.placements, step.eliminations)

    /** La ligne à écrire dans la banque. `origin` : une lettre, pour savoir d'où vient la grille (voir l'en-tête du fichier). */
    fun line(origin: String): String {
        val state = buildString(162) {
            for (c in 0 until 81) {
                val code = if (values[c] == 0) candidates[c] else (if (givens[c] != 0) 512 else 528) + values[c]
                append(SIGNS[code / 32]).append(SIGNS[code % 32])
            }
        }
        fun place(cell: Int, digit: Int) = "${cell / 9 + 1}${cell % 9 + 1}$digit"
        val moves = placements.map { "=" + place(it.cell, it.digit) } + eliminations.map { "-" + place(it.cell, it.digit) }
        return "${usage.id};${simpler?.id ?: ""};$origin;$state;${moves.joinToString(" ")}"
    }

    override fun equals(other: Any?): Boolean =
        other is PracticeExercise && tactic == other.tactic && usage == other.usage && simpler == other.simpler && givens == other.givens &&
            values.contentEquals(other.values) && candidates.contentEquals(other.candidates) &&
            placements == other.placements && eliminations == other.eliminations

    override fun hashCode(): Int = 31 * (31 * tactic.ordinal + values.contentHashCode()) + candidates.contentHashCode()

    override fun toString(): String = "${tactic.id} ${line("")}"

    companion object {
        private const val SIGNS = "0123456789abcdefghijklmnopqrstuv"

        /**
         * Une ligne de la banque : `usage;plus simple;origine;état;coup`. État : deux signes par case en base 32, soit les candidats
         * (1…511), soit 512 + un chiffre de départ, soit 528 + un chiffre trouvé. Coup : `=` pour un chiffre placé, `-` pour un
         * candidat retiré, puis ligne, colonne, chiffre (`-512` : retirer le 2 en L5C1). `null` : ligne abîmée.
         */
        fun parse(tactic: Tactic, line: String): PracticeExercise? {
            val parts = line.split(';')
            if (parts.size != 5 || parts[3].length != 162) return null
            val usage = PracticeUsage.fromId(parts[0]) ?: return null
            val simpler = if (parts[1].isEmpty()) null else Tactic.fromId(parts[1]) ?: return null
            val givens = Grid()
            val values = IntArray(81)
            val candidates = IntArray(81)
            for (c in 0 until 81) {
                val high = SIGNS.indexOf(parts[3][c * 2])
                val low = SIGNS.indexOf(parts[3][c * 2 + 1])
                if (high < 0 || low < 0) return null
                when (val code = high * 32 + low) {
                    in 1..511 -> candidates[c] = code
                    in 513..521 -> { values[c] = code - 512; givens[c] = code - 512 }
                    in 529..537 -> values[c] = code - 528
                    else -> return null
                }
            }
            val placements = ArrayList<Placement>()
            val eliminations = ArrayList<CandidateRef>()
            for (move in parts[4].split(' ')) {
                if (move.isEmpty()) continue
                if (move.length != 4 || (1..3).any { move[it] !in '1'..'9' }) return null
                val cell = (move[1] - '1') * 9 + (move[2] - '1')
                val digit = move[3] - '0'
                when (move[0]) {
                    '=' -> placements.add(Placement(cell, digit))
                    '-' -> eliminations.add(CandidateRef(cell, digit))
                    else -> return null
                }
            }
            if (placements.isEmpty() && eliminations.isEmpty()) return null
            return PracticeExercise(tactic, usage, simpler, givens, values, candidates, placements, eliminations)
        }
    }
}

/** Ce que la banque peut promettre pour une technique. `id` : le mot écrit dans la banque (`rawValue` en Swift). */
enum class PracticeStatus(val id: String) {
    /** Assez d'exercices, venant d'assez de solutions réellement différentes. */
    NEW("NOUVELLES"),

    /** Peu de solutions différentes : on varie surtout en transformant les mêmes. */
    VARIANTS("VARIANTES"),

    /** Une réserve à connaître, écrite dans `tools/coach/lots/Generateur.md`. */
    LIMITED("LIMITE");

    companion object {
        fun fromId(id: String): PracticeStatus? = entries.firstOrNull { it.id == id }
    }
}

/**
 * Les exercices livrés. Lecture, tirage, variante : tout est déterministe.
 *
 * `text` : contenu de `practice-bank.txt`. `#` commentaire, `@technique statut`, puis un exercice par ligne.
 */
class PracticeBank(text: String) {
    class Shelf(val status: PracticeStatus, val exercises: List<PracticeExercise>)

    val shelves: Map<Tactic, Shelf>

    /** Lignes refusées (technique inconnue de cette version, ligne abîmée) : l'app s'en passe, un test exige zéro. */
    val rejected: Int

    init {
        val exercises = HashMap<Tactic, ArrayList<PracticeExercise>>()
        val status = LinkedHashMap<Tactic, PracticeStatus>()
        var current: Tactic? = null
        var bad = 0
        for (line in text.splitToSequence(*LINE_ENDS)) {
            if (line.isEmpty() || line.startsWith('#')) continue
            if (line.startsWith('@')) {
                val head = line.drop(1).split(' ').filter { it.isNotEmpty() }
                val tactic = head.firstOrNull()?.let { Tactic.fromId(it) }
                val word = if (head.size == 2) PracticeStatus.fromId(head[1]) else null
                if (tactic != null && word != null) {
                    status[tactic] = word
                    current = tactic
                } else {
                    current = null
                    bad++
                }
                continue
            }
            val exercise = current?.let { PracticeExercise.parse(it, line) }
            if (exercise != null) exercises.getOrPut(exercise.tactic) { ArrayList() }.add(exercise) else bad++
        }
        shelves = status.mapValues { Shelf(it.value, exercises[it.key] ?: emptyList()) }
        rejected = bad
    }

    /** Un exercice prêt à jouer, avec sa solution et son coup expliqué. */
    class Draw(
        val exercise: PracticeExercise,
        val solution: Grid,
        val step: CoachStep,
        /** Rang de la grille d'origine dans la banque : pour ne pas redonner la même tout de suite. */
        val index: Int,
        /** `false` : aucune variante essayée ne convenait, c'est la grille de la banque telle quelle. */
        val isVariant: Boolean,
    )

    /**
     * Tire un exercice. Même technique, même graine, même banque, même moteur : même résultat.
     *
     * Transformer une grille peut changer le coup que le moteur voit en premier : chaque variante est revérifiée par une recherche, et
     * remplacée par la suivante si la technique n'y sort pas. À la fin, on rend la grille d'origine, revérifiée elle aussi. Si
     * même elle échoue (moteur changé sans refaire la banque), on passe à l'exercice suivant. `null` : rien à donner, jamais
     * une grille sans la technique. À appeler hors du fil de l'écran : les preuves par l'absurde prennent un instant.
     */
    fun draw(tactic: Tactic, seed: ULong): Draw? {
        val list = shelves[tactic]?.exercises.orEmpty()
        if (list.isEmpty()) return null
        val rng = SeededRandom(seed)
        val first = rng.nextBelow(list.size)
        for (k in list.indices) {
            val index = (first + k) % list.size
            val base = list[index]
            val solution = Solver.solutions(base.givens, limit = 2)?.singleOrNull() ?: continue
            present(base, solution, rng)?.let { return Draw(it.exercise, it.solution, it.step, index, isVariant = it.move != null) }
        }
        return null
    }

    /** Un exercice sous une présentation vérifiée. `move` : la transformation, `null` si c'est l'exercice tel quel. */
    internal class Presented(val exercise: PracticeExercise, val solution: Grid, val step: CoachStep, val move: PracticeMove?)

    companion object {
        /** La banque livrée, lue au premier usage. À appeler hors du fil de l'écran. */
        val shared: PracticeBank by lazy { PracticeBank(PracticeBank::class.java.getResource("/practice-bank.txt")!!.readText()) }

        /** Essais de variantes avant de rendre la grille d'origine. */
        internal const val ATTEMPTS = 6

        /** Les fins de ligne reconnues par Swift (`Character.isNewline`). */
        internal val LINE_ENDS = charArrayOf('\n', '\r', '\u000B', '\u000C', '\u0085', '\u2028', '\u2029')

        /** Cet exercice sous une autre présentation, revérifié, ou tel quel si aucune ne convient (`move` : `null`). */
        internal fun present(base: PracticeExercise, solution: Grid, rng: SeededRandom): Presented? {
            repeat(ATTEMPTS) {
                val move = PracticeMove(base, rng)
                val one = move.apply(base)
                val full = Grid(move.apply(solution.cells))
                check(one, full)?.let { return Presented(one.with(it), full, it, move) }
            }
            return check(base, solution)?.let { Presented(base.with(it), solution, it, null) }
        }

        /** Le coup de la technique dans cet état, s'il existe, s'il fait quelque chose et s'il est conforme à la solution. */
        internal fun check(e: PracticeExercise, solution: Grid): CoachStep? = e.step(solution)?.takeIf { s ->
            s.tactic == e.tactic && (s.placements.isNotEmpty() || s.eliminations.isNotEmpty()) &&
                s.placements.all { e.values[it.cell] == 0 && solution[it.cell] == it.digit } &&
                s.eliminations.all { e.candidates[it.cell] and Sudoku.bit(it.digit) != 0 && solution[it.cell] != it.digit }
        }
    }
}

/**
 * Une transformation qui garde toute la logique d'un ÉTAT : départs, chiffres trouvés, candidats, coup. `GridTransform` est du même
 * genre, mais ne connaît que les grilles et ne sait pas garder une symétrie.
 *
 * `symmetry` : mouvement à garder (mêmes règles que `SymmetricPuzzles.variant` en Swift).
 */
class PracticeMove internal constructor(symmetry: GridSymmetry?, rng: SeededRandom) {
    /** La case i reçoit le contenu de la case `source[i]`. */
    internal val source: IntArray

    /** Nouveau chiffre de chaque chiffre (indice 0 : case vide). */
    internal val digits: IntArray

    constructor(e: PracticeExercise, rng: SeededRandom) : this(if (e.tactic.needsSymmetry) closestSymmetry(e.givens) else null, rng)

    init {
        val d = IntArray(9) { it + 1 }
        rng.shuffle(d)
        digits = intArrayOf(0) + d

        /** Bandes et lignes au hasard. */
        fun anyOrder(): IntArray {
            val bands = intArrayOf(0, 1, 2)
            rng.shuffle(bands)
            val out = IntArray(9)
            for ((i, b) in bands.withIndex()) {
                val inner = intArrayOf(0, 1, 2)
                rng.shuffle(inner)
                for (j in 0 until 3) out[i * 3 + j] = b * 3 + inner[j]
            }
            return out
        }

        /** Deux lignes opposées restent opposées, celle du milieu reste au milieu. */
        fun centredOrder(): IntArray {
            val top = intArrayOf(0, 1, 2)
            rng.shuffle(top)
            if (rng.nextBool()) for (i in 0 until 3) top[i] = 8 - top[i]
            val middle = if (rng.nextBool()) 3 else 5
            return top + intArrayOf(middle, 4, 8 - middle) + IntArray(3) { 8 - top[2 - it] }
        }

        val rows = if (symmetry == GridSymmetry.HALF_TURN || symmetry == GridSymmetry.QUARTER_TURN) centredOrder() else anyOrder()
        val columns = when (symmetry) {
            null -> anyOrder()
            GridSymmetry.HALF_TURN -> centredOrder()
            GridSymmetry.DIAGONAL, GridSymmetry.QUARTER_TURN -> rows
            GridSymmetry.ANTIDIAGONAL -> IntArray(9) { 8 - rows[8 - it] }
        }
        val transpose = symmetry == null && rng.nextBool()
        source = IntArray(81) { i -> if (transpose) rows[i % 9] * 9 + columns[i / 9] else rows[i / 9] * 9 + columns[i % 9] }
    }

    internal fun apply(cells: IntArray): IntArray = IntArray(81) { digits[cells[source[it]]] }

    private fun applyMask(mask: Int): Int = Sudoku.digits(mask).fold(0) { m, d -> m or Sudoku.bit(digits[d]) }

    fun apply(e: PracticeExercise): PracticeExercise {
        val place = IntArray(81)
        for ((to, from) in source.withIndex()) place[from] = to
        // Rien de plus simple n'apparaît, mais une technique de la même étape peut passer devant : on ne promet plus que la présence.
        val usage = if (e.tactic in practiceTied) PracticeUsage.PRESENT else e.usage
        return PracticeExercise(
            e.tactic, usage, e.simpler, Grid(apply(e.givens.cells)), apply(e.values), IntArray(81) { applyMask(e.candidates[source[it]]) },
            e.placements.map { Placement(place[it.cell], digits[it.digit]) },
            e.eliminations.map { CandidateRef(place[it.cell], digits[it.digit]) },
        )
    }

    internal companion object {
        /** La symétrie que les départs respectent le mieux : toutes, ou toutes sauf un indice. */
        fun closestSymmetry(g: Grid): GridSymmetry =
            GridSymmetry.entries.minBy { s -> (0 until 81).count { (g[it] == 0) != (g[s.image[it]] == 0) } }
    }
}

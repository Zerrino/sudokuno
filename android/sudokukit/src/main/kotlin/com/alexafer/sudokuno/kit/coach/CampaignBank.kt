package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.CandidateRef
import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.Placement
import com.alexafer.sudokuno.kit.SeededRandom
import com.alexafer.sudokuno.kit.Solver
import com.alexafer.sudokuno.kit.Sudoku

// Les exercices et les grilles de la campagne. `campaign.txt`, commun à iOS et Android (dans les ressources du moteur Swift), est
// fabriqué et vérifié par `tools/coach/campagne` : il range les exercices de `practice-bank.txt` du plus lisible au plus chargé et
// donne TOUS les coups connus de chacun. L'app tire, transforme, revérifie par une recherche du Coach, puis juge sans chercher.
//
// Traduction de CampaignBank.swift, à garder identique (mêmes tirages, dans le même ordre).

/** Un exercice de la campagne, prêt à jouer. */
class CampaignExercise internal constructor(
    /** À donner à `CampaignProgress`. Le même pour toutes les présentations de l'exercice. */
    val id: String,
    val chapter: Campaign.Chapter,
    val role: Role,
    /** L'état à montrer : départs, chiffres posés, candidats (ceux déjà retirés avant ce coup n'y sont plus). */
    val practice: PracticeExercise,
    val solution: Grid,
    /** Le coup demandé, expliqué. */
    val step: CoachStep,
    /** Les coups acceptés, celui demandé d'abord. */
    val moves: List<CampaignMove>,
) {
    enum class Role { GUIDED, SOLO, MIXED }

    val tactic: Tactic get() = practice.tactic

    /** Un exercice mélangé ne dit pas le nom de la technique. */
    val isNamed: Boolean get() = role != Role.MIXED
    val showsCandidates: Boolean get() = chapter.showsCandidates

    /**
     * Juge la grille du joueur : ses chiffres, et les candidats qu'il a laissés (`null` : rien n'est affiché, chapitre 1). Tout est
     * comparé à l'état de départ, donc un retrait annulé ne compte pas.
     */
    fun judge(values: IntArray, candidates: IntArray? = null): CampaignJudgement {
        val placed = ArrayList<Placement>()
        val removed = ArrayList<CandidateRef>()
        for (c in 0 until 81) {
            if (practice.values[c] != 0) continue
            if (values[c] != 0) {
                placed.add(Placement(c, values[c]))
            } else if (candidates != null) {
                for (d in Sudoku.digits(practice.candidates[c] and candidates[c].inv())) removed.add(CandidateRef(c, d))
            }
        }
        return CampaignJudge.judge(placed, removed, moves, practice.candidates, solution)
    }

    /**
     * Les zones à regarder (`Sudoku.units`), tirées de l'explication, sans montrer les cases du coup. Montrées d'office dans un
     * exercice guidé ; première aide dans les autres.
     */
    val zone: List<Int> get() = zone(step, practice.values)

    /** Où regarder, puis le motif, puis l'explication complète. */
    enum class Aid { ZONE, PATTERN, EXPLANATION }

    data class Help(
        val units: List<Int>,
        /** Chiffre à chercher (singletons cachés seulement). */
        val digit: Int? = null,
        /** Ce qu'il faut montrer. Singletons, deuxième aide : une image sans phrase, car les phrases du Coach donnent déjà la case. */
        val beats: List<Beat> = emptyList(),
        val paint: Paint? = null,
    )

    /** Chaque aide contient la précédente. Dès la première, l'exercice ne compte plus (`CampaignProgress.finish`). */
    fun help(aid: Aid): Help = when (aid) {
        Aid.ZONE -> Help(zone)
        Aid.PATTERN -> {
            val o = step.overview
            when {
                !tactic.isPlacement -> Help(zone, beats = step.beats.filter { it.role == Beat.Role.LOOK })
                // Case pleine : sa zone. Singleton caché : le chiffre, sa zone, ceux qui ferment les autres cases. Singleton nu : la case.
                tactic == Tactic.NAKED_SINGLE -> Help(zone, paint = Paint(units = o.units, cells = o.cells))
                else -> Help(
                    o.units, digit = if (tactic == Tactic.FULL_HOUSE) null else step.placements[0].digit,
                    paint = Paint(units = o.units, otherCells = o.otherCells),
                )
            }
        }
        Aid.EXPLANATION -> Help(zone, beats = step.beats, paint = step.overview)
    }

    internal companion object {
        fun zone(step: CoachStep, values: IntArray): List<Int> {
            val look = step.beats.firstOrNull { it.role == Beat.Role.LOOK }?.paint
            val o = step.overview
            var units = o.units.ifEmpty { look?.units.orEmpty() + look?.otherUnits.orEmpty() }.distinct().sorted()
            val targets = (step.placements.map { it.cell } + step.eliminations.map { it.cell }).toSet()
            val pattern = (o.cells + (o.on + o.off).map { it.cell }).toSet() + targets
            // Deux zones qui se croisent sur une case du motif la désigneraient.
            val crossing = pattern.any { c -> units.count { c in Sudoku.units[it] } > 1 }
            // Sans zone dans l'explication : les blocs du motif. Pour un chiffre à poser, le seul bloc de sa case.
            if (units.isEmpty() || crossing) units = (if (step.placements.isEmpty()) pattern else targets).map { 18 + Sudoku.box(it) }.distinct().sorted()

            // Il faut au moins deux autres cases vides, sinon la zone donne la réponse : on montre alors une bande entière de trois blocs.
            fun open(units: List<Int>): Int = (0 until 81).count { c -> values[c] == 0 && c !in targets && units.any { c in Sudoku.units[it] } }
            val c = targets.minOrNull()
            if (open(units) < 2 && c != null) {
                val across = List(3) { 18 + Sudoku.box(c) / 3 * 3 + it }
                val down = List(3) { 18 + Sudoku.box(c) % 3 + it * 3 }
                units = if (open(across) >= open(down)) across else down
            }
            return units
        }
    }
}

/** Une grille entière de fin de chapitre. */
class CampaignGrid internal constructor(
    val id: String,
    val chapter: Campaign.Chapter,
    val givens: Grid,
    val solution: Grid,
    /** Les techniques du chapitre que le Coach y joue. */
    val tactics: List<Tactic>,
) {
    /** Le prochain coup, avec les seules techniques déjà vues. Partir des chiffres justes du joueur. */
    fun nextStep(solver: CoachSolver): CoachStep? = solver.nextStep(among = chapter.learned)
}

/**
 * `text` : contenu de `campaign.txt`. `#` commentaire ; `campaign N` : version ; `@etats technique` : états en plus, écrits comme dans
 * `practice-bank.txt` ; `@exercices technique`, `@melange chapitre`, `@grilles chapitre`, puis une ligne par exercice ou par grille,
 * dans l'ordre où les donner.
 *
 * Exercice : `identifiant coup coup…`. Un coup est une suite de codes de deux signes en base 32 (case × 9 + chiffre − 1), `=` devant
 * un chiffre à poser ; les autres sont à retirer. `technique:` change la technique des coups suivants ; la première est celle du
 * coup demandé. Grille : `départs technique,technique`.
 */
class CampaignBank(text: String, internal val practice: PracticeBank) {
    internal data class Entry(val id: String, val tactic: Tactic, val moves: List<CampaignMove>)
    internal data class GridEntry(val id: String, val givens: Grid, val tactics: List<Tactic>)

    /** États qui ne sont que dans `campaign.txt` (chapitre 1). */
    internal val states: Map<Tactic, List<PracticeExercise>>
    internal val lessons: Map<Tactic, List<Entry>>
    internal val mixes: Map<Campaign.Chapter, List<Entry>>
    internal val grids: Map<Campaign.Chapter, List<GridEntry>>

    /** Lignes refusées : l'app s'en passe, un test exige zéro. */
    val rejected: Int

    private sealed interface Part {
        class States(val tactic: Tactic) : Part
        class Lessons(val tactic: Tactic) : Part
        class Mix(val chapter: Campaign.Chapter) : Part
        class Grids(val chapter: Campaign.Chapter) : Part
    }

    init {
        val states = HashMap<Tactic, ArrayList<PracticeExercise>>()
        val lessons = HashMap<Tactic, ArrayList<Entry>>()
        val mixes = HashMap<Campaign.Chapter, ArrayList<Entry>>()
        val grids = HashMap<Campaign.Chapter, ArrayList<GridEntry>>()

        /** Range une ligne dans sa partie. `false` : ligne refusée. */
        fun read(part: Part?, line: String, words: List<String>): Boolean {
            fun <K, V> HashMap<K, ArrayList<V>>.store(key: K, value: V?): Boolean = value != null && getOrPut(key) { ArrayList() }.add(value)
            return when (part) {
                is Part.States -> states.store(part.tactic, PracticeExercise.parse(part.tactic, line))
                is Part.Lessons -> lessons.store(part.tactic, entry(words, part.tactic))
                is Part.Mix -> mixes.store(part.chapter, entry(words, null))
                is Part.Grids -> grids.store(part.chapter, gridEntry(words))
                null -> false
            }
        }

        var part: Part? = null
        var known = false
        var bad = 0
        for (line in text.splitToSequence(*PracticeBank.LINE_ENDS)) {
            if (line.isEmpty() || line.startsWith('#')) continue
            val words = words(line)
            val head = words.firstOrNull().orEmpty()
            val name = if (words.size == 2) words[1] else ""
            when {
                head == "campaign" -> {
                    known = name.toIntOrNull() == VERSION
                    if (!known) bad++
                }
                !known -> bad++
                head.startsWith('@') -> {
                    part = when (head) {
                        "@etats" -> Tactic.fromId(name)?.let { Part.States(it) }
                        "@exercices" -> Tactic.fromId(name)?.let { Part.Lessons(it) }
                        "@melange" -> Campaign.Chapter.fromId(name)?.let { Part.Mix(it) }
                        "@grilles" -> Campaign.Chapter.fromId(name)?.let { Part.Grids(it) }
                        else -> null
                    }
                    if (part == null) bad++
                }
                !read(part, line, words) -> bad++
            }
        }
        this.states = states
        this.lessons = lessons
        this.mixes = mixes
        this.grids = grids
        rejected = bad
    }

    // --- Tirage ---

    /**
     * Le prochain exercice d'une technique, guidé ou seul (même réserve). Même graine, même progression : même exercice.
     * D'abord ceux jamais montrés, des plus lisibles aux plus chargés ; ensuite, ceux montrés le moins souvent. Pas un exercice déjà
     * réussi, tant qu'il en reste un autre. À appeler hors du fil de l'écran. `null` : rien à donner.
     */
    fun exercise(tactic: Tactic, role: CampaignExercise.Role, progress: CampaignProgress, seed: ULong): CampaignExercise? {
        if (role == CampaignExercise.Role.MIXED) return null
        val list = lessons[tactic] ?: return null
        val chapter = Campaign.chapter(of = tactic) ?: return null
        return first(list, chapter, role, progress, progress.solved(tactic), SeededRandom(seed))
    }

    /** Le prochain exercice mélangé. Il est d'une technique du chapitre, la moins vue parmi les mélanges déjà réussis. */
    fun mixed(chapter: Campaign.Chapter, progress: CampaignProgress, seed: ULong): CampaignExercise? {
        val list = mixes[chapter] ?: return null
        val done = progress.mixed[chapter.id].orEmpty()
        val rng = SeededRandom(seed)
        val order = IntArray(chapter.tactics.size) { it }
        rng.shuffle(order)
        // Tri stable : à égalité, l'ordre du hasard reste.
        for (t in order.map { chapter.tactics[it] }.sortedBy { t -> list.count { it.tactic == t && it.id in done } }) {
            first(list.filter { it.tactic == t }, chapter, CampaignExercise.Role.MIXED, progress, done, rng)?.let { return it }
        }
        return null
    }

    fun grid(chapter: Campaign.Chapter, progress: CampaignProgress, seed: ULong): CampaignGrid? {
        val list = grids[chapter] ?: return null
        val rng = SeededRandom(seed)
        val id = order(list.map { it.id }, progress, progress.grids[chapter.id].orEmpty(), rng).firstOrNull() ?: return null
        val e = list.first { it.id == id }
        val givens = PuzzleVariant(rng).apply(e.givens)
        return Solver.solve(givens)?.let { CampaignGrid(id, chapter, givens, it, e.tactics) }
    }

    private fun first(
        list: List<Entry>, chapter: Campaign.Chapter, role: CampaignExercise.Role, progress: CampaignProgress, done: Set<String>, rng: SeededRandom,
    ): CampaignExercise? {
        for (id in order(list.map { it.id }, progress, done, rng)) {
            val e = list.first { it.id == id }
            val base = state(e) ?: continue
            exercise(base, e, chapter, role, rng)?.let { return it }
        }
        return null
    }

    /** L'état d'un exercice, tel qu'il sera montré. `null` : la banque d'exercices a changé sans refaire `campaign.txt`. */
    internal fun state(e: Entry): PracticeExercise? {
        val found = practice.shelves[e.tactic]?.exercises.orEmpty().firstOrNull { id(it) == e.id }
            ?: states[e.tactic].orEmpty().firstOrNull { id(it) == e.id }
        return if (e.tactic in Campaign.Chapter.FIRST_STEPS.tactics) found?.onDigitsAlone else found
    }

    companion object {
        const val VERSION = 1

        /** La banque livrée. À appeler hors du fil de l'écran. */
        val shared: CampaignBank by lazy {
            CampaignBank(CampaignBank::class.java.getResource("/campaign.txt")!!.readText(), PracticeBank.shared)
        }

        /** Combien d'exercices, parmi les plus lisibles qui restent, le tirage peut choisir. */
        internal const val WINDOW = 3

        private fun words(line: String): List<String> = line.split(' ').filter { it.isNotEmpty() }

        private fun entry(words: List<String>, tactic: Tactic?): Entry? {
            var current = tactic
            val moves = ArrayList<CampaignMove>()
            for (w in words.drop(1)) {
                if (w.endsWith(':')) {
                    current = Tactic.fromId(w.dropLast(1)) ?: return null
                    continue
                }
                moves.add(CampaignMove.parse(current ?: return null, w) ?: return null)
            }
            return if (moves.isEmpty() || words[0].length != 8) null else Entry(words[0], moves[0].tactic, moves)
        }

        private fun gridEntry(words: List<String>): GridEntry? {
            if (words.size != 2 || words[0].length != 81) return null
            val givens = Grid.parse(words[0]) ?: return null
            val tactics = words[1].split(',').filter { it.isNotEmpty() }.map { Tactic.fromId(it) ?: return null }
            return if (tactics.isEmpty()) null else GridEntry(hash(givens.cells), givens, tactics)
        }

        /** FNV-1a 32 bits, en huit signes. `bytes` : des valeurs de 0 à 255. */
        internal fun hash(bytes: IntArray): String =
            bytes.fold(0x811C9DC5.toInt()) { h, b -> (h xor b) * 0x01000193 }.toUInt().toString(16).padStart(8, '0')

        /** Identifiant d'un exercice : sa technique et son état. Il ne dépend pas de sa place dans la banque. */
        internal fun id(e: PracticeExercise): String {
            val name = e.tactic.id
            return hash(
                IntArray(name.length) { name[it].code } + e.givens.cells + e.values +
                    IntArray(162) { if (it % 2 == 0) e.candidates[it / 2] shr 8 else e.candidates[it / 2] and 255 },
            )
        }

        /** Ordre des essais : un tirage parmi les premiers des moins montrés, puis les autres (si un exercice ne tenait plus sa promesse). */
        internal fun order(ids: List<String>, progress: CampaignProgress, done: Set<String>, rng: SeededRandom): List<String> {
            fun seen(id: String): Long = progress.seen[id] ?: 0
            val pool = ids.filter { it !in done }.ifEmpty { ids }
            val least = pool.minOfOrNull(::seen) ?: return emptyList()
            val free = pool.filter { seen(it) == least }
            val id = free[rng.nextBelow(minOf(WINDOW, free.size))]
            return listOf(id) + ids.filter { it != id }
        }

        internal fun exercise(
            base: PracticeExercise, e: Entry, chapter: Campaign.Chapter, role: CampaignExercise.Role, rng: SeededRandom,
        ): CampaignExercise? {
            val solution = Solver.solutions(base.givens, limit = 2)?.singleOrNull() ?: return null
            val p = PracticeBank.present(base, solution, rng) ?: return null
            val asked = CampaignMove(p.step)
            val known = if (p.move == null) e.moves else e.moves.map { p.move.apply(it) }
            // Le Coach peut choisir un autre des coups connus dans cette présentation : c'est lui qu'on explique, donc lui qu'on demande.
            val moves = listOf(asked) + known.filter { it.placements != asked.placements || it.eliminations != asked.eliminations }
            return CampaignExercise(e.id, chapter, role, p.exercise, p.solution, p.step, moves)
        }
    }
}

internal fun PracticeMove.apply(m: CampaignMove): CampaignMove = CampaignMove(
    m.tactic, m.placements.map { Placement(source.indexOf(it.cell), digits[it.digit]) },
    m.eliminations.map { CandidateRef(source.indexOf(it.cell), digits[it.digit]) },
)

/** Le même état avec les seuls chiffres posés : on oublie les candidats que d'autres coups avaient retirés. */
internal val PracticeExercise.onDigitsAlone: PracticeExercise
    get() = PracticeExercise(tactic, usage, simpler, givens, values, CoachSolver(values, givens).candidates, placements, eliminations)

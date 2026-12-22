package com.alexafer.sudokuno.kit

/*
 * Score d'une partie, chiffre par chiffre (version 4). Traduction exacte de Scoring.swift : mêmes points.
 *
 * Règle (depuis la version 3) : chaque goulot franchi est payé une fois, quel que soit l'ordre d'écriture.
 * - Le moteur garde ce que le joueur sait : ses chiffres justes, plus tout ce qu'il a fallu déduire pour les trouver.
 * - Pour juger un chiffre juste, il rejoue `LogicalSolver.nextStep` depuis cet état (singletons d'autres cases compris,
 *   faits « de tête ») jusqu'à connaître la case. Trouvé : déduit ; sinon, ou après un essai faux dans la case : chance.
 * - Un goulot = les coups sans chiffre posé qui mènent au chiffre suivant (n'importe où). Il rapporte une fois les points
 *   de sa technique la plus difficile, au coup qui le franchit ; un chiffre déjà connu vaut un singleton (10).
 * - Donc tout ordre d'écriture de chiffres déductibles donne les mêmes points de technique que l'ordre de l'explication :
 *   remplir d'abord les cases dures ne rapporte ni plus ni moins. Seule la vitesse change (× 0,5 à 1,5 selon le temps
 *   depuis le chiffre juste précédent et la technique la plus difficile du coup).
 * Version 4 : une case ne compte qu'une erreur tant qu'elle n'a pas reçu son chiffre juste (`MistakeCounter`, même règle
 * que `GameSession` dans l'app). −25 par erreur ainsi comptée.
 */

/** Un changement de chiffre pendant la partie (0 = case effacée). `hint` : joué par un indice. `time` : secondes écoulées. */
data class ScoredMove(val cell: Int, val digit: Int, val hint: Boolean, val time: Int = 0)

/** Le jugement d'un coup, pour le score et pour le commentaire du replay. */
sealed class MoveJudgement {
    /** Chiffre juste, et la logique permettait de le trouver : `technique` est la plus difficile qu'il fallait. */
    data class Deduced(val technique: Technique) : MoveJudgement()
    /** Chiffre juste, mais rien ne permettait encore de le connaître : un coup de chance. */
    data object Guessed : MoveJudgement()
    /** Chiffre juste trouvé après un essai faux dans la même case : compté comme un coup de chance. */
    data object Corrected : MoveJudgement()
    /** Chiffre juste, donné par un indice. */
    data object Hinted : MoveJudgement()
    /** Chiffre faux. */
    data object Mistake : MoveJudgement()
    /** Case effacée. */
    data object Erased : MoveJudgement()
    /** Chiffre juste déjà jugé : effacé puis reposé. */
    data object Repeated : MoveJudgement()
}

/**
 * `easiest` : pour un chiffre déduit, la technique qui donne les points de ce coup (la plus difficile des goulots qu'il
 * franchit) ; depuis la version 3, toujours égale à celle de `Deduced`, gardée pour compatibilité.
 * `speedPermille` : bonus de rapidité (1000 = temps de référence ; 500 à 1500), 0 si sans objet.
 */
data class MoveVerdict(val judgement: MoveJudgement, val points: Int, val speedPermille: Int, val easiest: Technique? = null)

data class GameScore(
    val total: Int,
    /** Chiffres justes que la logique permettait de trouver à ce moment-là. */
    val deduced: Int,
    /** Chiffres justes posés sans pouvoir les connaître : des coups de chance. */
    val guessed: Int,
    /** Chiffres donnés par un indice. */
    val hinted: Int,
    /** Rapidité moyenne des chiffres déduits, en millièmes (1000 = temps de référence). */
    val timePermille: Int,
    /** Version du calcul (null = première version, à recalculer). */
    val version: Int?,
    /** Technique la plus difficile qui a rapporté des points (`ordinal` de `Technique`). */
    val hardest: Int?,
) {
    val hardestTechnique: Technique? get() = hardest?.let { Technique.entries.getOrNull(it) }
    val isCurrent: Boolean get() = version == Scoring.VERSION
}

object Scoring {
    const val VERSION = 4

    /** Points d'un chiffre trouvé avec cette technique, au temps de référence. */
    fun points(t: Technique): Int = when (t) {
        Technique.NAKED_SINGLE -> 10
        Technique.HIDDEN_SINGLE -> 10
        Technique.POINTING -> 30
        Technique.BOX_LINE_REDUCTION -> 30
        Technique.NAKED_PAIR -> 40
        Technique.HIDDEN_PAIR -> 50
        Technique.NAKED_TRIPLE -> 60
        Technique.HIDDEN_TRIPLE -> 70
        Technique.X_WING -> 80
        Technique.XY_WING -> 100
        Technique.SWORDFISH -> 120
        Technique.XYZ_WING -> 120
        Technique.TURBOT_FISH -> 150
        Technique.X_CHAIN -> 170
        Technique.XY_CHAIN -> 170
        Technique.AIC -> 200
        Technique.GROUPED_CHAIN -> 230
        Technique.SK_LOOP -> 260
        Technique.FORCING_CHAIN -> 280
        Technique.FORCING_NET -> 320
    }

    /** Temps de référence pour trouver un chiffre avec cette technique, en secondes. */
    fun referenceSeconds(t: Technique): Int = when (t.level) {
        Level.FACILE -> 15
        Level.MOYEN -> 30
        Level.DIFFICILE -> 45
        Level.EXPERT -> 60
        Level.DIABOLIQUE -> 90
        Level.LEGENDE -> 150
    }

    /** Un coup de chance rapporte toujours ça, quel que soit le temps. */
    const val GUESS_POINTS = 2
    /** Chaque erreur retire ça. */
    const val MISTAKE_PENALTY = 25

    internal fun speed(seconds: Int, technique: Technique): Int =
        minOf(1500, maxOf(500, 1500 - 500 * maxOf(0, seconds) / referenceSeconds(technique)))

    /**
     * Score de la partie. `moves` : tous les changements de chiffres, dans l'ordre. `mistakes` : erreurs comptées par la
     * partie (0 pour une grille gagnée en mode validation) ; voir `ScoreTracker.score`.
     */
    fun score(givens: Grid, solution: Grid, level: Level, moves: List<ScoredMove>, mistakes: Int): GameScore {
        val tracker = ScoreTracker(givens, solution, level)
        for (m in moves) tracker.record(m)
        return tracker.score(mistakes)
    }

    /**
     * Erreurs comptées d'après le journal : une par case tant qu'elle n'a pas reçu son chiffre juste (`MistakeCounter`).
     * Ne tient pas compte du mode validation (où les chiffres faux corrigés avant la validation ne comptent pas).
     */
    fun countedMistakes(solution: Grid, moves: List<ScoredMove>): Int {
        val counter = MistakeCounter(solution)
        for (m in moves) counter.record(m.cell, m.digit)
        return counter.count
    }

    /** Le jugement de chaque coup, dans l'ordre (pour le replay). */
    fun analyze(givens: Grid, solution: Grid, level: Level, moves: List<ScoredMove>): List<MoveVerdict> {
        val tracker = ScoreTracker(givens, solution, level)
        return moves.map { tracker.record(it) }
    }
}

/**
 * Décompte des erreurs (depuis la version 4 du score) : une case ne compte qu'une erreur tant qu'elle n'a pas reçu son
 * chiffre juste. Taper quatre chiffres faux d'affilée dans la même case (effacée ou non entre deux) = une erreur ; une
 * fois le bon chiffre posé, la case est résolue (un chiffre faux posé plus tard par-dessus est une nouvelle erreur).
 * Même règle pour `ScoreTracker` (score, replay) et `GameSession` (compteur affiché, limite d'erreurs, historique).
 * Copie exacte de `MistakeCounter` (Scoring.swift).
 */
class MistakeCounter(val solution: Grid, count: Int = 0, pendingCells: List<Int> = emptyList()) {
    /** Erreurs comptées. */
    var count: Int = count
        private set
    /** Cases dont l'erreur est déjà comptée et qui n'ont pas encore reçu leur chiffre juste. */
    private val pending = BooleanArray(81).also { p -> for (c in pendingCells) if (c in 0 until 81) p[c] = true }

    /** Cases en attente, dans l'ordre (pour la sauvegarde). */
    val pendingCells: List<Int> get() = (0 until 81).filter { pending[it] }

    fun isPending(cell: Int): Boolean = pending[cell]

    /** Un chiffre posé (0 = case effacée : rien ne change). Rend `true` si c'est une nouvelle erreur. */
    fun record(cell: Int, digit: Int): Boolean {
        if (digit == 0) return false
        if (digit == solution[cell]) {
            pending[cell] = false
            return false
        }
        if (pending[cell]) return false
        pending[cell] = true
        count++
        return true
    }

    /** Erreur constatée hors saisie (validation d'une grille fausse) : comptée une fois, sauf si la case l'est déjà. */
    fun markWrong(cell: Int): Boolean {
        if (pending[cell]) return false
        pending[cell] = true
        count++
        return true
    }
}

/**
 * Suit une partie coup par coup : sert au score final, au score en direct et au replay (voir `ScoreTracker` en Swift).
 * `solver` accumule ce que le joueur sait. Pour juger un chiffre, on cherche sur une copie avec `nextStep` (chiffres
 * d'autres cases compris) ; trouvé, la copie devient le nouvel état ; pas trouvé, coup de chance et la copie est oubliée.
 */
class ScoreTracker(val givens: Grid, val solution: Grid, val level: Level) {
    private var solver = LogicalSolver(givens)
    /** Cases connues « de tête » (posées dans `solver` avant d'être écrites) : la technique qui les a fait connaître. */
    private val known = arrayOfNulls<Technique>(81)
    private val judged = BooleanArray(81)
    private val tried = BooleanArray(81)
    private val points = IntArray(81)
    private val kind = IntArray(81) // 1 déduit, 2 chance, 3 indice
    private val state = givens.cells.copyOf()
    private var lastTime = 0
    private var speedSum = 0
    private var speedCount = 0
    private var hardest: Technique? = null
    private val mistakeCounter = MistakeCounter(solution)

    /** Erreurs comptées d'après les coups reçus (une par case tant qu'elle n'a pas reçu son chiffre juste). */
    val mistakes: Int get() = mistakeCounter.count

    /** Points des chiffres justes actuellement sur la grille (sans les erreurs). */
    val earned: Int get() = (0 until 81).sumOf { if (state[it] == solution[it]) points[it] else 0 }

    fun record(m: ScoredMove): MoveVerdict {
        if (givens[m.cell] != 0) return MoveVerdict(MoveJudgement.Repeated, 0, 0)
        state[m.cell] = m.digit
        mistakeCounter.record(m.cell, m.digit)
        if (m.digit == 0) return MoveVerdict(MoveJudgement.Erased, 0, 0)
        if (m.digit != solution[m.cell]) {
            tried[m.cell] = true
            return MoveVerdict(MoveJudgement.Mistake, 0, 0)
        }
        if (judged[m.cell]) return MoveVerdict(MoveJudgement.Repeated, 0, 0)
        judged[m.cell] = true
        val elapsed = m.time - lastTime
        lastTime = maxOf(lastTime, m.time)
        val found = if (m.hint || tried[m.cell]) null else deduction(m.cell, m.digit)
        val verdict = when {
            m.hint -> {
                kind[m.cell] = 3
                MoveVerdict(MoveJudgement.Hinted, 0, 0)
            }
            found != null -> {
                val t = found.first
                val speed = Scoring.speed(elapsed, t)
                val p = found.second * speed / 1000
                points[m.cell] = p
                kind[m.cell] = 1
                speedSum += speed
                speedCount++
                if (hardest == null || t > hardest!!) hardest = t
                MoveVerdict(MoveJudgement.Deduced(t), p, speed, t)
            }
            else -> {
                points[m.cell] = Scoring.GUESS_POINTS
                kind[m.cell] = 2
                MoveVerdict(if (tried[m.cell]) MoveJudgement.Corrected else MoveJudgement.Guessed, Scoring.GUESS_POINTS, 0)
            }
        }
        solver.place(m.cell, m.digit)
        return verdict
    }

    /**
     * `mistakes` : erreurs comptées par la partie. Le moteur n'en retient jamais plus que `this.mistakes` (une par case tant
     * qu'elle n'a pas reçu son chiffre juste) : les parties d'avant la version 4, qui comptaient chaque chiffre faux, sont
     * ainsi recalculées avec la règle actuelle ; une grille gagnée en mode validation passe 0.
     */
    fun score(mistakes: Int): GameScore {
        var deduced = 0
        var guessed = 0
        var hinted = 0
        for (c in 0 until 81) {
            if (givens[c] != 0 || state[c] != solution[c]) continue
            when (kind[c]) {
                1 -> deduced++
                2 -> guessed++
                3 -> hinted++
            }
        }
        val total = maxOf(0, earned - minOf(mistakes, this.mistakes) * Scoring.MISTAKE_PENALTY)
        return GameScore(total, deduced, guessed, hinted, if (speedCount > 0) speedSum / speedCount else 1000,
            Scoring.VERSION, hardest?.ordinal)
    }

    private fun max(a: Technique?, b: Technique): Technique = if (a != null && a > b) a else b

    /**
     * Ce qu'il fallait pour connaître ce chiffre maintenant : (technique la plus difficile du raisonnement, ses points au
     * temps de référence), ou null (coup de chance). Chaque goulot franchi rapporte les points de sa technique la plus
     * difficile ; un goulot qui mène à une autre case lui laisse les points de son singleton, payés quand elle sera écrite.
     */
    private fun deduction(cell: Int, digit: Int): Pair<Technique, Int>? {
        if (solver.values[cell] == digit) {
            val t = known[cell] ?: Technique.NAKED_SINGLE
            return t to Scoring.points(t)
        }
        val s = solver.copy()
        val learned = ArrayList<Pair<Int, Technique>>()
        var top: Technique? = null
        var bottleneck: Technique? = null // goulot en cours : depuis le dernier chiffre connu
        var total = 0
        val bit = Sudoku.bit(digit)
        while (true) {
            val single = when {
                s.candidates[cell] == bit -> Technique.NAKED_SINGLE
                Sudoku.unitsOfCell[cell].any { u -> Sudoku.units[u].none { it != cell && s.candidates[it] and bit != 0 } } ->
                    Technique.HIDDEN_SINGLE
                else -> null
            }
            if (single != null) {
                val t = max(bottleneck, single)
                top = max(top, t)
                total += Scoring.points(t)
                break
            }
            val step = s.nextStep()
                ?: (if (level == Level.LEGENDE) s.expertStep() ?: s.forcingStep(solution) else null)
                ?: return null
            val t = max(bottleneck, step.technique)
            s.apply(step)
            if (s.hasContradiction) return null
            if (step.placements.isEmpty()) {
                bottleneck = t
                continue
            }
            // Un chiffre connu (de tête) : le goulot est franchi.
            top = max(top, t)
            bottleneck = null
            if (s.values[cell] == digit) {
                total += Scoring.points(t)
                break
            }
            total += Scoring.points(t) - Scoring.points(step.technique)
            for (p in step.placements) learned.add(p.cell to step.technique)
        }
        solver = s
        for ((c, t) in learned) if (known[c] == null) known[c] = t
        return top to total
    }
}

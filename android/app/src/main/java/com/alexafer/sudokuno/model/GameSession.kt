package com.alexafer.sudokuno.model

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.alexafer.sudokuno.i18n.L
import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.Hint
import com.alexafer.sudokuno.kit.HintEngine
import com.alexafer.sudokuno.kit.Legends
import com.alexafer.sudokuno.kit.Level
import com.alexafer.sudokuno.kit.Puzzle
import com.alexafer.sudokuno.kit.PuzzleCode
import com.alexafer.sudokuno.kit.MistakeCounter
import com.alexafer.sudokuno.kit.MoveJudgement
import com.alexafer.sudokuno.kit.ScoreTracker
import com.alexafer.sudokuno.kit.ScoredMove
import com.alexafer.sudokuno.kit.Scoring
import com.alexafer.sudokuno.kit.Sudoku
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.serialization.Serializable

/** Défi reçu par un lien ou un message partagé. */
@Serializable
data class Challenge(val seconds: Int, val hints: Int)

@Serializable
sealed interface GameMode {
    /** Partie de niveau : compte pour le déblocage et les records. */
    @Serializable data object LevelGame : GameMode
    /** Grille du jour. */
    @Serializable data object Daily : GameMode
    /** Grille ouverte depuis un code partagé, éventuellement avec un défi. */
    @Serializable data class Shared(override val challenge: Challenge? = null) : GameMode

    val challenge: Challenge? get() = null

    companion object {
        /** `rating` : note en dixièmes, `null` sans note. */
        fun title(mode: GameMode, code: PuzzleCode, level: Level, rating: Int?): String {
            val name = level.label(rating)
            return when (mode) {
                LevelGame -> (code as? PuzzleCode.Custom)?.let { Legends.find(it.grid) }?.name ?: name
                Daily -> L("Du jour · %@", name)
                is Shared -> when {
                    code is PuzzleCode.Custom && Legends.find(code.grid) != null -> L("Légende · %@", Legends.find(code.grid)!!.name)
                    code is PuzzleCode.Custom -> L("Grille créée · %@", name)
                    mode.challenge == null -> L("Grille partagée · %@", name)
                    else -> L("Défi · %@", name)
                }
            }
        }
    }
}

/** État sauvegardé d'une partie en cours. */
@Serializable
data class SavedGame(
    val code: String,
    val mode: GameMode,
    val level: Int,
    val givens: String,
    val solution: String,
    val values: List<Int>,
    val notes: List<Int>,
    val elapsed: Int,
    val mistakes: Int,
    val hintsUsed: Int,
    val hintsEnabled: Boolean,
    val updatedAt: Long,
    /** Journal des coups (`Move.packed`). Absent des sauvegardes d'avant le replay. */
    val moves: List<Int>? = null,
    /** Partie en mode validation (voir `GameSession.strict`). Absent des anciennes sauvegardes : mode normal. */
    val strict: Boolean? = null,
    /** Entraînement (voir `GameSession.practice`). */
    val practice: Boolean? = null,
    /**
     * Défi reçu par un lien pour une partie qui n'est pas une grille partagée (grille du jour, partie de niveau) ;
     * celui d'une grille partagée est dans `mode`. Absent = aucun.
     */
    val challenge: Challenge? = null,
    /**
     * Partie ouverte par un lien et pas encore jouée : elle ne compte comme « commencée » qu'au premier chiffre posé
     * (`AppModel.countStart`). Absent = déjà comptée (sauvegardes d'avant cette règle comprises).
     */
    val startPending: Boolean? = null,
    /**
     * Cases dont l'erreur est déjà comptée et qui n'ont pas encore reçu leur chiffre juste (`MistakeCounter`). Absent
     * (sauvegardes d'avant la 1.1.0) : retrouvé à partir du journal, sinon des chiffres faux sur la grille.
     */
    val mistakeCells: List<Int>? = null,
    /** Note de la grille en dixièmes, connue au début de la partie (voir `HistoryEntry.rating`). */
    val rating: Int? = null,
) {
    val puzzleCode: PuzzleCode get() = PuzzleCode.parse(code)!!
    /** Clé de la grille dans `PersistedState.saved` (voir `PuzzleCode.gridKey`). */
    val gridKey: String by lazy(LazyThreadSafetyMode.PUBLICATION) { gridKey(code) }
    val levelValue: Level get() = Level.entries[level]
    val filledCount: Int get() = values.count { it != 0 }
    val title: String get() = GameMode.title(mode, puzzleCode, levelValue, rating)
}

/**
 * Un évènement du journal de partie : le chiffre d'une case change (0 = case effacée), ou une note est ajoutée / retirée.
 * Voir Playback.swift.
 */
data class Move(val cell: Int, val digit: Int, val kind: Kind, val time: Int) {
    /**
     * Posé ou effacé par le joueur, joué par un indice, retour en arrière (bouton Annuler), note ajoutée, note retirée
     * (notes : depuis la version 1.0.16).
     */
    enum class Kind { PLAYER, HINT, UNDO, NOTE_ON, NOTE_OFF }

    /** Un vrai coup (chiffre), pas une note : seuls ceux-là comptent pour le score et le replay. */
    val isDigit: Boolean get() = kind != Kind.NOTE_ON && kind != Kind.NOTE_OFF

    /** Le coup tel que le compte le score. */
    val scored: ScoredMove get() = ScoredMove(cell, digit, kind == Kind.HINT, time)

    /** Forme compacte enregistrée : temps × 100 000 + type × 10 000 + case × 10 + chiffre. */
    val packed: Int get() = time * 100_000 + kind.ordinal * 10_000 + cell * 10 + digit

    companion object {
        fun unpack(packed: Int): Move? {
            val low = packed % 10_000
            val kind = Kind.entries.getOrNull(packed / 10_000 % 10)
            if (packed < 0 || kind == null || low / 10 >= 81) return null
            return Move(low / 10, low % 10, kind, packed / 100_000)
        }
    }
}

/** De quoi revoir une partie coup par coup depuis l'historique. */
@Serializable
data class Playback(val givens: String, val solution: String, val moves: List<Int>) {
    /** Les coups de chiffres, dans l'ordre (sans les notes). */
    val decoded: List<Move> get() = moves.mapNotNull { Move.unpack(it) }.filter { it.isDigit }
    val givensGrid: Grid get() = Grid.parse(givens)!!
    val solutionGrid: Grid get() = Grid.parse(solution)!!

    /** État de la grille après chaque coup : `states[0]` = grille de départ, `states[k]` = après le coup k. */
    fun states(): List<IntArray> {
        var current = givensGrid.cells.copyOf()
        val out = arrayListOf(current)
        for (m in decoded) {
            current = current.copyOf()
            current[m.cell] = m.digit
            out.add(current)
        }
        return out
    }

    /**
     * Notes du joueur à chaque étape du replay : `notesStates()[k]` = après le coup k (et les notes prises avant le coup
     * suivant). `null` si la partie n'a aucune note enregistrée.
     */
    fun notesStates(): List<IntArray>? {
        val all = moves.mapNotNull { Move.unpack(it) }
        if (all.all { it.isDigit }) return null
        val current = IntArray(81)
        val out = ArrayList<IntArray>()
        for (m in all) when (m.kind) {
            Move.Kind.NOTE_ON -> current[m.cell] = current[m.cell] or Sudoku.bit(m.digit)
            Move.Kind.NOTE_OFF -> current[m.cell] = current[m.cell] and Sudoku.bit(m.digit).inv()
            else -> out.add(current.copyOf())
        }
        out.add(current.copyOf())
        return out
    }

    fun isMistake(m: Move, solution: Grid): Boolean = m.kind == Move.Kind.PLAYER && m.digit != 0 && m.digit != solution[m.cell]
}

@OptIn(kotlinx.coroutines.ExperimentalCoroutinesApi::class)
private val scoreScope = CoroutineScope(Dispatchers.Default.limitedParallelism(1))

/** Une partie : toute la logique de jeu, sans interface (équivalent de GameSession.swift). */
class GameSession(
    val puzzle: Puzzle,
    val mode: GameMode,
    private val settings: Settings,
    strict: Boolean,
    saved: SavedGame? = null,
    practice: Boolean = false,
    challenge: Challenge? = null,
    startPending: Boolean = false,
    /** Note de la grille en dixièmes. `null` : ancienne grille, Légende ou grille du jour. */
    val rating: Int? = null,
) {
    val id: Long = System.nanoTime()
    /** Défi à battre : celui d'une grille partagée, ou celui reçu par un lien vers une autre grille (grille du jour…). */
    val challenge: Challenge? = mode.challenge ?: saved?.challenge ?: challenge
    /** Ouverte par un lien et pas encore jouée : voir `SavedGame.startPending`. */
    var startPending: Boolean = if (saved != null) saved.startPending ?: false else startPending
    /**
     * Mode validation : aucune erreur n'est signalée pendant la partie, la grille se valide d'un coup une fois remplie.
     * Toujours actif à partir de Diabolique, et à tous les niveaux avec le réglage « Mode difficile ».
     * Fixé au début : une partie reprise garde les règles avec lesquelles elle a commencé.
     */
    var strict: Boolean by mutableStateOf(if (saved != null) saved.strict ?: false else strict); private set
    /**
     * Entraînement : grille déjà jouée, ou grille ratée qu'on continue. Rien ne compte (score total, classements,
     * statistiques, déblocage, série, succès), pour qu'on ne puisse pas apprendre une grille par cœur à force d'essais.
     */
    var practice: Boolean by mutableStateOf(if (saved != null) saved.practice ?: false else practice); private set

    val values = mutableStateListOf<Int>().apply { addAll(saved?.values ?: puzzle.givens.cells.toList()) }
    val notes = mutableStateListOf<Int>().apply { addAll(saved?.notes ?: List(81) { 0 }) }
    var selected by mutableStateOf<Int?>(null)
    var notesMode by mutableStateOf(false)
    /**
     * Erreurs comptées : une par case tant qu'elle n'a pas reçu son chiffre juste (`MistakeCounter`, même règle que le
     * score). En mode validation, seulement à `validate()`.
     */
    var mistakes by mutableIntStateOf(saved?.mistakes ?: 0); private set
    var hintsUsed by mutableIntStateOf(saved?.hintsUsed ?: 0); private set
    var elapsed by mutableIntStateOf(saved?.elapsed ?: 0); private set
    var isComplete by mutableStateOf(false); private set
    /** Grille ratée : trop d'erreurs, ou validation d'une grille fausse. La partie est terminée. */
    var isFailed by mutableStateOf(false); private set
    /** Réglage « Indices » : suivi tant qu'aucun indice n'a été utilisé dans cette partie ; ensuite il reste activé. */
    private val hintsSetting: Boolean get() = hintsUsed > 0 || settings.hintsEnabled
    val isLegend: Boolean get() = puzzle.level == Level.LEGENDE
    /**
     * Indices comptés dans cette partie (fin de partie, historique, partage). Une Légende sans indice s'affiche
     * « sans aide » ; une ancienne partie Légende qui en avait utilisé garde son compte.
     */
    val hintsEnabled: Boolean get() = if (isLegend) hintsUsed > 0 else hintsSetting
    /**
     * Indices proposés : partout selon le réglage (en mode validation, un indice peut signaler une erreur : exception
     * assumée), sauf au niveau Légende, jamais, même en entraînement ou après « Continuer sans compter ».
     */
    val hintsAvailable: Boolean get() = hintsSetting && !isLegend
    /** La partie est finie, gagnée ou ratée : plus aucune saisie. */
    val isOver: Boolean get() = isComplete || isFailed
    /** Erreurs tolérées (`null` en mode validation) : une de plus et la grille est ratée. */
    val mistakeLimit: Int? get() = if (strict || practice) null else puzzle.level.mistakeLimit
    /** Les chiffres faux peuvent-ils être montrés ? Jamais en mode validation, sauf une fois la grille ratée. */
    val revealsMistakes: Boolean get() = !strict || isFailed
    /** Mode validation : la grille est pleine, le joueur peut la faire vérifier. */
    val canValidate: Boolean get() = strict && !isOver && values.none { it == 0 }
    var isAbandoned = false

    var activeHint by mutableStateOf<Hint?>(null); private set
    /** 1 = zone et technique, 2 = case. */
    var hintStage by mutableIntStateOf(0); private set

    sealed interface Event {
        data class Placed(val cell: Int, val correct: Boolean, val completedUnits: Int, val nonce: Int) : Event
        data object Completed : Event
        data object Failed : Event
    }
    var lastEvent by mutableStateOf<Event?>(null); private set
    private var nonce = 0

    var onChange: (() -> Unit)? = null

    /**
     * Journal des coups, pour revoir la partie depuis l'historique. `null` : partie reprise d'une ancienne
     * sauvegarde sans journal (le début manque, donc pas de replay).
     */
    private val moves: MutableList<Int>? = if (saved == null) ArrayList() else saved.moves?.toMutableList()
    private var applyingHint = false
    /** Cases dont l'erreur est déjà comptée (voir `mistakes`). */
    private var mistakeCounter = MistakeCounter(puzzle.solution)

    /** La partie telle qu'elle a été jouée, si son journal est complet. */
    val playback: Playback? get() = moves?.let { Playback(puzzle.givens.string, puzzle.solution.string, it.toList()) }

    private fun log(cell: Int, digit: Int, kind: Move.Kind) {
        val move = Move(cell, digit, kind, elapsed)
        moves?.add(move.packed)
        if (tracksScore && move.isDigit) feedScore(move.scored, announce = true)
    }

    /** Change les notes d'une case et inscrit chaque note ajoutée ou retirée au journal (pour le replay). */
    private fun setNotes(i: Int, mask: Int) {
        val old = notes[i]
        if (old == mask) return
        for (d in 1..9) if (old and Sudoku.bit(d) != 0 && mask and Sudoku.bit(d) == 0) log(i, d, Move.Kind.NOTE_OFF)
        for (d in 1..9) if (mask and Sudoku.bit(d) != 0 && old and Sudoku.bit(d) == 0) log(i, d, Move.Kind.NOTE_ON)
        notes[i] = mask
    }

    /** Points du dernier coup qui en a rapporté, pour l'afficher un instant (« +30 »). */
    data class Gain(val points: Int, val lucky: Boolean, val nonce: Int)

    /**
     * Score en direct : points des chiffres justes posés (sans les erreurs). `null` tant qu'il n'est pas calculé,
     * et toujours en mode validation (il trahirait les erreurs).
     */
    var liveEarned by mutableStateOf<Int?>(null); private set
    var lastGain by mutableStateOf<Gain?>(null); private set
    val liveScore: Int? get() = liveEarned?.let { maxOf(0, it - mistakes * Scoring.MISTAKE_PENALTY) }
    private val tracksScore = !strict && moves != null
    /** Créé au premier coup, sur le fil de `scoreScope` : `searchLevel` peut dérouler toute la grille. */
    private val tracker by lazy {
        ScoreTracker(puzzle.givens, puzzle.solution, Scoring.searchLevel(puzzle.code, puzzle.level, puzzle.givens))
    }

    /** Juger un coup peut prendre un instant : un seul fil, dans l'ordre des coups (les états Compose s'écrivent de n'importe quel fil). */
    private fun feedScore(move: ScoredMove, announce: Boolean) {
        if (!tracksScore) return
        scoreScope.launch {
            val t = tracker
            val verdict = t.record(move)
            liveEarned = t.earned
            if (announce && verdict.points > 0) {
                val lucky = verdict.judgement == MoveJudgement.Guessed || verdict.judgement == MoveJudgement.Corrected
                lastGain = Gain(verdict.points, lucky, (lastGain?.nonce ?: 0) + 1)
            }
        }
    }

    init {
        isComplete = values.toList() == puzzle.solution.cells.toList()
        if (saved != null) {
            val cells = saved.mistakeCells
            if (cells != null) {
                mistakeCounter = MistakeCounter(puzzle.solution, mistakes, cells)
            } else if (!this.strict) {
                // Sauvegarde d'avant la règle « une erreur par case » : on la retrouve dans le journal, et le compteur
                // ne garde pas plus d'erreurs que la règle n'en compte (comme le score).
                val wrongNow = (0 until 81).filter { values[it] != 0 && values[it] != puzzle.solution[it] }
                val log = moves
                if (log != null) {
                    val c = MistakeCounter(puzzle.solution)
                    for (m in log.mapNotNull { Move.unpack(it) }) if (m.isDigit) c.record(m.cell, m.digit)
                    for (i in wrongNow) c.markWrong(i)
                    mistakes = minOf(mistakes, c.count)
                    mistakeCounter = MistakeCounter(puzzle.solution, mistakes, c.pendingCells)
                } else {
                    mistakeCounter = MistakeCounter(puzzle.solution, mistakes, wrongNow)
                }
            }
        }
        if (tracksScore) {
            if (moves.isNullOrEmpty()) liveEarned = 0
            moves?.mapNotNull { Move.unpack(it) }?.filter { it.isDigit }?.forEach { feedScore(it.scored, announce = false) }
        }
    }

    fun snapshot() = SavedGame(
        code = puzzle.code.string, mode = mode, level = puzzle.level.ordinal,
        givens = puzzle.givens.string, solution = puzzle.solution.string,
        values = values.toList(), notes = notes.toList(), elapsed = elapsed, mistakes = mistakes,
        hintsUsed = hintsUsed, hintsEnabled = hintsEnabled, updatedAt = System.currentTimeMillis(),
        moves = moves?.toList(), strict = strict, practice = if (practice) true else null,
        challenge = if (mode.challenge == null) challenge else null, startPending = if (startPending) true else null,
        mistakeCells = mistakeCounter.pendingCells, rating = rating,
    )

    fun isGiven(i: Int) = puzzle.givens[i] != 0
    fun isWrong(i: Int) = values[i] != 0 && values[i] != puzzle.solution[i]
    fun hasConflict(i: Int): Boolean {
        val v = values[i]
        return v != 0 && Sudoku.peers[i].any { values[it] == v }
    }
    /**
     * Nombre d'exemplaires d'un chiffre placés : à 9, la touche est grisée. On ne compte que les justes,
     * sauf en mode validation où rien ne doit trahir une erreur.
     */
    fun placedCount(d: Int) = (0 until 81).count { values[it] == d && (strict || puzzle.solution[it] == d) }

    val hintsRemaining: Int get() = if (hintsAvailable) maxOf(0, MAX_HINTS - hintsUsed) else 0

    fun select(i: Int) { selected = i }

    fun moveSelection(dRow: Int, dCol: Int) {
        val current = selected ?: 40
        val r = (Sudoku.row(current) + dRow + 9) % 9
        val c = (Sudoku.col(current) + dCol + 9) % 9
        selected = r * 9 + c
    }

    fun input(d: Int) {
        val i = selected ?: return
        if (isGiven(i) || isOver) return
        if (notesMode && values[i] == 0) {
            setNotes(i, notes[i] xor Sudoku.bit(d))
            changed()
        } else {
            place(i, d)
        }
    }

    private fun place(i: Int, d: Int) {
        if (values[i] == d) return
        values[i] = d
        log(i, d, if (applyingHint) Move.Kind.HINT else Move.Kind.PLAYER)
        setNotes(i, 0)
        val correct = d == puzzle.solution[i]
        // En mode validation, un chiffre faux se comporte exactement comme un chiffre juste.
        val looksRight = strict || correct
        if (looksRight && settings.autoRemoveNotes) {
            for (p in Sudoku.peers[i]) setNotes(p, notes[p] and Sudoku.bit(d).inv())
        }
        // Une seule erreur par case tant qu'elle n'a pas reçu son chiffre juste. Mode validation : rien n'est compté
        // avant `validate()` (un chiffre juste résout quand même la case).
        if ((correct || !strict) && mistakeCounter.record(i, d)) mistakes++
        if (activeHint?.cell == i) clearHint()
        val completedUnits = if (!looksRight) 0 else Sudoku.unitsOfCell[i].count { u ->
            Sudoku.units[u].all { if (strict) values[it] != 0 else values[it] == puzzle.solution[it] }
        }
        lastEvent = Event.Placed(i, looksRight, completedUnits, ++nonce)
        val limit = mistakeLimit
        if (!strict && values.toList() == puzzle.solution.cells.toList()) win()
        else if (limit != null && mistakes > limit) fail()
        changed()
    }

    /**
     * Mode validation : vérifie la grille pleine. Juste, la partie est gagnée ; sinon elle est ratée,
     * et les chiffres faux sont enfin montrés et comptés.
     */
    fun validate() {
        if (!canValidate) return
        if (values.toList() == puzzle.solution.cells.toList()) win()
        else {
            // Une case fausse = une erreur (même règle qu'en saisie) ; ces cases restent comptées si la partie continue.
            val wrong = (0 until 81).filter { values[it] != puzzle.solution[it] }
            for (i in wrong) mistakeCounter.markWrong(i)
            mistakes = wrong.size
            fail()
        }
        changed()
    }

    private fun win() {
        isComplete = true
        selected = null
        clearHint()
        lastEvent = Event.Completed
    }

    /**
     * Grille ratée qu'on veut finir quand même : elle reste ratée, la suite est un entraînement sans limite d'erreurs,
     * erreurs montrées (même si la partie était en mode validation).
     */
    fun continueAfterFailure() {
        if (!isFailed) return
        isFailed = false
        practice = true
        strict = false
        lastEvent = null
        changed()
    }

    private fun fail() {
        isFailed = true
        selected = null
        clearHint()
        lastEvent = Event.Failed
    }

    fun erase() {
        val i = selected ?: return
        if (isGiven(i) || isOver || (values[i] == 0 && notes[i] == 0)) return
        if (values[i] != 0) log(i, 0, Move.Kind.PLAYER)
        values[i] = 0
        setNotes(i, 0)
        // Comme `place` : l'indice ouvert sur cette case ne correspond plus à la grille.
        if (activeHint?.cell == i) clearHint()
        changed()
    }

    fun tick() { if (!isOver) elapsed++ }

    /**
     * L'indice ne fait que montrer une erreur déjà en rouge à l'écran (réglage « Afficher les erreurs », hors mode
     * validation) : il n'est pas décompté (ni indice consommé, ni score, classements, défi, historique).
     */
    fun hintIsFree(hint: Hint): Boolean =
        hint.kind == Hint.Kind.MISTAKE && revealsMistakes && isWrong(hint.cell) && settings.showMistakes

    /**
     * Les 3 indices sont utilisés, mais une erreur est déjà en rouge : l'indice qui la montre et l'efface est gratuit
     * (`hintIsFree`), il reste donc proposé. `HintEngine` commence toujours par une erreur s'il y en a une.
     */
    val freeHintAvailable: Boolean
        get() = hintsAvailable && hintsRemaining == 0 && !isOver && revealsMistakes && settings.showMistakes && (0 until 81).any(::isWrong)

    /** 1er appui : consomme un indice (sauf `hintIsFree`) et montre la zone ; ensuite la case, puis le coup. */
    fun advanceHint() {
        // Légende : aucun indice, quel que soit le réglage.
        if (isOver || !hintsAvailable) return
        val hint = activeHint
        if (hint != null) {
            hintStage++
            if (hintStage >= 3) applyHint(hint)
            return
        }
        if (hintsRemaining <= 0 && !freeHintAvailable) return
        val h = HintEngine.hint(values.toIntArray(), notes.toIntArray(), puzzle.solution, settings.uniqueness, puzzle.givens) ?: return
        if (!hintIsFree(h)) {
            if (hintsRemaining <= 0) return
            hintsUsed++
        }
        activeHint = h
        hintStage = 1
        changed()
    }

    private fun applyHint(hint: Hint) {
        clearHint()
        selected = hint.cell
        when (hint.kind) {
            Hint.Kind.MISTAKE -> {
                log(hint.cell, 0, Move.Kind.HINT)
                values[hint.cell] = 0
                setNotes(hint.cell, 0)
                changed()
            }
            Hint.Kind.NOTE_MISTAKE -> {
                // Le bon chiffre rejoint les notes de la case (les autres restent), inscrit au journal.
                setNotes(hint.cell, notes[hint.cell] or Sudoku.bit(hint.digit))
                changed()
            }
            else -> {
                applyingHint = true
                place(hint.cell, hint.digit)
                applyingHint = false
            }
        }
    }

    fun clearHint() {
        activeHint = null
        hintStage = 0
    }

    /** Tests d'interface : remplir la grille avec la solution sauf `keepEmpty` cases. */
    fun debugPrefill(keepEmpty: Int) {
        val empties = (0 until 81).filter { values[it] == 0 }
        for (i in empties.drop(keepEmpty)) {
            values[i] = puzzle.solution[i]
            log(i, values[i], Move.Kind.PLAYER)
        }
    }

    /** Tests d'interface : remplit toute la grille, avec un chiffre faux dans la dernière case vide. */
    fun debugFillWithError() {
        val empties = (0 until 81).filter { values[it] == 0 }
        for (i in empties) {
            values[i] = if (i == empties.last()) puzzle.solution[i] % 9 + 1 else puzzle.solution[i]
            log(i, values[i], Move.Kind.PLAYER)
        }
    }

    fun debugSetElapsed(seconds: Int) { elapsed = seconds }

    /** Captures et tests : chaque case vide reçoit en notes tous ses candidats possibles. */
    fun debugFillNotes() {
        for (i in 0 until 81) {
            if (values[i] != 0) continue
            var used = 0
            for (p in Sudoku.peers[i]) if (values[p] != 0) used = used or Sudoku.bit(values[p])
            setNotes(i, used.inv() and Sudoku.ALL_DIGITS)
        }
    }

    private fun changed() { onChange?.invoke() }

    companion object {
        const val MAX_HINTS = 3

        fun fromSaved(saved: SavedGame, settings: Settings): GameSession {
            val puzzle = Puzzle(saved.puzzleCode, saved.levelValue, Grid.parse(saved.givens)!!, Grid.parse(saved.solution)!!)
            return GameSession(puzzle, saved.mode, settings, strict = false, saved = saved, rating = saved.rating)
        }
    }
}

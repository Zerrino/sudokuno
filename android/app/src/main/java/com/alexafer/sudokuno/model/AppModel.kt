package com.alexafer.sudokuno.model

import android.content.Context
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.alexafer.sudokuno.kit.DayStamp
import com.alexafer.sudokuno.kit.DailySchedule
import com.alexafer.sudokuno.kit.LegendPuzzle
import com.alexafer.sudokuno.kit.Level
import com.alexafer.sudokuno.kit.LevelProgress
import com.alexafer.sudokuno.kit.Puzzle
import com.alexafer.sudokuno.kit.PuzzleAnalysis
import com.alexafer.sudokuno.kit.PuzzleBank
import com.alexafer.sudokuno.kit.PuzzleCode
import com.alexafer.sudokuno.kit.PuzzleFactory
import com.alexafer.sudokuno.kit.StreakState
import com.alexafer.sudokuno.services.AchievementId
import com.alexafer.sudokuno.services.GameServices
import com.alexafer.sudokuno.services.LeaderboardId
import com.alexafer.sudokuno.services.TipJar
import com.alexafer.sudokuno.kit.Scoring
import com.alexafer.sudokuno.kit.Technique
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import java.io.File
import java.util.UUID

@Serializable
data class LevelStats(
    val started: Int = 0,
    val won: Int = 0,
    val totalSeconds: Int = 0,
    val bestSeconds: Int? = null,
    val perfect: Int = 0,
    /** Meilleur temps d'une grille parfaite (voir `AppModel.isRanked`) : le seul envoyé aux classements. */
    val bestRankedSeconds: Int? = null,
) {
    val averageSeconds: Int? get() = if (won > 0) totalSeconds / won else null
    val winRate: Double? get() = if (started > 0) won.toDouble() / started else null
}

/** Une grille de « Mes grilles » (créée avec l'éditeur ou reçue par lien / code). */
@Serializable
data class GridRecord(val code: String, val date: Long) {
    val puzzleCode: PuzzleCode? get() = PuzzleCode.parse(code)
    /** Même clé que la même grille écrite avec l'autre genre de code (`C` ou `B`). */
    val gridKey: String by lazy(LazyThreadSafetyMode.PUBLICATION) { gridKey(code) }
}

@Serializable
data class DailyResult(
    val seconds: Int, val hints: Int, val mistakes: Int, val onTime: Boolean,
    /** Grille parfaite, donc envoyée au classement du jour. */
    val ranked: Boolean = false,
    /** Score de la partie classée (classement du jour au score), une fois calculé. */
    val score: Int? = null,
)

/** Score enregistré d'une partie (copie de `GameScore` du moteur, pour la sauvegarde). */
@Serializable
data class ScoreRecord(
    val total: Int, val deduced: Int, val guessed: Int, val hinted: Int, val timePermille: Int,
    /** Version du calcul (null = première version, à recalculer). */
    val version: Int? = null,
    /** Technique la plus difficile utilisée (`ordinal` de `Technique`). */
    val hardest: Int? = null,
) {
    val isCurrent: Boolean get() = version == Scoring.VERSION
    val hardestTechnique: Technique? get() = hardest?.let { Technique.entries.getOrNull(it) }
}

/** Une grille terminée (ou abandonnée, avec son état pour la reprendre). */
@Serializable
data class HistoryEntry(
    val id: String = UUID.randomUUID().toString(),
    val code: String,
    val mode: GameMode,
    val level: Int,
    val seconds: Int,
    val hints: Int,
    val mistakes: Int,
    val hintsEnabled: Boolean,
    val completedAt: Long,
    val abandoned: SavedGame? = null,
    /** Journal de la partie terminée, pour la revoir coup par coup. Absent des parties d'avant le replay. */
    val playback: Playback? = null,
    /** Grille ratée (trop d'erreurs, ou validation d'une grille fausse). */
    val failed: Boolean = false,
    /** Score de la partie réussie, calculé juste après la victoire. */
    val score: ScoreRecord? = null,
    /** Classements où envoyer le score dès qu'il est calculé (grille parfaite du premier coup). */
    val boards: List<String>? = null,
    /**
     * Victoire dont le score n'est pas encore calculé ni crédité (`AppModel.credit`). Si l'app est fermée avant, c'est
     * repris au lancement suivant. Faux pour les parties d'avant l'existence du score.
     */
    val scorePending: Boolean = false,
    /** Partie d'entraînement (grille déjà jouée, ou ratée puis continuée) : elle ne compte nulle part. */
    val practice: Boolean = false,
    /**
     * Note de la grille en dixièmes, connue au début de la partie. Absent = ancienne partie, Légende ou grille du jour :
     * elle garde son niveau, rien n'est calculé ni ajouté après coup.
     */
    val rating: Int? = null,
) {
    val isAbandoned: Boolean get() = abandoned != null
    /** Grille réellement réussie : ni abandonnée, ni ratée. */
    val isWin: Boolean get() = !isAbandoned && !failed && !practice
    /**
     * Le score reste à créditer (total, résultat du jour, classements). `boards` sans score : victoire classée de la
     * 1.0.16 dont le calcul a été coupé. Une partie d'avant le score n'a ni l'un ni l'autre : affichage seulement.
     */
    val needsCredit: Boolean get() = isWin && score == null && (scorePending || boards != null)
    /** La partie à revoir : celle d'une grille terminée, ou le début d'une partie abandonnée. */
    val review: Playback? get() = abandoned?.let { s -> s.moves?.let { Playback(s.givens, s.solution, it) } } ?: if (abandoned == null) playback else null
    val puzzleCode: PuzzleCode get() = PuzzleCode.parse(code)!!
    /** Pour « même grille » : comparer ces clés, jamais `code` (voir `PuzzleCode.gridKey`). */
    val gridKey: String by lazy(LazyThreadSafetyMode.PUBLICATION) { gridKey(code) }
    val levelValue: Level get() = Level.entries[level]
}

/** Tout ce qui est sauvegardé sur l'appareil (fichier JSON local, rien n'est envoyé). */
@Serializable
data class PersistedState(
    val streak: StreakState = StreakState(),
    val progress: LevelProgress = LevelProgress(),
    val stats: MutableMap<Int, LevelStats> = mutableMapOf(),
    val saved: MutableMap<String, SavedGame> = mutableMapOf(),
    val dailyResults: MutableMap<Int, DailyResult> = mutableMapOf(),
    val achievements: MutableSet<String> = mutableSetOf(),
    var challengesWon: Int = 0,
    val history: MutableList<HistoryEntry> = mutableListOf(),
    /** Codes des grilles créées avec l'éditeur (jouées, partagées ou copiées). */
    val created: MutableSet<String> = mutableSetOf(),
    /** « Mes grilles », la plus récente d'abord. */
    val createdGrids: MutableList<GridRecord> = mutableListOf(),
    val receivedGrids: MutableList<GridRecord> = mutableListOf(),
    /** Meilleur score envoyé à chaque classement (hors classement du jour), pour le renvoyer à la connexion. */
    val bestScores: MutableMap<String, Int> = mutableMapOf(),
    /** Meilleur score de chaque grille réussie : leur somme est le total (`LeaderboardId.TOTAL`). */
    val scoredCodes: MutableMap<String, Int> = mutableMapOf(),
    /**
     * Grilles qui ne peuvent plus être classées : déjà entamées avec une erreur ou un indice, abandonnées ou ratées, même
     * si la partie a ensuite été supprimée. Absent des sauvegardes d'avant la 1.1.0. Jamais montré au joueur : en mode
     * validation, ce serait lui dire que sa grille supprimée avait un chiffre faux.
     */
    val unrankedCodes: MutableSet<String> = mutableSetOf(),
    /**
     * Identifiants des grilles de `PuzzleBank` déjà données, pour ne pas tirer deux fois la même. Absent des sauvegardes
     * d'avant la banque.
     */
    val givenPuzzles: MutableSet<Int> = mutableSetOf(),
) {
    val scoreTotal: Int get() = scoredCodes.values.sum()
}

data class CompletionSummary(
    val seconds: Int,
    val mistakes: Int,
    val hints: Int,
    val hintsEnabled: Boolean,
    val level: Level,
    val code: PuzzleCode,
    val mode: GameMode,
    val isNewRecord: Boolean = false,
    val previousBest: Int? = null,
    val streak: Int? = null,
    val milestone: Int? = null,
    /** Palier de victoires atteint (statistiques et succès). */
    val levelMilestone: Level? = null,
    val countsForDaily: Boolean = false,
    /** Défi reçu (grille partagée, ou lien avec défi vers une autre grille) : comparé au temps à la fin. */
    val challenge: Challenge? = null,
    /** Entraînement : la partie ne compte pas. */
    val practice: Boolean = false,
    /** Ligne de l'historique de cette partie : son score y est inscrit dès qu'il est calculé. */
    val entryId: String? = null,
    /** Note de la grille en dixièmes, si elle est connue. */
    val rating: Int? = null,
) {
    val isPerfect: Boolean get() = hints == 0 && mistakes == 0
}

/** Cœur de l'app Android, équivalent de AppModel.swift. */
class AppModel(
    private val context: Context, val settings: Settings, val debug: DebugOptions = DebugOptions(),
    /** Fil de l'état ; les tests JVM, sans fil principal Android, donnent le leur. */
    dispatcher: CoroutineDispatcher = Dispatchers.Main,
) {
    /** Fichier d'état et sa copie de secours (`StateStore`). */
    private val store = StateStore(context.filesDir)
    private val json = Json { ignoreUnknownKeys = true; encodeDefaults = true; allowStructuredMapKeys = true }

    /** Incrémenté à chaque modification : Compose relit l'état. */
    var revision by mutableIntStateOf(0)
        private set
    private var _state = PersistedState()
    val state: PersistedState get() { revision; return _state }
    /** Message à montrer une fois après un chargement difficile du fichier d'état (voir `SudokunoApp`), puis remis à null. */
    var storageNotice by mutableStateOf<StorageNotice?>(null)

    val gameServices = GameServices(context)
        .also { it.onSignedIn = { syncGameServices() } }
    /** Créé au premier usage (MainActivity) : les tests JVM n'ont pas de service de facturation. */
    val tipJar by lazy { tipJarStarted = true; TipJar(context) }
    private var tipJarStarted = false

    /**
     * Grilles tirées à l'avance (une par niveau) pour un lancement instantané. Leur identifiant n'est retenu que si la partie
     * commence (`newLevelGame`).
     */
    private val prepared = mutableMapOf<Level, PuzzleBank.Draw>()
    /** Calculs de score : ils continuent même si l'écran de fin est fermé. */
    private val scope = CoroutineScope(SupervisorJob() + dispatcher)

    init {
        load()
        if (debug.reset) _state = PersistedState()
        if (debug.demo) _state = demoState()
        refreshStreak()
        rescoreHistory()
    }

    private fun bump() { revision++ }

    /** Fin de vie du modèle (Activity terminée pour de bon) : plus aucun calcul ne peut écrire un état périmé. */
    fun close() {
        scope.cancel()
        gameServices.close()
        if (tipJarStarted) tipJar.close()
    }

    /** Vrai tant que la sauvegarde existe sans pouvoir être lue : `persist` n'écrit alors rien du tout. */
    var storageBlocked = false
        private set

    /** Chargement : le fichier principal, sinon la copie de secours. Rien n'est perdu sans prévenir le joueur. */
    private fun load() {
        val (loaded, notice) = store.load { json.decodeFromString(PersistedState.serializer(), it) }
        loaded?.let { _state = it }
        storageBlocked = notice == StorageNotice.Unavailable
        storageNotice = notice
    }

    /** Rien n'est écrit tant qu'une sauvegarde existante n'a pas pu être lue (`storageBlocked`). */
    fun persist() {
        if (!storageBlocked) runCatching { store.write(json.encodeToString(PersistedState.serializer(), _state)) }
        bump()
    }

    /**
     * Retour au premier plan : nouvel essai si la sauvegarde n'était pas lisible. Ce qui a été joué entre-temps, gardé en
     * mémoire, rejoint alors la vraie sauvegarde. `open` : la partie à l'écran ; renvoie celle à y montrer ensuite (la
     * même, ou celle de la sauvegarde si cette grille y était déjà en cours).
     */
    fun retryStorage(open: GameSession? = null): GameSession? {
        if (!storageBlocked) return open
        open?.let { save(it) }
        val played = _state
        val shown = storageNotice
        load()
        if (storageBlocked) {
            storageNotice = shown // déjà dit
            return open
        }
        if (storageNotice == null && _state === played) _state = PersistedState() // fichier disparu entre-temps
        rescoreHistory()
        merge(played)
        refreshStreak()
        persist()
        syncGameServices()
        if (open == null || open.isOver || open.isAbandoned) return open
        val saved = _state.saved[open.puzzle.code.gridKey] ?: return open
        // L'ancienne session ne doit plus rien enregistrer : elle écraserait la partie de la sauvegarde.
        open.isAbandoned = true
        return resume(saved)
    }

    /** Ajoute à l'état chargé ce qui a été joué pendant que la sauvegarde était illisible. La sauvegarde a priorité. */
    private fun merge(played: PersistedState) {
        _state.unrankedCodes.addAll(played.unrankedCodes)
        _state.givenPuzzles.addAll(played.givenPuzzles)
        for ((level, s) in played.stats) {
            val mine = _state.stats[level] ?: LevelStats()
            _state.stats[level] = mine.copy(started = mine.started + s.started)
        }
        for (entry in played.history.reversed()) {
            val known = _state.history.any { it.gridKey == entry.gridKey }
            if (entry.isWin) {
                // Aussi en cours dans la sauvegarde : ce n'était pas un premier essai, et la finir ne comptera pas deux fois.
                _state.saved[entry.gridKey]?.let {
                    _state.unrankedCodes.add(entry.gridKey)
                    _state.saved[entry.gridKey] = it.copy(practice = true)
                }
                recordWin(if (known) entry.copy(practice = true, boards = null, scorePending = false) else entry, null)
            } else {
                _state.history.add(0, entry)
            }
        }
        for ((key, game) in played.saved) {
            if (key !in _state.saved) {
                // Grille déjà jouée d'après la vraie sauvegarde : c'est un entraînement.
                _state.saved[key] = if (_state.history.any { it.gridKey == key }) game.copy(practice = true) else game
            } else if (game.values != com.alexafer.sudokuno.kit.Grid.parse(game.givens)?.cells?.toList() || game.mistakes > 0 || game.hintsUsed > 0) {
                // Déjà en cours dans la sauvegarde : celle-ci reste, l'autre va dans l'historique (reprise possible).
                _state.unrankedCodes.add(key)
                _state.history.add(0, HistoryEntry(code = game.code, mode = game.mode, level = game.level, seconds = game.elapsed,
                    hints = game.hintsUsed, mistakes = game.mistakes, hintsEnabled = game.hintsEnabled,
                    completedAt = game.updatedAt, abandoned = game, rating = game.rating))
            }
        }
        trimHistory()
        _state.challengesWon += played.challengesWon
        _state.achievements.addAll(played.achievements)
        _state.created.addAll(played.created)
        fun join(new: List<GridRecord>, old: MutableList<GridRecord>) {
            val known = new.mapTo(HashSet()) { it.gridKey }
            old.removeAll { it.gridKey in known }
            old.addAll(0, new)
            while (old.size > 200) old.removeAt(old.lastIndex)
        }
        join(played.createdGrids, _state.createdGrids)
        join(played.receivedGrids, _state.receivedGrids)
    }

    private fun trimHistory() { while (_state.history.size > 300) _state.history.removeAt(_state.history.lastIndex) }

    fun resetStatistics() {
        _state = PersistedState()
        persist()
    }

    val today: DayStamp get() = DayStamp.today()

    fun refreshStreak() {
        if (_state.streak.refresh(today) != null) persist()
    }

    // --- Génération ---

    suspend fun generate(code: PuzzleCode): Puzzle = withContext(Dispatchers.Default) { PuzzleFactory.make(code) }

    /** La grille d'un code, avec sa note : celle du code `B` une fois confirmée, calculée pour une grille créée. */
    private suspend fun load(code: PuzzleCode): RatedPuzzle = withContext(Dispatchers.Default) { RatedPuzzle.make(code) }

    /** La grille d'un code reçu, vérifiée hors du fil de l'écran. `null` : pas de solution unique. */
    suspend fun check(code: PuzzleCode): RatedPuzzle? =
        withContext(Dispatchers.Default) { if (PuzzleAnalysis.isPlayable(code)) RatedPuzzle.make(code) else null }

    /** Une grille de la banque qui n'a pas encore été donnée (jamais Légende, qui n'est pas dans la banque). */
    private suspend fun draw(level: Level): PuzzleBank.Draw {
        val given = _state.givenPuzzles.toSet() // copie : l'état ne se lit que sur son fil
        return withContext(Dispatchers.Default) { PuzzleBank.shared.draw(level, given, PuzzleFactory.randomSeed())!! }
    }

    /** Une grille d'avance par niveau (tous sont jouables dès le premier lancement), l'une après l'autre pour ménager le processeur. */
    fun prepareLevels() = scope.launch {
        for (level in Level.generated) prepare(level).join()
    }

    private val preparing = mutableSetOf<Level>()

    /** Tire à l'avance la prochaine grille d'un niveau, pour un lancement instantané (comme `prepare` en Swift). */
    private fun prepare(level: Level) = scope.launch {
        if (level == Level.LEGENDE || prepared[level] != null || !preparing.add(level)) return@launch
        prepared[level] = draw(level)
        preparing.remove(level)
    }

    /** Retient la grille d'une partie qui commence. Niveau épuisé : ses anciens identifiants sont oubliés d'abord. */
    private fun recordGiven(draw: PuzzleBank.Draw, level: Level) {
        if (draw.restarted && draw.id in _state.givenPuzzles) _state.givenPuzzles.removeAll { PuzzleBank.level(it) == level }
        _state.givenPuzzles.add(draw.id)
    }

    // --- Démarrer / reprendre ---

    suspend fun newLevelGame(level: Level): GameSession {
        // Une grille préparée peut avoir été donnée entre-temps (tirage en double, sauvegarde retrouvée) : on en tire une autre.
        val next = prepared.remove(level)?.takeIf { it.restarted || it.id !in _state.givenPuzzles } ?: draw(level)
        recordGiven(next, level)
        prepare(level)
        val s = _state.stats[level.ordinal] ?: LevelStats()
        _state.stats[level.ordinal] = s.copy(started = s.started + 1)
        val session = makeSession(RatedPuzzle(next.puzzle), GameMode.LevelGame, null)
        save(session)
        return session
    }

    /** Lance (ou reprend) une grille de la Légende. Elle compte comme une partie du niveau Légende. */
    suspend fun newLegendGame(legend: LegendPuzzle): GameSession {
        val code = PuzzleCode.Custom(legend.givens)
        _state.saved[code.gridKey]?.let { return resume(it) }
        val session = makeSession(load(code), GameMode.LevelGame, null)
        // Une Légende déjà jouée se rejoue en entraînement : elle ne compte pas comme partie commencée.
        if (!session.practice) {
            val s = _state.stats[Level.LEGENDE.ordinal] ?: LevelStats()
            _state.stats[Level.LEGENDE.ordinal] = s.copy(started = s.started + 1)
        }
        save(session)
        return session
    }

    /** Meilleur temps sur une grille de la Légende (null = jamais résolue). */
    fun legendBest(legend: LegendPuzzle): Int? {
        return bestTime(PuzzleCode.Custom(legend.givens))
    }

    fun legendInProgress(legend: LegendPuzzle): Boolean = isInProgress(PuzzleCode.Custom(legend.givens))

    /** Une grille créée avec l'éditeur est jouée, partagée ou copiée : elle compte pour les succès « créateur ». */
    fun recordCreated(code: PuzzleCode) {
        remember(code, _state.createdGrids)
        val isNew = _state.created.add(code.gridKey)
        persist()
        if (isNew) syncProgressAchievements()
    }

    /** Ajoute (ou remonte) une grille en tête d'une liste de « Mes grilles ». */
    private fun remember(code: PuzzleCode, list: MutableList<GridRecord>) {
        val key = code.gridKey
        list.removeAll { it.gridKey == key }
        list.add(0, GridRecord(code.string, System.currentTimeMillis()))
        while (list.size > 200) list.removeAt(list.lastIndex)
    }

    fun forget(record: GridRecord, received: Boolean) {
        (if (received) _state.receivedGrids else _state.createdGrids).remove(record)
        persist()
    }

    /** Meilleur temps sur une grille (null = jamais résolue). */
    fun bestTime(code: PuzzleCode): Int? {
        val key = code.gridKey
        return state.history.filter { it.isWin && it.gridKey == key }.minOfOrNull { it.seconds }
    }

    fun isInProgress(code: PuzzleCode): Boolean = state.saved.containsKey(code.gridKey)

    /** Ouvre une grille de « Mes grilles » : reprend la partie en cours, sinon la lance. */
    suspend fun openGrid(code: PuzzleCode): GameSession {
        _state.saved[code.gridKey]?.let { return resume(it) }
        return sharedGame(code, null, record = false)
    }

    /**
     * À chaque connexion : renvoie ce qui a pu être obtenu hors connexion (succès, records, série, grille du jour).
     * Sans risque : Play Jeux ignore un succès déjà débloqué et garde le meilleur score.
     */
    fun syncGameServices() {
        gameServices.unlock(_state.achievements.toList())
        // Seulement les scores des grilles parfaites (les classements au score sont partis de zéro).
        for ((board, score) in _state.bestScores) gameServices.submitScore(score, true, listOf(board), null)
        _state.dailyResults[today.dayNumber]?.takeIf { it.onTime && it.ranked }?.score?.let {
            gameServices.submitScore(it, true, listOf(LeaderboardId.DAILY), today)
        }
        gameServices.submitScore(_state.scoreTotal, true, listOf(LeaderboardId.TOTAL), null)
        gameServices.submitStreak(_state.streak.longest)
        syncProgressAchievements()
    }

    /** Succès progressifs (grilles résolues, grilles créées), recalculés depuis l'état local. */
    fun syncProgressAchievements() {
        gameServices.setSteps(AchievementId.SOLVED_100, minOf(_state.history.count { it.isWin }, 100))
        val made = _state.created.size
        if (made >= 1) gameServices.unlock(listOf(AchievementId.created(1)))
        for (n in AchievementId.CREATED.drop(1)) gameServices.setSteps(AchievementId.created(n), minOf(made, n))
    }

    /** Parties en cours, la plus récente d'abord. */
    val inProgress: List<SavedGame> get() = state.saved.values.sortedByDescending { it.updatedAt }

    val lastInProgress: SavedGame?
        get() = inProgress.firstOrNull { it.code != PuzzleCode.Daily(today).string }

    fun resume(saved: SavedGame): GameSession = makeSession(
        Puzzle(saved.puzzleCode, saved.levelValue, com.alexafer.sudokuno.kit.Grid.parse(saved.givens)!!,
            com.alexafer.sudokuno.kit.Grid.parse(saved.solution)!!).let { RatedPuzzle(it, saved.rating ?: it.rating) },
        saved.mode, saved,
    )

    /**
     * Reprend une partie en cours telle quelle (cases, temps, erreurs, notes, indices). Un défi reçu remplace celui
     * de la sauvegarde ; sans défi, on garde l'ancien. Un lien ne recommence jamais une partie (ni n'efface ses erreurs).
     */
    private fun resume(saved: SavedGame, challenge: Challenge?): GameSession {
        if (challenge == null) return resume(saved)
        val s = if (saved.mode is GameMode.Shared) saved.copy(mode = GameMode.Shared(challenge)) else saved.copy(challenge = challenge)
        val session = resume(s)
        save(session)
        return session
    }

    /**
     * Grille du jour. `challenge` : défi reçu par un lien. Il s'affiche et se compare à la fin (et compte comme défi
     * battu), sans rien changer à la série, aux statistiques ni aux classements du jour.
     */
    suspend fun dailyGame(day: DayStamp, challenge: Challenge? = null): GameSession {
        val code = PuzzleCode.Daily(day)
        _state.saved[code.gridKey]?.let { return resume(it, challenge) }
        return makeSession(load(code), GameMode.Daily, null, challenge = challenge)
    }

    /** Un code reçu peut-il être ouvert ? (solution unique, et pas une grille du jour à venir) */
    fun canOpen(code: PuzzleCode): Boolean =
        !(code is PuzzleCode.Daily && (code.day > today || code.day.dayNumber < 0)) && PuzzleAnalysis.isPlayable(code)

    /** Le lien peut-il être ouvert ? Sinon, pourquoi (calcul de solution : hors du fil principal). */
    fun problem(link: com.alexafer.sudokuno.ui.ShareContent.Link?): LinkProblem? {
        if (link == null) return LinkProblem.Invalid
        val code = link.code
        if (code is PuzzleCode.Daily && code.day > today) return LinkProblem.FutureDaily(code.day)
        if (code is PuzzleCode.Daily && code.day.dayNumber < 0) return LinkProblem.Invalid
        return if (canOpen(code)) null else LinkProblem.NotPlayable
    }

    /** Grille reçue (lien, code) : elle rejoint « Mes grilles », sauf si c'est une de mes créations. */
    private fun recordReceived(code: PuzzleCode) {
        if (code.gridKey in _state.created) return
        remember(code, _state.receivedGrids)
        persist()
    }

    /** `ready` : la grille de ce code, si elle vient d'être vérifiée (`check`). */
    suspend fun sharedGame(code: PuzzleCode, challenge: Challenge?, record: Boolean = true, ready: RatedPuzzle? = null): GameSession {
        if (code is PuzzleCode.Daily && code.day <= today) {
            if (record) recordReceived(code)
            // Un code du jour partagé ouvre la grille du jour correspondante (qui compte pour la série si c'est
            // aujourd'hui), avec le défi reçu.
            return dailyGame(code.day, challenge)
        }
        _state.saved[code.gridKey]?.let {
            if (record) recordReceived(it.puzzleCode)
            return resume(it, challenge)
        }
        val puzzle = ready ?: load(code)
        // Le code de la grille chargée, pas celui reçu : une note `B` non confirmée n'entre nulle part.
        if (record) recordReceived(puzzle.puzzle.code)
        // Une grille partagée compte dans les statistiques de son niveau, comme une partie normale, mais seulement
        // au premier chiffre posé (`countStart`) : ouvrir un lien sans jouer ne compte pas.
        return makeSession(puzzle, GameMode.Shared(challenge), null, countsStartLater = true)
    }

    /** Partie ouverte par un lien : elle devient « commencée » dans les statistiques de son niveau au premier chiffre posé. */
    private fun countStart(session: GameSession) {
        if (!session.startPending) return
        if (session.values.toList() == session.puzzle.givens.cells.toList() && session.mistakes == 0) return
        session.startPending = false
        val level = session.puzzle.level.ordinal
        val s = _state.stats[level] ?: LevelStats()
        _state.stats[level] = s.copy(started = s.started + 1)
    }

    /** Recommencer une grille ratée : même grille, nouvelle partie. La grille du jour reste la grille du jour. */
    suspend fun retry(session: GameSession): GameSession {
        val code = session.puzzle.code
        if (code is PuzzleCode.Daily && session.mode == GameMode.Daily) return dailyGame(code.day)
        return sharedGame(code, null, record = false)
    }

    /**
     * Grille ratée : elle quitte les parties en cours et rejoint l'historique, marquée comme telle.
     * Elle ne compte ni comme victoire, ni pour la série, ni pour les classements.
     */
    /** Continuer une grille ratée : elle reste ratée dans l'historique, la suite ne compte pas. */
    fun continueAfterFailure(session: GameSession) {
        session.continueAfterFailure()
        save(session)
    }

    fun fail(session: GameSession) {
        countStart(session)
        val code = session.puzzle.code
        _state.saved.remove(code.gridKey)
        _state.unrankedCodes.add(code.gridKey)
        _state.history.add(0, HistoryEntry(code = code.string, mode = session.mode, level = session.puzzle.level.ordinal,
            seconds = session.elapsed, hints = session.hintsUsed, mistakes = session.mistakes,
            hintsEnabled = session.hintsEnabled, completedAt = System.currentTimeMillis(), playback = session.playback, failed = true,
            practice = session.practice, rating = session.rating))
        trimHistory()
        persist()
    }

    /**
     * Fin d'un entraînement : seulement l'historique (avec son score, pour information). Ni statistiques, ni déblocage,
     * ni série, ni succès, ni total, ni classements.
     */
    private fun completePractice(session: GameSession): CompletionSummary {
        val code = session.puzzle.code
        val entry = HistoryEntry(code = code.string, mode = session.mode, level = session.puzzle.level.ordinal, seconds = session.elapsed,
            hints = session.hintsUsed, mistakes = session.mistakes, hintsEnabled = session.hintsEnabled,
            completedAt = System.currentTimeMillis(), playback = session.playback, practice = true, rating = session.rating)
        _state.history.add(0, entry)
        trimHistory()
        scoreWin(entry)
        persist()
        return CompletionSummary(session.elapsed, session.mistakes, session.hintsUsed, session.hintsEnabled, session.puzzle.level, code,
            session.mode, challenge = session.challenge, practice = true, entryId = entry.id, rating = session.rating)
    }

    /** Score d'une partie, calculé hors du fil principal (juger chaque coup demande de rejouer sa logique). */
    private suspend fun computeScore(entry: HistoryEntry): ScoreRecord? =
        if (entry.playback == null) null else withContext(Dispatchers.Default) { scoreRecord(entry) }

    /**
     * Score d'une partie qui vient d'être gagnée. Si l'app est fermée avant la fin du calcul, `rescoreHistory` le reprend
     * au lancement suivant (`HistoryEntry.needsCredit`).
     */
    private fun scoreWin(entry: HistoryEntry) = scope.launch {
        computeScore(entry)?.let { credit(it, entry) }
    }

    /**
     * Inscrit le score dans l'historique (l'écran de fin l'affiche dès qu'il arrive), l'ajoute au total et l'envoie aux
     * classements. Refaire l'opération ne compte rien en double : on garde le meilleur score par grille et par classement.
     */
    private fun credit(score: ScoreRecord, entry: HistoryEntry) {
        val i = _state.history.indexOfFirst { it.id == entry.id }
        if (i < 0) return
        _state.history[i] = _state.history[i].copy(mistakes = entry.mistakes, score = score, scorePending = false)
        if (entry.practice) { persist(); return }
        if (score.total > (_state.scoredCodes[entry.gridKey] ?: 0)) _state.scoredCodes[entry.gridKey] = score.total
        val boards = mutableListOf<String>()
        var day: DayStamp? = null
        for (board in entry.boards.orEmpty()) {
            if (board == LeaderboardId.DAILY) {
                val code = entry.puzzleCode as? PuzzleCode.Daily ?: continue
                _state.dailyResults[code.day.dayNumber]?.let { _state.dailyResults[code.day.dayNumber] = it.copy(score = score.total) }
                // Score repris un autre jour : le classement du jour affiché n'est plus celui de cette grille.
                if (code.day != today) continue
                day = code.day
            } else {
                _state.bestScores[board] = maxOf(score.total, _state.bestScores[board] ?: 0)
            }
            boards.add(board)
        }
        gameServices.submitScore(score.total, entry.hintsEnabled, boards, day)
        gameServices.submitScore(_state.scoreTotal, true, listOf(LeaderboardId.TOTAL), null)
        persist()
    }

    /**
     * Au lancement : crédite les victoires dont le score n'a pas eu le temps d'être calculé (`needsCredit`), et recalcule
     * les scores faits avec une ancienne version du calcul (affichage seulement), ainsi que le nombre d'erreurs
     * avec la règle de la version 4 (une erreur par case) quand le journal de coups existe (`rescored`).
     */
    private fun rescoreHistory() {
        val stale = _state.history.filter { needsRescore(it) }
        if (stale.isEmpty()) return
        rescoring = scope.launch {
            for (entry in stale) {
                val updated = withContext(Dispatchers.Default) { rescored(entry) }
                val score = updated.score
                if (entry.needsCredit && score != null) { credit(score, updated); continue }
                val i = _state.history.indexOfFirst { it.id == entry.id }
                if (i >= 0) _state.history[i] = _state.history[i].copy(mistakes = updated.mistakes, score = updated.score)
            }
            persist()
        }
    }

    /** Recalcul de l'historique lancé au démarrage (attendu par les tests). */
    internal var rescoring: Job? = null
        private set

    companion object {
        /** Partie à recalculer au lancement : gagnée, avec journal, score absent ou d'une ancienne `Scoring.version`. */
        fun needsRescore(entry: HistoryEntry): Boolean =
            !entry.isAbandoned && !entry.failed && entry.playback != null && entry.score?.isCurrent != true

        /** Score d'une partie d'après son journal (null sans journal). Long : hors du fil principal. */
        fun scoreRecord(entry: HistoryEntry): ScoreRecord? {
            val playback = entry.playback ?: return null
            val level = Scoring.searchLevel(entry.puzzleCode, entry.levelValue, playback.givensGrid)
            val s = Scoring.score(playback.givensGrid, playback.solutionGrid, level, playback.decoded.map { it.scored }, entry.mistakes)
            return ScoreRecord(s.total, s.deduced, s.guessed, s.hinted, s.timePermille, s.version, s.hardest)
        }

        /**
         * Erreurs d'une partie de l'historique selon la règle de la version 4 (`Scoring.countedMistakes` : une erreur par
         * case tant qu'elle n'a pas reçu son chiffre juste). Sans journal, la valeur enregistrée est gardée. Jamais plus
         * que la valeur enregistrée : en mode validation, les chiffres faux corrigés avant `validate()` ne comptaient pas.
         */
        fun recountedMistakes(entry: HistoryEntry): Int {
            val playback = entry.playback ?: return entry.mistakes
            return minOf(entry.mistakes, Scoring.countedMistakes(playback.solutionGrid, playback.decoded.map { it.scored }))
        }

        /** Partie de l'historique recalculée après un changement de `Scoring.version` : erreurs, puis score. */
        fun rescored(entry: HistoryEntry): HistoryEntry {
            val recounted = entry.copy(mistakes = recountedMistakes(entry))
            return recounted.copy(score = scoreRecord(recounted) ?: recounted.score)
        }
    }

    suspend fun replay(entry: HistoryEntry): GameSession {
        val code = entry.puzzleCode
        if (code is PuzzleCode.Daily) return dailyGame(code.day)
        return makeSession(load(code), GameMode.Shared(null), null)
    }

    fun savedDaily(day: DayStamp): SavedGame? = state.saved[PuzzleCode.Daily(day).string]
    fun dailyResult(day: DayStamp): DailyResult? = state.dailyResults[day.dayNumber]

    /**
     * Supprime une partie en cours. Elle reste classable si elle n'avait ni erreur, ni indice, ni chiffre faux posé (en
     * mode validation, un chiffre faux n'est pas encore compté : rien n'est dit au joueur).
     */
    fun deleteSaved(saved: SavedGame) {
        val solution = com.alexafer.sudokuno.kit.Grid.parse(saved.solution)
        val wrong = solution != null && saved.values.withIndex().any { (i, v) -> v != 0 && v != solution[i] }
        if (saved.mistakes > 0 || saved.hintsUsed > 0 || wrong) _state.unrankedCodes.add(saved.gridKey)
        _state.saved.remove(saved.gridKey)
        persist()
    }

    /** Abandon : la partie rejoint l'historique avec son état, pour une reprise. */
    fun abandon(session: GameSession) {
        val snapshot = session.snapshot()
        session.isAbandoned = true
        _state.saved.remove(snapshot.gridKey)
        _state.unrankedCodes.add(snapshot.gridKey)
        _state.history.add(0, HistoryEntry(code = snapshot.code, mode = session.mode, level = session.puzzle.level.ordinal,
            seconds = session.elapsed, hints = session.hintsUsed, mistakes = session.mistakes,
            hintsEnabled = session.hintsEnabled, completedAt = System.currentTimeMillis(), abandoned = snapshot, rating = session.rating))
        persist()
    }

    /** La même grille est déjà en cours : reprendre la partie abandonnée la remplacerait, le joueur doit choisir. */
    fun gameInProgress(blocking: HistoryEntry): SavedGame? = _state.saved[blocking.gridKey]

    /**
     * Reprendre une partie abandonnée : elle redevient une partie en cours. Si la même grille est déjà en cours, rien ne
     * change (null) sans l'accord du joueur (`replacing`).
     */
    fun resumeAbandoned(entry: HistoryEntry, replacing: Boolean = false): GameSession? {
        val saved = entry.abandoned ?: return null
        if (!replacing && gameInProgress(entry) != null) return null
        _state.history.removeAll { it.id == entry.id }
        // Aussi pour les parties abandonnées avant l'existence de `unrankedCodes`.
        _state.unrankedCodes.add(entry.gridKey)
        val session = resume(saved)
        save(session)
        return session
    }

    private fun makeSession(rated: RatedPuzzle, mode: GameMode, saved: SavedGame?, challenge: Challenge? = null,
                            countsStartLater: Boolean = false): GameSession {
        val puzzle = rated.puzzle
        // Mode validation : toujours à partir de Diabolique, ou partout avec le réglage « Mode difficile ».
        // Une grille déjà jouée (réussie, ratée ou abandonnée) ne compte plus : entraînement.
        val key = puzzle.code.gridKey
        val practice = _state.history.any { it.gridKey == key }
        // Un entraînement ne compte nulle part, pas même comme partie commencée.
        val session = GameSession(puzzle, mode, settings, strict = puzzle.level.mistakeLimit == null || settings.hardMode, saved = saved,
            practice = practice, challenge = challenge, startPending = countsStartLater && !practice, rating = rated.rating)
        if (saved == null && debug.prefillAllBut > 0) session.debugPrefill(debug.prefillAllBut)
        if (saved == null && debug.fillWithError) session.debugFillWithError()
        if (saved == null && debug.startElapsed > 0) session.debugSetElapsed(debug.startElapsed)
        if (saved == null && debug.fillNotes) session.debugFillNotes()
        session.onChange = { if (!session.isOver && !session.isAbandoned) save(session) }
        return session
    }

    fun save(session: GameSession) {
        if (session.isOver || session.isAbandoned) return
        countStart(session)
        if (session.mistakes > 0 || session.hintsUsed > 0) _state.unrankedCodes.add(session.puzzle.code.gridKey)
        _state.saved[session.puzzle.code.gridKey] = session.snapshot()
        persist()
    }

    // --- Fin de partie ---

    fun complete(session: GameSession): CompletionSummary {
        _state.saved.remove(session.puzzle.code.gridKey)
        if (session.practice) return completePractice(session)
        countStart(session)
        return recordWin(HistoryEntry(code = session.puzzle.code.string, mode = session.mode, level = session.puzzle.level.ordinal,
            seconds = session.elapsed, hints = session.hintsUsed, mistakes = session.mistakes, hintsEnabled = session.hintsEnabled,
            completedAt = System.currentTimeMillis(), playback = session.playback, rating = session.rating), session.challenge)
    }

    /** Compte une grille réussie : statistiques, déblocage, série, succès, classements et historique. */
    private fun recordWin(win: HistoryEntry, challenge: Challenge?): CompletionSummary {
        val code = win.puzzleCode
        val level = win.levelValue
        var summary = CompletionSummary(win.seconds, win.mistakes, win.hints, win.hintsEnabled, level, code, win.mode, challenge = challenge,
            rating = win.rating)
        val newAchievements = mutableListOf<String>()
        // Classements : seules les grilles parfaites comptent. Sans indice, sans erreur, et du premier coup
        // (la grille n'a jamais été terminée, ratée ni abandonnée, ni entamée avec une erreur ou un indice puis supprimée).
        // Un temps impossible (grille remplie en quelques secondes) n'est jamais classé.
        val ranked = summary.isPerfect && _state.history.none { it.gridKey == win.gridKey } && win.gridKey !in _state.unrankedCodes &&
            win.seconds >= level.minimumPlausibleSeconds
        /** Classements où ira le score, une fois calculé (`scoreWin`). */
        val boards = mutableListOf<String>()

        when (win.mode) {
            GameMode.LevelGame -> {
                val s = _state.stats[level.ordinal] ?: LevelStats()
                val best = s.bestSeconds
                val isRecord = best == null || win.seconds < best
                _state.stats[level.ordinal] = s.copy(
                    won = s.won + 1, totalSeconds = s.totalSeconds + win.seconds,
                    perfect = s.perfect + if (summary.isPerfect) 1 else 0,
                    bestSeconds = if (isRecord) win.seconds else best,
                    bestRankedSeconds = if (ranked) minOf(win.seconds, s.bestRankedSeconds ?: Int.MAX_VALUE) else s.bestRankedSeconds,
                )
                summary = summary.copy(previousBest = best, isNewRecord = isRecord && best != null)
                // Les niveaux sont tous ouverts : une victoire peut atteindre plusieurs paliers d'un coup.
                val pending = Level.entries.drop(1).filter { !_state.progress.isUnlocked(it) }
                _state.progress.recordWin(level)
                val reached = pending.filter { _state.progress.isUnlocked(it) }
                summary = summary.copy(levelMilestone = reached.lastOrNull())
                newAchievements += reached.map { AchievementId.unlocked(it) }
                // Au score, la Légende a aussi son classement : le score tient compte de la difficulté de chaque chiffre.
                if (ranked) boards += listOf(LeaderboardId.level(level), LeaderboardId.BEST)
            }
            GameMode.Daily -> if (code is PuzzleCode.Daily) {
                val onTime = code.day == DayStamp.fromMillis(win.completedAt)
                // Un résultat classé reste : rejouer la grille du jour ne le remplace pas.
                val previous = _state.dailyResults[code.day.dayNumber]
                if (previous == null || (onTime && !previous.ranked)) {
                    _state.dailyResults[code.day.dayNumber] = DailyResult(win.seconds, win.hints, win.mistakes, onTime, ranked && onTime)
                }
                if (onTime) {
                    val milestone = _state.streak.recordCompletion(code.day)
                    summary = summary.copy(countsForDaily = true, milestone = milestone, streak = _state.streak.current)
                    if (ranked) boards += listOf(LeaderboardId.DAILY, LeaderboardId.BEST)
                    gameServices.submitStreak(_state.streak.longest)
                    for (m in AchievementId.STREAKS) if (_state.streak.current >= m) newAchievements.add(AchievementId.streak(m))
                }
            }
            is GameMode.Shared -> {
                // Une grille partagée réussie compte dans les statistiques de son niveau (pas dans les records ni le déblocage).
                val s = _state.stats[level.ordinal] ?: LevelStats()
                _state.stats[level.ordinal] = s.copy(won = s.won + 1, totalSeconds = s.totalSeconds + win.seconds,
                    perfect = s.perfect + if (summary.isPerfect) 1 else 0)
            }
        }

        // Défi battu, quelle que soit la grille (partagée, du jour ou de niveau) : comme l'annonce l'écran de fin.
        if (challenge != null && win.seconds < challenge.seconds) {
            _state.challengesWon++
            newAchievements.add(AchievementId.FIRST_CHALLENGE_WON)
        }

        val entry = win.copy(boards = boards.ifEmpty { null }, score = null, scorePending = true)
        summary = summary.copy(entryId = entry.id)
        _state.history.add(0, entry)
        scoreWin(entry)
        trimHistory()

        if (summary.isPerfect) newAchievements.add(AchievementId.PERFECT)
        if (level == Level.DIABOLIQUE) newAchievements.add(AchievementId.FIRST_DIABOLIQUE)
        if (level == Level.LEGENDE) newAchievements.add(AchievementId.FIRST_LEGEND)
        val fresh = newAchievements.filter { it !in _state.achievements }
        _state.achievements.addAll(fresh)
        gameServices.unlock(fresh)
        syncProgressAchievements()

        persist()
        return summary
    }

    /** État de démonstration pour les captures : 12 jours de série, niveaux débloqués, records. */
    private fun demoState(): PersistedState {
        val s = PersistedState()
        val t = DayStamp.today()
        for (k in 12 downTo 1) {
            val day = t.adding(-k)
            s.streak.recordCompletion(day)
            s.dailyResults[day.dayNumber] = DailyResult(240 + k * 17, if (k % 3 == 0) 1 else 0, 0, true)
        }
        repeat(7) { s.progress.recordWin(Level.FACILE) }
        repeat(10) { s.progress.recordWin(Level.MOYEN) }
        repeat(4) { s.progress.recordWin(Level.DIFFICILE) }
        s.stats[Level.FACILE.ordinal] = LevelStats(8, 7, 7 * 251, 168, 5)
        s.stats[Level.MOYEN.ordinal] = LevelStats(11, 10, 10 * 402, 297, 6)
        s.stats[Level.DIFFICILE.ordinal] = LevelStats(5, 4, 4 * 655, 541, 1)
        return s
    }
}

/** Options de test (intent extras en debug), équivalentes aux arguments de lancement iOS. */
data class DebugOptions(
    val reset: Boolean = false,
    val demo: Boolean = false,
    val prefillAllBut: Int = 0,
    val startElapsed: Int = 0,
    val noGameServices: Boolean = false,
    val fillNotes: Boolean = false,
    val fillWithError: Boolean = false,
)

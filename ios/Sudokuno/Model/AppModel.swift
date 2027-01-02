import Foundation
import Observation
import SudokuKit

struct LevelStats: Codable, Hashable {
    var started = 0
    var won = 0
    var totalSeconds = 0
    var bestSeconds: Int?
    var perfect = 0
    /// Meilleur temps d'une grille parfaite (voir `AppModel.complete`) : le seul envoyé aux classements.
    var bestRankedSeconds: Int?

    var averageSeconds: Int? { won > 0 ? totalSeconds / won : nil }
    var winRate: Double? { started > 0 ? Double(won) / Double(started) : nil }
}

/// Une grille de « Mes grilles » (créée avec l'éditeur ou reçue par lien / code).
struct GridRecord: Codable, Hashable, Identifiable {
    var code: String
    var date: Date
    var id: String { code }
    var puzzleCode: PuzzleCode? { PuzzleCode(string: code) }
    /// Même grille que ce code, même écrite avec l'autre genre de code (`C` ou `B`).
    func isSameGrid(as other: PuzzleCode) -> Bool { code == other.string || puzzleCode?.isSameGrid(as: other) == true }
}

struct DailyResult: Codable, Hashable {
    var seconds: Int
    var hints: Int
    var mistakes: Int
    /// Réussie pendant sa journée (compte pour la série et Game Center).
    var onTime: Bool
    /// Grille parfaite, donc envoyée au classement du jour. Absent des sauvegardes d'avant cette règle.
    var ranked: Bool?
    /// Score de la partie classée (classement du jour au score), une fois calculé.
    var score: Int?
}

/// Une grille terminée, pour l'historique.
struct HistoryEntry: Codable, Hashable, Identifiable {
    var id = UUID()
    var code: PuzzleCode
    var mode: GameMode
    var level: Level
    var seconds: Int
    var hints: Int
    var mistakes: Int
    var hintsEnabled: Bool
    var completedAt: Date
    /// Partie abandonnée : son état complet, pour pouvoir la reprendre. nil = partie réussie.
    var abandoned: SavedGame?
    /// Journal de la partie terminée, pour la revoir coup par coup. Absent des parties d'avant le replay.
    var playback: Playback?
    /// Grille ratée (trop d'erreurs, ou validation d'une grille fausse). Absent = non.
    var failed: Bool?
    /// Score de la partie réussie, calculé juste après la victoire.
    var score: GameScore?
    /// Classements où envoyer le score dès qu'il est calculé (grille parfaite du premier coup). Absent = aucun.
    var boards: [String]?
    /// Victoire dont le score n'est pas encore calculé ni crédité (`AppModel.credit`). Si l'app est fermée avant, c'est
    /// repris au lancement suivant. Absent = rien à créditer (dont les parties d'avant l'existence du score).
    var scorePending: Bool?
    /// Partie d'entraînement (grille déjà jouée, ou ratée puis continuée) : elle ne compte nulle part. Absent = non.
    var practice: Bool?
    /// Note de la grille en dixièmes, connue au début de la partie. Absent = ancienne partie, Légende ou grille du jour :
    /// elle garde son niveau, rien n'est calculé ni ajouté après coup.
    var rating: Int?

    var isAbandoned: Bool { abandoned != nil }
    var isFailed: Bool { failed == true }
    /// Grille réellement réussie : ni abandonnée, ni ratée.
    var isWin: Bool { !isAbandoned && !isFailed && !isPractice }
    var isPractice: Bool { practice == true }
    /// Le score reste à créditer (total, résultat du jour, classements). `boards` sans score : victoire classée de la
    /// 1.0.16 dont le calcul a été coupé. Une partie d'avant le score n'a ni l'un ni l'autre : affichage seulement.
    var needsCredit: Bool { isWin && score == nil && (scorePending == true || boards != nil) }

    /// La partie à revoir : celle d'une grille terminée, ou le début d'une partie abandonnée.
    var review: Playback? {
        if let saved = abandoned { return saved.moves.map { Playback(givens: saved.givens, solution: saved.solution, moves: $0) } }
        return playback
    }
}

/// Tout ce qui est sauvegardé sur l'appareil (fichier JSON local, rien n'est envoyé).
struct PersistedState: Codable {
    var streak = StreakState()
    var progress = LevelProgress()
    var stats: [Level: LevelStats] = [:]
    var saved: [String: SavedGame] = [:]
    var currentLevelGame: String?
    var dailyResults: [Int: DailyResult] = [:]
    var achievements: Set<String> = []
    var challengesWon = 0
    var history: [HistoryEntry] = []
    /// Codes des grilles créées avec l'éditeur (jouées, partagées ou copiées).
    var created: Set<String> = []
    /// « Mes grilles », la plus récente d'abord.
    var createdGrids: [GridRecord] = []
    var receivedGrids: [GridRecord] = []
    /// Meilleur score envoyé à chaque classement (hors classement du jour), pour le renvoyer à la connexion.
    var bestScores: [String: Int] = [:]
    /// Meilleur score de chaque grille réussie : leur somme est le total (`LeaderboardID.total`).
    var scoredCodes: [String: Int] = [:]
    /// Grilles qui ne peuvent plus être classées : déjà entamées avec une erreur ou un indice, abandonnées ou ratées,
    /// même si la partie a ensuite été supprimée. Absent des sauvegardes d'avant la 1.1.0. Jamais montré au joueur :
    /// en mode validation, ce serait lui dire que sa grille supprimée avait un chiffre faux.
    var unrankedCodes: Set<String> = []
    /// Identifiants des grilles de `PuzzleBank` déjà données, pour ne pas tirer deux fois la même. Absent des sauvegardes
    /// d'avant la banque.
    var givenPuzzles: Set<Int> = []
    /// Progression dans la campagne. Absente tant que le joueur n'y est pas entré, et des sauvegardes d'avant.
    var campaign: CampaignProgress?
    /// Grille de fin de chapitre commencée, par chapitre (`Campaign.Chapter.rawValue`).
    var campaignGrids: [String: CampaignGridGame]?
    var scoreTotal: Int { scoredCodes.values.reduce(0, +) }

    init() {}

    // Décodage tolérant : un champ ajouté dans une mise à jour ne doit pas effacer la progression.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        streak = try c.decodeIfPresent(StreakState.self, forKey: .streak) ?? StreakState()
        progress = try c.decodeIfPresent(LevelProgress.self, forKey: .progress) ?? LevelProgress()
        stats = try c.decodeIfPresent([Level: LevelStats].self, forKey: .stats) ?? [:]
        saved = try c.decodeIfPresent([String: SavedGame].self, forKey: .saved) ?? [:]
        currentLevelGame = try c.decodeIfPresent(String.self, forKey: .currentLevelGame)
        dailyResults = try c.decodeIfPresent([Int: DailyResult].self, forKey: .dailyResults) ?? [:]
        achievements = try c.decodeIfPresent(Set<String>.self, forKey: .achievements) ?? []
        challengesWon = try c.decodeIfPresent(Int.self, forKey: .challengesWon) ?? 0
        history = try c.decodeIfPresent([HistoryEntry].self, forKey: .history) ?? []
        created = try c.decodeIfPresent(Set<String>.self, forKey: .created) ?? []
        createdGrids = try c.decodeIfPresent([GridRecord].self, forKey: .createdGrids) ?? []
        receivedGrids = try c.decodeIfPresent([GridRecord].self, forKey: .receivedGrids) ?? []
        bestScores = try c.decodeIfPresent([String: Int].self, forKey: .bestScores) ?? [:]
        scoredCodes = try c.decodeIfPresent([String: Int].self, forKey: .scoredCodes) ?? [:]
        unrankedCodes = try c.decodeIfPresent(Set<String>.self, forKey: .unrankedCodes) ?? []
        givenPuzzles = try c.decodeIfPresent(Set<Int>.self, forKey: .givenPuzzles) ?? []
        // Illisibles, ces deux champs n'empêchent jamais de lire le reste.
        campaign = (try? c.decodeIfPresent(CampaignProgress.self, forKey: .campaign)) ?? nil
        campaignGrids = ((try? c.decodeIfPresent([String: CampaignGridGame].self, forKey: .campaignGrids)) ?? nil)?.filter(\.value.isValid)
    }
}

/// Résumé affiché à la fin d'une partie.
struct CompletionSummary: Hashable {
    var seconds: Int
    var mistakes: Int
    var hints: Int
    var hintsEnabled: Bool
    var level: Level
    /// Note de la grille en dixièmes, si elle est connue.
    var rating: Int?
    var code: PuzzleCode
    var mode: GameMode
    var isNewRecord = false
    var previousBest: Int?
    var streak: Int?
    var milestone: Int?
    var levelMilestone: Level?
    var countsForDaily = false
    /// Défi reçu (grille partagée, ou lien avec défi vers une autre grille) : comparé au temps à la fin.
    var challenge: Challenge?
    /// Entraînement : la partie ne compte pas.
    var practice = false
    /// Ligne de l'historique de cette partie : son score y arrive dès qu'il est calculé.
    var entryID: UUID?

    var isPerfect: Bool { hints == 0 && mistakes == 0 }
}

/// Ce qu'il faut dire une fois au joueur après un chargement difficile du fichier d'état.
enum StorageNotice: Equatable {
    /// Le fichier principal était illisible : la copie de secours a été reprise.
    case restoredFromBackup
    /// Rien n'était lisible : l'app repart de zéro, l'ancien fichier est gardé sous ce nom.
    case unreadable(keptAs: String)
    /// Le fichier existe mais ne peut pas être lu pour l'instant : rien n'est écrit, nouvel essai au retour dans l'app.
    case unavailable
}

@Observable
final class AppModel {
    private(set) var state = PersistedState()
    /// Message à montrer une fois (voir `RootView`), puis remis à nil.
    var storageNotice: StorageNotice?
    var gameCenter = GameCenterService()
    let tipJar = TipJar()

    /// Grilles tirées à l'avance (une par niveau) pour un lancement instantané. Leur identifiant n'est retenu que si la
    /// partie commence (`newLevelGame`).
    private var prepared: [Level: PuzzleBank.Draw] = [:]
    private var preparing: Set<Level> = []

    /// Dossier du fichier d'état : Application Support (un dossier temporaire dans les tests).
    private let directory: URL
    private var fileURL: URL { directory.appendingPathComponent(Self.stateFile) }
    /// Copie de secours : l'état précédent, renommé à chaque sauvegarde (rotation simple).
    private var backupURL: URL { directory.appendingPathComponent(Self.backupFile) }
    static let stateFile = "sudokuno-state.json"
    static let backupFile = "sudokuno-state.backup.json"

    init(directory: URL? = nil) {
        let dir = directory ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.directory = dir
        if let loaded = load() { state = loaded } else { storageBlocked = true; storageNotice = .unavailable }
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "debugReset") { state = PersistedState() }
        if UserDefaults.standard.bool(forKey: "debugDemo") { state = Self.demoState() }
        // Tests d'interface : progression de départ dans la campagne (JSON de `CampaignProgress`, en base 64).
        if let json = UserDefaults.standard.string(forKey: "debugCampaign").flatMap({ Data(base64Encoded: $0) }),
           let p = try? JSONDecoder().decode(CampaignProgress.self, from: json) { state.campaign = p }
        #endif
        refreshStreak()
        gameCenter.onAuthenticated = { [weak self] in self?.syncGameCenter() }
        rescoreHistory()
    }

    #if DEBUG
    /// État de démonstration pour les captures App Store : 12 jours de série et des records.
    static func demoState() -> PersistedState {
        var s = PersistedState()
        let today = DayStamp.today
        for k in stride(from: 12, through: 1, by: -1) {
            let day = today.adding(days: -k)
            s.streak.recordCompletion(day: day)
            s.dailyResults[day.dayNumber] = DailyResult(seconds: 240 + k * 17, hints: k % 3 == 0 ? 1 : 0, mistakes: 0, onTime: true)
        }
        for _ in 0..<7 { s.progress.recordWin(.facile) }
        for _ in 0..<10 { s.progress.recordWin(.moyen) }
        for _ in 0..<4 { s.progress.recordWin(.difficile) }
        s.stats[.facile] = LevelStats(started: 8, won: 7, totalSeconds: 7 * 251, bestSeconds: 168, perfect: 5)
        s.stats[.moyen] = LevelStats(started: 11, won: 10, totalSeconds: 10 * 402, bestSeconds: 297, perfect: 6)
        s.stats[.difficile] = LevelStats(started: 5, won: 4, totalSeconds: 4 * 655, bestSeconds: 541, perfect: 1)
        return s
    }
    #endif

    // MARK: - Persistance

    private enum Loaded {
        /// `missing` : le fichier n'existe pas. `damaged` : lu, mais son contenu est abîmé. `unavailable` : il existe et
        /// ne peut pas être lu pour l'instant (droits, protection des données avant le premier déverrouillage…).
        case missing, damaged, unavailable, ok(PersistedState)
    }

    /// Vrai tant que la sauvegarde existe sans pouvoir être lue : `persist` n'écrit alors rien du tout.
    private(set) var storageBlocked = false

    private func read(_ url: URL) -> Loaded {
        let data: Data
        do {
            data = try Data(contentsOf: url)
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile || error.code == .fileNoSuchFile {
            return .missing
        } catch {
            return .unavailable
        }
        guard let decoded = try? JSONDecoder().decode(PersistedState.self, from: data) else { return .damaged }
        return .ok(decoded)
    }

    /// Un fichier abîmé n'est jamais écrasé ni supprimé : il est mis de côté sous un nom libre
    /// (`sudokuno-state.damaged-AAAAMMJJ-HHMMSS.json`). Renvoie ce nom.
    @discardableResult
    private func setAside(_ url: URL) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyyMMdd-HHmmss"
        let stamp = f.string(from: .now)
        for n in 1... {
            let name = "sudokuno-state.damaged-\(stamp)" + (n == 1 ? "" : "-\(n)") + ".json"
            let target = directory.appendingPathComponent(name)
            if FileManager.default.fileExists(atPath: target.path) { continue }
            if (try? FileManager.default.moveItem(at: url, to: target)) != nil { return name }
            if n > 50 { return url.lastPathComponent }
        }
        return url.lastPathComponent
    }

    /// Chargement : le fichier principal, sinon la copie de secours. Rien n'est perdu sans prévenir le joueur.
    /// `nil` : un fichier existe mais n'est pas lisible pour l'instant ; aucun des deux n'est alors touché.
    private func load() -> PersistedState? {
        let main = read(fileURL)
        if case .ok(let s) = main { return s }
        if case .unavailable = main { return nil }
        // Principal absent (arrêt entre les deux renommages de `persist` : la copie de secours est le dernier état,
        // ou premier lancement) ou abîmé. La copie est lue avant de déplacer quoi que ce soit.
        let backup = read(backupURL)
        if case .unavailable = backup { return nil }
        var kept: String?
        if case .damaged = main { kept = setAside(fileURL) }
        switch backup {
        case .ok(let s):
            if kept != nil { storageNotice = .restoredFromBackup }
            return s
        case .damaged:
            let keptBackup = setAside(backupURL)
            storageNotice = .unreadable(keptAs: kept ?? keptBackup)
        case .missing, .unavailable:
            if let kept { storageNotice = .unreadable(keptAs: kept) }
        }
        return PersistedState()
    }

    /// Retour au premier plan : nouvel essai si la sauvegarde n'était pas lisible. Ce qui a été joué entre-temps, gardé
    /// en mémoire, rejoint alors la vraie sauvegarde. `open` : la partie à l'écran ; renvoie celle à y montrer ensuite
    /// (la même, reprise avec les bonnes règles, ou celle de la sauvegarde si cette grille y était déjà en cours).
    func retryStorage(open: GameSession? = nil) -> GameSession? {
        guard storageBlocked else { return open }
        if let open { save(open) }
        guard let loaded = load() else { return open }
        storageBlocked = false
        if storageNotice == .unavailable { storageNotice = nil }
        let played = state
        state = loaded
        rescoreHistory()
        merge(played)
        refreshStreak()
        persist()
        syncGameCenter()
        guard let open, !open.isOver, !open.isAbandoned, let saved = state.saved[open.puzzle.code.gridKey] else { return open }
        // L'ancienne session ne doit plus rien enregistrer : elle écraserait la partie de la sauvegarde.
        open.isAbandoned = true
        return resume(saved)
    }

    /// Ajoute à l'état chargé ce qui a été joué pendant que la sauvegarde était illisible. La sauvegarde a priorité.
    private func merge(_ played: PersistedState) {
        state.unrankedCodes.formUnion(played.unrankedCodes)
        state.givenPuzzles.formUnion(played.givenPuzzles)
        for (level, stats) in played.stats { state.stats[level, default: LevelStats()].started += stats.started }
        for var entry in played.history.reversed() {
            let known = state.history.contains { $0.code.isSameGrid(as: entry.code) }
            if entry.isWin && known { entry.practice = true; entry.boards = nil; entry.scorePending = nil }
            if entry.isWin {
                // Aussi en cours dans la sauvegarde : ce n'était pas un premier essai, et la finir ne comptera pas deux fois.
                if state.saved[entry.code.gridKey] != nil {
                    state.unrankedCodes.insert(entry.code.gridKey)
                    state.saved[entry.code.gridKey]?.practice = true
                }
                _ = recordWin(entry, challenge: nil)
            } else {
                state.history.insert(entry, at: 0)
            }
        }
        for (code, var game) in played.saved {
            if state.saved[code] == nil {
                if state.history.contains(where: { $0.code.isSameGrid(as: game.code) }) { game.practice = true }
                state.saved[code] = game
            } else if game.values != game.givens.cells || game.mistakes > 0 || game.hintsUsed > 0 {
                // Déjà en cours dans la sauvegarde : celle-ci reste, l'autre va dans l'historique (reprise possible).
                state.unrankedCodes.insert(code)
                state.history.insert(HistoryEntry(code: game.code, mode: game.mode, level: game.level, seconds: game.elapsed,
                                                  hints: game.hintsUsed, mistakes: game.mistakes, hintsEnabled: game.hintsEnabled,
                                                  completedAt: game.updatedAt, abandoned: game, rating: game.rating), at: 0)
            }
        }
        if state.currentLevelGame == nil { state.currentLevelGame = played.currentLevelGame }
        state.challengesWon += played.challengesWon
        state.achievements.formUnion(played.achievements)
        if let mine = played.campaign { state.campaign = state.campaign?.merged(with: mine) ?? mine }
        for (chapter, game) in played.campaignGrids ?? [:] {
            // La même grille finale des deux côtés, ou deux différentes : on garde la plus avancée.
            if let kept = state.campaignGrids?[chapter], kept.placed >= game.placed { continue }
            state.campaignGrids = (state.campaignGrids ?? [:]).merging([chapter: game]) { $1 }
        }
        state.created.formUnion(played.created)
        func joined(_ new: [GridRecord], _ old: [GridRecord]) -> [GridRecord] {
            let known = Set(new.compactMap { $0.puzzleCode?.gridKey })
            return Array((new + old.filter { !known.contains($0.puzzleCode?.gridKey ?? $0.code) }).prefix(200))
        }
        state.createdGrids = joined(played.createdGrids, state.createdGrids)
        state.receivedGrids = joined(played.receivedGrids, state.receivedGrids)
    }

    /// Écriture atomique dans un fichier temporaire, puis rotation : l'état précédent (lisible, puisqu'il a été chargé
    /// ou écrit par l'app) devient la copie de secours, et le nouveau prend sa place.
    /// Rien n'est écrit tant qu'une sauvegarde existante n'a pas pu être lue (`storageBlocked`).
    func persist() {
        guard !storageBlocked, let data = try? JSONEncoder().encode(state) else { return }
        let fresh = directory.appendingPathComponent(Self.stateFile + ".new")
        guard (try? data.write(to: fresh, options: .atomic)) != nil else { return }
        if FileManager.default.fileExists(atPath: fileURL.path) { _ = rename(fileURL.path, backupURL.path) }
        _ = rename(fresh.path, fileURL.path)
    }

    func resetStatistics() {
        state = PersistedState()
        persist()
    }

    // MARK: - Campagne

    /// La campagne n'écrit que dans `campaign` et `campaignGrids` : ni score, ni statistiques, ni série, ni historique, ni succès.
    var campaign: CampaignProgress { state.campaign ?? CampaignProgress() }

    func updateCampaign(_ change: (inout CampaignProgress) -> Void) {
        var p = campaign
        change(&p)
        guard p != state.campaign else { return }
        state.campaign = p
        persist()
    }

    func campaignGrid(_ chapter: Campaign.Chapter) -> CampaignGridGame? { state.campaignGrids?[chapter.rawValue] }

    func saveCampaignGrid(_ game: CampaignGridGame) {
        state.campaignGrids = (state.campaignGrids ?? [:]).merging([game.chapter: game]) { $1 }
        persist()
    }

    /// Grille de fin de chapitre terminée : elle compte, et quitte les grilles commencées.
    func finishCampaignGrid(_ game: CampaignGridGame) {
        state.campaignGrids?[game.chapter] = nil
        state.campaign = campaign.crediting(game)
        persist()
    }

    // MARK: - Série

    var today: DayStamp { .today }

    func refreshStreak() {
        if state.streak.refresh(today: today) != nil { persist() }
    }

    // MARK: - Génération

    static func generate(_ code: PuzzleCode) async -> Puzzle {
        await Task.detached(priority: .userInitiated) { PuzzleFactory.make(code) }.value
    }

    /// La grille d'un code, avec sa note : celle du code `B` une fois confirmée, calculée pour une grille créée.
    static func load(_ code: PuzzleCode) async -> RatedPuzzle {
        await Task.detached(priority: .userInitiated) { RatedPuzzle.make(code) }.value
    }

    /// La grille d'un code reçu, vérifiée hors du fil de l'écran. `nil` : pas de solution unique.
    static func check(_ code: PuzzleCode) async -> RatedPuzzle? {
        await Task.detached(priority: .userInitiated) { PuzzleAnalysis.isPlayable(code) ? RatedPuzzle.make(code) : nil }.value
    }

    /// Une grille de la banque qui n'a pas encore été donnée (jamais Légende, qui n'est pas dans la banque).
    private func draw(_ level: Level) async -> PuzzleBank.Draw {
        let given = state.givenPuzzles
        return await Task.detached(priority: .userInitiated) {
            PuzzleBank.shared.draw(level, given: given, seed: PuzzleFactory.randomSeed())!
        }.value
    }

    func prepare(_ level: Level) {
        guard level != .legende, prepared[level] == nil, !preparing.contains(level) else { return }
        preparing.insert(level)
        Task {
            prepared[level] = await draw(level)
            preparing.remove(level)
        }
    }

    /// Retient la grille d'une partie qui commence. Niveau épuisé : ses anciens identifiants sont oubliés d'abord.
    private func recordGiven(_ draw: PuzzleBank.Draw, level: Level) {
        if draw.restarted, state.givenPuzzles.contains(draw.id) {
            state.givenPuzzles = state.givenPuzzles.filter { PuzzleBank.level(of: $0) != level }
        }
        state.givenPuzzles.insert(draw.id)
    }

    /// Une grille créée avec l'éditeur est jouée, partagée ou copiée : elle compte pour les succès « créateur ».
    func recordCreated(_ code: PuzzleCode) {
        Self.remember(code, in: &state.createdGrids)
        let isNew = state.created.insert(code.gridKey).inserted
        persist()
        if isNew { syncProgressAchievements() }
    }

    /// Ajoute (ou remonte) une grille en tête d'une liste de « Mes grilles ».
    private static func remember(_ code: PuzzleCode, in list: inout [GridRecord]) {
        list.removeAll { $0.isSameGrid(as: code) }
        list.insert(GridRecord(code: code.string, date: .now), at: 0)
        if list.count > 200 { list.removeLast(list.count - 200) }
    }

    func forget(_ record: GridRecord, received: Bool) {
        if received { state.receivedGrids.removeAll { $0 == record } } else { state.createdGrids.removeAll { $0 == record } }
        persist()
    }

    /// Meilleur temps sur une grille (nil = jamais résolue).
    func bestTime(_ code: PuzzleCode) -> Int? {
        state.history.filter { $0.isWin && $0.code.isSameGrid(as: code) }.map(\.seconds).min()
    }

    func isInProgress(_ code: PuzzleCode) -> Bool { state.saved[code.gridKey] != nil }

    /// Ouvre une grille de « Mes grilles » : reprend la partie en cours, sinon la lance.
    func openGrid(_ code: PuzzleCode) async -> GameSession {
        if let saved = state.saved[code.gridKey] { return resume(saved) }
        return await sharedGame(code: code, challenge: nil, record: false)
    }

    /// À chaque connexion : renvoie ce qui a pu être obtenu hors connexion (succès, records, série, grille du jour).
    /// Sans risque : Game Center ignore un succès déjà obtenu et garde le meilleur score.
    func syncGameCenter() {
        gameCenter.report(achievements: Array(state.achievements).sorted())
        // Seulement les scores des grilles parfaites (les classements au score sont partis de zéro).
        for (board, score) in state.bestScores { gameCenter.submit(score: score, hintsEnabled: true, leaderboards: [board]) }
        if let r = state.dailyResults[today.dayNumber], r.onTime, r.ranked == true, let score = r.score {
            gameCenter.submit(score: score, hintsEnabled: true, leaderboards: [LeaderboardID.daily])
        }
        gameCenter.submit(score: state.scoreTotal, hintsEnabled: true, leaderboards: [LeaderboardID.total])
        gameCenter.submitStreak(state.streak.longest)
        syncProgressAchievements()
    }

    /// Succès progressifs (grilles résolues, grilles créées), recalculés depuis l'état local.
    func syncProgressAchievements() {
        let solved = state.history.filter(\.isWin).count
        let made = state.created.count
        var items: [(id: String, percent: Double)] = [(AchievementID.solved100, Double(min(solved, 100)))]
        for n in AchievementID.createdSteps where made > 0 {
            items.append((AchievementID.created(n), Double(min(made, n)) * 100 / Double(n)))
        }
        gameCenter.report(progress: items)
    }

    /// Lance (ou reprend) une grille de la Légende. Elle compte comme une partie du niveau Légende.
    func newLegendGame(_ legend: LegendPuzzle) async -> GameSession {
        let code = PuzzleCode.custom(legend.givens)
        if let saved = state.saved[code.gridKey] { return resume(saved) }
        let puzzle = await Self.load(code)
        let session = makeSession(puzzle, mode: .level, saved: nil)
        // Un entraînement ne compte nulle part, pas même comme partie commencée.
        if !session.practice { state.stats[.legende, default: LevelStats()].started += 1 }
        save(session)
        return session
    }

    /// Meilleur temps sur une grille de la Légende (nil = jamais résolue).
    func legendBest(_ legend: LegendPuzzle) -> Int? {
        let code = PuzzleCode.custom(legend.givens)
        return state.history.filter { $0.isWin && $0.code.isSameGrid(as: code) }.map(\.seconds).min()
    }

    func legendInProgress(_ legend: LegendPuzzle) -> Bool {
        state.saved[PuzzleCode.custom(legend.givens).string] != nil
    }

    // MARK: - Démarrer une partie

    func newLevelGame(_ level: Level) async -> GameSession {
        let next: PuzzleBank.Draw
        // Une grille préparée peut avoir été donnée entre-temps (tirage en double, sauvegarde retrouvée) : on en tire une autre.
        if let ready = prepared.removeValue(forKey: level), ready.restarted || !state.givenPuzzles.contains(ready.id) {
            next = ready
        } else {
            next = await draw(level)
        }
        recordGiven(next, level: level)
        prepare(level)
        state.stats[level, default: LevelStats()].started += 1
        let session = makeSession(RatedPuzzle(next.puzzle), mode: .level, saved: nil)
        state.currentLevelGame = next.puzzle.code.gridKey
        save(session)
        return session
    }

    /// Parties en cours, la plus récente d'abord (plusieurs à la fois).
    var inProgress: [SavedGame] {
        state.saved.values.sorted { $0.updatedAt > $1.updatedAt }
    }

    /// Dernière partie en cours, hors grille du jour (qui a sa propre carte).
    var lastInProgress: SavedGame? {
        inProgress.first { $0.code != .daily(today) }
    }

    /// Abandon : la partie quitte « En cours » et rejoint l'historique, avec son état pour une reprise.
    func abandon(_ session: GameSession) {
        let snapshot = session.snapshot
        session.isAbandoned = true
        state.saved[session.puzzle.code.gridKey] = nil
        state.unrankedCodes.insert(session.puzzle.code.gridKey)
        if state.currentLevelGame == session.puzzle.code.gridKey { state.currentLevelGame = nil }
        state.history.insert(HistoryEntry(code: session.puzzle.code, mode: session.mode, level: session.puzzle.level,
                                          seconds: session.elapsed, hints: session.hintsUsed, mistakes: session.mistakes,
                                          hintsEnabled: session.hintsEnabled, completedAt: .now, abandoned: snapshot, rating: session.rating), at: 0)
        persist()
    }

    /// La même grille est déjà en cours : reprendre la partie abandonnée la remplacerait, le joueur doit choisir.
    func gameInProgress(blocking entry: HistoryEntry) -> SavedGame? { state.saved[entry.code.gridKey] }

    /// Reprendre une partie abandonnée : elle redevient une partie en cours. Si la même grille est déjà en cours, rien
    /// ne change (`nil`) sans l'accord du joueur (`replacing`).
    func resumeAbandoned(_ entry: HistoryEntry, replacing: Bool = false) -> GameSession? {
        guard let saved = entry.abandoned, replacing || gameInProgress(blocking: entry) == nil else { return nil }
        state.history.removeAll { $0.id == entry.id }
        // Aussi pour les parties abandonnées avant l'existence de `unrankedCodes`.
        state.unrankedCodes.insert(entry.code.gridKey)
        let session = resume(saved)
        save(session)
        return session
    }

    /// Supprime une partie en cours. Elle reste classable si elle n'avait ni erreur, ni indice, ni chiffre faux posé
    /// (en mode validation, un chiffre faux n'est pas encore compté : rien n'est dit au joueur).
    func deleteSaved(_ saved: SavedGame) {
        let wrong = saved.values.indices.contains { saved.values[$0] != 0 && saved.values[$0] != saved.solution[$0] }
        if saved.mistakes > 0 || saved.hintsUsed > 0 || wrong { state.unrankedCodes.insert(saved.code.gridKey) }
        state.saved[saved.code.gridKey] = nil
        persist()
    }

    /// Rejouer une grille de l'historique (ne compte pas pour les niveaux ni la série).
    func replay(_ entry: HistoryEntry) async -> GameSession {
        if case .daily(let day) = entry.code { return await dailyGame(for: day) }
        let puzzle = await Self.load(entry.code)
        return makeSession(puzzle, mode: .shared(nil), saved: nil)
    }

    func resume(_ saved: SavedGame) -> GameSession {
        let puzzle = Puzzle(code: saved.code, level: saved.level, givens: saved.givens, solution: saved.solution)
        return makeSession(RatedPuzzle(puzzle, rating: saved.rating), mode: saved.mode, saved: saved)
    }

    /// Reprend une partie en cours telle quelle (cases, temps, erreurs, notes, indices). Un défi reçu remplace celui
    /// de la sauvegarde ; sans défi, on garde l'ancien. Un lien ne recommence jamais une partie (ni n'efface ses erreurs).
    private func resume(_ saved: SavedGame, challenge: Challenge?) -> GameSession {
        guard let challenge else { return resume(saved) }
        var s = saved
        if case .shared = s.mode { s.mode = .shared(challenge) } else { s.challenge = challenge }
        let session = resume(s)
        save(session)
        return session
    }

    /// Grille du jour. `challenge` : défi reçu par un lien. Il s'affiche et se compare à la fin (et compte
    /// dans les défis gagnés), sans rien changer à la série, aux statistiques ni aux classements du jour.
    func dailyGame(for day: DayStamp, challenge: Challenge? = nil) async -> GameSession {
        let code = PuzzleCode.daily(day)
        if let saved = state.saved[code.gridKey] { return resume(saved, challenge: challenge) }
        let puzzle = await Self.load(code)
        return makeSession(puzzle, mode: .daily, saved: nil, challenge: challenge)
    }

    /// Grille reçue (lien, code) : elle rejoint « Mes grilles », sauf si c'est une de mes créations.
    private func recordReceived(_ code: PuzzleCode) {
        guard !state.created.contains(code.gridKey) else { return }
        Self.remember(code, in: &state.receivedGrids)
        persist()
    }

    /// `ready` : la grille de ce code, si elle vient d'être vérifiée (`check`).
    func sharedGame(code: PuzzleCode, challenge: Challenge?, record: Bool = true, ready: RatedPuzzle? = nil) async -> GameSession {
        if case .daily(let day) = code, day <= today {
            if record { recordReceived(code) }
            // Un code du jour partagé ouvre la grille du jour correspondante (qui compte pour la série si c'est aujourd'hui),
            // avec le défi reçu.
            return await dailyGame(for: day, challenge: challenge)
        }
        if let saved = state.saved[code.gridKey] {
            if record { recordReceived(saved.code) }
            return resume(saved, challenge: challenge)
        }
        let puzzle = if let ready { ready } else { await Self.load(code) }
        // Le code de la grille chargée, pas celui reçu : une note `B` non confirmée n'entre nulle part.
        if record { recordReceived(puzzle.puzzle.code) }
        // Une grille partagée compte dans les statistiques de son niveau, comme une partie normale, mais seulement
        // au premier chiffre posé (`countStart`) : ouvrir un lien sans jouer ne compte pas.
        return makeSession(puzzle, mode: .shared(challenge), saved: nil, countsStartLater: true)
    }

    /// Partie ouverte par un lien : elle devient « commencée » dans les statistiques de son niveau au premier chiffre posé.
    private func countStart(_ session: GameSession) {
        guard session.startPending, session.values != session.puzzle.givens.cells || session.mistakes > 0 else { return }
        session.startPending = false
        state.stats[session.puzzle.level, default: LevelStats()].started += 1
    }

    /// Recommencer une grille ratée : même grille, nouvelle partie. La grille du jour reste la grille du jour.
    func retry(_ session: GameSession) async -> GameSession {
        if case .daily(let day) = session.puzzle.code, session.mode == .daily { return await dailyGame(for: day) }
        return await sharedGame(code: session.puzzle.code, challenge: nil, record: false)
    }

    /// Grille ratée : elle quitte les parties en cours et rejoint l'historique, marquée comme telle.
    /// Elle ne compte ni comme victoire, ni pour la série, ni pour les classements.
    /// Continuer une grille ratée : elle reste ratée dans l'historique, la suite ne compte pas.
    func continueAfterFailure(_ session: GameSession) {
        session.continueAfterFailure()
        save(session)
    }

    func fail(_ session: GameSession) {
        countStart(session)
        let code = session.puzzle.code
        state.saved[code.gridKey] = nil
        state.unrankedCodes.insert(code.gridKey)
        if state.currentLevelGame == code.gridKey { state.currentLevelGame = nil }
        state.history.insert(HistoryEntry(code: code, mode: session.mode, level: session.puzzle.level, seconds: session.elapsed,
                                          hints: session.hintsUsed, mistakes: session.mistakes,
                                          hintsEnabled: session.hintsEnabled, completedAt: .now,
                                          playback: session.playback, failed: true,
                                          practice: session.practice ? true : nil, rating: session.rating), at: 0)
        if state.history.count > 300 { state.history.removeLast(state.history.count - 300) }
        persist()
    }

    /// Calcule le score en arrière-plan (juger chaque coup demande de rejouer la logique de la partie),
    /// puis l'inscrit dans l'historique : l'écran de fin l'affiche dès qu'il arrive.
    /// Fin d'un entraînement : seulement l'historique (avec son score, pour information). Ni statistiques, ni déblocage,
    /// ni série, ni succès, ni total, ni classements.
    private func completePractice(_ session: GameSession) -> CompletionSummary {
        var summary = CompletionSummary(seconds: session.elapsed, mistakes: session.mistakes, hints: session.hintsUsed,
                                        hintsEnabled: session.hintsEnabled, level: session.puzzle.level, rating: session.rating,
                                        code: session.puzzle.code, mode: session.mode)
        summary.practice = true
        summary.challenge = session.challenge
        let entry = HistoryEntry(code: session.puzzle.code, mode: session.mode, level: session.puzzle.level, seconds: session.elapsed,
                                 hints: session.hintsUsed, mistakes: session.mistakes, hintsEnabled: session.hintsEnabled,
                                 completedAt: .now, playback: session.playback, practice: true, rating: session.rating)
        summary.entryID = entry.id
        state.history.insert(entry, at: 0)
        if state.history.count > 300 { state.history.removeLast(state.history.count - 300) }
        scoreWin(entry)
        persist()
        return summary
    }

    private func computeScore(for entry: HistoryEntry, priority: TaskPriority = .userInitiated) async -> GameScore? {
        guard let playback = entry.playback else { return nil }
        let (code, level, mistakes) = (entry.code, entry.level, entry.mistakes)
        let (givens, solution) = (playback.givens, playback.solution)
        let moves = playback.decoded.map(\.scored)
        return await Task.detached(priority: priority) {
            let level = Scoring.searchLevel(code: code, level: level, givens: givens)
            return Scoring.score(givens: givens, solution: solution, level: level, moves: moves, mistakes: mistakes)
        }.value
    }

    /// Score d'une partie qui vient d'être gagnée. Si l'app est fermée avant la fin du calcul, `rescoreHistory` le
    /// reprend au lancement suivant (`HistoryEntry.needsCredit`).
    private func scoreWin(_ entry: HistoryEntry) {
        Task { @MainActor in
            guard let score = await computeScore(for: entry) else { return }
            credit(score, to: entry.id)
        }
    }

    /// Inscrit le score dans l'historique (l'écran de fin l'affiche dès qu'il arrive), l'ajoute au total et l'envoie aux
    /// classements. Refaire l'opération ne compte rien en double : on garde le meilleur score par grille et par classement.
    private func credit(_ score: GameScore, to entryID: UUID) {
        guard let i = state.history.firstIndex(where: { $0.id == entryID }) else { return }
        // L'entrée actuelle, pas celle du début du calcul : `merge` a pu en faire un entraînement entre-temps.
        let entry = state.history[i]
        state.history[i].score = score
        state.history[i].scorePending = nil
        defer { persist() }
        guard !entry.isPractice else { return }
        let code = entry.code.gridKey
        if score.total > state.scoredCodes[code] ?? 0 { state.scoredCodes[code] = score.total }
        var boards: [String] = []
        for board in entry.boards ?? [] {
            if board == LeaderboardID.daily {
                guard case .daily(let day) = entry.code else { continue }
                state.dailyResults[day.dayNumber]?.score = score.total
                // Score repris un autre jour : le classement affiché n'est plus celui de cette grille.
                guard day == today else { continue }
            } else {
                state.bestScores[board] = max(score.total, state.bestScores[board] ?? 0)
            }
            boards.append(board)
        }
        gameCenter.submit(score: score.total, hintsEnabled: entry.hintsEnabled, leaderboards: boards)
        gameCenter.submit(score: state.scoreTotal, hintsEnabled: true, leaderboards: [LeaderboardID.total])
    }

    /// Au lancement, en arrière-plan : crédite les victoires dont le score n'a pas eu le temps d'être calculé, et
    /// recalcule les scores faits avec une ancienne version du calcul (pour l'affichage seulement : les classements au
    /// score partent de zéro).
    /// Les erreurs sont aussi recomptées avec la règle de la version 4 (une par case), voir `recountedMistakes`.
    private func rescoreHistory() {
        let stale = state.history.filter { !$0.isAbandoned && !$0.isFailed && $0.playback != nil && $0.score?.isCurrent != true }
        guard !stale.isEmpty else { return }
        rescoring = Task { @MainActor in
            for var entry in stale {
                if let playback = entry.playback {
                    entry.mistakes = Self.recountedMistakes(recorded: entry.mistakes, playback: playback)
                }
                guard let score = await computeScore(for: entry, priority: .utility),
                      let i = state.history.firstIndex(where: { $0.id == entry.id }) else { continue }
                state.history[i].mistakes = entry.mistakes
                if state.history[i].needsCredit { credit(score, to: entry.id) } else { state.history[i].score = score }
            }
            persist()
        }
    }

    /// Recalcul de l'historique lancé au démarrage (attendu par les tests).
    @ObservationIgnored private(set) var rescoring: Task<Void, Never>?

    /// Erreurs d'une partie recomptées d'après son journal, une par case (`Scoring.countedMistakes`). `min` : le
    /// journal ne dit pas si la partie était en mode validation, où les chiffres faux corrigés avant `validate()` ne
    /// comptent pas ; la nouvelle règle ne compte jamais plus que l'ancienne.
    static func recountedMistakes(recorded: Int, playback: Playback) -> Int {
        min(recorded, Scoring.countedMistakes(solution: playback.solution, moves: playback.decoded.map(\.scored)))
    }

    func score(of entryID: UUID?) -> GameScore? { state.history.first { $0.id == entryID }?.score }

    func savedDaily(_ day: DayStamp) -> SavedGame? { state.saved[PuzzleCode.daily(day).string] }
    func dailyResult(_ day: DayStamp) -> DailyResult? { state.dailyResults[day.dayNumber] }

    private func makeSession(_ rated: RatedPuzzle, mode: GameMode, saved: SavedGame?, challenge: Challenge? = nil,
                             countsStartLater: Bool = false) -> GameSession {
        let puzzle = rated.puzzle
        // Mode validation : toujours à partir de Diabolique, ou partout avec le réglage « Mode difficile ».
        let strict = puzzle.level.mistakeLimit == nil || SettingKey.bool(SettingKey.hardMode)
        // Une grille déjà jouée (réussie, ratée ou abandonnée) ne compte plus : entraînement.
        let practice = state.history.contains { $0.code.isSameGrid(as: puzzle.code) }
        // Un entraînement ne compte nulle part, pas même comme partie commencée.
        let session = GameSession(puzzle: puzzle, mode: mode, hintsEnabled: SettingKey.bool(SettingKey.hintsEnabled),
                                  strict: strict, practice: practice, saved: saved, challenge: challenge,
                                  startPending: countsStartLater && !practice, rating: rated.rating)
        #if DEBUG
        let keep = UserDefaults.standard.integer(forKey: "debugPrefillAllBut")
        if saved == nil, keep > 0 { session.debugPrefill(keepEmpty: keep) }
        if saved == nil, UserDefaults.standard.bool(forKey: "debugFillWithError") { session.debugFillWithError() }
        let start = UserDefaults.standard.integer(forKey: "debugElapsed")
        if saved == nil, start > 0 { session.debugSetElapsed(start) }
        if saved == nil, UserDefaults.standard.bool(forKey: "debugFillNotes") { session.debugFillNotes() }
        #endif
        session.onChange = { [weak self, weak session] in
            guard let self, let session, !session.isComplete, !session.isAbandoned else { return }
            self.save(session)
        }
        return session
    }

    func save(_ session: GameSession) {
        guard !session.isOver, !session.isAbandoned else { return }
        countStart(session)
        if session.mistakes > 0 || session.hintsUsed > 0 { state.unrankedCodes.insert(session.puzzle.code.gridKey) }
        state.saved[session.puzzle.code.gridKey] = session.snapshot
        persist()
    }

    // MARK: - Fin de partie

    func complete(_ session: GameSession) -> CompletionSummary {
        let code = session.puzzle.code
        state.saved[code.gridKey] = nil
        if state.currentLevelGame == code.gridKey { state.currentLevelGame = nil }
        if session.practice { return completePractice(session) }
        countStart(session)

        return recordWin(HistoryEntry(code: code, mode: session.mode, level: session.puzzle.level, seconds: session.elapsed,
                                      hints: session.hintsUsed, mistakes: session.mistakes,
                                      hintsEnabled: session.hintsEnabled, completedAt: .now, playback: session.playback, rating: session.rating),
                         challenge: session.challenge)
    }

    /// Compte une grille réussie : statistiques, déblocage, série, succès, classements et historique.
    private func recordWin(_ win: HistoryEntry, challenge: Challenge?) -> CompletionSummary {
        var entry = win
        let (code, level) = (entry.code, entry.level)
        var summary = CompletionSummary(seconds: entry.seconds, mistakes: entry.mistakes, hints: entry.hints,
                                        hintsEnabled: entry.hintsEnabled, level: level, rating: entry.rating, code: code, mode: entry.mode)
        summary.challenge = challenge
        var newAchievements: [String] = []
        // Classements : seules les grilles parfaites comptent. Sans indice, sans erreur, et du premier coup
        // (la grille n'a jamais été terminée, ratée ni abandonnée, ni entamée avec une erreur ou un indice puis supprimée).
        // Un temps impossible (grille remplie en quelques secondes) n'est jamais classé.
        let ranked = summary.isPerfect && !state.history.contains { $0.code.isSameGrid(as: code) } && !state.unrankedCodes.contains(code.gridKey)
            && entry.seconds >= level.minimumPlausibleSeconds
        /// Classements où ira le score, une fois calculé (`scoreWin`).
        var boards: [String] = []

        switch entry.mode {
        case .level:
            var s = state.stats[level, default: LevelStats()]
            summary.previousBest = s.bestSeconds
            s.won += 1
            s.totalSeconds += entry.seconds
            if summary.isPerfect { s.perfect += 1 }
            if s.bestSeconds.map({ entry.seconds < $0 }) ?? true {
                summary.isNewRecord = s.bestSeconds != nil
                s.bestSeconds = entry.seconds
            }
            if ranked { s.bestRankedSeconds = min(entry.seconds, s.bestRankedSeconds ?? .max) }
            state.stats[level] = s
            let pending = Level.allCases.dropFirst().filter { !state.progress.isUnlocked($0) }
            state.progress.recordWin(level)
            let reached = pending.filter { state.progress.isUnlocked($0) }
            summary.levelMilestone = reached.last
            newAchievements += reached.map { AchievementID.unlocked($0) }
            // Au score, la Légende a aussi son classement : le score tient compte de la difficulté de chaque chiffre.
            if ranked { boards += [LeaderboardID.level(level), LeaderboardID.best] }

        case .daily:
            if case .daily(let day) = code {
                let onTime = day == DayStamp(date: entry.completedAt)
                // Un résultat classé reste : rejouer la grille du jour ne le remplace pas.
                let previous = state.dailyResults[day.dayNumber]
                if previous == nil || (onTime && previous?.ranked != true) {
                    state.dailyResults[day.dayNumber] = DailyResult(seconds: entry.seconds, hints: entry.hints,
                                                                    mistakes: entry.mistakes, onTime: onTime, ranked: ranked && onTime)
                }
                if onTime {
                    summary.countsForDaily = true
                    summary.milestone = state.streak.recordCompletion(day: day)
                    summary.streak = state.streak.current
                    if ranked { boards += [LeaderboardID.daily, LeaderboardID.best] }
                    gameCenter.submitStreak(state.streak.longest)
                    for m in AchievementID.streaks where state.streak.current >= m {
                        newAchievements.append(AchievementID.streak(m))
                    }
                }
            }

        case .shared:
            // Une grille partagée réussie compte dans les statistiques de son niveau (pas dans les records ni le déblocage).
            var s = state.stats[level, default: LevelStats()]
            s.won += 1
            s.totalSeconds += entry.seconds
            if summary.isPerfect { s.perfect += 1 }
            state.stats[level] = s
        }

        // Défi battu, quelle que soit la grille (partagée, du jour ou de niveau) : comme l'annonce l'écran de fin.
        if let challenge, entry.seconds < challenge.seconds {
            state.challengesWon += 1
            newAchievements.append(AchievementID.firstChallengeWon)
        }

        entry.boards = boards.isEmpty ? nil : boards
        entry.score = nil
        entry.scorePending = true
        summary.entryID = entry.id
        state.history.insert(entry, at: 0)
        scoreWin(entry)
        if state.history.count > 300 { state.history.removeLast(state.history.count - 300) }

        if summary.isPerfect { newAchievements.append(AchievementID.perfect) }
        if level == .diabolique { newAchievements.append(AchievementID.firstDiabolique) }
        if level == .legende { newAchievements.append(AchievementID.firstLegend) }
        let fresh = newAchievements.filter { !state.achievements.contains($0) }
        state.achievements.formUnion(fresh)
        gameCenter.report(achievements: fresh)
        syncProgressAchievements()

        persist()
        prepare(level)
        return summary
    }
}

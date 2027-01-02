import StoreKit
import SudokuKit
import XCTest
@testable import Sudokuno

/// Défauts trouvés à la relecture de la 1.1.0 : un test au moins par correction.
@MainActor
final class ReviewFixTests: XCTestCase {
    private var dir: URL!

    override func setUp() async throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("ReviewFixTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        UserDefaults.standard.removeObject(forKey: SettingKey.hardMode)
        UserDefaults.standard.removeObject(forKey: SettingKey.showMistakes)
    }

    override func tearDown() async throws {
        UserDefaults.standard.removeObject(forKey: SettingKey.hardMode)
        for f in (try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? [] { chmod(f, 0o644) }
        try? FileManager.default.removeItem(at: dir)
    }

    // MARK: - Outils

    private var main: URL { dir.appendingPathComponent(AppModel.stateFile) }
    private var backup: URL { dir.appendingPathComponent(AppModel.backupFile) }

    private func chmod(_ name: String, _ mode: Int) {
        try? FileManager.default.setAttributes([.posixPermissions: mode], ofItemAtPath: dir.appendingPathComponent(name).path)
    }

    private func wrong(_ s: GameSession, _ i: Int) -> UInt8 { s.puzzle.solution[i] % 9 + 1 }
    private func empties(_ s: GameSession) -> [Int] { (0..<81).filter { s.puzzle.givens[$0] == 0 } }

    private func put(_ s: GameSession, _ i: Int, _ d: UInt8) { s.selected = i; s.input(d) }

    private func solve(_ s: GameSession, seconds: Int = 700) {
        for _ in 0..<seconds { s.tick() }
        for i in 0..<81 where s.values[i] != s.puzzle.solution[i] { put(s, i, s.puzzle.solution[i]) }
        if s.canValidate { s.validate() }
        XCTAssertTrue(s.isComplete)
    }

    private func finish(_ m: AppModel, _ s: GameSession) -> HistoryEntry {
        solve(s)
        _ = m.complete(s)
        return m.state.history[0]
    }

    // MARK: - 1. Date d'avant 1970

    func testDailyBefore1970IsRefusedEverywhere() async throws {
        XCTAssertNil(PuzzleCode(string: "SKN1-J-19600101"))
        XCTAssertNil(ShareContent.parse(url: URL(string: "sudokuno://p/SKN1-J-19600101")!))
        let m = AppModel(directory: dir)
        let old = PuzzleCode.daily(DayStamp(year: 1960, month: 1, day: 1)!)
        XCTAssertEqual(m.problem(opening: ShareContent.Link(code: old, challenge: nil)), .invalid)
        XCTAssertNil(m.problem(opening: ShareContent.Link(code: .daily(DayStamp(year: 1970, month: 1, day: 1)!), challenge: nil)))
    }

    // MARK: - 2. Sauvegarde illisible

    /// Une vraie sauvegarde (principal et secours), avec une partie en cours et une grille gagnée.
    private func makeSave() async throws -> (inProgress: PuzzleCode, won: PuzzleCode) {
        let m = AppModel(directory: dir)
        let won = await m.dailyGame(for: m.today.adding(days: -2))
        _ = finish(m, won)
        let s = await m.dailyGame(for: m.today)
        for i in empties(s).prefix(5) { put(s, i, s.puzzle.solution[i]) }
        m.save(s)
        m.persist()
        try await Task.sleep(for: .seconds(1)) // score de la victoire
        return (s.puzzle.code, won.puzzle.code)
    }

    func testUnreadableFilesAreNeverWritten() async throws {
        _ = try await makeSave()
        let before = (try Data(contentsOf: main), try Data(contentsOf: backup))
        for blocked in [[AppModel.stateFile], [AppModel.stateFile, AppModel.backupFile]] {
            blocked.forEach { chmod($0, 0) }
            let names = try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted()
            let m = AppModel(directory: dir)
            XCTAssertEqual(m.storageNotice, .unavailable, "le joueur est prévenu")
            let s = await m.dailyGame(for: m.today.adding(days: -1))
            put(s, empties(s)[0], s.puzzle.solution[empties(s)[0]])
            m.save(s); m.persist(); m.persist()
            _ = m.retryStorage() // toujours illisible
            XCTAssertTrue(m.storageBlocked)
            XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted(), names, "aucun fichier créé ni déplacé")
            blocked.forEach { chmod($0, 0o644) }
            XCTAssertEqual(try Data(contentsOf: main), before.0)
            XCTAssertEqual(try Data(contentsOf: backup), before.1)
        }
    }

    /// Principal abîmé mais secours seulement illisible pour l'instant : rien n'est déplacé avant de savoir.
    func testDamagedMainWithUnavailableBackupIsLeftAlone() async throws {
        _ = try await makeSave()
        try Data("{".utf8).write(to: main)
        chmod(AppModel.backupFile, 0)
        let m = AppModel(directory: dir)
        m.persist()
        XCTAssertEqual(m.storageNotice, .unavailable)
        XCTAssertEqual(try Data(contentsOf: main), Data("{".utf8))
        chmod(AppModel.backupFile, 0o644)
        _ = m.retryStorage()
        XCTAssertEqual(m.storageNotice, .restoredFromBackup)
        XCTAssertFalse(m.state.saved.isEmpty)
    }

    func testRetryRestoresTheSaveAndKeepsWhatWasPlayed() async throws {
        let codes = try await makeSave()
        chmod(AppModel.stateFile, 0)
        let m = AppModel(directory: dir)
        XCTAssertTrue(m.state.history.isEmpty)
        // Entre-temps : une grille gagnée, une grille commencée, et la grille déjà en cours dans la sauvegarde.
        let won = finish(m, await m.dailyGame(for: m.today.adding(days: -3)))
        let started = await m.dailyGame(for: m.today.adding(days: -4))
        put(started, empties(started)[0], started.puzzle.solution[empties(started)[0]])
        m.save(started)
        let open = await m.dailyGame(for: m.today)
        put(open, empties(open)[0], open.puzzle.solution[empties(open)[0]])

        chmod(AppModel.stateFile, 0o644)
        let shown = try XCTUnwrap(m.retryStorage(open: open))
        XCTAssertFalse(m.storageBlocked)
        XCTAssertNil(m.storageNotice)
        XCTAssertFalse(shown === open)
        XCTAssertEqual(shown.values.filter { $0 != 0 }.count, 81 - empties(shown).count + 5, "la partie de la sauvegarde est à l'écran")

        try await Task.sleep(for: .seconds(1))
        let r = AppModel(directory: dir)
        await r.rescoring?.value
        XCTAssertTrue(r.state.history.contains { $0.code == codes.won })
        XCTAssertEqual(r.state.history.filter { $0.id == won.id }.count, 1)
        XCTAssertNotNil(r.state.scoredCodes[won.code.string])
        XCTAssertNotNil(r.state.scoredCodes[codes.won.string])
        XCTAssertNotNil(r.state.saved[started.puzzle.code.string])
        XCTAssertEqual(r.state.saved[codes.inProgress.string]?.values, shown.values)
        XCTAssertEqual(r.state.history.filter { $0.isAbandoned && $0.code == codes.inProgress }.count, 1, "l'autre partie est dans l'historique")
    }

    func testMissingFileIsAFirstLaunch() {
        let m = AppModel(directory: dir)
        XCTAssertNil(m.storageNotice)
        XCTAssertFalse(m.storageBlocked)
        m.persist()
        XCTAssertTrue(FileManager.default.fileExists(atPath: main.path))
    }

    // MARK: - 3. Classement

    func testDeletedGameWithMistakeOrHintIsNotRanked() async throws {
        for useHint in [false, true] {
            let m = AppModel(directory: dir.appendingPathComponent(useHint ? "hint" : "mistake"))
            let s = await m.dailyGame(for: m.today)
            if useHint { s.advanceHint() } else { put(s, empties(s)[0], wrong(s, empties(s)[0])) }
            XCTAssertEqual(s.hintsUsed + s.mistakes, 1)
            m.save(s)
            m.deleteSaved(try XCTUnwrap(m.savedDaily(m.today)))
            let again = await m.dailyGame(for: m.today)
            XCTAssertNil(finish(m, again).boards)
            XCTAssertEqual(m.dailyResult(m.today)?.ranked, false)
        }
    }

    func testDeletedCleanGameStaysRanked() async throws {
        let m = AppModel(directory: dir)
        let s = await m.dailyGame(for: m.today)
        put(s, empties(s)[0], s.puzzle.solution[empties(s)[0]])
        m.save(s)
        m.deleteSaved(try XCTUnwrap(m.savedDaily(m.today)))
        XCTAssertTrue(m.state.unrankedCodes.isEmpty)
        let again = await m.dailyGame(for: m.today)
        XCTAssertNotNil(finish(m, again).boards)
    }

    func testAbandonedThenResumedIsNotRanked() async throws {
        let m = AppModel(directory: dir)
        let s = await m.dailyGame(for: m.today)
        put(s, empties(s)[0], s.puzzle.solution[empties(s)[0]])
        m.abandon(s)
        let r = try XCTUnwrap(m.resumeAbandoned(m.state.history[0]))
        XCTAssertNil(finish(m, r).boards)
    }

    /// Mode validation : un chiffre faux dans la partie supprimée retire du classement, sans que rien ne le montre.
    func testStrictDeletedGameWithWrongDigitIsSilentlyUnranked() async throws {
        UserDefaults.standard.set(true, forKey: SettingKey.hardMode)
        let m = AppModel(directory: dir)
        let s = await m.dailyGame(for: m.today)
        XCTAssertTrue(s.strict)
        put(s, empties(s)[0], wrong(s, empties(s)[0]))
        XCTAssertEqual(s.mistakes, 0)
        m.save(s)
        XCTAssertTrue(m.state.unrankedCodes.isEmpty)
        m.deleteSaved(try XCTUnwrap(m.savedDaily(m.today)))
        let again = await m.dailyGame(for: m.today)
        XCTAssertFalse(again.practice, "un entraînement annoncé dirait qu'il y avait une erreur")
        XCTAssertEqual(again.mistakes, 0)
        XCTAssertNil(m.storageNotice)
        XCTAssertNil(finish(m, again).boards)
    }

    func testSaveFrom1016HasNoUnrankedCodesAndLosesNothing() throws {
        let fixture = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "state-1.0.16", withExtension: "json"))
        let data = try Data(contentsOf: fixture)
        XCTAssertFalse(String(decoding: data, as: UTF8.self).contains("unrankedCodes"))
        let state = try JSONDecoder().decode(PersistedState.self, from: data)
        XCTAssertTrue(state.unrankedCodes.isEmpty)
        XCTAssertNotNil(state.saved["SKN1-D-4S76-T5ED-727N-HX"])
        var changed = state
        changed.unrankedCodes = ["SKN1-J-20261201"]
        let again = try JSONDecoder().decode(PersistedState.self, from: JSONEncoder().encode(changed))
        XCTAssertEqual(again.unrankedCodes, ["SKN1-J-20261201"])
        XCTAssertEqual(again.saved.count, state.saved.count)
    }

    // MARK: - 4. Score coupé par la fermeture de l'app

    func testInterruptedScoreIsCreditedOnceAfterTwoRelaunches() async throws {
        let m = AppModel(directory: dir)
        let entry = finish(m, await m.dailyGame(for: m.today))
        let data = try Data(contentsOf: main) // écrit par `complete`, avant le calcul du score
        try await Task.sleep(for: .seconds(1))
        try data.write(to: main)

        let first = AppModel(directory: dir)
        XCTAssertNil(first.state.history[0].score)
        await first.rescoring?.value
        let score = try XCTUnwrap(first.state.history[0].score).total
        XCTAssertEqual(first.state.scoreTotal, score)
        XCTAssertEqual(first.dailyResult(first.today)?.score, score)
        for board in try XCTUnwrap(entry.boards) where board != LeaderboardID.daily {
            XCTAssertEqual(first.state.bestScores[board], score)
        }
        let second = AppModel(directory: dir)
        await second.rescoring?.value
        XCTAssertEqual(second.state.scoreTotal, score)
        XCTAssertEqual(second.state.scoredCodes, first.state.scoredCodes)
        XCTAssertEqual(second.state.bestScores, first.state.bestScores)
        XCTAssertEqual(second.state.history.count, 1)
        XCTAssertFalse(second.state.history[0].needsCredit)
    }

    /// Sans `boards` ni `scorePending` : partie d'avant le score. Entraînement et ancien score : affichage seulement aussi.
    func testOldWinsAreScoredForDisplayOnly() async throws {
        let m = AppModel(directory: dir)
        var entry = finish(m, await m.dailyGame(for: m.today))
        try await Task.sleep(for: .seconds(1))
        let score = try XCTUnwrap(m.state.history[0].score)
        entry.score = nil
        entry.scorePending = nil

        func total(_ change: (inout HistoryEntry) -> Void) async throws -> Int {
            var e = entry
            change(&e)
            var state = PersistedState()
            state.history = [e]
            try JSONEncoder().encode(state).write(to: main)
            let r = AppModel(directory: dir)
            await r.rescoring?.value
            XCTAssertEqual(r.state.history[0].score?.isCurrent, true)
            XCTAssertEqual(r.state.scoredCodes.isEmpty, r.state.bestScores.isEmpty)
            return r.state.scoreTotal
        }
        let beforeScore = try await total { $0.boards = nil }
        XCTAssertEqual(beforeScore, 0)
        let cut1016 = try await total { _ in }
        XCTAssertEqual(cut1016, score.total, "classée par la 1.0.16, calcul coupé")
        let practice = try await total { $0.practice = true }
        XCTAssertEqual(practice, 0)
        // Ancien score : même entrée, version du calcul abaissée dans le JSON.
        var old = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(score)) as? [String: Any])
        XCTAssertNotNil(old["version"])
        old["version"] = 1
        let stale = try JSONDecoder().decode(GameScore.self, from: JSONSerialization.data(withJSONObject: old))
        XCTAssertFalse(stale.isCurrent)
        let previous = try await total { $0.score = stale }
        XCTAssertEqual(previous, 0)
    }

    // MARK: - 5. Reprise d'une partie abandonnée

    func testResumeAbandonedNeedsConsentToReplace() async throws {
        let m = AppModel(directory: dir)
        let s = await m.dailyGame(for: m.today)
        let e = empties(s)
        put(s, e[0], s.puzzle.solution[e[0]])
        m.abandon(s)
        let entry = m.state.history[0]
        let second = await m.dailyGame(for: m.today)
        for i in e.prefix(10) { put(second, i, second.puzzle.solution[i]) }
        m.save(second)

        XCTAssertNil(m.resumeAbandoned(entry))
        XCTAssertEqual(m.gameInProgress(blocking: entry)?.values, second.values)
        XCTAssertEqual(m.state.history.count, 1, "la partie abandonnée reste dans l'historique")
        let replaced = try XCTUnwrap(m.resumeAbandoned(entry, replacing: true))
        XCTAssertEqual(replaced.values, s.values)
        XCTAssertTrue(m.state.history.isEmpty)
    }

    // MARK: - 6. Mineurs

    func testLegendPracticeIsNotCountedAsStarted() async throws {
        let m = AppModel(directory: dir)
        let s = await m.newLegendGame(Legends.all[0])
        m.abandon(s)
        let again = await m.newLegendGame(Legends.all[0])
        XCTAssertTrue(again.practice)
        XCTAssertEqual(m.state.stats[.legende]?.started, 1)
    }

    func testChallengeOnTheDailyPuzzleIsCredited() async throws {
        for (seconds, won) in [(900, 1), (100, 0)] {
            let m = AppModel(directory: dir.appendingPathComponent("\(seconds)"))
            let s = await m.sharedGame(code: .daily(m.today), challenge: Challenge(seconds: seconds, hints: 0))
            solve(s)
            let summary = m.complete(s)
            XCTAssertNotNil(summary.challenge)
            XCTAssertEqual(m.state.challengesWon, won)
            XCTAssertEqual(m.state.achievements.contains(AchievementID.firstChallengeWon), won == 1)
        }
    }

    func testTipJarRetriesAfterAFailure() async {
        var calls = 0
        let jar = TipJar(fetch: {
            calls += 1
            if calls == 1 { throw URLError(.notConnectedToInternet) }
            return []
        })
        await jar.load()
        XCTAssertFalse(jar.loaded)
        XCTAssertTrue(jar.failed)
        await jar.load()
        XCTAssertEqual(calls, 2)
        XCTAssertTrue(jar.loaded)
        XCTAssertFalse(jar.failed)
    }

    func testFreeHintOnlyWhenHintsAreUsedAndAMistakeIsShown() async throws {
        let m = AppModel(directory: dir)
        let s = await m.dailyGame(for: m.today)
        while s.hintsRemaining > 0 || s.activeHint != nil { s.advanceHint() }
        XCTAssertFalse(s.freeHintAvailable)
        s.advanceHint()
        XCTAssertNil(s.activeHint, "plus d'indice et aucune erreur : rien")

        let i = empties(s).first { s.values[$0] == 0 }!
        put(s, i, wrong(s, i))
        XCTAssertTrue(s.freeHintAvailable)
        s.advanceHint()
        XCTAssertEqual(s.activeHint?.kind, .mistake)
        while s.activeHint != nil { s.advanceHint() }
        XCTAssertEqual(s.values[i], 0)
        XCTAssertEqual(s.hintsUsed, GameSession.maxHints)
        XCTAssertFalse(s.freeHintAvailable)

        // Erreurs non affichées : l'indice révélerait quelque chose, il n'est pas proposé.
        UserDefaults.standard.set(false, forKey: SettingKey.showMistakes)
        put(s, i, wrong(s, i))
        XCTAssertFalse(s.freeHintAvailable)
        s.advanceHint()
        XCTAssertNil(s.activeHint)
    }
}

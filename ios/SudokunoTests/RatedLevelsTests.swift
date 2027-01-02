import SudokuKit
import XCTest
@testable import Sudokuno

/// Niveaux notés : tirage dans la banque, codes `B` reçus, même grille en `C` et en `B`, note affichée, anciennes parties.
@MainActor
final class RatedLevelsTests: XCTestCase {
    private var dir: URL!

    override func setUp() async throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("RatedLevelsTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        UserDefaults.standard.removeObject(forKey: SettingKey.hardMode)
        L10n.apply(.fr)
    }

    override func tearDown() async throws {
        UserDefaults.standard.removeObject(forKey: SettingKey.hardMode)
        L10n.applyStored()
        try? FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: main.path)
        try? FileManager.default.removeItem(at: dir)
    }

    // MARK: - Outils

    private var main: URL { dir.appendingPathComponent(AppModel.stateFile) }
    private func model(_ name: String = "a") -> AppModel { AppModel(directory: dir.appendingPathComponent(name)) }

    private func bank(_ level: Level, seed: UInt64 = 7) -> Puzzle { PuzzleBank.shared.draw(level, given: [], seed: seed)!.puzzle }
    private func tenths(_ code: PuzzleCode) -> Int { if case .bank(_, let t) = code { t } else { 0 } }

    /// Une partie de niveau sur cette grille, comme si la banque venait de la donner.
    private func levelGame(_ p: Puzzle, in m: AppModel) -> GameSession {
        let fresh = GameSession(puzzle: p, mode: .level, hintsEnabled: true, strict: p.level.mistakeLimit == nil, rating: p.rating)
        return m.resume(fresh.snapshot)
    }

    private func solve(_ s: GameSession, seconds: Int = 700) {
        for _ in 0..<seconds { s.tick() }
        for i in 0..<81 where s.values[i] != s.puzzle.solution[i] { s.select(i); s.input(s.puzzle.solution[i]) }
        if s.canValidate { s.validate() }
        XCTAssertTrue(s.isComplete)
    }

    private func finish(_ m: AppModel, _ s: GameSession) -> HistoryEntry {
        solve(s)
        _ = m.complete(s)
        return m.state.history[0]
    }

    private func ids(_ m: AppModel, _ level: Level) -> Set<Int> { m.state.givenPuzzles.filter { PuzzleBank.level(of: $0) == level } }

    // MARK: - 1. Tirage

    func testNewGamesComeFromTheBankWithoutRepeats() async {
        let m = model()
        for level in Level.generated {
            let s = await m.newLevelGame(level)
            guard case .bank(_, let t) = s.puzzle.code else { return XCTFail("code B attendu") }
            XCTAssertEqual(s.puzzle.level, level)
            XCTAssertEqual(t / 10 - 1, level.rawValue)
            XCTAssertEqual(s.rating, t)
            XCTAssertEqual(s.mode, .level)
            XCTAssertEqual(ids(m, level).count, 1)
            XCTAssertEqual(m.state.stats[level]?.started, 1)
        }
        for n in 2...40 {
            _ = await m.newLevelGame(.facile)
            XCTAssertEqual(ids(m, .facile).count, n, "une grille déjà donnée est revenue")
        }
        XCTAssertEqual(AppModel(directory: dir.appendingPathComponent("a")).state.givenPuzzles, m.state.givenPuzzles, "gardé au relancement")
    }

    /// Une grille préparée d'avance n'est pas « donnée » tant que la partie n'a pas commencé.
    func testPreparedPuzzleIsNotGiven() async throws {
        let m = model()
        m.prepare(.moyen)
        try await Task.sleep(for: .seconds(1))
        XCTAssertTrue(m.state.givenPuzzles.isEmpty)
        _ = await m.newLevelGame(.moyen)
        XCTAssertEqual(ids(m, .moyen).count, 1)
    }

    /// Une grille préparée est donnée entre-temps par un autre tirage (il n'en restait qu'une) : elle n'est pas rejouée.
    func testPreparedPuzzleGivenMeanwhileIsNotUsed() async throws {
        let all = try allIDs(.facile)
        try write { $0.givenPuzzles = all.subtracting([all.randomElement()!]) }
        let m = AppModel(directory: dir)
        m.prepare(.facile)
        _ = await m.newLevelGame(.facile) // la préparation n'est pas finie : les deux tirages rendent la même grille
        XCTAssertEqual(ids(m, .facile), all)
        try await Task.sleep(for: .seconds(1))
        _ = await m.newLevelGame(.facile)
        XCTAssertEqual(ids(m, .facile).count, 1, "niveau épuisé : on recommence")
    }

    /// Niveau épuisé : on recommence, sans toucher aux autres niveaux.
    func testExhaustedLevelRestarts() async throws {
        let all = try allIDs(.expert)
        let other = PuzzleBank.shared.draw(.moyen, given: [], seed: 1)!.id
        try write { $0.givenPuzzles = all.union([other]) }
        let m = AppModel(directory: dir)
        let s = await m.newLevelGame(.expert)
        XCTAssertEqual(s.puzzle.level, .expert)
        XCTAssertEqual(ids(m, .expert).count, 1)
        XCTAssertEqual(ids(m, .moyen), [other])
        _ = await m.newLevelGame(.expert)
        XCTAssertEqual(ids(m, .expert).count, 2)
    }

    private func allIDs(_ level: Level) throws -> Set<Int> {
        let id = PuzzleBank.shared.draw(level, given: [], seed: 1)!.id
        let first = id / 10_000 * 10_000
        let all = Set(first..<(first + PuzzleBank.shared.count(level)))
        XCTAssertEqual(all.count, 2_000)
        XCTAssertEqual(PuzzleBank.shared.draw(level, given: all, seed: 1)?.restarted, true)
        return all
    }

    private func write(_ change: (inout PersistedState) -> Void) throws {
        var s = PersistedState()
        change(&s)
        try JSONEncoder().encode(s).write(to: main)
    }

    /// Sauvegarde illisible au lancement, puis retrouvée : les identifiants des deux côtés sont réunis.
    func testGivenPuzzlesAreMergedWithTheSave() async throws {
        let before = PuzzleBank.shared.draw(.facile, given: [], seed: 1)!.id
        try write { $0.givenPuzzles = [before] }
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: main.path)
        let m = AppModel(directory: dir)
        XCTAssertTrue(m.storageBlocked)
        _ = await m.newLevelGame(.moyen)
        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: main.path)
        _ = m.retryStorage()
        XCTAssertEqual(ids(m, .facile), [before])
        XCTAssertEqual(ids(m, .moyen).count, 1)
    }

    /// Partie de la banque reprise après un relancement : même grille, même note, même niveau.
    func testBankGameResumes() async throws {
        let m = model()
        let s = await m.newLevelGame(.difficile)
        let i = (0..<81).first { s.values[$0] == 0 }!
        s.select(i); s.input(s.puzzle.solution[i])
        let again = model()
        let saved = try XCTUnwrap(again.lastInProgress)
        let r = again.resume(saved)
        XCTAssertEqual(r.puzzle, s.puzzle)
        XCTAssertEqual(r.values, s.values)
        XCTAssertEqual(r.rating, s.rating)
        XCTAssertEqual(r.mode, .level)
        XCTAssertEqual(saved.title, Level.difficile.label(s.rating))
        again.abandon(r)
        XCTAssertEqual(again.state.history[0].rating, s.rating)
        XCTAssertEqual(again.resumeAbandoned(again.state.history[0])?.rating, s.rating)
    }

    // MARK: - Anciennes sauvegardes

    func testSaveFrom1016KeepsItsLevelsAndHasNoRating() async throws {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "state-1.0.16", withExtension: "json"))
        let data = try Data(contentsOf: url)
        XCTAssertFalse(String(decoding: data, as: UTF8.self).contains("givenPuzzles"))
        try data.write(to: main)
        let m = AppModel(directory: dir)
        XCTAssertNil(m.storageNotice)
        XCTAssertTrue(m.state.givenPuzzles.isEmpty)
        let saved = try XCTUnwrap(m.state.saved["SKN1-D-4S76-T5ED-727N-HX"])
        XCTAssertEqual(saved.title, "Difficile")
        let s = m.resume(saved)
        XCTAssertNil(s.rating)
        XCTAssertEqual(s.puzzle.level, .difficile)
        let entry = finish(m, s)
        XCTAssertEqual(entry.code.string, "SKN1-D-4S76-T5ED-727N-HX")
        XCTAssertEqual(entry.level, .difficile)
        XCTAssertNil(entry.rating)
        XCTAssertNotNil(entry.boards, "toujours classée à son niveau")
    }

    /// Un ancien Moyen (paires, pointage) est un Difficile d'aujourd'hui : dit dans le détail, jamais écrit ni converti.
    func testOldHistoryIsNotConverted() async throws {
        let code = PuzzleCode(string: "SKN1-M-0000-0003-NQK8-NE")!
        let puzzle = await AppModel.generate(code)
        let old = HistoryEntry(code: code, mode: .level, level: .moyen, seconds: 600, hints: 0, mistakes: 0, hintsEnabled: true,
                               completedAt: .now, playback: Playback(givens: puzzle.givens, solution: puzzle.solution, moves: []))
        try write { $0.history = [old]; $0.stats[.moyen] = LevelStats(started: 1, won: 1, totalSeconds: 600, bestSeconds: 600) }
        let m = AppModel(directory: dir)
        await m.rescoring?.value
        let entry = m.state.history[0]
        let found = await RatedLevel.of(puzzle.givens)
        let today = try XCTUnwrap(found)
        XCTAssertEqual(today.level, .difficile)
        XCTAssertEqual(try XCTUnwrap(today.tenths) / 10, 3)
        XCTAssertEqual(entry.level, .moyen)
        XCTAssertNil(entry.rating)
        XCTAssertEqual(GameMode.title(entry.mode, code: entry.code, level: entry.level, rating: entry.rating), "Moyen")
        XCTAssertEqual(m.state.stats[.moyen]?.won, 1)
        XCTAssertNil(m.state.stats[.difficile])
        // Rejouée : même grille, même code, même niveau, en entraînement.
        let again = await m.replay(entry)
        XCTAssertTrue(again.practice)
        XCTAssertEqual(again.puzzle.code, code)
        XCTAssertEqual(again.puzzle.level, .moyen)
    }

    // MARK: - 2. Codes B reçus

    func testTrueBankLinkKeepsItsRating() async throws {
        let m = model(), p = bank(.difficile)
        let link = try XCTUnwrap(ShareContent.parse(url: ShareContent.url(code: p.code, challenge: Challenge(seconds: 402, hints: 1))))
        XCTAssertEqual(link.code, p.code)
        XCTAssertNil(m.problem(opening: link))
        let checked = await AppModel.check(link.code)
        let ready = try XCTUnwrap(checked)
        XCTAssertEqual(ready.puzzle, p)
        XCTAssertEqual(ready.rating, tenths(p.code))
        let s = await m.sharedGame(code: link.code, challenge: link.challenge)
        XCTAssertEqual(s.puzzle, p)
        XCTAssertEqual(s.challenge, Challenge(seconds: 402, hints: 1))
        XCTAssertEqual(GameMode.title(.shared(nil), code: s.puzzle.code, level: s.puzzle.level, rating: s.rating),
                       "Grille partagée · " + Level.difficile.label(tenths(p.code)))
        XCTAssertEqual(m.state.receivedGrids.map(\.code), [p.code.string])
        XCTAssertTrue(m.state.givenPuzzles.isEmpty)
        XCTAssertNil(finish(m, s).boards, "une grille partagée n'est jamais classée")
    }

    /// Note fausse, code bien formé : grille créée, avec la vraie note, partout (partie, Mes grilles, historique).
    func testFalseRatingIsPlayedAsACreatedPuzzle() async throws {
        let m = model(), p = bank(.facile), grid = p.givens
        let fake = PuzzleCode.bank(grid, tenths: 55)
        XCTAssertEqual(PuzzleCode(string: fake.string), fake)
        let s = await m.sharedGame(code: fake, challenge: nil)
        XCTAssertEqual(s.puzzle.code, .custom(grid))
        XCTAssertEqual(s.puzzle.level, .facile)
        XCTAssertEqual(s.rating, tenths(p.code))
        XCTAssertEqual(m.state.receivedGrids.map(\.code), [PuzzleCode.custom(grid).string], "la note fausse n'entre nulle part")
        let entry = finish(m, s)
        XCTAssertEqual(entry.code, .custom(grid))
        XCTAssertNil(entry.boards)
        XCTAssertTrue(GameMode.title(entry.mode, code: entry.code, level: entry.level, rating: entry.rating).hasPrefix("Grille créée · Facile 1,"))
    }

    func testDamagedAndUnplayableBankCodes() async throws {
        let m = model(), p = bank(.moyen)
        let s = p.code.string
        let typo = String(s.dropLast()) + (s.last == "7" ? "8" : "7")
        XCTAssertNil(ShareContent.parse(url: URL(string: "sudokuno://p/\(typo)")!))
        XCTAssertEqual(m.problem(opening: nil), .invalid)
        typealias Check = EnterCodeView.CodeCheck
        XCTAssertNil(Check.problem(s, submitted: true))
        XCTAssertNil(Check.problem(String(s.prefix(30)), submitted: false), "code B en cours de frappe : rien à signaler")
        XCTAssertEqual(Check.problem(String(s.prefix(30)), submitted: true), .mistyped)
        XCTAssertEqual(Check.problem(typo, submitted: true), .mistyped)

        // Deux solutions ou plus, ou aucune : le code se lit, la grille ne s'ouvre pas ; dans le bac à sable, elle se montre.
        var open = p.givens
        for c in 0..<40 { open[c] = 0 }
        var dead = Grid()
        for c in 0..<8 { dead[c] = UInt8(c + 1) }
        dead[17] = 9
        for bad in [open, dead] {
            for code in [PuzzleCode.bank(bad, tenths: 25), .custom(bad)] {
                XCTAssertEqual(PuzzleCode(string: code.string), code)
                let checked = await AppModel.check(code)
                XCTAssertNil(checked)
                let pasted = await CreatorView.grid(from: "Code : \(code.string)")
                XCTAssertEqual(pasted, bad)
                let router = Router()
                let playing = levelGame(p, in: m)
                router.activeGame = playing
                router.open(ShareContent.Link(code: code, challenge: nil), in: m)
                while router.loadingMessage != nil { try await Task.sleep(for: .milliseconds(20)) }
                XCTAssertEqual(router.linkProblem, .notPlayable)
                XCTAssertTrue(router.activeGame === playing, "la partie en cours reste ouverte")
            }
        }
        XCTAssertTrue(m.state.receivedGrids.isEmpty)
    }

    // MARK: - Même grille, deux codes

    /// Apprise avec son code `C` (réussie, ratée ou abandonnée), la grille ne se rejoue plus classée avec son code `B`.
    func testPuzzleLearnedAsCIsNotRankedAsB() async throws {
        for (k, end) in ["réussie", "ratée", "abandonnée"].enumerated() {
            let m = model("\(k)"), p = bank(.facile, seed: UInt64(k))
            let learn = await m.sharedGame(code: .custom(p.givens), challenge: nil)
            switch k {
            case 0: _ = finish(m, learn)
            case 1:
                for i in (0..<81).filter({ learn.values[$0] == 0 }).prefix(6) { learn.select(i); learn.input(p.solution[i] % 9 + 1) }
                XCTAssertTrue(learn.isFailed)
                m.fail(learn)
            default: m.abandon(learn)
            }
            let again = levelGame(p, in: m)
            XCTAssertFalse(again.practice, "sauvegarde d'avant l'apprentissage : pas encore marquée")
            XCTAssertNil(finish(m, again).boards, "\(end) en C, puis classée en B")
            let shared = await m.sharedGame(code: p.code, challenge: nil)
            XCTAssertTrue(shared.practice, "déjà jouée")
        }
    }

    /// Témoin : sans apprentissage, la même partie est classée.
    func testFreshBankGameIsRanked() async {
        let m = model(), s = await m.newLevelGame(.facile)
        XCTAssertEqual(finish(m, s).boards, [LeaderboardID.level(.facile), LeaderboardID.best])
    }

    /// Partie `C` entamée avec une erreur ou un indice, puis supprimée : hors classement en `B` aussi, sans que rien ne le dise.
    func testDeletedCGameUnranksB() async throws {
        UserDefaults.standard.set(true, forKey: SettingKey.hardMode)
        let m = model(), p = bank(.facile)
        let s = await m.sharedGame(code: .custom(p.givens), challenge: nil)
        XCTAssertTrue(s.strict)
        let i = (0..<81).first { s.values[$0] == 0 }!
        s.select(i); s.input(p.solution[i] % 9 + 1)
        m.deleteSaved(try XCTUnwrap(m.inProgress.first))
        XCTAssertTrue(m.inProgress.isEmpty)
        let again = levelGame(p, in: m)
        XCTAssertFalse(again.practice, "l'annoncer dirait qu'il y avait une erreur")
        XCTAssertEqual(again.mistakes, 0)
        let won = finish(m, again)
        XCTAssertNil(won.boards)
        XCTAssertNil(won.practice)
    }

    /// Un lien `C` vers une partie `B` en cours (ou l'inverse) la reprend : jamais deux parties de la même grille.
    func testEitherCodeResumesTheSameGame() async {
        let p = bank(.difficile), c = PuzzleCode.custom(p.givens)
        for (k, (first, second)) in [(p.code, c), (c, p.code), (p.code, PuzzleCode.bank(p.givens, tenths: 15))].enumerated() {
            let m = model("\(k)")
            let s = await m.sharedGame(code: first, challenge: nil)
            let i = (0..<81).first { s.values[$0] == 0 }!
            s.select(i); s.input(p.solution[i])
            let other = await m.sharedGame(code: second, challenge: Challenge(seconds: 300, hints: 0))
            XCTAssertEqual(other.values, s.values)
            XCTAssertEqual(other.puzzle.code, first)
            XCTAssertEqual(m.inProgress.count, 1)
            XCTAssertEqual(m.state.receivedGrids.count, 1, "une seule ligne dans Mes grilles")
            XCTAssertTrue(m.isInProgress(first) && m.isInProgress(second))
            _ = finish(m, other)
            XCTAssertTrue(m.inProgress.isEmpty)
            XCTAssertEqual(m.bestTime(first), m.bestTime(second))
            XCTAssertNotNil(m.bestTime(c))
        }
    }

    /// Le total des scores compte une grille une fois, quel que soit son code.
    func testTotalCountsAPuzzleOnce() async throws {
        let p = bank(.facile)
        func win(_ code: PuzzleCode) -> HistoryEntry {
            let moves = (0..<81).filter { p.givens[$0] == 0 }.enumerated()
                .map { Move(cell: $1, digit: p.solution[$1], kind: .player, time: 5 * $0).packed }
            return HistoryEntry(code: code, mode: .shared(nil), level: .facile, seconds: 600, hints: 0, mistakes: 0, hintsEnabled: true,
                                completedAt: .now, playback: Playback(givens: p.givens, solution: p.solution, moves: moves), scorePending: true)
        }
        try write { $0.history = [win(p.code), win(.custom(p.givens))] }
        let m = AppModel(directory: dir)
        await m.rescoring?.value
        XCTAssertEqual(m.state.scoredCodes.count, 1)
        XCTAssertEqual(m.state.scoreTotal, m.state.history[0].score?.total)
    }

    /// Anciennes clés (codes `C` et graines) : toujours les mêmes.
    func testGridKeyKeepsOldKeys() {
        let p = bank(.expert)
        for s in ["SKN1-D-4S76-T5ED-727N-HX", "SKN1-J-20261110", PuzzleCode.custom(p.givens).string] {
            XCTAssertEqual(PuzzleCode(string: s)?.gridKey, s)
        }
        XCTAssertEqual(p.code.gridKey, PuzzleCode.custom(p.givens).string)
        XCTAssertTrue(p.code.isSameGrid(as: .custom(p.givens)))
        XCTAssertFalse(p.code.isSameGrid(as: bank(.expert, seed: 8).code))
        XCTAssertFalse(p.code.isSameGrid(as: .daily(.today)))
        XCTAssertFalse(PuzzleCode.level(.facile, seed: 1).isSameGrid(as: .level(.facile, seed: 2)))
    }

    // MARK: - 3. Note affichée

    func testRatingText() {
        let expected: [(AppLanguage, String)] = [(.fr, "Difficile 3,4"), (.en, "Hard 3.4"), (.nl, "Moeilijk 3,4"), (.pt, "Difícil 3,4"), (.zh, "困难 3.4")]
        for (language, text) in expected {
            L10n.apply(language)
            XCTAssertEqual(Level.difficile.label(34), text)
            XCTAssertEqual(Level.difficile.label(30).filter(\.isNumber), "30", "toujours une décimale")
        }
        L10n.apply(.fr)
        for t in 10...69 { XCTAssertEqual(RatingText.number(t), "\(t / 10),\(t % 10)") }
        XCTAssertEqual(Level.moyen.label(nil), "Moyen")
        XCTAssertEqual(RatingText.explanation.components(separatedBy: ". ").count, 3)
    }

    func testSharedTextCarriesTheRating() {
        let p = bank(.expert), t = tenths(p.code)
        let name = "Expert \(t / 10),\(t % 10)"
        let summary = CompletionSummary(seconds: 402, mistakes: 0, hints: 0, hintsEnabled: true, level: .expert, rating: t, code: p.code, mode: .level)
        let result = ShareContent.resultMessage(summary, streak: 0)
        XCTAssertTrue(result.hasPrefix("Sudokuno · \(name)\n"), result)
        XCTAssertEqual(ShareContent.parse(text: result), ShareContent.Link(code: p.code, challenge: Challenge(seconds: 402, hints: 0)))
        let invite = ShareContent.inviteMessage(code: p.code, level: .expert, rating: t)
        XCTAssertTrue(invite.contains("(\(name))"), invite)
        XCTAssertEqual(ShareContent.parse(text: invite)?.code, p.code)
        XCTAssertTrue(ShareContent.inviteMessage(code: p.code, level: .expert, rating: nil).contains("(Expert)"))
    }

    /// Légende : les huit grilles célèbres gardent leur chemin, sans note.
    func testLegendsAreUnchanged() async {
        let m = model(), legend = Legends.all[0]
        let s = await m.newLegendGame(legend)
        XCTAssertEqual(s.puzzle.code, .custom(legend.givens))
        XCTAssertEqual(s.puzzle.level, .legende)
        XCTAssertNil(s.rating)
        XCTAssertTrue(m.legendInProgress(legend))
        XCTAssertTrue(m.state.givenPuzzles.isEmpty)
        XCTAssertEqual(finish(m, s).boards, [LeaderboardID.level(.legende), LeaderboardID.best])
        XCTAssertNotNil(m.legendBest(legend))
    }

    /// Grille créée : le même niveau dans le bac à sable, Mes grilles et la partie.
    func testCreatedPuzzlePlaysAtItsRatedLevel() async throws {
        // Ancien Diabolique (AIC), cinq coups d'intersections et de paires aujourd'hui : 3,4 (niveaux.md, section 3).
        let grid = Grid(string: "1...3...8.8..67....2.5...4....3896..3.......7..6742....6...5.1....81..7.5...7...9")!
        XCTAssertEqual(Grader.grade(grid), .diabolique)
        let found = await RatedLevel.of(grid)
        XCTAssertEqual(found?.tenths, 34)
        let m = model()
        let s = await m.sharedGame(code: .custom(grid), challenge: nil)
        XCTAssertEqual(s.puzzle.level, .difficile)
        XCTAssertEqual(s.rating, 34)
        XCTAssertFalse(s.strict)
        XCTAssertEqual(s.snapshot.title, "Grille créée · Difficile 3,4")
        // Partie commencée avant la mise à jour : elle garde son niveau.
        var saved = s.snapshot
        (saved.level, saved.rating) = (.diabolique, nil)
        let old = m.resume(saved)
        XCTAssertEqual(old.puzzle.level, .diabolique)
        XCTAssertNil(old.rating)
    }

    /// Une grille créée qui bloque l'ancien moteur garde la recherche longue du score, même notée sous Légende.
    func testScoreSearchOfCreatedPuzzles() {
        let legend = Legends.all[0].givens, easy = bank(.facile).givens
        XCTAssertEqual(Scoring.searchLevel(code: .custom(legend), level: .diabolique, givens: legend), .legende)
        XCTAssertEqual(Scoring.searchLevel(code: .custom(easy), level: .facile, givens: easy), .facile)
        XCTAssertEqual(Scoring.searchLevel(code: .level(.facile, seed: 1), level: .facile, givens: legend), .facile)
    }

    func testTechniqueLevelsFollowTheNewLevels() {
        let expected: [(Tactic, Level)] = [(.hiddenSingleBox, .facile), (.nakedSingle, .moyen), (.pointing, .difficile), (.nakedPair, .difficile),
                                           (.nakedTriple, .difficile), (.xWing, .expert), (.skyscraper, .expert), (.finnedXWing, .diabolique), (.aic, .diabolique)]
        for (t, level) in expected { XCTAssertEqual(t.gridLevel, level, t.rawValue) }
    }
}

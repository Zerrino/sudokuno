import SudokuKit
import XCTest
@testable import Sudokuno

/// Ouverture d'un lien sur une partie existante, défi d'une grille du jour, parties commencées, indices en mode validation.
@MainActor
final class AppModelLinkTests: XCTestCase {
    private var dir: URL!
    private var savedHardMode = false

    override func setUp() async throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("AppModelLinkTests-\(UUID().uuidString)")
        savedHardMode = SettingKey.bool(SettingKey.hardMode)
        UserDefaults.standard.set(false, forKey: SettingKey.hardMode)
    }

    override func tearDown() async throws {
        UserDefaults.standard.set(savedHardMode, forKey: SettingKey.hardMode)
        try? FileManager.default.removeItem(at: dir)
    }

    private let m = PuzzleCode(string: "SKN1-M-0000-0003-NQK8-NE")!

    /// Joue quelques coups : un chiffre juste, un faux, des notes, du temps.
    private func play(_ s: GameSession) {
        let empties = (0..<81).filter { s.values[$0] == 0 }
        s.select(empties[0]); s.input(s.puzzle.solution[empties[0]])
        s.select(empties[1]); s.input(s.puzzle.solution[empties[1]] % 9 + 1)
        s.notesMode = true
        s.select(empties[2]); s.input(1); s.input(4)
        s.notesMode = false
        for _ in 0..<7 { s.tick() }
    }

    /// Chemin de `RootView.open(_:)` pour un Universal Link : `ShareContent.parse(url:)` puis `problem(opening:)`.
    /// sudokuno.app (avec ou sans `www.`, `/p/` ou `/p`) et l'ancienne page github.io s'ouvrent ; un autre hôte
    /// ou chemin donne l'alerte « lien invalide ».
    func testWebLinksReachTheGameOrTheAlert() {
        let model = AppModel(directory: dir)
        for s in ["https://sudokuno.app/p/?c=\(m.string)&t=300&h=0", "https://www.sudokuno.app/p?c=\(m.string)",
                  "https://Sudokuno.App/p/?c=\(m.string)", "https://zerrino.github.io/sudokuno/p/?c=\(m.string)&t=300&h=0",
                  "https://zerrino.github.io/sudokuno/p?c=\(m.string)", "sudokuno://p/\(m.string)?t=300&h=0"] {
            let link = ShareContent.parse(url: URL(string: s)!)
            XCTAssertEqual(link?.code, m, s)
            XCTAssertNil(model.problem(opening: link), s)
        }
        for s in ["https://evil.example/p/?c=\(m.string)", "https://sudokuno.app/autre/?c=\(m.string)",
                  "https://sudokuno.app/?c=\(m.string)"] {
            XCTAssertEqual(model.problem(opening: ShareContent.parse(url: URL(string: s)!)), .invalid, s)
        }
    }

    /// Problème 3 : un lien vers une grille en cours avec un autre défi (ou sans défi) reprend la partie telle quelle.
    func testLinkToGameInProgressKeepsTheGame() async {
        let model = AppModel(directory: dir)
        let first = await model.sharedGame(code: m, challenge: Challenge(seconds: 300, hints: 0))
        play(first)
        model.save(first)
        XCTAssertEqual(first.mistakes, 1)

        let other = await model.sharedGame(code: m, challenge: Challenge(seconds: 999, hints: 3))
        XCTAssertEqual(other.values, first.values, "les cases restent")
        XCTAssertEqual(other.notes, first.notes, "les notes restent")
        XCTAssertEqual(other.elapsed, 7, "le temps reste")
        XCTAssertEqual(other.mistakes, 1, "un lien n'efface pas les erreurs")
        XCTAssertEqual(other.challenge, Challenge(seconds: 999, hints: 3), "le défi reçu remplace l'ancien")
        XCTAssertEqual(model.state.saved[m.string]?.mode, .shared(Challenge(seconds: 999, hints: 3)))

        let noChallenge = await model.sharedGame(code: m, challenge: nil)
        XCTAssertEqual(noChallenge.values, first.values)
        XCTAssertEqual(noChallenge.mistakes, 1)
        XCTAssertEqual(noChallenge.challenge, Challenge(seconds: 999, hints: 3), "sans défi dans le lien, on garde celui de la sauvegarde")

        // Après relance de l'app : même chose depuis le fichier.
        let reloaded = AppModel(directory: dir)
        let again = await reloaded.sharedGame(code: m, challenge: nil)
        XCTAssertEqual(again.values, first.values)
        XCTAssertEqual(again.mistakes, 1)
        XCTAssertEqual(again.challenge, Challenge(seconds: 999, hints: 3))
    }

    /// Problème 4 : un lien du jour avec défi ouvre la grille du jour ET le défi, sans toucher à la série ni aux résultats.
    func testDailyLinkKeepsTheChallenge() async {
        let model = AppModel(directory: dir)
        // Lundi de cette semaine (Facile, rapide à générer) : aujourd'hui ou un jour passé.
        let day = model.today.adding(days: -model.today.weekday)
        let challenge = Challenge(seconds: 402, hints: 1)
        let session = await model.sharedGame(code: .daily(day), challenge: challenge)
        XCTAssertEqual(session.mode, .daily)
        XCTAssertEqual(session.challenge, challenge)
        play(session)
        model.save(session)
        XCTAssertEqual(model.state.saved[PuzzleCode.daily(day).string]?.challenge, challenge)
        XCTAssertNil(model.dailyResult(day))
        XCTAssertEqual(model.state.streak.current, 0)

        // Rouvert depuis l'accueil (sans lien) : le défi reste affiché ; un autre lien le remplace.
        let resumed = await model.dailyGame(for: day)
        XCTAssertEqual(resumed.challenge, challenge)
        XCTAssertEqual(resumed.values, session.values)
        let replaced = await model.sharedGame(code: .daily(day), challenge: Challenge(seconds: 500, hints: 0))
        XCTAssertEqual(replaced.challenge, Challenge(seconds: 500, hints: 0))
        XCTAssertEqual(replaced.mistakes, session.mistakes)
        XCTAssertEqual(replaced.mode, .daily)
    }

    /// Problème 11 : ouvrir un lien sans jouer ne compte pas une partie commencée ; le premier chiffre posé la compte, une fois.
    func testStartCountedAtFirstDigit() async {
        let model = AppModel(directory: dir)
        let s = await model.sharedGame(code: m, challenge: Challenge(seconds: 300, hints: 0))
        model.save(s) // fermeture de la partie sans jouer
        XCTAssertEqual(model.state.stats[.moyen]?.started ?? 0, 0)
        _ = await model.sharedGame(code: m, challenge: Challenge(seconds: 400, hints: 0))
        XCTAssertEqual(model.state.stats[.moyen]?.started ?? 0, 0)

        // Rouverte plus tard (après relance), puis jouée : comptée une fois.
        let reloaded = AppModel(directory: dir)
        let again = await reloaded.sharedGame(code: m, challenge: nil)
        let empty = (0..<81).first { again.values[$0] == 0 }!
        again.select(empty); again.input(again.puzzle.solution[empty])
        XCTAssertEqual(reloaded.state.stats[.moyen]?.started, 1)
        let next = (0..<81).first { again.values[$0] == 0 }!
        again.select(next); again.input(again.puzzle.solution[next])
        _ = await reloaded.sharedGame(code: m, challenge: Challenge(seconds: 999, hints: 0))
        XCTAssertEqual(reloaded.state.stats[.moyen]?.started, 1)
    }

    /// Point 17 : aucun indice au niveau Légende, quel que soit le réglage, même après « Continuer sans compter ».
    func testNoHintsInLegend() async throws {
        let legend = try XCTUnwrap(Legends.all.first)
        let puzzle = await AppModel.generate(.custom(legend.givens))
        XCTAssertEqual(puzzle.level, .legende)
        let s = GameSession(puzzle: puzzle, mode: .level, hintsEnabled: true, strict: true)
        XCTAssertFalse(s.hintsAvailable)
        XCTAssertEqual(s.hintsRemaining, 0)
        XCTAssertFalse(s.hintsEnabled, "Légende : « sans aide »")
        s.advanceHint()
        XCTAssertNil(s.activeHint)
        XCTAssertEqual(s.hintsUsed, 0)

        // Grille pleine avec une erreur, validée : ratée, puis continuée sans compter : toujours pas d'indice.
        let empties = (0..<81).filter { s.values[$0] == 0 }
        for (k, i) in empties.enumerated() {
            s.select(i); s.input(k == 0 ? s.puzzle.solution[i] % 9 + 1 : s.puzzle.solution[i])
        }
        s.validate()
        XCTAssertTrue(s.isFailed)
        s.continueAfterFailure()
        XCTAssertFalse(s.hintsAvailable)
        s.advanceHint()
        XCTAssertEqual(s.hintsUsed, 0)

        // Légende reçue par lien, en entraînement : pas d'indice non plus.
        let practice = GameSession(puzzle: puzzle, mode: .shared(nil), hintsEnabled: true, strict: true, practice: true)
        XCTAssertFalse(practice.hintsAvailable)

        // Ancienne sauvegarde de Légende qui avait utilisé des indices : le compte reste, plus aucun indice.
        var saved = GameSession(puzzle: puzzle, mode: .level, hintsEnabled: true, strict: true).snapshot
        saved.hintsUsed = 2
        let old = GameSession(puzzle: puzzle, mode: .level, hintsEnabled: true, strict: true, saved: saved)
        XCTAssertEqual(old.hintsUsed, 2)
        XCTAssertTrue(old.hintsEnabled, "le compte reste pour l'historique et le partage")
        XCTAssertFalse(old.hintsAvailable)
        old.advanceHint()
        XCTAssertEqual(old.hintsUsed, 2)
    }

    /// Point 17 : hors Légende, les indices restent proposés, y compris en mode validation (Diabolique, Mode difficile).
    func testHintsStayOutsideLegend() async {
        let z = await AppModel.generate(PuzzleCode(string: "SKN1-Z-0000-0003-NQK8-N4")!)
        let diabolique = GameSession(puzzle: z, mode: .level, hintsEnabled: true, strict: true)
        XCTAssertTrue(diabolique.hintsAvailable)
        diabolique.advanceHint()
        XCTAssertEqual(diabolique.hintsUsed, 1)

        let model = AppModel(directory: dir)
        UserDefaults.standard.set(true, forKey: SettingKey.hardMode)
        let hard = await model.sharedGame(code: PuzzleCode(string: "SKN1-F-0000-0003-NQK8-N7")!, challenge: nil, record: false)
        XCTAssertTrue(hard.strict)
        XCTAssertTrue(hard.hintsAvailable)
        XCTAssertFalse(GameSession(puzzle: z, mode: .level, hintsEnabled: false, strict: true).hintsAvailable, "le réglage compte")
    }
}

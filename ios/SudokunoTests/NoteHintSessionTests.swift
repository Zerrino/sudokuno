import XCTest
import SudokuKit
@testable import Sudokuno

/// Indice « note fausse » dans la partie : 3 étapes, la note juste est ajoutée par `setNotes` (journal du replay),
/// les autres notes restent, un indice est consommé.
@MainActor
final class NoteHintSessionTests: XCTestCase {
    private let l2c7 = 1 * 9 + 6

    private func session(level code: String = "SKN1-M-0000-0000-00C1-SS") -> GameSession {
        GameSession(puzzle: PuzzleFactory.make(PuzzleCode(string: code)!), mode: .level, hintsEnabled: true, strict: false)
    }

    func testWrongNoteIsCorrectedInThreeSteps() throws {
        let s = session()
        s.select(l2c7)
        s.notesMode = true
        for d: UInt8 in [5, 7] { s.input(d) } // le bon chiffre est 2 : absent des notes
        XCTAssertEqual(s.notes[l2c7], Sudoku.bit(5) | Sudoku.bit(7))
        let movesBefore = s.snapshot.moves?.count ?? 0

        s.advanceHint()
        let hint = try XCTUnwrap(s.activeHint)
        XCTAssertEqual(hint.kind, .noteMistake)
        XCTAssertEqual(hint.cell, l2c7)
        XCTAssertEqual(hint.digit, 2)
        XCTAssertEqual(s.hintsUsed, 1)
        XCTAssertEqual(s.hintStage, 1)
        s.advanceHint()
        XCTAssertEqual(s.hintStage, 2)
        s.advanceHint()
        XCTAssertNil(s.activeHint)
        XCTAssertEqual(s.notes[l2c7], Sudoku.bit(2) | Sudoku.bit(5) | Sudoku.bit(7), "le 2 est ajouté, les autres notes restent")
        XCTAssertEqual(s.values[l2c7], 0)
        XCTAssertEqual(s.hintsUsed, 1)
        // Journal : une seule entrée de plus, une note ajoutée (2) dans la case.
        let added = (s.snapshot.moves ?? []).dropFirst(movesBefore).compactMap(Move.init(packed:))
        XCTAssertEqual(added.count, 1)
        XCTAssertEqual(added.first?.kind, .noteOn)
        XCTAssertEqual(added.first?.digit, 2)
        XCTAssertEqual(added.first?.cell, l2c7)
    }
    // Légende : aucun indice, notes fausses comprises (déjà vérifié par `AppModelLinkTests.testNoHintsInLegend`).
}

/// Règles de partie décidées le 21/12/2026 (audit 04-ux-ui) : I4 (effacer la case de l'indice ferme le bandeau), I5 (indice
/// gratuit quand l'erreur est déjà en rouge), C11 (une seule erreur par case tant qu'elle n'a pas reçu son chiffre juste).
/// Mêmes cas que `GameSessionRulesTest` (Android).
@MainActor
final class GameplayRulesSessionTests: XCTestCase {
    private let puzzle = PuzzleFactory.make(PuzzleCode(string: "SKN1-M-0000-0000-00C1-SS")!)
    private var empties: [Int] { (0..<81).filter { puzzle.givens[$0] == 0 } }
    private var cell: Int { empties[0] }
    private var other: Int { empties[1] }
    private var savedShowMistakes: Any?

    override func setUp() async throws {
        savedShowMistakes = UserDefaults.standard.object(forKey: SettingKey.showMistakes)
    }

    override func tearDown() async throws {
        UserDefaults.standard.set(savedShowMistakes, forKey: SettingKey.showMistakes)
    }

    private func showMistakes(_ on: Bool) { UserDefaults.standard.set(on, forKey: SettingKey.showMistakes) }

    private func session(strict: Bool = false, saved: SavedGame? = nil) -> GameSession {
        GameSession(puzzle: puzzle, mode: .level, hintsEnabled: true, strict: strict, saved: saved)
    }

    private func wrong(_ i: Int, _ k: UInt8 = 1) -> UInt8 { (puzzle.solution[i] + k - 1) % 9 + 1 }

    private func put(_ s: GameSession, _ i: Int, _ d: UInt8) { s.select(i); s.input(d) }

    private func wrongMoves(_ s: GameSession) -> Int {
        (s.snapshot.moves ?? []).compactMap(Move.init(packed:))
            .filter { $0.kind == .player && $0.digit != 0 && $0.digit != puzzle.solution[$0.cell] }.count
    }

    // MARK: I4

    func testErasingTheHintedCellClosesTheHint() {
        let s = session()
        put(s, cell, wrong(cell))
        s.advanceHint()
        XCTAssertEqual(s.activeHint?.kind, .mistake)
        XCTAssertEqual(s.activeHint?.cell, cell)
        // Effacer une autre case ne change rien.
        put(s, other, puzzle.solution[other])
        s.select(other); s.erase()
        XCTAssertNotNil(s.activeHint)
        s.select(cell); s.erase()
        XCTAssertNil(s.activeHint, "le bandeau d'indice se ferme")
        XCTAssertEqual(s.hintStage, 0)
    }

    func testErasingTheNotesOfTheHintedCellClosesTheHint() {
        let s = session()
        s.select(cell); s.notesMode = true; s.input(wrong(cell)); s.notesMode = false
        s.advanceHint()
        XCTAssertEqual(s.activeHint?.kind, .noteMistake)
        s.erase()
        XCTAssertNil(s.activeHint)
    }

    // MARK: I5

    func testHintOnAVisibleMistakeIsFree() {
        showMistakes(true)
        let s = session()
        put(s, cell, wrong(cell))
        s.advanceHint()
        XCTAssertEqual(s.activeHint?.kind, .mistake)
        XCTAssertEqual(s.hintsUsed, 0)
        XCTAssertEqual(s.hintsRemaining, GameSession.maxHints)
        s.advanceHint(); s.advanceHint()
        XCTAssertNil(s.activeHint)
        XCTAssertEqual(s.values[cell], 0)
        XCTAssertEqual(s.hintsUsed, 0)
        XCTAssertEqual(s.snapshot.hintsUsed, 0)
        // Le réglage « Indices » s'applique encore : l'indice gratuit ne l'a pas figé.
        s.syncHints(false)
        XCTAssertFalse(s.hintsAvailable)
        XCTAssertFalse(s.hintsEnabled)
    }

    func testHintOnAHiddenMistakeCounts() {
        showMistakes(false)
        let s = session()
        put(s, cell, wrong(cell))
        s.advanceHint()
        XCTAssertEqual(s.activeHint?.kind, .mistake)
        XCTAssertEqual(s.hintsUsed, 1)
    }

    func testHintInValidationModeCounts() {
        showMistakes(true)
        let s = session(strict: true)
        put(s, cell, wrong(cell))
        s.advanceHint()
        XCTAssertEqual(s.activeHint?.kind, .mistake)
        XCTAssertEqual(s.hintsUsed, 1, "mode validation : l'indice qui révèle une erreur reste décompté")
    }

    func testWrongNoteAndPlacementHintsStillCount() {
        showMistakes(true)
        let s = session()
        s.select(cell); s.notesMode = true; s.input(wrong(cell)); s.notesMode = false
        s.advanceHint()
        XCTAssertEqual(s.activeHint?.kind, .noteMistake)
        XCTAssertEqual(s.hintsUsed, 1)
        s.advanceHint(); s.advanceHint()
        s.advanceHint()
        XCTAssertEqual(s.activeHint?.kind, .placement)
        XCTAssertEqual(s.hintsUsed, 2)
    }

    // MARK: C11

    func testRepeatedMistakesInOneCellCountOnce() {
        let s = session() // Moyen : 3 erreurs tolérées
        for k: UInt8 in [1, 2] { put(s, cell, wrong(cell, k)) }
        s.select(cell); s.erase()
        for k: UInt8 in [3, 4] { put(s, cell, wrong(cell, k)) }
        XCTAssertEqual(s.mistakes, 1)
        XCTAssertFalse(s.isFailed, "4 chiffres faux dans la même case ne font pas perdre la partie")
        XCTAssertEqual(wrongMoves(s), 4, "le journal garde tous les coups")
        // Le bon chiffre résout la case ; un chiffre faux par-dessus est une nouvelle erreur.
        put(s, cell, puzzle.solution[cell])
        XCTAssertEqual(s.mistakes, 1)
        put(s, cell, wrong(cell))
        XCTAssertEqual(s.mistakes, 2)
        put(s, cell, wrong(cell, 2))
        XCTAssertEqual(s.mistakes, 2)
        // Chaque case compte : deux autres cases fausses dépassent la limite (3).
        put(s, other, wrong(other))
        XCTAssertEqual(s.mistakes, 3)
        XCTAssertFalse(s.isFailed)
        put(s, empties[2], wrong(empties[2]))
        XCTAssertEqual(s.mistakes, 4)
        XCTAssertTrue(s.isFailed)
    }

    func testValidationCountsOneMistakePerWrongCell() {
        let s = session(strict: true)
        for k: UInt8 in [1, 2, 3] { put(s, cell, wrong(cell, k)) }
        put(s, other, wrong(other))
        XCTAssertEqual(s.mistakes, 0, "rien n'est compté avant validate()")
        XCTAssertNil(s.liveScore)
        for i in empties.dropFirst(2) { put(s, i, puzzle.solution[i]) }
        XCTAssertTrue(s.canValidate)
        s.validate()
        XCTAssertTrue(s.isFailed)
        XCTAssertEqual(s.mistakes, 2)
        // Grille ratée continuée : une case déjà comptée ne l'est pas de nouveau.
        s.continueAfterFailure()
        put(s, cell, wrong(cell, 4))
        XCTAssertEqual(s.mistakes, 2)
        put(s, empties[2], wrong(empties[2]))
        XCTAssertEqual(s.mistakes, 3)
    }

    func testSavedGameKeepsCountedCells() throws {
        let s = session()
        put(s, cell, wrong(cell))
        let saved = try JSONDecoder().decode(SavedGame.self, from: JSONEncoder().encode(s.snapshot))
        XCTAssertEqual(saved.mistakeCells, [cell])
        let resumed = session(saved: saved)
        put(resumed, cell, wrong(cell, 2))
        resumed.select(cell); resumed.erase()
        put(resumed, cell, wrong(cell, 3))
        XCTAssertEqual(resumed.mistakes, 1)
    }

    /// Sauvegarde de la 1.0.16 : sans `mistakeCells`, chaque chiffre faux était compté.
    func testOldSaveIsReadWithTheNewRule() throws {
        let s = session()
        for k: UInt8 in [1, 2, 3] { put(s, cell, wrong(cell, k)) }
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(s.snapshot)) as? [String: Any])
        json["mistakes"] = 3
        json["mistakeCells"] = nil
        let saved = try JSONDecoder().decode(SavedGame.self, from: JSONSerialization.data(withJSONObject: json))
        XCTAssertNil(saved.mistakeCells)
        let resumed = session(saved: saved)
        XCTAssertEqual(resumed.mistakes, 1, "ramené à la règle : une erreur par case")
        put(resumed, cell, wrong(cell, 4))
        XCTAssertEqual(resumed.mistakes, 1)
        put(resumed, other, wrong(other))
        XCTAssertEqual(resumed.mistakes, 2)
        // Sans journal : les chiffres faux de la grille sont déjà comptés, le compteur est gardé.
        var noLogSave = saved
        noLogSave.moves = nil
        let noLog = session(saved: noLogSave)
        XCTAssertEqual(noLog.mistakes, 3)
        put(noLog, cell, wrong(cell, 5))
        XCTAssertEqual(noLog.mistakes, 3)
    }

    func testReal1016SaveStillLoadsAndPlays() throws {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "state-1.0.16", withExtension: "json"))
        let root = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let games = try XCTUnwrap(root["saved"] as? [String: Any])
        XCTAssertFalse(games.isEmpty)
        for (_, g) in games {
            let saved = try JSONDecoder().decode(SavedGame.self, from: JSONSerialization.data(withJSONObject: g))
            XCTAssertNil(saved.mistakeCells)
            let s = GameSession(puzzle: Puzzle(code: saved.code, level: saved.level, givens: saved.givens, solution: saved.solution),
                                mode: saved.mode, hintsEnabled: true, strict: false, saved: saved)
            XCTAssertEqual(s.mistakes, saved.mistakes)
            XCTAssertNotNil(s.snapshot.mistakeCells)
        }
    }
}

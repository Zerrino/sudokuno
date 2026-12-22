import SudokuKit
import XCTest
@testable import Sudokuno

/// Règle d'erreurs de la version 4 du score : l'historique d'avant est recalculé au lancement, erreurs comprises.
@MainActor
final class HistoryRescoreTests: XCTestCase {
    private var dir: URL!

    override func setUp() async throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("HistoryRescoreTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    override func tearDown() async throws { try? FileManager.default.removeItem(at: dir) }

    private let code = PuzzleCode(string: "SKN1-M-0000-0003-NQK8-NE")!

    /// Partie gagnée : quatre chiffres faux dans la même case (effacée entre deux), puis toute la grille juste.
    private func journal(_ puzzle: Puzzle) -> [Int] {
        let empties = (0..<81).filter { puzzle.givens[$0] == 0 }
        let first = empties[0]
        let wrong = (1...9).map(UInt8.init).filter { $0 != puzzle.solution[first] }
        var moves = [
            Move(cell: first, digit: wrong[0], kind: .player, time: 3),
            Move(cell: first, digit: 0, kind: .player, time: 4),
            Move(cell: first, digit: wrong[1], kind: .player, time: 5),
            Move(cell: first, digit: wrong[2], kind: .player, time: 6),
            Move(cell: first, digit: 0, kind: .player, time: 7),
            Move(cell: first, digit: wrong[3], kind: .player, time: 8),
        ]
        for (k, cell) in empties.enumerated() {
            moves.append(Move(cell: cell, digit: puzzle.solution[cell], kind: .player, time: 10 + 6 * k))
        }
        return moves.map(\.packed)
    }

    func testOldEntryWithFourMistakesInOneCellIsRecountedToOne() async throws {
        let puzzle = await AppModel.generate(code)
        let playback = Playback(givens: puzzle.givens, solution: puzzle.solution, moves: journal(puzzle))
        // Ancienne entrée (score v3 absent) : 4 erreurs, une par chiffre faux.
        let old = HistoryEntry(code: code, mode: .level, level: puzzle.level, seconds: 600, hints: 0, mistakes: 4,
                               hintsEnabled: true, completedAt: .now, abandoned: nil, playback: playback)
        // Partie en mode validation : les chiffres faux corrigés avant validate() ne comptaient pas. Elle reste à 0.
        let strict = HistoryEntry(code: code, mode: .level, level: puzzle.level, seconds: 600, hints: 0, mistakes: 0,
                                  hintsEnabled: true, completedAt: .now, abandoned: nil, playback: playback)
        // Sans journal : la valeur enregistrée est gardée.
        let noJournal = HistoryEntry(code: code, mode: .level, level: puzzle.level, seconds: 600, hints: 0, mistakes: 4,
                                     hintsEnabled: true, completedAt: .now, abandoned: nil, playback: nil)
        var state = PersistedState()
        state.history = [old, strict, noJournal]
        try JSONEncoder().encode(state).write(to: dir.appendingPathComponent(AppModel.stateFile))

        let model = AppModel(directory: dir)
        await model.rescoring?.value
        let entries = Dictionary(uniqueKeysWithValues: model.state.history.map { ($0.id, $0) })

        let recounted = try XCTUnwrap(entries[old.id])
        XCTAssertEqual(recounted.mistakes, 1, "une seule erreur par case")
        let score = try XCTUnwrap(recounted.score)
        XCTAssertTrue(score.isCurrent)
        let expected = Scoring.score(givens: puzzle.givens, solution: puzzle.solution, level: puzzle.level,
                                     moves: playback.decoded.map(\.scored), mistakes: 1)
        XCTAssertEqual(score, expected, "score calculé avec l'erreur recomptée")
        let perfect = Scoring.score(givens: puzzle.givens, solution: puzzle.solution, level: puzzle.level,
                                    moves: playback.decoded.map(\.scored), mistakes: 0)
        XCTAssertEqual(score.total, max(0, perfect.total - Scoring.mistakePenalty), "−25 pour une seule erreur")

        XCTAssertEqual(entries[strict.id]?.mistakes, 0)
        XCTAssertEqual(entries[noJournal.id]?.mistakes, 4)

        // Écrit sur le disque : une relance ne recalcule plus rien et lit 1 erreur.
        let reloaded = AppModel(directory: dir)
        XCTAssertNil(reloaded.rescoring)
        XCTAssertEqual(reloaded.state.history.first { $0.id == old.id }?.mistakes, 1)
    }
}

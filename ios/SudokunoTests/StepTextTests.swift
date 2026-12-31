import SudokuKit
import XCTest
@testable import Sudokuno

/// Phrases du Coach : complètes, traduites partout, et vraies sur la grille.
@MainActor
final class StepTextTests: XCTestCase {
    override func setUp() async throws { L10n.apply(.fr) }
    override func tearDown() async throws { L10n.applyStored() }

    private func explain(_ code: String) async throws -> [CoachedStep] {
        let puzzle = await AppModel.generate(try XCTUnwrap(PuzzleCode(string: code)))
        let steps = await Task.detached { Coach.explain(puzzle.givens, solution: puzzle.solution)?.steps }.value
        return try XCTUnwrap(steps)
    }

    /// « Sa ligne, sa colonne et son bloc contiennent déjà : … » ne cite que des chiffres vraiment posés, et
    /// l'explication dit quand d'autres candidats ont été retirés par des étapes précédentes.
    func testNakedSingleSentenceIsTrue() async throws {
        let steps = try await explain("SKN1-M-75TD-C9X3-P8DR-4C")
        for s in steps where s.tactic == .nakedSingle {
            let placed = Set(Sudoku.peers[s.placements[0].cell].map { s.values[$0] }.filter { $0 != 0 })
            let step = try XCTUnwrap(s.step)
            let text = step.beats.map(CoachText.text).joined(separator: " ")
            XCTAssertEqual(text.contains("Des étapes précédentes"), placed.count < 8, text)
        }
    }

    /// Aucun code de format ne reste à l'écran, dans aucune langue, sur une grille courte et sur une Diabolique.
    func testEverySentenceIsFilledIn() async throws {
        for code in ["SKN1-M-75TD-C9X3-P8DR-4C", "SKN1-D-0000-0003-NQK8-NN"] {
            let steps = try await explain(code)
            for language in AppLanguage.allCases {
                L10n.apply(language)
                for step in steps.compactMap(\.step) {
                    XCTAssertFalse(CoachText.title(step).isEmpty)
                    for beat in step.beats {
                        let text = CoachText.text(beat)
                        XCTAssertFalse(text.contains("%") || text.contains("$@") || text.isEmpty, text)
                    }
                }
            }
        }
    }

    /// Un nom et un repérage propres à chaque technique (avant : 27 conseils pour 75 techniques), et une liste complète.
    func testEveryTacticHasItsOwnNameAndGuide() throws {
        XCTAssertEqual(Set(Tactic.allCases.map(\.name)).count, Tactic.allCases.count)
        let guides = try Tactic.allCases.map { try XCTUnwrap($0.guide, "\($0)") }
        XCTAssertEqual(Set(guides.map(\.spotting)).count, guides.count)
        XCTAssertEqual(Set(guides.map(\.idea)).count, guides.count)
        XCTAssertEqual(TechniquesView.order.count, Tactic.allCases.count)
        XCTAssertEqual(Set(TechniquesView.order), Set(Tactic.allCases))
        XCTAssertEqual(Set(Tactic.Family.allCases.map(\.name)).count, Tactic.Family.allCases.count)
    }

    /// Un paquet de cases se lit « ou » : le chiffre est dans l'une d'elles (jamais « L3C1/L3C2 »).
    func testGroupsReadAsOr() {
        let group = Say.Arg.node(InferenceNode(1, CellSet([18, 19])))
        XCTAssertEqual(CoachText.text(Say("Donc sans %1$@, on a forcément %2$@. Au moins un des deux est vrai, peut-être les deux.", group, .node(InferenceNode(1, cell: 0)))),
                       "Donc sans le 1 en L3C1 ou L3C2, on a forcément le 1 en L1C1. Au moins un des deux est vrai, peut-être les deux.")
    }

    func testLists() {
        XCTAssertEqual(CoachText.list(["1"]), "1")
        XCTAssertEqual(CoachText.list(["1", "3", "4"]), "1, 3 et 4")
        XCTAssertEqual(CoachText.text(Say("Dans %1$@, il ne reste qu'une case vide : %2$@.", .unit(2), .cell(20))), "Dans la ligne 3, il ne reste qu'une case vide : L3C3.")
    }
}

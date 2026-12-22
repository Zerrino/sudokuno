import SudokuKit
import XCTest
@testable import Sudokuno

/// Phrases du coach (audit 01 : I3, M1, M2) : ce qu'elles affirment doit être vrai sur la grille.
@MainActor
final class StepTextTests: XCTestCase {
    override func setUp() async throws { L10n.apply(.fr) }
    override func tearDown() async throws { L10n.applyStored() }

    private func explain(_ code: String) async throws -> [ExplainedStep] {
        let puzzle = await AppModel.generate(try XCTUnwrap(PuzzleCode(string: code)))
        let steps = await Task.detached { Explainer.explain(puzzle.givens, solution: puzzle.solution)?.steps }.value
        return try XCTUnwrap(steps)
    }

    /// I3 : reproduction de l'audit, grille SKN1-M-75TD-C9X3-P8DR-4C, étape 24 (L2C2 = 5).
    func testNakedSingleSentenceIsTrue() async throws {
        let steps = try await explain("SKN1-M-75TD-C9X3-P8DR-4C")
        let step24 = steps[23]
        XCTAssertEqual(step24.technique, .nakedSingle)
        XCTAssertEqual(step24.placements.first.map { [$0.cell, Int($0.digit)] }, [10, 5])
        let text = StepText.reason(step24)
        XCTAssertFalse(text.contains("Tous les autres chiffres sont déjà"), text)
        XCTAssertTrue(text.contains("éliminés de cette case par les étapes précédentes"), text)

        // Sur toute la résolution : la phrase « Tous les autres chiffres… » n'apparaît que si elle est vraie.
        var oldSentence = 0
        for s in steps where s.technique == .nakedSingle {
            let i = s.placements[0].cell
            let placed = Set(Sudoku.peers[i].map { s.values[$0] }.filter { $0 != 0 })
            let claimsAll = StepText.reason(s).contains("Tous les autres chiffres sont déjà")
            XCTAssertEqual(claimsAll, placed.count == 8, "étape \(StepText.cell(i))")
            if claimsAll { oldSentence += 1 }
        }
        XCTAssertGreaterThan(oldSentence, 0)
    }

    /// M1 : le X-Wing ne dit plus que le chiffre « occupera ces croisements » (il n'en occupe que 2 sur 4).
    func testFishSentence() async throws {
        let steps = try await explain("SKN1-D-0000-0003-NQK8-NN")
        let fish = steps.filter { $0.technique == .xWing || $0.technique == .swordfish }
        try XCTSkipIf(fish.isEmpty, "pas de X-Wing dans cette grille")
        for s in fish {
            let text = StepText.reason(s)
            XCTAssertFalse(text.contains("croisements"), text)
            XCTAssertTrue(text.contains("jamais deux dans la même"), text)
            let rowsFirst = (s.step?.units.first ?? 0) < 9
            XCTAssertTrue(text.contains(rowsFirst ? "Chacune de ces lignes" : "Chacune de ces colonnes"), text)
        }
    }

    /// M2 : l'XYZ-Wing a son propre conseil (pivot à trois candidats).
    func testXYZWingTip() {
        XCTAssertNotEqual(StepText.tip(.xyzWing), StepText.tip(.xyWing))
        XCTAssertTrue(StepText.tip(.xyzWing)?.contains("trois candidats") == true)
    }
}

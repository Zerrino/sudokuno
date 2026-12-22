import Testing
@testable import SudokuKit

/// Indice « note fausse » (audit I5) : le bon chiffre effacé des notes d'une case.
@Suite("Indice : notes fausses")
struct HintNoteTests {
    /// Grille de l'audit : le premier indice est un singleton nu en L2C7 = 2.
    private func auditPuzzle() throws -> Puzzle {
        let code = try #require(PuzzleCode(string: "SKN1-M-0000-0000-00C1-SS"))
        return PuzzleFactory.make(code)
    }

    private let l2c7 = 1 * 9 + 6

    @Test func auditReproductionWithoutNotes() throws {
        let p = try auditPuzzle()
        let hint = try #require(HintEngine.hint(values: p.givens.cells, solution: p.solution))
        #expect(hint.kind == .placement)
        #expect(hint.cell == l2c7)
        #expect(hint.digit == 2)
        #expect(hint.technique == .nakedSingle)
        // Notes vides : même résultat avec la nouvelle fonction.
        #expect(HintEngine.hint(values: p.givens.cells, notes: [UInt16](repeating: 0, count: 81), solution: p.solution) == hint)
    }

    @Test func erasedCorrectNoteIsReported() throws {
        let p = try auditPuzzle()
        var notes = [UInt16](repeating: 0, count: 81)
        // Toutes les notes possibles sauf le 2 en L2C7.
        notes[l2c7] = Sudoku.allDigits & ~Sudoku.bit(2)
        let hint = try #require(HintEngine.hint(values: p.givens.cells, notes: notes, solution: p.solution))
        #expect(hint.kind == .noteMistake)
        #expect(hint.cell == l2c7)
        #expect(hint.digit == 2)
        #expect(hint.technique == nil)
        #expect(hint.supportingTechnique == nil)
        #expect(hint.region == Sudoku.units[18 + Sudoku.box(l2c7)])
        #expect(hint.focus == [l2c7])
    }

    @Test func correctNotesDoNotChangeTheHint() throws {
        let p = try auditPuzzle()
        var notes = [UInt16](repeating: 0, count: 81)
        for i in 0..<81 where p.givens[i] == 0 { notes[i] = Sudoku.bit(p.solution[i]) | Sudoku.bit(p.solution[i] % 9 + 1) }
        let hint = try #require(HintEngine.hint(values: p.givens.cells, notes: notes, solution: p.solution))
        #expect(hint.kind == .placement)
        #expect(hint.cell == l2c7)
    }

    @Test func firstBadCellInIndexOrder() throws {
        let p = try auditPuzzle()
        let empties = (0..<81).filter { p.givens[$0] == 0 }
        let (a, b) = (empties[10], empties[3])
        var notes = [UInt16](repeating: 0, count: 81)
        notes[a] = Sudoku.bit(p.solution[a] % 9 + 1)
        notes[b] = Sudoku.bit(p.solution[b] % 9 + 1)
        let hint = try #require(HintEngine.hint(values: p.givens.cells, notes: notes, solution: p.solution))
        #expect(hint.kind == .noteMistake)
        #expect(hint.cell == min(a, b))
        #expect(hint.digit == p.solution[min(a, b)])
    }

    @Test func wrongDigitComesBeforeWrongNote() throws {
        let p = try auditPuzzle()
        let empties = (0..<81).filter { p.givens[$0] == 0 }
        var values = p.givens.cells
        let wrong = empties[20]
        values[wrong] = p.solution[wrong] % 9 + 1
        var notes = [UInt16](repeating: 0, count: 81)
        notes[empties[0]] = Sudoku.bit(p.solution[empties[0]] % 9 + 1)
        let hint = try #require(HintEngine.hint(values: values, notes: notes, solution: p.solution))
        #expect(hint.kind == .mistake)
        #expect(hint.cell == wrong)
    }

    @Test func notesOfFilledCellsAreIgnored() throws {
        let p = try auditPuzzle()
        var values = p.givens.cells
        values[l2c7] = 2
        var notes = [UInt16](repeating: 0, count: 81)
        // Une case remplie (juste) ou donnée avec des notes résiduelles ne compte pas.
        notes[l2c7] = Sudoku.bit(5)
        notes[(0..<81).first { p.givens[$0] != 0 }!] = Sudoku.bit(p.solution[0] % 9 + 1)
        let hint = try #require(HintEngine.hint(values: values, notes: notes, solution: p.solution))
        #expect(hint.kind != .noteMistake)
    }
}

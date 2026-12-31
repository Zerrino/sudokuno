import Testing
@testable import SudokuKit

/// Indice « note fausse » (audit I5) : le bon chiffre effacé des notes d'une case.
@Suite("Indice : notes fausses")
struct HintNoteTests {
    /// Grille de l'audit. Depuis le Coach, le premier indice est le coup le plus simple : un singleton caché s'il y en a un.
    private func auditPuzzle() throws -> Puzzle {
        let code = try #require(PuzzleCode(string: "SKN1-M-0000-0000-00C1-SS"))
        return PuzzleFactory.make(code)
    }

    private let l2c7 = 1 * 9 + 6

    @Test func auditReproductionWithoutNotes() throws {
        let p = try auditPuzzle()
        let hint = try #require(HintEngine.hint(values: p.givens.cells, solution: p.solution))
        #expect(hint.kind == .placement)
        #expect(p.solution[hint.cell] == hint.digit)
        #expect(hint.technique == CoachSolver(p.givens).nextStep()?.tactic)
        #expect(hint.region.contains(hint.cell) && hint.focus.contains(hint.cell))
        // Notes vides : même résultat avec la nouvelle fonction.
        #expect(HintEngine.hint(values: p.givens.cells, notes: [UInt16](repeating: 0, count: 81), solution: p.solution) == hint)
    }

    /// Tous les indices d'une grille à chaînes, dans l'ordre : même suite que sur Android (NoteHintTest.kt).
    @Test func hintSequenceMatchesAndroid() throws {
        let grid = try #require(Grid(string: "9..31..8.....7...586.5.4..16.......2...84....3....7.....1...2...8....37..9.....18"))
        let solution = try #require(Solver.solutions(grid, limit: 2)?.first)
        var values = grid.cells, f = CoachTests.FNV(), count = 0
        while let h = HintEngine.hint(values: values, solution: solution) {
            #expect(solution[h.cell] == h.digit)
            f.add("\(h.cell)=\(h.digit):\(h.technique?.rawValue ?? "null"):\(h.supportingTechnique?.rawValue ?? "-"):\(h.region[0]).\(h.region[8]);")
            values[h.cell] = h.digit
            count += 1
        }
        #expect("\(count)-\(f.hex)" == "56-51a506e18357e3cc")
    }

    /// Une technique qui part des chiffres de départ ne sort que si l'indice les reçoit.
    @Test func hintsUseTheGivens() throws {
        let grid = try #require(Grid(string: "51.64......95.3.4..3.........1....3..2......43.71...56...7.1.9..8..2.3..1..3....5"))
        let solution = try #require(Solver.solutions(grid, limit: 2)?.first)
        func tactics(_ givens: Grid?) -> [Tactic] {
            var values = grid.cells, out: [Tactic] = []
            while let h = HintEngine.hint(values: values, givens: givens, solution: solution) {
                #expect(solution[h.cell] == h.digit)
                out += [h.technique, h.supportingTechnique].compactMap { $0 }
                values[h.cell] = h.digit
            }
            return out
        }
        let startOnly: Set<Tactic> = [.clueCover, .gurthSymmetry, .antiGurth, .reverseBug, .reverseBugLite]
        #expect(tactics(grid).contains(where: startOnly.contains))
        #expect(!tactics(nil).contains(where: startOnly.contains))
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
        #expect(hint == HintEngine.hint(values: p.givens.cells, solution: p.solution))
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

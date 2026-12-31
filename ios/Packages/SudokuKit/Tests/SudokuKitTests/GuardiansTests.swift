import Testing
@testable import SudokuKit

/// Règles des gardiens, essayées sur le motif impossible le plus fréquent : le rectangle unique.
@Suite("Coach : gardiens")
struct GuardiansTests {
    @Test func conclusionsAreTrueOnRealGrids() throws {
        var rng = SeededRandom(seed: 4242), hits = [0, 0, 0, 0, 0]
        for _ in 0..<150 {
            let (puzzle, solution) = Generator.minimalPuzzle(rng: &rng)
            var solver = CoachSolver(puzzle)
            while !solver.isSolved, let step = solver.nextStep(upTo: .aic) {
                if !step.tactic.isPlacement {
                    let board = CoachBoard(solver)
                    for r in board.openRectangles() {
                        for t in 1...4 {
                            guard let g = board.guardianResult(r.cells, Sudoku.bit(r.a) | Sudoku.bit(r.b), types: t...t) else { continue }
                            hits[t] += 1
                            #expect(g.type == t && !g.eliminations.isEmpty)
                            for e in g.eliminations {
                                #expect(solution[e.cell] != e.digit, "type \(t), \(puzzle.string)")
                                #expect(solver.candidates[e.cell] & Sudoku.bit(e.digit) != 0)
                            }
                        }
                    }
                }
                solver.apply(step)
            }
        }
        #expect(hits[1...].allSatisfy { $0 > 0 }, "sorties par type : \(hits[1...])")
    }

    /// Sans gardien, le motif serait complet : rien à conclure ici, la grille est fausse.
    @Test func noGuardianNoConclusion() throws {
        let board = CoachBoard(CoachSolver(Grid()))
        #expect(board.guardianResult([0, 1], Sudoku.allDigits) == nil)
    }
}

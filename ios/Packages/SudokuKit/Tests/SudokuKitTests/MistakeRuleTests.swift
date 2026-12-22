import Testing
@testable import SudokuKit

/// Score v4 : une case ne compte qu'une erreur tant qu'elle n'a pas reçu son chiffre juste (audit C11).
@Suite("Erreurs : une par case")
struct MistakeRuleTests {
    static let grid = Grid(string: GOLDEN_FACILE)!
    static let solution = Solver.solutions(grid, limit: 2)!.first!

    static func wrong(_ cell: Int, _ k: UInt8) -> UInt8 { (solution[cell] + k - 1) % 9 + 1 }

    @Test func counterCountsOneMistakePerCellUntilSolved() {
        let cell = (0..<81).first { Self.grid[$0] == 0 }!
        var c = MistakeCounter(solution: Self.solution)
        // Quatre chiffres faux d'affilée (dont un après effacement) : une seule erreur.
        let r1 = c.record(cell: cell, digit: Self.wrong(cell, 1))
        #expect(r1 == true)
        let r2 = c.record(cell: cell, digit: Self.wrong(cell, 2))
        #expect(r2 == false)
        let r3 = c.record(cell: cell, digit: 0)
        #expect(r3 == false)
        let r4 = c.record(cell: cell, digit: Self.wrong(cell, 3))
        #expect(r4 == false)
        let r5 = c.record(cell: cell, digit: Self.wrong(cell, 4))
        #expect(r5 == false)
        #expect(c.count == 1 && c.pendingCells == [cell])
        // Le bon chiffre résout la case ; un chiffre faux posé ensuite par-dessus est une nouvelle erreur.
        let r6 = c.record(cell: cell, digit: Self.solution[cell])
        #expect(r6 == false)
        #expect(c.pendingCells.isEmpty)
        let r7 = c.record(cell: cell, digit: Self.wrong(cell, 5))
        #expect(r7 == true)
        #expect(c.count == 2)
        // Validation : une case déjà comptée ne l'est pas deux fois.
        let r8 = c.markWrong(cell)
        #expect(r8 == false)
        let other = (0..<81).last { Self.grid[$0] == 0 }!
        let r9 = c.markWrong(other)
        #expect(r9 == true)
        #expect(c.count == 3)
        // Reprise d'une sauvegarde.
        let resumed = MistakeCounter(solution: Self.solution, count: c.count, pendingCells: c.pendingCells)
        #expect(resumed == c)
    }

    /// Coups logiques, un toutes les 20 s, avec deux cases jouées faux plusieurs fois :
    /// la 2e case reçoit 4 chiffres faux (un effacement au milieu) puis le bon ; la 4e reçoit un faux, le bon,
    /// un faux par-dessus, puis le bon. Chiffres faux posés : 6 ; erreurs comptées : 1 + 2 = 3.
    static func messyMoves() -> [ScoredMove] {
        var moves = ScoringTests.logicalMoves(grid, every: 20)
        let a = moves[1], b = moves[3]
        var out: [ScoredMove] = []
        for (i, m) in moves.enumerated() {
            if i == 1 {
                out += [1, 2].map { ScoredMove(cell: a.cell, digit: wrong(a.cell, $0), hint: false, time: m.time) }
                out.append(ScoredMove(cell: a.cell, digit: 0, hint: false, time: m.time))
                out += [3, 4].map { ScoredMove(cell: a.cell, digit: wrong(a.cell, $0), hint: false, time: m.time) }
            }
            if i == 3 {
                out.append(ScoredMove(cell: b.cell, digit: wrong(b.cell, 1), hint: false, time: m.time))
                out.append(m)
                out.append(ScoredMove(cell: b.cell, digit: wrong(b.cell, 2), hint: false, time: m.time))
            }
            out.append(m)
        }
        moves = out
        return moves
    }

    /// Valeurs de référence pour `CrossPlatformTest.mistakesPerCellMatchSwift` (Android) : erreurs comptées |
    /// total avec 6 erreurs annoncées (ancien décompte) | total avec 3 | total avec 0 (mode validation) | total avec 1 |
    /// déduits | chance.
    static func messySignature() -> String {
        let moves = messyMoves()
        let s6 = Scoring.score(givens: grid, solution: solution, level: .facile, moves: moves, mistakes: 6)
        let s3 = Scoring.score(givens: grid, solution: solution, level: .facile, moves: moves, mistakes: 3)
        let s0 = Scoring.score(givens: grid, solution: solution, level: .facile, moves: moves, mistakes: 0)
        let s1 = Scoring.score(givens: grid, solution: solution, level: .facile, moves: moves, mistakes: 1)
        return [Scoring.countedMistakes(solution: solution, moves: moves), s6.total, s3.total, s0.total, s1.total,
                s6.deduced, s6.guessed].map(String.init).joined(separator: "|")
    }

    @Test func scorePenalizesOneMistakePerCell() {
        let moves = Self.messyMoves()
        #expect(moves.filter { $0.digit != 0 && $0.digit != Self.solution[$0.cell] }.count == 6)
        #expect(Scoring.countedMistakes(solution: Self.solution, moves: moves) == 3)
        var tracker = ScoreTracker(givens: Self.grid, solution: Self.solution, level: .facile)
        for m in moves { tracker.record(m) }
        #expect(tracker.mistakes == 3)
        let clean = Scoring.score(givens: Self.grid, solution: Self.solution, level: .facile, moves: moves, mistakes: 0)
        // Ancien décompte (6 chiffres faux) : le moteur ne retire que 3 erreurs. Mode validation gagné : 0.
        let old = Scoring.score(givens: Self.grid, solution: Self.solution, level: .facile, moves: moves, mistakes: 6)
        #expect(old.total == clean.total - 3 * Scoring.mistakePenalty)
        #expect(old.version == 4 && Scoring.version == 4)
        let one = Scoring.score(givens: Self.grid, solution: Self.solution, level: .facile, moves: moves, mistakes: 1)
        #expect(one.total == clean.total - Scoring.mistakePenalty)
        // Le replay garde tous les coups : chaque chiffre faux reste jugé « erreur ».
        let verdicts = Scoring.analyze(givens: Self.grid, solution: Self.solution, level: .facile, moves: moves)
        #expect(verdicts.filter { $0.judgement == .mistake }.count == 6)
        print("MISTAKES", Self.messySignature())
    }
}

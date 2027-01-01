import Testing
@testable import SudokuKit

/// La note des nouvelles grilles (`PuzzleRating`). Banque complète, mesures et vérificateur : `tools/coach/niveaux`.
struct PuzzleRatingTests {
    /// Grille, note en dixièmes, technique la plus dure : deux grilles de la banque d'essai par niveau.
    /// Un écart ici veut dire que le Coach ou le barème a changé : augmenter `PuzzleRating.version`, puis refaire la banque.
    static let pinned: [(String, Int, String)] = [
        ("7...6...414.5.978.5.6....29.15...938.982.146.467...21.85....6.3.726.5.416...4...2", 16, "-"),
        (".5..7.8..237.......6423..1742138..6557..2..4898..6517234..5678.......631..8.9..5.", 12, "-"),
        ("7...6....1..5.978.5.6....2.......938..82.14..467.......5....6.3.726.5..1....4...2", 23, "-"),
        (".915......56.42...8.......26.21.....3.......7.....94.34.......5...43.67......512.", 28, "-"),
        ("..71..89.4..8......59.6....175......3...1...9......165....4.57......2..3.42..36..", 38, "lockedPair"),
        ("6.48.1........3.18.31......36..1......2...8......5..43......76.27.1........3.64.9", 33, "pointing"),
        ("78.3.91.2..56...3..3...1..........19.18...42.67..........2...9..9...52..3.28.4.61", 47, "xyWing"),
        ("...5.....1.48...6..72.3...5.6.3.4..7..8...1..5..6.9.4.3...6.28..4...86.1.....3...", 48, "wWing"),
        ("78.3.9..2..56...3..3...1..........19.18...42.67..........2...9..9...52..3..8.4.61", 54, "alignedPair"),
        ("....7..49....928..3.8....7.13....5....9...2....6....37.6....4.3..261....95..4....", 54, "aic"),
        (".51...42.4....5.1..7..3...5....49..1..8...3..1..67....2...9..4..1.2....9.94...57.", 62, "alignedTriple"),
        ("....3.6..94....5....31..8....7.83..4...7.1...8..49.7....1..62....9....56..8.1....", 61, "alignedTriple"),
    ]

    @Test func pinnedRatings() throws {
        for (s, tenths, hardest) in Self.pinned {
            let g = Grid(string: s)!
            let r = try #require(PuzzleRating(g, solution: Solver.solve(g)!))
            #expect(r.tenths == tenths)
            #expect(r.hardest?.rawValue ?? "-" == hardest)
            #expect(r.level.rawValue == tenths / 10 - 1)
            #expect(!r.usesLastResort)
        }
    }

    @Test func sameRatingForEveryPresentation() throws {
        var rng = SeededRandom(seed: 11)
        for (s, _, _) in Self.pinned {
            let g = Grid(string: s)!, sol = Solver.solve(g)!
            let base = try #require(PuzzleRating(g, solution: sol))
            let canon = PuzzleCanon.canonical(g, solution: sol)
            for _ in 0..<6 {
                let t = GridTransform(rng: &rng)
                let c = PuzzleCanon.canonical(t.apply(g), solution: t.apply(sol))
                #expect(c.puzzle == canon.puzzle && c.solution == canon.solution)
                #expect(PuzzleRating(t.apply(g), solution: t.apply(sol)) == base)
            }
        }
    }

    /// Une solution qui se superpose à elle-même a plusieurs présentations minimales : la grille départage.
    @Test func canonicalFormOfASymmetricSolution() {
        // Lignes décalées de 3 puis de 1 : cette solution a beaucoup de symétries.
        let sol = Grid(cells: (0..<81).map { (i: Int) -> UInt8 in
            let r = i / 9, c = i % 9
            return UInt8((r * 3 + r / 3 + c) % 9 + 1)
        })
        #expect(sol.isConsistent)
        var g = sol
        for i in [0, 4, 13, 22, 40, 41, 57, 63, 70, 80] { g[i] = 0 }
        let canon = PuzzleCanon.canonical(g, solution: sol)
        var rng = SeededRandom(seed: 3)
        for _ in 0..<40 {
            let t = GridTransform(rng: &rng)
            #expect(PuzzleCanon.canonical(t.apply(g), solution: t.apply(sol)).puzzle == canon.puzzle)
        }
    }

    @Test func variantKeepsSymmetryAndRating() throws {
        var rng = SeededRandom(seed: 5)
        for (s, tenths, _) in Self.pinned {
            let g = Grid(string: s)!, sol = Solver.solve(g)!
            #expect(PuzzleAnalysis.isSymmetric(g))
            var seen: Set<Grid> = []
            for _ in 0..<5 {
                let v = PuzzleVariant(rng: &rng)
                let p = v.apply(g), q = v.apply(sol)
                seen.insert(p)
                #expect(PuzzleAnalysis.isSymmetric(p))
                #expect(q.isConsistent && Solver.solutions(p)! == [q])
                #expect(PuzzleRating(p, solution: q)?.tenths == tenths)
            }
            #expect(seen.count == 5)
        }
    }

    /// Les deux premiers niveaux : jamais un coup qui demande de noter des candidats. Facile : pas même un singleton nu.
    @Test func firstTwoLevelsNeedNoNotes() {
        var rng = SeededRandom(seed: 8)
        var seen = [0, 0, 0]
        for _ in 0..<150 {
            let (g, sol) = Generator.minimalPuzzle(rng: &rng)
            let p = PuzzleProfile(g, solution: sol)
            let r = PuzzleRating(p)!
            #expect((r.tenths < 30) == p.passages.isEmpty)
            if r.tenths < 20 { #expect(!p.rounds.contains { $0.kind == .naked }) }
            seen[min(r.tenths / 10, 3) - 1] += 1
        }
        #expect(seen.allSatisfy { $0 > 5 })
    }

    /// Ni technique d'unicité, ni technique réservée aux fiches ; le dernier recours est signalé.
    @Test func neverNeedsUniquenessNorGuideOnlyTactics() {
        var lastResort = 0
        let reserved: Set<Tactic> = [.mutantJellyfish, .setEquivalence, .blossomLoop]
        for l in Legends.all.prefix(3) {
            let p = PuzzleProfile(l.givens, solution: Solver.solve(l.givens)!)
            let used = p.passages.flatMap(\.tactics)
            #expect(!used.contains { $0.needsUniqueness || reserved.contains($0) })
            let r = PuzzleRating(p)!
            #expect(r.level == .legende)
            #expect(r.usesLastResort == used.contains { $0 > .fourDigitPattern })
            if r.usesLastResort { lastResort += 1 }
        }
        #expect(lastResort > 0)
    }

    @Test func scaleIsMonotone() {
        let levels = Tactic.allCases.map { PuzzleRating.levelNumber($0) }
        #expect(levels == levels.sorted())
        #expect(Set(levels) == [1, 3, 4, 5, 6])
        for tier in 1...6 {
            let p = stride(from: 0.0, through: 400, by: 5).map { PuzzleRating.position($0, tier: tier) }
            #expect(p == p.sorted() && p.allSatisfy { (0..<1).contains($0) })
        }
    }

    /// Les frontières exactes : les déplacer change les niveaux de toute la banque.
    @Test func tierBoundaries() {
        let edges: [(Tactic, Int)] = [(.nakedSingle, 1), (.pointing, 3), (.almostLockedTriple, 3), (.xWing, 4), (.brokenWing, 4),
                                      (.hiddenQuad, 5), (.groupedAIC, 5), (.alsXYWing, 6), (.forcingNet, 6)]
        for (t, n) in edges { #expect(PuzzleRating.levelNumber(t) == n, "\(t)") }
    }

    /// Même courte, une grille qui demande un singleton nu n'est pas Facile ; ni une grille longue sans singleton nu.
    @Test func easyMeansNoNakedSingleAndLittleWork() throws {
        func rate(_ kind: PuzzleProfile.Round.Kind, rounds: Int, options: Int) throws -> Int {
            let r = PuzzleProfile.Round(kind: kind, placed: 1, options: options, empty: 40)
            return try #require(PuzzleRating(PuzzleProfile(givens: 41, rounds: Array(repeating: r, count: rounds), passages: [], reveals: 0))).tenths
        }
        #expect(try rate(.box, rounds: 4, options: 9) < 20)
        #expect(try rate(.line, rounds: 4, options: 9) < 20)
        #expect(try (20..<30).contains(rate(.naked, rounds: 1, options: 9)))
        #expect(try (20..<30).contains(rate(.box, rounds: 16, options: 9)))
        // Moins de chiffres trouvables à la fois : note plus haute.
        #expect(try rate(.line, rounds: 10, options: 1) > rate(.line, rounds: 10, options: 6))
    }

    /// Une grille dont le Coach doit révéler un chiffre n'est pas notée.
    @Test func incompleteSolutionHasNoRating() {
        let empty = PuzzleProfile(givens: 30, rounds: [], passages: [], reveals: 1)
        #expect(PuzzleRating(empty) == nil)
    }
}

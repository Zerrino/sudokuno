import Testing
@testable import SudokuKit

/// Lot Exocets : cibles alignées, une cible, Senior, double. Les contrôles ne lisent que la solution et des listes ordinaires.
@Suite("Coach : Exocets")
struct ExocetsTests {
    static let lot: [Tactic] = [.alignedExocet, .singleTargetExocet, .seniorExocet, .doubleExocet]
    static let forms: [[ExocetForm]] = [[.diagonal], [.aligned], [.stacked], [.single], [.senior], [.double]]

    static let seeds: [(Tactic, String)] = [
        (.alignedExocet, "000000000000493027900007400053700000100030006000009780007300002490586000000000000"),
        (.alignedExocet, "000000620706030009040609710008400000100000007000008400052806030800090504061000000"),
        (.alignedExocet, "007038000020000040090700300000005001001280003008070600006590002100000970950000000"),
        (.alignedExocet, "900000061000046200000019000016000023800070006530000980000150000008430000340000007"),
        (.singleTargetExocet, "001000070390000800800100900009300700000042060200000004003700600000010050050006007"),
        (.singleTargetExocet, "000000031904000000000508209609300040005010800040005602106207000000000106530000000"),
        (.singleTargetExocet, "000070040000040100100002000050030900900000024000000300030800090805204006690001000"),
        (.seniorExocet, "007000098600900700500000600000030040020001009006500000000004010000020003008700900"),
        (.seniorExocet, "000000000001902060000006790902000600370000950005000004140003005709024000000800000"),
        (.seniorExocet, "000004025901003740000000000600070490000930510008000000003000102400702000000000000"),
        (.doubleExocet, "090000030200000000003010907006000000000060370000108006008030001007080003000400050"),
        (.doubleExocet, "002030000000000300730009005000005600590800003061090000000008040000007800870050006"),
        (.doubleExocet, "001000096000100000570000100007980600006700500400000030005608900000020000000001000"),
        (.doubleExocet, "100000080007100006090000050005600007001704005000000340570200000000000002002061000"),
    ]

    /// Les états sans singleton d'une grille, jusqu'aux poissons simples.
    static func states(_ text: String) throws -> (solution: Grid, states: [CoachSolver]) {
        let grid = try #require(Grid(string: text)), solution = try #require(Solver.solutions(grid, limit: 2)?.first)
        var s = CoachSolver(grid), out: [CoachSolver] = []
        for _ in 0..<8 {
            while let q = s.nextStep(upTo: .nakedSingle) { s.apply(q) }
            if s.isSolved { break }
            out.append(s)
            guard let st = s.nextStep(upTo: .xWing) else { break }
            s.apply(st)
        }
        return (solution, out)
    }

    /// Les règles sorties, forme par forme, et le nombre d'états contrôlés.
    struct Tally { var rules: [String: Int] = [:]; var states = 0 }

    /// Les cas d'un Exocet simple, refaits à la main : un chiffre par cible, trois places réelles pour chacun, le bloc du miroir.
    static func byHand(_ s: CoachSolver, _ r: ExocetReading) -> [UInt16] {
        let e = r.parts[0]
        func may(_ c: Int, _ d: UInt8) -> Bool { s.values[c] == d || s.candidates[c] & 1 << UInt16(d - 1) != 0 }
        func apart(_ a: Int, _ b: Int) -> Bool { a != b && !Sudoku.peers[a].contains(b) }
        let followed = e.columns.map { k in (0..<9).map { e.at($0, k) } }, near = e.mates + e.targets.filter(e.inBand)
        let bandCells = (0..<81).filter { e.inBand($0) }
        /// d dans la cible t : une place par colonne, dans S ou en t ; et une place dans chaque bloc de la bande.
        func fits(_ d: UInt8, _ t: Int?) -> Bool {
            let open = followed.map { col in col.filter { c in c == t || may(c, d) && !e.inBand(c) && !e.targets.contains(c) } }
            if let t { guard may(t, d) else { return false } }
            guard open[0].contains(where: { a in open[1].contains { b in apart(a, b) && open[2].contains { c in apart(a, c) && apart(b, c) && (t == nil || [a, b, c].contains(t!)) } } }) else { return false }
            guard let t, e.inBand(t) else { return true }
            return bandCells.contains { c in may(c, d) && apart(c, t) && Sudoku.box(c) != Sudoku.box(t) && e.base.allSatisfy { apart(c, $0) } && Sudoku.box(c) != Sudoku.box(e.base[0]) && !near.contains(c) }
        }
        var out = [UInt16](repeating: 0, count: 4)
        for x in UInt8(1)...9 where may(e.base[0], x) { for y in UInt8(1)...9 where y != x && may(e.base[1], y) {
            for (p, q) in [(x, y), (y, x)] {
                if let w = e.wild { guard q == w, fits(p, e.targets[0]), fits(q, nil) else { continue } }
                else { guard fits(p, e.targets[0]), fits(q, e.targets[1]) else { continue }; out[1] |= Sudoku.bit(q) }
                out[0] |= Sudoku.bit(p); out[2] |= Sudoku.bit(x); out[3] |= Sudoku.bit(y)
            }
        } }
        return out
    }

    static func check(_ s: CoachSolver, _ solution: Grid, _ tally: inout Tally) {
        tally.states += 1
        let b = CoachBoard(s)
        for f in forms { for r in b.exocetReadings(f) {
            // Le lemme : les cibles prennent les chiffres de la base.
            for e in r.parts {
                let base = Set(e.base.map { solution[$0] }), targets = Set(e.targets.map { solution[$0] })
                if let w = e.wild { #expect(base.contains(w) && !targets.contains(w) && targets.isSubset(of: base), "\(r.form)") } else { #expect(base == targets, "\(r.form)") }
            }
            for e in r.parts { #expect((3...4).contains(e.mask.nonzeroBitCount)) }
            if r.form != .double {
                let hand = byHand(s, r)
                #expect(r.inTarget == Array(hand[..<r.targets.count]) && r.inBase == Array(hand[2...]), "\(r.form) : cas possibles")
            }
            if r.form == .double { #expect(Set(r.base.map { solution[$0] }).count == 4) }
            for h in b.exocetHits(r) {
                tally.rules["\(r.form).\(h.rule)", default: 0] += 1
                for x in h.refs { #expect(solution[x.cell] != x.digit && s.candidates[x.cell] & 1 << UInt16(x.digit - 1) != 0, "\(r.form).\(h.rule)") }
            }
        } }
    }

    // MARK: - Exemples publiés

    /// https://www.sudokuwiki.org/Double_Exocet : 8 retiré de D9 ; 2, 4, 5, 9 retirés de D1, D2, E9 et F5.
    @Test func sudokuWikiDouble() throws {
        let s = try #require(try Self.states(Self.seeds[10].1).states.first)
        let step = try #require(s.step(using: .doubleExocet))
        #expect(step.eliminations.contains(CandidateRef(cell: 35, digit: 8)))
        for c in [27, 28, 44, 49] { for d in [UInt8(2), 4, 5, 9] where s.candidates[c] & Sudoku.bit(d) != 0 {
            #expect(step.eliminations.contains(CandidateRef(cell: c, digit: d)), "\(c) \(d)")
        } }
    }

    /// Compendium, pièce 12 : « (6)r1c12 true => r1c459, r2c34, r3c23 <> 6 ».
    @Test func birdSingleTarget() throws {
        let s = try #require(try Self.states(Self.seeds[4].1).states.first)
        let step = try #require(s.step(using: .singleTargetExocet))
        for c in [3, 4, 8, 11, 12, 19, 20] { #expect(step.eliminations.contains(CandidateRef(cell: c, digit: 6)), "\(c)") }
        #expect(step.eliminations.allSatisfy { $0.digit == 6 })
    }

    /// Compendium, pièce 14 : « (1234)Senior Exocet:r1c12,r3c4,r6c7 => r3c4, r6c7 <> 8 ».
    @Test func blueSenior() throws {
        let s = try #require(try Self.states(Self.seeds[7].1).states.first)
        let step = try #require(s.step(using: .seniorExocet))
        #expect(step.eliminations == [CandidateRef(cell: 21, digit: 8), CandidateRef(cell: 51, digit: 8)])
    }

    @Test func everySeedShowsItsTactic() throws {
        for (t, g) in Self.seeds {
            let (solution, states) = try Self.states(g)
            let steps = states.compactMap { $0.step(using: t) }
            #expect(!steps.isEmpty, "\(t) \(g)")
            for x in steps { #expect(x.tactic == t && x.eliminations.allSatisfy { solution[$0.cell] != $0.digit }) }
        }
    }

    // MARK: - Règles

    /// La condition de Hall contre tous les choix possibles, et `allows` contre une vérification case par case.
    @Test func placementsMatchBruteForce() throws {
        var rng = SeededRandom(seed: 77)
        func random(_ p: UInt64) -> UInt16 { (0..<9).reduce(UInt16(0)) { m, l in rng.next() % 100 < p ? m | 1 << UInt16(l) : m } }
        let e = Exocet(turned: false, line: 0, columns: [2, 3, 6], base: [0, 1], mask: 0, targets: [], mates: [], form: .diagonal, wild: nil, rest: [])
        for i in 0..<3000 {
            let m = [random(UInt64(5 + i % 30)), random(UInt64(5 + i % 25)), random(UInt64(5 + i % 35))]
            var triples: [[Int]] = []
            for a in 0..<9 where m[0] & 1 << UInt16(a) != 0 { for b in 0..<9 where b != a && m[1] & 1 << UInt16(b) != 0 {
                for c in 0..<9 where c != a && c != b && m[2] & 1 << UInt16(c) != 0 { triples.append([a * 9 + 2, b * 9 + 3, c * 9 + 6]) }
            } }
            #expect(Exocet.complete(m) == !triples.isEmpty)
            let x = Int(rng.next() % 81)
            #expect(e.allows(x, m) == triples.contains { t in t.contains(x) || (!t.contains { $0 % 9 == x % 9 } && t.allSatisfy { !Sudoku.peers[x].contains($0) }) })
        }
    }

    /// Grilles réelles : graines du lot et grilles minimales tirées au hasard.
    @Test func trueOnRealGrids() throws {
        var tally = Tally()
        for (_, g) in Self.seeds { let (solution, states) = try Self.states(g); for s in states { Self.check(s, solution, &tally) } }
        var rng = SeededRandom(seed: 909)
        #if DEBUG
        let count = 20
        #else
        let count = 600
        #endif
        for _ in 0..<count {
            let (puzzle, solution) = Generator.minimalPuzzle(rng: &rng)
            for s in try Self.states(puzzle.string).states { Self.check(s, solution, &tally) }
        }
        #expect(tally.rules.count >= 12, "\(tally.states) états, \(tally.rules)")
    }

    /// États artificiels : une grille pleine, des cases vidées, la solution toujours candidate, d'autres chiffres au hasard.
    /// Toutes les règles de toutes les formes doivent sortir, et aucune ne doit exclure la solution.
    @Test func trueOnArtificialStates() throws {
        var rng = SeededRandom(seed: 31), tally = Tally()
        func coin(_ p: UInt64) -> Bool { rng.next() % 100 < p }
        func pick(_ n: Int) -> Int { Int(rng.next() % UInt64(n)) }
        #if DEBUG
        let count = 300
        #else
        let count = 6000
        #endif
        let pool = (0..<40).map { _ in Generator.minimalPuzzle(rng: &rng).1 }
        var made = 0
        while made < count {
            let sol = pool[pick(pool.count)], turned = coin(50), double = made % 2 == 0
            func at(_ l: Int, _ k: Int) -> Int { turned ? k * 9 + l : l * 9 + k }
            let l1 = pick(9), band = l1 / 3, l2 = band * 3 + (l1 + 1 + pick(2)) % 3, l3 = band * 9 + 3 - l1 - l2
            let b1 = pick(3), b2 = (b1 + 1 + pick(2)) % 3, k = [b1 * 3 + pick(3), b2 * 3 + pick(3), (3 - b1 - b2) * 3 + pick(3)]
            let x1 = (0..<3).map { b1 * 3 + $0 }.filter { $0 != k[0] }.map { at(l1, $0) }, x2 = (0..<3).map { b2 * 3 + $0 }.filter { $0 != k[1] }.map { at(l2, $0) }
            var digits = (x1 + (double ? x2 : [])).reduce(UInt16(0)) { $0 | Sudoku.bit(sol[$1]) }
            let near1 = [at(l2, k[1]), at(l3, k[1]), at(l2, k[2])], near2 = [at(l1, k[0]), at(l3, k[0]), at(l1, k[2])]
            if double {
                func good(_ n: [Int]) -> Bool { n.filter { digits & Sudoku.bit(sol[$0]) != 0 }.count == 2 }
                // Une fois sur quatre, un piège : les deux bases ont un chiffre commun et partagent la cible qui le porte.
                let shared = at(l3, k[2])
                if made % 8 == 0 {
                    guard digits.nonzeroBitCount == 3, digits & Sudoku.bit(sol[shared]) != 0, good(near1 + [shared]), good(near2 + [shared]) else { continue }
                    // Le quatrième chiffre, faux dans les deux bases, doit pouvoir éviter les cibles : seules ces deux cases le permettent.
                    digits |= Sudoku.bit(sol[coin(50) ? at(l2, k[0]) : at(l1, k[1])])
                    guard digits.nonzeroBitCount == 4, good(near1 + [shared]), good(near2 + [shared]) else { continue }
                } else {
                    guard digits.nonzeroBitCount == 4, digits & Sudoku.bit(sol[shared]) == 0, good(near1), good(near2) else { continue }
                }
            } else { while digits.nonzeroBitCount < 4 { digits |= Sudoku.bit(UInt8(pick(9) + 1)) } }
            made += 1
            let hole = UInt64(45 + pick(45)), keep = UInt64(10 + pick(70)), thin = UInt64(50 + pick(50))
            var v = [UInt8](repeating: 0, count: 81)
            for c in 0..<81 where !coin(hole) { v[c] = sol[c] }
            for x in x1 + (double ? x2 : []) { v[x] = 0 }
            if double { for x in near1 + near2 + [at(l3, k[2])] where digits & Sudoku.bit(sol[x]) != 0 { v[x] = 0 } }
            var c = CoachSolver(values: v, givens: nil, uniqueness: false).candidates
            let band4 = Set(near1 + near2 + [at(l3, k[2])])
            for x in 0..<81 where v[x] == 0 {
                let own = Sudoku.bit(sol[x])
                if x1.contains(x) || double && x2.contains(x) { c[x] &= digits | own; for d in Sudoku.digits(c[x]) where d != sol[x] && coin(20) { c[x] &= ~Sudoku.bit(d) }; continue }
                if double, band4.contains(x) { c[x] &= digits & own == 0 ? ~digits : .max } else if double, k.contains(turned ? x / 9 : x % 9), coin(thin) { c[x] &= ~digits | own }
                for d in Sudoku.digits(c[x]) where d != sol[x] && !coin(keep) { c[x] &= ~Sudoku.bit(d) }
            }
            let state = CoachSolver(values: v, candidates: c, givens: nil, uniqueness: false)
            Self.check(state, sol, &tally)
            for tactic in Self.lot { if let x = state.step(using: tactic) { try CoachTests.check(x, state, sol) } }
        }
        #if !DEBUG
        for f in ExocetForm.allCases { for r in ExocetRule.allCases where (r == .targetWild) == (f == .single) || r != .targetWild {
            #expect(tally.rules["\(f).\(r)", default: 0] > 0, "règle jamais sortie : \(f).\(r)")
        } }
        #endif
    }

    /// La forme diagonale redonne exactement les retraits de `exocet()`, hors miroirs et hors motif que l'ancien ne cherche pas.
    @Test func diagonalAgreesWithExocet() throws {
        let old: Set<ExocetRule> = [.targetOutsider, .targetCrossing, .targetMirror, .targetPairing, .baseGone, .basePairing]
        var hits = 0
        for (_, g) in Self.seeds { for s in try Self.states(g).states {
            let b = CoachBoard(s)
            let mine = b.exocetReadings([.diagonal]).map { Set(b.exocetHits($0).filter { old.contains($0.rule) }.flatMap(\.refs)) }.filter { !$0.isEmpty }
            if let x = b.juniorExocetWitness() { hits += 1; #expect(mine.contains(Set(x.eliminations))) } else { #expect(mine.isEmpty) }
        } }
        #expect(hits > 0)
    }

    // MARK: - Presque-motifs : une condition en moins, et le motif n'est plus là

    static func has(_ s: CoachSolver, _ c: [UInt16], _ r: ExocetReading, values: [UInt8]? = nil) -> Bool {
        CoachBoard(CoachSolver(values: values ?? s.values, candidates: c, givens: nil)).exocetReadings([r.form]).contains { $0.base == r.base && $0.targets == r.targets }
    }

    /// Les motifs utiles des graines, avec leur état.
    static func patterns(_ form: ExocetForm) throws -> [(CoachSolver, ExocetReading)] {
        try seeds.flatMap { try states($0.1).states }.flatMap { s in CoachBoard(s).exocetReadings([form]).map { (s, $0) } }
    }

    @Test(arguments: [ExocetForm.aligned, .stacked, .single, .senior, .double]) func nearMisses(_ form: ExocetForm) throws {
        var tried = [0, 0, 0, 0]
        let all = try Self.patterns(form)
        #expect(!all.isEmpty)
        for (s, r) in all {
            #expect(Self.has(s, s.candidates, r))
            let digits = Sudoku.digits(r.mask), e = r.parts[0]
            // Une compagne qui peut avoir un chiffre de la base, ou qui l'a déjà.
            for m in e.mates { for d in Sudoku.digits(e.mask) {
                var c = s.candidates, v = s.values; tried[0] += 1
                if v[m] == 0 { c[m] |= Sudoku.bit(d) } else { v[m] = d }
                #expect(!Self.has(s, c, r, values: v), "compagne \(m) \(d)")
            } }
            // Un chiffre qui tient trois fois hors des cibles (un second, pour l'Exocet à une cible).
            for d in digits where d != e.wild {
                var c = s.candidates
                let cells = e.columns.flatMap { k in (0..<9).map { e.at($0, k) } }.filter { !e.inBand($0) && s.values[$0] == 0 && !r.targets.contains($0) }
                for x in cells { c[x] |= Sudoku.bit(d) }
                let lines = e.columns.map { k in cells.filter { e.column(of: $0) == k }.reduce(UInt16(0)) { $0 | 1 << UInt16(e.line(of: $1)) } }
                guard Exocet.complete(lines) else { continue }
                tried[1] += 1
                #expect(!Self.has(s, c, r), "condition C, \(d)")
            }
            // Cinq chiffres dans la base, ou dans les deux bases.
            var c = s.candidates
            for d in UInt8(1)...9 where r.base.reduce(UInt16(0), { $0 | c[$1] }).nonzeroBitCount < 5 { c[r.base[0]] |= Sudoku.bit(d) }
            tried[2] += 1
            #expect(!Self.has(s, c, r), "cinq chiffres")
            // Une case de base ou une cible déjà remplie.
            for x in r.base + r.targets {
                var v = s.values; v[x] = 9; tried[3] += 1
                #expect(!CoachBoard(CoachSolver(values: v, candidates: s.candidates, givens: nil)).exocetReadings([form]).contains { $0.base == r.base && $0.targets == r.targets })
            }
        }
        #expect(tried.allSatisfy { $0 > 0 }, "\(tried)")
    }

    /// Le compte hors des trois blocs ne reprend ni une cible, ni la bande.
    @Test func restLeavesTargetsOut() throws {
        for form in [ExocetForm.aligned, .stacked, .single, .senior, .double] { for (s, r) in try Self.patterns(form) { for e in r.parts {
            for d in Sudoku.digits(e.mask) { for (j, k) in e.columns.enumerated() { for l in 0..<9 {
                let c = e.at(l, k), may = s.values[c] == d || s.candidates[c] & Sudoku.bit(d) != 0
                #expect((e.rest[Int(d)][j] & 1 << UInt16(l) != 0) == (may && !e.inBand(c) && !e.targets.contains(c)))
            } } }
        } } }
    }

    /// Un double exige que les cibles de la première base voient la seconde : c'est ce qui rend les bases différentes.
    @Test func doubleTargetsSeeTheOtherBase() throws {
        for (_, r) in try Self.patterns(.double) {
            #expect(r.parts[0].columnUnits == r.parts[1].columnUnits)
            for t in r.parts[0].targets { for b in r.parts[1].base { #expect(Sudoku.peers[t].contains(b)) } }
            #expect(Set(r.targets).count == 4 && Set(r.base).count == 4)
        }
    }

    /// Deux Exocets de quatre chiffres qui partagent une cible : le chiffre de cette cible est dans les DEUX bases, et la
    /// règle du double serait fausse (elle retirerait un 8 juste). Les cibles doivent voir l'autre base.
    @Test func sharedTargetIsNotADouble() throws {
        let values = "002005003000000500001000020007040000000000000000000010000000000000400006000060000".map { UInt8(String($0))! }
        let candidates: [UInt16] = [72, 72, 0, 257, 192, 0, 416, 424, 0, 228, 456, 416, 226, 67, 133, 0, 168, 65, 84, 208, 0, 416, 320, 392, 96, 0, 448, 7, 274, 0, 16, 0, 163,
                                    4, 32, 2, 132, 291, 20, 305, 1, 353, 78, 80, 202, 18, 184, 56, 66, 148, 6, 384, 0, 322, 6, 176, 156, 214, 84, 129, 267, 468, 11, 80, 149,
                                    16, 0, 7, 320, 327, 128, 0, 272, 265, 12, 148, 0, 68, 2, 212, 16]
        let board = CoachBoard(CoachSolver(values: values, candidates: candidates, givens: nil, uniqueness: false))
        let singles = board.exocetReadings([.diagonal, .aligned, .stacked])
        #expect(singles.contains { a in singles.contains { b in a.base != b.base && a.targets.contains(where: b.targets.contains) } })
        #expect(board.exocetReadings([.double]).isEmpty)
    }

    // MARK: - Texte

    @Test func sentencesAreClean() throws {
        var seen = Set<Tactic>()
        for (t, g) in Self.seeds { for s in try Self.states(g).states {
            guard let x = s.step(using: t) else { continue }
            seen.insert(t)
            #expect(x.beats.first?.role == .look && x.beats.last?.role == .conclude && Set(x.eliminations).count == x.eliminations.count)
            for b in x.beats {
                #expect(!b.lines.isEmpty)
                for l in b.lines {
                    #expect(!l.key.contains("colonne") && !l.key.contains(" ligne"), "\(l.key)")
                    for i in 0..<9 { #expect(l.key.contains("%\(i + 1)$@") == (i < l.args.count), "\(l.key)") }
                    for a in l.args { switch a { case .cells(let c): #expect(!c.isEmpty); case .digits(let d): #expect(!d.isEmpty); default: break } }
                }
                for p in b.paint.on + b.paint.off + b.paint.excluded { #expect(s.candidates[p.cell] & Sudoku.bit(p.digit) != 0) }
                #expect(b.paint.excluded.allSatisfy(x.eliminations.contains))
            }
            CoachTests.checkPictures(x, s.candidates)
            // Chaque retrait est montré une fois, dans le temps qui l'explique.
            let shown = x.beats.flatMap(\.paint.excluded)
            #expect(shown.count == x.eliminations.count && Set(shown) == Set(x.eliminations))
        } }
        #expect(seen.count == 4)
    }
}

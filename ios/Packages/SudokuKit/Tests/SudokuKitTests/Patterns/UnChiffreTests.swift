import Testing
@testable import SudokuKit

/// Lot UnChiffre : aile brisée et gabarits à un chiffre. Le témoin est dans `DigitWitness.swift`.
@Suite("Coach : un seul chiffre")
struct UnChiffreTests {
    static func has(_ s: CoachSolver, _ c: Int, _ d: UInt8) -> Bool { s.values[c] == 0 && (s.candidates[c] >> UInt16(d - 1)) & 1 == 1 }
    static func spots(_ s: CoachSolver, _ d: UInt8) -> Set<Int> { Set((0..<81).filter { has(s, $0, d) }) }
    static func zone(_ u: Int) -> Set<Int> { Set(Sudoku.units[u]) }
    static func seen(_ c: Int) -> Set<Int> { Set((0..<81).filter { x in x != c && Sudoku.units.contains { $0.contains(x) && $0.contains(c) } }) }

    /// Grille vide où le 1 n'est possible que dans ces cases.
    static func only(_ cells: [Int]) -> CoachSolver {
        CoachSolver(values: [UInt8](repeating: 0, count: 81), candidates: (0..<81).map { cells.contains($0) ? 0x1FF : 0x1FE }, givens: nil)
    }

    static func only3(_ cells: [Int]) -> CoachSolver {
        CoachSolver(values: [UInt8](repeating: 0, count: 81), candidates: (0..<81).map { cells.contains($0) ? 0x1FF : 0x1FB }, givens: nil)
    }

    // MARK: - Exemples publiés

    /// Les trois exemples de https://www.sudokuwiki.org/Guardians.
    @Test func wikiGuardians() throws {
        func all(_ s: CoachSolver) -> [CoachStep] { AilesTests.all(s, .brokenWing) }
        func plain(_ g: String) throws -> CoachSolver { CoachSolver(try #require(Grid(string: g))) }
        // 1 : boucle E7 E5 G5 G9 D9, un seul gardien, D7, dans le bloc 6. L'état de la figure est retrouvé en chemin.
        var one = try plain("138257694009148007742963100076591040904700001021084970005409710297015400413870509"), found = false
        while !one.isSolved, !found {
            let step = one.step(using: .brokenWing)
            found = step.map { Set($0.overview.cells) == [42, 40, 58, 62, 35] && $0.placements == [Placement(cell: 33, digit: 3)] } ?? false
            guard let next = one.nextStep(upTo: .xyzWing) ?? step else { break }
            one.apply(next)
        }
        #expect(found || Self.only3([42, 40, 58, 62, 35, 33]).step(using: .brokenWing)?.placements == [Placement(cell: 33, digit: 3)])
        print("figure 1 de sudokuwiki retrouvée en chemin :", found)
        // 2 : gardiens G1 et H7, le 7 sort de G7.
        let two = all(try plain("103896520020753010090214063010569382200437195030182070002945031350621040001378250"))
        #expect(two.contains { $0.eliminations.contains(CandidateRef(cell: 60, digit: 7)) }, "\(two.map { ($0.overview.cells, $0.eliminations, $0.placements) })")
        // 3 : gardiens C4 et G6, le 1 sort de G4, une case de la boucle.
        let three = all(try AilesTests.wiki("S9B0l078i05cacb4d037o0882042d9e03060z9w0l038y3he2e34d4a9w044i0136023mcyb603070603087u7u05020109024i03012q5u06041yb6071n5q570l7u1w1u0402093m37030z081y01b61m5q027u071u"))
        #expect(three.contains { $0.eliminations.contains(CandidateRef(cell: 57, digit: 1)) }, "\(three.map { ($0.overview.cells, $0.eliminations, $0.placements) })")
    }

    /// Les 18 cas de HoDoKu (reglib-1.3.txt) : 1201 = cases certaines, 1202 = places à retirer. HoDoKu croise en plus les
    /// gabarits de chiffres différents : ses listes contiennent les nôtres, et sont identiques quand un chiffre suffit.
    static let hodoku = """
    :1201:9:..5.+4163+223+17+6.+4..+6.452+3+8+71.6.........86.71.........6.4...159+2+6.....6+543.564..7+1+8:::914 929 932 943 958 966 981 995:
    :1201:8:...3+289....9.71..+3..3+9.+42.791..8+3.+7+2.5..+9..3.....4..964.2+8.+73.....23.7....54.9.+2.:612 413 622 822 527 827 654 862 564 188 888 189 889 191 691 891 692 892::899:
    :1201:7:....7..1.......673..8..5......51..461..7.6..926..94......8..7..712.......4..2....:::732 743 769 796:
    :1201:6:9.471.8......2..59.6............3..87.6.9.5.23..2............4.49..8......7.369.1:::618 624 645 667 671 689:
    :1201:5:..2...7.5.534.79..9.732.6.........5.5...9...2.2.........5.492.8..86.359.7.9...1..:::536 564 595:
    :1201:4:137.5.........36..5......3.9..8....3..6.2.4..8....4..1.7......9..85.........4.517:::419 424 433 442 478 481:
    :1201:3:.62...5.....9752......6.849...8.26....4.5.9....16.4...295.1......3426.....6...12.:::314 328 331 345 352 367 376 399:
    :1201:2:69..8...........1.3....98.28.....47...68473...34.....82.76....3.6...........9..54:::214 222 243 258 265 287 296:
    :1201:1:.5784...2.8.6..5..4..1..6..36.......................47..1..6..5..9..7.6.7...1348.:::118 121 149 156 162 187:
    :1202:9:..5.+4163+223+17+6.+4..+6.452+3+8+71.6.........86.71.........6.4...159+2+6.....6+543.564..7+1+8::911 912 926 928 941 944 945 946 948 949 951 952 955 959 961 962 963 964 965 969 982 983 984 985 991 996::
    :1202:8:9.471.8......2..59.6............3..87.6.9.5.23..2............4.49..8......7.369.1::821 822 823 824 833 834 836 852 856 863 866 871 872 891 892::
    :1202:7:137.5.........36..5......3.9..8....3..6.2.4..8....4..1.7......9..85.........4.517::724 725 735 736 737 746 747 748 754 756 758 764 765 768 785::
    :1202:6:...3+289....9.71..+3..3+9.+42.791..8+3.+7+2.5..+9..3.....4..964.2+8.+73.....23.7....54.9.+2.:612 413 622 822 527 827 654 862 564 188 888 189 889 191 691 891 692 892:627 678 683 688 695::
    :1202:5:65+17..+934+2....46+1....+61..281+2...7+48...7...2+9..9.4....173+4.5.+8+6+2+9+128+4+6...86+5+2+73+149:323 825 856 363 365 566:554 559 589::
    :1202:4:.62...5.....9752......6.849...8.26....4.5.9....16.4...295.1......3426.....6...12.::411 422 479 491 499::
    :1202:3:....7..1.......673..8..5......51..461..7.6..926..94......8..7..712.......4..2....::312 314 332 334 341 342 343 346 353 355 357 358 363 367 368 372 376 384 385 387 391 394 396 397::
    :1202:2:9.+65+8.7+12+7...6+9+85+4.+58+1.+739+68726...+4...+5+8.....+6....5283+167.+5.9.+8.8.+91+6...5.9..8..1:152 355 755 356 494 495 798:295::
    :1202:1:..2...7.5.534.79..9.732.6.........5.5...9...2.2.........5.492.8..86.359.7.9...1..::111 112 114 115 118 121 125 128 136 138 139 141 142 143 145 146 149 152 153 154 156 161 164 165 166 168 169 172 174 181 182::
    """
    @Test func hodokuTemplates() throws {
        var checked = 0, same = 0
        for line in Self.hodoku.split(separator: "\n") {
            let f = line.split(separator: ":", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
            let d = try #require(UInt8(f[2]))
            func refs(_ t: String) -> [CandidateRef] { t.split(separator: " ").map { let n = Int($0)!; return CandidateRef(cell: (n / 10 % 10 - 1) * 9 + n % 10 - 1, digit: UInt8(n / 100)) } }
            var s = CoachSolver(try #require(Grid(string: f[3].filter { $0 != "+" })))
            var c = s.candidates
            for r in refs(f[4]) { c[r.cell] &= ~Sudoku.bit(r.digit) }
            s = CoachSolver(values: s.values, candidates: c, givens: nil)
            let p = CoachBoard(s).digitPatterns(d)
            let mine = f[1] == "1201" ? Set(p.certain.cells) : Self.spots(s, d).subtracting(p.possible.cells), published = Set(refs(f[f[1] == "1201" ? 6 : 5]).map(\.cell))
            #expect(mine.isSubset(of: published), "\(line)")
            checked += 1
            if mine == published { same += 1 }
        }
        #expect(checked == 18 && same == 4)
    }

    /// https://www.sudokuwiki.org/Pattern_Overlay, « Rule 1 example » : le 4 sort de B5.
    @Test func wikiOverlay() throws {
        let s = try AilesTests.wiki("S9B9g2c05033f7v083g1gd206d6022ybe2m012y012g626i3m622m3o096a6a012y0902060c6ib86ccy0f0c2y2j6i4b0f040301082q020i2q046b6q6a2s6b0i6s036a096q6231032j701g5y5z020i2j06056263")
        #expect(!CoachBoard(s).digitPatterns(4).possible.contains(13))
        #expect(AilesTests.all(s, .digitTemplates).contains { $0.eliminations.contains(CandidateRef(cell: 13, digit: 4)) })
    }

    // MARK: - Un presque-motif par condition

    /// Boucle L1C1, L1C5, L5C5, L5C2, L3C2 : ligne 1, colonne 5, ligne 5, colonne 2, bloc 1.
    @Test func brokenWingNeedsEachCondition() throws {
        let loop = [0, 4, 40, 37, 19]
        func t(_ cells: [Int]) -> CoachStep? { Self.only(cells).step(using: .brokenWing) }
        let one = try #require(t(loop + [11])) // L2C3 : seul gardien
        #expect(one.placements == [Placement(cell: 11, digit: 1)] && one.eliminations.isEmpty && Set(one.overview.cells) == Set(loop))
        // Deux gardiens, L2C3 et L1C9 : plus de placement ; les cases qui les voient tous les deux perdent le 1, boucle comprise.
        let two = try #require(t(loop + [11, 8, 16]))
        #expect(two.placements.isEmpty && Set(two.eliminations.map(\.cell)) == [0, 16])
        // Un gardien ailleurs, en L5C8 : aucune place ne voit les deux, ou les trois.
        #expect(t(loop + [11, 43]) == nil)
        #expect(t(loop + [11, 8, 44]) == nil)
        // Une vue de moins : L4C2 ne voit plus L1C1.
        #expect(t([0, 4, 40, 37, 28, 11]) == nil)
        // Boucle paire : quatre et six cases, avec un « gardien ».
        #expect(t([0, 4, 36, 40, 8]) == nil)
        #expect(t([0, 4, 40, 44, 71, 63, 8]) == nil)
        // Sans aucun gardien, la grille est contradictoire : rien à conclure.
        #expect(t(loop) == nil)
        // Sept cases : L1C1, L1C5, L4C5, L4C8, L8C8, L8C2, L3C2 ; gardien L2C3. Même chose sans la dernière vue.
        #expect(t([0, 4, 31, 34, 70, 64, 19, 11])?.placements == [Placement(cell: 11, digit: 1)])
        #expect(t([0, 4, 31, 34, 70, 64, 28, 11]) == nil)
    }

    /// « Au moins un », jamais « exactement un » : deux gardiens peuvent être vrais ensemble.
    @Test func severalGuardiansCanBeTrue() throws {
        var both = 0
        var rng = SeededRandom(seed: 5)
        while both == 0 {
            let (p, _) = Generator.minimalPuzzle(rng: &rng)
            var s = CoachSolver(p)
            while !s.isSolved, let next = s.nextStep(upTo: .groupedAIC) {
                if !next.tactic.isPlacement, let w = s.step(using: .brokenWing), w.placements.isEmpty {
                    let d = w.eliminations[0].digit, guards = Set(w.overview.off.map(\.cell))
                    for q in DigitWitness.all where (0..<9).allSatisfy({ s.values[$0 * 9 + q[$0]] == d || Self.has(s, $0 * 9 + q[$0], d) }) {
                        if (0..<9).filter({ guards.contains($0 * 9 + q[$0]) }).count >= 2 { both += 1 }
                    }
                }
                s.apply(next)
            }
        }
        #expect(both > 0)
    }

    @Test func templatesNeedEachCondition() throws {
        // Grille vide : tout est possible, rien n'est certain.
        let free = CoachBoard(Self.only(Array(0..<81))).digitPatterns(1)
        #expect(free == CoachBoard.DigitPatterns(count: 46656, possible: .all, certain: CellSet()))
        #expect(Self.only(Array(0..<81)).step(using: .digitTemplates) == nil)
        // Bloc 1, 1 seulement en ligne 1 : les autres cases de la ligne 1 le perdent. Avec L2C1 en plus, plus rien.
        let gone = [9, 10, 11, 18, 19, 20]
        let s = Self.only((0..<81).filter { !gone.contains($0) })
        #expect(Set(AilesTests.all(s, .digitTemplates).flatMap(\.eliminations).map(\.cell)) == Set(3...8))
        #expect(Self.only((0..<81).filter { !gone.dropFirst().contains($0) }).step(using: .digitTemplates) == nil)
        // Aucune façon : grille contradictoire, rien à conclure.
        let none = Self.only((0..<81).filter { $0 >= 9 })
        #expect(CoachBoard(none).digitPatterns(1).count == 0 && none.step(using: .digitTemplates) == nil)
    }

    // MARK: - Relecture des explications

    /// Relit une aile brisée avec des listes ordinaires, puis demande au témoin si l'on peut placer le chiffre sans aucun gardien.
    static func reread(wing x: CoachStep, _ s: CoachSolver) {
        let d = x.placements.first?.digit ?? x.eliminations[0].digit, all = spots(s, d), loop = x.overview.cells, guards = Set(x.overview.off.map(\.cell))
        #expect([5, 7].contains(loop.count) && Set(loop).count == loop.count && all.isSuperset(of: loop) && x.overview.path == loop + [loop[0]])
        for (i, a) in loop.enumerated() {
            let pair: Set = [a, loop[(i + 1) % loop.count]]
            #expect((0..<27).contains { zone($0).isSuperset(of: pair) && zone($0).intersection(all).subtracting(pair).isSubset(of: guards) }, "un pas a un gardien oublié")
        }
        #expect((1...4).contains(guards.count) && all.isSuperset(of: guards))
        if guards.count == 1 { #expect(x.placements.map(\.cell) == Array(guards) && x.eliminations.isEmpty) }
        else { #expect(x.placements.isEmpty && Set(x.eliminations.map(\.cell)) == all.filter { guards.isSubset(of: seen($0)) }) }
        var c = s.candidates
        for g in guards { c[g] &= ~Sudoku.bit(d) }
        #expect(DigitWitness(d, values: s.values, candidates: c).count == 0, "on peut se passer de tous les gardiens")
    }

    /// Rejoue l'explication d'un gabarit image par image : chaque case imposée l'est vraiment, chaque zone vide l'est vraiment.
    static func replay(_ x: CoachStep, _ s: CoachSolver) {
        let d = x.placements.first?.digit ?? x.eliminations[0].digit, all = spots(s, d), absent = Set(x.placements.map(\.cell))
        func alive(_ on: Set<Int>) -> Set<Int> { all.subtracting(on).subtracting(absent).filter { seen($0).isDisjoint(with: on) } }
        func missing(_ u: Int, _ on: Set<Int>) -> Bool { !zone(u).contains { s.values[$0] == d || on.contains($0) } }
        var before = Set<Int>(), dead = 0, needed = 1, open: [(Set<Int>, [Int])] = [], refuted = Set<Int>()
        for b in x.beats where b.role == .why {
            let on = Set(b.paint.on.map(\.cell)), key = b.lines[0].key, args = b.lines[0].args
            #expect(b.paint.on.allSatisfy { $0.digit == d } && Set(b.paint.off.map(\.cell)) == alive(on), "\(key)")
            for a in on { for c in on where a != c { #expect(!seen(a).contains(c)) } }
            if key.hasPrefix("Suppose") {
                guard case .cell(let c) = args[1] else { Issue.record("argument"); continue }
                if absent.isEmpty { #expect(on == [c]); refuted.insert(c) } else { #expect(on.isEmpty && absent == [c]) }
            } else if key.hasPrefix("Dans %1$@, il ne reste") {
                guard case .unit(let u) = args[0], case .cell(let c) = args[2] else { Issue.record("argument"); continue }
                #expect(missing(u, before) && zone(u).intersection(alive(before)) == [c] && on == before.union([c]))
            } else if key.hasPrefix("Regarde") {
                guard case .unit(let u) = args[0] else { Issue.record("argument"); continue }
                #expect(on == before && missing(u, on) && zone(u).isDisjoint(with: alive(on)))
                dead += 1
            } else if key.hasPrefix("Dans %1$@, le %2$@ peut encore") {
                guard case .unit(let u) = args[0], case .cells(let c) = args[2] else { Issue.record("argument"); continue }
                #expect(on == before && missing(u, on) && zone(u).intersection(alive(on)) == Set(c))
                open.append((on, c)); needed += c.count - 1
            } else if key.hasPrefix("Essai") {
                guard case .cell(let c) = args[1] else { Issue.record("argument"); continue }
                while let last = open.last, last.1.isEmpty { open.removeLast() }
                #expect(open.last?.1.first == c && on == open.last?.0.union([c]))
                open[open.count - 1].1.removeFirst()
            } else {
                #expect(key.hasPrefix("Même chose"))
                guard case .cell(let c) = args[0], case .unit(let u) = args[args.count - 1] else { Issue.record("argument"); continue }
                var now: Set = [c]
                if args.count == 4, case .cells(let forced) = args[2] {
                    for f in forced { #expect((0..<27).contains { missing($0, now) && zone($0).intersection(alive(now)) == [f] }); now.insert(f) }
                }
                #expect(now == on && missing(u, on) && zone(u).isDisjoint(with: alive(on)))
                refuted.insert(c); dead += 1; needed += 1
            }
            // La zone dont parle la phrase est celle que l'image montre.
            for a in b.lines[0].args { if case .unit(let u) = a { #expect(b.paint.units == [u], "\(key)") } }
            before = on
        }
        #expect(open.allSatisfy { $0.1.isEmpty } && dead == needed, "un essai n'est pas fini")
        #expect(refuted == Set(x.eliminations.map(\.cell)), "un retrait n'est pas expliqué")
        #expect(x.placements.count <= 1 && x.eliminations.count <= 4 && (x.placements.isEmpty || x.eliminations.isEmpty))
    }

    // MARK: - Sûreté

    @Test func everythingIsTrueOnRealGrids() throws {
        #expect(DigitWitness.all.count == 46656)
        var rng = SeededRandom(seed: 7_31_12), states = 0, hits: [Tactic: Int] = [:], compared = 0, trials = 0, quiet = 0, placed: [Tactic: Int] = [:]
        func play(_ puzzle: Grid, _ solution: Grid, times: Int) throws {
            for turn in 0..<times {
                var order = (0..<81).filter { puzzle[$0] == 0 }
                rng.shuffle(&order)
                var v = puzzle.cells
                for c in order.prefix(turn == 0 ? 0 : Int(rng.next() % 30)) { v[c] = solution[c] }
                // Sans l'hypothèse de solution unique : les deux techniques n'en ont pas besoin.
                var s = CoachSolver(values: v, givens: nil, uniqueness: false)
                for _ in 0..<(turn == 0 ? 60 : 10) {
                    // Les singletons d'abord : c'est là que ces techniques servent. Un tour garde les états plus faciles.
                    while turn != 1, let single = s.nextStep(upTo: .nakedSingle) { s.apply(single) }
                    if s.isSolved { break }
                    states += 1
                    if s.nextStep(upTo: .nakedSingle) == nil { quiet += 1 }
                    let board = CoachBoard(s)
                    for d in UInt8(1)...9 where (states + Int(d)) % 3 == 0 {
                        let mine = board.digitPatterns(d), other = DigitWitness(d, values: s.values, candidates: s.candidates)
                        #expect(mine.count == other.count && Set(mine.possible.cells) == other.possible && Set(mine.certain.cells) == other.certain)
                        compared += 1
                        // Une place possible ne se réfute pas, une place incertaine ne s'impose pas, même avec des essais.
                        if states % 35 == 0 {
                            for c in other.possible.sorted() {
                                #expect(board.refutation(d, c, depth: 2) == nil, "\(d) en \(c)")
                                if !other.certain.contains(c) { #expect(board.refutation(d, c, absent: true, depth: 2) == nil, "\(d) hors de \(c)") }
                            }
                        }
                    }
                    for t in DigitWitness.tactics where t.isPlacement || t == .brokenWing || t == .digitTemplates || (states + t.rank) % 10 == 0 {
                        guard let step = s.step(using: t) else { continue }
                        hits[t, default: 0] += 1
                        if !step.placements.isEmpty { placed[t, default: 0] += 1 }
                        DigitWitness.check(step, s)
                        for e in step.eliminations { #expect(solution[e.cell] != e.digit, "\(t) \(puzzle.string)") }
                        for p in step.placements { #expect(solution[p.cell] == p.digit, "\(t) \(puzzle.string)") }
                        if t == .brokenWing { Self.reread(wing: step, s) }
                        if t == .digitTemplates { Self.replay(step, s); trials += step.beats.contains { $0.lines[0].key.hasPrefix("Essai") } ? 1 : 0 }
                        if t == .brokenWing || t == .digitTemplates { try CoachTests.check(step, s, solution) }
                    }
                    if states % 5 == 0 { try Self.drain(s) }
                    guard let next = turn == 0 ? s.nextStep(solution: solution) : s.nextStep(upTo: .xyzWing) else { break }
                    s.apply(next)
                }
            }
        }
        #if DEBUG
        let grids = (extreme: 0, random: 3)
        #else
        let grids = (extreme: 10, random: 800)
        #endif
                // La première demande plusieurs fois une preuve avec des essais.
        for g in (["98.7..6..75.....9...6.......4......6..78..45.....3......86...7...59.2.6.....1...2"] + AilesTests.extreme).prefix(grids.extreme) {
            let p = try #require(Grid(string: g))
            try play(p, try #require(Solver.solve(p)), times: 3)
        }
        let hard = states
        for i in 0..<grids.random {
            let (p, solution) = Generator.minimalPuzzle(rng: &rng)
            try play(p, solution, times: i % 8 == 0 ? 2 : 1)
        }
        #if !DEBUG
        #expect(hard >= 500 && states >= 2000 && quiet >= 1500, "\(states) états, \(hard), \(quiet)")
        #expect(DigitWitness.tactics.allSatisfy { hits[$0, default: 0] > 0 }, "\(hits)")
        #expect(placed[.brokenWing, default: 0] > 0 && placed[.digitTemplates, default: 0] > 0 && trials > 0, "\(placed), \(trials) avec essais")
        #endif
        print("UnChiffre : \(states) états, dont \(hard) de grilles extrêmes et \(quiet) sans singleton, \(compared) comptages comparés, \(trials) explications avec essais, placements \(placed[.brokenWing, default: 0]) et \(placed[.digitTemplates, default: 0]),",
              DigitWitness.tactics.map { "\($0) \(hits[$0, default: 0])" }.joined(separator: ", "))
    }

    /// Répétés, les gabarits vont jusqu'au bout : il ne reste que des places prises par au moins une façon. Aucun retrait n'est
    /// abandonné faute d'explication.
    static func drain(_ start: CoachSolver) throws {
        var s = start, turns = 0
        while let x = s.step(using: .digitTemplates) { s.apply(x); turns += 1; try #require(turns < 400) }
        for d in UInt8(1)...9 where !spots(s, d).isEmpty {
            let w = DigitWitness(d, values: s.values, candidates: s.candidates)
            #expect(w.possible == spots(s, d) && w.certain.isEmpty)
        }
    }
}

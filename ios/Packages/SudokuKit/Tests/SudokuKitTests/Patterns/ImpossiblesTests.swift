import Testing
@testable import SudokuKit

/// Lot Impossibles : motifs impossibles à trois et à quatre chiffres.
@Suite("Coach : motifs impossibles")
struct ImpossiblesTests {
    static let tactics: [Tactic] = [.threeDigitPattern, .fourDigitPattern]

    // MARK: - Vérificateur à part (listes ordinaires, aucune fonction du Coach)

    static func same(_ a: Int, _ b: Int) -> Bool { a / 9 == b / 9 || a % 9 == b % 9 || (a / 27 == b / 27 && a % 9 / 3 == b % 9 / 3) }
    static func inUnit(_ c: Int, _ u: Int) -> Bool { u < 9 ? c / 9 == u : u < 18 ? c % 9 == u - 9 : c / 27 * 3 + c % 9 / 3 == u - 18 }

    /// Peut-on remplir ces cases, chacune avec un de ses chiffres ? Case par case, dans l'ordre donné, sans autre idée.
    static func fills(_ cells: [Int], _ digits: (Int) -> [UInt8]) -> Bool {
        var put: [(cell: Int, digit: UInt8)] = []
        func go(_ i: Int) -> Bool {
            if i == cells.count { return true }
            for d in digits(cells[i]) where !put.contains(where: { $0.digit == d && same($0.cell, cells[i]) }) {
                put.append((cells[i], d))
                if go(i + 1) { return true }
                put.removeLast()
            }
            return false
        }
        return go(0)
    }

    static func has(_ c: [UInt16], _ x: Int, _ d: UInt8) -> Bool { c[x] >> UInt16(d - 1) & 1 == 1 }

    /// Le motif montré est impossible, et chaque retrait se prouve en essayant tous les gardiens l'un après l'autre.
    static func proven(_ s: CoachStep, _ c: [UInt16], _ t: [UInt8]) -> Bool {
        let cells = s.overview.cells, all = (UInt8(1)...9).map { $0 }
        guard !fills(cells, { x in t.filter { has(c, x, $0) } }) else { return false }
        let guards = cells.flatMap { x in all.filter { !t.contains($0) && has(c, x, $0) }.map { (x, $0) } }
        guard !guards.isEmpty else { return false }
        let zone = s.overview.otherCells // type 3 : les autres cases de l'ensemble
        return s.eliminations.allSatisfy { e in
            // e vrai : il ne doit rester aucun remplissage du motif et de l'ensemble, tous candidats permis.
            let group = Array(Set(cells + zone + [e.cell])).sorted()
            func options(_ x: Int) -> [UInt8] { x == e.cell ? [e.digit] : all.filter { has(c, x, $0) } }
            // Pour le chiffre enfermé (type 4), la zone doit encore placer son chiffre.
            guard fills(group, options) else { return true }
            guard let u = s.overview.units.first else { return false }
            return t.contains { d in
                let spots = (0..<81).filter { inUnit($0, u) && has(c, $0, d) }
                return Set(spots).isSubset(of: cells) && !spots.contains { p in
                    p != e.cell && !(same(p, e.cell) && d == e.digit) && fills(group, { x in x == p ? options(x).filter { $0 == d } : options(x) })
                } && !(spots.contains(e.cell) && e.digit == d)
            }
        }
    }

    /// Rejoue la preuve à partir des seules phrases et images : chaque chiffre posé est vraiment forcé, chaque liste d'essais est
    /// complète, chaque fin est une vraie contradiction. Rend le nombre d'essais, ou `nil` à la première phrase fausse.
    static func replay(_ s: CoachStep, _ c: [UInt16], _ t: [UInt8]) -> Int? {
        let cells = s.overview.cells
        var placed: [(cell: Int, digit: UInt8)] = [], ends = 0
        /// Cases où des essais restent à faire : position dans `placed`, chiffres restants.
        var pending: [(depth: Int, cell: Int, left: Set<UInt8>)] = []
        func left(_ x: Int) -> [UInt8] {
            placed.contains { $0.cell == x } ? [] : t.filter { d in has(c, x, d) && !placed.contains { $0.digit == d && same($0.cell, x) } }
        }
        func twins(_ a: UInt8, _ b: UInt8) -> Bool { cells.allSatisfy { has(c, $0, a) == has(c, $0, b) } && !placed.contains { $0.digit == a || $0.digit == b } }
        var over = false // après une contradiction : seul un nouvel essai, ou la fin, est permis
        for b in s.beats {
            guard let l = b.lines.first else { return nil }
            var cell = -1, digit: UInt8 = 0, list: [UInt8] = [], unit = -1, number = 0
            for a in l.args {
                switch a {
                case .cell(let x): cell = x
                case .digit(let d): digit = d
                case .digits(let d): list = d
                case .unit(let u): unit = u
                case .number(let n): number = n
                default: break
                }
            }
            let group = cells.filter { unit >= 0 && inUnit($0, unit) }
            func free(_ d: UInt8) -> [Int] { group.filter { left($0).contains(d) } }
            if l.key.contains("ils jouent le même rôle") {
                guard !over, list.contains(digit), list.allSatisfy({ twins($0, digit) }), left(cell).sorted() == list.sorted() else { return nil }
            } else if l.key.hasPrefix("%1$@ prend le %2$@ : c'est le seul chiffre") {
                guard !over, left(cell) == [digit] else { return nil }
            } else if l.key.contains("se partagent") {
                guard !over, group.count == t.count, number == t.count, free(digit) == [cell], !placed.contains(where: { $0.digit == digit && group.contains($0.cell) }) else { return nil }
            } else if l.key.hasPrefix("Il reste plusieurs chiffres") {
                guard !over, left(cell).sorted() == list, list.contains(digit) else { return nil }
                pending.append((placed.count, cell, Set(list)))
            } else if l.key.hasPrefix("Reviens à") {
                while let p = pending.last, p.left.isEmpty { pending.removeLast() }
                guard over, let p = pending.last, p.cell == cell, p.left.contains(digit) else { return nil }
                placed.removeSubrange(p.depth...)
                over = false
            } else if l.key.hasSuffix(": impossible.") {
                if unit >= 0 {
                    guard !over, group.count == t.count, number == t.count, free(digit).isEmpty, !placed.contains(where: { $0.digit == digit && group.contains($0.cell) }) else { return nil }
                } else {
                    guard !over, left(cell).isEmpty, !placed.contains(where: { $0.cell == cell }) else { return nil }
                }
                guard Set(b.paint.on) == Set(placed.map { CandidateRef(cell: $0.cell, digit: $0.digit) }) else { return nil }
                over = true
                ends += 1
                continue
            } else { continue }
            if l.key.hasPrefix("Il reste") || l.key.hasPrefix("Reviens") {
                var done: Set<UInt8> = [digit]
                if b.lines.count > 1, case .digits(let alike)? = b.lines[1].args.first {
                    guard alike.contains(digit), alike.allSatisfy({ twins($0, digit) }) else { return nil }
                    done.formUnion(alike)
                }
                pending[pending.count - 1].left.subtract(done)
            }
            placed.append((cell, digit))
            guard Set(b.paint.on) == Set(placed.map { CandidateRef(cell: $0.cell, digit: $0.digit) }) else { return nil }
        }
        return over && pending.allSatisfy(\.left.isEmpty) ? ends : nil
    }

    static func digits(_ s: CoachStep) -> [UInt8] { if case .digits(let d) = s.beats[1].lines[0].args[0] { d } else { [] } }

    // MARK: - Dessins

    /// Neuf lignes de neuf signes, « * » pour une case du motif.
    static func cells(_ drawing: String) -> [Int] { drawing.filter { "*.".contains($0) }.enumerated().filter { $0.element == "*" }.map(\.offset) }

    /// Les chiffres 1 à k dans le motif, les autres chiffres ailleurs. `extra` : candidats ajoutés à une case du motif.
    static func state(_ cells: [Int], k: Int, extra: [Int: [UInt8]], change: [Int: [UInt8]] = [:]) -> CoachSolver {
        func mask(_ d: [UInt8]) -> UInt16 { d.reduce(0) { $0 | 1 << UInt16($1 - 1) } }
        var c = [UInt16](repeating: 511 & ~UInt16((1 << k) - 1), count: 81)
        for x in cells { c[x] = UInt16((1 << k) - 1) | mask(extra[x] ?? []) }
        for (x, d) in change { c[x] = mask(d) }
        return CoachSolver(values: [UInt8](repeating: 0, count: 81), candidates: c, givens: nil)
    }

    /// Les motifs publiés dans http://forum.enjoysudoku.com/chromatic-patterns-t39885.html.
    static let published: [(name: String, drawing: String)] = [
        ("Patto Patto", "*..*..*.. ......... ........* ......... ......... *..*....* ......... ......... *..*....*"),
        ("dix cases (ryokousha)", "**..*.... *....*... .....*... ......... *........ .**..*... ......... ......... ........."),
        ("Space Invaders", "..*...*.. ..*.*.*.. .*.....*. ......... .*..*..*. ......... .*..*..*. ......... ........."),
        ("ryokousha, mai 2022", ".*.*..*.. *........ ......... *...*.*.. ...*..... ......... *..*...*. ......*.. ........."),
        ("ryokousha, août 2022", "......... ......... ..*..*..* ..*...*.. .......*. ........* ...*....* ..*.*..*. .....**.."),
        ("Socks", "*.....*.. ..*....*. .*..*...* ......... ..*...*.. ......... *...*..*. .*....*.. ..*.....*"),
        ("Broken Windmill", ".*.*....* *..*...*. ......... .......** ......... **....... ......... *....*..* .*...*.*."),
    ]

    // MARK: - Motifs publiés

    /// Chaque motif publié est impossible et minimal, d'après l'énumération ; nos conditions le trouvent avec un gardien.
    @Test func publishedPatterns() throws {
        for (name, drawing) in Self.published {
            let m = Self.cells(drawing)
            #expect(!Self.fills(m, { _ in [1, 2, 3] }), "\(name)")
            for x in m { #expect(Self.fills(m.filter { $0 != x }, { _ in [1, 2, 3] }), "\(name)") }
            let s = Self.state(m, k: 3, extra: [m[0]: [7]])
            if name == "Broken Windmill" { // preuve trop longue pour être suivie : on ne le montre pas
                #expect(s.step(using: .threeDigitPattern) == nil)
                continue
            }
            let step = try #require(s.step(using: .threeDigitPattern), "\(name)")
            #expect(Set(step.overview.cells).isSubset(of: m))
            #expect(step.eliminations == [1, 2, 3].map { CandidateRef(cell: m[0], digit: $0) }, "\(name)")
            let trials = try #require(Self.replay(step, s.candidates, [1, 2, 3]), "\(name) : preuve fausse")
            #expect(trials <= 3 && Self.proven(step, s.candidates, [1, 2, 3]))
        }
        // L'anneau de Fryer est impossible, pas minimal. La « sausage roll » se remplit : elle ne doit rien donner.
        let fryer = Self.cells("*...*.*.. .*.....*. ..*.....* ......... ..*.*...* ......... *...*.*.. .*.....*. ..*.....*")
        #expect(fryer.count == 17 && !Self.fills(fryer, { _ in [1, 2, 3] }))
        #expect(fryer.contains { x in !Self.fills(fryer.filter { $0 != x }, { _ in [1, 2, 3] }) })
        let roll = Self.cells(".*.*..*.. *...*..*. ......... *.....*.. .*.....*. ......... *..*...*. .*..*.*.. .........")
        #expect(roll.count == 16 && Self.fills(roll, { _ in [1, 2, 3] }))
        #expect(roll.allSatisfy { Self.state(roll, k: 3, extra: [$0: [7]]).step(using: .threeDigitPattern) == nil })
    }

    /// Patto Patto, de shye, et la solution de marek stefanik : http://forum.enjoysudoku.com/post309285.html.
    @Test func pattoPattoPuzzle() throws {
        let p = try #require(Grid(string: ".23.65.899....4..55..9.....6..3...1838.59...2....863..23......68.7.2...3.96.5382."))
        var s = CoachSolver(p)
        while let n = s.nextStep(upTo: .claiming) { s.apply(n) }
        let step = try #require(s.step(using: .threeDigitPattern))
        #expect(step.overview.cells == Self.cells(Self.published[0].drawing))
        #expect(step.eliminations == [1, 4, 7].map { CandidateRef(cell: 48, digit: $0) })
        #expect(CoachSolver(values: s.values, candidates: s.candidates, givens: nil, uniqueness: false).step(using: .threeDigitPattern) != nil)
    }

    /// « Incompatible quads » de SpAce, lignes 5 et 6 : http://forum.enjoysudoku.com/september-2-2019-t36474.html. Il y a deux
    /// gardiens, et sa conclusion passe par une chaîne. Ici un seul reste, en L5C5 : le motif suffit.
    @Test func incompatibleQuads() throws {
        // L5 : 39 en C1 du bloc 4 (L6C1), 15 (L6C2) ; L5C4 35, L5C5 19 + 4, L5C7 59, L5C8 13 ; L6C4 35, L6C5 19.
        let quads: [Int: [UInt8]] = [39: [3, 5], 40: [1, 4, 9], 42: [5, 9], 43: [1, 3], 45: [3, 9], 46: [1, 5], 48: [3, 5], 49: [1, 9]]
        #expect(!Self.fills(quads.keys.sorted(), { x in quads[x]!.filter { $0 != 4 } }))
        for x in quads.keys { #expect(Self.fills(quads.keys.sorted().filter { $0 != x }, { y in quads[y]!.filter { $0 != 4 } })) }
        let s = Self.state([], k: 0, extra: [:], change: quads)
        let step = try #require(s.step(using: .fourDigitPattern))
        #expect(step.overview.cells == quads.keys.sorted())
        #expect(step.eliminations == [CandidateRef(cell: 40, digit: 1), CandidateRef(cell: 40, digit: 9)])
        #expect(Self.replay(step, s.candidates, [1, 3, 5, 9]) != nil)
        var loose = quads
        loose[45] = [1, 3, 9] // le second gardien de SpAce : le motif seul ne suffit plus
        let open = Self.state([], k: 0, extra: [:], change: loose).step(using: .fourDigitPattern)
        #expect(open.map { Set($0.overview.cells).isSubset(of: quads.keys) } != true)
    }

    /// Le motif de mith qui demande cinq chiffres : impossible avec quatre.
    @Test func fourDigitPublished() throws {
        let m = Self.cells(".**.**... *....*... *....*... ......... *........ ***..*... ......... ......... .........")
        #expect(m.count == 13 && !Self.fills(m, { _ in [1, 2, 3, 4] }))
        for x in m { #expect(Self.fills(m.filter { $0 != x }, { _ in [1, 2, 3, 4] })) }
        let s = Self.state(m, k: 4, extra: [m[0]: [8]]), step = try #require(s.step(using: .fourDigitPattern))
        #expect(step.eliminations.map(\.digit) == [1, 2, 3, 4] && step.eliminations.allSatisfy { $0.cell == m[0] })
        #expect(Self.replay(step, s.candidates, [1, 2, 3, 4]) != nil && Self.proven(step, s.candidates, [1, 2, 3, 4]))
    }

    // MARK: - Un presque-motif par condition

    @Test func eachConditionIsNeeded() {
        let m = Self.cells(Self.published[0].drawing), one = m[0]
        func found(_ s: CoachSolver, _ t: Tactic = .threeDigitPattern) -> CoachStep? { s.step(using: t) }
        #expect(found(Self.state(m, k: 3, extra: [one: [7]])) != nil)
        // Une case de moins : le reste se remplit.
        for x in m where x != one { #expect(found(Self.state(m.filter { $0 != x }, k: 3, extra: [one: [7]])) == nil) }
        // Aucun gardien : la grille serait fausse, il n'y a rien à conclure.
        #expect(found(Self.state(m, k: 3, extra: [:])) == nil)
        // Deux gardiens différents qui ne partagent ni zone ni case vue : rien à conclure.
        #expect(!Self.same(m[0], m[3]) && found(Self.state(m, k: 3, extra: [m[0]: [7], m[3]: [8]])) == nil)
        // Même chiffre en plus : il part des cases qui voient les deux.
        let two = found(Self.state(m, k: 3, extra: [m[0]: [7], m[3]: [7]]))
        #expect(two.map { Set($0.eliminations) } == Set((0..<81).filter { x in x != m[0] && x != m[3] && Self.same(x, m[0]) && Self.same(x, m[3]) && !m.contains(x) }.map { CandidateRef(cell: $0, digit: 7) }))
        // Trois cases gardiennes : hors de nos bornes.
        #expect(found(Self.state(m, k: 3, extra: [m[0]: [7], m[1]: [7], m[2]: [7]])) == nil)
    }

    /// Un motif qui a déjà un nom le garde.
    @Test func namedPatternsKeepTheirName() {
        // Tridagone : trois blocs dans un sens, un dans l'autre.
        let thor = Self.cells("..**..... .*..*.... *....*... *..*..... .*..*.... ..*..*... ......... ......... ........."), t = Self.state(thor, k: 3, extra: [thor[0]: [7]])
        #expect(!Self.fills(thor, { _ in [1, 2, 3] }))
        #expect(t.step(using: .tridagon) != nil && t.step(using: .threeDigitPattern) == nil)
        // Oddagone : boucle de neuf cases à deux chiffres.
        let loop = [0, 3, 30, 33, 60, 58, 67, 64, 10]
        #expect(!Self.fills(loop, { _ in [1, 2] }) && Self.fills(Array(loop.dropLast()), { _ in [1, 2] }))
        // Hors de la boucle, pas de 7 : sinon la case qui le perd ferait un vrai motif à trois chiffres.
        let odd = Self.state(loop, k: 2, extra: [0: [7]], change: Dictionary(uniqueKeysWithValues: (0..<81).filter { !loop.contains($0) }.map { ($0, [3, 4, 5, 6, 8, 9]) }))
        #expect(odd.step(using: .threeDigitPattern) == nil && odd.step(using: .fourDigitPattern) == nil)
        // Quatre cases d'une ligne pour trois chiffres : ensemble nu.
        let row = Self.state([0, 3, 4, 7], k: 3, extra: [0: [7]])
        #expect(row.step(using: .nakedTriple) != nil && row.step(using: .threeDigitPattern) == nil)
        // Un motif à trois chiffres n'est pas rendu comme un motif à quatre.
        let m = Self.cells(Self.published[0].drawing)
        if let s = Self.state(m, k: 3, extra: [m[0]: [7]]).step(using: .fourDigitPattern) {
            let c = Self.state(m, k: 3, extra: [m[0]: [7]]).candidates
            #expect(Self.digits(s).allSatisfy { d in s.overview.cells.contains { Self.has(c, $0, d) } })
        }
    }

    // MARK: - Recherche

    /// Aucun choix de cases gardiennes n'est oublié : comparé à l'essai de toutes les cases, puis de toutes les paires utiles.
    @Test func searchMissesNoGuardian() throws {
        var sizes = [0, 0]
        for text in Self.rich {
            let p = try #require(Grid(string: text))
            var s = CoachSolver(p)
            // Les bases seulement : l'état ne dépend pas des techniques ajoutées plus tard.
            while let n = s.nextStep(upTo: .hiddenTriple) { s.apply(n) }
            let board = CoachBoard(s), c = s.candidates, open = (0..<81).filter { s.values[$0] == 0 }
            for t in combinations(Array(UInt8(1)...9), 3) {
                let mask = t.reduce(UInt16(0)) { $0 | 1 << UInt16($1 - 1) }
                let floor = open.filter { c[$0] & ~mask == 0 }, pool = open.filter { c[$0] & ~mask != 0 && c[$0] & mask != 0 }
                if floor.count < 6 { continue } // huit cases au moins, deux gardiennes au plus
                func stuck(_ x: [Int]) -> Bool { !Self.fills(floor + x, { y in t.filter { Self.has(c, y, $0) } }) }
                var want = Set<[Int]>()
                let single = pool.filter { stuck([$0]) }
                for x in single { want.insert([x]) }
                let rest = pool.filter { !single.contains($0) }
                for (i, x) in rest.enumerated() { for y in rest[(i + 1)...] {
                    // Une conclusion à deux cases demande une zone commune, ou le même chiffre en plus vu par une troisième.
                    let extra = (c[x] | c[y]) & ~mask
                    let zone = (0..<27).contains { Self.inUnit(x, $0) && Self.inUnit(y, $0) }
                    let target = extra.nonzeroBitCount == 1 && open.contains { $0 != x && $0 != y && c[$0] & extra != 0 && Self.same($0, x) && Self.same($0, y) }
                    // Deux gardiennes impossibles à elles seules ne font pas un motif.
                    let alone = !Self.fills([x, y], { z in t.filter { Self.has(c, z, $0) } })
                    if zone || target, !alone, stuck([x, y]) { want.insert([x, y]) }
                } }
                var got = Set<[Int]>()
                board.impossibleCells(mask) { _, _, roof in got.insert(roof.sorted()) }
                #expect(want.isSubset(of: got), "\(t) \(want.subtracting(got))")
                for g in got { #expect(stuck(g)) }
                for g in want { sizes[g.count - 1] += 1 }
            }
        }
        #expect(sizes[0] > 0 && sizes[1] > 0, "\(sizes)")
    }

    // MARK: - Sûreté

    /// Grilles où ces motifs servent : elles viennent de `tools/coach/grilles`, plus trois grilles à tridagone.
    static let rich = [
        ".5.....8.......7...4..57.314.3..2..89.....4....58......2...4..7..8739..2...2..3..",
        "........1.....2.3...4.15.......346...47..8.1.6.31.78...78...1.63...8..744.67.138.",
        "74..589..9.86.75...6594.7...87..5...6.98.....45..9....8.6...4..........3....8.6.1",
        "..85...6.49.........6...42.....6.75.7.........31..2.......2.5..98..5..4..2.19....",
        "....4..89.4..7..........7..53....9.6...51....9....2..57.93.4.1.........8.63......",
        "98.76.5..7.4.5.68......4...8...7.9...3.....2....1.....5.........965..8...78.9..5.",
        "....8657....157.3...7...4....5....8.2..5.8..3.8....6....1...3...5.642....6293....",
        "..2.....1.....2.3..14..5.......346...47..8.1.6.31.78...78...1.63...8..74..6.2138.",
        "........17....2....1...5.......346...47....1.6.31..8...78...1.63...8..74..6.2138.",
        "74..589..9.86.75...659437....7..5...6.98...7.45..9....8.6.......9......3....8..91",
        "2.......1.....2.3...4.15.......346..547..8...6.31..8...78...1.63...8..744.67..38.",
        ".23.65.899....4..55..9.....6..3...1838.59...2....863..23......68.7.2...3.96.5382.",
    ]

    /// Grilles depuis le début, puis parties en cours. Chaque retrait est comparé à la solution, prouvé par énumération, et la
    /// preuve affichée est rejouée phrase par phrase.
    @Test func eliminationsAreTrueOnRealGrids() throws {
        var rng = SeededRandom(seed: 2028), states = 0, hits: [Tactic: Int] = [:], trials = [0, 0, 0, 0], kinds: [String: Int] = [:]
        func play(_ puzzle: Grid, _ solution: Grid, times: Int, upTo limit: Tactic) throws {
            for turn in 0..<times {
                var order = (0..<81).filter { puzzle[$0] == 0 }
                rng.shuffle(&order)
                var v = puzzle.cells
                for c in order.prefix(turn == 0 ? 0 : Int(rng.next() % 16)) { v[c] = solution[c] }
                var s = CoachSolver(values: v, givens: puzzle)
                for _ in 0..<(turn == 0 ? 60 : 12) {
                    states += 1
                    var best: CoachStep?
                    for t in Self.tactics {
                        guard let step = s.step(using: t) else { continue }
                        let digits = Self.digits(step), label = "\(t) \(puzzle.string) \(Grid(cells: s.values).string)"
                        hits[t, default: 0] += 1
                        best = best ?? step
                        #expect(step.tactic == t && step.placements.isEmpty && digits.count == (t == .threeDigitPattern ? 3 : 4) && step.overview.cells.count >= 8)
                        try CoachTests.check(step, s, solution)
                        #expect(Self.proven(step, s.candidates, digits), "\(label)")
                        let ends = Self.replay(step, s.candidates, digits)
                        // Minimal : sans l'une de ses cases, n'importe laquelle, il se remplit.
                        let m = step.overview.cells
                        #expect(m.allSatisfy { x in Self.fills(m.filter { $0 != x }, { y in digits.filter { Self.has(s.candidates, y, $0) } }) }, "\(label)")
                        #expect(ends != nil && ends! <= 3, "\(label)")
                        trials[ends ?? 0] += 1
                        for l in step.beats.flatMap(\.lines) { kinds[String(l.key.prefix(24)), default: 0] += 1 }
                    }
                    guard let next = turn == 0 ? s.nextStep(upTo: limit) ?? best : s.nextStep(upTo: .extendedRectangle) else { break }
                    s.apply(next)
                }
            }
        }
        #if DEBUG
        let grids = (rich: 1, extreme: 1, random: 3)
        #else
        let grids = (rich: 12, extreme: 14, random: 150)
        #endif
        for g in (Self.rich.prefix(grids.rich) + RectanglesTests.extreme.prefix(grids.extreme)) {
            let p = try #require(Grid(string: g))
            try play(p, try #require(Solver.solve(p)), times: 6, upTo: .aic)
        }
        let hard = states
        for _ in 0..<grids.random {
            let (p, solution) = Generator.minimalPuzzle(rng: &rng)
            try play(p, solution, times: 3, upTo: .xyChain)
        }
        #if !DEBUG
        #expect(hard >= 500 && states - hard >= 1500, "\(hard) \(states)")
        #expect(Self.tactics.allSatisfy { hits[$0, default: 0] >= 50 } && trials[0] == 0 && trials[1...].allSatisfy { $0 > 0 }, "\(hits) \(trials)")
        // Chaque sorte de phrase est passée au contrôle, avec les quatre conclusions.
        for start in ["Les chiffres", "%1$@ prend le", "Le motif a", "Il reste", "Reviens à", "%1$@ ne peut plus", "Dans %1$@, les %2$@", "Seule", "Pour l'éviter", "Au moins une des cases", "L'autre ne peut pas"] {
            #expect(kinds.contains { $0.key.hasPrefix(start) }, "jamais vue : \(start)")
        }
        #endif
        print("Impossibles : \(states) états, dont \(hard) de grilles dures,", Self.tactics.map { "\($0) \(hits[$0, default: 0])" }.joined(separator: ", "), ", essais \(trials)", kinds)
    }
}

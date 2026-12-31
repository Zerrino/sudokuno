import Testing
@testable import SudokuKit

/// Lot Global : analyse des tresses, égalité d'ensembles, exclusion alignée par trois. Les témoins n'emploient aucune fonction du moteur.
@Suite("Coach : vue globale et exclusion par trois")
struct GlobalTests {
    typealias U = UnChiffreTests

    static func may(_ s: CoachSolver, _ c: Int, _ d: UInt8) -> Bool { s.values[c] == d || U.has(s, c, d) }
    static func args(_ x: CoachStep, _ key: String) -> [[Say.Arg]] { x.beats.flatMap(\.lines).filter { $0.key.contains(key) }.map(\.args) }

    // MARK: - Tresses

    /// Les trois cases de la rangée r (0 à 2) dans le bloc b (0 à 2) de la bande.
    static func mini(_ turned: Bool, _ band: Int, _ r: Int, _ b: Int) -> [Int] {
        (0..<81).filter { c in let l = turned ? c % 9 : c / 9, k = turned ? c / 9 : c % 9; return l == band * 3 + r && k / 3 == b }
    }

    /// Les rangées suivies dans les trois blocs : les six permutations, écrites à la main. Les trois premières avancent.
    static let ways = [[0, 1, 2], [1, 2, 0], [2, 0, 1], [0, 2, 1], [1, 0, 2], [2, 1, 0]]

    /// Peut-on ranger les neuf chiffres dans la bande, trois par rangée de bloc, chacun sur un de ses chemins ? Ne connaît pas le théorème.
    static func fits(_ options: [[Int]]) -> Bool {
        var load = [[Int]](repeating: [0, 0, 0], count: 3)
        func go(_ left: [[Int]]) -> Bool {
            guard let first = left.first else { return true }
            for w in first where (0..<3).allSatisfy({ load[$0][ways[w][$0]] < 3 }) {
                for b in 0..<3 { load[b][ways[w][b]] += 1 }
                defer { for b in 0..<3 { load[b][ways[w][b]] -= 1 } }
                if go(Array(left.dropFirst())) { return true }
            }
            return false
        }
        return go(options.sorted { $0.count < $1.count })
    }

    static func options(_ s: CoachSolver, _ turned: Bool, _ band: Int) -> [[Int]] {
        (UInt8(1)...9).map { d in (0..<6).filter { w in (0..<3).allSatisfy { b in mini(turned, band, ways[w][b], b).contains { may(s, $0, d) } } } }
    }

    /// Le théorème : neuf chiffres, trois par rangée de bloc. Premier bloc fixé, toutes les façons de remplir les deux autres.
    @Test func sameNumberFromEachRow() {
        var splits: [[Int]] = [] // splits[k][chiffre] = rangée
        func go(_ p: [Int]) {
            if p.count == 9 { splits.append(p); return }
            for r in 0..<3 where p.filter({ $0 == r }).count < 3 { go(p + [r]) }
        }
        go([])
        #expect(splits.count == 1680)
        let first = [0, 0, 0, 1, 1, 1, 2, 2, 2]
        var seen = [Int](repeating: 0, count: 4), total = 0
        for second in splits where (0..<9).allSatisfy({ second[$0] != first[$0] }) {
            for third in splits where (0..<9).allSatisfy({ third[$0] != first[$0] && third[$0] != second[$0] }) {
                let forward = (0..<3).map { r in (0..<9).filter { first[$0] == r && second[$0] == (r + 1) % 3 }.count }
                #expect(Set(forward).count == 1, "\(second)")
                seen[forward[0]] += 1
                total += 1
            }
        }
        #expect(total == 56 && seen == [1, 27, 27, 1])
    }

    /// `crowd` dit non exactement quand aucune répartition n'existe, sur des listes de parcours tirées au hasard.
    @Test func crowdIsExact() {
        var rng = SeededRandom(seed: 31_12), no = 0, yes = 0, gaps = 0
        for _ in 0..<4000 {
            let options = (0..<9).map { _ in let k = 1 + rng.next(below: 3); var o = Array(0..<6); rng.shuffle(&o); return Array(o.prefix(k)).sorted() }
            let masks = options.map { $0.reduce(0) { $0 | 1 << $1 } }
            // Les parcours du moteur, dans l'ordre du test : la rangée de départ et le sens suffisent.
            for (w, way) in Self.ways.enumerated() { #expect((0..<3).allSatisfy { CoachBoard.Chute.row(w, $0) == way[$0] }) }
            var any = false
            for n in 0...3 {
                guard let c = CoachBoard.crowd(masks, n) else { any = true; continue }
                let into = c.digits.filter { masks[Int($0) - 1] & c.tracks != 0 }
                #expect(c.room == (0..<6).reduce(0) { c.tracks & (1 << $1) == 0 ? $0 : $0 + ($1 < 3 ? n : 3 - n) })
                if c.isGap { gaps += 1; #expect(into == c.digits && masks.filter { $0 & c.tracks != 0 }.count == c.digits.count && c.digits.count < c.room) }
                else { #expect(c.digits.allSatisfy { masks[Int($0) - 1] & ~c.tracks == 0 } && c.digits.count == c.room + 1) }
            }
            #expect(any == Self.fits(options), "\(options)")
            if any { yes += 1 } else { no += 1 }
        }
        #expect(no > 300 && yes > 300 && gaps > 100, "\(no) \(yes) \(gaps)")
    }

    /// L'exemple de Sudopedia (Braid Analysis, colonnes 4 à 6) : chaque chiffre y finit sur le parcours annoncé par la page.
    @Test func sudopediaBraid() throws {
        let grid = try #require(Grid(string: "005000000004570000690800005001000000470100020000460571300004058000030200109020300"))
        var c = CoachSolver(grid).candidates
        let shown = [["2369", "149", "12369"], ["", "", "12369"], ["", "14", "123"], ["2379", "589", "235789"], ["", "589", "3589"], ["", "", "2389"], ["679", "19", ""], ["679", "", "156789"], ["67", "", "5678"]]
        for r in 0..<9 { for k in 0..<3 where !shown[r][k].isEmpty {
            let m = shown[r][k].reduce(UInt16(0)) { $0 | Sudoku.bit(UInt8(String($1))!) }
            #expect(m & ~c[r * 9 + 3 + k] == 0)
            c[r * 9 + 3 + k] = m
        } }
        let s = CoachSolver(values: grid.cells, candidates: c, givens: nil), o = Self.options(s, true, 1)
        // 4N, 5N, 6N avancent d'une colonne à la suivante, puis 4Z, 5Z, 6Z reculent. La page oublie le 2 parmi les chiffres possibles en 4Z,
        // alors que ses propres candidats le permettent : 2 et 3 restent donc tous deux possibles en 6N et 4Z. Le reste est confirmé.
        let published: [UInt8: [Int]] = [5: [0], 8: [0], 7: [1], 9: [1], 1: [2], 2: [2, 3], 3: [2, 3], 4: [4], 6: [5]]
        for d in UInt8(1)...9 {
            let open = o[Int(d) - 1].filter { w in var p = o; p[Int(d) - 1] = [w]; return Self.fits(p) }
            #expect(open == published[d]!, "\(d) : \(open)")
        }
        let x = try #require(s.step(using: .braidAnalysis))
        Self.reread(braid: x, s)
    }

    /// Relit chaque phrase des tresses avec des listes ordinaires, puis refait la conclusion par énumération.
    static func reread(braid x: CoachStep, _ s: CoachSolver) {
        guard let d = x.eliminations.first?.digit, case .units(let lines) = x.beats[0].lines[0].args[0], case .units(let boxes) = x.beats[0].lines[0].args[1] else { Issue.record("arguments"); return }
        let turned = lines[0] > 8, band = lines[0] % 9 / 3, all = options(s, turned, band), out = Set(x.eliminations.map(\.cell))
        #expect(lines == (0..<3).map { (turned ? 9 : 0) + band * 3 + $0 } && Set(boxes.flatMap { Sudoku.units[$0] }) == Set(lines.flatMap { Sudoku.units[$0] }))
        #expect(x.eliminations.allSatisfy { $0.digit == d && U.has(s, $0.cell, d) })
        // Les deux parcours montrés au deuxième temps, et la démonstration.
        func way(_ w: Int) -> Set<Int> { Set((0..<3).flatMap { mini(turned, band, ways[w][$0], $0) }) }
        #expect(Set(x.beats[1].paint.cells) == way(0) && Set(x.beats[1].paint.otherCells) == way(3).subtracting(mini(turned, band, 0, 0)))
        #expect(Set(x.beats[3].paint.cells) == Set(mini(turned, band, 1, 1) + mini(turned, band, 0, 0)) && Set(x.beats[3].paint.otherCells) == Set(mini(turned, band, 2, 0)))

        // Un parcours passe-t-il par une des cases visées ? La supposition ne garde que ceux-là.
        let kept = all[Int(d) - 1].filter { w in !way(w).isDisjoint(with: out) }
        var o = all, supposed = false, tried: [Int] = []
        for b in x.beats.dropFirst(5).dropLast() {
            let l = b.lines[0], a = l.args
            func units(_ i: Int) -> [Int] { if case .units(let u) = a[i] { u.map { $0 % 9 % 3 } } else { [] } }
            func number(_ i: Int) -> Int { if case .number(let n) = a[i] { n } else { -1 } }
            func digits(_ i: Int) -> [UInt8] { if case .digits(let v) = a[i] { v } else { [] } }
            if l.key.hasPrefix("Suppose") {
                #expect(!supposed)
                supposed = true
                o[Int(d) - 1] = kept
                let go = l.key.contains("avance") ? units(2) : [], turn = l.key.contains("recule") ? units(go.isEmpty ? 2 : 3) : []
                #expect(Set(kept) == Set(go + turn.map { $0 + 3 }), "\(l.key)")
                continue
            }
            if l.key.contains("était 0") || l.key.contains("était 3") {
                guard case .digit(let e) = a[0] else { Issue.record("argument"); return }
                let zero = l.key.contains("était 0")
                #expect(o[Int(e) - 1].allSatisfy { zero ? $0 < 3 : $0 > 2 })
                tried.append(zero ? 0 : 3)
                continue
            }
            let n = number(0), both = l.key.contains("avancer depuis") && l.key.contains("reculer depuis"), goes = !l.key.contains("recule")
            tried.append(n)
            #expect(b.paint.otherCells.isEmpty || l.key.contains("faudrait"))
            let missing = l.key.contains("faudrait"), where1 = missing ? 2 : 1
            let go = both || goes ? units(where1) : [], turn = both ? units(where1 + 1) : goes ? [] : units(where1), chosen = Set(go + turn.map { $0 + 3 })
            let room = go.count * n + turn.count * (3 - n)
            #expect(!chosen.isEmpty)
            if missing {
                if chosen.count == 1 { #expect(way(chosen.first!).isSubset(of: b.paint.cells + b.paint.otherCells)) }
                let able = (1...9).filter { !Set(o[$0 - 1]).isDisjoint(with: chosen) }.map(UInt8.init)
                #expect(number(1) == room && able.count < room, "\(l.key)")
                #expect(able.isEmpty ? l.key.contains("aucun") : digits(both ? 4 : 3) == able, "\(l.key)")
            } else {
                let v = digits(both ? 3 : 2)
                #expect(v.allSatisfy { Set(o[Int($0) - 1]).isSubset(of: chosen) } && v.count == room + 1 && Set(v).count == v.count, "\(l.key)")
                #expect(number(both ? 4 : 3) == v.count && number(both ? 5 : 4) == room)
            }
        }
        #expect(supposed && tried.sorted() == [0, 1, 2, 3])
        #expect(!kept.isEmpty && !out.isEmpty)
        // Aucun rangement de la bande ne met le chiffre dans une de ces cases.
        for c in out {
            var p = all
            p[Int(d) - 1] = all[Int(d) - 1].filter { way($0).contains(c) }
            #expect(!p[Int(d) - 1].isEmpty && !fits(p), "\(c)")
        }
    }

    /// Le moteur trouve quelque chose si et seulement si l'énumération trouve une place impossible.
    static func braidIsComplete(_ s: CoachSolver) {
        var some = false
        for turned in [false, true] { for band in 0..<3 {
            let o = options(s, turned, band)
            for d in 1...9 { for r in 0..<3 { for b in 0..<3 where mini(turned, band, r, b).contains(where: { U.has(s, $0, UInt8(d)) }) {
                var p = o
                p[d - 1] = o[d - 1].filter { ways[$0][b] == r }
                if !p[d - 1].isEmpty, !fits(p) { some = true }
            } } }
        } }
        #expect((s.step(using: .braidAnalysis) != nil) == some)
    }

    // MARK: - Égalité d'ensembles

    /// Les 729 anneaux, sur de vraies solutions : seize cases de chaque côté, et les mêmes chiffres autant de fois.
    @Test func ringsHoldTheSameDigits() {
        let all = CoachBoard.Ring.all
        #expect(all.count == 729 && Set(all.map { $0.ring }).count == 729 && all.filter { $0.rank == 0 }.count == 1 && all.filter { $0.rank < 2 }.count == 81)
        let known = all.first { $0.rank == 0 }!
        #expect(known.lines == [2, 6] && known.columns == [11, 15] && known.boxes == [18, 20, 24, 26])
        #expect(known.corners.cells == [0, 1, 7, 8].flatMap { r in [0, 1, 7, 8].map { r * 9 + $0 } })
        #expect(known.ring.cells == (0..<81).filter { let r = $0 / 9, c = $0 % 9; return (2...6).contains(r) && (2...6).contains(c) && !((3...5).contains(r) && (3...5).contains(c)) })
        var rng = SeededRandom(seed: 729)
        for _ in 0..<30 {
            let v = Solver.randomSolution(rng: &rng).cells
            for r in all {
                #expect(r.ring.count == 16 && r.corners.count == 16 && (r.ring & r.corners).isEmpty)
                #expect(r.ring.cells.map { v[$0] }.sorted() == r.corners.cells.map { v[$0] }.sorted())
            }
            // La règle générale : n zones contre n zones, tirées au hasard.
            var u = Array(0..<27)
            rng.shuffle(&u)
            let n = 1 + rng.next(below: 13), w = CoachBoard.Ring.balance(Array(u[..<n]), Array(u[n..<(2 * n)]))
            for d in UInt8(1)...9 { #expect((0..<81).reduce(0) { v[$1] == d ? $0 + w[$1] : $0 } == 0) }
        }
    }

    static func reread(ring x: CoachStep, _ s: CoachSolver) {
        guard let d = x.eliminations.first?.digit else { return }
        var w = [Int](repeating: 0, count: 81), zones: [Int] = []
        // Huit zones, une par temps (le premier bloc en prend deux), et l'image suit le compte.
        for (i, b) in x.beats.prefix(9).enumerated() {
            if i == 5 { #expect(Set(b.paint.otherCells) == Set((0..<81).filter { w[$0] < 0 })); continue }
            guard case .unit(let u) = b.lines[0].args[0] else { Issue.record("argument"); return }
            zones.append(u)
            for c in Sudoku.units[u] { w[c] += i < 4 ? 1 : -1 }
            #expect(Set(b.paint.cells) == Set((0..<81).filter { w[$0] > 0 }), "\(b.lines[0].key)")
            #expect(i == 4 || Set(b.paint.otherCells) == Set((0..<81).filter { w[$0] < 0 }), "\(b.lines[0].key)")
            if i == 2 || i == 3, case .cells(let twice) = b.lines[0].args[1] { #expect(Set(twice) == Set((0..<81).filter { w[$0] == 2 })) }
        }
        #expect(zones.count == 8 && Set(zones).count == 8 && zones[..<2].allSatisfy { $0 < 9 } && zones[2..<4].allSatisfy { (9..<18).contains($0) } && zones[4...].allSatisfy { $0 > 17 })
        let a = (0..<81).filter { w[$0] > 0 }, b = (0..<81).filter { w[$0] < 0 }
        #expect(a.count == 16 && b.count == 16 && x.overview.cells == a && x.overview.otherCells == b)
        let known = (Set(a).contains(20) && Set(a) == Set((0..<81).filter { [2, 6].contains($0 / 9) && (2...6).contains($0 % 9) || [2, 6].contains($0 % 9) && (2...6).contains($0 / 9) })), next = x.beats[known ? 11 : 10]
        #expect(x.beats[10].lines[0].key.contains("Phistomefel") == known && x.beats.count == (known ? 14 : 13))
        let hit = Set(x.eliminations.map(\.cell)), first = hit.isSubset(of: b)
        #expect(first || hit.isSubset(of: a))
        let side = first ? a : b, other = first ? b : a
        #expect(!side.contains { U.has(s, $0, d) })
        let k = side.filter { s.values[$0] == d }.count, j = other.filter { s.values[$0] == d }.count, free = Set(other.filter { U.has(s, $0, d) })
        #expect(hit == free && j == k && x.placements.isEmpty)
        #expect(next.lines[0].key.contains("premières") == first && next.lines[0].key.contains("zéro fois") == (k == 0))
        // Un seul chiffre : les gabarits savent déjà tout cela.
        DigitWitness.check(x, s)
    }

    // MARK: - Exclusion par trois

    /// Pose ces chiffres, les retire des cases vues, puis cherche un groupe de quatre cases au plus à qui il manque des chiffres.
    static func dies(_ s: CoachSolver, _ put: [(Int, UInt8)]) -> Bool {
        var c = s.candidates
        for (i, (x, d)) in put.enumerated() { for (y, e) in put[(i + 1)...] where d == e && U.seen(x).contains(y) { return true } }
        for (x, d) in put { for y in U.seen(x) { c[y] &= ~Sudoku.bit(d) } }
        let mine = Set(put.map(\.0))
        for u in 0..<27 {
            let free = Sudoku.units[u].filter { s.values[$0] == 0 && !mine.contains($0) }
            for m in 1..<(1 << free.count) where m.nonzeroBitCount <= 4 {
                let g = free.indices.filter { m & (1 << $0) != 0 }.map { free[$0] }
                if g.reduce(UInt16(0), { $0 | c[$1] }).nonzeroBitCount < g.count { return true }
            }
        }
        return false
    }

    static func aligned(_ c: [Int]) -> Bool { Set(c.map { $0 / 27 }).count == 1 || Set(c.map { $0 % 9 / 3 }).count == 1 }

    static func reread(triple x: CoachStep, _ s: CoachSolver) {
        guard x.eliminations.count == 1, case .cells(let t) = x.beats[0].lines[0].args[0] else { Issue.record("arguments"); return }
        let p = t[0], q = t[1], r = t[2], a = x.eliminations[0].digit
        #expect(x.eliminations[0].cell == p && Set(t).count == 3 && aligned(t) && x.beats[0].lines[0].key.contains("lignes") == (Set(t.map { $0 / 27 }).count == 1))
        var gone: [Int: Set<UInt8>] = [q: [], r: []], pairs = Set<[UInt8]>(), reasons = 0
        /// Le groupe cité, après ces chiffres, n'a plus assez de chiffres ; et il ne contient aucune des trois cases.
        func empties(_ g: [Int], _ put: [(Int, UInt8)], _ left: Int?) {
            #expect(!g.isEmpty && Set(g).isDisjoint(with: t) && Sudoku.units.contains { Set(g).isSubset(of: $0) })
            // Un chiffre est perdu quand la case qui l'a pris voit toutes ses places dans le groupe.
            let lost = put.filter { x in g.contains { U.has(s, $0, x.1) } && g.allSatisfy { !U.has(s, $0, x.1) || U.seen(x.0).contains($0) } }.reduce(UInt16(0)) { $0 | Sudoku.bit($1.1) }
            let rest = g.reduce(UInt16(0)) { $0 | s.candidates[$1] } & ~lost
            #expect(rest.nonzeroBitCount == g.count - 1 && lost.nonzeroBitCount == put.count && (left == nil || left == g.count - 1))
        }
        for b in x.beats.dropFirst().dropLast() where b.role == .why {
            let l = b.lines[0], v = l.args
            func digit(_ i: Int) -> UInt8 { if case .digit(let d) = v[i] { d } else { 0 } }
            func cell(_ i: Int) -> Int { if case .cell(let c) = v[i] { c } else { -1 } }
            func group(_ i: Int) -> [Int] { switch v[i] { case .cell(let c): [c]; case .cells(let c): c; default: [] } }
            func number(_ i: Int) -> Int? { if i < v.count, case .number(let n) = v[i] { n } else { nil } }
            reasons += 1
            if l.key.hasPrefix("Le %1$@ aussi") {
                #expect(digit(0) == a && U.seen(p).contains(cell(1)) && b.paint.excluded == [CandidateRef(cell: cell(1), digit: a)])
                #expect(gone[cell(1)]!.insert(a).inserted)
            } else if l.key.hasPrefix("Avec le %1$@ en %2$@") {
                let many = v.count > 3
                empties(group(many ? 3 : 2), [(p, a), (cell(1), digit(0))], many ? number(4) : nil)
                #expect(digit(0) != a && gone[cell(1)]!.insert(digit(0)).inserted)
            } else if l.key.hasPrefix("Le %1$@ en %2$@ et en") {
                #expect(cell(1) == q && cell(2) == r && U.seen(q).contains(r) && pairs.insert([digit(0), digit(0)]).inserted)
            } else {
                #expect(cell(1) == q && cell(3) == r && pairs.insert([digit(0), digit(2)]).inserted)
                let three = l.key.contains("de départ"), many = l.key.contains("cases"), g = group(three ? (many ? 6 : 5) : many ? 5 : 4)
                empties(g, (three ? [(p, a)] : []) + [(q, digit(0)), (r, digit(2))], many ? number(three ? 7 : 6) : nil)
                if three { #expect(digit(4) == a) }
            }
        }
        // Tout est couvert, une seule fois, et rien n'est de trop.
        let bs = Sudoku.digits(s.candidates[q]), cs = Sudoku.digits(s.candidates[r]), lb = bs.filter { !gone[q]!.contains($0) }, lc = cs.filter { !gone[r]!.contains($0) }
        #expect(gone[q]!.isSubset(of: bs) && gone[r]!.isSubset(of: cs) && pairs == Set(lb.flatMap { b in lc.map { [b, $0] } }))
        #expect(!lb.isEmpty && !lc.isEmpty, "deux cases suffisaient")
        #expect(reasons <= CoachBoard.reasons && reasons == gone[q]!.count + gone[r]!.count + pairs.count)
        if let left = args(x, "il ne reste donc que").first { #expect(left[2] == .digits(lb) && left[4] == .digits(lc)) } else { #expect(gone[q]!.isEmpty && gone[r]!.isEmpty) }
        // Le témoin essaie tous les couples lui-même.
        for b in bs { for c in cs { #expect(dies(s, [(p, a), (q, b), (r, c)]), "\(b) \(c)") } }
    }

    /// Les deux exemples publiés par Sudopedia : le retrait annoncé, avec les cases annoncées.
    @Test func sudopediaTriples() throws {
        func state(_ g: String, minus: [(Int, UInt8)]) throws -> CoachSolver {
            let grid = try #require(Grid(string: g))
            var c = CoachSolver(grid).candidates
            for (x, d) in minus { c[x] &= ~Sudoku.bit(d) }
            return CoachSolver(values: grid.cells, candidates: c, givens: nil)
        }
        // Aligned Triple Exclusion : L1C6, L2C6, L3C6 ; 2 retiré de L2C6. Le 1 de L1C6 était déjà retiré.
        let one = try state("009060053304800690562300080400003006600040000200706049920600004043007965756030128", minus: [(5, 1)])
        // Subset Exclusion : L1C4, L2C4, L9C5 ; 7 retiré de L2C4.
        let two = try state("193008602008030001004100389371495268580010403240080015437021806002000034005000027", minus: [(12, 5)])
        for (s, trio, out) in [(one, [5, 14, 23], CandidateRef(cell: 14, digit: 2)), (two, [3, 12, 76], CandidateRef(cell: 12, digit: 7))] {
            let others = trio.filter { $0 != out.cell }
            for b in Sudoku.digits(s.candidates[others[0]]) { for c in Sudoku.digits(s.candidates[others[1]]) { #expect(Self.dies(s, [(out.cell, out.digit), (others[0], b), (others[1], c)])) } }
            // Dans ces deux états, une paire suffit avec nos groupes : le moteur garde ce nom-là, et n'annonce pas le trio. On relit donc
            // le raisonnement à trois cases lui-même.
            let b = CoachBoard(s)
            #expect(b.alignedTriple(at: out) == nil && s.step(using: .alignedPair) != nil)
            let why = try #require(b.tripleReasons(out.cell, out.digit, others[0], others[1], b.packs(b.lockedSets(upTo: 4)), b.packs(b.wideSets(upTo: 3))), "\(out)")
            let x = b.tripleStep(out.cell, out.digit, others[0], others[1], why)
            Self.reread(triple: x, s)
            #expect(x.eliminations == [out])
            guard case .cells(let t) = x.beats[0].lines[0].args[0] else { return }
            #expect(Set(t) == Set(trio))
        }
    }

    /// Un candidat de plus dans une des deux autres cases, qui va avec le chiffre essayé : ce trio n'est plus annoncé.
    static func broken(triple x: CoachStep, _ s: CoachSolver, _ seen: inout Int) {
        guard case .cells(let t) = x.beats[0].lines[0].args[0] else { return }
        let a = x.eliminations[0].digit
        for d in UInt8(1)...9 where !U.has(s, t[1], d) {
            var c = s.candidates
            c[t[1]] |= Sudoku.bit(d)
            let near = CoachSolver(values: s.values, candidates: c, givens: nil)
            guard Sudoku.digits(c[t[2]]).contains(where: { !dies(near, [(t[0], a), (t[1], d), (t[2], $0)]) }) else { continue }
            seen += 1
            if let y = CoachBoard(near).alignedTriple(at: x.eliminations[0]), case .cells(let z) = y.beats[0].lines[0].args[0] { #expect(Set(z) != Set(t)); reread(triple: y, near) }
        }
    }

    static func broken(braid x: CoachStep, _ s: CoachSolver, _ rng: inout SeededRandom, _ seen: inout Int) {
        guard case .units(let lines) = x.beats[0].lines[0].args[0] else { return }
        let turned = lines[0] > 8, band = lines[0] % 9 / 3, d = x.eliminations[0].digit, target = x.eliminations[0].cell
        for _ in 0..<30 {
            let u = Sudoku.units[lines[rng.next(below: 3)]], y = u[rng.next(below: 9)], e = UInt8(1 + rng.next(below: 9))
            guard s.values[y] == 0, !U.has(s, y, e) else { continue }
            var c = s.candidates
            c[y] |= Sudoku.bit(e)
            let near = CoachSolver(values: s.values, candidates: c, givens: nil)
            var p = options(near, turned, band)
            p[Int(d) - 1] = p[Int(d) - 1].filter { w in (0..<3).contains { mini(turned, band, ways[w][$0], $0).contains(target) } }
            guard fits(p) else { continue }
            seen += 1
            if let z = near.step(using: .braidAnalysis) {
                reread(braid: z, near)
                if case .units(let l) = z.beats[0].lines[0].args[0], l == lines { #expect(!z.eliminations.contains(x.eliminations[0])) }
            }
        }
    }

    static func broken(ring x: CoachStep, _ s: CoachSolver, _ seen: inout Int) {
        let d = x.eliminations[0].digit, hit = x.eliminations[0].cell
        let side = x.overview.cells.contains(hit) ? x.overview.otherCells : x.overview.cells
        for c in side.filter({ s.values[$0] == 0 }).prefix(2) {
            var m = s.candidates
            m[c] |= Sudoku.bit(d)
            let near = CoachSolver(values: s.values, candidates: m, givens: nil)
            seen += 1
            if let y = near.step(using: .setEquivalence) { reread(ring: y, near); #expect(y.overview.cells != x.overview.cells || y.eliminations[0].digit != d) }
        }
    }

    // MARK: - Loi des restes

    /// H4 n'est pas codée. Une rangée et un bloc qui se croisent : après `pointing` et `claiming`, les mêmes chiffres sont possibles dans
    /// les deux restes ; et si leurs six cases n'ont que six chiffres, les bases ont déjà tout retiré.
    static func leftoversAreKnown(_ s: CoachSolver) {
        for l in 0..<18 { for b in 18..<27 {
            let line = U.zone(l), box = U.zone(b), cross = line.intersection(box)
            guard !cross.isEmpty else { continue }
            func digits(_ c: Set<Int>) -> Set<UInt8> { Set((UInt8(1)...9).filter { d in c.contains { may(s, $0, d) } }) }
            let x = digits(line.subtracting(cross)), y = digits(box.subtracting(cross))
            #expect(x == y, "\(l) \(b)")
            // Six chiffres pour six cases : aucun d'eux n'a de place dans le croisement.
            if x.count == 6 { #expect(digits(cross).isDisjoint(with: x), "\(l) \(b)") }
        } }
    }

    // MARK: - Sûreté

    @Test func everythingIsTrueOnRealGrids() throws {
        let mine: [Tactic] = [.braidAnalysis, .setEquivalence, .alignedTriple]
        var rng = SeededRandom(seed: 16_17), states = 0, noisy = 0, hits: [Tactic: Int] = [:], near = [0, 0, 0], leftovers = 0
        func look(_ s: CoachSolver, _ solution: Grid) throws {
            for t in mine {
                guard let x = s.step(using: t) else { continue }
                hits[t, default: 0] += 1
                #expect(x.tactic == t)
                for e in x.eliminations { #expect(solution[e.cell] != e.digit && U.has(s, e.cell, e.digit), "\(t) \(s.values)") }
                #expect(x.placements.isEmpty)
                try CoachTests.check(x, s, solution)
                switch t {
                case .braidAnalysis: Self.reread(braid: x, s); if hits[t]! % 2 == 0 { Self.broken(braid: x, s, &rng, &near[0]) }
                case .setEquivalence: Self.reread(ring: x, s); if hits[t]! % 4 == 0 { Self.broken(ring: x, s, &near[1]) }
                default: Self.reread(triple: x, s); if hits[t]! % 8 == 0 { Self.broken(triple: x, s, &near[2]) }
                }
            }
        }
        func play(_ puzzle: Grid, _ solution: Grid) throws {
            var s = CoachSolver(puzzle, uniqueness: false)
            while !s.isSolved, let next = s.nextStep(solution: solution) {
                if !next.tactic.isPlacement {
                    states += 1
                    try look(s, solution)
                    if next.tactic > .hiddenTriple { Self.leftoversAreKnown(s); leftovers += 1 }
                    if states % 8 == 0 { Self.braidIsComplete(s) }
                    // Le même état, avec des candidats faux retirés ou remis au hasard : il reste juste, et sort des sentiers battus.
                    if states % 2 == 0 {
                        var c = s.candidates
                        for x in 0..<81 where s.values[x] == 0 { for d in UInt8(1)...9 where d != solution[x] && !U.seen(x).contains(where: { s.values[$0] == d }) && rng.next(below: 5) == 0 { c[x] ^= Sudoku.bit(d) } }
                        noisy += 1
                        try look(CoachSolver(values: s.values, candidates: c, givens: nil, uniqueness: false), solution)
                    }
                }
                s.apply(next)
            }
        }
        #if DEBUG
        let grids = (extreme: 0, random: 2)
        #else
        let grids = (extreme: 14, random: 420)
        #endif
        for g in AilesTests.extreme.prefix(grids.extreme) {
            let p = try #require(Grid(string: g))
            try play(p, try #require(Solver.solve(p)))
        }
        let hard = states
        for _ in 0..<grids.random {
            let (p, solution) = Generator.minimalPuzzle(rng: &rng)
            try play(p, solution)
        }
        print("Global : \(states) états sans singleton, dont \(hard) de grilles extrêmes, et \(noisy) états brouillés ;", mine.map { "\($0) \(hits[$0, default: 0])" }.joined(separator: ", ")," ; motifs cassés : \(near) ; restes : \(leftovers) états")
        #if !DEBUG
        #expect(hard >= 500 && states + noisy >= 2000 && leftovers >= 300 && mine.allSatisfy { hits[$0, default: 0] >= 100 }, "\(states), \(hard), \(hits)")
        #expect(near.allSatisfy { $0 >= 50 }, "\(near)")
        #endif
    }
}

import Testing
@testable import SudokuKit

/// Lot Fleur : boucle à fleur. Rien ici n'utilise les aides du moteur, sauf la recherche elle-même.
@Suite("Coach : boucle à fleur")
struct FleurTests {
    typealias U = UnChiffreTests
    typealias Loop = CoachBoard.BlossomLoop

    // MARK: - Exemples publiés

    /// Sudoku Studio, docs/tutorial/construction/05-blossoming.md : images 0367, 0494-0495 et 0497, recopiées à la main.
    /// Chiffres posés ; candidats affichés, ligne par ligne ; retraits publiés (ligne, colonne, chiffre).
    static let published: [(values: String, candidates: String, out: [Int])] = [
        (".4.....8...5.6.14.2....4..6.3.957..89..6.1.7...73..9..7....62...6.....5...97....4",
         "136 . 136 125 1379 359 357 . 29 38 79 . 28 . 389 . . 279 . 79 138 158 1378 . 57 39 . 146 . 126 . . . 46 126 . . 258 248 . 248 . 34 . 35 4568 1258 . . 248 28 . 126 15 . 158 48 1458 1389 . . 39 139 1348 . 12348 14 12389 2389 78 . 179 358 1258 . . 1238 2358 368 16 .",
         [486, 618, 741, 748, 834, 925]),
        (".2..3..4...85.4..23....79......526.4.6..7...5....4..7..8.4....71..78.4....7.15.8.",
         "5679 . 569 1689 . 1689 57 . 168 679 17 . . 69 . 137 36 . . 145 1456 1268 26 . . 156 18 789 1379 139 1389 . . . 139 . 2489 . 12349 1389 . 1389 1238 129 . 2589 359 12359 13689 . 13689 1238 . 139 2569 . 23569 . 269 369 1235 12569 . . 359 23569 . . 369 . 23569 369 2469 349 . 2369 . . 23 . 369",
         [346, 699, 773, 883, 912]),
        ("7......3...5.....6.8...47...76.9..2..9.4..1..1...57..98...4...3.27..8.5..5....8..",
         ". 146 149 125689 1268 12569 259 . 12458 29 134 . 12379 12378 1239 249 1489 . 269 . 1239 123569 1236 . . 19 125 345 . . 138 . 13 345 . 458 235 . 238 . 2368 236 . 678 578 . 34 28 268 . . 346 468 . . 16 19 125679 . 2569 269 1679 . 3469 . . 1369 136 . 469 . 14 3469 . 1349 123679 12367 12369 . 14679 1247",
         [251, 252, 253, 947, 987]),
    ]

    @Test func publishedLoops() throws {
        for (i, p) in Self.published.enumerated() {
            let grid = try #require(Grid(string: p.values)), solution = try #require(Solver.solutions(grid, limit: 2))
            #expect(solution.count == 1)
            let marks = p.candidates.split(separator: " ").map { $0.reduce(UInt16(0)) { m, c in c.wholeNumberValue.map { m | Sudoku.bit(UInt8($0)) } ?? m } }
            #expect(marks.count == 81)
            for c in 0..<81 {
                #expect((marks[c] == 0) == (grid[c] != 0) && marks[c] & ~CoachSolver(grid).candidates[c] == 0, "image \(i), case \(c) mal recopiée")
                if grid[c] == 0 { #expect(marks[c] & Sudoku.bit(solution[0][c]) != 0) }
            }
            let s = CoachSolver(values: grid.cells, candidates: marks, givens: nil)
            let wanted = Set(p.out.map { CandidateRef(cell: ($0 / 100 - 1) * 9 + $0 / 10 % 10 - 1, digit: UInt8($0 % 10)) })
            var best = Set<CandidateRef>()
            _ = CoachBoard(s).findBlossomLoop(links: 14) { f in
                Self.reread(f, s, solution[0])
                let got = wanted.intersection(f.eliminations)
                if got.count > best.count { best = got }
            }
            print("Fleur, publié \(i + 1) : \(best.count) retraits sur \(wanted.count) dans une seule boucle")
            #expect(best == wanted, "image \(i)")
        }
    }

    // MARK: - Relecture à part

    static func cells(_ n: InferenceNode) -> Set<Int> { Set(n.cells.cells) }
    static func holds(_ n: InferenceNode, _ solution: Grid) -> Bool { cells(n).contains { solution[$0] == n.digit } }
    /// Deux étapes qui ne peuvent pas être vraies ensemble.
    static func clash(_ a: InferenceNode, _ b: InferenceNode) -> Bool {
        a.digit == b.digit ? cells(a).allSatisfy { x in cells(b).isSubset(of: U.seen(x)) } : cells(a) == cells(b) && cells(a).count == 1
    }
    /// Si ce candidat est vrai, cette étape est fausse.
    static func kills(_ c: CandidateRef, _ n: InferenceNode) -> Bool {
        c.digit == n.digit ? cells(n).isSubset(of: U.seen(c.cell)) : cells(n) == [c.cell]
    }

    /// Chaque condition de l'énoncé, chaque lien et chaque raison, avec des listes ordinaires. Avec la solution : la preuve elle-même.
    static func reread(_ f: Loop, _ s: CoachSolver, _ solution: Grid? = nil) {
        let c = s.candidates
        // Les départs couvrent toute la case, ou toutes les places du chiffre : l'un d'eux est donc vrai.
        #expect(f.options.count >= 3 && f.branches.count == f.options.count && f.ends.count == f.options.count)
        let start = Set(f.options.flatMap(\.candidates))
        if let x = f.startCell { #expect(start == Set(Sudoku.digits(c[x]).map { CandidateRef(cell: x, digit: $0) })) } else {
            let d = f.options[0].digit
            #expect(start == Set(U.zone(f.startUnit).filter { U.has(s, $0, d) }.map { CandidateRef(cell: $0, digit: d) }))
        }
        for i in f.options.indices { for j in f.options.indices where j > i {
            #expect(clash(f.ends[i], f.ends[j]), "deux arrivées peuvent être vraies ensemble")
            #expect(f.options[i] != f.options[j] && f.ends[i] != f.ends[j])
        } }
        if let x = f.endCell { #expect(f.ends.allSatisfy { cells($0) == [x] }) } else { #expect(f.ends.allSatisfy { cells($0).isSubset(of: U.zone(f.endUnit)) }) }
        #expect(f.branches.filter(\.isEmpty).count <= 1 && Set(f.branches.flatMap { $0 }.flatMap { [$0.from.digit, $0.to.digit] }).count > 1)
        for (i, b) in f.branches.enumerated() {
            guard let first = b.first, let last = b.last else { #expect(f.options[i] == f.ends[i]); continue }
            #expect(first.from == f.options[i] && last.to == f.ends[i] && !first.isStrong && last.isStrong)
            for (p, q) in zip(b, b.dropFirst()) { #expect(p.to == q.from && p.isStrong != q.isStrong) }
            for l in b { #expect(CoachTests.isValid(l, c), "\(l)") }
        }
        // Chaque retrait une seule fois, avec sa raison.
        #expect(Set(f.eliminations).count == f.eliminations.count && !f.eliminations.isEmpty)
        for p in f.proofs { for e in p.eliminations {
            #expect(c[e.cell] & Sudoku.bit(e.digit) != 0)
            switch p.gain {
            case .endZone, .endCell: #expect(f.ends.allSatisfy { kills(e, $0) } && (p.gain == .endCell) == (f.endCell != nil))
            case .zone, .cell:
                let l = f.branches[p.branch][p.link]
                #expect(!l.isStrong && kills(e, l.from) && kills(e, l.to) && (p.gain == .cell) == (l.from.digit != l.to.digit))
            case .crossing:
                let l = f.branches[p.branch][p.link]
                #expect(l.isStrong && l.from.digit == e.digit && l.to.digit == e.digit && cells(l.from).contains(e.cell) && cells(l.to).contains(e.cell))
            case .set:
                let l = f.branches[p.branch][p.link]
                guard case .lockedSet(let set, _) = l.reason else { Issue.record("pas d'ensemble"); continue }
                let homes = set.cells.filter { U.has(s, $0, e.digit) }
                #expect(l.isStrong && e.digit != l.from.digit && e.digit != l.to.digit && !homes.isEmpty && Set(homes).isSubset(of: U.seen(e.cell)))
            }
        } }
        guard let solution else { return }
        // Le cœur de la preuve : un départ, une arrivée, et un bout exactement de CHAQUE lien.
        #expect(f.options.filter { holds($0, solution) }.count == 1 && f.ends.filter { holds($0, solution) }.count == 1)
        for l in f.branches.flatMap({ $0 }) { #expect(holds(l.from, solution) != holds(l.to, solution), "\(l)") }
        for e in f.eliminations { #expect(solution[e.cell] != e.digit) }
    }

    /// Les phrases et les images disent ce que la boucle contient.
    static func reread(_ x: CoachStep, _ f: Loop) {
        #expect(x.tactic == .blossomLoop && x.placements.isEmpty && Set(x.eliminations) == Set(f.eliminations))
        let links = f.links, empty = f.branches.filter(\.isEmpty).count
        #expect(x.beats.count == 2 + links + empty + 3 + f.proofs.count + 1)
        #expect(Set(x.beats[0].paint.on) == Set(f.options.flatMap(\.candidates)))
        #expect(Set(x.beats[1].paint.on + x.beats[1].paint.off).isSuperset(of: f.ends.flatMap(\.candidates)))
        // À l'envers : les couleurs de cette branche sont exactement inversées.
        let back = x.beats[2 + links + empty + 1], b = back.paint.links
        guard let i = f.branches.firstIndex(of: b), case .node(let end) = back.lines[0].args[0] else { Issue.record("branche relue inconnue"); return }
        #expect(end == f.ends[i])
        // À l'envers, dans un lien faible p – q : q vrai, p faux.
        for l in b where !l.isStrong {
            #expect(Set(back.paint.off).isSuperset(of: l.from.candidates))
            #expect(Set(back.paint.on + back.paint.off).isSuperset(of: l.to.candidates))
        }
        // Un temps par raison, qui ne montre que ses retraits.
        for (p, b) in zip(f.proofs, x.beats[(2 + links + empty + 3)...]) {
            #expect(Set(b.paint.excluded) == Set(p.eliminations) && b.lines.count == 1)
            let said = b.lines[0].args.flatMap { a -> [Int] in switch a { case .cell(let c): [c]; case .cells(let c): c; default: [] } }
            #expect(Set(said).isSuperset(of: p.eliminations.map(\.cell)))
            // Le lien cité et montré est celui de la preuve.
            guard p.gain != .endZone, p.gain != .endCell else { #expect(Set(b.paint.on + p.eliminations).isSuperset(of: f.ends.flatMap(\.candidates))); continue }
            let l = f.branches[p.branch][p.link], digits = b.lines[0].args.flatMap { a -> [UInt8] in switch a { case .digit(let d): [d]; case .digits(let d): d; default: [] } }
            #expect(b.paint.links == [l] && Set(b.paint.on + b.paint.off + p.eliminations).isSuperset(of: l.from.candidates + l.to.candidates))
            switch p.gain {
            case .cell, .set: #expect(Set(digits).isSuperset(of: [l.from.digit, l.to.digit]))
            default: #expect(b.lines[0].args.prefix(2) == [.node(l.from), .node(l.to)])
            }
        }
    }

    // MARK: - Presque-motifs

    /// Un candidat de plus casse une condition : la même boucle n'est plus rendue, et celle qui l'est se relit entièrement.
    static func broken(_ f: Loop, _ s: CoachSolver, _ seen: inout [String: Int]) {
        func with(_ cell: Int, _ d: UInt8, _ what: String) {
            guard s.values[cell] == 0, !U.has(s, cell, d) else { return }
            var c = s.candidates
            c[cell] |= Sudoku.bit(d)
            let near = CoachSolver(values: s.values, candidates: c, givens: nil)
            seen[what, default: 0] += 1
            guard let g = CoachBoard(near).findBlossomLoop() else { seen["plus rien", default: 0] += 1; return }
            #expect(g.branches != f.branches || g.options != f.options, "\(what) : la boucle cassée est encore rendue")
            reread(g, near)
        }
        if let x = f.startCell { if let d = (UInt8(1)...9).first(where: { !U.has(s, x, $0) }) { with(x, d, "départ oublié dans la case") } } else {
            let d = f.options[0].digit
            if let x = U.zone(f.startUnit).sorted().first(where: { s.values[$0] == 0 && !U.has(s, $0, d) }) { with(x, d, "départ oublié dans la zone") }
        }
        for l in f.branches.flatMap({ $0 }) where l.isStrong {
            switch l.reason {
            case .unit(let u): if let x = U.zone(u).sorted().first(where: { s.values[$0] == 0 && !U.has(s, $0, l.to.digit) }) { with(x, l.to.digit, "troisième place dans un lien fort") }
            case .cell(let x): if let d = (UInt8(1)...9).first(where: { !U.has(s, x, $0) }) { with(x, d, "troisième candidat dans une case") }
            case .lockedSet(let set, let digits): if let d = (UInt8(1)...9).first(where: { !digits.contains($0) }) { with(set.first, d, "chiffre de trop dans un groupe") }
            default: break
            }
        }
    }

    // MARK: - Sûreté

    @Test func everyLinkHasExactlyOneTrueEnd() throws {
        var rng = SeededRandom(seed: 15_31_12), states = 0, hits = 0, loops = 0, links = 0, worst = 0, gains = [Loop.Gain: Int](), near = [String: Int](), rivals = 0, witnessed = 0
        func play(_ puzzle: Grid, _ solution: Grid) throws {
            var s = CoachSolver(values: puzzle.cells, givens: nil, uniqueness: false)
            while true {
                while let single = s.nextStep(upTo: .nakedSingle) { s.apply(single) }
                if s.isSolved { break }
                states += 1
                let board = CoachBoard(s)
                if let f = board.findBlossomLoop() {
                    hits += 1
                    let x = try #require(s.step(using: .blossomLoop))
                    Self.reread(f, s, solution)
                    Self.reread(x, f)
                    try CoachTests.check(x, s, solution)
                    worst = max(worst, x.beats.count)
                    if hits % 10 == 0 { Self.broken(f, s, &near) }
                    // Aucune puissance en plus : chaque retrait a une chaîne forcée depuis les mêmes départs.
                    if hits % 20 == 0 {
                        let g = InferenceGraph(board, .everything(rectangles: false))
                        for e in f.eliminations where !f.options.contains(where: { Self.cells($0).contains(e.cell) && $0.digit == e.digit }) {
                            #expect(f.options.allSatisfy { Self.reaches(g, $0, e) }, "\(e) sans chaîne forcée")
                            rivals += 1
                        }
                    }
                } else { #expect(s.step(using: .blossomLoop) == nil) }
                #expect(CoachBoard.stages.first { $0.tactics == [.blossomLoop] }?.find(board, nil) == nil, "réservée à la fiche et aux exercices")
                if states % 80 == 0, let least = Self.shortest(board) {
                    witnessed += 1
                    #expect((board.findBlossomLoop()?.links ?? .max) <= least, "une boucle plus courte est manquée")
                }
                // Toutes les boucles de cet état, pas seulement la plus courte.
                if states % 4 == 0 {
                    var least = Int.max
                    defer { if let f = board.findBlossomLoop(), min(f.links, least) <= 10 { #expect(f.links == least, "la boucle rendue n'est pas la plus courte") } }
                    _ = board.findBlossomLoop(links: 10) { f in
                        loops += 1
                        least = min(least, f.links)
                        links += f.links
                        for p in f.proofs { gains[p.gain, default: 0] += p.eliminations.count }
                        if loops % 5 == 0 || f.proofs.contains(where: { $0.gain == .crossing || $0.gain == .cell }) {
                            Self.reread(f, s, solution)
                            // Ces retraits sont rares dans la plus courte : leurs phrases et leurs images se vérifient ici.
                            let x = board.blossomStep(f)
                            Self.reread(x, f)
                            do { try CoachTests.check(x, s, solution) } catch { Issue.record(error) }
                        } else {
                            for e in f.eliminations where solution[e.cell] == e.digit { Issue.record("retrait faux \(e)") }
                        }
                    }
                }
                let next = s.nextStep(solution: solution)
                #expect(next?.tactic != .blossomLoop)
                guard let next else { break }
                s.apply(next)
            }
        }
        #if DEBUG
        let grids = (extreme: 0, random: 3)
        #else
        let grids = (extreme: 14, random: 200)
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
        print("Fleur : \(states) états sans singleton, dont \(hard) de grilles extrêmes ; \(hits) sorties, \(worst) temps au plus ; \(loops) boucles, \(links) liens ;",
              gains.sorted { $0.key.rawValue < $1.key.rawValue }.map { "\($0.key) \($0.value)" }.joined(separator: ", "), "; motifs cassés :", near.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", "), "; retraits avec chaîne forcée \(rivals) ; comparées au témoin \(witnessed)")
        #if !DEBUG
        #expect(hard >= 500 && states >= 1000 && hits >= 400 && rivals >= 50 && witnessed >= 5, "\(hard) \(states) \(hits) \(rivals)")
        #expect([Loop.Gain.zone, .cell, .set, .crossing, .endZone, .endCell].allSatisfy { gains[$0, default: 0] >= 20 }, "\(gains)")
        #expect(["départ oublié dans la case", "départ oublié dans la zone", "troisième place dans un lien fort", "troisième candidat dans une case", "chiffre de trop dans un groupe"].allSatisfy { near[$0, default: 0] >= 10 }, "\(near)")
        #endif
    }

    /// Témoin sans élagage : le plus petit nombre de liens d'une boucle utile dont les départs sont des cases seules.
    static func shortest(_ b: CoachBoard) -> Int? {
        let g = InferenceGraph(b, .everything(rectangles: false)), n = g.nodes.count
        var starts: [[Int]] = b.empty.cells.filter { (3...4).contains(b.cand[$0].nonzeroBitCount) }.map { c in Sudoku.digits(b.cand[c]).map { g.find($0, cell: c)! } }
        for u in 0..<27 { for d in UInt8(1)...9 where (3...4).contains(b.inUnit(u, d).count) { starts.append(b.inUnit(u, d).cells.map { g.find(d, cell: $0)! }) } }
        var trees: [Int: (dist: [Int], parent: [Int], via: [Int])] = [:], best = Int.max
        for a in Set(starts.flatMap { $0 }) {
            var dist = [Int](repeating: 0, count: n * 2), parent = [Int](repeating: -1, count: n * 2), via = parent, queue = [a * 2 + 1], head = 0
            dist[a * 2 + 1] = 1
            while head < queue.count {
                let x = queue[head]; head += 1
                for (y, why) in x % 2 == 0 ? g.strong[x / 2].map({ (Int($0.to) * 2 + 1, Int($0.reason)) }) : g.weak[x / 2].map({ (Int($0) * 2, -1) }) where dist[y] == 0 {
                    dist[y] = dist[x] + 1; parent[y] = x; via[y] = why; queue.append(y)
                }
            }
            trees[a] = (dist, parent, via)
        }
        func branch(_ a: Int, _ e: Int) -> [InferenceLink] {
            var path: [Int] = [], x = e * 2 + 1
            while x >= 0 { path.insert(x, at: 0); x = trees[a]!.parent[x] }
            return g.links(path, path.map { trees[a]!.via[$0] })
        }
        for s in starts {
            let near = s.map { a in (0..<n).filter { let k = trees[a]!.dist[$0 * 2 + 1]; return k > 0 && k <= 7 } }
            func go(_ i: Int, _ ends: [Int], _ sum: Int) {
                guard sum < best, sum <= 14 else { return }
                if i == s.count {
                    let nodes = ends.map { g.nodes[$0] }, cell = nodes.allSatisfy { $0.isSingle && $0.cells == nodes[0].cells } ? nodes[0].cells.first : nil
                    let shared = nodes.reduce(CellSet()) { $0 | $1.cells }.commonUnits, branches = zip(s, ends).map { branch($0, $1) }
                    guard cell != nil || !shared.isEmpty, Set(ends) != Set(s), zip(s, ends).filter({ $0 == $1 }).count <= 1,
                          Set(branches.flatMap { $0 }.flatMap { [$0.from.digit, $0.to.digit] }).count > 1, !b.blossomProofs(branches, nodes, endCell: cell).isEmpty else { return }
                    best = sum
                    return
                }
                for e in near[i] where ends.allSatisfy({ $0 != e && clash(g.nodes[$0], g.nodes[e]) }) { go(i + 1, ends + [e], sum + trees[s[i]]!.dist[e * 2 + 1] - 1) }
            }
            go(0, [], 0)
        }
        return best == .max ? nil : best
    }

    /// « `a` vrai » rend-il ce candidat faux, lien après lien ?
    static func reaches(_ g: InferenceGraph, _ a: InferenceNode, _ e: CandidateRef) -> Bool {
        guard let start = g.nodes.firstIndex(of: a), let goal = g.find(e.digit, cell: e.cell) else { return false }
        var seen = Set([start * 2 + 1]), queue = [start * 2 + 1]
        while let x = queue.popLast() {
            if x == goal * 2 { return true }
            for y in x % 2 == 0 ? g.strong[x / 2].map({ Int($0.to) * 2 + 1 }) : g.weak[x / 2].map({ Int($0) * 2 }) where seen.insert(y).inserted { queue.append(y) }
        }
        return false
    }
}

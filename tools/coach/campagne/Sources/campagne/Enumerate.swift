@testable import SudokuKit

/// TOUS les coups d'une technique dans un état, d'après sa définition. Le Coach s'arrête au premier ; ici on va au bout.
/// `nil` : pas d'énumération pour cette technique, on ne connaît que les coups trouvés par sondage (`probe`).
///
/// Écrit à part des recherches du Coach pour les motifs (singletons, ensembles, poissons, ailes, rectangles, coloriage, ALS) ; le
/// graphe des chaînes et le comptage des anneaux sont les siens, parcourus en entier. `campagne recouper` compare aux deux.
struct Enumerator {
    let b: CoachBoard
    let t: Tactic
    private(set) var found: [CampaignMove] = []
    private var keys = Set<CampaignMove>()

    static func moves(_ t: Tactic, _ s: CoachSolver) -> [CampaignMove]? {
        var e = Enumerator(b: CoachBoard(s), t: t)
        return e.run() ? e.found : nil
    }

    private init(b: CoachBoard, t: Tactic) { self.b = b; self.t = t }

    private mutating func add(_ elim: [CandidateRef], _ place: [Placement] = []) {
        guard !elim.isEmpty || !place.isEmpty else { return }
        let m = CampaignMove(tactic: t, placements: place, eliminations: Array(Set(elim)))
        if keys.insert(m).inserted { found.append(m) }
    }

    private func at(_ u: Int, _ d: UInt8) -> [Int] { Sudoku.units[u].filter { b.cand[$0] & Sudoku.bit(d) != 0 } }
    private func all(_ cells: [Int], _ mask: UInt16) -> [CandidateRef] { b.refs(cells, mask: mask) }
    private func free(_ u: Int) -> [Int] { Sudoku.units[u].filter { b.values[$0] == 0 } }
    /// Cases candidates pour d qui voient toutes celles-là.
    private func seeing(_ cells: [Int], _ d: UInt8) -> [Int] { (0..<81).filter { c in b.cand[c] & Sudoku.bit(d) != 0 && cells.allSatisfy { Sudoku.sees(c, $0) } } }

    private mutating func run() -> Bool {
        switch t {
        case .fullHouse: for u in 0..<27 { let f = free(u); if f.count == 1, b.cand[f[0]].nonzeroBitCount == 1 { add([], [Placement(cell: f[0], digit: Sudoku.digits(b.cand[f[0]])[0])]) } }
        case .hiddenSingleBox, .hiddenSingleLine:
            for u in t == .hiddenSingleBox ? 18..<27 : 0..<18 { for d in UInt8(1)...9 { let p = at(u, d); if p.count == 1 { add([], [Placement(cell: p[0], digit: d)]) } } }
        case .nakedSingle: for c in 0..<81 where b.values[c] == 0 && b.cand[c].nonzeroBitCount == 1 { add([], [Placement(cell: c, digit: Sudoku.digits(b.cand[c])[0])]) }
        case .pointing, .claiming:
            for u in t == .pointing ? 18..<27 : 0..<18 { for d in UInt8(1)...9 {
                let p = at(u, d)
                guard p.count >= 2 else { continue }
                for o in 0..<27 where o != u && p.allSatisfy(Sudoku.units[o].contains) { add(at(o, d).filter { !p.contains($0) }.map { CandidateRef(cell: $0, digit: d) }) }
            } }
        case .lockedPair, .lockedTriple:
            let n = t == .lockedPair ? 2 : 3
            for x in 18..<27 { for l in 0..<18 { for g in combinations(free(x).filter(Sudoku.units[l].contains), n) where b.union(g).nonzeroBitCount == n {
                let inBox = all(free(x).filter { !g.contains($0) }, b.union(g)), inLine = all(free(l).filter { !g.contains($0) }, b.union(g))
                if !inBox.isEmpty && !inLine.isEmpty { add(inBox + inLine) }
            } } }
        case .nakedPair, .nakedTriple, .nakedQuad:
            let n = t == .nakedPair ? 2 : t == .nakedTriple ? 3 : 4
            for u in 0..<27 { for g in combinations(free(u), n) where b.union(g).nonzeroBitCount == n { add(all(free(u).filter { !g.contains($0) }, b.union(g))) } }
        case .hiddenPair, .hiddenTriple, .hiddenQuad:
            let n = t == .hiddenPair ? 2 : t == .hiddenTriple ? 3 : 4
            for u in 0..<27 { for ds in combinations((UInt8(1)...9).filter { !at(u, $0).isEmpty }, n) {
                let cells = Set(ds.flatMap { at(u, $0) })
                if cells.count == n { add(all(cells.sorted(), ~ds.reduce(0) { $0 | Sudoku.bit($1) })) }
            } }
        case .almostLockedPair, .almostLockedTriple: almostLocked(t == .almostLockedPair ? 2 : 3)
        case .xWing, .swordfish, .jellyfish: fish(t == .xWing ? 2 : t == .swordfish ? 3 : 4, fins: false, sashimi: false)
        case .finnedXWing, .sashimiXWing: fish(2, fins: true, sashimi: t == .sashimiXWing)
        case .finnedSwordfish, .sashimiSwordfish: fish(3, fins: true, sashimi: t == .sashimiSwordfish)
        case .finnedJellyfish, .sashimiJellyfish: fish(4, fins: true, sashimi: t == .sashimiJellyfish)
        case .xyWing: wings(pivot: 2)
        case .xyzWing: wings(pivot: 3)
        case .wWing:
            for p in combinations(b.bivalue, 2) where b.cand[p[0]] == b.cand[p[1]] { for x in Sudoku.digits(b.cand[p[0]]) {
                let z = Sudoku.digits(b.cand[p[0]] & ~Sudoku.bit(x))[0]
                let bridge = (0..<27).contains { u in
                    let s = at(u, x)
                    return s.count == 2 && !s.contains(p[0]) && !s.contains(p[1]) && (Sudoku.sees(p[0], s[0]) && Sudoku.sees(p[1], s[1]) || Sudoku.sees(p[0], s[1]) && Sudoku.sees(p[1], s[0]))
                }
                if bridge { add(seeing(p, z).map { CandidateRef(cell: $0, digit: z) }) }
            } }
        case .uniqueRectangle1, .uniqueRectangle2, .uniqueRectangle3, .uniqueRectangle4, .uniqueRectangle5, .uniqueRectangle6, .hiddenRectangle: rectangles()
        case .bugPlusOne:
            // Une seule case peut avoir trois candidats : le coup est unique par définition.
            if let s = b.bugPlusOne() { add(s.eliminations, s.placements) }
        case .simpleColoring, .medusa: coloring(t == .medusa)
        case .xyzRing: b.counts(size: 3, twice: 1, slack: 1) { rings($0, $1, $2); return 3 }
        case .fatRing:
            for r in 0..<9 { for k in 9..<18 {
                b.counts(size: 8, twice: 2, slack: 2, in: CellSet.units[r] | CellSet.units[k]) { cells, most, sum in
                    if cells.count >= 4 || sum == 5 { rings(cells, most, sum) }
                    return 8
                }
            } }
        case .wxyzWing: pairedSets([4]); paths(.lockedSets, nodes: 4, [.wxyzWing])
        case .alsXZ: pairedSets(Array(2...10)); paths(.lockedSets, nodes: 4, nil)
        case .skyscraper, .twoStringKite, .crane: paths(.digit, nodes: 4, [t])
        case .emptyRectangle: paths(.groupedDigit, nodes: 4, [t])
        case .mWing, .sWing, .hWing, .lWing: paths(.basic, nodes: 6, [t])
        // Une chaîne plus courte de la même famille porte un autre nom, mais c'est aussi un coup de cette technique.
        case .xChain: chains(.digit)
        case .groupedXChain: chains(.groupedDigit)
        case .xyChain: chains(.bivalue)
        case .aic: chains(.basic)
        case .groupedAIC: chains(.grouped)
        case .alsXYWing: chains(.lockedSets, nodes: 6)
        case .alsChain: chains(.lockedSets)
        case .alsWWing: chains(.everything(rectangles: false), nodes: 6, names: [.alsWWing])
        case .alsAIC: chains(.everything(rectangles: false))
        case .rectangleAIC: chains(.everything(rectangles: true), names: [.rectangleAIC])
        default: return false
        }
        return true
    }

    // MARK: - Motifs

    private mutating func almostLocked(_ n: Int) {
        for x in 18..<27 { for l in 0..<18 { for (near, far) in [(l, x), (x, l)] {
            let cross = Sudoku.units[near].filter(Sudoku.units[far].contains)
            guard !cross.isEmpty else { continue }
            let beside = free(near).filter { !cross.contains($0) }
            for a in combinations(beside, n - 1) where b.union(a).nonzeroBitCount == n {
                let ds = Sudoku.digits(b.union(a)), places = Set(ds.flatMap { at(far, $0) })
                let q = places.filter { !cross.contains($0) }
                guard ds.allSatisfy({ !at(far, $0).isEmpty }), q.count == n - 1, places.count > q.count else { continue }
                add(all(beside.filter { !a.contains($0) }, b.union(a)) + all(q.sorted(), ~b.union(a)))
            }
        } } }
    }

    private mutating func fish(_ n: Int, fins: Bool, sashimi: Bool) {
        for d in UInt8(1)...9 { for (base, cover) in [(0..<9, 9..<18), (9..<18, 0..<9)] {
            for lines in combinations(base.filter { !at($0, d).isEmpty }, n) {
                let cells = lines.flatMap { at($0, d) }
                // Une ligne qui n'a qu'une place est un singleton ; la nageoire tient dans un bloc.
                guard fins || lines.allSatisfy({ at($0, d).count >= 2 }) else { continue }
                for covers in combinations(Array(cover), n) {
                    let covered = covers.flatMap { at($0, d) }, out = cells.filter { !covered.contains($0) }
                    guard out.isEmpty != fins, covers.allSatisfy({ k in cells.contains(where: Sudoku.units[k].contains) }) || fins else { continue }
                    var elim = covered.filter { !cells.contains($0) }
                    if fins {
                        guard Set(out.map(Sudoku.box)).count == 1 else { continue }
                        let body = lines.map { at($0, d).filter(covered.contains).count }
                        guard !body.contains(0), body.contains(1) == sashimi else { continue }
                        elim = elim.filter { e in out.allSatisfy { Sudoku.sees(e, $0) } }
                    }
                    add(elim.map { CandidateRef(cell: $0, digit: d) })
                }
            }
        } }
    }

    private mutating func wings(pivot n: Int) {
        for p in 0..<81 where b.values[p] == 0 && b.cand[p].nonzeroBitCount == n {
            for w in combinations(b.bivalue.filter { Sudoku.sees($0, p) }, 2) where b.cand[w[0]] != b.cand[w[1]] {
                let z = b.cand[w[0]] & b.cand[w[1]], three = b.cand[p] | b.cand[w[0]] | b.cand[w[1]]
                guard z.nonzeroBitCount == 1, three.nonzeroBitCount == 3, n == 3 || b.cand[p] & z == 0 else { continue }
                let d = Sudoku.digits(z)[0]
                add(seeing(n == 3 ? [p] + w : w, d).map { CandidateRef(cell: $0, digit: d) })
            }
        }
    }

    private mutating func rectangles() {
        for r1 in 0..<9 { for r2 in (r1 + 1)..<9 { for c1 in 0..<9 { for c2 in (c1 + 1)..<9 where (r1 / 3 == r2 / 3) != (c1 / 3 == c2 / 3) {
            let r = [r1 * 9 + c1, r1 * 9 + c2, r2 * 9 + c1, r2 * 9 + c2]
            let common = r.reduce(Sudoku.allDigits) { $0 & b.cand[$1] }
            guard common.nonzeroBitCount >= 2 else { continue }
            for ab in combinations(Sudoku.digits(common), 2) { rectangle(r, ab[0], ab[1]) }
        } } } }
    }

    private mutating func rectangle(_ r: [Int], _ a: UInt8, _ c: UInt8) {
        let ab = Sudoku.bit(a) | Sudoku.bit(c), roof = r.filter { b.cand[$0] != ab }, extra = b.union(roof) & ~ab
        let line = roof.count == 2 ? Sudoku.units.indices.filter { u in roof.allSatisfy(Sudoku.units[u].contains) } : []
        let aligned = line.contains { $0 < 18 }
        switch t {
        case .uniqueRectangle1: if roof.count == 1 { add(all(roof, ab)) }
        case .uniqueRectangle2, .uniqueRectangle5:
            guard roof.count >= 2, extra.nonzeroBitCount == 1, aligned == (t == .uniqueRectangle2) else { return }
            let x = Sudoku.digits(extra)[0]
            add(seeing(roof, x).map { CandidateRef(cell: $0, digit: x) })
        case .uniqueRectangle3:
            guard aligned, extra.nonzeroBitCount >= 2 else { return }
            for u in line { let f = free(u).filter { !r.contains($0) }; for k in 1...max(1, f.count) where k <= f.count { for g in combinations(f, k) {
                let mask = extra | b.union(g)
                if mask.nonzeroBitCount == k + 1 { add(all(f.filter { !g.contains($0) }, mask)) }
            } } }
        case .uniqueRectangle4:
            guard aligned else { return }
            for u in line { for (x, y) in [(a, c), (c, a)] where at(u, x).sorted() == roof.sorted() { add(all(roof, Sudoku.bit(y))) } }
        case .uniqueRectangle6:
            guard roof.count == 2, !aligned else { return }
            for x in [a, c] { for lines in [[Sudoku.row(r[0]), Sudoku.row(r[3])], [9 + Sudoku.col(r[0]), 9 + Sudoku.col(r[3])]] {
                if lines.allSatisfy({ at($0, x).allSatisfy(r.contains) }) { add(all(roof, Sudoku.bit(x))) }
            } }
        default: // rectangle caché
            for i in 0..<4 where b.cand[r[i]] == ab {
                let o = r[3 - i]
                for (x, y) in [(a, c), (c, a)] where at(Sudoku.row(o), x).allSatisfy(r.contains) && at(9 + Sudoku.col(o), x).allSatisfy(r.contains) { add([CandidateRef(cell: o, digit: y)]) }
            }
        }
    }

    private mutating func coloring(_ multi: Bool) {
        var color: [CandidateRef: Int] = [:]
        for d in UInt8(1)...9 { for c in 0..<81 where b.cand[c] & Sudoku.bit(d) != 0 {
            let start = CandidateRef(cell: c, digit: d)
            guard color[start] == nil else { continue }
            var group = [start], i = 0
            color[start] = 0
            while i < group.count {
                let k = group[i]; i += 1
                var mates = Sudoku.unitsOfCell[k.cell].compactMap { u -> CandidateRef? in
                    let p = at(u, k.digit)
                    return p.count == 2 ? CandidateRef(cell: p[0] == k.cell ? p[1] : p[0], digit: k.digit) : nil
                }
                if multi, b.cand[k.cell].nonzeroBitCount == 2 { mates.append(CandidateRef(cell: k.cell, digit: Sudoku.digits(b.cand[k.cell] & ~Sudoku.bit(k.digit))[0])) }
                for m in mates where color[m] == nil { color[m] = 1 - color[k]!; group.append(m) }
            }
            guard group.count >= 4 else { continue }
            func clash(_ x: CandidateRef, _ y: CandidateRef) -> Bool { x != y && (x.cell == y.cell || x.digit == y.digit && Sudoku.sees(x.cell, y.cell)) }
            let sides = [0, 1].map { s in group.filter { color[$0] == s } }
            for s in sides {
                let empties = (0..<81).contains { c in b.values[c] == 0 && !group.contains { $0.cell == c } && Sudoku.digits(b.cand[c]).allSatisfy { d in s.contains { $0.digit == d && Sudoku.sees($0.cell, c) } } }
                if empties || s.contains(where: { x in s.contains { clash(x, $0) } }) { add(s) }
            }
            add((0..<81).flatMap { c in Sudoku.digits(b.cand[c]).map { CandidateRef(cell: c, digit: $0) } }.filter { x in !group.contains(x) && sides.allSatisfy { $0.contains { clash(x, $0) } } })
        } }
    }

    /// Le même anneau que `CoachBoard.ring`, avec chaque zone d'appui possible.
    private mutating func rings(_ cells: [Int], _ most: [Int], _ sum: Int) {
        let doubles = (UInt8(1)...9).filter { most[Int($0)] == 2 }
        guard !doubles.isEmpty, sum - doubles.count == cells.count else { return }
        let group = CellSet(cells), units = doubles.map { b.supports($0, b.places[Int($0)] & group) }
        guard units.allSatisfy({ !$0.isEmpty }) else { return }
        var sets = [b.countEliminations(cells, most.map { min($0, 1) }, cells.count).filter { !doubles.contains($0.digit) }]
        for (z, list) in zip(doubles, units) { sets = list.flatMap { u in let e = b.supportEliminations(z, b.places[Int(z)] & group, u); return sets.map { $0 + e } } }
        for s in sets { add(s) }
    }

    /// Deux ensembles presque verrouillés sans case commune, de `totals` cases en tout.
    private mutating func pairedSets(_ totals: [Int]) {
        let sets = b.lockedSets(upTo: 5)
        for (i, x) in sets.enumerated() { for y in sets[(i + 1)...] where (x.mask & y.mask).nonzeroBitCount >= 2 && (x.cells & y.cells).isEmpty && totals.contains(x.cells.count + y.cells.count) {
            let common = Sudoku.digits(x.mask & y.mask)
            let tied = common.filter { d in (b.places[Int(d)] & y.cells).isSubset(of: (b.places[Int(d)] & x.cells).seenByAll) }
            guard !tied.isEmpty else { continue }
            func lost(_ d: UInt8, _ s: CellSet) -> [CandidateRef] { b.refs(b.places[Int(d)] & (b.places[Int(d)] & s).seenByAll, d) }
            for z in common where tied.contains(where: { $0 != z }) { add(lost(z, x.cells | y.cells)) }
            if tied.count >= 2 { for p in combinations(tied, 2) {
                add(p.flatMap { lost($0, x.cells | y.cells) } + Sudoku.digits(x.mask).filter { !p.contains($0) }.flatMap { lost($0, x.cells) } + Sudoku.digits(y.mask).filter { !p.contains($0) }.flatMap { lost($0, y.cells) })
            } }
        } }
    }

    // MARK: - Chaînes

    /// Ce que prouve une suite d'états (`nœud * 2 + 1` = vrai), du premier faux au dernier vrai.
    private mutating func conclude(_ g: InferenceGraph, _ states: [Int], _ via: [Int], _ names: [Tactic]?) {
        let a = states[0] / 2, z = states[states.count - 1] / 2, first = g.nodes[a], last = g.nodes[z]
        let closes = z != a && (first.digit == last.digit ? last.cells.isSubset(of: g.seen[a]) : g.cellWeak && first.isSingle && first.cells == last.cells)
        if a == z, first.isSingle {
            if names == nil || names!.contains(CoachBoard.name(g.links(states, via), ring: false)) {
                add([], [Placement(cell: first.cells.first, digit: first.digit)])
                add(b.refs(b.places[Int(first.digit)] & g.seen[a], first.digit))
            }
            return
        }
        let open = a == z ? b.refs(b.places[Int(first.digit)] & g.seen[a], first.digit) : b.incompatible(with: first, and: last)
        guard closes || !open.isEmpty else { return }
        var links = g.links(states, via)
        if closes { links.append(InferenceLink(from: last, to: first, isStrong: false, reason: g.weakReason(last, first))) }
        if let names, !names.contains(CoachBoard.name(links, ring: closes)) { return }
        add(open)
        guard closes else { return }
        var ring: [CandidateRef] = []
        for l in links {
            if !l.isStrong { ring += b.incompatible(with: l.from, and: l.to) }
            if l.isStrong, case .lockedSet(let cells, let digits) = l.reason {
                for d in digits where d != l.from.digit && d != l.to.digit { ring += b.refs(b.places[Int(d)] & (b.places[Int(d)] & cells).seenByAll, d) }
            }
        }
        add(ring)
    }

    /// Toutes les paires de bouts reliées par une chaîne, chacune par son plus court chemin, sans limite de longueur (ou `nodes`).
    private mutating func chains(_ kind: InferenceGraph.Kind, nodes limit: Int = .max, names: [Tactic]? = nil) {
        let g = InferenceGraph(b, kind), n = g.nodes.count, least = names == [.rectangleAIC] ? 2 : 4
        for a in 0..<n where !g.strong[a].isEmpty {
            var dist = [Int](repeating: 0, count: n * 2), parent = [Int](repeating: -1, count: n * 2), via = parent
            var queue = [a * 2], head = 0
            dist[a * 2] = 1
            while head < queue.count {
                let s = queue[head]; head += 1
                if s % 2 == 1, dist[s] >= least {
                    var states: [Int] = [], x = s
                    while x >= 0 { states.append(x); x = parent[x] }
                    states.reverse()
                    conclude(g, states, states.map { via[$0] }, names)
                }
                guard dist[s] < limit else { continue }
                if s % 2 == 0 { for e in g.strong[s / 2] where dist[Int(e.to) * 2 + 1] == 0 { let k = Int(e.to) * 2 + 1; dist[k] = dist[s] + 1; parent[k] = s; via[k] = Int(e.reason); queue.append(k) } }
                else { for m in g.weak[s / 2] where dist[Int(m) * 2] == 0 { let k = Int(m) * 2; dist[k] = dist[s] + 1; parent[k] = s; queue.append(k) } }
            }
        }
    }

    /// Tous les chemins de ce nombre exact de maillons, pour les motifs qui ont un nom : deux chemins entre les mêmes bouts peuvent
    /// porter deux noms.
    private mutating func paths(_ kind: InferenceGraph.Kind, nodes: Int, _ names: [Tactic]?) {
        let g = InferenceGraph(b, kind)
        var states: [Int] = [], via: [Int] = []
        func grow(_ e: inout Enumerator) {
            if states.count == nodes { e.conclude(g, states, via, names); return }
            let s = states[states.count - 1]
            if s % 2 == 0 {
                for x in g.strong[s / 2] { states.append(Int(x.to) * 2 + 1); via.append(Int(x.reason)); grow(&e); states.removeLast(); via.removeLast() }
            } else {
                for m in g.weak[s / 2] where !states.contains(Int(m) * 2) { states.append(Int(m) * 2); via.append(-1); grow(&e); states.removeLast(); via.removeLast() }
            }
        }
        for a in g.nodes.indices where !g.strong[a].isEmpty { states = [a * 2]; via = [-1]; grow(&self) }
    }
}

/// Les coups que le Coach rend quand on lui montre le même état sous `n` présentations différentes. `last` : dernière présentation qui
/// a donné un coup nouveau ; `once` : coups vus une seule fois (beaucoup = il en manque sans doute).
func probe(_ e: PracticeExercise, solution: Grid, times n: Int, seed: UInt64) -> (moves: [CampaignMove], last: Int, once: Int) {
    var seen: [CampaignMove: Int] = [:], order: [CampaignMove] = [], last = 0, rng = SeededRandom(seed: seed)
    for k in 0..<n {
        let move = PracticeMove(for: e, rng: &rng), v = move.apply(e), full = Grid(cells: move.apply(solution.cells))
        guard let s = v.solver.step(using: e.tactic, solution: full) else { continue }
        var back = [UInt8](repeating: 0, count: 10)
        for d in 1...9 { back[Int(move.digits[d])] = UInt8(d) }
        let m = CampaignMove(tactic: e.tactic, placements: s.placements.map { Placement(cell: move.source[$0.cell], digit: back[Int($0.digit)]) },
                             eliminations: s.eliminations.map { CandidateRef(cell: move.source[$0.cell], digit: back[Int($0.digit)]) })
        if seen[m] == nil { order.append(m); last = k + 1 }
        seen[m, default: 0] += 1
    }
    return (order, last, seen.values.count { $0 == 1 })
}

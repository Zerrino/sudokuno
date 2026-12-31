/// Les chaînes d'inférences, toutes issues d'un même graphe.
///
/// Un maillon est un chiffre dans une case ou un groupe de cases ; il est VRAI si le chiffre est dans l'une d'elles.
/// - lien fort A = B : si A est faux, B est vrai ;
/// - lien faible A – B : si A est vrai, B est faux.
/// Chaque lien est une implication prouvée par une seule règle visible (une case, une unité, un ensemble presque verrouillé
/// ou un rectangle) : toute chaîne trouvée est donc une preuve, quels que soient les liens empruntés.
struct InferenceGraph {
    /// Quels liens admettre. Chaque famille de chaînes a son graphe, le plus petit possible.
    enum Kind: Equatable {
        case digit, groupedDigit, bivalue, basic, grouped, lockedSets, everything(rectangles: Bool)
    }

    struct Edge { let to: Int32; let reason: Int32 }

    private(set) var nodes: [InferenceNode] = []
    private(set) var seen: [CellSet] = []
    private(set) var strong: [[Edge]] = []
    private(set) var weak: [[Int32]] = []
    private(set) var reasons: [LinkReason] = []
    private var index: [InferenceNode: Int] = [:]
    /// Liens faibles à l'intérieur d'une case.
    let cellWeak: Bool

    /// Taille maximale d'un ensemble presque verrouillé dans une chaîne : au-delà, personne ne le repère.
    static let maxLockedSet = 5

    init(_ b: CoachBoard, _ kind: Kind) {
        let groups: Bool, units: Bool, cells: Bool, sets: Bool, rectangles: Bool
        switch kind {
        case .digit: (groups, units, cells, sets, rectangles) = (false, true, false, false, false)
        case .groupedDigit: (groups, units, cells, sets, rectangles) = (true, true, false, false, false)
        case .bivalue: (groups, units, cells, sets, rectangles) = (false, false, true, false, false)
        case .basic: (groups, units, cells, sets, rectangles) = (false, true, true, false, false)
        case .grouped: (groups, units, cells, sets, rectangles) = (true, true, true, false, false)
        case .lockedSets: (groups, units, cells, sets, rectangles) = (false, false, true, true, false)
        case .everything(let r): (groups, units, cells, sets, rectangles) = (true, true, true, true, r)
        }
        cellWeak = units && cells

        for c in b.empty.cells { for d in Sudoku.digits(b.cand[c]) { _ = node(d, CellSet([c])) } }
        if units {
            for u in 0..<27 {
                for d in UInt8(1)...9 {
                    let spots = b.inUnit(u, d)
                    guard spots.count >= 2 else { continue }
                    var members = spots.cells.map { CellSet([$0]) }
                    if groups {
                        let crossing = u < 18 ? Array(18..<27) : Array(0..<18)
                        members += crossing.map { spots & CellSet.units[$0] }.filter { $0.count >= 2 && $0 != spots }
                    }
                    var reason = -1
                    for i in members.indices { for j in members.indices where j > i && (members[i] | members[j]) == spots {
                        if reason < 0 { reasons.append(.unit(u)); reason = reasons.count - 1 }
                        connect(node(d, members[i]), node(d, members[j]), reason)
                    } }
                }
            }
        }
        if cells {
            for c in b.bivalue {
                let ds = Sudoku.digits(b.cand[c])
                reasons.append(.cell(c))
                connect(node(ds[0], CellSet([c])), node(ds[1], CellSet([c])), reasons.count - 1)
            }
        }
        if sets {
            for s in b.lockedSets(upTo: Self.maxLockedSet) where s.cells.count >= 2 {
                reasons.append(.lockedSet(cells: s.cells, digits: Sudoku.digits(s.mask)))
                let r = reasons.count - 1
                let ends = Sudoku.digits(s.mask).map { node($0, b.places[Int($0)] & s.cells) }
                for i in ends.indices { for j in ends.indices where j > i { connect(ends[i], ends[j], r) } }
            }
        }
        if rectangles {
            for o in b.openRectangles() {
                let ab = Sudoku.bit(o.a) | Sudoku.bit(o.b)
                let extra = Sudoku.digits(b.union(o.cells) & ~ab)
                guard extra.count == 2 else { continue }
                reasons.append(.rectangle(cells: CellSet(o.cells), digits: [o.a, o.b]))
                let ends = extra.map { node($0, b.places[Int($0)] & CellSet(o.cells)) }
                connect(ends[0], ends[1], reasons.count - 1)
            }
        }

        // Liens faibles : même chiffre, sans case commune, chaque case de l'un voit chaque case de l'autre.
        seen = nodes.map(\.cells.seenByAll)
        weak = [[Int32]](repeating: [], count: nodes.count)
        var byDigit = [[Int]](repeating: [], count: 10)
        for (i, n) in nodes.enumerated() { byDigit[Int(n.digit)].append(i) }
        for list in byDigit {
            for i in list { for j in list where nodes[j].cells.isSubset(of: seen[i]) { weak[i].append(Int32(j)) } }
        }
        if cellWeak {
            for (i, n) in nodes.enumerated() where n.isSingle {
                for d in Sudoku.digits(b.cand[n.cells.first]) where d != n.digit { weak[i].append(Int32(index[InferenceNode(d, n.cells)]!)) }
            }
        }
    }

    private mutating func node(_ d: UInt8, _ cells: CellSet) -> Int {
        let n = InferenceNode(d, cells)
        if let i = index[n] { return i }
        nodes.append(n)
        strong.append([])
        index[n] = nodes.count - 1
        return nodes.count - 1
    }

    private mutating func connect(_ a: Int, _ b: Int, _ reason: Int) {
        // Un même lien peut avoir plusieurs raisons : la première, la plus simple, suffit.
        guard a != b, !strong[a].contains(where: { $0.to == b }) else { return }
        strong[a].append(Edge(to: Int32(b), reason: Int32(reason)))
        strong[b].append(Edge(to: Int32(a), reason: Int32(reason)))
    }

    func find(_ d: UInt8, cell: Int) -> Int? { index[InferenceNode(d, cell: cell)] }

    /// Pourquoi `a` et `b` s'excluent.
    func weakReason(_ a: InferenceNode, _ b: InferenceNode) -> LinkReason {
        if a.digit != b.digit { return .cell(a.cells.first) }
        return (a.cells | b.cells).commonUnits.first.map { .unit($0) } ?? .sight
    }

    /// Reconstruit les liens d'un chemin d'états (`nœud * 2 + 1` = vrai) à partir des raisons des liens forts.
    func links(_ states: [Int], _ via: [Int]) -> [InferenceLink] {
        zip(states, states.dropFirst()).enumerated().map { i, pair in
            let from = nodes[pair.0 / 2], to = nodes[pair.1 / 2]
            let isStrong = pair.0 % 2 == 0
            return InferenceLink(from: from, to: to, isStrong: isStrong, reason: isStrong ? reasons[via[i + 1]] : weakReason(from, to))
        }
    }
}

/// Un ensemble presque verrouillé : N cases d'une même unité, N + 1 chiffres.
struct LockedSet: Hashable { let cells: CellSet; let mask: UInt16 }

extension CoachBoard {
    /// Les ensembles presque verrouillés, du plus petit au plus grand.
    func lockedSets(upTo size: Int) -> [LockedSet] {
        var out: [LockedSet] = []
        var known = Set<CellSet>()
        for n in 1...size {
            for u in 0..<27 {
                let free = (empty & CellSet.units[u]).cells.filter { cand[$0].nonzeroBitCount <= n + 1 }
                guard free.count >= n else { continue }
                for combo in combinations(free, n) {
                    let mask = union(combo)
                    guard mask.nonzeroBitCount == n + 1, known.insert(CellSet(combo)).inserted else { continue }
                    out.append(LockedSet(cells: CellSet(combo), mask: mask))
                }
            }
        }
        return out
    }

    // MARK: - Ce qu'une chaîne prouve

    /// « A ou Z est vrai » : tout candidat incompatible avec les deux est faux.
    func incompatible(with a: InferenceNode, and z: InferenceNode) -> [CandidateRef] {
        if a.digit == z.digit { return refs(places[Int(a.digit)] & (a.cells | z.cells).seenByAll, a.digit) }
        var out: [CandidateRef] = []
        if a.isSingle, a.cells == z.cells {
            let c = a.cells.first
            return Sudoku.digits(cand[c] & ~Sudoku.bit(a.digit) & ~Sudoku.bit(z.digit)).map { CandidateRef(cell: c, digit: $0) }
        }
        for (x, y) in [(a, z), (z, a)] where x.isSingle {
            // Si x est vrai, sa case est prise ; si y est vrai, il exclut son chiffre de cette case.
            let c = x.cells.first
            if cand[c] & Sudoku.bit(y.digit) != 0, y.cells.isSubset(of: CellSet.peers[c]) { out.append(CandidateRef(cell: c, digit: y.digit)) }
        }
        return out
    }

    /// Dans une boucle, tous les liens comptent : chaque lien faible est « l'un ou l'autre, exactement »,
    /// et chaque ensemble traversé contient tous ses autres chiffres.
    private func ringEliminations(_ links: [InferenceLink]) -> [CandidateRef] {
        var out: [CandidateRef] = []
        for l in links {
            if !l.isStrong { out += incompatible(with: l.from, and: l.to) }
            if l.isStrong, case .lockedSet(let cells, let digits) = l.reason {
                for d in digits where d != l.from.digit && d != l.to.digit {
                    out += refs(places[Int(d)] & (places[Int(d)] & cells).seenByAll, d)
                }
            }
        }
        return out.uniqued()
    }

    // MARK: - Recherche

    /// La chaîne la plus courte de ce graphe qui sert à quelque chose, si elle porte le nom demandé.
    func chain(_ kind: InferenceGraph.Kind, maxNodes: Int = 24, only: Tactic) -> CoachStep? {
        let g = InferenceGraph(self, kind)
        let n = g.nodes.count
        var dist = [Int](repeating: 0, count: n * 2)
        var parent = [Int](repeating: -1, count: n * 2)
        var via = [Int](repeating: -1, count: n * 2)
        var queue: [Int] = []
        var best: (links: [InferenceLink], elim: [CandidateRef], placement: Placement?, ring: Bool)?
        var bestLength = maxNodes + 1
        // Un rectangle conclut parfois avec un seul lien ; ailleurs, un lien seul n'apprend rien de neuf.
        let minNodes = only == .rectangleAIC ? 2 : 4

        for a in 0..<n where !g.strong[a].isEmpty {
            for s in queue { dist[s] = 0 }
            queue.removeAll(keepingCapacity: true)
            let start = a * 2
            dist[start] = 1; parent[start] = -1
            queue.append(start)
            var head = 0
            let first = g.nodes[a]
            search: while head < queue.count {
                let s = queue[head]; head += 1
                let node = s / 2, length = dist[s]
                if s % 2 == 1, length >= minNodes {
                    let last = g.nodes[node]
                    let closes = node != a && (first.digit == last.digit
                        ? last.cells.isSubset(of: g.seen[a])
                        : g.cellWeak && first.isSingle && first.cells == last.cells)
                    let open = node == a ? (first.isSingle ? [] : refs(places[Int(first.digit)] & g.seen[a], first.digit)) : incompatible(with: first, and: last)
                    let proven = node == a && first.isSingle
                    if closes || proven || !open.isEmpty {
                        var states: [Int] = []
                        var t = s
                        while t >= 0 { states.append(t); t = parent[t] }
                        states.reverse()
                        var links = g.links(states, states.map { via[$0] })
                        if closes { links.append(InferenceLink(from: last, to: first, isStrong: false, reason: g.weakReason(last, first))) }
                        let elim = closes ? ringEliminations(links) : open
                        if proven || !elim.isEmpty, Self.name(links, ring: closes) == only {
                            best = (links, elim, proven ? Placement(cell: first.cells.first, digit: first.digit) : nil, closes)
                            bestLength = length
                            break search
                        }
                    }
                }
                guard length + 1 < bestLength else { continue }
                if s % 2 == 0 {
                    for e in g.strong[node] where dist[Int(e.to) * 2 + 1] == 0 {
                        let next = Int(e.to) * 2 + 1
                        dist[next] = length + 1; parent[next] = s; via[next] = Int(e.reason)
                        queue.append(next)
                    }
                } else {
                    for m in g.weak[node] where dist[Int(m) * 2] == 0 {
                        let next = Int(m) * 2
                        dist[next] = length + 1; parent[next] = s
                        queue.append(next)
                    }
                }
            }
        }
        guard let best else { return nil }
        return chainStep(only, best.links, elim: best.elim, placement: best.placement, ring: best.ring)
    }

    /// Le nom d'une chaîne se lit dans ses liens.
    static func name(_ links: [InferenceLink], ring: Bool) -> Tactic {
        let strong = links.filter(\.isStrong), weak = links.filter { !$0.isStrong }
        var sets = 0, cellLinks = 0, setCells = 0
        var rows = 0, cols = 0, boxes = 0
        for l in strong {
            switch l.reason {
            case .rectangle: return .rectangleAIC
            case .lockedSet(let c, _): sets += 1; setCells += c.count
            case .cell: cellLinks += 1; setCells += 1
            case .unit(let u): if u < 9 { rows += 1 } else if u < 18 { cols += 1 } else { boxes += 1 }
            case .sight: break
            }
        }
        let oneDigit = links.allSatisfy { $0.from.digit == links[0].from.digit && $0.to.digit == links[0].from.digit }
        let sameDigitWeak = weak.allSatisfy { $0.from.digit == $0.to.digit }
        if sets > 0 {
            guard sets + cellLinks == strong.count, sameDigitWeak else { return .alsAIC }
            switch strong.count {
            case 2: return setCells == 4 ? .wxyzWing : .alsXZ
            case 3: return .alsXYWing
            default: return .alsChain
            }
        }
        /// Les deux maillons reliés par le lien faible partagent-ils une unité de ce genre ?
        func weakIn(_ r: Range<Int>) -> Bool { (weak[0].from.cells | weak[0].to.cells).commonUnits.contains(where: r.contains) }
        let grouped = links.contains { !$0.from.isSingle || !$0.to.isSingle }
        if oneDigit {
            if grouped {
                // Rectangle vide : un bloc dont les places forment une croix, et une ligne où le chiffre n'a que deux places.
                let cross = strong.contains { l in
                    if case .unit(let u) = l.reason, u >= 18 { return !l.from.isSingle || !l.to.isSingle }
                    return false
                }
                return strong.count == 2 && boxes == 1 && cross && !ring ? .emptyRectangle : .groupedXChain
            }
            if strong.count == 2, !ring {
                if (rows == 2 && weakIn(9..<18)) || (cols == 2 && weakIn(0..<9)) { return .skyscraper }
                if rows == 1, cols == 1, weakIn(18..<27) { return .twoStringKite }
                return .crane
            }
            return .xChain
        }
        if grouped { return .groupedAIC }
        if cellLinks == strong.count && sameDigitWeak { return .xyChain }
        return .aic
    }

    // MARK: - ALS-XZ

    /// Deux ensembles presque verrouillés (dont une case à deux candidats au besoin) qui totalisent ce nombre de cases.
    func alsXZ(totals: [Int], _ tactic: Tactic) -> CoachStep? {
        let sets = lockedSets(upTo: Self.maxPairedSet)
        let bySize = Dictionary(grouping: sets, by: \.cells.count)
        for total in totals {
            for small in 1...(total / 2) {
                guard total - small <= Self.maxPairedSet, let left = bySize[small], let right = bySize[total - small] else { continue }
                for (i, a) in left.enumerated() {
                    for (j, b) in right.enumerated() where small != total - small || j > i {
                        let common = a.mask & b.mask
                        guard common.nonzeroBitCount >= 2, (a.cells & b.cells).isEmpty else { continue }
                        // Chiffres « restreints » : jamais dans les deux ensembles à la fois.
                        let restricted = Sudoku.digits(common).filter { d in
                            (places[Int(d)] & b.cells).isSubset(of: (places[Int(d)] & a.cells).seenByAll)
                        }
                        for x in restricted {
                            for z in Sudoku.digits(common) where z != x {
                                let za = InferenceNode(z, places[Int(z)] & a.cells), xa = InferenceNode(x, places[Int(x)] & a.cells)
                                let xb = InferenceNode(x, places[Int(x)] & b.cells), zb = InferenceNode(z, places[Int(z)] & b.cells)
                                func inside(_ s: LockedSet) -> LinkReason {
                                    s.cells.count == 1 ? .cell(s.cells.first) : .lockedSet(cells: s.cells, digits: Sudoku.digits(s.mask))
                                }
                                func between(_ p: InferenceNode, _ q: InferenceNode) -> LinkReason {
                                    (p.cells | q.cells).commonUnits.first.map { .unit($0) } ?? .sight
                                }
                                var links = [InferenceLink(from: za, to: xa, isStrong: true, reason: inside(a)),
                                             InferenceLink(from: xa, to: xb, isStrong: false, reason: between(xa, xb)),
                                             InferenceLink(from: xb, to: zb, isStrong: true, reason: inside(b))]
                                let ring = restricted.contains(z)
                                if ring { links.append(InferenceLink(from: zb, to: za, isStrong: false, reason: between(zb, za))) }
                                let elim = ring ? ringEliminations(links) : incompatible(with: za, and: zb)
                                if !elim.isEmpty { return chainStep(tactic, links, elim: elim, placement: nil, ring: ring) }
                            }
                        }
                    }
                }
            }
        }
        return nil
    }

    private static let maxPairedSet = 5

    // MARK: - Explication d'une chaîne

    /// Une phrase par lien, qui se lit comme un raisonnement : « si … n'est pas là, alors … ».
    func sentence(_ l: InferenceLink) -> Say {
        if l.isStrong {
            switch l.reason {
            case .cell(let c): return Say("Sans le %1$@, la case %2$@ n'a plus qu'un candidat : elle prend le %3$@.", .digit(l.from.digit), .cell(c), .digit(l.to.digit))
            case .unit(let u): return Say("Dans %2$@, le %1$@ n'a alors plus qu'un endroit possible : %3$@ est vrai.", .digit(l.to.digit), .unit(u), .node(l.to))
            case .lockedSet(let cells, let digits):
                return Say("Les %1$@ cases %2$@ se partagent les chiffres %3$@. Sans le %4$@, il reste autant de chiffres que de cases : elles les prennent tous, donc aussi le %5$@.", .number(cells.count), .cells(cells.cells), .digits(digits), .digit(l.from.digit), .digit(l.to.digit))
            case .rectangle(let cells, let digits):
                return Say("Le rectangle %1$@ ne doit pas contenir seulement %2$@, sinon la grille aurait deux solutions. Sans le %3$@, c'est donc que %4$@ est vrai.", .cells(cells.cells), .digits(digits), .digit(l.from.digit), .node(l.to))
            case .sight: break
            }
        }
        if case .cell(let c) = l.reason { return Say("La case %1$@ est donc prise par le %2$@ : le %3$@ n'y est pas.", .cell(c), .digit(l.from.digit), .digit(l.to.digit)) }
        if case .unit(let u) = l.reason { return Say("Il ne peut pas y avoir deux %1$@ dans %2$@ : %3$@ est donc faux.", .digit(l.from.digit), .unit(u), .node(l.to)) }
        return Say("%1$@ voit %2$@ : le %3$@ ne peut pas être aux deux endroits, donc %2$@ est faux.", .node(l.from), .node(l.to), .digit(l.from.digit))
    }

    /// Surlignage au moment d'un lien : ce qui est établi jusqu'ici, et la zone qui justifie le lien.
    private func paint(_ links: [InferenceLink], upTo k: Int) -> Paint {
        var p = Paint()
        let shown = links.prefix(k + 1)
        for (i, l) in shown.enumerated() {
            let (whenFrom, whenTo) = (l.isStrong ? l.from.candidates : [], l.isStrong ? l.to.candidates : [])
            p.off += whenFrom
            p.on += whenTo
            if !l.isStrong { p.on += l.from.candidates; p.off += l.to.candidates }
            guard i == k else { continue }
            p.cells = (l.from.cells | l.to.cells).cells
            switch l.reason {
            case .unit(let u): p.units = [u]
            case .cell, .sight: break
            case .lockedSet(let c, _), .rectangle(let c, _): p.cells = c.cells
            }
        }
        p.on = p.on.uniqued()
        p.off = p.off.uniqued()
        p.links = Array(shown)
        return p
    }

    func beats(for links: [InferenceLink]) -> [Beat] {
        links.enumerated().map { i, l in Beat(role: .why, lines: [sentence(l)], paint: paint(links, upTo: i)) }
    }

    private func chainStep(_ tactic: Tactic, _ links: [InferenceLink], elim: [CandidateRef], placement: Placement?, ring: Bool) -> CoachStep {
        let first = links[0].from, last = ring ? links[links.count - 2].to : links[links.count - 1].to
        var whole = paint(links, upTo: links.count - 1)
        whole.units = []
        whole.cells = links.reduce(CellSet()) { set, l in
            if case .lockedSet(let c, _) = l.reason { return set | c }
            if case .rectangle(let c, _) = l.reason { return set | c }
            return set | l.from.cells | l.to.cells
        }.cells
        // Dans la vue d'ensemble : maillons de départ et d'arrivée de chaque lien fort, en deux couleurs.
        whole.off = links.filter(\.isStrong).flatMap(\.from.candidates).uniqued()
        whole.on = links.filter(\.isStrong).flatMap(\.to.candidates).uniqued()

        var opening = Paint()
        opening.off = first.candidates
        opening.cells = first.cells.cells
        var all = [Beat(role: .look, lines: [intro(tactic, links), Say("Pars de ce point : que se passe-t-il si %1$@ est faux ?", .node(first))], paint: opening)]
        all += beats(for: links)

        var end: [Say]
        if ring {
            end = [Say("La chaîne revient à son point de départ : c'est une boucle. Dans chaque lien, exactement un des deux maillons est vrai, même si on ne sait pas encore lequel."),
                   Say("Tout candidat qui gêne les deux maillons d'un même lien est donc impossible.")]
            if links.contains(where: { if case .lockedSet = $0.reason { true } else { false } }) {
                end.append(Say("Les ensembles traversés gardent aussi tous leurs autres chiffres : ces chiffres sont exclus des cases qui voient toutes leurs places."))
            }
        } else if let placement {
            end = [Say("Supposer que %1$@ est faux oblige à ce qu'il soit vrai : c'est impossible, donc il est vrai.", .node(InferenceNode(placement.digit, cell: placement.cell)))]
        } else if first == last {
            end = [Say("Supposer que %1$@ est faux oblige à ce qu'il soit vrai : c'est impossible, donc il est vrai.", .node(first))]
        } else {
            end = [Say("Donc si %1$@ est faux, %2$@ est vrai : l'un des deux est toujours vrai.", .node(first), .node(last)),
            ] + consequence(first, last, elim)
        }
        var step = CoachStep(tactic, placements: placement.map { [$0] } ?? [], eliminations: elim, beats: all, overview: whole, conclusion: end)
        step.links = links
        step.isRing = ring
        return step
    }

    /// Pourquoi « l'un des deux est vrai » exclut ces candidats-là.
    private func consequence(_ a: InferenceNode, _ z: InferenceNode, _ elim: [CandidateRef]) -> [Say] {
        if a.digit == z.digit { return [Say("Une case qui voit ces deux endroits à la fois ne peut donc pas contenir le %1$@.", .digit(a.digit))] }
        if a.cells == z.cells { return [Say("La case %1$@ prendra donc l'un de ces deux chiffres : ses autres candidats sont impossibles.", .cell(a.cells.first))] }
        return elim.map { e in
            let (own, other) = a.isSingle && a.cells.first == e.cell ? (a, z) : (z, a)
            return Say("En %1$@, le %2$@ est donc impossible : soit la case est prise par le %3$@, soit %4$@ l'exclut.", .cell(e.cell), .digit(e.digit), .digit(own.digit), .node(other))
        }
    }

    /// Ce que le joueur doit repérer, technique par technique.
    private func intro(_ t: Tactic, _ links: [InferenceLink]) -> Say {
        let d = links[0].from.digit
        let units = links.filter(\.isStrong).compactMap { l -> Int? in if case .unit(let u) = l.reason { return u } else { return nil } }
        switch t {
        case .skyscraper: return Say("Ne regarde que le %1$@. Il n'a que deux places dans %2$@, et deux de ces places sont alignées : c'est la base du gratte-ciel.", .digit(d), .units(units))
        case .twoStringKite: return Say("Ne regarde que le %1$@. Il n'a que deux places dans %2$@, et une place de chaque se retrouve dans le même bloc : ce sont les deux cordes du cerf-volant.", .digit(d), .units(units))
        case .crane: return Say("Ne regarde que le %1$@. Il n'a que deux places dans %2$@, et deux de ces places se voient.", .digit(d), .units(units))
        case .emptyRectangle: return Say("Ne regarde que le %1$@. Dans un des blocs, ses places tiennent sur une ligne et une colonne qui se croisent. Regarde %2$@.", .digit(d), .units(units))
        case .xChain: return Say("Ne regarde que le %1$@, et suis les lignes, colonnes et blocs où il n'a que deux places.", .digit(d))
        case .groupedXChain: return Say("Ne regarde que le %1$@. Ses places peuvent aller par groupes de deux ou trois cases alignées dans un bloc : on les traite comme une seule.", .digit(d))
        case .xyChain: return Say("Suis des cases à deux candidats : chacune partage un chiffre avec la suivante, et la voit.")
        case .wxyzWing, .alsXZ: return Say("Repère deux ensembles de cases où il y a juste un chiffre de plus que de cases. On les appelle « presque verrouillés » : retire un chiffre, et tous les autres sont fixés.")
        case .alsXYWing, .alsChain: return Say("Suis des ensembles « presque verrouillés » : des cases avec juste un chiffre de plus que de cases. Retire un chiffre à l'un, et tous ses autres chiffres sont fixés.")
        case .alsAIC: return Say("Suis une chaîne qui passe par un ensemble « presque verrouillé » : des cases avec juste un chiffre de plus que de cases.")
        case .rectangleAIC: return Say("Suis une chaîne qui passe par un rectangle : ses quatre cases ne peuvent pas contenir seulement deux chiffres, car la grille n'a qu'une solution.")
        case .groupedAIC: return Say("Suis une chaîne de « soit l'un, soit l'autre ». Un maillon peut être un groupe de cases alignées dans un bloc.")
        default: return Say("Suis une chaîne de « soit l'un, soit l'autre » : un chiffre qui n'a que deux places dans une ligne, une colonne ou un bloc, ou une case à deux candidats.")
        }
    }

    // MARK: - Chaînes forcées

    /// Toutes les possibilités d'une case (ou d'un chiffre dans une unité) mènent à la même conclusion.
    /// Ou bien une seule possibilité mène à deux conclusions contraires : elle est fausse.
    func forcing(_ only: Tactic?) -> CoachStep? {
        let g = InferenceGraph(self, .everything(rectangles: false))
        let n = g.nodes.count
        struct Tree { var dist: [Int32]; var parent: [Int32]; var via: [Int32] }
        var trees: [Int: Tree] = [:]
        for c in empty.cells {
            for d in Sudoku.digits(cand[c]) {
                guard let a = g.find(d, cell: c) else { continue }
                var t = Tree(dist: .init(repeating: 0, count: n * 2), parent: .init(repeating: -1, count: n * 2), via: .init(repeating: -1, count: n * 2))
                var queue = [a * 2 + 1]
                t.dist[a * 2 + 1] = 1
                var head = 0
                while head < queue.count {
                    let s = queue[head]; head += 1
                    func visit(_ next: Int, _ reason: Int32) {
                        guard t.dist[next] == 0 else { return }
                        t.dist[next] = t.dist[s] + 1; t.parent[next] = Int32(s); t.via[next] = reason
                        queue.append(next)
                    }
                    if s % 2 == 0 { for e in g.strong[s / 2] { visit(Int(e.to) * 2 + 1, e.reason) } }
                    else { for m in g.weak[s / 2] { visit(Int(m) * 2, -1) } }
                }
                trees[a] = t
            }
        }
        func branch(_ start: Int, _ end: Int) -> [InferenceLink] {
            let t = trees[start]!
            var states: [Int] = []
            var s = end
            while s >= 0 { states.append(s); s = Int(t.parent[s]) }
            states.reverse()
            return g.links(states, states.map { Int(t.via[$0]) })
        }
        let singles = g.nodes.indices.filter { g.nodes[$0].isSingle && trees[$0] != nil }

        // Départs (au moins deux possibilités) : les candidats d'une case, ou les places d'un chiffre dans une unité.
        var starts: [(options: [Int], cell: Int?, unit: Int, digit: UInt8)] = empty.cells.filter { cand[$0].nonzeroBitCount > 1 }.map { c in
            (Sudoku.digits(cand[c]).compactMap { g.find($0, cell: c) }, c, 0, 0)
        }
        for u in 0..<27 { for d in UInt8(1)...9 {
            let spots = inUnit(u, d).cells
            if spots.count >= 2 { starts.append((spots.compactMap { g.find(d, cell: $0) }, nil, u, d)) }
        } }

        /// Une fleur : chaque candidat de la tige mène à la conclusion par un seul ensemble.
        func isBlossom(_ start: Int, _ options: [Int], _ target: Int) -> Bool {
            options.allSatisfy { o in
                let b = branch(o, target)
                guard b.count == 3, b[1].isStrong else { return false }
                if case .lockedSet = b[1].reason { return b[0].from.digit == b[0].to.digit && b[2].from.digit == b[2].to.digit }
                if case .cell = b[1].reason { return b[0].from.digit == b[0].to.digit && b[2].from.digit == b[2].to.digit }
                return false
            }
        }

        var best: (tactic: Tactic, cost: Int, options: [Int], target: Int, start: (cell: Int?, unit: Int, digit: UInt8))?
        for s in starts {
            for node in singles {
                for state in [node * 2, node * 2 + 1] {
                    if s.options.contains(node) && state % 2 == 0 { continue }
                    var cost = 0
                    var ok = true
                    for o in s.options {
                        let dist = Int(trees[o]!.dist[state])
                        if dist == 0 { ok = false; break }
                        cost += dist
                    }
                    guard ok, cost < (best?.cost ?? .max) || only == .deathBlossom else { continue }
                    var tactic: Tactic = s.cell != nil ? .cellForcingChain : .unitForcingChain
                    if s.cell != nil, state % 2 == 0, cost == s.options.count * 4, isBlossom(0, s.options, state) { tactic = .deathBlossom }
                    guard only == nil || only == tactic, only != .krakenFish, only != .tridagonChain, cost < (best?.cost ?? .max) else { continue }
                    best = (tactic, cost, s.options, state, (s.cell, s.unit, s.digit))
                }
            }
        }
        // Motifs « l'un de ces candidats est vrai » : nageoires d'un poisson, gardiens d'un tridagone.
        var motif: (tactic: Tactic, cost: Int, options: [Int], target: Int, look: [Say], paint: Paint)?
        func reach(_ options: [Int], _ target: Int) -> Int? {
            var cost = 0
            for o in options { let k = Int(trees[o]!.dist[target * 2]); if k == 0 { return nil }; cost += k }
            return cost
        }
        if only == nil || only == .tridagonChain {
            for t in tridagons(limit: 4) {
                let options = refs(t.guards, mask: ~t.mask).compactMap { g.find($0.digit, cell: $0.cell) }
                guard options.count <= 5 else { continue }
                for node in singles where !options.contains(node) {
                    if let cost = reach(options, node), cost < (motif?.cost ?? .max) {
                        motif = (.tridagonChain, cost, options, node, tridagonLook(t) + [Self.tridagonRule, Say("L'un des candidats en plus est donc vrai. Essaie-les tous.")],
                                 Paint(cells: t.cells, on: refs(t.cells, mask: t.mask), off: refs(t.guards, mask: ~t.mask)))
                    }
                }
            }
        }
        if only == nil || only == .krakenFish {
            for size in 2...3 { for d in UInt8(1)...9 { for (base, cover) in [(0..<9, 9..<18), (9..<18, 0..<9)] {
                let lines = base.filter { (2...(size + 2)).contains(inUnit($0, d).count) }, columns = cover.filter { !inUnit($0, d).isEmpty }
                guard lines.count >= size, columns.count > size else { continue }
                let covers = combinations(columns, size).map { c in (c, c.reduce(CellSet()) { $0 | CellSet.units[$1] }) }
                for combo in combinations(lines, size) {
                    let cells = combo.reduce(CellSet()) { $0 | inUnit($1, d) }
                    for (c, covered) in covers {
                        let fins = cells - covered
                        guard (1...3).contains(fins.count) else { continue }
                        let options = fins.cells.compactMap { g.find(d, cell: $0) }
                        for x in (places[Int(d)] & covered - cells).cells {
                            guard let node = g.find(d, cell: x), let cost = reach(options, node), cost + 2 * size < (motif?.cost ?? .max) else { continue }
                            motif = (.krakenFish, cost + 2 * size, options, node,
                                     [Say("Ne regarde que le %1$@. Dans %2$@, presque toutes ses places tombent dans %3$@.", .digit(d), .units(combo), .units(c)),
                                      Say("Seule exception, la nageoire : %1$@.", .cells(fins.cells)),
                                      Say("Sans la nageoire, le motif est complet et retire le %1$@ de %2$@. Reste à voir ce que donne la nageoire.", .digit(d), .cell(x))],
                                     Paint(units: combo + c, cells: (cells - fins).cells, otherCells: fins.cells, on: refs(cells - fins, d), off: refs(fins, d)))
                        }
                    }
                }
            } } }
        }

        // Une seule hypothèse, deux conclusions contraires.
        var clash: (cost: Int, start: Int, node: Int)?
        if only == nil || only == .contradictionChain {
            for a in singles {
                let t = trees[a]!
                for m in g.nodes.indices where t.dist[m * 2] > 0 && t.dist[m * 2 + 1] > 0 {
                    let cost = Int(t.dist[m * 2] + t.dist[m * 2 + 1])
                    if cost < (clash?.cost ?? .max) { clash = (cost, a, m) }
                }
            }
        }

        if let motif, motif.tactic == only || (motif.cost < (best?.cost ?? .max) && motif.cost < (clash?.cost ?? .max)) {
            let target = g.nodes[motif.target]
            return forcingStep(motif.tactic, branches: motif.options.map { branch($0, motif.target * 2) }, eliminations: target.candidates, placements: [],
                               look: motif.look, openings: motif.options.map { Say("Si %1$@ est vrai :", .node(g.nodes[$0])) },
                               end: [Say("Toutes les possibilités mènent à la même conclusion : %1$@ est faux.", .node(target))], paint: motif.paint)
        }
        if let clash, only == .contradictionChain || clash.cost < (best?.cost ?? .max) {
            let assumed = g.nodes[clash.start], node = g.nodes[clash.node]
            let yes = branch(clash.start, clash.node * 2 + 1), no = branch(clash.start, clash.node * 2)
            return forcingStep(.contradictionChain, branches: [yes, no], eliminations: assumed.candidates, placements: [],
                               look: [Say("Essaie %1$@ : on va montrer que c'est impossible.", .node(assumed))],
                               openings: [Say("Première conséquence, si %1$@ est vrai :", .node(assumed)), Say("Seconde conséquence, toujours si %1$@ est vrai :", .node(assumed))],
                               end: [Say("%1$@ serait à la fois vrai et faux : c'est impossible. L'hypothèse de départ est donc fausse.", .node(node))], paint: Paint(cells: assumed.cells.cells, on: assumed.candidates))
        }
        guard let best else { return nil }
        let target = g.nodes[best.target / 2]
        let isTrue = best.target % 2 == 1
        let branches = best.options.map { branch($0, best.target) }
        let options = best.options.map { g.nodes[$0] }
        let look: Say = if let c = best.start.cell {
            best.tactic == .deathBlossom
                ? Say("La case %1$@ est la tige : ses candidats sont %2$@. Chacun d'eux touche un ensemble « presque verrouillé », un pétale.", .cell(c), .digits(Sudoku.digits(cand[c])))
                : Say("La case %1$@ contient forcément l'un de ces chiffres : %2$@. Essaie-les tous.", .cell(c), .digits(Sudoku.digits(cand[c])))
        } else {
            Say("Dans %1$@, le %2$@ est forcément dans l'une de ces cases : %3$@. Essaie-les toutes.", .unit(best.start.unit), .digit(best.start.digit), .cells(options.map(\.cells.first)))
        }
        return forcingStep(best.tactic, branches: branches, eliminations: isTrue ? [] : target.candidates,
                           placements: isTrue ? [Placement(cell: target.cells.first, digit: target.digit)] : [],
                           look: [look], openings: options.map { Say("Si %1$@ est vrai :", .node($0)) },
                           end: [isTrue ? Say("Toutes les possibilités mènent à la même conclusion : %1$@ est vrai.", .node(target))
                                        : Say("Toutes les possibilités mènent à la même conclusion : %1$@ est faux.", .node(target))],
                           paint: Paint(units: best.start.cell == nil ? [best.start.unit] : [], cells: options.map(\.cells.first).uniqued(), on: options.flatMap(\.candidates)))
    }

    private func forcingStep(_ tactic: Tactic, branches: [[InferenceLink]], eliminations: [CandidateRef], placements: [Placement],
                             look: [Say], openings: [Say], end: [Say], paint start: Paint) -> CoachStep {
        var all = [Beat(role: .look, lines: look, paint: start)]
        for (i, b) in branches.enumerated() {
            if b.isEmpty { // la conclusion est l'une des possibilités de départ
                all.append(Beat(role: .why, lines: [openings[i], Say("C'est directement la conclusion.")], paint: start))
                continue
            }
            for (k, beat) in beats(for: b).enumerated() {
                all.append(k == 0 ? Beat(role: .why, lines: [openings[i]] + beat.lines, paint: beat.paint) : beat)
            }
        }
        var whole = start
        whole.links = branches.flatMap { $0 }.uniqued()
        var step = CoachStep(tactic, placements: placements, eliminations: eliminations, beats: all, overview: whole, conclusion: end)
        step.branches = branches
        return step
    }
}

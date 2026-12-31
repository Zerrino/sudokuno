/// Lot Fleur : la boucle à fleur (Blossom Loop). Ne suppose pas que la grille n'a qu'une solution.
///
/// ÉNONCÉ. Des départs a1 … ak (k ≥ 3), dont AU MOINS UN est vrai : tous les candidats d'une case, ou toutes les places d'un chiffre
/// dans une zone (deux ou trois places alignées dans un bloc peuvent former un seul départ). De chaque ai part une branche : lien faible, lien
/// fort, faible, fort…, jusqu'à une arrivée bi. Les arrivées sont deux à deux incompatibles : des candidats différents d'une même case, ou
/// des places du même chiffre dans une même zone, sans case commune. Une branche peut être vide (ai = bi).
///
/// PREUVE. Prends un départ vrai, aj. Sa branche se lit à l'endroit : dans chaque lien faible p – q, p est vrai et q faux ; dans chaque lien
/// fort p = q, p est faux et q vrai ; bj est vraie. Toute autre arrivée bi est donc fausse. La branche i se lit à l'envers depuis bi : un lien
/// fort p = q dont q est faux donne p vrai ; un lien faible p – q dont q est vrai donne p faux. Donc p est faux et q vrai dans chaque lien faible, p
/// vrai et q faux dans chaque lien fort, et ai est faux. Quel que soit j : CHAQUE lien, fort ou faible, de CHAQUE branche a exactement un bout
/// vrai, et exactement une arrivée est vraie. ∎
/// Deux conditions portent tout. S'il manque un départ, aj peut ne pas exister. Si deux arrivées peuvent être vraies ensemble, ou sont la même, la
/// branche i ne se lit plus à l'envers : ses liens faibles peuvent avoir leurs deux bouts faux, et rien ne se retire le long d'elle.
///
/// CE QU'ON RETIRE, et rien d'autre :
/// - lien faible : tout candidat exclu par chacun des deux bouts (`Gain.zone`, `Gain.cell`) ;
/// - ensemble presque verrouillé traversé : il perd exactement un des deux chiffres du lien, donc garde tous les autres (`Gain.set`) ;
/// - arrivées : tout candidat exclu par chacune d'elles (`Gain.endZone`, `Gain.endCell`) ;
/// - lien fort entre deux paquets d'un bloc qui se croisent : la case commune les rendrait vrais tous les deux (`Gain.crossing`).
///
/// AUCUNE PUISSANCE EN PLUS. Chacun de ces retraits a une chaîne forcée depuis les mêmes départs : ajouter au bout de chaque lecture ci-dessus
/// le lien qui exclut le candidat. La boucle réunit en une image des retraits que `cellForcingChain` et `unitForcingChain` donnent un par un.
///
/// UN SEUL CHIFFRE : refusé. Une telle boucle ne parle que des places d'un chiffre, et `digitTemplates` retire déjà tout ce qu'on peut en tirer.
///
/// Source : https://github.com/kyoyama-kazusa/Sudoku, docs/tutorial/construction/05-blossoming.md (lu ; exemples en images seulement).
extension CoachBoard {
    struct BlossomLoop {
        enum Gain: Int { case zone, cell, set, crossing, endZone, endCell }
        struct Proof { let gain: Gain; let branch: Int; let link: Int; let eliminations: [CandidateRef] }

        let options: [InferenceNode]
        /// Départs et arrivées : une case, ou une zone (`Sudoku.units`).
        let startCell: Int?, startUnit: Int
        let endCell: Int?, endUnit: Int
        let branches: [[InferenceLink]]
        let ends: [InferenceNode]
        /// Chaque retrait une seule fois, sous sa première raison.
        let proofs: [Proof]

        var links: Int { branches.reduce(0) { $0 + $1.count } }
        var eliminations: [CandidateRef] { proofs.flatMap(\.eliminations) }
    }

    /// Bornes de lecture : branches, liens par branche, liens en tout.
    static let blossomBranches = 4, blossomReach = 6, blossomLinks = 14

    /// Retraits d'une boucle à fleur : chaque preuve de l'en-tête, dans l'ordre des branches.
    func blossomProofs(_ branches: [[InferenceLink]], _ ends: [InferenceNode], endCell: Int?) -> [BlossomLoop.Proof] {
        var known = Set<CandidateRef>(), out: [BlossomLoop.Proof] = []
        func add(_ gain: BlossomLoop.Gain, _ b: Int, _ l: Int, _ refs: [CandidateRef]) {
            let new = refs.uniqued().filter { known.insert($0).inserted }
            if !new.isEmpty { out.append(.init(gain: gain, branch: b, link: l, eliminations: new)) }
        }
        for (i, b) in branches.enumerated() {
            for (k, l) in b.enumerated() {
                if !l.isStrong {
                    add(l.from.digit == l.to.digit ? .zone : .cell, i, k, incompatible(with: l.from, and: l.to))
                } else if case .lockedSet(let cells, let digits) = l.reason {
                    for d in digits where d != l.from.digit && d != l.to.digit {
                        add(.set, i, k, refs(places[Int(d)] & (places[Int(d)] & cells).seenByAll, d))
                    }
                } else if l.from.digit == l.to.digit {
                    add(.crossing, i, k, refs(l.from.cells & l.to.cells, l.from.digit))
                }
            }
        }
        if let endCell {
            let kept = ends.reduce(UInt16(0)) { $0 | Sudoku.bit($1.digit) }
            add(.endCell, 0, 0, refs([endCell], mask: ~kept))
        } else {
            let all = ends.reduce(CellSet()) { $0 | $1.cells }
            add(.endZone, 0, 0, refs(places[Int(ends[0].digit)] & all.seenByAll, ends[0].digit))
        }
        return out
    }

    /// La boucle à fleur qui a le moins de liens ; à égalité, la première trouvée. Pour chaque couple départ-arrivée, une seule branche
    /// est essayée, la plus courte (la première à égalité) : une boucle qui ne servirait qu'avec une autre branche est manquée.
    /// `visit` (tests) : reçoit TOUTES les boucles utiles d'au plus `links` liens, au lieu de garder la plus courte.
    func findBlossomLoop(links limit: Int = blossomLinks, visit: ((BlossomLoop) -> Void)? = nil) -> BlossomLoop? {
        let g = InferenceGraph(self, .everything(rectangles: false)), n = g.nodes.count

        // Arrivées possibles : 0…242 = chiffre dans une zone, 243…323 = case. Leurs nœuds, dans l'ordre du graphe.
        var members = [[Int]](repeating: [], count: 324)
        var homes = [[Int]](repeating: [], count: n)
        for (i, v) in g.nodes.enumerated() {
            homes[i] = v.cells.commonUnits.map { $0 * 9 + Int(v.digit) - 1 } + (v.isSingle ? [243 + v.cells.first] : [])
            for h in homes[i] { members[h].append(i) }
        }

        struct Start { let options: [Int]; let home: Int }
        var starts: [Start] = []
        for c in empty.cells where (3...Self.blossomBranches).contains(cand[c].nonzeroBitCount) {
            starts.append(Start(options: Sudoku.digits(cand[c]).compactMap { g.find($0, cell: c) }, home: 243 + c))
        }
        for u in 0..<27 { for d in UInt8(1)...9 {
            let spots = inUnit(u, d), home = u * 9 + Int(d) - 1
            guard spots.count >= 3 else { continue }
            /// Chaque paquet, entier ou case par case.
            func split(_ parts: [CellSet], _ got: [Int], cut: Bool) {
                guard let part = parts.first else {
                    if (3...Self.blossomBranches).contains(got.count) { starts.append(Start(options: got, home: home)) }
                    return
                }
                let rest = Array(parts.dropFirst()), singles = part.cells.compactMap { g.find(d, cell: $0) }
                if part.count >= 2, let whole = members[home].first(where: { g.nodes[$0].cells == part }) { split(rest, got + [whole], cut: cut) }
                split(rest, got + singles, cut: cut || part.count >= 2)
            }
            func parts(_ r: Range<Int>) -> [CellSet] { r.map { spots & CellSet.units[$0] }.filter { !$0.isEmpty } }
            if u < 18 { split(parts(18..<27), [], cut: false) } else {
                split(parts(0..<9), [], cut: false)
                let before = starts.count
                split(parts(9..<18), [], cut: false)
                // Toutes les cases séparées : déjà vu avec les lignes.
                let known = Set(starts[..<before].filter { $0.home == home }.map { $0.options.sorted() })
                starts = starts[..<before] + starts[before...].filter { !known.contains($0.options.sorted()) }
            }
        } }

        // Un arbre par départ : distance en maillons (départ = 1), parent, raison du lien fort. États : nœud * 2, + 1 si vrai.
        var tree = [Int](repeating: -1, count: n), count = 0
        for s in starts { for o in s.options where tree[o] < 0 { tree[o] = count; count += 1 } }
        var dist = [UInt8](repeating: 0, count: count * n * 2), near = [UInt8](repeating: .max, count: count * 324)
        var parent = [Int32](repeating: -1, count: count * n * 2), via = parent
        var queue: [Int] = []
        for a in 0..<n where tree[a] >= 0 {
            let base = tree[a] * n * 2, row = tree[a] * 324
            queue.removeAll(keepingCapacity: true)
            queue.append(a * 2 + 1)
            dist[base + a * 2 + 1] = 1
            var head = 0
            while head < queue.count {
                let s = queue[head]; head += 1
                let k = dist[base + s]
                if s % 2 == 1 { for h in homes[s / 2] where near[row + h] > k { near[row + h] = k } }
                guard Int(k) <= Self.blossomReach else { continue }
                if s % 2 == 0 {
                    for e in g.strong[s / 2] where dist[base + Int(e.to) * 2 + 1] == 0 {
                        let next = Int(e.to) * 2 + 1
                        dist[base + next] = k + 1; parent[base + next] = Int32(s); via[base + next] = e.reason
                        queue.append(next)
                    }
                } else {
                    for m in g.weak[s / 2] where dist[base + Int(m) * 2] == 0 {
                        dist[base + Int(m) * 2] = k + 1; parent[base + Int(m) * 2] = Int32(s)
                        queue.append(Int(m) * 2)
                    }
                }
            }
        }
        func branch(_ a: Int, _ b: Int) -> [InferenceLink] {
            let base = tree[a] * n * 2
            var states: [Int] = [], s = b * 2 + 1
            while s >= 0 { states.append(s); s = Int(parent[base + s]) }
            states.reverse()
            return g.links(states, states.map { Int(via[base + $0]) })
        }

        var best: BlossomLoop?
        for s in starts {
            let k = s.options.count
            for home in 0..<324 where home != s.home && members[home].count >= k {
                var least = -k
                for o in s.options { least += near[tree[o] * 324 + home] == .max ? 999 : Int(near[tree[o] * 324 + home]) }
                guard least <= limit, least < best?.links ?? .max else { continue }
                /// Une arrivée par départ, sans case commune (ou de chiffres différents dans la case). `sum` : liens déjà pris.
                func assign(_ i: Int, _ ends: [Int], _ used: CellSet, _ sum: Int, _ empty: Int) {
                    guard sum <= limit, sum < best?.links ?? .max else { return }
                    if i == k {
                        let branches = zip(s.options, ends).map { branch($0, $1) }, nodes = ends.map { g.nodes[$0] }
                        let cell = home >= 243 ? home - 243 : nil
                        guard s.home >= 243 || cell != nil || branches.contains(where: { $0.contains { $0.from.digit != $0.to.digit } }) else { return }
                        let proofs = blossomProofs(branches, nodes, endCell: cell)
                        guard !proofs.isEmpty else { return }
                        let found = BlossomLoop(options: s.options.map { g.nodes[$0] }, startCell: s.home >= 243 ? s.home - 243 : nil, startUnit: s.home / 9,
                                           endCell: cell, endUnit: home / 9, branches: branches, ends: nodes, proofs: proofs)
                        if let visit { visit(found) } else { best = found }
                        return
                    }
                    let o = s.options[i], base = tree[o] * n * 2
                    for e in members[home] {
                        let far = Int(dist[base + e * 2 + 1])
                        // Deux branches vides ne feraient qu'un seul départ : la boucle serait ordinaire.
                        guard far > 0, e != o || empty == 0, home >= 243 ? !ends.contains(e) : (used & g.nodes[e].cells).isEmpty else { continue }
                        assign(i + 1, ends + [e], used | g.nodes[e].cells, sum + far - 1, empty + (e == o ? 1 : 0))
                    }
                }
                assign(0, [], CellSet(), 0, 0)
            }
        }
        return best
    }

    // MARK: - Explication

    func blossomLoop(_ only: Tactic?) -> CoachStep? { findBlossomLoop().map(blossomStep) }

    func blossomStep(_ f: BlossomLoop) -> CoachStep {
        let d = f.options[0].digit, z = f.ends[0].digit
        let startCells = f.options.reduce(CellSet()) { $0 | $1.cells }.cells, endCells = f.ends.reduce(CellSet()) { $0 | $1.cells }.cells
        let starts = f.options.flatMap(\.candidates), ends = f.ends.flatMap(\.candidates)
        let packs = f.options.filter { !$0.isSingle }

        // Les départs, puis les arrivées.
        let opening = Paint(units: f.startCell == nil ? [f.startUnit] : [], cells: startCells, on: starts)
        var first = [f.startCell.map { Say("La case %1$@ prend forcément l'un de ces chiffres : %2$@. Chacun est le départ d'une branche.", .cell($0), .digits(f.options.map(\.digit))) }
            ?? Say("Dans %1$@, le %2$@ est forcément dans l'une de ces cases : %3$@. Il y a %4$@ départs, un par branche.", .unit(f.startUnit), .digit(d), .cells(startCells), .number(f.options.count))]
        for p in packs { first.append(Say("Ces cases, alignées dans un bloc, comptent pour un seul départ, « le %1$@ est dans l'une d'elles » : %2$@.", .digit(d), .cells(p.cells.cells))) }
        var arrival = opening
        arrival.otherCells = endCells.filter { !startCells.contains($0) }
        arrival.off = ends.filter { !starts.contains($0) }
        if f.endCell == nil { arrival.otherUnits = [f.endUnit] }
        let second = f.endCell.map { Say("Chaque branche va mener à une arrivée différente. Elles sont toutes dans la même case, %1$@ : %2$@. Une seule peut donc être vraie.", .cell($0), .digits(f.ends.map(\.digit).sorted())) }
            ?? Say("Chaque branche va mener à une arrivée différente. Ce sont toutes des places du %1$@ dans %2$@ : %3$@. Une seule peut donc être vraie.", .digit(z), .unit(f.endUnit), .cells(endCells))
        var all = [Beat(role: .look, lines: first, paint: opening), Beat(.look, second, paint: arrival)]

        // Chaque branche à l'endroit.
        let says = Self.openings(f.options)
        for (i, b) in f.branches.enumerated() {
            if b.isEmpty {
                all.append(Beat(role: .why, lines: [says[i], Say("Ce départ est lui-même une arrivée : cette branche n'a aucune étape.")], paint: Paint(cells: f.options[i].cells.cells, on: f.options[i].candidates)))
            }
            for (k, beat) in beats(for: b).enumerated() {
                all.append(k == 0 ? Beat(role: .why, lines: [says[i]] + beat.lines, paint: beat.paint) : beat)
            }
        }

        // Exactement une arrivée est vraie, donc les autres branches se lisent à l'envers.
        var closing = Paint(cells: endCells, on: ends)
        if f.endCell == nil { closing.units = [f.endUnit] }
        all.append(Beat(.why, Say("Un des départs est vrai, donc l'arrivée de sa branche aussi. Comme une seule arrivée peut être vraie, exactement une l'est."), paint: closing))
        let shown = f.proofs.first { $0.gain.rawValue < BlossomLoop.Gain.endZone.rawValue }?.branch ?? f.branches.firstIndex { !$0.isEmpty }!
        let back = f.branches[shown]
        var reversed = Paint(cells: back.reduce(CellSet()) { $0 | $1.from.cells | $1.to.cells }.cells, links: back)
        reversed.off = back.filter { !$0.isStrong }.flatMap(\.from.candidates) + f.ends[shown].candidates
        reversed.off = reversed.off.uniqued()
        reversed.on = back.filter { !$0.isStrong }.flatMap(\.to.candidates).uniqued().filter { !reversed.off.contains($0) }
        all.append(Beat(.why, Say("Les autres arrivées sont fausses. Remonte alors leur branche à l'envers : tout y est inversé, ce qui était vrai devient faux, et ce qui était faux devient vrai. Voici par exemple une branche relue ainsi, à partir de son arrivée fausse : %1$@.", .node(f.ends[shown])),
                        paint: reversed))
        all.append(Beat(.why, Say("Chaque branche se lit donc toujours dans un sens ou dans l'autre. Entre deux de ses étapes qui se suivent, exactement une est vraie. Un candidat que chacune des deux exclut est donc faux."),
                        paint: Paint(cells: arrival.cells, otherCells: arrival.otherCells, links: f.branches.flatMap { $0 }.uniqued())))
        for p in f.proofs { all.append(gainBeat(p, f, arrival)) }

        var whole = arrival
        whole.links = f.branches.flatMap { $0 }.uniqued()
        // Un candidat retiré n'a pas aussi la couleur du motif.
        whole.on.removeAll(where: f.eliminations.contains); whole.off.removeAll(where: f.eliminations.contains)
        var step = CoachStep(.blossomLoop, eliminations: f.eliminations, beats: all, overview: whole)
        step.branches = f.branches
        return step
    }

    /// Un retrait et sa raison : ce qui reste vrai quel que soit le bon départ.
    private func gainBeat(_ p: BlossomLoop.Proof, _ f: BlossomLoop, _ arrival: Paint) -> Beat {
        let out = p.eliminations, cells = out.map(\.cell).uniqued(), d = out[0].digit
        func beat(_ say: Say, _ paint: Paint) -> Beat {
            var q = paint
            q.excluded = out
            q.on.removeAll(where: out.contains); q.off.removeAll(where: out.contains)
            return Beat(.why, say, paint: q)
        }
        switch p.gain {
        case .endCell:
            let kept = f.ends.map(\.digit).sorted()
            return beat(Say("La case %1$@ prend le chiffre d'une des arrivées, %2$@ : ses autres candidats sont impossibles.", .cell(f.endCell!), .digits(kept)),
                        Paint(cells: [f.endCell!], on: f.ends.flatMap(\.candidates)))
        case .endZone:
            let ends = f.ends.reduce(CellSet()) { $0 | $1.cells }.cells
            return beat(Say("Une des arrivées a le %1$@ : %2$@. Une case qui les voit toutes ne peut donc pas l'avoir : %3$@.", .digit(d), .cells(ends), .cells(cells)),
                        Paint(units: [f.endUnit], cells: ends, on: f.ends.flatMap(\.candidates)))
        default: break
        }
        let l = f.branches[p.branch][p.link]
        var paint = Paint(cells: (l.from.cells | l.to.cells).cells, on: l.from.candidates, off: l.to.candidates.filter { !l.from.candidates.contains($0) }, links: [l])
        switch p.gain {
        case .cell:
            return beat(Say("La case %1$@ prend donc toujours l'un de ces deux chiffres, %2$@ : ses autres candidats sont impossibles.", .cell(cells[0]), .digits([l.from.digit, l.to.digit].sorted())), paint)
        case .set:
            guard case .lockedSet(let set, _) = l.reason else { fallthrough }
            paint.cells = set.cells
            let inside = (places[Int(d)] & set).cells
            paint.otherCells = []
            if inside.count == 1 {
                return beat(Say("Le groupe %1$@ perd exactement un chiffre, le %2$@ ou le %3$@. Il contient donc toujours le %4$@, qui n'y a qu'une place : %5$@. Une case qui la voit ne peut pas l'avoir : %6$@.",
                                .cells(set.cells), .digit(l.from.digit), .digit(l.to.digit), .digit(d), .cell(inside[0]), .cells(cells)), paint)
            }
            return beat(Say("Le groupe %1$@ perd exactement un chiffre, le %2$@ ou le %3$@. Il contient donc toujours le %4$@, dans l'une de ces cases : %5$@. Une case qui les voit toutes ne peut pas l'avoir : %6$@.",
                            .cells(set.cells), .digit(l.from.digit), .digit(l.to.digit), .digit(d), .cells(inside), .cells(cells)), paint)
        case .crossing:
            return beat(Say("Une seule de ces deux étapes est vraie : %1$@, ou bien %2$@. Une case commune aux deux les rendrait vraies ensemble, elle n'a donc pas le %3$@ : %4$@.", .node(l.from), .node(l.to), .digit(d), .cells(cells)), paint)
        default:
            return beat(Say("Une de ces deux étapes est toujours vraie : %1$@, ou bien %2$@. Une case qui voit toutes ces places ne peut donc pas avoir le %3$@ : %4$@.", .node(l.from), .node(l.to), .digit(d), .cells(cells)), paint)
        }
    }
}

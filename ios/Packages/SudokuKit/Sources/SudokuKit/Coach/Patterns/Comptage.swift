/// Lot Comptage : ensemble réparti, comptage de sous-ensemble, anneau XYZ, grand anneau (Fat Ring).
///
/// Lemme. N cases vides. Pour un chiffre d, m(d) est le plus grand nombre de cases du groupe, candidates pour d, qui ne se
/// voient pas deux à deux. Chaque case prend un chiffre, et d y sert m(d) fois au plus : la somme S des m(d) vaut au moins N.
/// Si un candidat (x, d) hors du groupe était vrai, les cases qu'il voit perdraient d : m'(d) est le même nombre sans elles.
/// Quand S − m(d) + m'(d) < N, il ne reste pas assez de chiffres pour les N cases : (x, d) est faux.
/// Pour x dans le groupe, on compte les N − 1 autres cases de la même façon.
///
/// Appui. Si une zone u n'a plus de place pour z dès que deux cases du groupe le prennent, z ne sert qu'une fois : m(z) = 1.
///
/// Groupe relié. On n'étudie que des groupes où l'on passe d'une case à l'autre par un chiffre commun entre deux cases qui se
/// voient. Rien n'est perdu : entre deux morceaux sans tel lien, les m(d) s'additionnent, donc chaque morceau a déjà S ≥ N, et
/// le morceau qui porte la conclusion la donne seul.
/// Source : http://forum.enjoysudoku.com/distributed-disjoint-subsets-t5423.html
extension CoachBoard {

    /// m(d) : le plus grand nombre de cases de cet ensemble sans aucune vue entre elles.
    static func most(_ s: CellSet) -> Int {
        if s.isEmpty { return 0 }
        // Un choix maximal contient la première case, ou une case qu'elle voit.
        let c = s.first
        let near = (s & CellSet.peers[c]).cells
        return near.reduce(1 + most(s - CellSet.peers[c] - CellSet([c]))) { max($0, 1 + most(s - CellSet.peers[$1] - CellSet([$1]))) }
    }

    /// Tous les groupes reliés de 3 à `size` cases où S ≤ N + `slack`, avec au plus `twice` chiffres pouvant servir deux
    /// fois (et aucun trois fois). `visit` rend la nouvelle taille maximale (0 : on arrête).
    /// Une case ajoutée fait baisser S − N d'un au plus : au-delà du nombre de cases encore permises, on coupe.
    func counts(size: Int, twice: Int, slack: Int, in pool: CellSet? = nil, visit: (_ cells: [Int], _ most: [Int], _ sum: Int) -> Int) {
        var limit = size
        let pool = pool.map { $0 & empty } ?? empty
        let link = (0..<81).map { c in
            !pool.contains(c) ? CellSet() : Sudoku.digits(cand[c]).reduce(CellSet()) { $0 | places[Int($1)] } & CellSet.peers[c] & pool
        }
        var held = [CellSet](repeating: CellSet(), count: 10), most = [Int](repeating: 0, count: 10), cells: [Int] = []
        func grow(_ open: CellSet, _ closed: CellSet, _ sum: Int, _ double: Int) {
            if cells.count >= 3, sum - cells.count <= slack { limit = min(limit, visit(cells, most, sum)) }
            guard cells.count < limit else { return }
            var open = open, closed = closed
            while !open.isEmpty, cells.count < limit {
                let c = open.first
                open = open - CellSet([c])
                closed.insert(c)
                add(c, open, closed, sum, double)
            }
        }
        func add(_ c: Int, _ open: CellSet, _ closed: CellSet, _ sum: Int, _ double: Int) {
            var sum = sum, double = double, raised: UInt16 = 0, m = cand[c]
            while m != 0 {
                let d = m.trailingZeroBitCount + 1
                m &= m - 1
                let apart = held[d] - CellSet.peers[c]
                if held[d].isEmpty { sum += 1 } else {
                    if apart.isEmpty { continue }
                    // Une case de plus que le plus grand choix parmi celles qu'elle ne voit pas.
                    if most[d] == 2 { if Self.most(apart) == 2 { double = 99 }; continue }
                    sum += 1
                    double += 1
                }
                raised |= 1 << UInt16(d - 1)
            }
            guard double <= twice, sum - cells.count - 1 <= limit - cells.count - 1 + slack else { return }
            m = raised
            while m != 0 { most[m.trailingZeroBitCount + 1] += 1; m &= m - 1 }
            m = cand[c]
            while m != 0 { held[m.trailingZeroBitCount + 1].insert(c); m &= m - 1 }
            cells.append(c)
            grow(open | (link[c] - closed), closed, sum, double)
            cells.removeLast()
            m = cand[c]
            while m != 0 { let d = m.trailingZeroBitCount + 1; held[d] = held[d] - CellSet([c]); m &= m - 1 }
            m = raised
            while m != 0 { most[m.trailingZeroBitCount + 1] -= 1; m &= m - 1 }
        }
        // Les cases à beaucoup de candidats d'abord : un groupe qui les contient dépasse vite le compte permis.
        var closed = CellSet()
        for c in pool.cells.sorted(by: { (cand[$1].nonzeroBitCount, $0) < (cand[$0].nonzeroBitCount, $1) }) {
            closed.insert(c)
            guard cand[c].nonzeroBitCount <= limit + slack else { continue }
            add(c, link[c] - closed, closed, 0, 0)
        }
    }

    /// Retraits prouvés par le lemme, hors du groupe puis dedans.
    func countEliminations(_ cells: [Int], _ most: [Int], _ sum: Int) -> [CandidateRef] {
        let group = CellSet(cells), spare = sum - cells.count
        var out: [CandidateRef] = []
        for d in UInt8(1)...9 where most[Int(d)] > spare {
            let mine = places[Int(d)] & group
            for x in (places[Int(d)] - group).cells where most[Int(d)] - Self.most(mine - CellSet.peers[x]) > spare { out.append(CandidateRef(cell: x, digit: d)) }
        }
        for x in cells {
            let rest = group - CellSet([x])
            // Ce que les autres chiffres peuvent encore remplir sans la case x.
            let others = Sudoku.digits(union(cells)).map { d in cand[x] & Sudoku.bit(d) == 0 ? most[Int(d)] : Self.most(places[Int(d)] & rest) }
            for (i, d) in Sudoku.digits(union(cells)).enumerated() where cand[x] & Sudoku.bit(d) != 0 {
                if others.reduce(0, +) - others[i] + Self.most((places[Int(d)] & rest) - CellSet.peers[x]) < cells.count - 1 { out.append(CandidateRef(cell: x, digit: d)) }
            }
        }
        return out
    }

    // MARK: - Appui

    /// Zones où z n'aurait plus aucune place si deux cases du groupe le prenaient : z ne sert alors qu'une fois.
    func supports(_ z: UInt8, _ mine: CellSet) -> [Int] {
        let cells = mine.cells
        var pairs: [CellSet] = [], both = CellSet()
        for (i, p) in cells.enumerated() { for q in cells[(i + 1)...] where !Sudoku.sees(p, q) {
            pairs.append((CellSet.peers[p] | CellSet.peers[q]) - CellSet([p, q]))
            both = both | CellSet([p, q])
        } }
        return (0..<27).filter { u in
            let s = inUnit(u, z)
            return !s.isEmpty && pairs.allSatisfy { s.isSubset(of: $0) }
        }
    }

    /// Avec un appui : z sert exactement une fois dans le groupe, et une fois dans la zone u. (x, z) est faux si aucune
    /// place p du groupe et aucune place r de u ne vont ensemble avec lui.
    func supportEliminations(_ z: UInt8, _ mine: CellSet, _ u: Int) -> [CandidateRef] {
        let far = inUnit(u, z)
        return places[Int(z)].cells.filter { x in
            let own = mine.contains(x) ? CellSet([x]) : mine - CellSet.peers[x]
            let there = far.contains(x) ? CellSet([x]) : far - CellSet.peers[x]
            return !own.cells.contains { !(there - CellSet.peers[$0]).isEmpty }
        }.map { CandidateRef(cell: $0, digit: z) }
    }

    // MARK: - Techniques

    private static func fits(_ g: CellSet, inUnits n: Int) -> Bool {
        g.isEmpty || (n > 0 && Sudoku.unitsOfCell[g.first].contains { fits(g - CellSet.units[$0], inUnits: n - 1) })
    }

    /// Ensemble réparti (Distributed Disjoint Subset) : N cases, N chiffres, et pour chaque chiffre toutes ses places dans le
    /// groupe se voient. m(d) = 1 partout, donc S = N : chaque chiffre sert exactement une fois.
    /// Aucune borne : avec 9 chiffres, N vaut 9 au plus. Sur un bloc et une rangée, c'est Sue de Coq ; dans une seule zone, un
    /// ensemble nu. Ces deux cas sont laissés à leur nom.
    func disjointSubset() -> CoachStep? {
        var best: CoachCount?
        counts(size: 9, twice: 0, slack: 0) { cells, most, sum in
            let g = CellSet(cells)
            guard !Self.isSueDeCoq(g) else { return 9 }
            let elim = countEliminations(cells, most, sum)
            guard !elim.isEmpty else { return 9 }
            best = CoachCount(cells: cells.sorted(), most: most, sum: sum, eliminations: elim)
            return cells.count - 1
        }
        return best.map { countStep(.disjointSubset, $0) }
    }

    /// Un bloc, une ligne et une colonne qui le traversent, et qui contiennent tout le groupe.
    static func threeZones(_ g: CellSet) -> (box: Int, row: Int, column: Int)? {
        for b in 18..<27 {
            for r in ((b - 18) / 3 * 3)..<((b - 18) / 3 * 3 + 3) {
                for k in (9 + (b - 18) % 3 * 3)..<(12 + (b - 18) % 3 * 3) where (g - CellSet.units[b] - CellSet.units[r] - CellSet.units[k]).isEmpty { return (b, r, k) }
            }
        }
        return nil
    }

    /// Le groupe tient dans un bloc et une rangée (ou dans une seule zone).
    static func isSueDeCoq(_ g: CellSet) -> Bool {
        Sudoku.unitsOfCell[g.first].contains { u in
            let rest = g - CellSet.units[u]
            return rest.isEmpty || rest.commonUnits.contains { u >= 18 || $0 >= 18 }
        }
    }

    /// Anneau XYZ : une aile XY ou XYZ (trois cases, trois chiffres, z dans deux cases qui ne se voient pas) et un appui pour z.
    /// Avec trois cases à deux candidats, Sudoku Studio l'appelle « Fit Ring ».
    /// Source : http://forum.enjoysudoku.com/xyz-ring-t42209.html
    func xyzRing() -> CoachStep? {
        var best: CoachCount?
        counts(size: 3, twice: 1, slack: 1) { cells, most, sum in
            best = ring(cells, most, sum)
            return best == nil ? 3 : 0
        }
        return best.map { countStep(.xyzRing, $0) }
    }

    /// Comptage de sous-ensemble : un seul chiffre z peut servir deux fois, tous les autres une fois.
    /// N − 1 chiffres : S = N, le compte est juste. N chiffres : S = N + 1, et z sert au moins une fois.
    /// Sur deux zones, ce sont des ensembles presque verrouillés (`alsXZ`) : on en demande trois. Sept cases au plus en tout
    /// (`size`) : au-delà, le compte ne se suit plus et la recherche devient longue.
    /// Source : https://github.com/kyoyama-kazusa/Sudoku (docs, « Extended Subset Principle »).
    func subsetCount(size: Int) -> CoachStep? {
        var best: CoachCount?
        counts(size: size, twice: 1, slack: 1) { cells, most, sum in
            guard cells.count >= 4, most.contains(2), !Self.fits(CellSet(cells), inUnits: 2) else { return size }
            let elim = countEliminations(cells, most, sum)
            guard !elim.isEmpty else { return size }
            best = CoachCount(cells: cells.sorted(), most: most, sum: sum, eliminations: elim)
            return cells.count - 1
        }
        return best.map { countStep(.subsetCount, $0) }
    }

    /// Grand anneau (Fat Ring) : jusqu'à 8 cases sur une ligne et une colonne, autant de chiffres, un ou deux chiffres qui
    /// serviraient deux fois si un appui ne l'empêchait pas. Trois cases et un seul appui : c'est `xyzRing`.
    /// Source : commentaires de https://github.com/kyoyama-kazusa/Sudoku/blob/main/src/Sudoku.Analytics/Analytics/StepSearchers/Wings/FatRingStepSearcher.cs
    func fatRing(size: Int) -> CoachStep? {
        var best: CoachCount?
        for r in 0..<9 { for k in 9..<18 {
            counts(size: (best?.cells.count ?? size + 1) - 1, twice: 2, slack: 2, in: CellSet.units[r] | CellSet.units[k]) { cells, most, sum in
                guard cells.count >= 4 || sum == 5, let found = ring(cells, most, sum) else { return size }
                best = found
                return cells.count - 1
            }
        } }
        return best.map { countStep(.fatRing, $0) }
    }

    /// Le même groupe quand chaque chiffre pouvant servir deux fois a un appui : tous ne servent qu'une fois, et S = N.
    func ring(_ cells: [Int], _ most: [Int], _ sum: Int) -> CoachCount? {
        let doubles = (UInt8(1)...9).filter { most[Int($0)] == 2 }
        guard !doubles.isEmpty, sum - doubles.count == cells.count else { return nil }
        let group = CellSet(cells), units = doubles.map { supports($0, places[Int($0)] & group) }
        guard units.allSatisfy({ !$0.isEmpty }) else { return nil }
        let once = most.map { min($0, 1) }
        var elim = countEliminations(cells, once, cells.count).filter { !doubles.contains($0.digit) }
        var chosen: [(digit: UInt8, unit: Int)] = []
        for (z, list) in zip(doubles, units) {
            var best: (unit: Int, elim: [CandidateRef])?
            for u in list {
                let e = supportEliminations(z, places[Int(z)] & group, u)
                if best == nil || e.count > best!.elim.count { best = (u, e) }
            }
            chosen.append((z, best!.unit))
            elim += best!.elim
        }
        return elim.isEmpty ? nil : CoachCount(cells: cells.sorted(), most: once, sum: cells.count, supports: chosen, eliminations: elim)
    }

    // MARK: - Explication

    struct CoachCount {
        let cells: [Int]
        /// `most[d]` : combien de fois d peut servir dans le groupe.
        let most: [Int]
        let sum: Int
        /// Chiffres qui serviraient deux fois sans leur appui, et la zone qui l'empêche.
        var supports: [(digit: UInt8, unit: Int)] = []
        func support(_ d: UInt8) -> Int? { supports.first { $0.digit == d }?.unit }
        let eliminations: [CandidateRef]
    }

    private func countStep(_ tactic: Tactic, _ c: CoachCount) -> CoachStep {
        let group = CellSet(c.cells), n = c.cells.count, mask = union(c.cells), digits = Sudoku.digits(mask)
        func held(_ d: UInt8) -> CellSet { places[Int(d)] & group }
        let shape = Paint(cells: c.cells, on: refs(c.cells, mask: mask))
        var beats = [Beat(.look, Say("Prends ces %1$@ cases : %2$@. À elles toutes, elles n'ont que %3$@ chiffres : %4$@.", .number(n), .cells(c.cells), .number(digits.count), .digits(digits)), paint: shape)]

        if tactic == .disjointSubset, let (b, r, k) = Self.threeZones(group) {
            beats.append(Beat(.look, Say("Elles sont toutes dans %1$@, %2$@ ou %3$@, qui se croisent. On appelle aussi ce motif « Sue de Coq en trois dimensions ».", .unit(b), .unit(r), .unit(k)),
                              paint: Paint(units: [r, k], cells: c.cells, otherUnits: [b])))
        }

        // Le compte, chiffre par chiffre, en gardant pour la fin celui qui demande une explication.
        var total = 0
        for d in digits.filter({ c.most[Int($0)] == 1 && c.support($0) == nil }) + digits.filter({ c.most[Int($0)] > 1 || c.support($0) != nil }) {
            let own = held(d), cells = own.cells
            if let u = c.support(d) {
                let far = inUnit(u, d)
                total += 1
                beats.append(Beat(.look, Say("Prends maintenant le %1$@. Il semble pouvoir servir deux fois, car ses places %2$@ ne se voient pas toutes.", .digit(d), .cells(cells)), paint: Paint(cells: cells, on: refs(own, d))))
                let paint = Paint(cells: cells, otherCells: far.cells, on: refs(own, d), off: refs(far - own, d), otherUnits: [u])
                let pairs = cells.enumerated().flatMap { i, p in cells[(i + 1)...].filter { !Sudoku.sees(p, $0) }.map { [p, $0] } }
                beats.append(Beat(.why, pairs.count == 1
                    ? Say("Mais dans %1$@, le %2$@ n'a de place qu'en %3$@. Si %4$@ avaient toutes les deux le %2$@, elles verraient toutes ces places : %1$@ n'aurait plus de %2$@. Il ne sert donc qu'une fois dans le groupe. Total : %5$@.", .unit(u), .digit(d), .cells(far.cells), .cells(pairs[0]), .number(total))
                    : Say("Mais dans %1$@, le %2$@ n'a de place qu'en %3$@. Prends deux de ses places du groupe qui ne se voient pas : à elles deux, elles voient toutes celles-là. Avec le %2$@ dans les deux, %1$@ n'aurait plus de %2$@. Il ne sert donc qu'une fois dans le groupe. Total : %4$@.", .unit(u), .digit(d), .cells(far.cells), .number(total)), paint: paint))
            } else if c.most[Int(d)] == 1 {
                total += 1
                let paint = Paint(units: own.count > 1 ? [own.commonUnits[0]] : [], cells: cells, on: refs(own, d))
                beats.append(Beat(.look, own.count == 1
                    ? Say("Le %1$@ n'a qu'une place dans le groupe, %2$@. Il sert une fois au plus. Total : %3$@.", .digit(d), .cell(cells[0]), .number(total))
                    : Say("Le %1$@ : ses places dans le groupe sont toutes dans %2$@. Il y sert une fois au plus. Total : %3$@.", .digit(d), .unit(own.commonUnits[0]), .number(total)), paint: paint))
            } else {
                total += 2
                let p = cells.first { !(own - CellSet.peers[$0] - CellSet([$0])).isEmpty }!, q = (own - CellSet.peers[p] - CellSet([p])).first
                beats.append(Beat(.look, own.count == 2 ? Say("Le %1$@ peut servir deux fois : ses places %2$@ ne se voient pas. Total : %3$@.", .digit(d), .cells(cells), .number(total))
                                      : Say("Le %1$@ peut servir deux fois, par exemple en %2$@, qui ne se voient pas. Trois fois, non : parmi trois de ses places, deux se voient toujours. Total : %3$@.", .digit(d), .cells([p, q]), .number(total)),
                                  paint: Paint(cells: [p, q], otherCells: cells.filter { $0 != p && $0 != q }, on: refs(own, d))))
            }
        }

        if c.sum == n {
            beats.append(Beat(.why, Say("Le groupe a %1$@ cases à remplir, et ses chiffres peuvent servir %1$@ fois en tout. Il n'y a rien de trop : chaque chiffre doit servir autant de fois qu'on l'a compté.", .number(n)), paint: shape))
        } else {
            beats.append(Beat(.why, Say("Le groupe a %1$@ cases à remplir, et ses chiffres peuvent servir %2$@ fois en tout. C'est une fois de trop, pas plus.", .number(n), .number(c.sum)), paint: shape))
        }

        // Une raison par chiffre retiré, et par façon de l'exclure.
        for d in digits {
            let gone = c.eliminations.filter { $0.digit == d }.map(\.cell), own = held(d)
            let outside = gone.filter { !group.contains($0) }, all = outside.filter { own.isSubset(of: CellSet.peers[$0]) }
            if !all.isEmpty {
                let paint = Paint(cells: own.cells, on: refs(own, d), excluded: all.map { CandidateRef(cell: $0, digit: d) })
                beats.append(Beat(.why, c.sum == n
                    ? own.count == 1 ? Say("Le %1$@ est donc en %2$@. Les cases qui voient cette case le perdent.", .digit(d), .cell(own.first))
                                     : Say("Le %1$@ est donc pris par une de ces cases : %2$@. Une case qui les voit toutes ne peut pas l'avoir.", .digit(d), .cells(own.cells))
                    : Say("Sans le %1$@, les autres chiffres ne rempliraient que %3$@ cases sur %4$@. Au moins une de ces cases a donc le %1$@ : %2$@. Une case qui les voit toutes ne peut pas l'avoir.", .digit(d), .cells(own.cells), .number(c.sum - c.most[Int(d)]), .number(n)), paint: paint))
            }
            let rest = outside.filter { !all.contains($0) }
            if !rest.isEmpty, let u = c.support(d) {
                // Chaque place dans le groupe, avec les places qui restent dans la zone d'appui.
                let far = inUnit(u, d)
                for p in own.cells {
                    let there = far - CellSet.peers[p]
                    guard !there.isEmpty else { continue }
                    // Une place de la zone d'appui qui est aussi dans le groupe suffit à elle seule.
                    beats.append(Beat(.why, there.contains(p) ? Say("Essaie le %1$@ en %2$@, qui est aussi dans %3$@.", .digit(d), .cell(p), .unit(u))
                                          : Say("Essaie le %1$@ en %2$@. Dans %3$@, il va alors en %4$@.", .digit(d), .cell(p), .unit(u), .cells(there.cells)),
                                      paint: Paint(cells: [p], otherCells: there.cells, on: [CandidateRef(cell: p, digit: d)], off: refs(there - own, d), otherUnits: [u],
                                                   excluded: rest.map { CandidateRef(cell: $0, digit: d) })))
                }
                beats.append(Beat(.why, Say("Dans tous les cas, un %1$@ voit chacune des cases visées. Le %1$@ est donc impossible en %2$@.", .digit(d), .cells(rest)),
                                  paint: Paint(cells: own.cells, otherCells: far.cells, on: refs(own, d), off: refs(far - own, d), otherUnits: [u], excluded: rest.map { CandidateRef(cell: $0, digit: d) })))
            } else {
                for left in rest.map({ own - CellSet.peers[$0] }).uniqued() {
                    let cells = rest.filter { own - CellSet.peers[$0] == left }
                    beats.append(Beat(.why, Say("Le %1$@ doit servir deux fois. S'il était en %2$@, il ne resterait pour lui dans le groupe que %3$@ : une fois au plus. Il manquerait un chiffre pour remplir les %4$@ cases.", .digit(d), .cells(cells), .cells(left.cells), .number(n)),
                                      paint: Paint(cells: left.cells, on: refs(left, d), excluded: cells.map { CandidateRef(cell: $0, digit: d) }, faded: refs(own - left, d))))
                }
            }
            for x in gone where group.contains(x) {
                let out = [CandidateRef(cell: x, digit: d)]
                if let u = c.support(d) {
                    let far = inUnit(u, d) - CellSet([x])
                    beats.append(Beat(.why, Say("Si %1$@ prenait le %2$@, elle verrait toutes les places du %2$@ dans %3$@, qui n'en aurait plus. Le %2$@ y est donc impossible.", .cell(x), .digit(d), .unit(u)),
                                      paint: Paint(cells: [x], otherCells: far.cells, off: refs(far, d), otherUnits: [u], excluded: out)))
                    continue
                }
                if c.sum == n, let e = digits.first(where: { $0 != d && held($0) == CellSet([x]) }) {
                    beats.append(Beat(.why, Say("Le %1$@ doit servir, et il n'a qu'une place dans le groupe : %2$@. Cette case le prend, et perd le %3$@.", .digit(e), .cell(x), .digit(d)),
                                      paint: Paint(cells: [x], on: [CandidateRef(cell: x, digit: e)], excluded: out)))
                    continue
                }
                let left = own - CellSet.peers[x] - CellSet([x]), rest = group - CellSet([x])
                let room = digits.reduce(0) { $0 + min(c.most[Int($1)], Self.most($1 == d ? left : held($1) & rest)) }
                beats.append(Beat(.why, Say("Si %1$@, qui est dans le groupe, prenait le %2$@, les %3$@ autres cases du groupe ne pourraient recevoir que %4$@ chiffres en tout. L'une d'elles resterait vide : le %2$@ est donc impossible en %1$@.", .cell(x), .digit(d), .number(n - 1), .number(room)),
                                  paint: Paint(cells: c.cells, on: refs(left, d), excluded: out)))
            }
        }
        var overview = Paint(cells: c.cells, on: refs(c.cells, mask: mask))
        for (z, u) in c.supports {
            overview.otherUnits.append(u)
            overview.off += refs(inUnit(u, z) - group, z)
            overview.otherCells += (inUnit(u, z) - group).cells
        }
        overview.otherUnits = overview.otherUnits.uniqued()
        overview.otherCells = overview.otherCells.uniqued()
        // Un candidat retiré dans le groupe garde la couleur du retrait.
        overview.on.removeAll(where: c.eliminations.contains)
        overview.off.removeAll(where: c.eliminations.contains)
        return CoachStep(tactic, eliminations: c.eliminations, beats: beats, overview: overview)
    }
}

/// Motifs des grilles extrêmes : feux d'artifice, exclusion par paire, oddagones, tridagone, Exocet, ensembles
/// multi-secteurs, poisson mutant. Chaque règle est démontrée en commentaire : aucune n'est admise « parce qu'elle marche ».
extension CoachBoard {

    private func has(_ c: Int, _ d: UInt8) -> Bool { cand[c] & Sudoku.bit(d) != 0 }

    // MARK: - Feux d'artifice

    /// Un chiffre d « explose » depuis la case x (ligne r, colonne c, bloc b) vers y (sur r) et z (sur c), hors du bloc,
    /// si d n'a pas d'autre place que y sur r hors du bloc, ni que z sur c hors du bloc.
    /// Preuve : si d n'est ni en y ni en z, il est dans b à la fois sur r et sur c, donc en x. d est toujours en x, y ou z.
    private func fireworkDigits(_ x: Int, _ y: Int, _ z: Int) -> UInt16 {
        let r = Sudoku.row(x), c = 9 + Sudoku.col(x), b = 18 + Sudoku.box(x)
        var out: UInt16 = 0
        for d in UInt8(1)...9 {
            // d reste à placer sur les deux lignes.
            guard !inUnit(r, d).isEmpty, !inUnit(c, d).isEmpty else { continue }
            let onRow = inUnit(r, d) - CellSet.units[b], onCol = inUnit(c, d) - CellSet.units[b]
            if onRow.isSubset(of: CellSet([y])), onCol.isSubset(of: CellSet([z])) { out |= Sudoku.bit(d) }
        }
        return out
    }

    private func wings(_ x: Int, _ u: Int) -> [Int] { (empty & CellSet.units[u] - CellSet.units[18 + Sudoku.box(x)]).cells }

    func fireworkTriple() -> CoachStep? {
        for x in empty.cells {
            for y in wings(x, Sudoku.row(x)) { for z in wings(x, 9 + Sudoku.col(x)) {
                let digits = Sudoku.digits(fireworkDigits(x, y, z) & (cand[x] | cand[y] | cand[z]))
                guard digits.count >= 3 else { continue }
                for t in combinations(digits, 3) {
                    let mask = t.reduce(UInt16(0)) { $0 | Sudoku.bit($1) }
                    // Trois chiffres, trois cases, chacun au moins une fois : chacun exactement une fois.
                    // Un tel chiffre ailleurs dans le bloc, hors de la croix, irait à la fois en y et en z : impossible.
                    let off = empty & CellSet.units[18 + Sudoku.box(x)] - CellSet.units[Sudoku.row(x)] - CellSet.units[9 + Sudoku.col(x)]
                    let elim = refs([x, y, z], mask: ~mask) + refs(off.cells, mask: mask)
                    guard !elim.isEmpty else { continue }
                    let r = Sudoku.row(x), c = 9 + Sudoku.col(x), b = 18 + Sudoku.box(x)
                    let spread = refs(off.cells, mask: mask)
                    let paint = Paint(units: [r, c], cells: [x], otherCells: [y, z], on: refs([x, y, z], mask: mask), otherUnits: [b])
                    var beats = [
                        Beat(.look, Say("Regarde la croix formée par %1$@ et %2$@, qui se coupent en %3$@.", .unit(r), .unit(c), .cell(x)), paint: Paint(units: [r, c], cells: [x])),
                        Beat(.look, Say("Sans compter %1$@, chacun de ces chiffres y a deux places au plus, toujours les mêmes : %3$@ et %4$@. Ces chiffres sont : %2$@.", .unit(b), .digits(t), .cell(y), .cell(z)),
                             paint: Paint(units: [r, c], otherCells: [y, z], on: refs([y, z], mask: mask), otherUnits: [b])),
                        Beat(.why, Say("Prends l'un de ces chiffres et suppose qu'il n'est ni en %1$@ ni en %2$@. Alors %4$@ doit le placer dans %3$@, et %5$@ aussi. Comme %3$@ n'en contient qu'un, c'est la même case : le croisement, %6$@.", .cell(y), .cell(z), .unit(b), .unit(r), .unit(c), .cell(x)),
                             paint: Paint(units: [r, c], cells: [x], on: refs([x], mask: mask), otherUnits: [b], faded: refs([y, z], mask: mask))),
                        Beat(.why, Say("Chacun des trois chiffres occupe donc au moins une des trois cases. Trois chiffres pour trois cases : chacun en prend exactement une, et tout autre candidat y est impossible."),
                             paint: Paint(cells: [x], otherCells: [y, z], on: refs([x, y, z], mask: mask), excluded: refs([x, y, z], mask: ~mask))),
                    ]
                    if !spread.isEmpty {
                        beats.append(Beat(.why, Say("Si un de ces chiffres était ailleurs dans %1$@, hors de la ligne et de la colonne, il devrait être en %2$@ et en %3$@ à la fois. Il ne resterait qu'une case pour les deux autres chiffres : impossible.", .unit(b), .cell(y), .cell(z)),
                                          paint: Paint(cells: [x], otherCells: [y, z], otherUnits: [b], excluded: spread)))
                    }
                    return CoachStep(.fireworkTriple, eliminations: elim, beats: beats, overview: paint)
                }
            } }
        }
        return nil
    }

    /// Deux doubles feux d'artifice aux mêmes ailes : x1 (r1, c1) et x2 (r2, c2), ailes y (r1, c2) et z (r2, c1).
    /// Quatre chiffres occupent chacun au moins une des quatre cases, donc exactement une ; ceux de x1 ne vont pas en x2, et inversement.
    func fireworkQuad() -> CoachStep? {
        let free = empty.cells
        for (i, x1) in free.enumerated() {
            for x2 in free[(i + 1)...] where Sudoku.row(x1) / 3 != Sudoku.row(x2) / 3 && Sudoku.col(x1) / 3 != Sudoku.col(x2) / 3 {
                let y = Sudoku.row(x1) * 9 + Sudoku.col(x2), z = Sudoku.row(x2) * 9 + Sudoku.col(x1)
                guard empty.contains(y), empty.contains(z) else { continue }
                let one = Sudoku.digits(fireworkDigits(x1, y, z)), two = Sudoku.digits(fireworkDigits(x2, z, y))
                guard one.count >= 2, two.count >= 2 else { continue }
                for p in combinations(one, 2) { for q in combinations(two, 2) where !q.contains(p[0]) && !q.contains(p[1]) {
                    let pm = Sudoku.bit(p[0]) | Sudoku.bit(p[1]), qm = Sudoku.bit(q[0]) | Sudoku.bit(q[1])
                    // Dans le bloc d'un croisement, hors de la croix : le chiffre irait aux deux ailes à la fois, impossible.
                    func off(_ x: Int) -> [Int] { (empty & CellSet.units[18 + Sudoku.box(x)] - CellSet.units[Sudoku.row(x)] - CellSet.units[9 + Sudoku.col(x)]).cells }
                    let elim = refs([x1], mask: ~pm) + refs([x2], mask: ~qm) + refs([y, z], mask: ~(pm | qm)) + refs(off(x1), mask: pm) + refs(off(x2), mask: qm)
                    guard !elim.isEmpty else { continue }
                    let square = [x1, y, x2, z, x1]
                    let paint = Paint(cells: [x1, x2], otherCells: [y, z], on: refs([x1, y, z], mask: pm), off: refs([x2, y, z], mask: qm), path: square)
                    func arms(_ x: Int) -> [Int] { [Sudoku.row(x), 9 + Sudoku.col(x)] }
                    let spread = refs(off(x1), mask: pm) + refs(off(x2), mask: qm)
                    var beats = [
                        Beat(.look, Say("Les cases %1$@ forment un rectangle sur quatre blocs.", .cells([x1, y, z, x2])), paint: Paint(cells: [x1, x2], otherCells: [y, z], path: square)),
                        Beat(.look, Say("Premier croisement, %1$@ : sur sa ligne et sa colonne, sans compter son bloc, les chiffres %2$@ ont deux places au plus, %3$@ et %4$@.", .cell(x1), .digits(p), .cell(y), .cell(z)),
                             paint: Paint(units: arms(x1), cells: [x1], otherCells: [y, z], on: refs([x1, y, z], mask: pm), otherUnits: [18 + Sudoku.box(x1)])),
                        Beat(.look, Say("Second croisement, %1$@ : sur sa ligne et sa colonne, sans compter son bloc, les chiffres %2$@ ont deux places au plus, %3$@ et %4$@.", .cell(x2), .digits(q), .cell(y), .cell(z)),
                             paint: Paint(units: arms(x2), cells: [x2], otherCells: [y, z], off: refs([x2, y, z], mask: qm), otherUnits: [18 + Sudoku.box(x2)])),
                        Beat(.why, Say("Appelle %1$@ et %2$@ les ailes. Prends un de ces chiffres. S'il n'est dans aucune aile, sa ligne et sa colonne le placent toutes les deux dans le bloc de son croisement. C'est la même case : le croisement.", .cell(y), .cell(z)),
                             paint: Paint(cells: [x1, x2], on: refs([x1], mask: pm), off: refs([x2], mask: qm), otherUnits: [18 + Sudoku.box(x1), 18 + Sudoku.box(x2)], faded: refs([y, z], mask: pm | qm))),
                        Beat(.why, Say("Chacun des quatre chiffres occupe donc au moins une des quatre cases : ils les remplissent, une case chacun. Chaque croisement ne garde que ses deux chiffres : %1$@ garde %2$@, et %3$@ garde %4$@.", .cell(x1), .digits(p), .cell(x2), .digits(q)),
                             paint: Paint(cells: [x1, x2], otherCells: [y, z], on: refs([x1, y, z], mask: pm), off: refs([x2, y, z], mask: qm),
                                          excluded: refs([x1], mask: ~pm) + refs([x2], mask: ~qm) + refs([y, z], mask: ~(pm | qm)))),
                    ]
                    if !spread.isEmpty {
                        beats.append(Beat(.why, Say("Si un chiffre était ailleurs dans le bloc de son croisement, hors de sa ligne et de sa colonne, il devrait prendre les deux ailes. Il ne resterait que deux cases pour les trois autres chiffres : impossible."),
                                          paint: Paint(cells: [x1, x2], otherCells: [y, z], otherUnits: [18 + Sudoku.box(x1), 18 + Sudoku.box(x2)], excluded: spread)))
                    }
                    return CoachStep(.fireworkQuad, eliminations: elim, beats: beats, overview: paint)
                } }
            }
        }
        return nil
    }

    // MARK: - Exclusion par paire

    /// Deux cases : on essaie toutes leurs paires de chiffres. Une paire qui prend deux chiffres à un ensemble presque
    /// verrouillé (N cases, N + 1 chiffres) n'y laisse que N − 1 chiffres pour N cases : elle est impossible.
    func alignedPairExclusion() -> CoachStep? {
        let sets = lockedSets(upTo: 4)
        // Pour chaque ensemble et chiffre : les cases qui voient toutes ses places dans l'ensemble.
        let seen = sets.map { s in (UInt8(0)...9).map { d in d > 0 && s.mask & Sudoku.bit(d) != 0 ? (places[Int(d)] & s.cells).seenByAll : CellSet() } }
        let free = empty.cells
        for (i, p) in free.enumerated() {
            for q in free[(i + 1)...] where Sudoku.row(p) / 3 == Sudoku.row(q) / 3 || Sudoku.col(p) / 3 == Sudoku.col(q) / 3 {
                guard cand[p].nonzeroBitCount <= 5, cand[q].nonzeroBitCount <= 5 else { continue }
                let near = sets.indices.filter { k in
                    !sets[k].cells.contains(p) && !sets[k].cells.contains(q) && (sets[k].mask & cand[p] != 0) && (sets[k].mask & cand[q] != 0)
                }
                guard near.count >= 2 else { continue }
                /// Ensemble qui interdit « a en p, b en q », -1 si les deux cases se voient et a = b, `nil` si la paire est possible.
                func killer(_ a: UInt8, _ b: UInt8) -> Int? {
                    if a == b { return Sudoku.sees(p, q) ? -1 : nil }
                    return near.first { seen[$0][Int(a)].contains(p) && seen[$0][Int(b)].contains(q) }
                }
                for (c, o, flipped) in [(p, q, false), (q, p, true)] {
                    for a in Sudoku.digits(cand[c]) {
                        let partners = Sudoku.digits(cand[o])
                        let kills = partners.map { flipped ? killer($0, a) : killer(a, $0) }
                        guard kills.allSatisfy({ $0 != nil }) else { continue }
                        let tried = CandidateRef(cell: c, digit: a)
                        var beats = [Beat(.look, Say("Prends les cases %1$@ et %2$@. Mets le %3$@ en %1$@ pour voir, puis essaie chaque candidat de %2$@ avec lui.", .cell(c), .cell(o), .digit(a)),
                                          paint: Paint(cells: [c, o], on: [tried], off: refs([o], mask: cand[o])))]
                        // Un temps par paire, avec le groupe qu'elle casse.
                        for (b, k) in zip(partners, kills) {
                            let pair = [tried, CandidateRef(cell: o, digit: b)]
                            guard let k, k >= 0 else {
                                beats.append(Beat(.why, Say("Le %1$@ aussi en %2$@ ? Impossible : les deux cases se voient.", .digit(b), .cell(o)), paint: Paint(cells: [c, o], on: [tried], excluded: [pair[1]])))
                                continue
                            }
                            let s = sets[k], out = refs(s.cells.cells, mask: Sudoku.bit(a) | Sudoku.bit(b))
                            beats.append(Beat(.why, s.cells.count == 1
                                ? Say("Avec le %1$@ en %2$@, la case %3$@ voit les deux chiffres essayés et perd ses deux candidats : impossible.", .digit(b), .cell(o), .cell(s.cells.first))
                                : Say("Avec le %1$@ en %2$@, les %3$@ cases %4$@ perdent les deux chiffres essayés. Il ne leur reste pas assez de chiffres (%5$@ pour %3$@ cases) : impossible.", .digit(b), .cell(o), .number(s.cells.count), .cells(s.cells.cells), .number(s.cells.count - 1)),
                                paint: Paint(cells: [c, o], otherCells: s.cells.cells, on: pair, excluded: out)))
                        }
                        let used = kills.compactMap { $0 }.filter { $0 >= 0 }.reduce(CellSet()) { $0 | sets[$1].cells }
                        return CoachStep(.alignedPair, eliminations: [tried], beats: beats,
                                         overview: Paint(cells: [c, o], otherCells: used.cells, on: [tried], off: refs([o], mask: cand[o])),
                                         conclusion: [Say("Plus aucun candidat n'est possible en %1$@ : le %2$@ ne peut donc pas être en %3$@.", .cell(o), .digit(a), .cell(c))])
                    }
                }
            }
        }
        return nil
    }

    // MARK: - Rectangle étendu

    /// Six cases : deux lignes d'une même bande, trois colonnes de trois blocs différents (ou l'inverse), trois chiffres.
    /// Si elles ne contenaient que ces chiffres, chaque ligne en aurait une permutation : échanger les deux lignes
    /// donnerait une seconde solution.
    func extendedRectangle() -> CoachStep? {
        guard uniqueness else { return nil }
        for turned in [false, true] {
            func at(_ l: Int, _ k: Int) -> Int { turned ? k * 9 + l : l * 9 + k }
            for band in 0..<3 { for pair in [(0, 1), (0, 2), (1, 2)] {
                let l1 = band * 3 + pair.0, l2 = band * 3 + pair.1
                for i in 0..<27 {
                    let ks = [i / 9, 3 + i / 3 % 3, 6 + i % 3]
                    let cells = ks.map { at(l1, $0) } + ks.map { at(l2, $0) }
                    guard cells.allSatisfy({ values[$0] == 0 }) else { continue }
                    let digits = Sudoku.digits(union(cells))
                    guard digits.count >= 4 else { continue }
                    for t in combinations(digits, 3) {
                        let mask = t.reduce(UInt16(0)) { $0 | Sudoku.bit($1) }
                        let odd = cells.filter { cand[$0] & ~mask != 0 }
                        guard cells.allSatisfy({ cand[$0] & mask != 0 }), let (elim, why) = guardians(odd, mask) else { continue }
                        let paint = Paint(cells: Array(cells[..<3]), otherCells: Array(cells[3...]), on: refs(cells, mask: mask), off: refs(odd, mask: ~mask))
                        return CoachStep(.extendedRectangle, eliminations: elim, beats: [
                            Beat(.look, Say("Les six cases %1$@ sont sur %2$@ et dans les trois mêmes blocs. Toutes n'ont que les chiffres %3$@, sauf %4$@ (candidats en plus, en bleu).", .cells(cells), .units([l1, l2].map { turned ? 9 + $0 : $0 }), .digits(t), .cells(odd)), paint: paint),
                            Beat(.why, Say("Avec ces trois chiffres seulement, chaque rangée les aurait tous les trois. On pourrait échanger les deux rangées de trois cases : chaque ligne, colonne et bloc garderait les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une."),
                                 paint: Paint(cells: Array(cells[..<3]), otherCells: Array(cells[3...]), on: refs(cells, mask: mask), faded: refs(odd, mask: ~mask))),
                            why,
                        ], overview: paint)
                    }
                }
            } }
        }
        return nil
    }

    /// Un motif impossible sans ses candidats « gardiens » (ceux hors de `mask`) : l'un d'eux au moins est vrai.
    /// Une seule case les porte tous : elle prend l'un d'eux. Un seul chiffre : il est dans l'une de ces cases.
    private func guardians(_ cells: [Int], _ mask: UInt16) -> ([CandidateRef], Beat)? {
        guard !cells.isEmpty else { return nil }
        if cells.count == 1 {
            let elim = refs(cells, mask: mask)
            return elim.isEmpty ? nil : (elim, Beat(.why, Say("Seule %1$@ a autre chose : elle prend donc un candidat en plus (%2$@), et perd les chiffres du motif.", .cell(cells[0]), .digits(Sudoku.digits(cand[cells[0]] & ~mask))),
                                                    paint: Paint(cells: cells, off: refs(cells, mask: ~mask), excluded: elim)))
        }
        let extra = union(cells) & ~mask
        guard extra.nonzeroBitCount == 1 else { return nil }
        let d = Sudoku.digits(extra)[0]
        let elim = places[Int(d)] & CellSet(cells).seenByAll
        return elim.isEmpty ? nil : (refs(elim, d), Beat(.why, Say("Pour l'éviter, au moins une de ces cases prend le %1$@ : %2$@. Une case qui les voit toutes ne peut donc pas l'avoir.", .digit(d), .cells(cells)),
                                                         paint: Paint(cells: cells, off: refs(cells, mask: extra), excluded: refs(elim, d))))
    }

    // MARK: - Oddagone à deux chiffres

    /// Une boucle de cases en nombre impair, chacune voyant la suivante. Avec deux chiffres seulement il faudrait alterner,
    /// ce qui est impossible sur une boucle impaire : un gardien est vrai. (N'utilise pas l'unicité.)
    func bivalueOddagon() -> CoachStep? {
        for pair in combinations(Array(UInt8(1)...9), 2) {
            let mask = Sudoku.bit(pair[0]) | Sudoku.bit(pair[1])
            let pool = (places[Int(pair[0])] & places[Int(pair[1])]).cells
            guard pool.count >= 5, pool.filter({ cand[$0] == mask }).count >= 3 else { continue }
            for length in [5, 7] {
                var found: CoachStep?
                func extend(_ path: [Int], _ odd: [Int]) {
                    if path.count == length {
                        guard Sudoku.sees(path[length - 1], path[0]), let (elim, why) = guardians(odd.sorted(), mask) else { return }
                        let loop = path + [path[0]]
                        let paint = Paint(cells: path, on: refs(path, mask: mask), off: refs(odd, mask: ~mask), path: loop)
                        found = CoachStep(.bivalueOddagon, eliminations: elim, beats: [
                            Beat(.look, Say("Suis la boucle %1$@. Chaque case voit la suivante, et la dernière voit la première. Le %2$@ et le %3$@ sont possibles dans toutes.", .cells(path), .digit(pair[0]), .digit(pair[1])), paint: paint),
                            Beat(.why, Say("Avec ces deux chiffres seulement, il faudrait alterner d'une case à la suivante. La boucle a %1$@ cases, un nombre impair : la dernière aurait le même chiffre que la première, alors qu'elles se voient. C'est impossible.", .number(length)),
                                 paint: Paint(cells: [path[0], path[length - 1]], on: path.enumerated().map { CandidateRef(cell: $1, digit: pair[$0 % 2]) },
                                              faded: path.enumerated().map { CandidateRef(cell: $1, digit: pair[1 - $0 % 2]) } + refs(odd, mask: ~mask), path: loop)),
                            why,
                        ], overview: paint)
                        return
                    }
                    for c in pool where c > path[0] && !path.contains(c) && Sudoku.sees(c, path[path.count - 1]) {
                        let more = cand[c] == mask ? odd : odd + [c]
                        guard more.count <= 3 else { continue }
                        extend(path + [c], more)
                        if found != nil { return }
                    }
                }
                for s in pool {
                    extend([s], cand[s] == mask ? [] : [s])
                    if let found { return found }
                }
            }
        }
        return nil
    }

    // MARK: - Tridagone

    /// Les six façons de choisir trois cases d'un bloc, une par ligne et par colonne (`[colonne de la ligne 0, 1, 2]`).
    private static let transversals = [[0, 1, 2], [1, 2, 0], [2, 0, 1], [0, 2, 1], [1, 0, 2], [2, 1, 0]]

    /// `impossible[a][b][c][d]` : quatre blocs en rectangle (a b / c d) avec ces diagonales ne peuvent pas recevoir trois
    /// chiffres. Établi en essayant les 6⁴ remplissages, sans s'appuyer sur la théorie des parités.
    private static let impossible: Set<Int> = {
        func rows(_ t: [Int], _ p: [Int]) -> [Int] { p }                                  // chiffre de chaque ligne
        func cols(_ t: [Int], _ p: [Int]) -> [Int] { (0..<3).map { k in p[t.firstIndex(of: k)!] } } // chiffre de chaque colonne
        func apart(_ x: [Int], _ y: [Int]) -> Bool { (0..<3).allSatisfy { x[$0] != y[$0] } }
        let perms = transversals
        var out = Set<Int>()
        for a in 0..<6 { for b in 0..<6 { for c in 0..<6 { for d in 0..<6 {
            let t = [a, b, c, d].map { transversals[$0] }
            let ok = perms.contains { p in perms.contains { q in
                apart(rows(t[0], p), rows(t[1], q)) && perms.contains { r in
                    apart(cols(t[0], p), cols(t[2], r)) && perms.contains { s in
                        apart(rows(t[2], r), rows(t[3], s)) && apart(cols(t[1], q), cols(t[3], s))
                    }
                }
            } }
            if !ok { out.insert(((a * 6 + b) * 6 + c) * 6 + d) }
        } } } }
        return out
    }()

    struct Tridagon { let cells: [Int]; let digits: [UInt8]; let mask: UInt16; let guards: [Int] }

    /// Les tridagones présents, avec au plus `limit` cases gardiennes.
    func tridagons(limit: Int) -> [Tridagon] {
        var out: [Tridagon] = []
        for digits in combinations(Array(UInt8(1)...9), 3) {
            let mask = digits.reduce(UInt16(0)) { $0 | Sudoku.bit($1) }
            // Par bloc : diagonales dont les trois cases ont encore au moins deux des trois chiffres.
            let options: [[(t: Int, cells: [Int], guards: [Int])]] = (0..<9).map { b in
                Self.transversals.indices.compactMap { t in
                    let cells = (0..<3).map { r in (b / 3 * 3 + r) * 9 + b % 3 * 3 + Self.transversals[t][r] }
                    guard cells.allSatisfy({ values[$0] == 0 && (cand[$0] & mask).nonzeroBitCount >= 2 }) else { return nil }
                    let g = cells.filter { cand[$0] & ~mask != 0 }
                    return g.count <= limit ? (t, cells, g) : nil
                }
            }
            for (r1, r2) in [(0, 1), (0, 2), (1, 2)] { for (c1, c2) in [(0, 1), (0, 2), (1, 2)] {
                let o = [r1 * 3 + c1, r1 * 3 + c2, r2 * 3 + c1, r2 * 3 + c2].map { options[$0] }
                guard o.allSatisfy({ !$0.isEmpty }) else { continue }
                for a in o[0] { for b in o[1] where a.guards.count + b.guards.count <= limit {
                    for c in o[2] where a.guards.count + b.guards.count + c.guards.count <= limit { for d in o[3] {
                        let guards = a.guards + b.guards + c.guards + d.guards
                        guard guards.count <= limit, !guards.isEmpty, Self.impossible.contains(((a.t * 6 + b.t) * 6 + c.t) * 6 + d.t) else { continue }
                        out.append(Tridagon(cells: a.cells + b.cells + c.cells + d.cells, digits: digits, mask: mask, guards: guards))
                    } }
                } }
            } }
        }
        return out
    }

    /// Les trois cases de chaque bloc, puis le bloc dont le sens diffère des trois autres.
    private func tridagonBlocks(_ t: Tridagon) -> (blocks: [[Int]], odd: Int) {
        let blocks = (0..<4).map { Array(t.cells[($0 * 3)..<($0 * 3 + 3)]) }
        // Sens d'un bloc : la colonne de ses cases, de haut en bas, avance ou recule.
        let turns = blocks.map { b in (Sudoku.col(b[1]) - Sudoku.col(b[0]) + 3) % 3 == 1 }
        let forward = turns.filter { $0 }.count
        return (blocks, turns.firstIndex(of: forward == 1)!)
    }

    func tridagonPaint(_ t: Tridagon) -> Paint {
        let (blocks, odd) = tridagonBlocks(t)
        return Paint(cells: blocks.enumerated().filter { $0.offset != odd }.flatMap(\.element), otherCells: blocks[odd],
                     on: refs(t.cells, mask: t.mask), off: refs(t.guards, mask: ~t.mask))
    }

    func tridagonLook(_ t: Tridagon) -> [Beat] {
        let (b, _) = tridagonBlocks(t)
        let paint = tridagonPaint(t)
        return [Beat(.look, Say("Quatre blocs forment un rectangle. Dans chacun, prends trois cases, une par ligne et une par colonne : %1$@ ; %2$@ ; %3$@ ; %4$@.", .cells(b[0]), .cells(b[1]), .cells(b[2]), .cells(b[3])),
                     paint: Paint(cells: paint.cells, otherCells: paint.otherCells)),
                Beat(.look, Say("Ces douze cases n'ont que les chiffres %2$@, sauf %1$@ (candidats en plus, en bleu).", .cells(t.guards), .digits(t.digits)), paint: paint)]
    }

    func tridagonRule(_ t: Tridagon) -> Say {
        let (blocks, odd) = tridagonBlocks(t)
        return Say("Avec ces trois chiffres seulement, on ne peut pas remplir les douze cases. Le sens des cases compte : trois blocs les ont dans un sens, et %1$@ dans l'autre. Tous les remplissages donnent alors deux chiffres égaux sur une ligne ou une colonne.", .unit(18 + Sudoku.box(blocks[odd][0])))
    }

    func tridagon() -> CoachStep? {
        for t in tridagons(limit: 4) {
            guard let (elim, why) = guardians(t.guards, t.mask) else { continue }
            let paint = tridagonPaint(t)
            return CoachStep(.tridagon, eliminations: elim, beats: tridagonLook(t) + [Beat(.why, tridagonRule(t), paint: paint), why], overview: paint)
        }
        return nil
    }

    // MARK: - Exocet

    /// Junior Exocet. Dans une bande : deux cases de base (même bloc, même ligne), 3 ou 4 chiffres en tout ; une cible dans
    /// chacun des deux autres blocs, sur les deux autres lignes ; leurs compagnes (même colonne, dernière ligne) sans aucun
    /// chiffre de base. Les trois colonnes de croisement passent par les cibles et la troisième case de la base.
    ///
    /// Preuve. Soit p un chiffre vrai de la base. Dans la bande, p n'est ni ailleurs sur la ligne de base, ni dans la
    /// troisième colonne (même bloc), ni dans une compagne : sur les colonnes de croisement, il n'y va que dans une cible.
    /// Or p occupe chacune des trois colonnes, et hors de la bande deux rangées couvrent toutes ses places (deux au plus).
    /// Il est donc dans une cible au moins. Les deux chiffres vrais de la base remplissent ainsi les deux cibles, un chacun.
    func exocet() -> CoachStep? {
        for turned in [false, true] {
            func at(_ l: Int, _ k: Int) -> Int { turned ? k * 9 + l : l * 9 + k }
            func line(_ l: Int) -> Int { turned ? 9 + l : l }
            func cross(_ k: Int) -> Int { turned ? k : 9 + k }
            for baseLine in 0..<9 { for stack in 0..<3 { for skip in 0..<3 {
                let ks = (0..<3).filter { $0 != skip }.map { stack * 3 + $0 }
                let base = ks.map { at(baseLine, $0) }
                guard base.allSatisfy({ values[$0] == 0 }) else { continue }
                let mask = union(base)
                guard (3...4).contains(mask.nonzeroBitCount) else { continue }
                let rest = (0..<3).map { baseLine / 3 * 3 + $0 }.filter { $0 != baseLine }
                let far = (0..<3).filter { $0 != stack }
                for (l1, l2) in [(rest[0], rest[1]), (rest[1], rest[0])] {
                    for i in 0..<9 {
                        let k1 = far[0] * 3 + i / 3, k2 = far[1] * 3 + i % 3
                        let targets = [at(l1, k1), at(l2, k2)], mates = [at(l2, k1), at(l1, k2)]
                        guard targets.allSatisfy({ values[$0] == 0 && cand[$0] & mask != 0 }),
                              mates.allSatisfy({ values[$0] != 0 ? mask & Sudoku.bit(values[$0]) == 0 : cand[$0] & mask == 0 }) else { continue }
                        let columns = [stack * 3 + skip, k1, k2]
                        let outside = (0..<9).filter { $0 / 3 != baseLine / 3 }
                        // Miroirs : le chiffre de la cible 1 est aussi dans l'autre bloc, à côté de la cible 2 (et inversement).
                        let mirrors = [(0..<3).map { at(l2, far[1] * 3 + $0) }.filter { $0 != targets[1] },
                                       (0..<3).map { at(l1, far[0] * 3 + $0) }.filter { $0 != targets[0] }]
                        // Pour chaque chiffre : dans quelles cibles il peut aller. `nil` : le motif n'est pas un Exocet.
                        var allowed: [UInt8: [Bool]] = [:]
                        var valid = true
                        // Chiffres exclus, cible par cible, avec leur raison (pour l'explication).
                        var alone: [UInt8] = [], crossed: [(digit: UInt8, target: Int)] = [], mirrored: [(digit: UInt8, target: Int)] = []
                        for d in Sudoku.digits(mask) {
                            let spots = outside.flatMap { l in columns.map { (l, $0) } }.filter { values[at($0.0, $0.1)] == d || has(at($0.0, $0.1), d) }
                            let ls = Array(Set(spots.map(\.0))).sorted(), cs = Array(Set(spots.map(\.1))).sorted()
                            var fits = targets.map { has($0, d) }
                            func covered(_ usedLines: [Int], _ usedColumns: [Int]) -> Bool { spots.allSatisfy { usedLines.contains($0.0) || usedColumns.contains($0.1) } }
                            // Deux couvertures au plus : deux rangées, ou une rangée et une colonne de croisement, ou deux colonnes.
                            let mixed = cs.filter { c in ls.contains { covered([$0], [c]) } || covered([], [c]) || cs.contains { covered([], [c, $0]) } }
                            guard ls.count <= 2 || !mixed.isEmpty else { valid = false; break }
                            // Une seule couverture suffit : il faudrait d dans les deux cibles, impossible.
                            if ls.count <= 1 || cs.count <= 1 { fits = [false, false]; alone.append(d) }
                            // Couvert par la colonne d'une cible : si d était dans cette cible, il manquerait une de ses trois places.
                            for (t, k) in [k1, k2].enumerated() where fits[t] && mixed.contains(k) { fits[t] = false; crossed.append((d, t)) }
                            for t in 0..<2 where fits[t] && !mirrors[t].contains(where: { values[$0] == d || has($0, d) }) { fits[t] = false; mirrored.append((d, t)) }
                            allowed[d] = fits
                        }
                        guard valid else { continue }
                        // Couples encore possibles : p en cible 1, q en cible 2, et les deux dans la base.
                        var inTarget: [UInt16] = [0, 0], inBase: [UInt16] = [0, 0]
                        for (p, fp) in allowed where fp[0] { for (q, fq) in allowed where fq[1] && p != q {
                            for (x, y) in [(p, q), (q, p)] where has(base[0], x) && has(base[1], y) {
                                inTarget[0] |= Sudoku.bit(p); inTarget[1] |= Sudoku.bit(q)
                                inBase[0] |= Sudoku.bit(x); inBase[1] |= Sudoku.bit(y)
                            }
                        } }
                        guard inBase[0] != 0 else { continue }
                        let elim = (0..<2).flatMap { refs([targets[$0]], mask: ~inTarget[$0]) } + (0..<2).flatMap { refs([base[$0]], mask: ~inBase[$0]) }
                        guard !elim.isEmpty else { continue }
                        let gone = Sudoku.digits(mask).filter { inBase[0] & Sudoku.bit($0) == 0 && inBase[1] & Sudoku.bit($0) == 0 }
                        let lines = columns.sorted().map(cross)
                        let paint = Paint(units: lines, cells: base, otherCells: targets, on: refs(base, mask: mask), off: refs(targets, mask: mask))
                        let beyond = outside.flatMap { l in columns.map { at(l, $0) } }.sorted()
                        var beats = [
                            Beat(.look, Say("D'abord la base, deux cases alignées d'un bloc : %1$@. Elles n'ont que ces candidats : %2$@. Deux d'entre eux sont les bons.", .cells(base), .digits(Sudoku.digits(mask))),
                                 paint: Paint(cells: base, on: refs(base, mask: mask))),
                            Beat(.look, Say("Puis les cibles, une dans chacun des deux blocs voisins : %1$@ et %2$@. À côté de chaque cible, une case ne doit avoir aucun chiffre de la base, sa compagne : %3$@.", .cell(targets[0]), .cell(targets[1]), .cells(mates)),
                                 paint: Paint(cells: targets, otherCells: mates, off: refs(targets, mask: mask))),
                            Beat(.why, Say("Prends un des deux bons chiffres de la base et suis %1$@. Dans les trois blocs alignés, ce chiffre n'y a de place que dans une cible : ailleurs, la base l'exclut ou la compagne ne l'a pas.", .units(lines)),
                                 paint: Paint(units: lines, cells: base, otherCells: targets, on: refs(base, mask: mask), off: refs(targets, mask: mask))),
                            Beat(.why, Say("Il doit y figurer trois fois, une par zone. Hors de ces blocs, ses places se rangent dans deux zones : il ne peut y être que deux fois au plus. Il occupe donc au moins une cible."),
                                 paint: Paint(units: lines, otherCells: targets, on: refs(beyond, mask: mask), off: refs(targets, mask: mask))),
                            Beat(.why, Say("Les deux bons chiffres de la base occupent chacun au moins une cible, et il y a deux cibles : une chacun. Tout autre candidat y est impossible."),
                                 paint: Paint(cells: base, otherCells: targets, on: refs(base, mask: mask), off: refs(targets, mask: mask), excluded: refs(targets, mask: ~mask))),
                        ]
                        for d in alone {
                            beats.append(Beat(.why, Say("Hors de ces blocs, ces trois zones ne peuvent recevoir le %1$@ qu'une fois au plus. S'il était dans la base, il lui faudrait les deux cibles, et l'autre chiffre de la base n'en aurait aucune : c'est impossible.", .digit(d)),
                                              paint: Paint(units: lines, cells: base, otherCells: targets, on: refs(beyond, mask: Sudoku.bit(d)), excluded: refs(base + targets, mask: Sudoku.bit(d)))))
                        }
                        for (d, t) in crossed {
                            beats.append(Beat(.why, Say("Si %2$@ prenait le %1$@, ce chiffre n'aurait plus assez de places hors de ces blocs pour les deux autres zones : %2$@ perd donc le %1$@.", .digit(d), .cell(targets[t])),
                                              paint: Paint(units: lines, cells: [targets[t]], on: refs(beyond, mask: Sudoku.bit(d)), excluded: [CandidateRef(cell: targets[t], digit: d)])))
                        }
                        for (d, t) in mirrored {
                            beats.append(Beat(.why, Say("Si %2$@ prenait le %1$@, le bloc de %3$@ devrait aussi le placer juste à côté de cette autre cible, en %4$@. Le %1$@ n'y est pas possible : %2$@ le perd donc.", .digit(d), .cell(targets[t]), .cell(targets[1 - t]), .cells(mirrors[t])),
                                              paint: Paint(cells: [targets[t]], otherCells: mirrors[t] + [targets[1 - t]], excluded: [CandidateRef(cell: targets[t], digit: d)])))
                        }
                        if !gone.isEmpty {
                            beats.append(Beat(.why, Say("Les deux bons chiffres de la base sont dans les cibles. Un chiffre qui n'a plus de cible possible n'est donc pas dans la base : %1$@.", .digits(gone)),
                                              paint: Paint(cells: base, otherCells: targets, excluded: gone.flatMap { refs(base, mask: Sudoku.bit($0)) })))
                        }
                        return CoachStep(.exocet, eliminations: elim, beats: beats, overview: paint)
                    }
                }
            } } }
        }
        return nil
    }

    // MARK: - Ensemble multi-secteurs

    /// N cases au croisement de quelques lignes et colonnes. Les chiffres « maison » sont comptés par ligne, les autres
    /// par colonne. Chaque case consomme un de ces N comptes, et aucun ne sert deux fois : tous servent, dans le groupe.
    /// Chaque chiffre compté disparaît donc du reste de sa ligne ou de sa colonne.
    func multiSectorLockedSet() -> CoachStep? {
        var best: (size: Int, rows: [Int], cols: [Int], home: UInt16, cells: [Int], elim: [CandidateRef])?
        for rowSet in 1..<512 where (2...7).contains(rowSet.nonzeroBitCount) {
            let rows = (0..<9).filter { rowSet & (1 << $0) != 0 }
            var count = [Int](repeating: 0, count: 9), all = [UInt16](repeating: 0, count: 9)
            for c in 0..<9 { for r in rows where values[r * 9 + c] == 0 { count[c] += 1; all[c] |= cand[r * 9 + c] } }
            for home in UInt16(1)..<511 where home.nonzeroBitCount >= 2 && home.nonzeroBitCount <= 7 {
                var cols: [Int] = [], balance = 0
                for c in 0..<9 where count[c] > 0 {
                    let gain = count[c] - (all[c] & ~home).nonzeroBitCount
                    if gain > 0 { cols.append(c); balance += gain }
                }
                guard cols.count >= 2 else { continue }
                var size = 0
                for r in rows {
                    var m: UInt16 = 0
                    for c in cols { m |= cand[r * 9 + c]; if values[r * 9 + c] == 0 { size += 1 } }
                    balance -= (m & home).nonzeroBitCount
                    if balance < 0 { break }
                }
                guard balance == 0, size < (best?.size ?? .max) else { continue }
                let cells = rows.flatMap { r in cols.map { r * 9 + $0 } }.filter { values[$0] == 0 }
                let group = CellSet(cells)
                var elim: [CandidateRef] = []
                for r in rows { elim += refs((empty & CellSet.units[r] - group).cells, mask: union(cells.filter { Sudoku.row($0) == r }) & home) }
                for c in cols { elim += refs((empty & CellSet.units[9 + c] - group).cells, mask: union(cells.filter { Sudoku.col($0) == c }) & ~home) }
                if !elim.isEmpty { best = (size, rows, cols, home, cells, elim.uniqued()) }
            }
        }
        guard let best else { return nil }
        let away = Sudoku.allDigits & ~best.home
        let rows = best.rows, cols = best.cols.map { 9 + $0 }
        let paint = Paint(units: rows, cells: best.cells, on: refs(best.cells, mask: best.home), off: refs(best.cells, mask: away), otherUnits: cols)
        let byRow = Sudoku.digits(best.home & union(best.cells)), byColumn = Sudoku.digits(away & union(best.cells))
        let families = byColumn.isEmpty ? Say("Ici, une seule famille de chiffres, la verte, comptée ligne par ligne : %1$@.", .digits(byRow))
            : byRow.isEmpty ? Say("Ici, une seule famille de chiffres, la bleue, comptée colonne par colonne : %1$@.", .digits(byColumn))
            : Say("Sépare les chiffres en deux familles. La verte se compte ligne par ligne : %1$@. La bleue se compte colonne par colonne : %2$@.", .digits(byRow), .digits(byColumn))
        var beats = [Beat(.look, Say("Prends %2$@, puis %3$@. Garde les %1$@ cases vides où elles se croisent.", .number(best.size), .units(rows), .units(cols)),
                          paint: Paint(units: rows, cells: best.cells, otherUnits: cols)),
                     Beat(.look, families, paint: paint)]
        for r in best.rows {
            let cells = best.cells.filter { Sudoku.row($0) == r }, m = union(cells) & best.home
            if m != 0 { beats.append(Beat(.look, Say("Dans %1$@, ces cases peuvent recevoir, dans la famille verte : %2$@.", .unit(r), .digits(Sudoku.digits(m))), paint: Paint(units: [r], cells: cells, on: refs(cells, mask: m)))) }
        }
        for c in best.cols {
            let cells = best.cells.filter { Sudoku.col($0) == c }, m = union(cells) & away
            if m != 0 { beats.append(Beat(.look, Say("Dans %1$@, ces cases peuvent recevoir, dans la famille bleue : %2$@.", .unit(9 + c), .digits(Sudoku.digits(m))), paint: Paint(units: [9 + c], cells: cells, off: refs(cells, mask: m)))) }
        }
        beats.append(Beat(.why, Say("Additionne : cela fait %1$@ emplacements, pour %1$@ cases. Chaque case en utilise un. Un chiffre ne sert qu'une fois dans sa ligne ou sa colonne, donc aucun emplacement ne sert deux fois : ils servent tous.", .number(best.size)), paint: paint))
        beats.append(Beat(.why, Say("Chaque chiffre compté est donc pris par une case du groupe, dans la ligne ou la colonne où on l'a compté. Il disparaît du reste de cette ligne ou de cette colonne."), paint: paint))
        return CoachStep(.multiSector, eliminations: best.elim, beats: beats, overview: paint)
    }

    // MARK: - Poisson mutant

    /// Poisson de taille 2 ou 3 dont les zones sont quelconques (lignes, colonnes et blocs mêlés), deux nageoires au plus.
    /// Même preuve que les autres poissons : n zones sans case commune demandent n chiffres, n zones les couvrent.
    func mutantFish() -> CoachStep? {
        for n in 2...3 { for d in UInt8(1)...9 {
            let units = (0..<27).filter { (2...5).contains(inUnit($0, d).count) }
            for combo in combinations(units, n) {
                let sets = combo.map { inUnit($0, d) }
                let cells = sets.reduce(CellSet(), |)
                guard sets.reduce(0, { $0 + $1.count }) == cells.count else { continue }
                var hit: (covers: [Int], fins: CellSet, elim: CellSet)?
                func cover(_ left: CellSet, _ covers: [Int], _ fins: CellSet) {
                    if left.isEmpty {
                        guard covers.count == n else { return }
                        var elim = places[Int(d)] & covers.reduce(CellSet()) { $0 | CellSet.units[$1] } - cells
                        if !fins.isEmpty { elim = elim & fins.seenByAll }
                        if !elim.isEmpty { hit = (covers, fins, elim) }
                        return
                    }
                    let c = left.first
                    if covers.count < n {
                        for u in Sudoku.unitsOfCell[c] where !combo.contains(u) && !covers.contains(u) {
                            cover(left - CellSet.units[u], covers + [u], fins)
                            if hit != nil { return }
                        }
                    }
                    if fins.count < 2 { cover(left - CellSet([c]), covers, fins | CellSet([c])) }
                }
                cover(cells, [], CellSet())
                guard let hit else { continue }
                return mixedFishStep(.mutantFish, d, combo, hit.covers, cells - hit.fins, hit.fins, hit.elim)
            }
        } }
        return nil
    }

    // MARK: - Filets forçants

    /// Les conséquences d'une possibilité, tirées avec des singletons seulement. Chaque coup garde ceux dont il dépend.
    private struct NetBranch {
        struct Move { let cell: Int; let digit: UInt8; let unit: Int; let premises: [Int] } // unit : -1 = singleton nu, -2 = départ
        var values: [UInt8]
        var cand: [UInt16]
        var cause = [Int](repeating: -1, count: 729)
        var moves: [Move] = []

        mutating func place(_ m: Move) {
            let k = moves.count
            moves.append(m)
            for e in Sudoku.digits(cand[m.cell]) where e != m.digit { cause[m.cell * 9 + Int(e) - 1] = k }
            values[m.cell] = m.digit
            cand[m.cell] = 0
            for p in Sudoku.peers[m.cell] where cand[p] & Sudoku.bit(m.digit) != 0 {
                cand[p] &= ~Sudoku.bit(m.digit)
                cause[p * 9 + Int(m.digit) - 1] = k
            }
        }

        /// Déroule tout. Faux si la possibilité se contredit.
        mutating func run() -> Bool {
            search: while true {
                for c in 0..<81 where values[c] == 0 {
                    if cand[c] == 0 { return false }
                    if cand[c].nonzeroBitCount == 1 {
                        let d = Sudoku.digits(cand[c])[0]
                        place(Move(cell: c, digit: d, unit: -1, premises: (0..<9).map { cause[c * 9 + $0] }.filter { $0 >= 0 }.uniqued()))
                        continue search
                    }
                }
                for u in 0..<27 {
                    var once: UInt16 = 0, twice: UInt16 = 0, done: UInt16 = 0
                    for c in Sudoku.units[u] {
                        if values[c] != 0 { done |= Sudoku.bit(values[c]) }
                        twice |= once & cand[c]
                        once |= cand[c]
                    }
                    if once | done != Sudoku.allDigits { return false }
                    let single = once & ~twice
                    if single != 0 {
                        let d = Sudoku.digits(single)[0]
                        let c = Sudoku.units[u].first { cand[$0] & Sudoku.bit(d) != 0 }!
                        place(Move(cell: c, digit: d, unit: u, premises: Sudoku.units[u].filter { $0 != c }.map { cause[$0 * 9 + Int(d) - 1] }.filter { $0 >= 0 }.uniqued()))
                        continue search
                    }
                }
                return true
            }
        }

        /// Les coups dont dépend celui-ci, lui compris, dans l'ordre.
        func trace(_ k: Int) -> [Int] {
            var needed = Set([k]), stack = [k]
            while let i = stack.popLast() { for p in moves[i].premises where needed.insert(p).inserted { stack.append(p) } }
            return needed.sorted()
        }
    }

    /// Toutes les possibilités d'une case, ou d'un chiffre dans une zone, mènent à la même conclusion.
    func forcingNet(_ only: Tactic?) -> CoachStep? {
        var memo: [Int: NetBranch?] = [:]
        func branch(_ c: Int, _ d: UInt8) -> NetBranch? {
            let key = c * 9 + Int(d) - 1
            if let known = memo[key] { return known }
            var b = NetBranch(values: values, cand: cand)
            b.place(.init(cell: c, digit: d, unit: -2, premises: []))
            let result: NetBranch? = b.run() ? b : nil
            memo[key] = .some(result)
            return result
        }
        var starts: [(options: [CandidateRef], unit: Int)] = []
        if only != .regionForcingNet { starts += empty.cells.filter { cand[$0].nonzeroBitCount > 1 }.map { (refs([$0], mask: cand[$0]), -1) } }
        if only != .cellForcingNet {
            for u in 0..<27 { for d in UInt8(1)...9 { let s = inUnit(u, d); if s.count >= 2 { starts.append((refs(s, d), u)) } } }
        }
        var best: (cost: Int, unit: Int, target: CandidateRef, isTrue: Bool, options: [CandidateRef], branches: [NetBranch], traces: [[Int]])?
        for s in starts {
            let branches = s.options.compactMap { branch($0.cell, $0.digit) }
            guard branches.count == s.options.count else { continue }
            for c in empty.cells { for d in Sudoku.digits(cand[c]) {
                let isTrue = branches.allSatisfy { $0.values[c] == d }
                guard isTrue || branches.allSatisfy({ $0.cause[c * 9 + Int(d) - 1] >= 0 }) else { continue }
                let traces = branches.map { b in b.trace(isTrue ? b.moves.firstIndex { $0.cell == c }! : b.cause[c * 9 + Int(d) - 1]) }
                let cost = traces.reduce(0) { $0 + $1.count }
                if cost < (best?.cost ?? .max) { best = (cost, s.unit, CandidateRef(cell: c, digit: d), isTrue, s.options, branches, traces) }
            } }
        }
        guard let best else { return nil }
        let start = Paint(units: best.unit >= 0 ? [best.unit] : [], cells: best.options.map(\.cell).uniqued(), on: best.options)
        let look = best.unit < 0
            ? Say("La case %1$@ contient forcément l'un de ces chiffres : %2$@. Essaie-les tous.", .cell(best.options[0].cell), .digits(best.options.map(\.digit)))
            : Say("Dans %1$@, le %2$@ est forcément dans l'une de ces cases : %3$@. Essaie-les toutes.", .unit(best.unit), .digit(best.options[0].digit), .cells(best.options.map(\.cell)))
        let goal = InferenceNode(best.target.digit, cell: best.target.cell)
        // La case visée est annoncée, et reste marquée pendant tous les essais.
        var aim = start
        aim.otherCells = [best.target.cell]
        if best.isTrue { aim.on += goal.candidates } else { aim.excluded = goal.candidates }
        var beats = [Beat(role: .look, lines: [look], paint: start), Beat(.look, Self.goal(goal, best.isTrue), paint: aim)]
        for (k, (b, trace)) in zip(best.branches, best.traces).enumerated() {
            var paint = Paint(otherCells: [best.target.cell])
            let opening = Self.openings(best.options.map { InferenceNode($0.digit, cell: $0.cell) })[k]
            for (i, k) in trace.enumerated() {
                let m = b.moves[k]
                paint.on.append(CandidateRef(cell: m.cell, digit: m.digit))
                paint.cells = [m.cell]
                paint.units = m.unit >= 0 ? [m.unit] : []
                var lines: [Say]
                switch m.unit {
                case -2: lines = [opening]
                case -1: lines = [Say("%1$@ prend le %2$@ : c'est son seul candidat restant.", .cell(m.cell), .digit(m.digit))]
                default: lines = [Say("%1$@ prend le %2$@ : c'est sa seule place dans %3$@.", .cell(m.cell), .digit(m.digit), .unit(m.unit))]
                }
                if i == trace.count - 1 {
                    lines.append(best.isTrue ? Say("Dans cet essai, %1$@ est donc vrai.", .node(goal)) : Say("Dans cet essai, %1$@ est donc faux.", .node(goal)))
                    if !best.isTrue { paint.excluded = goal.candidates }
                }
                beats.append(Beat(role: .why, lines: lines, paint: paint))
            }
        }
        return CoachStep(best.unit < 0 ? .cellForcingNet : .regionForcingNet,
                         placements: best.isTrue ? [Placement(cell: best.target.cell, digit: best.target.digit)] : [],
                         eliminations: best.isTrue ? [] : [best.target], beats: beats, overview: start,
                         conclusion: [best.isTrue ? Say("Toutes les possibilités mènent à la même conclusion : %1$@ est vrai.", .node(goal))
                                                  : Say("Toutes les possibilités mènent à la même conclusion : %1$@ est faux.", .node(goal))])
    }
}

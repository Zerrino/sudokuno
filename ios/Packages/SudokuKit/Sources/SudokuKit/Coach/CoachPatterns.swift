/// Les techniques à motif : singletons, sous-ensembles, poissons, ailes, coloriage, Sue de Coq.
/// Chaque recherche rend le premier coup utile, avec son explication.
extension CoachBoard {
    func refs(_ cells: CellSet, _ d: UInt8) -> [CandidateRef] { cells.cells.map { CandidateRef(cell: $0, digit: d) } }

    /// Les candidats de ces cases parmi ces chiffres.
    func refs(_ cells: [Int], mask: UInt16) -> [CandidateRef] {
        cells.flatMap { c in Sudoku.digits(cand[c] & mask).map { CandidateRef(cell: c, digit: $0) } }
    }

    func inUnit(_ u: Int, _ d: UInt8) -> CellSet { places[Int(d)] & CellSet.units[u] }

    func union(_ cells: [Int]) -> UInt16 { cells.reduce(0) { $0 | cand[$1] } }

    // MARK: - Singletons

    func fullHouse() -> CoachStep? {
        for u in 0..<27 {
            let rest = empty & CellSet.units[u]
            guard rest.count == 1 else { continue }
            let c = rest.first
            guard cand[c].nonzeroBitCount == 1 else { continue }
            let d = Sudoku.digits(cand[c])[0]
            return CoachStep(.fullHouse, placements: [Placement(cell: c, digit: d)],
                             look: [Say("Dans %1$@, il ne reste qu'une case vide : %2$@.", .unit(u), .cell(c))],
                             why: [Say("Une ligne, une colonne ou un bloc contient chaque chiffre de 1 à 9 une seule fois. Il ne manque ici que le %1$@.", .digit(d))],
                             paint: Paint(units: [u], cells: [c]))
        }
        return nil
    }

    func hiddenSingle(units: Range<Int>, _ tactic: Tactic) -> CoachStep? {
        for u in units {
            for d in UInt8(1)...9 {
                let spots = inUnit(u, d)
                guard spots.count == 1 else { continue }
                let c = spots.first
                // Les chiffres déjà posés qui ferment les autres cases : ce que l'œil doit suivre.
                var blockers: [Int] = [], pencil: [Int] = []
                for other in (empty & CellSet.units[u]).cells where other != c {
                    if let b = Sudoku.peers[other].first(where: { values[$0] == d }) {
                        if !blockers.contains(b) { blockers.append(b) }
                    } else { pencil.append(other) }
                }
                blockers.sort()
                let paint = Paint(units: [u], cells: [c], otherCells: blockers)
                var beats = [Beat(.look, Say("Cherche la place du %1$@ dans %2$@ : il n'y en a qu'une, %3$@.", .digit(d), .unit(u), .cell(c)), paint: Paint(units: [u], cells: [c]))]
                if !blockers.isEmpty {
                    beats.append(Beat(.why, Say("Le %1$@ est déjà posé en %2$@ (en bleu). Un chiffre ne se répète ni sur une ligne, ni sur une colonne, ni dans un bloc : cela ferme d'autres cases vides dans %3$@.", .digit(d), .cells(blockers), .unit(u)), paint: paint))
                }
                if !pencil.isEmpty {
                    beats.append(Beat(.why, Say("Dans %2$@, le %1$@ avait encore d'autres places : des étapes précédentes les ont éliminées.", .digit(d), .unit(u)),
                                      paint: Paint(units: [u], cells: [c], otherCells: pencil)))
                }
                return CoachStep(tactic, placements: [Placement(cell: c, digit: d)], beats: beats, overview: paint,
                                 conclusion: [Say("Il faut un %1$@ dans %2$@, et une seule case peut encore le recevoir : c'est la bonne.", .digit(d), .unit(u))])
            }
        }
        return nil
    }

    func nakedSingle() -> CoachStep? {
        for c in empty.cells where cand[c].nonzeroBitCount == 1 {
            let d = Sudoku.digits(cand[c])[0]
            var seen: UInt16 = 0
            // Un exemplaire de chaque chiffre exclu suffit pour les compter sur la grille.
            var witnesses: [Int] = []
            for p in Sudoku.peers[c] where values[p] != 0 && seen & Sudoku.bit(values[p]) == 0 { seen |= Sudoku.bit(values[p]); witnesses.append(p) }
            witnesses.sort()
            let crossed = Sudoku.digits(Sudoku.allDigits & ~seen & ~cand[c])
            let paint = Paint(units: Sudoku.unitsOfCell[c], cells: [c], otherCells: witnesses)
            let alone = Paint(units: Sudoku.unitsOfCell[c], cells: [c])
            var beats = [Beat(.look, Say("Regarde la case %1$@ : un seul chiffre y est encore possible, le %2$@.", .cell(c), .digit(d)), paint: alone)]
            if !witnesses.isEmpty {
                beats.append(Beat(.why, Say("À elles trois, sa ligne, sa colonne et son bloc contiennent déjà %1$@ : tous ces chiffres sont exclus.", .digits(Sudoku.digits(seen))), paint: paint))
            }
            if !crossed.isEmpty { beats.append(Beat(.why, Say("Des étapes précédentes ont déjà retiré de cette case : %1$@.", .digits(crossed)), paint: alone)) }
            return CoachStep(.nakedSingle, placements: [Placement(cell: c, digit: d)], beats: beats, overview: paint)
        }
        return nil
    }

    // MARK: - Intersections et sous-ensembles

    func lockedCandidates(units: Range<Int>, _ tactic: Tactic) -> CoachStep? {
        for u in units {
            for d in UInt8(1)...9 {
                let spots = inUnit(u, d)
                guard spots.count >= 2 else { continue }
                for other in spots.commonUnits where other != u {
                    let elim = inUnit(other, d) - spots
                    guard !elim.isEmpty else { continue }
                    return CoachStep(tactic, eliminations: refs(elim, d),
                                     look: [Say("Dans %1$@, le %2$@ n'a que ces places : %3$@. Elles sont aussi toutes dans %4$@.", .unit(u), .digit(d), .cells(spots.cells), .unit(other))],
                                     why: [Say("%2$@ a besoin d'un %1$@ : il sera dans une de ces cases. Il sera donc aussi dans %3$@, qui n'en accepte qu'un. Les autres cases dans %3$@ perdent le %1$@.", .digit(d), .unit(u), .unit(other))],
                                     paint: Paint(units: [u], cells: spots.cells, on: refs(spots, d), otherUnits: [other]))
                }
            }
        }
        return nil
    }

    /// Paire ou triplet nu dans un bloc ET une ligne à la fois : il nettoie les deux.
    func lockedSubset(_ n: Int) -> CoachStep? {
        for b in 18..<27 {
            for line in 0..<18 {
                let pool = (empty & CellSet.units[b] & CellSet.units[line]).cells.filter { cand[$0].nonzeroBitCount <= n }
                guard pool.count >= n else { continue }
                for combo in combinations(pool, n) {
                    let mask = union(combo)
                    guard mask.nonzeroBitCount == n else { continue }
                    let set = CellSet(combo)
                    func elim(_ u: Int) -> [CandidateRef] { refs((empty & CellSet.units[u] - set).cells, mask: mask) }
                    let inBox = elim(b), inLine = elim(line)
                    guard !inBox.isEmpty && !inLine.isEmpty else { continue }
                    let all = (inBox + inLine).uniqued()
                    return CoachStep(n == 2 ? .lockedPair : .lockedTriple, eliminations: all,
                                     look: [Say("Les cases %1$@ ne contiennent à elles toutes que les chiffres %2$@. Elles sont à la fois dans %3$@ et dans %4$@.", .cells(combo), .digits(Sudoku.digits(mask)), .unit(b), .unit(line))] + shareNote(combo, mask),
                                     why: [Say("Il y a autant de chiffres que de cases, et deux de ces cases ne peuvent pas avoir le même chiffre : elles prennent tous ces chiffres. Ils ne peuvent plus aller ailleurs, ni dans %1$@, ni dans %2$@.", .unit(b), .unit(line))],
                                     paint: Paint(units: [b], cells: combo, on: refs(combo, mask: mask), otherUnits: [line]))
                }
            }
        }
        return nil
    }

    /// Un triplet ou un quadruplet nu dont une case n'a pas tous les chiffres : c'est ce qui le fait manquer.
    private func shareNote(_ cells: [Int], _ mask: UInt16) -> [Say] {
        cells.contains { cand[$0] != mask } ? [Say("Une case n'a pas besoin d'avoir tous ces chiffres : c'est leur total qui compte.")] : []
    }

    func nakedSubset(_ n: Int, _ tactic: Tactic) -> CoachStep? {
        for u in 0..<27 {
            let free = (empty & CellSet.units[u]).cells
            guard free.count > n else { continue }
            for combo in combinations(free.filter { cand[$0].nonzeroBitCount <= n }, n) {
                let mask = union(combo)
                guard mask.nonzeroBitCount == n else { continue }
                let elim = refs(free.filter { !combo.contains($0) }, mask: mask)
                guard !elim.isEmpty else { continue }
                return CoachStep(tactic, eliminations: elim,
                                 look: [Say("Dans %1$@, les %2$@ cases %3$@ ne contiennent à elles toutes que les chiffres %4$@.", .unit(u), .number(n), .cells(combo), .digits(Sudoku.digits(mask)))] + shareNote(combo, mask),
                                 why: [Say("Il y a autant de chiffres que de cases, et deux de ces cases ne peuvent pas avoir le même chiffre : elles prennent tous ces chiffres, dans un ordre encore inconnu. Aucune autre case dans %1$@ ne peut donc les recevoir.", .unit(u))],
                                 paint: Paint(units: [u], cells: combo, on: refs(combo, mask: mask)))
            }
        }
        return nil
    }

    func hiddenSubset(_ n: Int, _ tactic: Tactic) -> CoachStep? {
        for u in 0..<27 {
            let digits = (UInt8(1)...9).filter { (1...n).contains(inUnit(u, $0).count) }
            guard digits.count >= n else { continue }
            for combo in combinations(digits, n) {
                let cells = combo.reduce(CellSet()) { $0 | inUnit(u, $1) }
                guard cells.count == n else { continue }
                let keep = combo.reduce(UInt16(0)) { $0 | Sudoku.bit($1) }
                let elim = refs(cells.cells, mask: ~keep)
                guard !elim.isEmpty else { continue }
                let partial = combo.contains { inUnit(u, $0).count < n }
                return CoachStep(tactic, eliminations: elim,
                                 look: [Say("Dans %1$@, les chiffres %2$@ n'ont de place que dans les %3$@ cases %4$@.", .unit(u), .digits(combo), .number(n), .cells(cells.cells))]
                                     + (partial ? [Say("Un chiffre n'a pas besoin d'être possible dans toutes ces cases : c'est leur total qui compte.")] : []),
                                 why: [Say("Chacun de ces chiffres doit aller dans une de ces cases, et une case n'en reçoit qu'un. Il y a autant de cases que de chiffres : elles sont toutes prises, et tout autre candidat y est impossible.")],
                                 paint: Paint(units: [u], cells: cells.cells, on: refs(cells.cells, mask: keep)))
            }
        }
        return nil
    }

    // MARK: - Poissons

    private static let fishNames: [Tactic] = [.xWing, .swordfish, .jellyfish]

    func fish(_ n: Int) -> CoachStep? {
        for d in UInt8(1)...9 {
            for (base, cover) in [(0..<9, 9..<18), (9..<18, 0..<9)] {
                let lines = base.filter { (2...n).contains(inUnit($0, d).count) }
                guard lines.count >= n else { continue }
                for combo in combinations(lines, n) {
                    let cells = combo.reduce(CellSet()) { $0 | inUnit($1, d) }
                    let covers = cover.filter { !(cells & CellSet.units[$0]).isEmpty }
                    guard covers.count == n else { continue }
                    let elim = covers.reduce(CellSet()) { $0 | inUnit($1, d) } - cells
                    guard !elim.isEmpty else { continue }
                    return CoachStep(Self.fishNames[n - 2], eliminations: refs(elim, d),
                                     look: [Say("Ne regarde que le %1$@. Zones de départ : %2$@. Toutes ses places y tombent dans les mêmes zones d'arrivée : %3$@.", .digit(d), .units(combo), .units(covers))]
                                         + (cells.count < n * n ? [Say("Une zone de départ peut avoir moins de places : ce qui compte, c'est d'avoir %1$@ zones d'arrivée en tout.", .number(n))] : []),
                                     why: [Say("Il faut un %2$@ dans chacune des zones de départ (%3$@) : cela en fait %1$@. Ils vont tous dans %4$@, soit %1$@ zones qui n'en acceptent qu'un chacune. Chacune a donc le sien sur le motif, et ses autres cases perdent le %2$@.", .number(n), .digit(d), .units(combo), .units(covers))],
                                     paint: Paint(units: combo, cells: cells.cells, on: refs(cells, d), otherUnits: covers))
                }
            }
        }
        return nil
    }

    func finnedFish(_ n: Int, sashimi: Bool) -> CoachStep? {
        let tactic: Tactic = switch (n, sashimi) {
        case (2, false): .finnedXWing
        case (2, true): .sashimiXWing
        case (3, false): .finnedSwordfish
        case (3, true): .sashimiSwordfish
        case (_, false): .finnedJellyfish
        case (_, true): .sashimiJellyfish
        }
        for d in UInt8(1)...9 {
            for (base, cover) in [(0..<9, 9..<18), (9..<18, 0..<9)] {
                let lines = base.filter { (1...(n + 2)).contains(inUnit($0, d).count) }
                let columns = cover.filter { !inUnit($0, d).isEmpty }
                guard lines.count >= n, columns.count > n else { continue }
                let coverCombos = combinations(columns, n).map { combo in
                    (combo, combo.reduce(CellSet()) { $0 | CellSet.units[$1] })
                }
                for combo in combinations(lines, n) {
                    let cells = combo.reduce(CellSet()) { $0 | inUnit($1, d) }
                    for (covers, covered) in coverCombos {
                        let fins = cells - covered
                        guard !fins.isEmpty, fins.commonUnits.contains(where: { $0 >= 18 }) else { continue }
                        // Chaque ligne de base garde au moins une place dans la grille du poisson ; une seule : sashimi.
                        let body = combo.map { (inUnit($0, d) & covered).count }
                        guard !body.contains(0), body.contains(1) == sashimi else { continue }
                        let elim = (places[Int(d)] & covered - cells) & fins.seenByAll
                        guard !elim.isEmpty else { continue }
                        let shape = cells - fins
                        var look = [Beat(.look, finnedLook(d, combo, covers), finSay(fins), paint: fishPaint(d, combo, covers, shape, fins))]
                        if sashimi {
                            // Le croisement sans candidat, qui fait croire que le motif est incomplet.
                            let absent = combo.filter { (inUnit($0, d) & covered).count == 1 }
                                .reduce(CellSet()) { $0 | (CellSet.units[$1] & covered) } - places[Int(d)]
                            var paint = fishPaint(d, combo, covers, shape, fins)
                            paint.cells = absent.cells
                            look.append(Beat(.look, Say("Une des zones de départ n'a plus qu'une place dans les zones d'arrivée : on dit alors « sashimi ». Le motif paraît incomplet, mais le raisonnement reste le même."),
                                             absent.count == 1 ? Say("Le coin absent, qui n'a pas le %1$@ : %2$@.", .digit(d), .cells(absent.cells))
                                                               : Say("Les coins absents, qui n'ont pas le %1$@ : %2$@.", .digit(d), .cells(absent.cells)), paint: paint))
                        }
                        return finnedStep(tactic, d, look, combo, covers, shape, fins, elim)
                    }
                }
            }
        }
        return nil
    }

    // Phrases et images communes à tous les poissons à nageoire.

    func finnedLook(_ d: UInt8, _ base: [Int], _ covers: [Int]) -> Say {
        Say("Ne regarde que le %1$@. Zones de départ : %2$@. Presque toutes ses places y tombent dans ces zones d'arrivée : %3$@.", .digit(d), .units(base), .units(covers))
    }

    func finSay(_ fins: CellSet) -> Say { Say("Le reste dépasse, c'est la nageoire (en bleu) : %1$@.", .cells(fins.cells)) }

    func fishPaint(_ d: UInt8, _ base: [Int], _ covers: [Int], _ shape: CellSet, _ fins: CellSet) -> Paint {
        Paint(units: base, cells: shape.cells, otherCells: fins.cells, on: refs(shape, d), off: refs(fins, d), otherUnits: covers)
    }

    /// Deux cas, deux images : la nageoire est vide (grisée), puis elle a le chiffre. Ce qui tombe dans les deux tombe toujours.
    func finnedStep(_ tactic: Tactic, _ d: UInt8, _ look: [Beat], _ base: [Int], _ covers: [Int], _ shape: CellSet, _ fins: CellSet, _ elim: CellSet) -> CoachStep {
        let covered = covers.reduce(CellSet()) { $0 | inUnit($1, d) }
        let first = Paint(units: base, cells: shape.cells, on: refs(shape, d), otherUnits: covers,
                          excluded: refs(covered - shape - fins, d), faded: refs(fins, d))
        let seen = places[Int(d)] & fins.seenByAll
        let second = Paint(otherCells: fins.cells, off: refs(fins, d), excluded: refs(seen, d), faded: refs(shape - seen, d))
        return CoachStep(tactic, eliminations: refs(elim, d), beats: look + [
            Beat(.why, Say("Premier cas : aucune case de la nageoire n'a le %1$@. Toutes les places restantes sont dans %2$@ : le motif est complet et leurs autres cases perdent le %1$@.", .digit(d), .units(covers)), paint: first),
            Beat(.why, Say("Second cas : une case de la nageoire a le %1$@. Une case qui voit toute la nageoire perd alors le %1$@.", .digit(d)), paint: second),
        ], overview: fishPaint(d, base, covers, shape, fins),
            conclusion: [Say("Une case touchée dans les deux cas ne peut donc jamais avoir le %1$@.", .digit(d))])
    }

    /// Poisson Franken ou mutant : les zones de départ ne partagent aucune place du chiffre.
    func mixedFishStep(_ tactic: Tactic, _ d: UInt8, _ base: [Int], _ covers: [Int], _ shape: CellSet, _ fins: CellSet, _ elim: CellSet) -> CoachStep {
        let paint = fishPaint(d, base, covers, shape, fins)
        var look = [Say("Ne regarde que le %1$@. Prends %2$@ zones de départ, qui ne partagent aucune de ses places : %3$@. Pour couvrir ces places, prends %2$@ zones d'arrivée : %4$@.", .digit(d), .number(base.count), .units(base), .units(covers))]
        if !fins.isEmpty { look.append(finSay(fins)) }
        let rule = Say("Chaque zone de départ demande un %2$@, et aucun ne sert deux fois : il en faut %1$@. Chaque zone d'arrivée n'en accepte qu'un. Quand toutes les places sont couvertes, chaque zone d'arrivée a donc le sien, et ses autres cases le perdent.", .number(base.count), .digit(d))
        let start = [Beat(role: .look, lines: look, paint: paint), Beat(.why, rule, paint: paint)]
        return fins.isEmpty ? CoachStep(tactic, eliminations: refs(elim, d), beats: start, overview: paint)
                            : finnedStep(tactic, d, start, base, covers, shape, fins, elim)
    }

    /// Poisson de taille 2 ou 3 dont une unité au moins est un bloc, avec ou sans nageoire.
    func frankenFish() -> CoachStep? {
        for n in 2...3 {
            for d in UInt8(1)...9 {
                for (lines, crossing) in [(0..<9, 9..<18), (9..<18, 0..<9)] {
                    let bases = (Array(lines) + Array(18..<27)).filter { (2...6).contains(inUnit($0, d).count) }
                    let covers = (Array(crossing) + Array(18..<27)).filter { !inUnit($0, d).isEmpty }
                    let coverCombos = combinations(covers, n).map { combo in
                        (combo, combo.reduce(CellSet()) { $0 | CellSet.units[$1] })
                    }
                    for combo in combinations(bases, n) {
                        let sets = combo.map { inUnit($0, d) }
                        let cells = sets.reduce(CellSet(), |)
                        // Unités de base sans case commune : n chiffres distincts à placer.
                        guard sets.reduce(0, { $0 + $1.count }) == cells.count else { continue }
                        for (cover, covered) in coverCombos {
                            guard combo.contains(where: { $0 >= 18 }) || cover.contains(where: { $0 >= 18 }),
                                  !combo.contains(where: cover.contains) else { continue }
                            let fins = cells - covered
                            guard fins.count <= 3 else { continue }
                            var elim = places[Int(d)] & covered - cells
                            if !fins.isEmpty { elim = elim & fins.seenByAll }
                            guard !elim.isEmpty else { continue }
                            return mixedFishStep(.frankenSwordfish, d, combo, cover, cells - fins, fins, elim)
                        }
                    }
                }
            }
        }
        return nil
    }

    // MARK: - Ailes

    func xyWing() -> CoachStep? {
        for p in bivalue {
            let xy = Sudoku.digits(cand[p])
            let wings = bivalue.filter { Sudoku.sees($0, p) }
            for a in wings where cand[a] & cand[p] == Sudoku.bit(xy[0]) {
                let zMask = cand[a] & ~cand[p]
                let z = Sudoku.digits(zMask)[0]
                for b in wings where cand[b] == Sudoku.bit(xy[1]) | zMask {
                    let elim = places[Int(z)] & CellSet.peers[a] & CellSet.peers[b]
                    guard !elim.isEmpty else { continue }
                    func ref(_ c: Int, _ d: UInt8) -> CandidateRef { CandidateRef(cell: c, digit: d) }
                    let paint = Paint(cells: [p], otherCells: [a, b], on: [ref(a, z), ref(b, z)],
                                      off: xy.map { ref(p, $0) } + [ref(a, xy[0]), ref(b, xy[1])])
                    return CoachStep(.xyWing, eliminations: refs(elim, z), beats: [
                        Beat(.look, Say("Trois cases à deux candidats. Celle du milieu, le pivot, est %1$@ (%2$@). Elle voit les deux autres, les ailes : %3$@ (%4$@) et %5$@ (%6$@).", .cell(p), .digits(xy), .cell(a), .digits(Sudoku.digits(cand[a])), .cell(b), .digits(Sudoku.digits(cand[b]))), paint: paint),
                        wingCase(p, xy[0], a, z), wingCase(p, xy[1], b, z),
                    ], overview: paint, conclusion: [Say("Dans les deux cas, au moins une aile contient le %1$@. Une case qui voit les deux ailes ne peut donc pas l'avoir.", .digit(z))])
                }
            }
        }
        return nil
    }

    /// Un cas d'une aile : le pivot prend x, l'aile perd x et prend z.
    private func wingCase(_ pivot: Int, _ x: UInt8, _ wing: Int, _ z: UInt8) -> Beat {
        Beat(.why, Say("Si %1$@ contient le %2$@, alors %3$@ ne peut plus l'avoir et prend le %4$@.", .cell(pivot), .digit(x), .cell(wing), .digit(z)),
             paint: Paint(cells: [pivot], otherCells: [wing], on: [CandidateRef(cell: pivot, digit: x), CandidateRef(cell: wing, digit: z)],
                          excluded: [CandidateRef(cell: wing, digit: x)], faded: refs([pivot], mask: ~Sudoku.bit(x))))
    }

    func xyzWing() -> CoachStep? {
        for p in empty.cells where cand[p].nonzeroBitCount == 3 {
            let wings = bivalue.filter { Sudoku.sees($0, p) && cand[$0] & ~cand[p] == 0 }
            for pair in combinations(wings, 2) where cand[pair[0]] != cand[pair[1]] {
                let zMask = cand[pair[0]] & cand[pair[1]]
                let z = Sudoku.digits(zMask)[0]
                let elim = places[Int(z)] & CellSet([p] + pair).seenByAll
                guard !elim.isEmpty else { continue }
                let x = Sudoku.digits(cand[pair[0]] & ~zMask)[0], y = Sudoku.digits(cand[pair[1]] & ~zMask)[0]
                let paint = Paint(cells: [p], otherCells: pair, on: ([p] + pair).map { CandidateRef(cell: $0, digit: z) },
                                  off: [CandidateRef(cell: p, digit: x), CandidateRef(cell: p, digit: y), CandidateRef(cell: pair[0], digit: x), CandidateRef(cell: pair[1], digit: y)])
                return CoachStep(.xyzWing, eliminations: refs(elim, z), beats: [
                    Beat(.look, Say("La case du milieu, le pivot, est %1$@ (%2$@). Elle voit deux cases plus petites, les ailes : %3$@ (%4$@) et %5$@ (%6$@). Les trois peuvent contenir le %7$@.", .cell(p), .digits(Sudoku.digits(cand[p])), .cell(pair[0]), .digits(Sudoku.digits(cand[pair[0]])), .cell(pair[1]), .digits(Sudoku.digits(cand[pair[1]])), .digit(z)), paint: paint),
                    wingCase(p, x, pair[0], z), wingCase(p, y, pair[1], z),
                    Beat(.why, Say("Sinon, %1$@ contient elle-même le %2$@.", .cell(p), .digit(z)),
                         paint: Paint(cells: [p], on: [CandidateRef(cell: p, digit: z)], faded: refs([p], mask: ~zMask))),
                ], overview: paint, conclusion: [Say("Au moins une des trois cases a donc le %1$@ : une case qui voit les trois ne peut pas l'avoir.", .digit(z))])
            }
        }
        return nil
    }

    func wWing() -> CoachStep? {
        for pair in combinations(bivalue, 2) where cand[pair[0]] == cand[pair[1]] {
            let (a, b) = (pair[0], pair[1])
            let ds = Sudoku.digits(cand[a])
            for (x, z) in [(ds[0], ds[1]), (ds[1], ds[0])] {
                let elim = places[Int(z)] & CellSet.peers[a] & CellSet.peers[b]
                guard !elim.isEmpty else { continue }
                for u in 0..<27 {
                    let spots = inUnit(u, x).cells
                    guard spots.count == 2, !spots.contains(a), !spots.contains(b) else { continue }
                    for (p, q) in [(spots[0], spots[1]), (spots[1], spots[0])] where Sudoku.sees(a, p) && Sudoku.sees(b, q) {
                        let paint = Paint(units: [u], cells: [a, b], otherCells: [p, q],
                                          on: [CandidateRef(cell: a, digit: z), CandidateRef(cell: b, digit: z)],
                                          off: [a, p, q, b].map { CandidateRef(cell: $0, digit: x) })
                        func bridge(_ end: Int, _ other: Int, _ cell: Int) -> Beat {
                            Beat(.why, Say("Si le %1$@ est en %2$@, alors %3$@ le perd et prend le %4$@.", .digit(x), .cell(end), .cell(cell), .digit(z)),
                                 paint: Paint(units: [u], cells: [cell], otherCells: [end], on: [CandidateRef(cell: end, digit: x), CandidateRef(cell: cell, digit: z)],
                                              excluded: [CandidateRef(cell: cell, digit: x)], faded: [CandidateRef(cell: other, digit: x)]))
                        }
                        return CoachStep(.wWing, eliminations: refs(elim, z), beats: [
                            Beat(.look, Say("Les cases %1$@ et %2$@ ont les deux mêmes candidats : %3$@.", .cell(a), .cell(b), .digits(ds)),
                                 paint: Paint(cells: [a, b], on: [CandidateRef(cell: a, digit: z), CandidateRef(cell: b, digit: z)], off: [CandidateRef(cell: a, digit: x), CandidateRef(cell: b, digit: x)])),
                            Beat(.look, Say("Un pont les relie : dans %1$@, le %2$@ n'a que deux places. %3$@ voit %4$@, et %5$@ voit %6$@.", .unit(u), .digit(x), .cell(p), .cell(a), .cell(q), .cell(b)),
                                 paint: Paint(units: [u], cells: [a, b], otherCells: [p, q], off: [a, p, q, b].map { CandidateRef(cell: $0, digit: x) })),
                            bridge(p, q, a), bridge(q, p, b),
                        ], overview: paint, conclusion: [Say("Au moins une des deux cases contient donc le %1$@ : une case qui voit les deux ne peut pas l'avoir.", .digit(z))])
                    }
                }
            }
        }
        return nil
    }

    // MARK: - Coloriage

    /// Coloriage simple (un chiffre, `multiDigit` = false) ou Méduse 3D (tous les chiffres).
    /// Les candidats reliés par des liens forts prennent deux couleurs alternées : l'une est entièrement vraie, l'autre entièrement fausse.
    func coloring(multiDigit: Bool) -> CoachStep? {
        func key(_ c: Int, _ d: UInt8) -> Int { c * 9 + Int(d) - 1 }
        func ref(_ k: Int) -> CandidateRef { CandidateRef(cell: k / 9, digit: UInt8(k % 9 + 1)) }
        func mate(_ k: Int) -> [(key: Int, reason: LinkReason)] {
            let c = k / 9, d = UInt8(k % 9 + 1)
            var out: [(key: Int, reason: LinkReason)] = []
            for u in Sudoku.unitsOfCell[c] {
                let spots = inUnit(u, d)
                if spots.count == 2 { out.append((key((spots - CellSet([c])).first, d), .unit(u))) }
            }
            if multiDigit, cand[c].nonzeroBitCount == 2 { out.append((key(c, Sudoku.digits(cand[c] & ~Sudoku.bit(d))[0]), .cell(c))) }
            return out
        }
        let tactic: Tactic = multiDigit ? .medusa : .simpleColoring
        var done = Set<Int>()
        let all = (UInt8(1)...9).flatMap { d in places[Int(d)].cells.map { key($0, d) } }
        for start in all where !done.contains(start) {
            var color: [Int: Int] = [start: 0]
            var queue = [start]
            var links: [InferenceLink] = []
            var level = [start: 0]
            var head = 0
            while head < queue.count {
                let k = queue[head]; head += 1
                for (m, reason) in mate(k) where color[m] == nil {
                    color[m] = 1 - color[k]!; level[m] = level[k]! + 1; queue.append(m)
                    links.append(InferenceLink(from: InferenceNode(ref(k).digit, cell: k / 9), to: InferenceNode(ref(m).digit, cell: m / 9), isStrong: true, reason: reason))
                }
            }
            done.formUnion(queue)
            guard queue.count >= 4 else { continue }
            let sides = [0, 1].map { side in queue.filter { color[$0] == side }.sorted() }
            /// Le coloriage tel qu'on le dessine : seulement les `depth` premiers pas.
            func drawn(_ depth: Int) -> Paint {
                let shown = queue.filter { level[$0]! <= depth }
                return Paint(cells: CellSet(shown.map { $0 / 9 }).cells, on: sides[0].filter(shown.contains).map(ref), off: sides[1].filter(shown.contains).map(ref),
                             links: Array(links.prefix(shown.count - 1)))
            }
            let depth = level[queue.last!]!
            let paint = drawn(depth)
            var look = [Beat(.look, multiDigit
                ? Say("Colorie des candidats en vert et en bleu, en alternant. Quand un chiffre n'a que deux places dans une ligne, une colonne ou un bloc, elles ont des couleurs différentes. Quand une case n'a que deux candidats, eux aussi.")
                : Say("Ne regarde que le %1$@. Quand il n'a que deux places dans une ligne, une colonne ou un bloc, une seule est bonne. Colorie l'une en vert et l'autre en bleu, puis continue depuis chaque case coloriée.", .digit(ref(start).digit)), paint: drawn(1))]
            if depth > 2 { look.append(Beat(.look, Say("Continue depuis chaque candidat colorié : celui qui lui répond prend l'autre couleur."), paint: drawn(2))) }
            if depth > 1 { look.append(Beat(.look, Say("Voici le coloriage complet."), paint: paint)) }
            let rule = Beat(.why, Say("À chaque pas, exactement un des deux est juste. Une couleur est donc entièrement juste, et l'autre entièrement fausse."), paint: paint)

            // Une couleur se contredit : elle est fausse partout.
            for side in 0...1 {
                let mine = sides[side]
                var clash: Say?, where_: [Int] = []
                for (i, x) in mine.enumerated() where clash == nil {
                    for y in mine[(i + 1)...] {
                        let a = ref(x), b = ref(y)
                        if a.cell == b.cell {
                            where_ = [a.cell]
                            clash = Say("Regarde %1$@ : le %2$@ et le %3$@ y ont la même couleur. Une case ne prend qu'un chiffre, donc la couleur %4$@ est fausse partout.", .cell(a.cell), .digit(a.digit), .digit(b.digit), .color(side))
                        } else if a.digit == b.digit, Sudoku.sees(a.cell, b.cell) {
                            where_ = [a.cell, b.cell]
                            clash = Say("Mais %1$@ et %2$@ se voient et portent la même couleur : le %3$@ ne peut pas être dans les deux. La couleur %4$@ est donc fausse partout.", .cell(a.cell), .cell(b.cell), .digit(a.digit), .color(side))
                        }
                        if clash != nil { break }
                    }
                }
                if clash == nil {
                    let hit = (UInt8(1)...9).map { d in mine.filter { $0 % 9 == Int(d) - 1 }.reduce(CellSet()) { $0 | CellSet.peers[$1 / 9] } }
                    for c in empty.cells where !queue.contains(where: { $0 / 9 == c }) && Sudoku.digits(cand[c]).allSatisfy({ hit[Int($0) - 1].contains(c) }) {
                        where_ = [c]
                        clash = Say("Si la couleur %2$@ était juste, elle exclurait tous les candidats de %1$@. La case resterait vide : cette couleur est donc fausse partout.", .cell(c), .color(side))
                        break
                    }
                }
                if let clash {
                    var shown = paint
                    shown.cells = []
                    shown.otherCells = where_
                    return CoachStep(tactic, eliminations: mine.map(ref), beats: look + [rule, Beat(.why, clash, paint: shown)], overview: paint)
                }
            }

            // Un candidat gêné par les deux couleurs est faux dans tous les cas.
            var elim: [CandidateRef] = []
            // Ceux qui voient leur chiffre dans les deux couleurs, et ceux dont la case porte déjà une couleur.
            var bySight: [CandidateRef] = [], byCell: [CandidateRef] = []
            for d in UInt8(1)...9 {
                for c in places[Int(d)].cells where color[key(c, d)] == nil {
                    let hits = (0...1).map { side in
                        sides[side].contains { k in
                            let r = ref(k)
                            if r.cell == c { return true }
                            return r.digit == d && Sudoku.sees(r.cell, c)
                        }
                    }
                    if hits[0] && hits[1] {
                        elim.append(CandidateRef(cell: c, digit: d))
                        if sides.allSatisfy({ $0.contains { ref($0).digit == d && Sudoku.sees($0 / 9, c) } }) { bySight.append(elim.last!) } else { byCell.append(elim.last!) }
                    }
                }
            }
            if !elim.isEmpty {
                var why = [rule]
                func shown(_ out: [CandidateRef]) -> Paint { var p = paint; p.otherCells = out.map(\.cell).uniqued(); p.excluded = out; return p }
                if !bySight.isEmpty {
                    why.append(Beat(.why, Say("Un candidat qui voit le même chiffre en vert et en bleu est donc impossible : la bonne couleur, quelle qu'elle soit, l'exclut."), paint: shown(bySight)))
                }
                if !byCell.isEmpty {
                    why.append(Beat(.why, Say("Certaines cases ont un candidat colorié et un autre qui ne l'est pas. Si la couleur de la case est juste, la case est prise. Si c'est l'autre couleur, elle exclut le candidat sans couleur depuis une autre case ou dans celle-ci. Il est faux dans les deux cas."),
                                    Say("C'est le cas ici : %1$@.", .cells(byCell.map(\.cell).uniqued())), paint: shown(byCell)))
                }
                return CoachStep(tactic, eliminations: elim, beats: look + why, overview: paint)
            }
        }
        return nil
    }

    /// Paires à distance : des cases aux deux mêmes candidats, reliées de proche en proche.
    func remotePair() -> CoachStep? {
        for start in bivalue {
            let same = bivalue.filter { cand[$0] == cand[start] }
            guard same.count >= 4 else { continue }
            var parent: [Int: Int] = [start: -1]
            var depth: [Int: Int] = [start: 0]
            var queue = [start]
            var head = 0
            while head < queue.count {
                let c = queue[head]; head += 1
                if depth[c]! >= 3, depth[c]! % 2 == 1 {
                    let elim = refs((empty & CellSet.peers[start] & CellSet.peers[c] - CellSet(same)).cells, mask: cand[start])
                    if !elim.isEmpty {
                        var path: [Int] = []
                        var t = c
                        while t >= 0 { path.append(t); t = parent[t]! }
                        path.reverse()
                        let ds = Sudoku.digits(cand[start])
                        let paint = Paint(cells: path, on: path.enumerated().map { CandidateRef(cell: $1, digit: ds[$0 % 2]) },
                                          off: path.enumerated().map { CandidateRef(cell: $1, digit: ds[1 - $0 % 2]) }, path: path)
                        return CoachStep(.remotePair, eliminations: elim, beats: [
                            Beat(.look, Say("Les cases %1$@ ont toutes les deux mêmes candidats, %2$@, et chacune voit la suivante.", .cells(path), .digits(ds)), paint: Paint(cells: path, path: path)),
                            Beat(.why, Say("Deux cases qui se suivent se voient : elles n'ont pas le même chiffre. Les deux chiffres alternent donc d'un bout à l'autre."), paint: paint),
                            Beat(.why, Say("La suite a un nombre pair de cases : ses deux bouts, %1$@ et %2$@, ont donc des chiffres différents, le %3$@ et le %4$@. Une case qui voit les deux bouts ne peut avoir ni l'un ni l'autre.", .cell(start), .cell(c), .digit(ds[0]), .digit(ds[1])),
                                 paint: Paint(cells: [start, c], on: paint.on.filter { $0.cell == start || $0.cell == c }, off: paint.off.filter { $0.cell == start || $0.cell == c }, path: path)),
                        ], overview: paint)
                    }
                }
                for n in same where parent[n] == nil && Sudoku.sees(n, c) { parent[n] = c; depth[n] = depth[c]! + 1; queue.append(n) }
            }
        }
        return nil
    }

    // MARK: - Sue de Coq

    /// À l'intersection d'une ligne et d'un bloc : N cases qui contiennent exactement N chiffres, chacun une seule fois.
    func sueDeCoq() -> CoachStep? {
        for b in 18..<27 {
            for line in 0..<18 {
                let cross = (empty & CellSet.units[b] & CellSet.units[line]).cells
                guard cross.count >= 2 else { continue }
                let lineRest = (empty & CellSet.units[line] - CellSet.units[b]).cells
                let boxRest = (empty & CellSet.units[b] - CellSet.units[line]).cells
                for n in 2...cross.count {
                    for core in combinations(cross, n) {
                        let coreMask = union(core)
                        guard coreMask.nonzeroBitCount >= n + 2 else { continue }
                        for i in 1...4 where i <= lineRest.count {
                            for a in combinations(lineRest, i) {
                                let am = union(a)
                                guard (am & ~coreMask).nonzeroBitCount < i else { continue }
                                for j in 1...4 where j <= boxRest.count {
                                    for q in combinations(boxRest, j) {
                                        let qm = union(q)
                                        let mask = coreMask | am | qm
                                        guard am & qm == 0, mask.nonzeroBitCount == n + i + j else { continue }
                                        let used = CellSet(core + a + q)
                                        let elim = (refs((empty & CellSet.units[line] - used).cells, mask: mask & ~qm)
                                            + refs((empty & CellSet.units[b] - used).cells, mask: mask & ~am)).uniqued()
                                        guard !elim.isEmpty else { continue }
                                        let lineDigits = mask & ~qm, boxDigits = mask & ~am
                                        let paint = Paint(units: [line], cells: core, otherCells: a + q, on: refs(core + a, mask: lineDigits), off: refs(core + q, mask: qm), otherUnits: [b])
                                        var beats = [
                                            Beat(.look, Say("Le cœur du motif est au croisement de deux zones : %3$@. Ajoute, dans %1$@ : %4$@. Ajoute, dans %2$@ : %5$@.", .unit(line), .unit(b), .cells(core), .cells(a), .cells(q)),
                                                 paint: Paint(units: [line], cells: core, otherCells: a + q, otherUnits: [b])),
                                            Beat(.look, Say("Compte : %1$@ cases, et %1$@ chiffres possibles en tout : %2$@.", .number(n + i + j), .digits(Sudoku.digits(mask))), paint: paint),
                                            Beat(.why, Say("Un chiffre ne sert jamais deux fois. Les cases ajoutées des deux côtés n'ont aucun chiffre en commun (%1$@ d'un côté, %2$@ de l'autre), et toutes les autres paires de cases se voient. Avec autant de cases que de chiffres, chacun sert exactement une fois.", .digits(Sudoku.digits(am)), .digits(Sudoku.digits(qm))),
                                                 paint: Paint(units: [line], cells: core, otherCells: a + q, on: refs(a, mask: am), off: refs(q, mask: qm), otherUnits: [b])),
                                        ]
                                        // Dans quelle zone chaque chiffre est pris, et ce que cela y efface.
                                        for (zone, digits, kept, added) in [(line, lineDigits, core + a, q), (b, boxDigits, core + q, a)] {
                                            let out = refs((empty & CellSet.units[zone] - used).cells, mask: digits)
                                            guard !out.isEmpty else { continue }
                                            beats.append(Beat(.why, Say("Ces chiffres ne sont pas possibles en %1$@ : %2$@. Ils sont donc tous pris dans %3$@, dont les autres cases les perdent.", .cells(added), .digits(Sudoku.digits(digits)), .unit(zone)),
                                                              paint: Paint(units: [zone], cells: kept, otherCells: added, on: refs(kept, mask: digits), excluded: out)))
                                        }
                                        return CoachStep(.sueDeCoq, eliminations: elim, beats: beats, overview: paint)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        return nil
    }

    // MARK: - Motifs repris du moteur d'origine

    func skLoopStep() -> CoachStep? {
        let old = LogicalSolver(values: values, candidates: cand)
        guard let s = old.skLoop() else { return nil }
        var beats = [Beat(.look, Say("Les quatre cases %1$@ (en bleu) sont les coins d'un rectangle sur quatre blocs. Dans chaque bloc, prends les voisines du coin sur sa ligne et sur sa colonne : %2$@ cases vides, rangées en huit groupes qui forment un anneau.", .cells(s.pivots), .number(s.focus.count)),
                          paint: Paint(cells: s.focus, otherCells: s.pivots))]
        var on: [CandidateRef] = [], off: [CandidateRef] = []
        for (i, l) in s.loop.enumerated() {
            let mask = l.digits.reduce(UInt16(0)) { $0 | Sudoku.bit($1) }
            let cells = s.focus.filter { Sudoku.unitsOfCell[$0].contains(l.unit) }
            let r = refs(cells, mask: mask)
            if i % 2 == 0 { on += r } else { off += r }
            beats.append(Beat(.look, Say("Dans %1$@, deux groupes qui se suivent partagent : %2$@.", .unit(l.unit), .digits(l.digits)),
                              paint: Paint(units: [l.unit], cells: cells, otherCells: s.pivots, on: r)))
        }
        let paint = Paint(cells: s.focus, otherCells: s.pivots, on: on, off: off)
        beats.append(Beat(.why, Say("Additionne ces listes : %1$@ emplacements pour %1$@ cases. Dans une même zone, un chiffre ne sert qu'une fois : chaque emplacement remplit une case au plus. Ils servent donc tous, sinon une case resterait vide.", .number(s.focus.count)), paint: paint))
        beats.append(Beat(.why, Say("Dans chacune de ces zones, les chiffres partagés sont pris par l'anneau : les autres cases de la zone les perdent."), paint: paint))
        return CoachStep(.skLoop, eliminations: s.eliminations, beats: beats, overview: paint)
    }

    func proofStep(solution: Grid, nested: Bool) -> CoachStep? {
        let old = LogicalSolver(values: values, candidates: cand)
        guard let s = old.forcingStep(solution: solution, nested: nested), let proof = s.proof else { return nil }
        let a = proof.assumption
        let paint = Paint(cells: [a.cell], on: [a])
        // « Aucun motif plus simple » serait faux quand on demande cette technique précise (`step(using:)`) : on ne l'écrit pas.
        var look = [Say("On raisonne par l'absurde. Suppose que %1$@ contient le %2$@, et cherche une impossibilité.", .cell(a.cell), .digit(a.digit))]
        if proof.isNested { look.append(Say("En chemin, on démontrera de la même façon qu'un second candidat est impossible.")) }
        let why: Say, broken: Paint
        switch proof.contradiction {
        case .emptyCell(let c):
            why = Say("Pose les chiffres obligés, l'un après l'autre : la case %1$@ finit sans aucun candidat. C'est impossible, donc la supposition était fausse.", .cell(c))
            broken = Paint(cells: [a.cell], otherCells: [c], on: [a])
        case .noPlace(let u, let d):
            why = Say("Pose les chiffres obligés, l'un après l'autre : le %1$@ finit sans aucune place dans %2$@. C'est impossible, donc la supposition était fausse.", .digit(d), .unit(u))
            broken = Paint(units: [u], cells: [a.cell], on: [a])
        }
        var step = CoachStep(proof.isNested ? .forcingNet : .forcingChain, eliminations: s.eliminations,
                             beats: [Beat(role: .look, lines: look, paint: paint), Beat(.why, why, paint: broken)], overview: paint)
        step.proof = proof
        return step
    }
}

extension Array where Element: Hashable {
    /// Sans doublon, en gardant l'ordre.
    func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}

extension LogicalSolver {
    /// Reprend un état précis (moteur du Coach). Ne sert jamais au classement.
    init(values: [UInt8], candidates: [UInt16]) {
        self.init(Grid(cells: values))
        for c in 0..<81 { restrict(c, to: candidates[c]) }
    }
}

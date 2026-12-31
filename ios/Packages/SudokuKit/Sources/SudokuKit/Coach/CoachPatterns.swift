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
                var blockers: [Int] = []
                var pencil = false
                for other in (empty & CellSet.units[u]).cells where other != c {
                    if let b = Sudoku.peers[other].first(where: { values[$0] == d }) {
                        if !blockers.contains(b) { blockers.append(b) }
                    } else { pencil = true }
                }
                blockers.sort()
                var why: [Say] = []
                if !blockers.isEmpty {
                    why.append(Say("Le %1$@ est déjà posé en %2$@ : il est donc exclu des cases vides que ces chiffres voient dans %3$@.", .digit(d), .cells(blockers), .unit(u)))
                }
                if pencil {
                    why.append(Say("Des étapes précédentes ont retiré le %1$@ d'autres cases dans %2$@.", .digit(d), .unit(u)))
                }
                why.append(Say("Le %1$@ doit bien aller quelque part dans %2$@ : ce ne peut être qu'ici.", .digit(d), .unit(u)))
                return CoachStep(tactic, placements: [Placement(cell: c, digit: d)],
                                 look: [Say("Cherche la place du %1$@ dans %2$@ : il n'y en a qu'une, %3$@.", .digit(d), .unit(u), .cell(c))],
                                 why: why, paint: Paint(units: [u], cells: [c], otherCells: blockers))
            }
        }
        return nil
    }

    func nakedSingle() -> CoachStep? {
        for c in empty.cells where cand[c].nonzeroBitCount == 1 {
            let d = Sudoku.digits(cand[c])[0]
            var seen: UInt16 = 0
            for p in Sudoku.peers[c] where values[p] != 0 { seen |= Sudoku.bit(values[p]) }
            let crossed = Sudoku.digits(Sudoku.allDigits & ~seen & ~cand[c])
            var why = [Say("Sa ligne, sa colonne et son bloc contiennent déjà : %1$@.", .digits(Sudoku.digits(seen)))]
            if !crossed.isEmpty { why.append(Say("Des étapes précédentes ont déjà retiré de cette case : %1$@.", .digits(crossed))) }
            return CoachStep(.nakedSingle, placements: [Placement(cell: c, digit: d)],
                             look: [Say("Regarde la case %1$@ : un seul chiffre y est encore possible, le %2$@.", .cell(c), .digit(d))],
                             why: why, paint: Paint(units: Sudoku.unitsOfCell[c], cells: [c]))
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
                                     look: [Say("Dans %1$@, le %2$@ ne peut aller qu'en %3$@. Ces cases sont aussi toutes dans %4$@.", .unit(u), .digit(d), .cells(spots.cells), .unit(other))],
                                     why: [Say("L'une d'elles contiendra le %1$@ : c'est obligatoire pour remplir %2$@. Ce %1$@ sera donc aussi celui qu'il faut dans %3$@, qui ne peut pas en recevoir un deuxième.", .digit(d), .unit(u), .unit(other))],
                                     paint: Paint(units: [u, other], cells: spots.cells, on: refs(spots, d)))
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
                                     look: [Say("Les cases %1$@ ne contiennent à elles toutes que les chiffres %2$@. Elles sont à la fois dans %3$@ et dans %4$@.", .cells(combo), .digits(Sudoku.digits(mask)), .unit(b), .unit(line))],
                                     why: [Say("Il y a autant de chiffres que de cases : ces chiffres les occupent toutes, dans un ordre encore inconnu. Ils ne peuvent plus aller ailleurs, ni dans %1$@, ni dans %2$@.", .unit(b), .unit(line))],
                                     paint: Paint(units: [b, line], cells: combo, on: refs(combo, mask: mask)))
                }
            }
        }
        return nil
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
                                 look: [Say("Dans %1$@, les %2$@ cases %3$@ ne contiennent à elles toutes que les chiffres %4$@.", .unit(u), .number(n), .cells(combo), .digits(Sudoku.digits(mask)))],
                                 why: [Say("Il y a autant de chiffres que de cases : ces chiffres les occupent toutes, dans un ordre encore inconnu. Aucune autre case dans %1$@ ne peut donc les recevoir.", .unit(u))],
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
                return CoachStep(tactic, eliminations: elim,
                                 look: [Say("Dans %1$@, les chiffres %2$@ n'ont de place que dans les %3$@ cases %4$@.", .unit(u), .digits(combo), .number(n), .cells(cells.cells))],
                                 why: [Say("Chacun de ces chiffres doit aller quelque part, et il y a exactement autant de cases que de chiffres : ces cases leur sont réservées. Tout autre candidat y est impossible.")],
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
                                     look: [Say("Ne regarde que le %1$@. Dans %2$@, toutes ses places tombent dans %3$@.", .digit(d), .units(combo), .units(covers))],
                                     why: [Say("Il faut %1$@ fois le %2$@ dans %3$@ : une fois dans chacune. Deux %2$@ ne peuvent partager ni une ligne ni une colonne, donc %4$@ reçoivent chacune un de ces %2$@ et n'en acceptent pas d'autre.", .number(n), .digit(d), .units(combo), .units(covers))],
                                     paint: Paint(units: combo + covers, cells: cells.cells, on: refs(cells, d)))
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
                        var look = [Say("Ne regarde que le %1$@. Dans %2$@, presque toutes ses places tombent dans %3$@.", .digit(d), .units(combo), .units(covers)),
                                    Say("Seule exception, la nageoire : %1$@.", .cells(fins.cells))]
                        if sashimi { look.append(Say("Une des unités de départ n'y a plus qu'une seule place : c'est la forme dite sashimi. Le raisonnement ne change pas.")) }
                        return CoachStep(tactic, eliminations: refs(elim, d), look: look,
                                         why: [Say("Premier cas : le %1$@ n'est pas dans la nageoire. Le motif est alors complet, et le %1$@ disparaît des autres cases dans %2$@.", .digit(d), .units(covers)),
                                               Say("Second cas : le %1$@ est dans la nageoire. Il disparaît alors de toutes les cases que la nageoire voit.", .digit(d)),
                                               Say("Une case concernée dans les deux cas perd le %1$@ quoi qu'il arrive.", .digit(d))],
                                         paint: Paint(units: combo + covers, cells: shape.cells, otherCells: fins.cells, on: refs(shape, d), off: refs(fins, d)))
                    }
                }
            }
        }
        return nil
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
                            var look = [Say("Ne regarde que le %1$@, dans %2$@ zones sans case commune : %3$@. Ses places tombent dans %2$@ autres zones : %4$@.", .digit(d), .number(n), .units(combo), .units(cover))]
                            var why = [Say("Ces %1$@ zones demandent chacune un %2$@, et chaque zone qui les couvre ne peut en recevoir qu'un. Celles-ci ont donc toutes le leur, et n'en acceptent pas d'autre.", .number(n), .digit(d))]
                            if !fins.isEmpty {
                                look.append(Say("Seule exception, la nageoire : %1$@.", .cells(fins.cells)))
                                why.append(Say("Si le %1$@ est plutôt dans la nageoire, il disparaît des cases qu'elle voit. Une case concernée dans les deux cas perd le %1$@ quoi qu'il arrive.", .digit(d)))
                            }
                            let shape = cells - fins
                            return CoachStep(.frankenSwordfish, eliminations: refs(elim, d), look: look, why: why,
                                             paint: Paint(units: combo + cover, cells: shape.cells, otherCells: fins.cells, on: refs(shape, d), off: refs(fins, d)))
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
                    return CoachStep(.xyWing, eliminations: refs(elim, z),
                                     look: [Say("Trois cases à deux candidats. Le pivot %1$@ (%2$@) voit les deux ailes : %3$@ (%4$@) et %5$@ (%6$@).", .cell(p), .digits(xy), .cell(a), .digits(Sudoku.digits(cand[a])), .cell(b), .digits(Sudoku.digits(cand[b])))],
                                     why: [Say("Si %1$@ contient le %2$@, alors %3$@ ne peut plus l'avoir et prend le %4$@.", .cell(p), .digit(xy[0]), .cell(a), .digit(z)),
                                           Say("Si %1$@ contient le %2$@, alors %3$@ ne peut plus l'avoir et prend le %4$@.", .cell(p), .digit(xy[1]), .cell(b), .digit(z)),
                                           Say("Dans les deux cas, l'une des ailes contient le %1$@ : une case qui voit les deux ailes ne peut pas l'avoir.", .digit(z))],
                                     paint: Paint(cells: [p], otherCells: [a, b], on: [CandidateRef(cell: a, digit: z), CandidateRef(cell: b, digit: z)],
                                                  off: xy.map { CandidateRef(cell: p, digit: $0) } + [CandidateRef(cell: a, digit: xy[0]), CandidateRef(cell: b, digit: xy[1])]))
                }
            }
        }
        return nil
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
                return CoachStep(.xyzWing, eliminations: refs(elim, z),
                                 look: [Say("Le pivot %1$@ (%2$@) voit deux ailes : %3$@ (%4$@) et %5$@ (%6$@). Les trois cases ont le %7$@ en commun.", .cell(p), .digits(Sudoku.digits(cand[p])), .cell(pair[0]), .digits(Sudoku.digits(cand[pair[0]])), .cell(pair[1]), .digits(Sudoku.digits(cand[pair[1]])), .digit(z))],
                                 why: [Say("Si %1$@ contient le %2$@, alors %3$@ ne peut plus l'avoir et prend le %4$@.", .cell(p), .digit(x), .cell(pair[0]), .digit(z)),
                                       Say("Si %1$@ contient le %2$@, alors %3$@ ne peut plus l'avoir et prend le %4$@.", .cell(p), .digit(y), .cell(pair[1]), .digit(z)),
                                       Say("Sinon, %1$@ contient lui-même le %2$@. L'une des trois cases a donc toujours le %2$@ : une case qui voit les trois ne peut pas l'avoir.", .cell(p), .digit(z))],
                                 paint: Paint(cells: [p], otherCells: pair, on: ([p] + pair).map { CandidateRef(cell: $0, digit: z) },
                                              off: [CandidateRef(cell: p, digit: x), CandidateRef(cell: p, digit: y), CandidateRef(cell: pair[0], digit: x), CandidateRef(cell: pair[1], digit: y)]))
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
                        return CoachStep(.wWing, eliminations: refs(elim, z),
                                         look: [Say("Les cases %1$@ et %2$@ ont les deux mêmes candidats : %3$@.", .cell(a), .cell(b), .digits(ds)),
                                                Say("Dans %1$@, le %2$@ n'a que deux places : %3$@, vue par %4$@, et %5$@, vue par %6$@.", .unit(u), .digit(x), .cell(p), .cell(a), .cell(q), .cell(b))],
                                         why: [Say("Le %1$@ est forcément en %2$@ ou en %3$@. Il interdit alors le %1$@ à %4$@ ou à %5$@, et cette case prend le %6$@.", .digit(x), .cell(p), .cell(q), .cell(a), .cell(b), .digit(z)),
                                               Say("L'une des deux cases contient donc toujours le %1$@ : une case qui voit les deux ne peut pas l'avoir.", .digit(z))],
                                         paint: Paint(units: [u], cells: [a, b], otherCells: [p, q],
                                                      on: [CandidateRef(cell: a, digit: z), CandidateRef(cell: b, digit: z)],
                                                      off: [a, p, q, b].map { CandidateRef(cell: $0, digit: x) }))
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
        func mate(_ k: Int) -> [Int] {
            let c = k / 9, d = UInt8(k % 9 + 1)
            var out: [Int] = []
            for u in Sudoku.unitsOfCell[c] {
                let spots = inUnit(u, d)
                if spots.count == 2 { out.append(key((spots - CellSet([c])).first, d)) }
            }
            if multiDigit, cand[c].nonzeroBitCount == 2 { out.append(key(c, Sudoku.digits(cand[c] & ~Sudoku.bit(d))[0])) }
            return out
        }
        let tactic: Tactic = multiDigit ? .medusa : .simpleColoring
        var done = Set<Int>()
        let all = (UInt8(1)...9).flatMap { d in places[Int(d)].cells.map { key($0, d) } }
        for start in all where !done.contains(start) {
            var color: [Int: Int] = [start: 0]
            var queue = [start]
            var head = 0
            while head < queue.count {
                let k = queue[head]; head += 1
                for m in mate(k) where color[m] == nil { color[m] = 1 - color[k]!; queue.append(m) }
            }
            done.formUnion(queue)
            guard queue.count >= 4 else { continue }
            let sides = [0, 1].map { side in queue.filter { color[$0] == side }.sorted() }
            let paint = Paint(cells: CellSet(queue.map { $0 / 9 }).cells, on: sides[0].map(ref), off: sides[1].map(ref))
            let look = multiDigit
                ? Say("Colorie les candidats de proche en proche, en alternant deux couleurs : d'une place à l'autre quand un chiffre n'en a que deux dans une ligne, une colonne ou un bloc, et d'un candidat à l'autre quand une case n'en a que deux.")
                : Say("Ne regarde que le %1$@. Quand il n'a que deux places dans une ligne, une colonne ou un bloc, l'une est bonne et l'autre non : colorie-les de deux couleurs, de proche en proche.", .digit(ref(start).digit))
            let rule = Say("Une des deux couleurs est entièrement juste, et l'autre entièrement fausse.")

            // Une couleur se contredit : elle est fausse partout.
            for side in 0...1 {
                let mine = sides[side]
                var clash: Say?
                for (i, x) in mine.enumerated() where clash == nil {
                    for y in mine[(i + 1)...] {
                        let a = ref(x), b = ref(y)
                        if a.cell == b.cell {
                            clash = Say("Mais la case %1$@ porte deux fois la même couleur, sur le %2$@ et sur le %3$@ : elle ne peut pas contenir les deux. La couleur %4$@ est donc fausse partout.", .cell(a.cell), .digit(a.digit), .digit(b.digit), .color(side))
                        } else if a.digit == b.digit, Sudoku.sees(a.cell, b.cell) {
                            clash = Say("Mais %1$@ et %2$@ se voient et portent la même couleur : le %3$@ ne peut pas être dans les deux. La couleur %4$@ est donc fausse partout.", .cell(a.cell), .cell(b.cell), .digit(a.digit), .color(side))
                        }
                        if clash != nil { break }
                    }
                }
                if clash == nil {
                    let hit = (UInt8(1)...9).map { d in mine.filter { $0 % 9 == Int(d) - 1 }.reduce(CellSet()) { $0 | CellSet.peers[$1 / 9] } }
                    for c in empty.cells where !queue.contains(where: { $0 / 9 == c }) && Sudoku.digits(cand[c]).allSatisfy({ hit[Int($0) - 1].contains(c) }) {
                        clash = Say("Mais si la couleur %2$@ était juste, la case %1$@ perdrait tous ses candidats. Cette couleur est donc fausse partout.", .cell(c), .color(side))
                        break
                    }
                }
                if let clash {
                    return CoachStep(tactic, eliminations: mine.map(ref), look: [look], why: [rule, clash], paint: paint)
                }
            }

            // Un candidat gêné par les deux couleurs est faux dans tous les cas.
            var elim: [CandidateRef] = []
            var cellCase = false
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
                        if queue.contains(where: { $0 / 9 == c }) { cellCase = true }
                    }
                }
            }
            if !elim.isEmpty {
                var why = [rule, Say("Un candidat qui voit le même chiffre dans les deux couleurs est donc impossible : quelle que soit la bonne couleur, il est exclu.")]
                if cellCase { why.append(Say("De même, dans une case déjà coloriée, la couleur occupe la case si elle est juste ; si c'est l'autre qui est juste, elle exclut aussi ce candidat.")) }
                return CoachStep(tactic, eliminations: elim, look: [look], why: why, paint: paint)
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
                        return CoachStep(.remotePair, eliminations: elim,
                                         look: [Say("Les cases %1$@ ont toutes les deux mêmes candidats, %2$@, et chacune voit la suivante.", .cells(path), .digits(ds))],
                                         why: [Say("Deux cases voisines dans cette suite ont forcément des chiffres différents : ils alternent d'un bout à l'autre."),
                                               Say("Les deux bouts, %1$@ et %2$@, sont donc différents : à eux deux, ils prennent le %3$@ et le %4$@. Une case qui les voit tous les deux ne peut avoir ni l'un ni l'autre.", .cell(start), .cell(c), .digit(ds[0]), .digit(ds[1]))],
                                         paint: Paint(cells: path, on: path.enumerated().map { CandidateRef(cell: $1, digit: ds[$0 % 2]) }, off: path.enumerated().map { CandidateRef(cell: $1, digit: ds[1 - $0 % 2]) }))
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
                                        return CoachStep(.sueDeCoq, eliminations: elim,
                                                         look: [Say("Prends les cases %3$@, communes à deux zones : %1$@ et %2$@. Ajoute %4$@ pour la première, et %5$@ pour la seconde.", .unit(line), .unit(b), .cells(core), .cells(a), .cells(q)),
                                                                Say("Ces %1$@ cases ne contiennent à elles toutes que %1$@ chiffres : %2$@.", .number(n + i + j), .digits(Sudoku.digits(mask)))],
                                                         why: [Say("Aucun de ces chiffres ne peut y figurer deux fois : les cases ajoutées de part et d'autre (%1$@ d'un côté, %2$@ de l'autre) n'ont aucun chiffre en commun. Chaque chiffre est donc utilisé exactement une fois.", .digits(Sudoku.digits(am)), .digits(Sudoku.digits(qm))),
                                                               Say("Ceux qui tombent forcément dans %1$@ y sont exclus des autres cases. Même chose dans %2$@.", .unit(line), .unit(b))],
                                                         paint: Paint(units: [line, b], cells: core, otherCells: a + q, on: refs(core + a, mask: mask & ~qm), off: refs(core + q, mask: qm)))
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
        var look = [Say("Les quatre cases %1$@ forment un rectangle sur quatre blocs. Autour d'elles, %2$@ cases vides voisines forment une boucle fermée.", .cells(s.pivots), .number(s.focus.count))]
        for l in s.loop { look.append(Say("Dans %1$@, la boucle partage les chiffres %2$@.", .unit(l.unit), .digits(l.digits))) }
        var on: [CandidateRef] = [], off: [CandidateRef] = []
        for (i, l) in s.loop.enumerated() {
            let mask = l.digits.reduce(UInt16(0)) { $0 | Sudoku.bit($1) }
            let r = refs(s.focus.filter { Sudoku.unitsOfCell[$0].contains(l.unit) }, mask: mask)
            if i % 2 == 0 { on += r } else { off += r }
        }
        return CoachStep(.skLoop, eliminations: s.eliminations, look: look,
                         why: [Say("Compte : la boucle a %1$@ cases et ne dispose que de %1$@ chiffres en tout. Chaque lien doit donc utiliser tous les siens, sinon une case resterait vide.", .number(s.focus.count)),
                               Say("Les chiffres de chaque lien sont ainsi réservés à la boucle, dans leur ligne, leur colonne ou leur bloc.")],
                         paint: Paint(cells: s.focus, otherCells: s.pivots, on: on, off: off))
    }

    func proofStep(solution: Grid, nested: Bool) -> CoachStep? {
        let old = LogicalSolver(values: values, candidates: cand)
        guard let s = old.forcingStep(solution: solution, nested: nested), let proof = s.proof else { return nil }
        let a = proof.assumption
        var step = CoachStep(proof.isNested ? .forcingNet : .forcingChain, eliminations: s.eliminations,
                             look: [Say("Aucun motif ne suffit ici : on raisonne par l'absurde. Suppose que %1$@ contienne le %2$@.", .cell(a.cell), .digit(a.digit))],
                             why: [Say("Déroule les conséquences obligatoires, coup après coup : on arrive à une impossibilité. L'hypothèse était donc fausse.")],
                             paint: Paint(cells: [a.cell]))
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

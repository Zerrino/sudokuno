/// Lot UnChiffre : aile brisée (gardiens d'une boucle impaire) et gabarits à un chiffre.
/// Aucune des deux ne suppose que la grille n'a qu'une solution.
extension CoachBoard {

    // MARK: - Aile brisée

    /// Un chiffre d et une boucle fermée de 5 ou 7 de ses places. Chacune voit la suivante, par une zone choisie, chaque fois une
    /// autre (la preuve n'en a pas besoin, le dessin si). Gardiens :
    /// toutes les autres places de d dans ces zones, y compris une case de la boucle qui se trouve dans la zone d'un autre pas.
    ///
    /// Preuve. Si aucun gardien n'était vrai, chaque zone choisie n'aurait que les deux cases de son pas : exactement une des deux
    /// contiendrait d. Vrai et faux alterneraient donc tout au long d'une boucle impaire, ce qui est impossible. Au moins un
    /// gardien est donc vrai (jamais « exactement un »). D'où :
    /// - un seul gardien : il est vrai ;
    /// - sinon, une place de d qui voit tous les gardiens est fausse, qu'elle soit dans la boucle ou non.
    ///
    /// Neuf cases : aussi vrai, mais jamais utile sur 2 387 états mesurés, et illisible.
    /// On rend la boucle la plus courte, puis celle qui a le moins de gardiens (quatre au plus), puis la première trouvée.
    /// Sources : https://www.sudokuwiki.org/Guardians ; « Broken Wing », idée de Rod Hagglund.
    func brokenWing() -> CoachStep? {
        for length in [5, 7] {
            var best: (digit: UInt8, cells: [Int], units: [Int], guards: CellSet)?
            var limit = 4
            for d in UInt8(1)...9 where places[Int(d)].count >= length {
                let all = places[Int(d)]
                /// Les pas possibles depuis chaque case. Entre deux zones, on garde celle dont les gardiens sont inclus dans l'autre.
                var steps = [[(to: Int, unit: Int, guards: CellSet)]](repeating: [], count: 81)
                for a in all.cells {
                    for b in (all & CellSet.peers[a]).cells {
                        let pair = CellSet([a, b])
                        var kept: [(to: Int, unit: Int, guards: CellSet)] = []
                        for u in pair.commonUnits {
                            let more = inUnit(u, d) - pair
                            if more.count > limit || kept.contains(where: { $0.guards.isSubset(of: more) }) { continue }
                            kept.removeAll { more.isSubset(of: $0.guards) }
                            kept.append((b, u, more))
                        }
                        steps[a] += kept
                    }
                }
                /// `targets` : les places qui voient tous les gardiens.
                func extend(_ cells: [Int], _ units: [Int], _ guards: CellSet, _ targets: CellSet) {
                    for s in steps[cells[cells.count - 1]] {
                        let closing = cells.count == length
                        // Chaque boucle est lue une seule fois : depuis sa plus petite case, vers la plus petite de ses voisines.
                        guard closing ? s.to == cells[0] && cells[1] < cells[length - 1] : s.to > cells[0] && !cells.contains(s.to) else { continue }
                        // L'avant-dernier pas doit arriver sur une case qui voit le départ.
                        if cells.count == length - 1 && !CellSet.peers[cells[0]].contains(s.to) { continue }
                        // Repasser par la même zone donnerait des gardiens dans la boucle, et un dessin illisible.
                        guard !units.contains(s.unit) else { continue }
                        let g = guards | s.guards
                        guard g.count <= limit else { continue }
                        let t = (s.guards - guards).cells.reduce(targets) { $0 & CellSet.peers[$1] }
                        if g.count > 1 && t.isEmpty { continue }
                        if !closing { extend(cells + [s.to], units + [s.unit], g, t) } else if !g.isEmpty {
                            best = (d, cells, units + [s.unit], g)
                            limit = g.count - 1
                        }
                    }
                }
                for start in all.cells where limit > 0 { extend([start], [], CellSet(), all) }
            }
            if let best { return brokenWingStep(best.digit, best.cells, best.units, best.guards) }
        }
        return nil
    }

    private func brokenWingStep(_ d: UInt8, _ cells: [Int], _ units: [Int], _ guards: CellSet) -> CoachStep? {
        let loop = cells + [cells[0]], n = cells.count, inside = guards & CellSet(cells)
        let on = refs(CellSet(cells) - guards, d), off = refs(guards, d)
        let open = units.filter { !(inUnit($0, d) & guards).isEmpty && inUnit($0, d).count > 2 }.uniqued().sorted()
        let closed = units.uniqued().filter { !open.contains($0) }.sorted()
        // Pour les gardiens, chaque case gardienne est vue comme une case dont le seul chiffre « en plus » est d.
        var eliminations: [CandidateRef] = [], why = [Say("Au moins un gardien contient le %1$@. Il n'y en a qu'un, %2$@ : c'est donc lui.", .digit(d), .cell(guards.first))]
        if guards.count > 1 {
            guard let r = guardianResult(guards.cells, ~Sudoku.bit(d), types: 2...2) else { return nil }
            (eliminations, why) = (r.eliminations, r.why)
        }
        var beats = [
            Beat(.look, Say("Ne regarde que le %1$@. Suis la boucle %2$@ : chaque case voit la suivante, et la dernière voit la première. Elle a %3$@ cases, un nombre impair.", .digit(d), .cells(cells), .number(n)),
                 paint: Paint(cells: cells, on: refs(CellSet(cells), d), path: loop)),
        ]
        if !closed.isEmpty {
            beats.append(Beat(.look, Say("Chaque pas de la boucle suit une ligne, une colonne ou un bloc. Zones où le %1$@ n'a que les deux cases du pas : %2$@.", .digit(d), .units(closed)),
                              paint: Paint(units: closed, cells: cells, on: refs(CellSet(cells), d), path: loop)))
        }
        let look = guards.count == 1
            ? Say("La boucle passe aussi par ici : %1$@. Le %2$@ y a une place de plus, en bleu : %3$@. On l'appelle un gardien.", .units(open), .digit(d), .cells(guards.cells))
            : Say("La boucle passe aussi par ici : %1$@. Le %2$@ y a des places de plus, en bleu : %3$@. On les appelle des gardiens.", .units(open), .digit(d), .cells(guards.cells))
        beats.append(Beat(role: .look, lines: [look] + (inside.isEmpty ? [] : [Say("Une case de la boucle peut être gardienne d'un autre pas : c'est le cas de %1$@.", .cells(inside.cells))]),
                          paint: Paint(cells: cells, on: on, off: off, otherUnits: open, path: loop)))
        let turn = cells.enumerated().map { CandidateRef(cell: $1, digit: d) }
        beats.append(Beat(.why, Say("Suppose qu'aucun gardien ne contienne le %1$@. À chaque pas, une des deux cases l'aurait et l'autre non : il faudrait alterner. Avec %2$@ cases, %3$@ et %4$@ seraient pareilles, alors qu'elles se suivent aussi. C'est impossible.", .digit(d), .number(n), .cell(cells[0]), .cell(cells[n - 1])),
                          paint: Paint(units: [units[n - 1]], cells: [cells[0], cells[n - 1]], on: turn.enumerated().filter { $0.offset % 2 == 0 }.map(\.element),
                                       excluded: refs(guards - inside, d), faded: turn.enumerated().filter { $0.offset % 2 == 1 }.map(\.element), path: loop)))
        beats.append(Beat(role: .why, lines: why, paint: Paint(otherCells: guards.cells, off: off, excluded: eliminations, path: loop)))
        return CoachStep(.brokenWing, placements: guards.count == 1 ? [Placement(cell: guards.first, digit: d)] : [], eliminations: eliminations,
                         beats: beats, overview: Paint(cells: cells, otherCells: (guards - inside).cells, on: on, off: off, path: loop))
    }

    // MARK: - Gabarits à un chiffre

    /// Toutes les façons de placer un chiffre dans la grille entière.
    struct DigitPatterns: Equatable {
        /// Nombre de gabarits. 0 : la grille est contradictoire.
        var count = 0
        /// Cases vides prises par au moins un gabarit.
        var possible = CellSet()
        /// Cases vides prises par tous les gabarits.
        var certain = CellSet()
    }

    /// Les gabarits de `d` : neuf cases, une par ligne, par colonne et par bloc, dont toutes celles où d est posé, les autres
    /// parmi ses places encore possibles.
    ///
    /// Preuve. Les neuf d de la solution forment un gabarit. Une place qui n'est dans aucun est donc fausse, une place qui
    /// est dans tous est vraie. C'est tout ce qu'un chiffre seul peut donner : si on oublie les autres chiffres, chaque gabarit
    /// est un remplissage permis. Tout retrait d'une autre technique à un chiffre (poisson, coloriage, X-Chain, aile brisée)
    /// est donc hors de `possible` : cette fonction sert aussi de témoin dans les tests.
    ///
    /// Calcul : ligne après ligne. Ce qui reste à faire ne dépend que des colonnes prises et des blocs pris dans la bande en
    /// cours : chaque situation n'est comptée qu'une fois.
    func digitPatterns(_ d: UInt8) -> DigitPatterns {
        let rows: [[Int]] = (0..<9).map { r in
            (0..<9).first { values[r * 9 + $0] == d }.map { [$0] } ?? (0..<9).filter { places[Int(d)].contains(r * 9 + $0) }
        }
        var known = [Int32](repeating: -1, count: 9 * 4096), used = CellSet()
        func count(_ r: Int, _ columns: Int, _ boxes: Int) -> Int32 {
            if r == 9 { return 1 }
            let key = (r * 512 + columns) * 8 + boxes
            if known[key] >= 0 { return known[key] }
            var total: Int32 = 0
            for c in rows[r] where columns >> c & 1 == 0 && boxes >> (c / 3) & 1 == 0 {
                let below = count(r + 1, columns | 1 << c, r % 3 == 2 ? 0 : boxes | 1 << (c / 3))
                if below > 0 { used.insert(r * 9 + c); total += below }
            }
            known[key] = total
            return total
        }
        var out = DigitPatterns(count: Int(count(0, 0, 0)))
        out.possible = used & empty
        // Un gabarit a une case par ligne : une case est dans tous quand elle est la seule utilisée de sa ligne.
        for r in 0..<9 where (used & CellSet.units[r]).count == 1 { out.certain = out.certain | (out.possible & CellSet.units[r]) }
        return out
    }

    /// Pourquoi une supposition sur un chiffre échoue, écrit pour être suivi à la main : des cases imposées l'une après l'autre,
    /// puis une zone sans aucune place, ou une zone dont chaque place échoue à son tour.
    struct DigitRefutation {
        /// Cases imposées, dans l'ordre : `unit` n'a plus que cette place.
        var forced: [(cell: Int, unit: Int)] = []
        var unit: Int
        /// Vide : `unit` n'a plus de place. Sinon, une suite par place qui lui reste.
        var trials: [(cell: Int, then: DigitRefutation)] = []
        /// Places absentes au départ et dont l'absence sert.
        var relies = CellSet()

        var length: Int { forced.count + 1 + trials.reduce(0) { $0 + 1 + $1.then.length } }
        var isDirect: Bool { trials.isEmpty }
    }

    /// Cherche une impossibilité à partir des places `alive`. `done` : zones qui ont déjà le chiffre. `depth` : essais imbriqués
    /// permis. Ne garde que les cases imposées qui servent.
    private func refute(_ d: UInt8, _ start: CellSet, _ done: Set<Int>, depth: Int) -> DigitRefutation? {
        let full = places[Int(d)]
        var alive = start, done = done, forced: [(cell: Int, unit: Int)] = [], remover = [Int](repeating: -1, count: 81)
        /// Les cases imposées dont dépend l'absence de ces places, et les absences qui datent d'avant.
        func trace(_ gone: CellSet, _ found: DigitRefutation) -> DigitRefutation {
            var out = found, needed = [Bool](repeating: false, count: forced.count), queue = gone.cells
            while let c = queue.popLast() {
                guard start.contains(c) else { out.relies.insert(c); continue }
                let j = remover[c]
                guard !needed[j] else { continue }
                needed[j] = true
                queue += (inUnit(forced[j].unit, d) - CellSet([forced[j].cell])).cells
            }
            out.forced = forced.indices.filter { needed[$0] }.map { forced[$0] }
            return out
        }
        while true {
            let left = (0..<27).filter { !done.contains($0) }
            let dead = left.filter { (alive & CellSet.units[$0]).isEmpty }.map { trace(inUnit($0, d), DigitRefutation(unit: $0)) }
            if let shortest = dead.min(by: { $0.forced.count < $1.forced.count }) { return shortest }
            guard let u = left.first(where: { (alive & CellSet.units[$0]).count == 1 }) else { break }
            let c = (alive & CellSet.units[u]).first
            for x in (alive & CellSet.peers[c]).cells { remover[x] = forced.count }
            forced.append((c, u))
            alive = alive - CellSet.peers[c] - CellSet([c])
            done.formUnion(Sudoku.unitsOfCell[c])
        }
        guard depth > 0 else { return nil }
        var best: DigitRefutation?
        for n in 2...9 where best == nil {
            for u in 0..<27 where !done.contains(u) && (alive & CellSet.units[u]).count == n {
                var found = DigitRefutation(unit: u), gone = inUnit(u, d) - alive
                for c in (alive & CellSet.units[u]).cells {
                    guard let then = refute(d, alive - CellSet.peers[c] - CellSet([c]), done.union(Sudoku.unitsOfCell[c]), depth: depth - 1) else { break }
                    found.trials.append((c, then))
                    gone = gone | (then.relies - CellSet.peers[c] - CellSet([c]))
                }
                guard found.trials.count == n else { continue }
                found = trace(gone & full, found)
                if best == nil || found.length < best!.length { best = found }
            }
        }
        return best
    }

    /// Le raisonnement le plus court trouvé contre « d est en `cell` » ou, avec `absent`, contre « d n'est pas en `cell` ».
    func refutation(_ d: UInt8, _ cell: Int, absent: Bool = false, depth: Int) -> DigitRefutation? {
        let all = places[Int(d)], here = CellSet([cell])
        var done = Set((0..<81).filter { values[$0] == d }.flatMap { Sudoku.unitsOfCell[$0] })
        if !absent { done.formUnion(Sudoku.unitsOfCell[cell]) }
        return refute(d, absent ? all - here : all - CellSet.peers[cell] - here, done, depth: depth)
    }

    /// Voir `digitPatterns`. Une case commune à tous les gabarits est placée ; sinon, les places hors de tout gabarit sont retirées,
    /// en commençant par celle dont l'impossibilité se montre le plus vite. Un raisonnement sans essais passe avant tout. On n'annonce que ce que l'explication montre :
    /// quatre retraits au plus, les suivants viennent au coup d'après.
    /// Sources : HoDoKu, « Templates » ; https://www.sudokuwiki.org/Pattern_Overlay (règle 1).
    func digitTemplates() -> CoachStep? {
        var claims: [(digit: UInt8, cell: Int, absent: Bool)] = [], patterns = [DigitPatterns](repeating: DigitPatterns(), count: 10)
        for d in UInt8(1)...9 where !places[Int(d)].isEmpty {
            let p = digitPatterns(d)
            guard p.count > 0 else { return nil }
            patterns[Int(d)] = p
            claims += p.certain.cells.map { (d, $0, true) } + (places[Int(d)] - p.possible).cells.map { (d, $0, false) }
        }
        guard !claims.isEmpty else { return nil }
        for depth in 0...9 {
            var best: (claim: (digit: UInt8, cell: Int, absent: Bool), proof: DigitRefutation)?
            for c in claims {
                guard let r = refutation(c.digit, c.cell, absent: c.absent, depth: depth), best == nil || (c.absent && !best!.claim.absent) || (c.absent == best!.claim.absent && r.length < best!.proof.length) else { continue }
                best = (c, r)
            }
            guard let best else { continue }
            let (d, cell, absent) = best.claim
            var more: [(cell: Int, proof: DigitRefutation)] = []
            if !absent {
                for c in claims where c.digit == d && !c.absent && c.cell != cell && more.count < 3 {
                    if let r = refutation(d, c.cell, depth: 0) { more.append((c.cell, r)) }
                }
            }
            return templateStep(d, cell, absent, best.proof, more, patterns[Int(d)])
        }
        return nil
    }

    private func templateStep(_ d: UInt8, _ cell: Int, _ absent: Bool, _ proof: DigitRefutation, _ more: [(cell: Int, proof: DigitRefutation)], _ p: DigitPatterns) -> CoachStep {
        let all = places[Int(d)], out = CellSet(absent ? [] : [cell] + more.map(\.cell))
        /// Vert : d y est. Bleu : encore possible. Barré : exclu à cet instant. Effacé : exclu avant.
        func paint(_ on: CellSet, _ alive: CellSet, before: CellSet, units: [Int] = [], cells: [Int] = []) -> Paint {
            Paint(units: units, cells: cells, on: refs(on, d), off: refs(alive, d), excluded: refs(before - alive - on, d), faded: refs(all - before - on, d))
        }
        var beats = [
            Beat(.look, Say("Ne regarde que le %1$@. Il lui faut une case, et une seule, dans chaque ligne, chaque colonne et chaque bloc. Voici toutes ses places encore possibles.", .digit(d)), paint: Paint(off: refs(all, d))),
            Beat(.look, Say("C'est une vue d'ensemble : le Coach a compté toutes les façons de placer d'un coup les %1$@ qui manquent, on les appelle des gabarits. Leur nombre : %2$@. À la main, cette liste est presque toujours trop longue à faire.", .digit(d), .number(p.count)),
                 absent ? Say("Tous passent par %1$@. Voici comment le vérifier sans la liste.", .cell(cell)) : Say("Aucun ne passe par %1$@. Voici comment le vérifier sans la liste.", .cells(out.cells)),
                 paint: Paint(cells: absent ? [cell] : [], off: refs(all - out, d), excluded: refs(out, d))),
        ]
        /// Déroule une suite de cases imposées. `trial` : numéro de l'essai en cours, 0 pour la supposition de départ.
        func unroll(_ r: DigitRefutation, _ on: CellSet, _ alive: CellSet) {
            var on = on, alive = alive
            for f in r.forced {
                let before = alive
                on.insert(f.cell)
                alive = alive - CellSet.peers[f.cell] - CellSet([f.cell])
                beats.append(Beat(.why, Say("Dans %1$@, il ne reste alors qu'une place pour le %2$@ : %3$@.", .unit(f.unit), .digit(d), .cell(f.cell)), paint: paint(on, alive, before: before, units: [f.unit], cells: [f.cell])))
            }
            if r.isDirect {
                beats.append(Beat(.why, Say("Regarde maintenant %1$@ : le %2$@ n'y a plus aucune place. C'est impossible.", .unit(r.unit), .digit(d)),
                                  paint: Paint(units: [r.unit], on: refs(on, d), off: refs(alive, d), excluded: refs(inUnit(r.unit, d), d), faded: refs(all - alive - on - CellSet.units[r.unit], d))))
                return
            }
            beats.append(Beat(.why, Say("Dans %1$@, le %2$@ peut encore aller ici : %3$@. Essaie ces places l'une après l'autre : aucune ne marche.", .unit(r.unit), .digit(d), .cells(r.trials.map(\.cell))),
                              paint: paint(on, alive, before: alive, units: [r.unit], cells: r.trials.map(\.cell))))
            for t in r.trials {
                var next = on
                next.insert(t.cell)
                let left = alive - CellSet.peers[t.cell] - CellSet([t.cell])
                beats.append(Beat(.why, Say("Essai avec le %1$@ en %2$@ : il disparaît de toutes les cases que %2$@ voit.", .digit(d), .cell(t.cell)), paint: paint(next, left, before: alive, cells: [t.cell])))
                unroll(t.then, next, left)
            }
        }
        let here = CellSet([cell]), left = absent ? all - here : all - CellSet.peers[cell] - here
        beats.append(Beat(.why, absent ? Say("Suppose que le %1$@ ne soit pas en %2$@.", .digit(d), .cell(cell))
                                       : Say("Suppose que le %1$@ soit en %2$@. Il disparaît de toutes les cases que %2$@ voit.", .digit(d), .cell(cell)),
                          paint: paint(absent ? CellSet() : here, left, before: all, cells: [cell])))
        unroll(proof, absent ? CellSet() : here, left)
        for m in more {
            let on = m.proof.forced.reduce(CellSet([m.cell])) { $0 | CellSet([$1.cell]) }
            let alive = on.cells.reduce(all) { $0 - CellSet.peers[$1] } - on
            let end = m.proof.forced.isEmpty
                ? Say("Même chose pour %1$@ : avec le %2$@ dans cette case, il n'aurait plus aucune place dans %3$@.", .cell(m.cell), .digit(d), .unit(m.proof.unit))
                : Say("Même chose pour %1$@ : avec le %2$@ dans cette case, ces places s'imposent l'une après l'autre : %3$@. Il n'en a alors plus aucune dans %4$@.", .cell(m.cell), .digit(d), .cells(m.proof.forced.map(\.cell)), .unit(m.proof.unit))
            beats.append(Beat(.why, end, paint: Paint(units: [m.proof.unit], cells: [m.cell], on: refs(on, d), off: refs(alive, d), excluded: refs(inUnit(m.proof.unit, d), d), faded: refs(all - alive - on - CellSet.units[m.proof.unit], d))))
        }
        return CoachStep(.digitTemplates, placements: absent ? [Placement(cell: cell, digit: d)] : [], eliminations: refs(out, d), beats: beats,
                         overview: Paint(off: refs(all - out - (absent ? here : CellSet()), d)),
                         conclusion: [absent ? Say("Le %1$@ est donc forcément en %2$@.", .digit(d), .cell(cell)) : Say("Aucune façon de placer le %1$@ ne passe par là.", .digit(d))])
    }
}

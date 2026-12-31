/// Techniques d'unicité : elles s'appuient sur le fait que la grille n'a qu'une solution.
/// Ne servent que si `CoachSolver.uniqueness` est vrai, donc sur une grille vérifiée.
extension CoachBoard {
    /// Un rectangle : quatre cases sur deux lignes, deux colonnes et exactement deux blocs.
    /// Ordre : haut-gauche, haut-droite, bas-gauche, bas-droite (les diagonales sont 0-3 et 1-2).
    static let rectangles: [[Int]] = {
        var out: [[Int]] = []
        for r1 in 0..<9 { for r2 in (r1 + 1)..<9 {
            for c1 in 0..<9 { for c2 in (c1 + 1)..<9 where (r1 / 3 == r2 / 3) != (c1 / 3 == c2 / 3) {
                out.append([r1 * 9 + c1, r1 * 9 + c2, r2 * 9 + c1, r2 * 9 + c2])
            } }
        } }
        return out
    }()

    /// Les rectangles dont les quatre cases vides ont encore deux chiffres communs a et b.
    func openRectangles() -> [(cells: [Int], a: UInt8, b: UInt8)] {
        var out: [(cells: [Int], a: UInt8, b: UInt8)] = []
        for r in Self.rectangles where r.allSatisfy({ values[$0] == 0 }) {
            let common = r.reduce(Sudoku.allDigits) { $0 & cand[$1] }
            guard common.nonzeroBitCount >= 2 else { continue }
            for pair in combinations(Sudoku.digits(common), 2) { out.append((r, pair[0], pair[1])) }
        }
        return out
    }

    func uniqueRectangle(_ only: Tactic?) -> CoachStep? {
        guard uniqueness else { return nil }
        let open = openRectangles()
        guard !open.isEmpty else { return nil }
        let order: [Tactic] = [.uniqueRectangle1, .uniqueRectangle2, .uniqueRectangle4, .uniqueRectangle5, .uniqueRectangle6, .uniqueRectangle3, .hiddenRectangle]
        for t in order where only == nil || only == t {
            for r in open { if let s = uniqueRectangle(t, r.cells, r.a, r.b) { return s } }
        }
        return nil
    }

    private func uniqueRectangle(_ type: Tactic, _ r: [Int], _ a: UInt8, _ b: UInt8) -> CoachStep? {
        let ab = Sudoku.bit(a) | Sudoku.bit(b)
        let roof = r.filter { cand[$0] != ab }      // cases avec des candidats en plus
        let floor = r.filter { cand[$0] == ab }
        let extra = union(roof) & ~ab
        let look = Say("Les quatre cases %1$@ sont les coins d'un rectangle posé sur deux blocs seulement. Le %2$@ et le %3$@ sont possibles dans chacune.", .cells(r), .digit(a), .digit(b))
        let rule = Say("Si les quatre cases ne recevaient que le %1$@ et le %2$@, on pourrait échanger ces deux chiffres : chaque ligne, colonne et bloc garderait les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible.", .digit(a), .digit(b))
        // Le rectangle reste tracé à chaque temps.
        let outline = [r[0], r[1], r[3], r[2], r[0]]
        func paint(units: [Int] = [], cells: [Int], others: [Int] = [], on: [CandidateRef] = [], off: [CandidateRef] = [], excluded: [CandidateRef] = [], faded: [CandidateRef] = []) -> Paint {
            Paint(units: units, cells: cells, otherCells: others, on: on, off: off, excluded: excluded, faded: faded, path: outline)
        }
        /// `off` : ce que la vue d'ensemble montre en bleu (les candidats en plus, ou le chiffre bloqué).
        func step(_ elim: [CandidateRef], units: [Int] = [], others: [Int] = [], off: [CandidateRef] = [], _ why: Beat...) -> CoachStep {
            let whole = paint(units: units, cells: r, others: others, on: refs(r, mask: ab).filter { !off.contains($0) }, off: off)
            let start = paint(cells: r, on: refs(r, mask: ab))
            return CoachStep(type, eliminations: elim, beats: [Beat(.look, look, paint: start), Beat(.why, rule, paint: paint(cells: r, on: refs(r, mask: ab), faded: refs(roof, mask: extra)))] + why, overview: whole)
        }
        let aligned = roof.count == 2 && (Sudoku.row(roof[0]) == Sudoku.row(roof[1]) || Sudoku.col(roof[0]) == Sudoku.col(roof[1]))

        switch type {
        case .uniqueRectangle1:
            guard roof.count == 1 else { return nil }
            return step(refs(roof, mask: ab), off: refs(roof, mask: extra),
                        Beat(.why, Say("Trois des cases n'ont que ces deux chiffres. La quatrième, %1$@, doit donc prendre un candidat en plus (%2$@). Elle perd les deux chiffres du rectangle.", .cell(roof[0]), .digits(Sudoku.digits(extra))),
                             paint: paint(cells: floor, others: roof, on: refs(floor, mask: ab), off: refs(roof, mask: extra), excluded: refs(roof, mask: ab))))

        case .uniqueRectangle2, .uniqueRectangle5:
            guard roof.count >= 2, extra.nonzeroBitCount == 1, (type == .uniqueRectangle2) == aligned else { return nil }
            let x = Sudoku.digits(extra)[0]
            let elim = places[Int(x)] & CellSet(roof).seenByAll
            guard !elim.isEmpty else { return nil }
            return step(refs(elim, x), off: refs(roof, mask: extra),
                        Beat(.why, Say("Le seul candidat en plus est le %1$@, possible en %2$@. Au moins une de ces cases doit donc l'avoir : une case qui les voit toutes ne peut pas l'avoir.", .digit(x), .cells(roof)),
                             paint: paint(cells: floor, others: roof, off: refs(roof, mask: extra), excluded: refs(elim, x))))

        case .uniqueRectangle3:
            guard aligned, extra.nonzeroBitCount >= 2 else { return nil }
            for u in CellSet(roof).commonUnits {
                let free = (empty & CellSet.units[u] - CellSet(r)).cells
                for k in 1...4 where k <= free.count {
                    for combo in combinations(free, k) {
                        let mask = extra | union(combo)
                        guard mask.nonzeroBitCount == k + 1 else { continue }
                        let elim = refs(free.filter { !combo.contains($0) }, mask: mask)
                        guard !elim.isEmpty else { continue }
                        return step(elim, units: [u], others: combo, off: refs(roof, mask: extra) + refs(combo, mask: mask),
                                    Beat(.why, Say("Au moins une des deux cases %1$@ prend donc un des candidats en plus : %2$@. On les traite ensemble comme une seule case qui n'aurait que ces chiffres.", .cells(roof), .digits(Sudoku.digits(extra))),
                                         paint: paint(cells: floor, others: roof, off: refs(roof, mask: extra), faded: refs(roof, mask: ab))),
                                    Beat(.why, Say("Avec %1$@, cela fait %2$@ cases dans %4$@ pour %2$@ chiffres : %3$@. Ces chiffres sont donc tous pris là, et les autres cases dans %4$@ les perdent.", .cells(combo), .number(k + 1), .digits(Sudoku.digits(mask)), .unit(u)),
                                         paint: paint(units: [u], cells: combo, others: roof, off: refs(roof, mask: extra) + refs(combo, mask: mask), excluded: elim)))
                    }
                }
            }
            return nil

        case .uniqueRectangle4:
            guard aligned else { return nil }
            for u in CellSet(roof).commonUnits {
                for (x, y) in [(a, b), (b, a)] where inUnit(u, x) == CellSet(roof) {
                    return step(refs(roof, mask: Sudoku.bit(y)), units: [u], off: refs(r, mask: Sudoku.bit(y)),
                                Beat(.why, Say("Dans %1$@, le %2$@ n'a que ces deux places : %3$@. Une des deux, et une seule, le contient.", .unit(u), .digit(x), .cells(roof)),
                                     paint: paint(units: [u], cells: roof, on: refs(roof, mask: Sudoku.bit(x)), off: refs(roof, mask: Sudoku.bit(y)))),
                                Beat(.why, Say("Si l'autre prenait le %1$@, les quatre coins n'auraient que les deux chiffres du rectangle : impossible. Aucune des deux ne peut donc avoir le %1$@.", .digit(y)),
                                     paint: paint(cells: roof, others: floor, on: refs(roof, mask: Sudoku.bit(x)) + refs(floor, mask: ab), excluded: refs(roof, mask: Sudoku.bit(y)))))
                }
            }
            return nil

        case .uniqueRectangle6:
            guard roof.count == 2, !aligned else { return nil }
            for x in [a, b] {
                for offset in [0, 9] {
                    let lines = offset == 0 ? [Sudoku.row(r[0]), Sudoku.row(r[3])] : [9 + Sudoku.col(r[0]), 9 + Sudoku.col(r[3])]
                    guard lines.allSatisfy({ inUnit($0, x).isSubset(of: CellSet(r)) }) else { continue }
                    let other = ab & ~Sudoku.bit(x)
                    return step(refs(roof, mask: Sudoku.bit(x)), units: lines, off: refs(r, mask: other),
                                Beat(.why, Say("Dans %1$@, le %2$@ n'a de place que dans le rectangle. Il y est donc deux fois, sans partager de ligne ni de colonne : il occupe deux coins en diagonale.", .units(lines), .digit(x)),
                                     paint: paint(units: lines, cells: r, on: refs(r, mask: Sudoku.bit(x)))),
                                Beat(.why, Say("S'il occupait %1$@, les deux autres coins, qui n'ont que deux candidats, prendraient l'autre chiffre : rectangle interdit. Le %2$@ est donc sur l'autre diagonale, et %1$@ le perdent.", .cells(roof), .digit(x)),
                                     paint: paint(cells: floor, others: roof, on: refs(floor, mask: other), excluded: refs(roof, mask: Sudoku.bit(x)))))
                }
            }
            return nil

        case .hiddenRectangle:
            for f in floor {
                let i = r.firstIndex(of: f)!
                let o = r[3 - i]
                let row = Sudoku.row(o), col = 9 + Sudoku.col(o)
                for (x, y) in [(a, b), (b, a)] where inUnit(row, x).isSubset(of: CellSet(r)) && inUnit(col, x).isSubset(of: CellSet(r)) {
                    let target = CandidateRef(cell: o, digit: y), sides = r.filter { $0 != o && $0 != f }
                    return step([target], units: [row, col], others: [f], off: refs(r, mask: Sudoku.bit(y)),
                                Beat(.why, Say("Regarde %1$@ et %2$@ : dans chacune, le %3$@ n'a de place que dans le rectangle.", .unit(row), .unit(col), .digit(x)),
                                     paint: paint(units: [row, col], cells: [o] + sides, on: refs([o] + sides, mask: Sudoku.bit(x)))),
                                Beat(.why, Say("Si %1$@ prenait le %2$@, les deux coins voisins prendraient le %3$@. %4$@ voit ces deux coins et n'a que deux candidats : elle prendrait le %2$@. Rectangle interdit, donc %1$@ perd le %2$@.", .cell(o), .digit(y), .digit(x), .cell(f)),
                                     paint: paint(cells: [o] + sides, others: [f], on: refs(sides, mask: Sudoku.bit(x)), off: [CandidateRef(cell: f, digit: y)], excluded: [target])))
                }
            }
            return nil

        default: return nil
        }
    }

    /// Rectangle évitable : trois cases déjà résolues (pas des chiffres de départ), la quatrième ne doit pas le fermer.
    func avoidableRectangle() -> CoachStep? {
        guard uniqueness, let givens else { return nil }
        for r in Self.rectangles where r.allSatisfy({ givens[$0] == 0 }) {
            for i in 0..<4 where values[r[i]] == 0 {
                let c = r[i], opposite = r[3 - i]
                let sides = r.filter { $0 != c && $0 != opposite }
                let a = values[opposite], b = values[sides[0]]
                guard a != 0, b != 0, values[sides[1]] == b, cand[c] & Sudoku.bit(a) != 0 else { continue }
                let outline = [r[0], r[1], r[3], r[2], r[0]], paint = Paint(cells: r, path: outline)
                return CoachStep(.avoidableRectangle, eliminations: [CandidateRef(cell: c, digit: a)], beats: [
                    Beat(.look, Say("Les cases %1$@ sont les coins d'un rectangle posé sur deux blocs seulement. Trois sont remplies, avec le %2$@ et le %3$@. Aucun de ces chiffres n'était donné au départ.", .cells(r), .digit(a), .digit(b)), paint: paint),
                    Beat(.why, Say("Si %1$@ prenait le %2$@, on pourrait échanger le %2$@ et le %3$@ dans ces quatre cases sans toucher à un chiffre de départ : la grille aurait deux solutions. Or elle n'en a qu'une.", .cell(c), .digit(a), .digit(b)),
                         paint: Paint(cells: r.filter { $0 != c }, otherCells: [c], excluded: [CandidateRef(cell: c, digit: a)], path: outline)),
                ], overview: paint)
            }
        }
        return nil
    }

    /// BUG+1 : toutes les cases vides ont deux candidats, sauf une qui en a trois.
    func bugPlusOne() -> CoachStep? {
        guard uniqueness, bivalue.count == empty.count - 1,
              let c = empty.cells.first(where: { cand[$0].nonzeroBitCount != 2 }), cand[c].nonzeroBitCount == 3 else { return nil }
        for d in Sudoku.digits(cand[c]) {
            // Sans d dans cette case, chaque chiffre aurait exactement deux places (ou aucune) dans chaque unité.
            let rest = (0..<27).allSatisfy { u in
                (UInt8(1)...9).allSatisfy { e in
                    var spots = inUnit(u, e)
                    if e == d { spots = spots - CellSet([c]) }
                    return spots.isEmpty || spots.count == 2
                }
            }
            guard rest else { continue }
            let here = CandidateRef(cell: c, digit: d), units = Sudoku.unitsOfCell[c]
            let spots = units.reduce(CellSet()) { $0 | inUnit($1, d) }
            return CoachStep(.bugPlusOne, placements: [Placement(cell: c, digit: d)], beats: [
                Beat(.look, Say("Toutes les cases vides ont exactement deux candidats, sauf %1$@ qui en a trois : %2$@.", .cell(c), .digits(Sudoku.digits(cand[c]))),
                     paint: Paint(cells: [c], otherCells: bivalue, on: refs([c], mask: cand[c]))),
                Beat(.look, Say("Le %1$@ a trois places dans sa ligne, trois dans sa colonne et trois dans son bloc. Partout ailleurs, chaque chiffre qui manque en a exactement deux.", .digit(d)),
                     paint: Paint(units: units, cells: [c], otherCells: (spots - CellSet([c])).cells, on: refs(spots, d))),
                Beat(.why, Say("Sans le %1$@ dans cette case, chaque case vide aurait deux candidats et chaque chiffre deux places dans chaque zone où il manque. Une telle grille n'a aucune solution, ou en a au moins deux. La nôtre en a exactement une : la case contient donc le %1$@.", .digit(d)),
                     paint: Paint(units: units, cells: [c], on: refs([c], mask: ~Sudoku.bit(d)), faded: [here])),
            ], overview: Paint(units: units, cells: [c], on: [here]))
        }
        return nil
    }
}

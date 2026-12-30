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
        let look = Say("Les quatre cases %1$@ forment un rectangle sur deux blocs, et le %2$@ et le %3$@ sont possibles dans chacune.", .cells(r), .digit(a), .digit(b))
        let rule = Say("Si elles ne contenaient que le %1$@ et le %2$@, on pourrait échanger ces deux chiffres sans gêner le reste : la grille aurait deux solutions. Or elle n'en a qu'une, donc ce cas est impossible.", .digit(a), .digit(b))
        func step(_ elim: [CandidateRef], _ why: [Say], units: [Int] = [], extraLook: [Say] = [], others: [Int] = [], off: [CandidateRef] = []) -> CoachStep {
            CoachStep(type, eliminations: elim, look: [look] + extraLook, why: [rule] + why,
                      paint: Paint(units: units, cells: r, otherCells: others, on: refs(r, mask: ab), off: off))
        }
        let aligned = roof.count == 2 && (Sudoku.row(roof[0]) == Sudoku.row(roof[1]) || Sudoku.col(roof[0]) == Sudoku.col(roof[1]))

        switch type {
        case .uniqueRectangle1:
            guard roof.count == 1 else { return nil }
            return step(refs(roof, mask: ab), [Say("Trois des cases n'ont que ces deux chiffres. La quatrième, %1$@, doit donc prendre un de ses autres candidats : %2$@.", .cell(roof[0]), .digits(Sudoku.digits(extra)))],
                        off: refs(roof, mask: extra))

        case .uniqueRectangle2, .uniqueRectangle5:
            guard roof.count >= 2, extra.nonzeroBitCount == 1, (type == .uniqueRectangle2) == aligned else { return nil }
            let x = Sudoku.digits(extra)[0]
            let elim = places[Int(x)] & CellSet(roof).seenByAll
            guard !elim.isEmpty else { return nil }
            return step(refs(elim, x), [Say("Le seul candidat en plus est le %1$@, en %2$@. L'une de ces cases doit donc le contenir : une case qui les voit toutes ne peut pas l'avoir.", .digit(x), .cells(roof))],
                        off: refs(roof, mask: extra))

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
                        return step(elim, [Say("L'une des cases %1$@ doit donc prendre un de ses candidats en plus : %2$@. Traite-les comme une seule case qui n'aurait que ceux-là.", .cells(roof), .digits(Sudoku.digits(extra))),
                                           Say("Avec %1$@, cela fait %2$@ cases pour les %2$@ chiffres %3$@ dans %4$@ : ils leur sont réservés, comme dans un ensemble nu.", .cells(combo), .number(k + 1), .digits(Sudoku.digits(mask)), .unit(u))],
                                    units: [u], others: combo, off: refs(roof, mask: extra) + refs(combo, mask: mask))
                    }
                }
            }
            return nil

        case .uniqueRectangle4:
            guard aligned else { return nil }
            for u in CellSet(roof).commonUnits {
                for (x, y) in [(a, b), (b, a)] where inUnit(u, x) == CellSet(roof) {
                    return step(refs(roof, mask: Sudoku.bit(y)),
                                [Say("Dans %1$@, le %2$@ n'a de place qu'en %3$@ : l'une des deux le contient.", .unit(u), .digit(x), .cells(roof)),
                                 Say("Si l'autre prenait le %1$@, le rectangle serait complet. Aucune des deux ne peut donc contenir le %1$@.", .digit(y))], units: [u])
                }
            }
            return nil

        case .uniqueRectangle6:
            guard roof.count == 2, !aligned else { return nil }
            for x in [a, b] {
                for offset in [0, 9] {
                    let lines = offset == 0 ? [Sudoku.row(r[0]), Sudoku.row(r[3])] : [9 + Sudoku.col(r[0]), 9 + Sudoku.col(r[3])]
                    guard lines.allSatisfy({ inUnit($0, x).isSubset(of: CellSet(r)) }) else { continue }
                    return step(refs(roof, mask: Sudoku.bit(x)),
                                [Say("Dans %1$@, le %2$@ n'a de place que dans le rectangle : il en occupe une diagonale entière.", .units(lines), .digit(x)),
                                 Say("S'il occupait %1$@, les deux autres cases prendraient l'autre chiffre et le rectangle serait complet. Le %2$@ est donc sur l'autre diagonale.", .cells(roof), .digit(x))], units: lines)
                }
            }
            return nil

        case .hiddenRectangle:
            for f in floor {
                let i = r.firstIndex(of: f)!
                let o = r[3 - i]
                let row = Sudoku.row(o), col = 9 + Sudoku.col(o)
                for (x, y) in [(a, b), (b, a)] where inUnit(row, x).isSubset(of: CellSet(r)) && inUnit(col, x).isSubset(of: CellSet(r)) {
                    return step([CandidateRef(cell: o, digit: y)],
                                [Say("Dans %1$@ comme dans %2$@, le %3$@ n'a de place que dans le rectangle.", .unit(row), .unit(col), .digit(x)),
                                 Say("Si %1$@ contenait le %2$@, le %3$@ irait donc dans ses deux voisines du rectangle, et %4$@ prendrait le %2$@ : le rectangle serait complet.", .cell(o), .digit(y), .digit(x), .cell(f))],
                                units: [row, col])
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
                return CoachStep(.avoidableRectangle, eliminations: [CandidateRef(cell: c, digit: a)],
                                 look: [Say("Les cases %1$@ forment un rectangle sur deux blocs. Trois sont déjà remplies, avec le %2$@ et le %3$@, et aucune n'est un chiffre de départ.", .cells(r), .digit(a), .digit(b))],
                                 why: [Say("Si %1$@ contenait le %2$@, on pourrait échanger le %2$@ et le %3$@ dans ces quatre cases : la grille aurait deux solutions. Or elle n'en a qu'une.", .cell(c), .digit(a), .digit(b))],
                                 paint: Paint(cells: r))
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
            return CoachStep(.bugPlusOne, placements: [Placement(cell: c, digit: d)],
                             look: [Say("Toutes les cases vides ont exactement deux candidats, sauf %1$@ qui en a trois : %2$@.", .cell(c), .digits(Sudoku.digits(cand[c]))),
                                    Say("Dans sa ligne, sa colonne et son bloc, le %1$@ a trois places. Tous les autres chiffres en ont deux.", .digit(d))],
                             why: [Say("Sans le %1$@ dans cette case, chaque chiffre restant aurait exactement deux places partout. Une telle grille ne peut pas avoir une solution unique. Or celle-ci en a une : la case contient donc le %1$@.", .digit(d))],
                             paint: Paint(units: Sudoku.unitsOfCell[c], cells: [c], on: [CandidateRef(cell: c, digit: d)]))
        }
        return nil
    }
}

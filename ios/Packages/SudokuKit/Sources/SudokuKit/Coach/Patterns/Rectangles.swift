/// Lot Rectangles : rectangle incomplet, rectangles évitables types 2 et 3, rectangle étendu types 3 et 4, grand rectangle.
///
/// Preuve commune. Un motif est un groupe de cases dont aucune n'est un chiffre de départ, avec un ensemble T de chiffres.
/// Si la solution le remplissait avec T seulement, un échange dans ces seules cases donnerait un autre remplissage, avec les
/// mêmes chiffres dans chaque ligne, colonne et bloc : une seconde solution. Donc, si la solution est unique, au moins un
/// candidat hors de T (un « gardien ») est vrai. Les conclusions qu'on en tire sont dans `guardianResult`.
/// L'échange doit respecter les règles du sudoku, pas nos notes : un candidat déjà retiré n'affaiblit donc pas le motif.
/// S'il manque parce qu'un chiffre de départ le voit, le remplissage qui l'utilise n'existe pas : rien n'est perdu non plus.
/// `RectanglesTests` vérifie l'échange par énumération, pour chaque forme utilisée ici.
extension CoachBoard {

    /// Peut-on remplir ces cases vides avec ces chiffres, d'après les candidats et sans doublon dans une zone ?
    /// Sinon le motif ne menace rien et l'explication par les deux solutions serait trompeuse.
    private func fillable(_ cells: [Int], _ mask: UInt16) -> Bool {
        var used = [UInt16](repeating: 0, count: cells.count)
        func fill(_ i: Int) -> Bool {
            if i == cells.count { return true }
            var free = cand[cells[i]] & mask
            for j in 0..<i where Sudoku.sees(cells[i], cells[j]) { free &= ~used[j] }
            for d in Sudoku.digits(free) {
                used[i] = Sudoku.bit(d)
                if fill(i + 1) { return true }
            }
            return false
        }
        return fill(0)
    }

    // MARK: - Rectangle incomplet

    private struct Incomplete { let cells: [Int], a: UInt8, b: UInt8, mask: UInt16, roof: [Int], extra: UInt16 }

    /// Rectangle sur deux blocs, quatre cases vides ayant chacune a ou b, l'un des deux manquant quelque part.
    /// Échange : a et b, dans les quatre cases. Source : https://hodoku.sourceforge.net/en/tech_ur.php (« missing candidates »).
    /// HoDoKu demande en plus qu'aucun chiffre de départ ne bloque le candidat manquant : inutile, voir la preuve commune.
    func incompleteRectangle() -> CoachStep? {
        guard uniqueness else { return nil }
        var open: [Incomplete] = []
        for r in Self.rectangles where CellSet(r).isSubset(of: empty) {
            for pair in combinations(Sudoku.digits(union(r)), 2) {
                let mask = Sudoku.bit(pair[0]) | Sudoku.bit(pair[1])
                guard r.allSatisfy({ cand[$0] & mask != 0 }), !r.allSatisfy({ cand[$0] & mask == mask }) else { continue }
                let roof = r.filter { cand[$0] & ~mask != 0 }
                guard !roof.isEmpty, roof.count < 4, fillable(r, mask) else { continue }
                open.append(Incomplete(cells: r, a: pair[0], b: pair[1], mask: mask, roof: roof, extra: union(roof) & ~mask))
            }
        }
        // Même ordre que les rectangles complets : types 1, 2 et 5, 4, 6, 3, puis caché.
        for p in open where p.roof.count == 1 || p.extra.nonzeroBitCount == 1 {
            if let g = guardianResult(p.cells, p.mask, types: 1...2) { return incompleteStep(p, g) }
        }
        for p in open where p.roof.count == 2 { if let g = guardianResult(p.cells, p.mask, types: 4...4) { return incompleteStep(p, g) } }
        for p in open { if let s = incompleteDiagonal(p) { return s } }
        // Avec un seul chiffre en plus, le type 3 ne serait qu'un type 2 suivi d'un ensemble nu : on le laisse au type 2.
        for p in open where p.roof.count == 2 && p.extra.nonzeroBitCount > 1 { if let g = guardianResult(p.cells, p.mask, types: 3...3) { return incompleteStep(p, g) } }
        for p in open { if let s = incompleteHidden(p) { return s } }
        return nil
    }

    private func incompleteStep(_ p: Incomplete, _ g: GuardianResult) -> CoachStep {
        incompleteStep(p, g.eliminations, guardianBeats(g, p.cells, { _ in p.mask }), units: g.units, others: g.otherCells)
    }

    /// `more` : ce qui suit une fois le motif complet exclu.
    private func incompleteStep(_ p: Incomplete, _ elim: [CandidateRef], _ more: [Beat], units: [Int], others: [Int] = []) -> CoachStep {
        let on = refs(p.cells, mask: p.mask), guards = refs(p.roof, mask: ~p.mask)
        let missing = [p.a, p.b].map { d in (digit: d, cells: p.cells.filter { cand[$0] & Sudoku.bit(d) == 0 }) }.filter { !$0.cells.isEmpty }
        let holes = missing.flatMap(\.cells).uniqued()
        let beats = [
            Beat(.look, Say("Les quatre cases %1$@ sont les coins d'un rectangle posé sur deux blocs seulement. Chacune peut recevoir le %2$@ ou le %3$@.", .cells(p.cells), .digit(p.a), .digit(p.b)),
                 paint: Paint(cells: p.cells, on: on, faded: guards)),
            Beat(.why, Say("Le motif serait complet si ces quatre cases ne recevaient que le %1$@ et le %2$@. On pourrait alors échanger ces deux chiffres : chaque ligne, colonne et bloc garderait les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible.", .digit(p.a), .digit(p.b)),
                 paint: Paint(cells: [p.cells[0], p.cells[3]], otherCells: [p.cells[1], p.cells[2]], on: on, faded: guards)),
            Beat(role: .why, lines: missing.map { Say("Le %1$@ manque en %2$@.", .digit($0.digit), .cells($0.cells)) }
                 + [Say("Qu'un candidat manque n'y change rien : l'échange doit respecter les règles du sudoku, pas les candidats déjà retirés.")],
                 paint: Paint(cells: p.cells.filter { !holes.contains($0) }, otherCells: holes, on: on, faded: guards)),
        ]
        return CoachStep(.incompleteRectangle, eliminations: elim, beats: beats + more,
                         overview: Paint(units: units, cells: p.cells, otherCells: others, on: on, off: refs(p.roof + others, mask: ~p.mask)))
    }

    /// Type 6. Les gardiens sont sur une diagonale. x a au moins une place sur chacune des deux lignes (ou colonnes) du
    /// rectangle, et seulement dans le rectangle : il y occupe une diagonale. Si c'était celle des gardiens, les deux
    /// autres coins, qui n'ont que a et b, prendraient l'autre chiffre : motif complet.
    private func incompleteDiagonal(_ p: Incomplete) -> CoachStep? {
        guard p.roof.count == 2, !Sudoku.sees(p.roof[0], p.roof[1]) else { return nil }
        let r = p.cells, box = CellSet(r), floor = r.filter { !p.roof.contains($0) }
        guard floor.allSatisfy({ cand[$0] == p.mask }) else { return nil }
        for x in [p.a, p.b] {
            for lines in [[Sudoku.row(r[0]), Sudoku.row(r[3])], [9 + Sudoku.col(r[0]), 9 + Sudoku.col(r[3])]] {
                // Chaque ligne contient un des deux autres coins, où x est possible : x n'y est donc pas déjà posé.
                guard lines.allSatisfy({ inUnit($0, x).isSubset(of: box) }) else { continue }
                let elim = refs(p.roof, mask: Sudoku.bit(x))
                guard !elim.isEmpty else { continue }
                let on = refs(r, mask: Sudoku.bit(x))
                return incompleteStep(p, elim, [
                    Beat(.look, Say("Dans %1$@, le %2$@ n'a de place que dans le rectangle. Il y est donc deux fois, sans partager de ligne ni de colonne : il occupe deux coins en diagonale.", .units(lines), .digit(x)),
                         paint: Paint(units: lines, cells: r, on: on)),
                    Beat(.why, Say("S'il occupait %1$@, les deux autres coins, qui n'ont que deux candidats, prendraient l'autre chiffre : le motif serait complet. Le %2$@ est donc sur l'autre diagonale.", .cells(p.roof), .digit(x)),
                         paint: Paint(units: lines, cells: floor, otherCells: p.roof, on: refs(floor, mask: Sudoku.bit(x)), excluded: elim)),
                ], units: lines)
            }
        }
        return nil
    }

    /// Rectangle caché. f n'a que a et b, o est le coin opposé. Sur la ligne et sur la colonne de o, x n'a de place que dans
    /// le rectangle. Si o valait y, x irait dans les deux coins voisins ; f, qui les voit, prendrait y : motif complet.
    private func incompleteHidden(_ p: Incomplete) -> CoachStep? {
        let r = p.cells, box = CellSet(r)
        for i in 0..<4 where cand[r[i]] == p.mask {
            let f = r[i], o = r[3 - i]
            let row = Sudoku.row(o), col = 9 + Sudoku.col(o), sides = r.filter { $0 != f && $0 != o }
            for (x, y) in [(p.a, p.b), (p.b, p.a)] where cand[o] & Sudoku.bit(y) != 0 {
                // Sans x dans les deux voisins (déjà posé sur la ligne, par exemple), « x y irait » serait faux.
                guard sides.allSatisfy({ cand[$0] & Sudoku.bit(x) != 0 }), inUnit(row, x).isSubset(of: box), inUnit(col, x).isSubset(of: box) else { continue }
                let out = [CandidateRef(cell: o, digit: y)], on = refs(sides, mask: Sudoku.bit(x))
                return incompleteStep(p, out, [
                    Beat(.look, Say("Regarde %1$@ et %2$@, qui se croisent en %3$@. Dans chacune, le %4$@ n'a de place que dans le rectangle.", .unit(row), .unit(col), .cell(o), .digit(x)),
                         paint: Paint(units: [row, col], cells: r, on: refs(r.filter { $0 != f }, mask: Sudoku.bit(x)))),
                    Beat(.why, Say("Si %1$@ prenait le %2$@, les deux coins voisins prendraient le %3$@. %4$@ voit ces deux coins et n'a que deux candidats : cette case prendrait le %2$@. Le motif serait complet, donc le %2$@ est faux en %1$@.", .cell(o), .digit(y), .digit(x), .cell(f)),
                         paint: Paint(units: [row, col], cells: sides + [f], otherCells: [o], on: on + refs([f], mask: Sudoku.bit(y)), excluded: out)),
                ], units: [row, col])
            }
        }
        return nil
    }

    // MARK: - Rectangles évitables, types 2 et 3

    /// Rectangle sur deux blocs sans aucun chiffre de départ, une ou deux cases déjà remplies. Les cases remplies portent
    /// a ou b, et ne laissent qu'une façon de compléter le motif : a sur une diagonale, b sur l'autre.
    /// Échange : a et b, dans les quatre cases ; aucun chiffre de départ ne bouge. Donc au moins un gardien est vrai.
    /// L'autre chiffre du couple n'est pas compté comme gardien : s'il est vrai en face d'une case remplie, les deux autres
    /// cases ne peuvent recevoir ni a ni b, et un vrai gardien s'y trouve. Source : https://hodoku.sourceforge.net/en/tech_ur.php
    /// Type 1 à deux cases vides, type 4 et type 6 : la case en question n'a déjà plus qu'une place ou qu'un candidat.
    func avoidableRectangleMore(_ only: Tactic?) -> CoachStep? {
        guard uniqueness, let givens else { return nil }
        for (tactic, type) in [(Tactic.avoidableRectangle2, 2), (.avoidableRectangle3, 3)] where only == nil || only == tactic {
            for r in Self.rectangles where r.allSatisfy({ givens[$0] == 0 }) {
                let filled = r.filter { values[$0] != 0 }, open = r.filter { values[$0] == 0 }
                guard filled.count == 1 || filled.count == 2 else { continue }
                let i = r.firstIndex(of: filled[0])!, diagonal = [r[i], r[3 - i]], other = r.filter { !diagonal.contains($0) }
                let a = values[r[i]]
                for b in UInt8(1)...9 where b != a {
                    // Chaque case a, ou peut encore avoir, le chiffre que le motif lui donne.
                    guard diagonal.allSatisfy({ (values[$0] == 0 ? cand[$0] : Sudoku.bit(values[$0])) & Sudoku.bit(a) != 0 }),
                          other.allSatisfy({ (values[$0] == 0 ? cand[$0] : Sudoku.bit(values[$0])) & Sudoku.bit(b) != 0 }) else { continue }
                    let mask = Sudoku.bit(a) | Sudoku.bit(b), roof = open.filter { cand[$0] & ~mask != 0 }
                    guard roof.count >= 2, ((union(roof) & ~mask).nonzeroBitCount == 1) == (type == 2),
                          let g = guardianResult(open, mask, types: type...type) else { continue }
                    let holdA = diagonal.filter { values[$0] == 0 }, holdB = other.filter { values[$0] == 0 }
                    var look = [Say("Les cases %1$@ sont les coins d'un rectangle posé sur deux blocs seulement. Aucun de leurs chiffres n'était donné au départ.", .cells(r))]
                    if filled.count == 1 {
                        look.append(Say("%1$@ contient déjà le %2$@.", .cell(filled[0]), .digit(a)))
                    } else if holdA.isEmpty {
                        look.append(Say("%1$@ contiennent déjà le %2$@.", .cells(filled), .digit(a)))
                    } else {
                        look.append(Say("%1$@ contient déjà le %2$@, et %3$@ le %4$@.", .cell(filled[0]), .digit(a), .cell(filled[1]), .digit(b)))
                    }
                    let full = holdA.isEmpty
                        ? Say("Le motif serait complet avec le %1$@ en %2$@.", .digit(b), .cells(holdB))
                        : Say("Le motif serait complet avec le %1$@ en %2$@ et le %3$@ en %4$@.", .digit(a), .cells(holdA), .digit(b), .cells(holdB))
                    let on = refs(open, mask: mask), guards = refs(roof, mask: ~mask)
                    let done = refs(holdA, mask: Sudoku.bit(a)) + refs(holdB, mask: Sudoku.bit(b))
                    let beats = [
                        Beat(role: .look, lines: look, paint: Paint(cells: filled, otherCells: open, on: on, faded: guards)),
                        Beat(.look, full, paint: Paint(cells: filled, otherCells: open, on: done, faded: guards)),
                        Beat(.why, Say("On pourrait alors échanger le %1$@ et le %2$@ dans les quatre cases sans toucher à un chiffre de départ : chaque ligne, colonne et bloc garderait les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible.", .digit(a), .digit(b)),
                             paint: Paint(cells: diagonal, otherCells: other, on: done, faded: guards)),
                    ]
                    return CoachStep(tactic, eliminations: g.eliminations, beats: beats + guardianBeats(g, r, { _ in mask }),
                                     overview: Paint(units: g.units, cells: r, otherCells: g.otherCells, on: on, off: refs(roof + g.otherCells, mask: ~mask)))
                }
            }
        }
        return nil
    }

    // MARK: - Rectangles étendus

    /// Deux rangées d'une même bande et k colonnes (ou l'inverse), k = 3, 4 ou 5 ; première rangée, puis la seconde dans le
    /// même ordre. Aucun bloc n'a plus de k cases du motif : au-delà, k chiffres ne peuvent pas le remplir.
    static let extendedShapes: [Int: [[Int]]] = {
        var out: [Int: [[Int]]] = [:]
        for k in 3...5 {
            let choices = combinations(Array(0..<9), k).filter { ks in (0..<3).allSatisfy { b in 2 * ks.filter { $0 / 3 == b }.count <= k } }
            out[k] = [false, true].flatMap { turned in
                (0..<3).flatMap { band in
                    [(0, 1), (0, 2), (1, 2)].flatMap { pair in
                        choices.map { ks in
                            [band * 3 + pair.0, band * 3 + pair.1].flatMap { l in ks.map { turned ? $0 * 9 + l : l * 9 + $0 } }
                        }
                    }
                }
            }
        }
        return out
    }()

    /// Les ensembles de k chiffres, dans l'ordre des masques.
    private static let digitSets: [Int: [UInt16]] = Dictionary(uniqueKeysWithValues: (3...5).map { k in
        (k, (UInt16(1)...Sudoku.allDigits).filter { $0.nonzeroBitCount == k })
    })

    /// Types 3 et 4 du rectangle étendu à six cases. `extendedRectangle` trouve déjà tous les types 1 et 2.
    func extendedRectangleMore(_ only: Tactic?) -> CoachStep? {
        let types = [(Tactic.extendedRectangle4, 4), (.extendedRectangle3, 3)].filter { only == nil || only == $0.0 }
        return extended(sizes: [3], types)
    }

    /// Huit ou dix cases, tous les types.
    func largeRectangle() -> CoachStep? {
        extended(sizes: [4, 5], [1, 2, 4, 3].map { (Tactic.largeRectangle, $0) })
    }

    /// Avec k chiffres, chaque rangée de k cases les a tous. Échange : les deux rangées, colonne par colonne. Chaque rangée
    /// garde ses k chiffres, chaque colonne sa paire, chaque bloc aussi (les deux rangées traversent les mêmes blocs), et
    /// deux cases d'une même colonne sont différentes : c'est bien un autre remplissage.
    /// Source : https://www.sudokuwiki.org/Extended_Unique_Rectangles (deux rangées de trois ; la preuve vaut pour k).
    private func extended(sizes: [Int], _ types: [(Tactic, Int)]) -> CoachStep? {
        guard uniqueness else { return nil }
        var found: [(cells: [Int], mask: UInt16, roof: [Int], extra: UInt16)] = []
        for k in sizes {
            for cells in Self.extendedShapes[k]! where cells.allSatisfy({ values[$0] == 0 }) {
                let all = union(cells)
                guard all.nonzeroBitCount > k else { continue }
                for mask in Self.digitSets[k]! where mask & ~all == 0 {
                    var n = 0
                    for c in cells {
                        if cand[c] & mask == 0 { n = 99; break }
                        if cand[c] & ~mask != 0 { n += 1 }
                    }
                    guard n < 99 else { continue }
                    let extra = all & ~mask
                    // Type 1 : une case. Type 2 : un chiffre. Type 4 : deux cases. Type 3 : cinq chiffres au plus, une zone.
                    guard n <= 2 || extra.nonzeroBitCount == 1 || (n <= k && extra.nonzeroBitCount <= 5) else { continue }
                    found.append((cells, mask, cells.filter { cand[$0] & ~mask != 0 }, extra))
                }
            }
        }
        for (tactic, type) in types {
            for f in found {
                let fits = switch type {
                case 1: f.roof.count == 1
                case 2: f.roof.count > 1 && f.extra.nonzeroBitCount == 1
                case 4: f.roof.count == 2
                default: f.roof.count > 1 && (2...5).contains(f.extra.nonzeroBitCount) && !CellSet(f.roof).commonUnits.isEmpty
                }
                guard fits, let g = guardianResult(f.cells, f.mask, types: type...type), fillable(f.cells, f.mask) else { continue }
                let k = f.cells.count / 2, byRow = Sudoku.row(f.cells[0]) == Sudoku.row(f.cells[1])
                let lines = [f.cells[0], f.cells[k]].map { byRow ? Sudoku.row($0) : 9 + Sudoku.col($0) }
                let one = Array(f.cells[..<k]), two = Array(f.cells[k...]), on = refs(f.cells, mask: f.mask), guards = refs(f.roof, mask: ~f.mask)
                let beats = [
                    Beat(.look, Say("Dans %1$@, les cases %2$@ forment deux rangées de %3$@ cases, face à face.", .units(lines), .cells(f.cells), .number(k)),
                         paint: Paint(units: lines, cells: one, otherCells: two)),
                    Beat(.look, Say("Elles n'ont que les chiffres %1$@, à part des candidats en plus en %2$@.", .digits(Sudoku.digits(f.mask)), .cells(f.roof)),
                         paint: Paint(cells: f.cells, on: on, off: guards)),
                    Beat(.why, Say("Le motif serait complet si ces cases ne recevaient que ces %1$@ chiffres. Chaque rangée les aurait alors tous. On pourrait échanger les deux rangées, case contre case : chaque ligne, colonne et bloc garderait les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible.", .number(k)),
                         paint: Paint(cells: one, otherCells: two, on: on, faded: guards)),
                ]
                return CoachStep(tactic, eliminations: g.eliminations, beats: beats + guardianBeats(g, f.cells, { _ in f.mask }),
                                 overview: Paint(units: g.units, cells: f.cells, otherCells: g.otherCells, on: on, off: guards + refs(g.otherCells.filter { !f.cells.contains($0) }, mask: Sudoku.allDigits)))
            }
        }
        return nil
    }
}

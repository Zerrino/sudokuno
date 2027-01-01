/// Lot Mortels : matrice unique, matrice moins une case, motif de Borescoper, motif de Qiu.
///
/// Preuve commune. Un motif est un groupe de cases VIDES (donc jamais un chiffre de départ), avec un ensemble T de chiffres.
/// Si chaque remplissage par T seulement a un « jumeau », un autre remplissage avec les mêmes chiffres dans chaque ligne,
/// colonne et bloc, alors la solution ne peut pas remplir le motif avec T : il y aurait une seconde solution. Donc au moins
/// un candidat hors de T (un « gardien ») est vrai, jamais « exactement un ». Les conclusions sont dans `guardianResult`.
/// Le jumeau doit respecter les règles du sudoku, pas nos notes : un candidat déjà retiré n'affaiblit rien.
/// `MortelsTests` refait chaque énumération sans aucune aide de ce fichier.
extension CoachBoard {

    // MARK: - Formes

    /// Trois rangées d'une même bande, une colonne dans chacun des trois blocs (ou l'inverse).
    /// Avec quatre chiffres : 1 056 remplissages, tous ont un jumeau, et il suffit toujours d'échanger DEUX chiffres dans quatre
    /// ou six cases. Avec cinq chiffres, 6 480 sur 27 480 n'en ont pas. Avec trois, c'est un rectangle étendu et une rangée de trop.
    /// Source : https://github.com/kyoyama-kazusa/Sudoku/blob/main/docs/tutorial/deadly-pattern-theory/05-unique-matrix.md
    static let matrixShapes: [[Int]] = {
        var out: [[Int]] = []
        for turned in [false, true] { for band in 0..<3 { for i in 0..<27 {
            let across = [i / 9, 3 + i / 3 % 3, 6 + i % 3]
            var cells: [Int] = []
            for r in 0..<3 { for k in across { cells.append(turned ? k * 9 + band * 3 + r : (band * 3 + r) * 9 + k) } }
            out.append(cells)
        } } }
        return out
    }()

    /// Un bloc, deux de ses lignes et deux de ses colonnes : un carré. Un bras de deux cases prolonge les deux lignes dans un
    /// autre bloc, un autre prolonge les deux colonnes. Huit cases et quatre chiffres : 384 remplissages, tous ont un jumeau.
    /// Sans une case du carré, trois chiffres : 24 remplissages, tous ont un jumeau. Sept cases et quatre chiffres : 360 sur
    /// 600 n'en ont pas. Les formes de sept cases sont cherchées d'abord : elles se lisent mieux.
    /// Source : http://forum.enjoysudoku.com/distinction-theory-t35042.html (règle 3.2, et l'exemple de Borescoper).
    static let borescoperShapes: [[Int]] = {
        var seven: [[Int]] = [], eight: [[Int]] = []
        let pairs = [(0, 1), (0, 2), (1, 2)]
        for box in 0..<9 {
            let r0 = box / 3 * 3, c0 = box % 3 * 3
            for (i, j) in pairs { for (p, q) in pairs {
                let r1 = r0 + i, r2 = r0 + j, c1 = c0 + p, c2 = c0 + q
                let square = [r1 * 9 + c1, r1 * 9 + c2, r2 * 9 + c1, r2 * 9 + c2]
                for k in 0..<9 where k / 3 != box % 3 { for r in 0..<9 where r / 3 != box / 3 {
                    let arms = [r1 * 9 + k, r2 * 9 + k, r * 9 + c1, r * 9 + c2]
                    eight.append(square + arms)
                    for gone in square { seven.append(square.filter { $0 != gone } + arms) }
                } }
            } }
        }
        return seven + eight
    }()

    private static let tripleMasks = (UInt16(1)...Sudoku.allDigits).filter { $0.nonzeroBitCount == 3 }
    private static let quadMasks = (UInt16(1)...Sudoku.allDigits).filter { $0.nonzeroBitCount == 4 }

    // MARK: - Remplissages et jumeaux

    /// Un remplissage permis du motif, et son jumeau : un chiffre par case, dans l'ordre des cases.
    struct Exchange {
        let fill: [UInt8], twin: [UInt8]
        /// Rangs des cases qui changent.
        var moved: [Int] { fill.indices.filter { fill[$0] != twin[$0] } }
        var digits: UInt16 { moved.reduce(0) { $0 | Sudoku.bit(fill[$1]) } }
        var cost: Int { digits.nonzeroBitCount * 100 + moved.count }
    }

    /// Essaie, dans l'ordre, les remplissages permis par les candidats et par les règles, avec les chiffres `mask` ; chacun est
    /// donné avec ses chiffres par zone. S'arrête quand `use` rend `false`. Rend `true` si tout a été essayé.
    @discardableResult
    private func fillings(_ cells: [Int], _ mask: UInt16, _ use: ([UInt8], [UInt16]) -> Bool) -> Bool {
        var fill = [UInt8](repeating: 0, count: cells.count), used = [UInt16](repeating: 0, count: 27)
        func go(_ i: Int) -> Bool {
            if i == cells.count { return use(fill, used) }
            let zones = Sudoku.unitsOfCell[cells[i]]
            for d in Sudoku.digits(cand[cells[i]] & mask & ~zones.reduce(0) { $0 | used[$1] }) {
                for u in zones { used[u] |= Sudoku.bit(d) }
                fill[i] = d
                let more = go(i + 1)
                for u in zones { used[u] &= ~Sudoku.bit(d) }
                if !more { return false }
            }
            return true
        }
        return go(0)
    }

    /// Tous les remplissages permis, chacun avec son jumeau. `nil` si l'un d'eux n'en a pas, ou s'il y en a plus de `limit`.
    func exchanges(_ cells: [Int], _ mask: UInt16, limit: Int) -> [Exchange]? {
        var out: [Exchange] = []
        let all = fillings(cells, mask) { fill, zones in
            guard out.count < limit, let twin = Self.twin(cells, fill, zones) else { return false }
            out.append(Exchange(fill: fill, twin: twin))
            return true
        }
        return all ? out : nil
    }

    /// Pour un motif toujours mortel : l'exemple le plus simple à montrer.
    private func simplestExchange(_ cells: [Int], _ mask: UInt16) -> Exchange? {
        var best: Exchange?, cost = Int.max
        fillings(cells, mask) { fill, zones in
            if let twin = Self.twin(cells, fill, zones) {
                let e = Exchange(fill: fill, twin: twin)
                if e.cost < cost { best = e; cost = e.cost }
            }
            return cost > 204 // deux chiffres dans quatre cases : on ne fait pas plus simple
        }
        return best
    }

    /// Le jumeau le plus simple d'un remplissage, d'après les seules règles : mêmes chiffres dans chaque zone (`footprint`), le
    /// moins de chiffres déplacés, puis le moins de cases, puis le premier trouvé.
    private static func twin(_ cells: [Int], _ fill: [UInt8], _ footprint: [UInt16]) -> [UInt8]? {
        var best: [UInt8]?, cost = Int.max
        var now = fill, used = [UInt16](repeating: 0, count: 27)
        func go(_ i: Int, _ moved: Int, _ digits: UInt16) {
            guard digits.nonzeroBitCount * 100 + moved < cost else { return }
            if i == cells.count {
                if moved > 0 { best = now; cost = digits.nonzeroBitCount * 100 + moved }
                return
            }
            let zones = Sudoku.unitsOfCell[cells[i]]
            // Mêmes chiffres dans chaque zone : un chiffre par case, donc il suffit de ne jamais sortir de l'empreinte.
            for d in Sudoku.digits(zones.reduce(Sudoku.allDigits) { $0 & footprint[$1] & ~used[$1] }) {
                for u in zones { used[u] |= Sudoku.bit(d) }
                now[i] = d
                if d == fill[i] { go(i + 1, moved, digits) } else { go(i + 1, moved + 1, digits | Sudoku.bit(fill[i])) }
                for u in zones { used[u] &= ~Sudoku.bit(d) }
            }
        }
        go(0, 0, 0)
        return best
    }

    /// Une partie du motif porte-t-elle déjà le nom d'une autre technique ? Deux chiffres pour un rectangle ou une boucle,
    /// trois pour deux rangées de trois cases, ou deux chiffres par case, chacun deux fois ou jamais dans une zone (BUG Lite).
    /// Cette partie a moins de gardiens : c'est elle qu'il faut montrer.
    func alreadyNamed(_ cells: [Int], _ mask: UInt16) -> Bool {
        let n = cells.count, keep = cells.map { cand[$0] & mask }
        for pick in 1..<(1 << n) where (4...8).contains(pick.nonzeroBitCount) {
            let part = (0..<n).filter { pick & 1 << $0 != 0 }, all = part.reduce(UInt16(0)) { $0 | keep[$1] }
            let digits = all.nonzeroBitCount
            guard digits <= 3 || part.allSatisfy({ keep[$0].nonzeroBitCount == 2 }) else { continue }
            var cellsIn = [Int](repeating: 0, count: 27), digitsIn = [Int](repeating: 0, count: 270)
            for i in part { for u in Sudoku.unitsOfCell[cells[i]] {
                cellsIn[u] += 1
                for d in Sudoku.digits(keep[i]) { digitsIn[u * 10 + Int(d)] += 1 }
            } }
            if digits <= 2, cellsIn.allSatisfy({ $0 == 0 || $0 == 2 }) { return true }
            if digits == 3, part.count == 6, cellsIn[0..<18].allSatisfy({ [0, 2, 3].contains($0) }), cellsIn[18...].allSatisfy({ [0, 2].contains($0) }),
               cellsIn[0..<9].filter({ $0 == 3 }).count == 2 || cellsIn[9..<18].filter({ $0 == 3 }).count == 2 { return true }
            if part.allSatisfy({ keep[$0].nonzeroBitCount == 2 }), digitsIn.allSatisfy({ $0 == 0 || $0 == 2 }) { return true }
        }
        return false
    }

    // MARK: - Recherche

    private struct Deadly { let cells: [Int], mask: UInt16, result: GuardianResult, exchanges: [Exchange] }

    /// Le premier motif utile, dans l'ordre des types 1, 2, 4, 3. `ways` : `nil` pour une forme toujours mortelle ; sinon, tous
    /// les remplissages permis sont vérifiés, et un motif qui en a davantage est refusé (on ne pourrait pas tous les montrer).
    private func deadly(_ shapes: [[Int]], ways: Int? = nil) -> Deadly? {
        guard uniqueness else { return nil }
        var found: [(cells: [Int], mask: UInt16, roof: [Int], extra: UInt16)] = []
        shape: for cells in shapes {
            for c in cells where values[c] != 0 { continue shape }
            let k = cells.count == 7 ? 3 : 4, all = union(cells)
            guard all.nonzeroBitCount > k else { continue }
            for mask in k == 3 ? Self.tripleMasks : Self.quadMasks where mask & ~all == 0 {
                var n = 0
                for c in cells {
                    if cand[c] & mask == 0 { n = 99; break }
                    if cand[c] & ~mask != 0 { n += 1 }
                }
                let extra = all & ~mask
                // Type 1 : une case. Type 2 : un chiffre. Type 4 : deux cases. Type 3 : cinq chiffres au plus, une zone.
                guard n <= 2 || (n < 99 && extra.nonzeroBitCount <= 5) else { continue }
                let roof = cells.filter { cand[$0] & ~mask != 0 }
                guard n == 1 || extra.nonzeroBitCount == 1 || !CellSet(roof).commonUnits.isEmpty else { continue }
                found.append((cells, mask, roof, extra))
            }
        }
        for type in [1, 2, 4, 3] {
            for f in found {
                // Avec un seul chiffre en plus, le type 3 ne serait qu'un type 2 suivi d'un ensemble nu.
                guard (type == 1) == (f.roof.count == 1), type != 3 || f.extra.nonzeroBitCount > 1,
                      let g = guardianResult(f.cells, f.mask, types: type...type), !alreadyNamed(f.cells, f.mask) else { continue }
                // Aucun remplissage permis : le motif ne menace rien, et l'explication serait trompeuse.
                let e = if let ways { exchanges(f.cells, f.mask, limit: ways) ?? [] } else { simplestExchange(f.cells, f.mask).map { [$0] } ?? [] }
                if !e.isEmpty { return Deadly(cells: f.cells, mask: f.mask, result: g, exchanges: e) }
            }
        }
        return nil
    }

    func uniqueMatrix() -> CoachStep? {
        guard let d = deadly(Self.matrixShapes) else { return nil }
        let rows = Set(d.cells.map(Sudoku.row)).sorted(), cols = Set(d.cells.map { 9 + Sudoku.col($0) }).sorted()
        return step(.uniqueMatrix, d, [
            Beat(.look, Say("Regarde les neuf cases où %1$@ croisent %2$@. Elles sont dans trois blocs, trois cases par bloc.", .units(rows), .units(cols)), paint: Paint(units: rows, cells: d.cells, otherUnits: cols)),
        ], fillings: 1056)
    }

    /// Une matrice privée d'une case. 192 remplissages sur 864 n'ont pas de jumeau : le motif n'est donc mortel que si CHAQUE
    /// remplissage permis par les candidats de la grille en a un. `exchanges` le vérifie ici, à chaque fois, et la preuve
    /// commune ne demande rien de plus : la solution, si elle remplissait le motif avec T, serait l'un d'eux. Les types 1 à 4 en
    /// découlent, car tous supposent seulement « la solution ne remplit pas le motif avec T ». On refuse un motif qui se remplit
    /// de plus de quatre façons : l'explication les montre toutes.
    /// Source : https://github.com/kyoyama-kazusa/Sudoku/blob/main/docs/tutorial/deadly-pattern-theory/11-conditional-deadly-pattern/01-rotating-deadly-pattern.md
    static let rotatingShapes: [[Int]] = matrixShapes.flatMap { m in m.map { gone in m.filter { $0 != gone } } }

    func rotatingPattern() -> CoachStep? {
        guard let d = deadly(Self.rotatingShapes, ways: 4) else { return nil }
        return step(.rotatingPattern, d, [
            Beat(.look, Say("Regarde les huit cases %1$@. Elles sont sur trois lignes et trois colonnes, dans trois blocs. Avec une neuvième case, elles rempliraient tous les croisements : il en manque une.", .cells(d.cells)), paint: Paint(cells: d.cells)),
        ], fillings: nil)
    }

    func borescoper() -> CoachStep? {
        guard let d = deadly(Self.borescoperShapes) else { return nil }
        // Les quatre dernières cases de la forme sont les bras : deux sur les lignes du carré, deux sur ses colonnes.
        let square = Array(d.cells.dropLast(4)), across = Array(d.cells.suffix(4).prefix(2)), down = Array(d.cells.suffix(2)), box = 18 + Sudoku.box(square[0])
        let corners = square.count == 4
            ? Say("Dans %1$@, regarde %2$@ : ce sont les quatre coins d'un carré ou d'un rectangle, sur deux lignes et deux colonnes.", .unit(box), .cells(square))
            : Say("Dans %1$@, regarde %2$@ : ce sont trois des quatre coins d'un carré ou d'un rectangle, sur deux lignes et deux colonnes.", .unit(box), .cells(square))
        return step(.borescoper, d, [
            Beat(.look, corners, paint: Paint(units: [box], cells: square)),
            Beat(.look, Say("Ajoute deux bras de deux cases. %1$@ prolongent les deux lignes, dans un même bloc. %2$@ prolongent les deux colonnes, dans un même bloc aussi.", .cells(across), .cells(down)), paint: Paint(cells: square, otherCells: across + down)),
        ], fillings: square.count == 4 ? 384 : 24)
    }

    /// `fillings` : nombre de remplissages d'une forme toujours mortelle ; `nil` : ceux de la grille sont tous dans `d`.
    private func step(_ t: Tactic, _ d: Deadly, _ look: [Beat], fillings: Int?) -> CoachStep {
        let cells = d.cells, digits = Sudoku.digits(d.mask), roof = cells.filter { cand[$0] & ~d.mask != 0 }
        let kept = refs(cells, mask: d.mask), guards = refs(roof, mask: ~d.mask)
        var beats = look
        beats.append(Beat(.look, Say("Ces %1$@ cases n'ont que %2$@ chiffres : %3$@. Seule exception, des candidats en plus en %4$@.", .number(cells.count), .number(digits.count), .digits(digits), .cells(roof)),
                          paint: Paint(cells: cells, on: kept, off: guards)))
        let full = Say("Le motif serait complet si ces %1$@ cases ne recevaient que ces %2$@ chiffres.", .number(cells.count), .number(digits.count))
        if let fillings {
            let e = d.exchanges[0]
            beats.append(Beat(.why, full, Say("L'image montre un exemple."), paint: Paint(cells: cells, on: filled(cells, e.fill))))
            beats += exchangeBeats(cells, e, [])
            beats.append(Beat(.why, Say("Ce n'est pas un hasard. Avec ces %1$@ chiffres, il y a %2$@ remplissages possibles, vérifiés un par un. Chacun peut être remplacé par un autre, avec les mêmes chiffres dans chaque ligne, colonne et bloc.", .number(digits.count), .number(fillings)),
                              paint: Paint(cells: cells, on: kept, faded: guards)))
            var all = [Say("Si le motif était complet, la grille aurait donc deux solutions. Or elle n'en a qu'une : ce cas est impossible.")]
            if kept.count < cells.count * digits.count {
                all.append(Say("Des candidats manquent dans le motif, mais cela n'y change rien : l'échange doit respecter les règles du sudoku, pas les candidats déjà retirés."))
            }
            beats.append(Beat(role: .why, lines: all, paint: Paint(cells: cells, on: kept, faded: guards)))
        } else {
            let n = d.exchanges.count
            beats.append(Beat(role: .why, lines: [full, n == 1
                ? Say("D'après les candidats, il n'y a qu'une façon de les remplir ainsi.")
                : Say("D'après les candidats, il n'y a que %1$@ façons de les remplir ainsi. Regarde-les toutes.", .number(n))], paint: Paint(cells: cells, on: kept, faded: guards)))
            var seen = Set<[UInt8]>()
            for e in d.exchanges where seen.insert(e.fill).inserted {
                // Deux façons qui s'échangent l'une avec l'autre : une seule image.
                let both = d.exchanges.contains { $0.fill == e.twin } && seen.insert(e.twin).inserted
                beats += exchangeBeats(cells, e, both
                    ? [Say("Voici une façon. Une autre s'obtient en déplaçant des chiffres : les deux vont ensemble.")]
                    : [Say("Voici une façon. En déplaçant des chiffres, on en obtient une autre, que les règles permettent aussi.")])
            }
            beats.append(Beat(.why, Say("Si le motif était complet, la grille aurait donc deux solutions. Or elle n'en a qu'une : ce cas est impossible."),
                              paint: Paint(cells: cells, on: kept, faded: guards)))
            beats.append(Beat(.why, Say("Avec ce motif, il faut regarder chaque façon : dans une autre grille, l'une d'elles pourrait ne permettre aucun échange."),
                              paint: Paint(cells: cells, on: kept, faded: guards)))
        }
        return CoachStep(t, eliminations: d.result.eliminations, beats: beats + guardianBeats(d.result, cells, { _ in d.mask }, outline: []),
                         overview: Paint(units: d.result.units, cells: cells, otherCells: d.result.otherCells, on: kept, off: guards))
    }

    private func filled(_ cells: [Int], _ fill: [UInt8]) -> [CandidateRef] {
        cells.indices.map { CandidateRef(cell: cells[$0], digit: fill[$0]) }
    }

    /// Un remplissage puis son jumeau. `before` : ce qu'on dit du premier (vide : il est déjà sur l'image précédente).
    /// Deux chiffres : un échange se dit en une phrase. Sinon on montre le second remplissage ; s'il utilise un candidat déjà
    /// retiré, qu'on ne peut pas colorier, on dit chaque case.
    private func exchangeBeats(_ cells: [Int], _ e: Exchange, _ before: [Say]) -> [Beat] {
        let all = filled(cells, e.fill), moved = e.moved.map { all[$0] }, still = all.filter { !moved.contains($0) }, digits = Sudoku.digits(e.digits)
        let places = moved.map(\.cell), others = still.map(\.cell)
        var beats = before.isEmpty ? [] : [Beat(role: .why, lines: before, paint: Paint(cells: cells, on: all))]
        let same = Say("Chaque ligne, colonne et bloc garde les mêmes chiffres.")
        if digits.count == 2 {
            beats.append(Beat(.why, Say("Échange le %1$@ et le %2$@ dans %3$@.", .digit(digits[0]), .digit(digits[1]), .cells(places)), same,
                              paint: Paint(cells: places, otherCells: others, on: moved.filter { $0.digit == digits[0] }, off: moved.filter { $0.digit == digits[1] }, faded: still)))
        } else if cells.indices.allSatisfy({ cand[cells[$0]] & Sudoku.bit(e.twin[$0]) != 0 }) {
            beats.append(Beat(.why, Say("Voici l'autre remplissage. Il change %1$@ cases. Compare : chaque ligne, colonne et bloc a les mêmes chiffres que dans le premier.", .number(places.count)),
                              paint: Paint(cells: cells, off: filled(cells, e.twin))))
        } else {
            beats.append(Beat(role: .why, lines: e.moved.map { Say("En %1$@, le %2$@ devient le %3$@.", .cell(cells[$0]), .digit(e.fill[$0]), .digit(e.twin[$0])) } + [same],
                              paint: Paint(cells: places, otherCells: others, on: moved, faded: still)))
        }
        return beats
    }

    // MARK: - Motif de Qiu

    /// Deux rangées d'une même bande, L1 et L2. On regarde leurs cases remplies, qu'on ne touchera pas. On relie deux d'entre
    /// elles si elles sont face à face, ou si elles ont le même chiffre. Condition : cela fait UNE seule chaîne ouverte, et peut-être
    /// des boucles fermées. Autrement dit, (colonnes à une seule case remplie) + (chiffres posés une seule fois) = 2.
    /// Dans un bloc de la bande, deux colonnes c1 et c2 ; E = les chiffres qui n'ont de place, dans ce bloc, que dans leurs
    /// cases de L1 et L2. Deux cases vides C1 (colonne c1) et C2 (colonne c2) d'une même rangée, dans une autre bande.
    /// Conclusion : C1 et C2 ne prennent pas TOUTES LES DEUX un chiffre de E.
    ///
    /// Preuve. Sinon C1 = x et C2 = y. Dans le carré, x n'est pas en c1 (C1 l'a), donc il est en c2, et y en c1. On échange x et
    /// y en C1 et C2 : leur rangée et leur bloc gardent leurs chiffres. Pour les colonnes, la paire {y, p} de L1/L2 en c1 doit
    /// devenir {x, p}, et la paire {x, q} en c2 doit devenir {y, q}. Chaque chiffre reste dans deux des neuf paires : en reliant
    /// les paires qui ont un chiffre commun, on obtient des boucles, et chaque boucle se remplit dans deux sens. Les blocs de la
    /// bande gardent leurs chiffres, car c1 et c2 sont dans le même bloc. Les cases déjà remplies : aucune n'est celle de x ni
    /// celle de y, donc leurs liens (face à face, même chiffre) n'ont pas changé. Celles de la chaîne ouverte sont toutes dans
    /// une même boucle, et chaque lien impose le même sens aux deux cases qu'il relie : un des deux sens les respecte toutes.
    /// Une boucle fermée de cases remplies ne bouge pas. On a une seconde solution. ∎
    /// La preuve ne demande pas que les quatre cases du carré soient vides : deux suffisent. `MortelsTests` la vérifie sur
    /// toutes les paires de rangées possibles, en cherchant le sens des boucles sans cette construction.
    /// Source : qiuyanzhe, http://forum.enjoysudoku.com/distinction-theory-t35042.html (règle 3.3, démonstration laconique).
    func qiuPattern() -> CoachStep? {
        guard uniqueness else { return nil }
        for type in [1, 2, 4, 3] {
            for turned in [false, true] { for band in 0..<3 { for (i, j) in [(0, 1), (0, 2), (1, 2)] {
                func at(_ line: Int, _ k: Int) -> Int { turned ? k * 9 + line : line * 9 + k }
                let l1 = band * 3 + i, l2 = band * 3 + j
                let ends = [l1, l2].map { l in (0..<9).map { values[at(l, $0)] } }
                guard oneOpenChain(ends[0], ends[1]) else { continue }
                for block in 0..<3 { for (p, q) in [(0, 1), (0, 2), (1, 2)] {
                    let c1 = block * 3 + p, c2 = block * 3 + q
                    let first = CellSet([at(l1, c1), at(l2, c1)]), second = CellSet([at(l1, c2), at(l2, c2)]), box = 18 + Sudoku.box(at(l1, c1))
                    var locked: UInt16 = 0
                    for d in UInt8(1)...9 { let spots = inUnit(box, d); if !spots.isEmpty, spots.isSubset(of: first | second) { locked |= Sudoku.bit(d) } }
                    guard locked.nonzeroBitCount >= 2 else { continue }
                    for r in 0..<9 where r / 3 != band {
                        let pair = [at(r, c1), at(r, c2)]
                        guard pair.allSatisfy({ values[$0] == 0 }), let g = guardianResult(pair, locked, types: type...type) else { continue }
                        // Un exemple : x en C1 et de l'autre côté du carré, y à l'inverse. Sans lui, le motif ne menace rien.
                        for x in Sudoku.digits(cand[pair[0]] & locked) where !(places[Int(x)] & second).isEmpty {
                            for y in Sudoku.digits(cand[pair[1]] & locked) where y != x && !(places[Int(y)] & first).isEmpty {
                                return qiuStep([l1, l2].map { turned ? 9 + $0 : $0 }, box, first, second, locked, pair, x, y, g)
                            }
                        }
                    }
                } }
            } } }
        }
        return nil
    }

    private func qiuStep(_ lines: [Int], _ box: Int, _ first: CellSet, _ second: CellSet, _ locked: UInt16, _ pair: [Int], _ x: UInt8, _ y: UInt8, _ g: GuardianResult) -> CoachStep {
        let square = ((first | second) & empty).cells, digits = Sudoku.digits(locked)
        let fixed = lines.flatMap { Sudoku.units[$0] }.filter { values[$0] != 0 }, chain = openChain(fixed, lines)
        var link: [Say]
        if fixed.count == 1 {
            link = [Say("Dans %1$@, une seule case est déjà remplie : %2$@.", .units(lines), .cell(fixed[0]))]
        } else {
            link = [Say("Regarde les cases déjà remplies dans %1$@. Relie deux de ces cases quand elles sont face à face, ou quand elles ont le même chiffre.", .units(lines)),
                    chain.count == 1
                        ? Say("Une seule case reste sans lien : %1$@.", .cell(chain[0]))
                        : Say("Une seule chaîne a deux bouts, de %1$@ à %2$@.", .cell(chain[0]), .cell(chain[chain.count - 1]))]
            if chain.count < fixed.count { link.append(Say("Les autres cases remplies forment des boucles fermées.")) }
        }
        let still = chain.count > 1
            ? Say("Les cases remplies ne doivent pas bouger. Comme elles ne forment qu'une seule chaîne à deux bouts, elles gênent au plus une des deux suites : prends l'autre.")
            : Say("Les cases remplies ne doivent pas bouger. %1$@ gêne au plus une des deux suites : prends l'autre.", .cell(chain[0]))
        let on = refs(square, mask: locked), a = CandidateRef(cell: pair[0], digit: x), b = CandidateRef(cell: pair[1], digit: y)
        let ex = [a] + refs(places[Int(x)] & second, x), wy = [b] + refs(places[Int(y)] & first, y)
        let beats = [
            Beat(role: .look, lines: link, paint: Paint(units: lines, cells: chain, otherCells: fixed.filter { !chain.contains($0) }, path: chain.count > 1 ? chain : [])),
            Beat(.look, Say("Dans %1$@, les chiffres %2$@ n'ont de place qu'en %3$@. Toutes ces cases sont dans %4$@.", .unit(box), .digits(digits), .cells(square), .units(lines)),
                 paint: Paint(units: [box], cells: square, on: on, otherUnits: lines)),
            Beat(.look, Say("Regarde aussi %1$@, alignées avec ces cases mais dans un autre bloc. Le motif serait complet si elles prenaient toutes les deux un de ces chiffres : %2$@.", .cells(pair), .digits(digits)),
                 paint: Paint(cells: pair, otherCells: square, on: refs(pair, mask: locked), off: on)),
            Beat(.why, Say("Suppose par exemple le %1$@ en %2$@ et le %3$@ en %4$@. Dans %5$@, chacun est alors du côté de l'autre, comme sur l'image. Échange ces deux chiffres dans les deux cases et dans le bloc.", .digit(x), .cell(pair[0]), .digit(y), .cell(pair[1]), .unit(box)),
                 paint: Paint(units: [box], cells: pair, otherCells: square, on: ex, off: wy)),
            Beat(.why, Say("Si le %1$@ et le %2$@ du bloc sont côte à côte dans une des deux rangées, tout reste juste. Sinon, dans %3$@, chaque rangée a maintenant un des deux chiffres en double, et l'autre lui manque.", .digit(x), .digit(y), .units(lines)),
                 paint: Paint(units: lines, cells: square)),
            Beat(.why, Say("Pour réparer, échange une des deux cases qui ont ce chiffre en double avec la case d'en face. Un autre chiffre est alors en double : recommence avec lui, jusqu'à ce que tout soit juste. Tu peux commencer par l'une ou l'autre de ces deux cases : les deux suites d'échanges n'ont aucune case en commun."),
                 paint: Paint(units: lines, cells: square, otherCells: fixed)),
            Beat(.why, still, paint: Paint(units: lines, cells: chain, otherCells: fixed.filter { !chain.contains($0) }, path: chain.count > 1 ? chain : [])),
            Beat(.why, Say("La grille aurait donc deux solutions. Or elle n'en a qu'une : %1$@ ne prennent pas toutes les deux un de ces chiffres.", .cells(pair)),
                 paint: Paint(cells: pair, otherCells: square, on: refs(pair, mask: locked), off: on)),
        ]
        return CoachStep(.qiuPattern, eliminations: g.eliminations, beats: beats + guardianBeats(g, pair, { _ in locked }, outline: []),
                         overview: Paint(units: lines + g.units, cells: pair, otherCells: square + g.otherCells, on: refs(pair, mask: locked), off: refs(pair, mask: ~locked)))
    }

    /// Les cases de la chaîne ouverte, d'un bout à l'autre : le plus petit bout d'abord.
    private func openChain(_ fixed: [Int], _ lines: [Int]) -> [Int] {
        let turned = lines[0] >= 9
        func across(_ c: Int) -> Int { turned ? Sudoku.row(c) : Sudoku.col(c) }
        func linked(_ a: Int, _ b: Int) -> Bool { a != b && (across(a) == across(b) || values[a] == values[b]) }
        guard var now = fixed.first(where: { a in fixed.filter { linked(a, $0) }.count < 2 }) else { return [] }
        var out = [now]
        while let next = fixed.first(where: { linked(now, $0) && !out.contains($0) }) { out.append(next); now = next }
        return out
    }

    /// Les cases remplies de ces deux rangées face à face forment-elles une seule chaîne ouverte ?
    private func oneOpenChain(_ a: [UInt8], _ b: [UInt8]) -> Bool {
        let half = (0..<9).filter { (a[$0] == 0) != (b[$0] == 0) }.count
        let lone = (UInt8(1)...9).filter { a.contains($0) != b.contains($0) }.count
        return half + lone == 2
    }
}

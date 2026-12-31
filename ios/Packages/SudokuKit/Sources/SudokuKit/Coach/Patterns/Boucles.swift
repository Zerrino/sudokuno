/// Lot Boucles : boucle unique, BUG Lite, BUG+n.
///
/// Preuve commune. On donne à chaque case d'un groupe de cases VIDES (donc jamais un chiffre de départ) un ou deux chiffres
/// « gardés ». Si la solution ne prenait dans ces cases que des chiffres gardés, on montre qu'un autre remplissage, dans ces
/// seules cases, laisse les mêmes chiffres dans chaque ligne, colonne et bloc : ce serait une seconde solution. Donc, si la
/// solution est unique, au moins un candidat non gardé (un « gardien ») est vrai. Jamais « exactement un ».
/// Le second remplissage doit respecter les règles du sudoku, pas nos notes : un candidat déjà retiré n'affaiblit rien.
/// `BouclesTests` vérifie le second remplissage par énumération.
extension CoachBoard {

    // MARK: - Boucle unique

    /// Boucle de 6 à 14 cases vides, qui ont toutes a ou b : ligne, colonne, ligne, colonne… jusqu'au départ. Chaque ligne,
    /// colonne et bloc en contient deux ou aucune, et ces deux cases sont à une distance impaire le long de la boucle.
    /// Preuve : avec a et b seulement, deux cases qui se suivent sont différentes, donc a et b alternent. Les deux cases
    /// d'une même zone, à distance impaire, portent l'une a, l'autre b. Échanger a et b partout laisse un a et un b dans
    /// chaque zone touchée. Avec une ou trois cases dans un bloc, l'échange y changerait un chiffre : la règle serait fausse.
    /// « Ligne puis colonne » n'est pas un choix : chaque case a une seule compagne sur sa ligne, et une sur sa colonne.
    /// Quatre cases : c'est le rectangle unique. Un seul ensemble de chiffres vaut partout : `guardianResult` suffit.
    /// Source : http://forum.enjoysudoku.com/between-uniqueness-and-bug-bug-lite-t3056.html
    func uniqueLoop() -> CoachStep? {
        guard uniqueness else { return nil }
        var best: (path: [Int], a: UInt8, b: UInt8, result: GuardianResult)?
        var limit = 14 // on garde la boucle la plus courte, et la première trouvée à longueur égale
        for pair in combinations(Array(UInt8(1)...9), 2) {
            let a = Sudoku.bit(pair[0]), b = Sudoku.bit(pair[1]), mask = a | b
            let pool = places[Int(pair[0])] | places[Int(pair[1])]
            guard pool.count >= 6 else { continue }
            var path: [Int] = [], roof: [Int] = [], lines = 0
            var boxCount = [Int](repeating: 0, count: 9), boxTurn = boxCount
            /// `ab` : les cases de rang pair peuvent recevoir a, les autres b. `ba` : l'inverse.
            func extend(_ x: Int, _ ab: Bool, _ ba: Bool) {
                let turn = path.count % 2, box = Sudoku.box(x)
                let ab = ab && cand[x] & (turn == 0 ? a : b) != 0, ba = ba && cand[x] & (turn == 0 ? b : a) != 0
                guard ab || ba, boxCount[box] < 2, boxCount[box] == 0 || boxTurn[box] != turn else { return }
                let isRoof = cand[x] & ~mask != 0
                if isRoof {
                    roof.append(x)
                    guard usefulRoof(roof, { _ in mask }) else { roof.removeLast(); return }
                }
                path.append(x)
                boxCount[box] += 1
                if boxCount[box] == 1 { boxTurn[box] = turn }
                defer {
                    path.removeLast()
                    boxCount[box] -= 1
                    if isRoof { roof.removeLast() }
                }
                if turn == 0 { // vers une autre case de la même ligne
                    guard path.count < limit else { return }
                    for y in (pool & CellSet.units[Sudoku.row(x)]).cells where y > path[0] && lines & 1 << (9 + Sudoku.col(y)) == 0 {
                        extend(y, ab, ba)
                    }
                } else if Sudoku.col(x) == Sudoku.col(path[0]) { // la boucle se referme
                    guard path.count >= 6, boxCount.allSatisfy({ $0 != 1 }), !roof.isEmpty else { return }
                    let cells = path.sorted()
                    for t in [1, 2, 4, 3] {
                        // Avec un seul chiffre en plus, le type 3 ne serait qu'un type 2 suivi d'un ensemble nu.
                        if t == 3, (union(roof) & ~mask).nonzeroBitCount == 1 { continue }
                        guard let g = guardianResult(cells, mask, types: t...t) else { continue }
                        best = (path, ab ? pair[0] : pair[1], ab ? pair[1] : pair[0], g)
                        limit = path.count - 2
                        return
                    }
                } else { // vers une ligne nouvelle, dans la même colonne
                    guard path.count + 2 <= limit else { return }
                    let column = 9 + Sudoku.col(x)
                    lines |= 1 << column
                    for y in (pool & CellSet.units[column]).cells where y > path[0] && y != x && lines & 1 << Sudoku.row(y) == 0 {
                        lines |= 1 << Sudoku.row(y)
                        extend(y, ab, ba)
                        lines &= ~(1 << Sudoku.row(y))
                    }
                    lines &= ~(1 << column)
                }
            }
            for s in pool.cells where limit >= 6 {
                lines = 1 << Sudoku.row(s)
                extend(s, true, true)
            }
        }
        return best.map { loopStep($0.path, $0.a, $0.b, $0.result) }
    }

    /// `a` : le chiffre que les cases de rang pair peuvent recevoir, `b` celui des autres.
    private func loopStep(_ path: [Int], _ a: UInt8, _ b: UInt8, _ g: GuardianResult) -> CoachStep {
        let mask = Sudoku.bit(a) | Sudoku.bit(b), outline = path + [path[0]], low = min(a, b), high = max(a, b)
        let one = path.indices.filter { $0 % 2 == 0 }.map { path[$0] }, two = path.indices.filter { $0 % 2 == 1 }.map { path[$0] }
        let on = refs(path, mask: mask), guards = refs(path.sorted(), mask: ~mask)
        var swap = [Say("On pourrait alors échanger le %1$@ et le %2$@ tout le long de la boucle, sans rien toucher d'autre. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible.", .digit(low), .digit(high))]
        if on.count < 2 * path.count {
            swap.append(Say("Des candidats manquent dans la boucle, mais cela n'y change rien : l'échange doit respecter les règles du sudoku, pas les candidats déjà retirés."))
        }
        let beats = [
            Beat(.look, Say("Suis la boucle %1$@. On passe d'une case à la suivante par la ligne, puis par la colonne, et ainsi de suite jusqu'au départ. Chaque case peut recevoir le %2$@ ou le %3$@.", .cells(path), .digit(low), .digit(high)),
                 paint: Paint(cells: path, on: on, path: outline)),
            Beat(.look, Say("Colorie les cases en alternant deux couleurs. Chaque ligne, chaque colonne et chaque bloc contient une case de chaque couleur, ou aucune case de la boucle."),
                 paint: Paint(cells: one, otherCells: two, path: outline)),
            Beat(.why, Say("Si la boucle ne recevait que le %1$@ et le %2$@, ces deux chiffres alterneraient. Chaque ligne, colonne ou bloc touché aurait donc un %1$@ et un %2$@.", .digit(low), .digit(high)),
                 paint: Paint(cells: one, otherCells: two, on: refs(one, mask: Sudoku.bit(a)), off: refs(two, mask: Sudoku.bit(b)), faded: guards, path: outline)),
            Beat(role: .why, lines: swap,
                 paint: Paint(cells: one, otherCells: two, on: refs(two, mask: Sudoku.bit(a)), off: refs(one, mask: Sudoku.bit(b)), faded: guards, path: outline)),
        ]
        return CoachStep(.uniqueLoop, eliminations: g.eliminations, beats: beats + guardianBeats(g, path.sorted(), { _ in mask }, outline: outline),
                         overview: Paint(units: g.units, cells: path, otherCells: g.otherCells, on: on, off: guards, path: outline))
    }

    // MARK: - Gardiens, avec deux chiffres gardés propres à chaque case

    /// Ce que ces cases gardiennes peuvent encore donner. Ajouter un gardien ne crée jamais de conclusion : une case unique,
    /// une exclusion commune, ou une zone commune (types 3 et 4, cinq chiffres au plus). Sert à couper la recherche.
    private func usefulRoof(_ roof: [Int], _ keep: (Int) -> UInt16) -> Bool {
        if roof.count == 1 { return true }
        let extra = roof.reduce(UInt16(0)) { $0 | (cand[$1] & ~keep($1)) }
        return (extra.nonzeroBitCount <= 5 && !CellSet(roof).commonUnits.isEmpty) || !excludedByAll(roof, keep).isEmpty
    }

    /// Les candidats que CHAQUE gardien exclut : le même chiffre dans une case qui les voit tous, ou un autre chiffre de la
    /// même case. Il faut donc que toutes les cases gardiennes, sauf peut-être celle qu'on vise, aient d pour seul gardien.
    private func excludedByAll(_ roof: [Int], _ keep: (Int) -> UInt16) -> [CandidateRef] {
        var out: [CandidateRef] = []
        for target in [nil] + roof.map({ Optional($0) }) {
            let others = roof.filter { $0 != target }
            guard let first = others.first else { continue }
            let extra = cand[first] & ~keep(first)
            guard extra.nonzeroBitCount == 1, others.allSatisfy({ cand[$0] & ~keep($0) == extra }) else { continue }
            let d = Sudoku.digits(extra)[0], seen = places[Int(d)] & CellSet(others).seenByAll
            if let target {
                if seen.contains(target), keep(target) & extra != 0 { out.append(CandidateRef(cell: target, digit: d)) }
            } else {
                out += refs(seen, d)
            }
        }
        return out
    }

    /// Même rôle que `guardianResult`, quand les chiffres gardés changent d'une case à l'autre. O = cases gardiennes,
    /// K(x) = chiffres gardés de la case x. Un gardien au moins est vrai, c'est-à-dire : une case de O ne prend pas un
    /// chiffre de son K. Rien d'autre n'est supposé.
    /// 1. O n'a qu'une case : elle ne prend aucun chiffre de son K.
    /// 2. Ce que chaque gardien exclut est faux. Avec des K différents, la case visée peut être une case de O : le chiffre
    ///    en plus d'une autre case peut être un chiffre gardé de celle-ci.
    /// 3. O dans une zone, E = tous les gardiens. Une case de O prend un chiffre de E. Avec k autres cases de la zone qui
    ///    n'ont, avec E, que k + 1 chiffres, ce sont k + 1 cases pour k + 1 chiffres : ils sont tous utilisés là.
    /// 4. O = {x, y}, a dans K(x) et dans K(y), et a sans autre place dans une zone commune. Si x prenait l'autre chiffre
    ///    de K(x), y prendrait a : toutes les cases auraient un chiffre gardé, ce qui est exclu. De même pour y. Les deux
    ///    paires n'ont pas besoin d'être égales.
    func guardianResult(_ cells: [Int], keep: (Int) -> UInt16) -> GuardianResult? {
        let roof = cells.filter { cand[$0] & ~keep($0) != 0 }
        guard let x = roof.first else { return nil }
        if roof.count == 1 {
            return GuardianResult(type: 1, eliminations: refs(roof, mask: keep(x)), why: [
                Say("Seule %1$@ peut éviter cela : elle prend forcément un de ses autres candidats, %2$@.", .cell(x), .digits(Sudoku.digits(cand[x] & ~keep(x))))])
        }
        let common = excludedByAll(roof, keep), extra = roof.reduce(UInt16(0)) { $0 | (cand[$1] & ~keep($1)) }
        if !common.isEmpty {
            if extra.nonzeroBitCount == 1 {
                return GuardianResult(type: 2, eliminations: common, why: [
                    Say("Pour l'éviter, au moins une de ces cases contient le %1$@ : %2$@. Une case qui les voit toutes ne peut donc pas l'avoir.", .digit(Sudoku.digits(extra)[0]), .cells(roof))])
            }
            // Plusieurs chiffres en plus : seules des cases gardiennes sont visées. Une phrase par candidat retiré.
            return GuardianResult(type: 2, eliminations: common, why: common.map { e in
                let others = roof.filter { $0 != e.cell }
                return others.count == 1
                    ? Say("Ou bien %1$@ prend un de ses candidats en plus, ou bien %2$@ prend le sien, le %3$@. Dans les deux cas, %1$@ ne contient pas le %3$@.", .cell(e.cell), .cell(others[0]), .digit(e.digit))
                    : Say("Ou bien %1$@ prend un de ses candidats en plus, ou bien une des cases %2$@ prend le sien, le %3$@. Elles voient toutes %1$@. Dans les deux cas, %1$@ ne contient pas le %3$@.", .cell(e.cell), .cells(others), .digit(e.digit))
            })
        }
        let zones = CellSet(roof).commonUnits
        if roof.count == 2 {
            let y = roof[1]
            for u in zones {
                for d in Sudoku.digits(keep(x) & keep(y)) where inUnit(u, d) == CellSet(roof) {
                    let p = keep(x) & ~Sudoku.bit(d), q = keep(y) & ~Sudoku.bit(d)
                    return GuardianResult(type: 4, eliminations: refs([x], mask: p) + refs([y], mask: q), why: [
                        Say("Dans %1$@, le %2$@ n'a de place qu'en %3$@ : une des deux le contient.", .unit(u), .digit(d), .cells(roof)),
                        Say("Si %1$@ prenait le %2$@, %3$@ prendrait le %4$@ : toutes les cases auraient un chiffre gardé, le cas impossible. De même, %3$@ ne peut pas prendre le %5$@.", .cell(x), .digit(Sudoku.digits(p)[0]), .cell(y), .digit(d), .digit(Sudoku.digits(q)[0]))
                    ], units: [u])
                }
            }
        }
        guard extra.nonzeroBitCount > 1 else { return nil } // un seul chiffre : type 2, puis ensemble nu
        for u in zones {
            let free = (empty & CellSet.units[u] - CellSet(roof)).cells
            for k in 1...4 where k < free.count {
                for combo in combinations(free, k) {
                    let all = extra | union(combo)
                    guard all.nonzeroBitCount == k + 1 else { continue }
                    let elim = refs(free.filter { !combo.contains($0) }, mask: all)
                    guard !elim.isEmpty else { continue }
                    return GuardianResult(type: 3, eliminations: elim, why: [
                        Say("Au moins une des cases %1$@ prend donc un des candidats en plus : %2$@. Traite-les comme une seule case qui n'aurait que ceux-là.", .cells(roof), .digits(Sudoku.digits(extra))),
                        Say("Avec %1$@, cela fait %2$@ cases pour les %2$@ chiffres %3$@ dans %4$@ : ils y sont tous utilisés, et les autres cases de la zone les perdent.", .cells(combo), .number(k + 1), .digits(Sudoku.digits(all)), .unit(u))
                    ], units: [u], otherCells: combo)
                }
            }
        }
        return nil
    }

    /// Un temps par phrase de `GuardianResult`. L'image montre les cases gardiennes, leurs candidats en plus, et ce qui tombe.
    private func guardianBeats(_ g: GuardianResult, _ cells: [Int], _ keep: (Int) -> UInt16, outline: [Int]) -> [Beat] {
        let roof = cells.filter { cand[$0] & ~keep($0) != 0 }, floor = cells.filter { !roof.contains($0) }
        let guards = roof.flatMap { refs([$0], mask: ~keep($0)) }
        let kept = roof.flatMap { refs([$0], mask: keep($0)) }
        return g.why.enumerated().map { i, line in
            let last = i == g.why.count - 1
            var p = Paint(units: g.units, cells: floor, otherCells: roof, off: guards, excluded: last ? g.eliminations : [], path: outline)
            if g.type == 2, g.why.count > 1 { p.excluded = [g.eliminations[i]] }
            if g.type == 3 {
                p.cells = last ? g.otherCells : floor
                if last { p.off += refs(g.otherCells, mask: Sudoku.allDigits) }
            }
            if g.type == 4 {
                let locked = kept.filter { !g.eliminations.contains($0) }
                p.cells = roof
                p.otherCells = last ? floor : []
                p.on = locked
                p.off = []
                p.faded = guards
            }
            p.off.removeAll { p.excluded.contains($0) }
            return Beat(.why, line, paint: p)
        }
    }

    // MARK: - BUG Lite

    /// Groupe de cases vides où l'on garde deux candidats par case, choisis pour que, dans chaque ligne, colonne et bloc, un
    /// chiffre gardé le soit dans deux cases du groupe exactement, ou dans aucune. Trois chiffres au moins.
    /// Preuve. Une zone contient k cases du groupe : 2k places pour des chiffres gardés, chacun en prend 2, donc il y a k
    /// chiffres gardés. Si chaque case prend un de ses deux chiffres, ces k cases d'une même zone sont toutes différentes et
    /// n'ont que k chiffres : chacun y est pris une fois exactement, par une de ses deux cases. Donnons à chaque case son
    /// AUTRE chiffre : dans la zone, chaque chiffre passe à l'autre de ses deux cases. Il y est donc encore une fois
    /// exactement, et rien ne change pour les cases hors du groupe : c'est une seconde solution.
    /// Domaine exact : cases vides ; la règle « deux ou aucune » vaut pour les 27 zones, blocs compris ; on compte les
    /// chiffres GARDÉS dans les cases du groupe, pas les candidats de la zone. Le groupe n'a pas besoin d'être fermé sur les
    /// candidats de la zone : d'autres cases peuvent avoir les mêmes chiffres. Le compte se fait sur le choix des paires : une
    /// même case peut avoir plusieurs choix, donc plusieurs motifs. Limite de recherche : douze cases, la taille d'un exemple publié.
    /// Source : http://forum.enjoysudoku.com/between-uniqueness-and-bug-bug-lite-t3056.html (règle), preuve écrite ici.
    func bugLite() -> CoachStep? {
        guard uniqueness else { return nil }
        var pair = [UInt16](repeating: 0, count: 81), count = [Int8](repeating: 0, count: 270)
        var group: [Int] = [], roof: [Int] = [], used = CellSet()
        var limit = 12 // on garde le plus petit groupe, et le premier trouvé à taille égale
        var best: (cells: [Int], pair: [UInt16], result: GuardianResult)?

        func add(_ x: Int, _ m: UInt16, then next: () -> Void) {
            let digits = Sudoku.digits(m), zones = Sudoku.unitsOfCell[x]
            for d in digits { for u in zones where count[u * 10 + Int(d)] == 2 { return } }
            let isRoof = cand[x] & ~m != 0
            pair[x] = m
            if isRoof {
                roof.append(x)
                guard usefulRoof(roof, { pair[$0] }) else { roof.removeLast(); pair[x] = 0; return }
            }
            for d in digits { for u in zones { count[u * 10 + Int(d)] += 1 } }
            group.append(x)
            used.insert(x)
            next()
            used = used - CellSet([x])
            group.removeLast()
            for d in digits { for u in zones { count[u * 10 + Int(d)] -= 1 } }
            if isRoof { roof.removeLast() }
            pair[x] = 0
        }
        func grow() {
            // Les chiffres gardés une seule fois dans une zone : il leur faut une seconde case. On traite celui qui a le
            // moins de choix. Une case ajoutée en règle six au plus (deux chiffres, trois zones).
            var missing = 0, fewest = 99, digit: UInt8 = 0, room = CellSet()
            for x in group {
                for d in Sudoku.digits(pair[x]) {
                    for u in Sudoku.unitsOfCell[x] where count[u * 10 + Int(d)] == 1 {
                        missing += 1
                        let spots = above & inUnit(u, d) - used
                        let n = spots.count
                        if n == 0 { return }
                        if n < fewest { fewest = n; digit = d; room = spots }
                    }
                }
            }
            if missing == 0 { return finish() }
            guard group.count + (missing + 5) / 6 <= limit else { return }
            for x in room.cells {
                for e in Sudoku.digits(cand[x] & ~Sudoku.bit(digit)) { add(x, Sudoku.bit(digit) | Sudoku.bit(e), then: grow) }
            }
        }
        func finish() {
            let digits = group.reduce(UInt16(0)) { $0 | pair[$1] }.nonzeroBitCount, cells = group.sorted()
            guard !roof.isEmpty, digits >= 3, !isExtendedRectangle(cells, digits), !mateFilling(cells, { pair[$0] }).isEmpty,
                  let g = guardianResult(cells, keep: { pair[$0] }) else { return }
            best = (cells, pair, g)
            limit = cells.count - 1
        }
        var above = CellSet()
        for s in empty.cells {
            above = empty & CellSet(Array(s..<81))
            for p in combinations(Sudoku.digits(cand[s]), 2) { add(s, Sudoku.bit(p[0]) | Sudoku.bit(p[1]), then: grow) }
        }
        guard let best else { return nil }
        let cells = best.cells, keep = { (x: Int) in best.pair[x] }, g = best.result
        let pairs = cells.flatMap { refs([$0], mask: keep($0)) }, guards = cells.flatMap { refs([$0], mask: ~keep($0)) }
        // La zone qui montre le mieux la règle : le plus de cases du groupe.
        let sizes = CellSet.units.map { ($0 & CellSet(cells)).count }, zone = sizes.firstIndex(of: sizes.max()!)!
        let inside = cells.filter { CellSet.units[zone].contains($0) }
        let beats = [
            Beat(.look, Say("Regarde les cases %1$@. Garde deux candidats dans chacune, ceux que l'image colorie. Il y a des candidats en plus en %2$@ : mets-les de côté.", .cells(cells), .cells(cells.filter { cand[$0] & ~keep($0) != 0 })),
                 paint: Paint(cells: cells, on: pairs, faded: guards)),
            Beat(.look, Say("Dans chaque ligne, chaque colonne et chaque bloc, un chiffre gardé l'est dans deux de ces cases, ou dans aucune. Par exemple, dans %1$@, %2$@ gardent les chiffres %3$@ : chacun y est deux fois.", .unit(zone), .cells(inside), .digits(Sudoku.digits(inside.reduce(0) { $0 | keep($1) }))),
                 paint: Paint(units: [zone], cells: inside, otherCells: cells.filter { !inside.contains($0) }, on: inside.flatMap { refs([$0], mask: keep($0)) }, off: cells.filter { !inside.contains($0) }.flatMap { refs([$0], mask: keep($0)) }, faded: guards)),
        ]
        return CoachStep(.bugLite, eliminations: g.eliminations, beats: beats + mateBeats(cells, keep) + guardianBeats(g, cells, keep, outline: []),
                         overview: Paint(units: g.units, cells: cells, otherCells: g.otherCells, on: pairs, off: guards))
    }

    /// Deux rangées face à face dans une même bande, avec autant de chiffres que de colonnes : c'est un rectangle étendu,
    /// déjà cherché avec les mêmes chiffres dans toutes ses cases, ce qui laisse moins de gardiens.
    private func isExtendedRectangle(_ cells: [Int], _ digits: Int) -> Bool {
        guard 2 * digits == cells.count else { return false }
        return [Sudoku.row, Sudoku.col].contains { line in
            let lines = Set(cells.map(line))
            return lines.count == 2 && Set(lines.map { $0 / 3 }).count == 1
        }
    }

    /// Un remplissage du groupe par ses chiffres gardés, d'après les règles du sudoku, ou rien s'il n'en existe pas : le motif
    /// ne menacerait alors aucune seconde solution. Le chiffre d'une case fixe celui de toutes les cases reliées, et l'autre
    /// départ donne l'échange : un seul essai par morceau suffit.
    private func mateFilling(_ cells: [Int], _ keep: (Int) -> UInt16) -> [CandidateRef] {
        var value = [UInt16](repeating: 0, count: 81)
        for start in cells where value[start] == 0 {
            value[start] = keep(start) & ~(keep(start) - 1)
            var line = [start], i = 0
            while i < line.count {
                let x = line[i]
                i += 1
                for y in cells where y != x && Sudoku.sees(x, y) {
                    let shared = keep(x) & keep(y)
                    if shared == 0 { continue }
                    // Un chiffre partagé dans une zone n'y a que ces deux cases : vrai dans une, faux dans l'autre.
                    let v = shared & value[x] != 0 ? keep(y) & ~value[x] : shared & keep(y)
                    if value[y] == 0 { value[y] = v; line.append(y) } else if value[y] & v == 0 { return [] }
                }
            }
        }
        return cells.map { CandidateRef(cell: $0, digit: Sudoku.digits(value[$0])[0]) }
    }

    /// Le cas impossible, puis l'échange qui le rend impossible.
    private func mateBeats(_ cells: [Int], _ keep: (Int) -> UInt16) -> [Beat] {
        let pairs = cells.flatMap { refs([$0], mask: keep($0)) }, guards = cells.flatMap { refs([$0], mask: ~keep($0)) }
        let one = mateFilling(cells, keep), two = pairs.filter { !one.contains($0) }
        return [
            Beat(.why, Say("Suppose que chaque case prenne un de ses deux chiffres gardés. Chaque ligne, colonne ou bloc touché a alors autant de cases que de chiffres gardés : chacun y est pris une seule fois."),
                 paint: one.isEmpty ? Paint(cells: cells, on: pairs, faded: guards) : Paint(cells: cells, on: one, faded: two + guards)),
            // BUG+n : il arrive qu'aucun remplissage n'existe. La même preuve le couvre, mais « deux solutions » serait trompeur.
            one.isEmpty
                ? Beat(.why, Say("On pourrait donner à chaque case son autre chiffre gardé : chaque ligne, colonne et bloc aurait encore les mêmes chiffres. Une telle grille n'a donc aucune solution, ou en a au moins deux. La nôtre en a exactement une : ce cas est impossible."),
                       paint: Paint(cells: cells, on: pairs, faded: guards))
                : Beat(.why, Say("On pourrait donner à chaque case son autre chiffre gardé : chaque ligne, colonne et bloc aurait encore les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible."),
                       paint: Paint(cells: cells, off: two, faded: one + guards)),
        ]
    }

    // MARK: - BUG+n

    /// BUG+n : la règle du BUG Lite, pour TOUTES les cases vides. Une à six cases ont plus de deux candidats.
    /// Preuve : celle du BUG Lite, avec toutes les cases vides pour groupe. Dans une zone, k cases vides et k chiffres gardés,
    /// pris parmi les k chiffres qui manquent : ce sont donc tous ceux qui manquent, chacun à deux places. La formule courante
    /// (« deux candidats par case, chaque chiffre deux fois par zone ») est ce cas ; elle ne dit rien si on ne vérifie que les
    /// lignes et les colonnes, ou si une case n'a qu'un candidat. Une seule case à trois candidats : `bugPlusOne`.
    /// Le choix des candidats gardés n'est pas toujours unique : on les essaie dans l'ordre, le premier utile est rendu.
    /// Source : http://forum.enjoysudoku.com/the-bug-bivalue-universal-grave-principle-t2352.html
    func bugPlusN() -> CoachStep? {
        guard uniqueness else { return nil }
        let extra = empty.count - bivalue.count
        guard (1...6).contains(extra) else { return nil }
        let roof = empty.cells.filter { cand[$0].nonzeroBitCount != 2 }
        guard roof.allSatisfy({ cand[$0].nonzeroBitCount > 2 }), extra > 1 || cand[roof[0]].nonzeroBitCount > 3 else { return nil }
        var count = [Int](repeating: 0, count: 270), pair = cand
        func add(_ x: Int, _ m: UInt16, _ n: Int) -> Bool {
            var fits = true
            for d in Sudoku.digits(m) { for u in Sudoku.unitsOfCell[x] { count[u * 10 + Int(d)] += n; if count[u * 10 + Int(d)] > 2 { fits = false } } }
            return fits
        }
        for x in bivalue { guard add(x, cand[x], 1) else { return nil } }
        let cells = empty.cells
        func choose(_ i: Int) -> GuardianResult? {
            if i == roof.count { return count.contains(1) ? nil : guardianResult(cells, keep: { pair[$0] }) }
            let x = roof[i]
            for p in combinations(Sudoku.digits(cand[x]), 2) {
                pair[x] = Sudoku.bit(p[0]) | Sudoku.bit(p[1])
                let fits = add(x, pair[x], 1)
                if fits, let g = choose(i + 1) { return g }
                _ = add(x, Sudoku.bit(p[0]) | Sudoku.bit(p[1]), -1)
            }
            return nil
        }
        guard let g = choose(0) else { return nil }
        let keep = { (x: Int) in pair[x] }
        let pairs = cells.flatMap { refs([$0], mask: keep($0)) }, guards = cells.flatMap { refs([$0], mask: ~keep($0)) }
        let first = roof.count == 1
            ? Say("Toutes les cases vides ont exactement deux candidats, sauf %1$@. Garde aussi deux candidats dans cette case, et mets de côté les candidats en plus : %2$@.", .cell(roof[0]), .digits(Sudoku.digits(cand[roof[0]] & ~pair[roof[0]])))
            : Say("Toutes les cases vides ont exactement deux candidats, sauf %1$@. Garde aussi deux candidats dans chacune de ces %2$@ cases, et mets de côté les candidats en plus.", .cells(roof), .number(roof.count))
        let beats = [
            Beat(.look, first, paint: Paint(cells: roof, otherCells: bivalue, on: roof.flatMap { refs([$0], mask: keep($0)) }, faded: guards)),
            Beat(.look, Say("Compte les candidats gardés. Dans chaque ligne, chaque colonne et chaque bloc, chaque chiffre qui manque a exactement deux places."),
                 paint: Paint(cells: cells, on: pairs, faded: guards)),
        ]
        return CoachStep(.bugPlusN, eliminations: g.eliminations, beats: beats + mateBeats(cells, keep) + guardianBeats(g, cells, keep, outline: []),
                         overview: Paint(units: g.units, cells: roof, otherCells: g.otherCells, on: roof.flatMap { refs([$0], mask: keep($0)) }, off: guards))
    }
}

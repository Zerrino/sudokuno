/// Lot Impossibles : motifs impossibles à trois chiffres et à quatre chiffres.
///
/// T : trois ou quatre chiffres. Des cases vides, toutes sans autre candidat que T, sauf une ou deux (les gardiennes). Si ces
/// cases ne peuvent pas être toutes remplies avec T, une gardienne au moins prend un candidat hors de T. L'unicité ne sert
/// pas. Les cas qui ont déjà un nom sont écartés : deux chiffres seulement (oddagone), cases d'un tridagone, et moins de huit
/// cases (ailes, ensembles nus et presque verrouillés).
///
/// Aucune liste de motifs : la recherche trouve les cases, puis `PatternProof` écrit la preuve, chiffre par chiffre. Un motif
/// dont la preuve demande plus de trois essais n'est pas montré. `ImpossiblesTests` refait chaque preuve par énumération.
/// Sources : http://forum.enjoysudoku.com/chromatic-patterns-t39885.html (trois chiffres),
/// http://forum.enjoysudoku.com/september-2-2019-t36474.html (« incompatible quads », quatre chiffres).
extension CoachBoard {
    /// Le motif à k chiffres dont la preuve est la plus courte.
    func impossiblePattern(_ k: Int) -> CoachStep? {
        var best: (proof: PatternProof.Outcome, mask: UInt16, result: GuardianResult)?
        let named = k == 3 ? tridagons(limit: 4).map { CellSet($0.cells) } : []
        for digits in combinations(Array(UInt8(1)...9), k) {
            let mask = digits.reduce(UInt16(0)) { $0 | Sudoku.bit($1) }
            impossibleCells(mask) { filler, floor, roof in
                // On ôte chaque case dont on peut se passer : le motif restant est minimal, et la preuve le lit en entier.
                var cells = floor | CellSet(roof)
                for c in floor.cells + roof where !filler.fill(cells - CellSet([c])) { cells = cells - CellSet([c]) }
                guard cells.count >= 8, union(cells.cells) & mask == mask,
                      !named.contains(where: { cells.isSubset(of: $0) }),
                      guardianResult(cells.cells, mask) != nil,
                      let proof = PatternProof(cells, filler.digits, mask).shortest(below: best?.proof.count ?? Self.longestProof),
                      let result = guardianResult(proof.cells, mask) else { return }
                best = (proof, mask, result)
            }
        }
        return best.map { patternStep($0.proof, $0.mask, $0.result) }
    }

    /// Une preuve a moins de temps que cela : au-delà, on ne la suit plus.
    static let longestProof = 25

    private func patternStep(_ proof: PatternProof.Outcome, _ mask: UInt16, _ g: GuardianResult) -> CoachStep {
        let cells = proof.cells, digits = Sudoku.digits(mask), roof = cells.filter { cand[$0] & ~mask != 0 }, floor = cells.filter { !roof.contains($0) }
        let on = refs(cells, mask: mask), guards = refs(roof, mask: ~mask)
        let beats = [
            Beat(.look, Say("Regarde ces %1$@ cases : %2$@. Leurs seuls candidats sont %3$@, sauf en %4$@, où il y a des candidats en plus (en bleu).", .number(cells.count), .cells(cells), .digits(digits), .cells(roof)),
                 paint: Paint(cells: floor, otherCells: roof, on: on, off: guards)),
            Beat(.why, Say("Suppose qu'aucun candidat en plus ne soit vrai. Chaque case prendrait alors un des chiffres %1$@. Essaie de les remplir toutes : tu vas arriver à une impossibilité.", .digits(digits)),
                 paint: Paint(cells: cells, on: on, faded: guards)),
        ] + proof.beats(self) + [
            Beat(.why, Say("Ces cases ne peuvent donc pas se remplir avec les seuls chiffres %1$@. Au moins un des candidats en plus est vrai.", .digits(digits)),
                 paint: Paint(cells: floor, otherCells: roof, off: guards)),
        ] + guardianBeats(g, cells, { _ in mask }, outline: [])
        return CoachStep(digits.count == 3 ? .threeDigitPattern : .fourDigitPattern, eliminations: g.eliminations, beats: beats,
                         overview: Paint(units: g.units, cells: cells, otherCells: g.otherCells, on: on, off: guards))
    }

    /// Des gardiens dans ces cases peuvent-ils encore donner une conclusion ? Ajouter une case n'en crée jamais : la coupe est
    /// sûre. Une case ; un seul chiffre en plus, vu par toutes ; ou une zone commune (deux cases, ou cinq chiffres au plus).
    private func mayConclude(_ roof: [Int], _ mask: UInt16) -> Bool {
        if roof.count == 1 { return true }
        let extra = union(roof) & ~mask
        if extra.nonzeroBitCount == 1, !(places[Int(Sudoku.digits(extra)[0])] & CellSet(roof).seenByAll).isEmpty { return true }
        return (roof.count == 2 || extra.nonzeroBitCount <= 5) && !CellSet(roof).commonUnits.isEmpty
    }

    /// Les choix de cases gardiennes, `limit` au plus, qui rendent impossible le remplissage des cases sans autre candidat.
    /// Méthode : on remplit les cases retenues, puis autant d'autres que possible. Un motif impossible contient forcément une
    /// case que ce remplissage laisse vide, sinon le remplissage lui conviendrait : on n'essaie que celles-là.
    func impossibleCells(_ mask: UInt16, limit: Int = 2, _ visit: (_ filler: PatternFiller, _ floor: CellSet, _ roof: [Int]) -> Void) {
        var digits = [UInt16](repeating: 0, count: 81), floor = CellSet(), pool = CellSet()
        for c in empty.cells where cand[c] & mask != 0 {
            digits[c] = cand[c] & mask
            if cand[c] & ~mask == 0 { floor.insert(c) } else { pool.insert(c) }
        }
        // Une case qui a plus de chiffres que de voisines dans le motif se remplit toujours, en dernier : on l'ôte.
        var moved = true
        while moved {
            moved = false
            for x in (floor | pool).cells {
                let isRoof = pool.contains(x)
                var sure = 0, maybe = 0
                for y in (CellSet.peers[x] & (floor | pool)).cells where digits[y] & digits[x] != 0 {
                    if floor.contains(y) { sure += 1 } else { maybe += 1 }
                }
                guard sure + min(maybe, limit - (isRoof ? 1 : 0)) < digits[x].nonzeroBitCount else { continue }
                if isRoof { pool = pool - CellSet([x]) } else { floor = floor - CellSet([x]) }
                moved = true
            }
        }
        guard !floor.isEmpty, !pool.isEmpty else { return }
        let filler = PatternFiller(digits)
        var known: [CellSet] = [] // cases remplies ensemble
        func filled(_ cells: CellSet) -> CellSet? {
            if let k = known.last(where: { cells.isSubset(of: $0) }) { return k }
            guard filler.fill(cells) else { return nil }
            var value = filler.value, set = cells
            for y in (pool - cells).cells {
                var left = digits[y]
                for z in (CellSet.peers[y] & set).cells { left &= ~value[z] }
                if left != 0 { value[y] = left & (~left &+ 1); set.insert(y) }
            }
            known.append(set)
            return set
        }
        guard filled(floor) != nil else { return }
        func grow(_ roof: [Int], _ open: CellSet) {
            guard let done = filled(floor | CellSet(roof)) else { return visit(filler, floor, roof) }
            guard roof.count < limit else { return }
            var open = open
            for y in (open - done).cells {
                open = open - CellSet([y])
                if mayConclude(roof + [y], mask) { grow(roof + [y], open) }
            }
        }
        grow([], pool)
    }
}

/// Remplit des cases, chacune avec un de ses `digits`, sans deux fois le même chiffre dans une zone.
final class PatternFiller {
    let digits: [UInt16]
    private(set) var value = [UInt16](repeating: 0, count: 81)
    private let stack: UnsafeMutablePointer<UInt16>

    init(_ digits: [UInt16]) {
        self.digits = digits
        stack = .allocate(capacity: 82 * 81)
        stack.initialize(repeating: 0, count: 82 * 81)
    }
    deinit { stack.deallocate() }

    /// Vrai si toutes ces cases se remplissent ensemble ; `value` donne alors le chiffre de chacune. Tous les cas sont essayés.
    func fill(_ cells: CellSet) -> Bool {
        for c in 0..<81 { stack[c] = digits[c]; value[c] = 0 }
        return go(cells, 0)
    }

    private func go(_ open: CellSet, _ depth: Int) -> Bool {
        if open.isEmpty { return true }
        let now = stack + depth * 81, next = now + 81
        var best = -1, fewest = 99
        for part in 0..<2 where fewest > 1 {
            var m = part == 0 ? open.lo : open.hi
            while m != 0 {
                let c = m.trailingZeroBitCount + part * 64
                m &= m - 1
                if now[c].nonzeroBitCount < fewest { fewest = now[c].nonzeroBitCount; best = c }
            }
        }
        if fewest == 0 { return false }
        let rest = open - CellSet([best]), seen = rest & CellSet.peers[best]
        var left = now[best]
        while left != 0 {
            let bit = left & (~left &+ 1)
            left &= ~bit
            next.update(from: now, count: 81)
            var fits = true
            for part in 0..<2 {
                var m = part == 0 ? seen.lo : seen.hi
                while m != 0 {
                    let c = m.trailingZeroBitCount + part * 64
                    m &= m - 1
                    next[c] &= ~bit
                    if next[c] == 0 { fits = false; m = 0 }
                }
            }
            if fits, go(rest, depth + 1) { value[best] = bit; return true }
        }
        return false
    }
}

/// La preuve qu'on ne peut pas remplir les cases d'un motif, comme on la ferait au crayon : un chiffre à la fois, forcé, et
/// trois essais au plus. Quatre raisons de poser un chiffre :
/// - rôle : des chiffres possibles dans exactement les mêmes cases du motif, et pas encore posés, sont interchangeables. Un
///   remplissage où la case prend l'un en donne un autre où elle prend l'autre : il suffit d'essayer le premier ;
/// - seul : la case n'a plus qu'un chiffre ;
/// - zone : k cases du motif dans une zone, pour k chiffres : elles les prennent tous, et ce chiffre n'y a plus qu'une place ;
/// - essai : tous les chiffres qui restent à la case sont essayés l'un après l'autre.
/// Fin d'un essai : une case sans chiffre, ou une zone de k cases où un chiffre n'a plus de place.
struct PatternProof {
    enum Reason: Equatable {
        case role([UInt8]), only, zone(Int)
        /// `first` : premier essai de la case. `same` : chiffres dont l'essai serait identique.
        case attempt(options: [UInt8], first: Bool, same: [UInt8])
    }
    struct Move { let cell: Int; let digit: UInt8; let reason: Reason; let premises: [Int] }
    enum End: Equatable { case cell(Int), zone(Int, UInt8) }
    /// Un essai, du début à sa contradiction. `from` : premier coup qui n'était pas déjà dans l'essai précédent.
    struct Line { let moves: [Move]; let from: Int; let end: End }
    struct Outcome {
        let cells: [Int], lines: [Line], mask: UInt16
        var count: Int { lines.reduce(0) { $0 + $1.moves.count - $1.from + 1 } }
    }
    private indirect enum Tree { case end, split(Int, [(UInt16, Tree)]) }
    private enum Next { case end(End), move(Int, UInt16, Reason), none }
    /// Par chiffre du motif (rang 0 à 3) : les cases sans chiffre où il reste possible, et celles qui l'ont pris.
    private struct State {
        var can = InlineArray<4, CellSet>(repeating: CellSet()), got = InlineArray<4, CellSet>(repeating: CellSet())
        var open: CellSet, used: UInt16 = 0, steps = 0
    }

    let cells: CellSet, digits: [UInt16], mask: UInt16
    private let bits: [UInt16]
    /// Les zones où le motif a k cases.
    private let zones: [(unit: Int, cells: CellSet)]
    /// Pour chaque chiffre (0…8), ceux qui sont possibles dans exactement les mêmes cases, lui compris.
    private let twins: [UInt16]

    init(_ cells: CellSet, _ digits: [UInt16], _ mask: UInt16) {
        self.cells = cells
        self.digits = digits
        self.mask = mask
        let list = cells.cells
        bits = Sudoku.digits(mask).map { Sudoku.bit($0) }
        zones = CellSet.units.indices.filter { (CellSet.units[$0] & cells).count == mask.nonzeroBitCount }.map { ($0, CellSet.units[$0] & cells) }
        let spots = (0..<9).map { d in list.filter { digits[$0] >> UInt16(d) & 1 == 1 } }
        twins = (0..<9).map { a in (0..<9).reduce(UInt16(0)) { spots[a] == spots[$1] && !spots[a].isEmpty ? $0 | 1 << UInt16($1) : $0 } }
    }

    // MARK: Recherche

    private var start: State {
        var s = State(open: cells)
        for c in cells.cells { for i in bits.indices where digits[c] & bits[i] != 0 { s.can[i].insert(c) } }
        return s
    }

    /// Les chiffres qui restent à une case.
    private func left(_ s: State, _ c: Int) -> UInt16 { bits.indices.reduce(0) { s.can[$1].contains(c) ? $0 | bits[$1] : $0 } }

    private func put(_ s: inout State, _ c: Int, _ bit: UInt16) {
        let here = CellSet([c])
        for i in bits.indices {
            s.can[i] = s.can[i] - here
            if bits[i] == bit { s.can[i] = s.can[i] - CellSet.peers[c]; s.got[i].insert(c) }
        }
        s.open = s.open - here
        s.used |= bit
        s.steps += 1
    }

    private func next(_ s: State) -> Next {
        var once = CellSet(), twice = CellSet(), move: Next = .none, found = false
        for i in bits.indices { twice = twice | (once & s.can[i]); once = once | s.can[i] }
        let dead = s.open - once, single = once - twice
        if !dead.isEmpty { return .end(.cell(dead.first)) }
        if !single.isEmpty { move = .move(single.first, left(s, single.first), .only); found = true }
        for z in zones {
            for i in bits.indices where (s.got[i] & z.cells).isEmpty {
                let spots = s.can[i] & z.cells
                if spots.isEmpty { return .end(.zone(z.unit, Sudoku.digits(bits[i])[0])) }
                if !found, spots.count == 1 { move = .move(spots.first, bits[i], .zone(z.unit)); found = true }
            }
        }
        return move
    }

    /// Pose tout ce qui est forcé. Faux si une contradiction apparaît.
    private func run(_ s: inout State) -> Bool {
        while true {
            switch next(s) {
            case .end: return false
            case .none: return true
            case .move(let c, let bit, _): put(&s, c, bit)
            }
        }
    }

    private func same(_ bit: UInt16, _ used: UInt16) -> UInt16 { used & bit != 0 ? bit : twins[bit.trailingZeroBitCount] & ~used }

    /// Les chiffres à essayer dans la case : un seul par groupe de chiffres interchangeables.
    private func choices(_ s: State, _ c: Int) -> [UInt16] {
        var out: [UInt16] = [], m = left(s, c)
        while m != 0 {
            let bit = m & (~m &+ 1)
            out.append(bit)
            m &= ~same(bit, s.used)
        }
        return out
    }

    private func split(_ s: State, _ leaves: Int) -> (tree: Tree, leaves: Int, steps: Int)? {
        guard leaves >= 2 else { return nil }
        var best: (tree: Tree, leaves: Int, steps: Int)?
        for c in s.open.cells {
            let options = choices(s, c)
            guard options.count >= 2, options.count <= leaves else { continue }
            var spent = 0, steps = 0, trees: [Tree] = [], open: [(Int, State)] = []
            for (i, bit) in options.enumerated() {
                var t = s
                t.steps = 0
                put(&t, c, bit)
                if run(&t) { open.append((i, t)) } else { spent += 1; steps += t.steps }
                trees.append(.end)
            }
            var fits = true
            for (n, (i, t)) in open.enumerated() {
                guard let r = split(t, leaves - spent - (open.count - 1 - n)) else { fits = false; break }
                spent += r.leaves
                steps += t.steps + r.steps
                trees[i] = r.tree
            }
            guard fits, spent < (best?.leaves ?? 99) || (spent == best!.leaves && steps < best!.steps) else { continue }
            best = (.split(c, Array(zip(options, trees))), spent, steps)
        }
        return best
    }

    /// La preuve la plus courte, si elle tient en trois essais et en moins de `below` temps.
    func shortest(below: Int) -> Outcome? {
        // Chiffres interchangeables : on remplit d'abord une zone, ou une case et ses voisines.
        let starts = [[]] + (zones.isEmpty ? cells.cells.map { [$0] + (CellSet.peers[$0] & cells).cells } : zones.map(\.cells.cells))
        var ready: [(State, [(Int, UInt16)])] = [], best: Outcome?
        func keep(_ picks: [(Int, UInt16)], _ tree: Tree) {
            let o = write(picks, tree)
            if o.count < best?.count ?? below { best = o }
        }
        for cells in starts {
            var s = start, picks: [(Int, UInt16)] = []
            for c in cells where left(s, c).nonzeroBitCount > 1 {
                let options = choices(s, c)
                if options.count == 1 { picks.append((c, options[0])); put(&s, c, options[0]) }
            }
            if run(&s) { ready.append((s, picks)) } else { keep(picks, .end) }
        }
        for leaves in 2...3 where best == nil {
            for (s, picks) in ready { if let r = split(s, leaves) { keep(picks, r.tree) } }
        }
        return best
    }

    // MARK: Écriture

    /// Ce qu'une partie de la preuve utilise : des coups posés AVANT elle, des cases, et ses essais (coups posés pendant elle).
    private struct Part { var needed: Set<Int>; var cells: CellSet; var lines: [(path: [Move], used: Set<Int>, end: End)] }

    /// Refait la preuve en notant ce dont chaque coup dépend, et ne garde que ce qui sert.
    private func write(_ picks: [(Int, UInt16)], _ tree: Tree) -> Outcome {
        var moves: [Move] = []
        func apply(_ s: inout State, _ cause: inout [Int], _ m: Move) {
            let bit = Sudoku.bit(m.digit)
            for d in Sudoku.digits(left(s, m.cell)) where d != m.digit { cause[m.cell * 9 + Int(d) - 1] = moves.count }
            for p in (CellSet.peers[m.cell] & s.open).cells where left(s, p) & bit != 0 { cause[p * 9 + Int(m.digit) - 1] = moves.count }
            put(&s, m.cell, bit)
            moves.append(m)
        }
        /// Les coups qui ont ôté à la case ses chiffres, sauf `keep`.
        func lost(_ cause: [Int], _ c: Int, except keep: UInt16) -> [Int] {
            Sudoku.digits(digits[c] & ~keep).map { cause[c * 9 + Int($0) - 1] }.filter { $0 >= 0 }
        }
        /// Les coups qui ont ôté le chiffre aux cases de la zone, sauf `keep`.
        func gone(_ cause: [Int], _ u: Int, _ d: UInt8, except keep: Int) -> [Int] {
            inZone(u).cells.filter { $0 != keep && digits[$0] & Sudoku.bit(d) != 0 }.map { cause[$0 * 9 + Int(d) - 1] }.filter { $0 >= 0 }
        }
        func inZone(_ u: Int) -> CellSet { zones.first { $0.unit == u }!.cells }
        /// Remonte aux raisons des coups de rang `from` et plus, et les range dans chaque essai.
        func close(_ part: Part, from: Int) -> Part {
            var part = part, own = Set<Int>()
            for i in stride(from: moves.count - 1, through: from, by: -1) where part.needed.remove(i) != nil {
                own.insert(i)
                part.needed.formUnion(moves[i].premises)
                part.cells.insert(moves[i].cell)
                if case .zone(let u) = moves[i].reason { part.cells = part.cells | inZone(u) }
            }
            for n in part.lines.indices { part.lines[n].used.formUnion(own) }
            return part
        }
        func prove(_ given: State, _ before: [Int], _ tree: Tree) -> Part {
            var s = given, cause = before
            let from = moves.count
            defer { moves.removeSubrange(from...) }
            while case .move(let c, let bit, let reason) = next(s) {
                let d = Sudoku.digits(bit)[0]
                let premises = if case .zone(let u) = reason { gone(cause, u, d, except: c) } else { lost(cause, c, except: bit) }
                apply(&s, &cause, Move(cell: c, digit: d, reason: reason, premises: premises))
            }
            if case .end(let end) = next(s) {
                let part = switch end {
                case .cell(let c): Part(needed: Set(lost(cause, c, except: 0)), cells: CellSet([c]), lines: [(moves, [], end)])
                case .zone(let u, let d): Part(needed: Set(gone(cause, u, d, except: -1)), cells: inZone(u), lines: [(moves, [], end)])
                }
                return close(part, from: from)
            }
            guard case .split(let c, let branches) = tree else { preconditionFailure("preuve incomplète") }
            var whole = Part(needed: Set(lost(cause, c, except: left(s, c))), cells: CellSet([c]), lines: [])
            let options = Sudoku.digits(left(s, c)), here = moves.count
            for (i, (bit, sub)) in branches.enumerated() {
                var t = s, k = cause
                let reason = Reason.attempt(options: options, first: i == 0, same: Sudoku.digits(same(bit, s.used) & left(s, c)))
                apply(&t, &k, Move(cell: c, digit: Sudoku.digits(bit)[0], reason: reason, premises: []))
                var part = prove(t, k, sub)
                moves.removeLast()
                // L'essai sert toujours : sinon une preuve avec moins d'essais existerait, et elle passe avant.
                part.needed.remove(here)
                for n in part.lines.indices { part.lines[n].used.insert(here) }
                whole.needed.formUnion(part.needed)
                whole.cells = whole.cells | part.cells
                whole.lines += part.lines
            }
            return close(whole, from: from)
        }

        var s = start, cause = [Int](repeating: -1, count: 729)
        for (c, bit) in picks {
            apply(&s, &cause, Move(cell: c, digit: Sudoku.digits(bit)[0], reason: .role(Sudoku.digits(same(bit, s.used) & left(s, c))), premises: lost(cause, c, except: left(s, c))))
        }
        let whole = close(prove(s, cause, tree), from: 0)
        var lines: [Line] = []
        for l in whole.lines {
            let kept = l.used.sorted().map { l.path[$0] }
            let shared = lines.last.map { zip($0.moves, kept).prefix { $0.cell == $1.cell && $0.digit == $1.digit }.count } ?? 0
            lines.append(Line(moves: kept, from: shared, end: l.end))
        }
        return Outcome(cells: whole.cells.cells, lines: lines, mask: mask)
    }
}

extension PatternProof.Outcome {
    /// Un temps par chiffre posé, avec la grille du moment.
    func beats(_ board: CoachBoard) -> [Beat] {
        let guards = board.refs(cells, mask: ~mask), k = mask.nonzeroBitCount
        var out: [Beat] = []
        for line in lines {
            for (i, m) in line.moves.enumerated() where i >= line.from {
                let done = line.moves[...i].map { CandidateRef(cell: $0.cell, digit: $0.digit) }
                var paint = Paint(cells: [m.cell], otherCells: cells.filter { $0 != m.cell }, on: done, faded: guards)
                var text: [Say]
                switch m.reason {
                case .role(let same):
                    text = [Say("Les chiffres %1$@ sont possibles dans exactement les mêmes cases du motif : ils jouent le même rôle. Choisis-en un, le %2$@, et mets-le en %3$@. Avec un autre, la suite serait la même.", .digits(same), .digit(m.digit), .cell(m.cell))]
                case .only:
                    text = [Say("%1$@ prend le %2$@ : c'est le seul chiffre du motif qui lui reste.", .cell(m.cell), .digit(m.digit))]
                    paint.excluded = board.refs([m.cell], mask: mask & ~Sudoku.bit(m.digit))
                case .zone(let u):
                    text = [Say("Le motif a %2$@ cases dans %1$@ : elles se partagent les %2$@ chiffres. Le %3$@ n'a plus qu'une place : %4$@.", .unit(u), .number(k), .digit(m.digit), .cell(m.cell))]
                    paint.units = [u]
                    paint.excluded = board.refs(cells.filter { c in CellSet.units[u].contains(c) && !done.contains { $0.cell == c } }, mask: Sudoku.bit(m.digit))
                case .attempt(let options, let first, let same):
                    text = [first ? Say("Il reste plusieurs chiffres pour %1$@ : %2$@. Essaie d'abord le %3$@.", .cell(m.cell), .digits(options), .digit(m.digit))
                        : Say("Reviens à %1$@ : efface le chiffre essayé et tout ce qui a suivi. Essaie maintenant le %2$@.", .cell(m.cell), .digit(m.digit))]
                    if same.count > 1 { text.append(Say("Les chiffres %1$@ jouent encore le même rôle : un seul essai suffit pour eux.", .digits(same))) }
                }
                out.append(Beat(role: .why, lines: text, paint: paint))
            }
            let done = line.moves.map { CandidateRef(cell: $0.cell, digit: $0.digit) }
            switch line.end {
            case .cell(let c):
                out.append(Beat(.why, Say("%1$@ ne peut plus recevoir aucun chiffre du motif : impossible.", .cell(c)),
                                paint: Paint(cells: [c], otherCells: cells.filter { $0 != c }, on: done, excluded: board.refs([c], mask: mask), faded: guards)))
            case .zone(let u, let d):
                let here = cells.filter { CellSet.units[u].contains($0) }
                out.append(Beat(.why, Say("Dans %1$@, les %2$@ cases du motif devraient prendre les %2$@ chiffres, un par case. Mais le %3$@ n'y a plus de place : impossible.", .unit(u), .number(k), .digit(d)),
                                paint: Paint(units: [u], cells: here, otherCells: cells.filter { !here.contains($0) }, on: done,
                                             excluded: board.refs(here.filter { c in !done.contains { $0.cell == c } }, mask: Sudoku.bit(d)), faded: guards)))
            }
        }
        return out
    }
}

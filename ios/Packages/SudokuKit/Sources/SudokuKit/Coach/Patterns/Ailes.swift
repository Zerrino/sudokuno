/// Lot Ailes : paire et triplet presque verrouillés, paires à distance dans une bande, et noms des ailes M, S, H, L et ALS-W.
///
/// Les ailes nommées n'ont pas de recherche à elles : ce sont des chaînes de trois liens forts que `chain` trouve déjà.
/// Ce fichier dit comment les reconnaître (`wing`) et comment les présenter (`wingIntro`).
extension CoachBoard {

    // MARK: - Paire et triplet presque verrouillés

    /// Une ligne ou colonne et un bloc qui se croisent. n = 2 ou 3 chiffres T, encore à placer dans les deux zones.
    /// - A : n - 1 cases d'une des deux zones (`near`), hors du croisement, dont les candidats sont exactement T ;
    /// - Q : dans l'autre zone (`far`), hors du croisement, les places des chiffres de T tiennent dans n - 1 cases.
    ///
    /// Preuve. Dans `near`, chaque chiffre de T est pris une fois. A en prend n - 1 : le croisement en a donc au plus un.
    /// Dans `far`, les n chiffres de T sont dans Q ou dans le croisement. Q n'a que n - 1 cases : le croisement en a au moins
    /// un. Il en a donc exactement un, et ce n'est pas un chiffre de A. D'où :
    /// - les chiffres de T sont tous pris par A et le croisement : les autres cases de `near` les perdent ;
    /// - les n - 1 autres sont dans Q, qui est donc rempli : Q perd tout chiffre hors de T.
    /// Les deux rôles s'échangent sans rien changer à la preuve.
    ///
    /// Sources : http://sudopedia.enjoysudoku.com/Almost_Locked_Candidates.html, http://forum.enjoysudoku.com/almost-locked-pair-and-almost-locked-triple-t39348.html
    /// et https://www.sudokuwiki.org/Almost_Locked_Pair (types 1 et 2 : la case est dans la ligne, ou dans le bloc).
    func almostLocked(_ n: Int) -> CoachStep? {
        for b in 18..<27 {
            for line in 0..<18 where !(CellSet.units[b] & CellSet.units[line]).isEmpty {
                for (near, far) in [(line, b), (b, line)] {
                    let beside = empty & CellSet.units[near] - CellSet.units[far]
                    let rest = empty & CellSet.units[far] - CellSet.units[near]
                    let cross = CellSet.units[near] & CellSet.units[far]
                    for a in combinations(beside.cells.filter { cand[$0].nonzeroBitCount <= n }, n - 1) {
                        let mask = union(a)
                        guard mask.nonzeroBitCount == n else { continue }
                        let digits = Sudoku.digits(mask)
                        // Un chiffre déjà posé dans l'autre zone n'y a plus aucune place : le compte serait faux.
                        guard digits.allSatisfy({ !inUnit(far, $0).isEmpty }) else { continue }
                        let spots = digits.reduce(CellSet()) { $0 | places[Int($1)] }
                        let q = spots & rest, middle = spots & cross
                        guard q.count == n - 1, !middle.isEmpty else { continue }
                        let line = refs((beside - CellSet(a)).cells, mask: mask), extra = refs(q.cells, mask: ~mask)
                        guard !(line + extra).isEmpty else { continue }
                        return almostLockedStep(n, digits, near, far, a, q.cells, middle.cells, line, extra)
                    }
                }
            }
        }
        return nil
    }

    private func almostLockedStep(_ n: Int, _ digits: [UInt8], _ near: Int, _ far: Int, _ a: [Int], _ q: [Int], _ middle: [Int],
                                  _ lost: [CandidateRef], _ extra: [CandidateRef]) -> CoachStep {
        let mask = digits.reduce(UInt16(0)) { $0 | Sudoku.bit($1) }, pair = n == 2
        let inA = refs(a, mask: mask), inQ = refs(q, mask: mask), inMiddle = refs(middle, mask: mask)
        var beats = [
            Beat(.look, pair ? Say("Dans %1$@, la case %2$@ n'a que deux candidats : %3$@.", .unit(near), .cell(a[0]), .digits(digits))
                             : Say("Dans %1$@, les deux cases %2$@ n'ont à elles deux que trois chiffres : %3$@.", .unit(near), .cells(a), .digits(digits)),
                 paint: Paint(units: [near], cells: a, on: inA)),
            Beat(.look, Say("Cherche le croisement de deux zones, %1$@ et %2$@. Dans ce croisement, ces chiffres sont possibles ici : %3$@.", .unit(near), .unit(far), .cells(middle)),
                 paint: Paint(units: [near], cells: a + middle, on: inA + inMiddle, otherUnits: [far])),
            Beat(.look, pair ? Say("Dans %1$@, en dehors du croisement, ces deux chiffres n'ont qu'une seule case, en bleu : %2$@.", .unit(far), .cell(q[0]))
                             : Say("Dans %1$@, en dehors du croisement, ces trois chiffres n'ont que deux cases, en bleu : %2$@.", .unit(far), .cells(q)),
                 paint: Paint(units: [far], cells: middle, otherCells: q, on: inMiddle, off: inQ)),
            Beat(.why, pair ? Say("%1$@ prend l'un de ces deux chiffres. Dans %2$@, il n'en reste qu'un. Le croisement, %3$@, en a donc au plus un.", .cell(a[0]), .unit(near), .cells(middle))
                            : Say("Les deux cases %1$@ prennent deux de ces trois chiffres. Dans %2$@, il n'en reste qu'un. Le croisement, %3$@, en a donc au plus un.", .cells(a), .unit(near), .cells(middle)),
                 paint: Paint(units: [near], cells: a + middle, on: inA + inMiddle)),
            Beat(.why, pair ? Say("Dans %1$@, il faut aussi placer ces deux chiffres. %2$@ n'en prend qu'un au plus. Le croisement, %3$@, en a donc au moins un.", .unit(far), .cell(q[0]), .cells(middle))
                            : Say("Dans %1$@, il faut aussi placer ces trois chiffres. Les deux cases %2$@ en prennent deux au plus. Le croisement, %3$@, en a donc au moins un.", .unit(far), .cells(q), .cells(middle)),
                 paint: Paint(units: [far], cells: middle, otherCells: q, on: inMiddle, off: inQ)),
        ]
        // Au plus un et au moins un : exactement un. Chaque zone en tire sa propre conclusion.
        let one = Say("Au plus un et au moins un : le croisement, %1$@, a exactement un de ces chiffres.", .cells(middle))
        if !lost.isEmpty {
            beats.append(Beat(.why, one, Say("Le croisement et %1$@ prennent donc tous ces chiffres dans %2$@. Les autres cases de cette zone les perdent.", .cells(a), .unit(near)),
                              paint: Paint(units: [near], cells: a + middle, on: inA + inMiddle, excluded: lost)))
        }
        if !extra.isEmpty {
            let full = pair ? Say("L'autre chiffre est donc en %1$@. Cette case perd tous ses autres candidats.", .cell(q[0]))
                            : Say("Les deux autres chiffres sont donc en %1$@. Ces deux cases sont prises : elles perdent tous leurs autres candidats.", .cells(q))
            beats.append(Beat(role: .why, lines: lost.isEmpty ? [one, full] : [full],
                              paint: Paint(units: [far], cells: middle, otherCells: q, on: inMiddle, off: inQ, excluded: extra)))
        }
        return CoachStep(pair ? .almostLockedPair : .almostLockedTriple, eliminations: lost + extra, beats: beats,
                         overview: Paint(units: [near], cells: a + middle, otherCells: q, on: inA + inMiddle, off: inQ, otherUnits: [far]))
    }

    // MARK: - Paires à distance dans une bande

    /// Deux cases x et y à deux candidats, les mêmes, a et b, qui ne se voient pas ; un bloc B sans aucune des deux. L'alignement
    /// de x (ligne ou colonne) traverse B, celui de y aussi. Le pont : dans B, a n'a de place que sur ces deux alignements.
    /// - Bande (`crossed` = false) : les deux alignements sont parallèles, donc x, y et B sont trois blocs alignés. Le pont se lit
    ///   sur les trois cases de B qui ne sont sur aucun des deux : a n'y est ni posé ni possible.
    /// - Croix (`crossed` = true) : l'un est une ligne, l'autre une colonne. Avec deux ponts, c'est l'« Empty Rectangle Intersection
    ///   Pair » de Sudoku Studio ; avec un seul, le W-Wing relié par un rectangle vide.
    ///
    /// Preuve, un pont. a va dans B sur l'alignement de x ou sur celui de y : cette case-là perd a et vaut b. Au moins une des deux
    /// vaut donc b, et une case qui voit x et y n'est pas b.
    /// Preuve, deux ponts. Si x et y valaient toutes les deux a, a n'aurait plus de place dans B ; même chose pour b. Donc l'une
    /// vaut a et l'autre b. Si x = a et y = b, alors dans B le a est sur l'alignement de y seul et le b sur celui de x seul :
    /// chacun des deux alignements a ses deux chiffres dans B et en x ou y. L'autre cas est symétrique. Toutes les autres
    /// cases des deux alignements, y compris leur croisement s'il existe, perdent a et b.
    ///
    /// C'est un W-Wing dont le lien fort est un bloc à deux groupes. Source : https://www.sudokuwiki.org/Chute_Remote_Pairs
    func bridgedPair(crossed: Bool, _ tactic: Tactic, single: Bool = true) -> CoachStep? {
        for pair in combinations(bivalue, 2) where cand[pair[0]] == cand[pair[1]] && !Sudoku.sees(pair[0], pair[1]) {
            let (x, y) = (pair[0], pair[1]), ds = Sudoku.digits(cand[x])
            for b in 18..<27 where !CellSet.units[b].contains(x) && !CellSet.units[b].contains(y) {
                func through(_ c: Int) -> Int? { [Sudoku.row(c), 9 + Sudoku.col(c)].first { !(CellSet.units[$0] & CellSet.units[b]).isEmpty } }
                guard let r = through(x), let s = through(y), ((r < 9) != (s < 9)) == crossed else { continue }
                let rowX = CellSet.units[r], rowY = CellSet.units[s], block = CellSet.units[b]
                let bridges = ds.filter { d in
                    let spots = inUnit(b, d)
                    return spots.isSubset(of: rowX | rowY) && !(spots & rowX - rowY).isEmpty && !(spots & rowY - rowX).isEmpty
                }
                guard !bridges.isEmpty else { continue }
                if bridges.count == 2 {
                    let both = CellSet.peers[x] & CellSet.peers[y]
                    let elim = refs((empty & ((rowX | rowY) - block | both | (rowX & rowY)) - CellSet([x, y])).cells, mask: cand[x])
                    if !elim.isEmpty { return doubleBridge(tactic, x, y, b, r, s, ds, elim) }
                }
                guard single else { continue }
                for d in bridges {
                    let z = d == ds[0] ? ds[1] : ds[0]
                    let elim = places[Int(z)] & CellSet.peers[x] & CellSet.peers[y]
                    if !elim.isEmpty { return singleBridge(tactic, x, y, b, r, s, d, z, refs(elim, z)) }
                }
            }
        }
        return nil
    }

    /// Les deux cases jumelles, puis les cases du bloc qui font le pont.
    private func bridgeLook(_ x: Int, _ y: Int, _ b: Int, _ r: Int, _ s: Int, _ ds: [UInt8], _ bridges: [UInt8]) -> [Beat] {
        let twins = [x, y], mask = cand[x]
        let away = (CellSet.units[b] - CellSet.units[r] - CellSet.units[s]).cells
        let first = Beat(.look, Say("Les cases %1$@ et %2$@ ont les deux mêmes candidats : %3$@.", .cell(x), .cell(y), .digits(ds)),
                         paint: Paint(cells: twins, on: refs(twins, mask: mask)))
        let block = (r < 9) == (s < 9)
            ? Say("Elles sont dans deux blocs alignés. Le troisième est %1$@. Trois de ses cases ne sont ni sur l'alignement de l'une, ni sur celui de l'autre : %2$@.", .unit(b), .cells(away))
            : Say("Regarde %1$@. Deux zones s'y croisent : %2$@, où se trouve %3$@, et %4$@, où se trouve %5$@. Quatre cases du bloc sont en dehors de cette croix : %6$@.", .unit(b), .unit(r), .cell(x), .unit(s), .cell(y), .cells(away))
        let none = bridges.count == 2 ? Say("Aucun de ces deux chiffres n'y est posé ni possible.") : Say("Le %1$@ n'y est ni posé ni possible.", .digit(bridges[0]))
        return [first, Beat(.look, block, none, paint: Paint(units: [b], cells: twins, otherCells: away, on: refs(twins, mask: mask), otherUnits: [r, s]))]
    }

    private func singleBridge(_ tactic: Tactic, _ x: Int, _ y: Int, _ b: Int, _ r: Int, _ s: Int, _ d: UInt8, _ z: UInt8, _ elim: [CandidateRef]) -> CoachStep {
        let spots = inUnit(b, d)
        /// Le chiffre du pont est sur l'alignement de cette case : elle le perd.
        func side(_ c: Int, _ line: Int) -> Beat {
            let here = spots & CellSet.units[line], away = spots - here
            return Beat(.why, here.count == 1
                ? Say("Si le %1$@ est en %2$@, alors %3$@ le perd et prend le %4$@.", .digit(d), .cell(here.first), .cell(c), .digit(z))
                : Say("Si le %1$@ est dans l'une de ces cases, %2$@, alors %3$@ le perd et prend le %4$@.", .digit(d), .cells(here.cells), .cell(c), .digit(z)),
                paint: Paint(units: [b], cells: [c], otherCells: here.cells, on: refs(here, d) + [CandidateRef(cell: c, digit: z)],
                             otherUnits: [line], excluded: [CandidateRef(cell: c, digit: d)], faded: refs(away, d)))
        }
        let twins = CellSet([x, y])
        return CoachStep(tactic, eliminations: elim, beats: bridgeLook(x, y, b, r, s, Sudoku.digits(cand[x]), [d]) + [
            Beat(.look, Say("Dans %1$@, le %2$@ n'a donc que ces places : %3$@. Chacune voit %4$@ ou %5$@.", .unit(b), .digit(d), .cells(spots.cells), .cell(x), .cell(y)),
                 paint: Paint(units: [b], cells: [x, y], otherCells: spots.cells, off: refs(spots | twins, d), otherUnits: [r, s])),
            side(x, r), side(y, s),
        ], overview: Paint(units: [b], cells: [x, y], otherCells: spots.cells, on: refs(twins, z), off: refs(spots | twins, d), otherUnits: [r, s]),
        conclusion: [Say("Au moins une des deux cases contient donc le %1$@ : une case qui voit les deux ne peut pas l'avoir.", .digit(z))])
    }

    private func doubleBridge(_ tactic: Tactic, _ x: Int, _ y: Int, _ b: Int, _ r: Int, _ s: Int, _ ds: [UInt8], _ elim: [CandidateRef]) -> CoachStep {
        let (p, q) = (ds[0], ds[1]), twins = CellSet([x, y])
        let lineX = CellSet.units[r], lineY = CellSet.units[s]
        let spots = inUnit(b, p) | inUnit(b, q)
        /// Une des deux façons de remplir : x prend `d`, y prend `e`.
        func filled(_ d: UInt8, _ e: UInt8) -> Beat {
            let dSpots = inUnit(b, d) & lineY - lineX, eSpots = inUnit(b, e) & lineX - lineY
            return Beat(.why, Say("Si %1$@ prend le %2$@, %3$@ prend le %4$@. Dans %5$@, le %2$@ est alors du côté de %3$@ : %6$@. Le %4$@ est du côté de %1$@ : %7$@.", .cell(x), .digit(d), .cell(y), .digit(e), .unit(b), .cells(dSpots.cells), .cells(eSpots.cells)),
                        paint: Paint(units: [b], cells: [x] + eSpots.cells, otherCells: [y] + dSpots.cells,
                                     on: [CandidateRef(cell: x, digit: d), CandidateRef(cell: y, digit: e)] + refs(dSpots, d) + refs(eSpots, e), otherUnits: [r, s]))
        }
        // Deux raisons possibles : être sur un des deux alignements, ou voir les deux cases jumelles sans y être.
        let aside = elim.map(\.cell).filter { !(lineX | lineY).contains($0) }.uniqued()
        var conclusion: [Say] = []
        if elim.contains(where: { !aside.contains($0.cell) }) {
            conclusion.append(Say("Dans les deux cas, %1$@ ont leurs deux chiffres dans ces cases. Leurs autres cases ne peuvent avoir ni le %2$@ ni le %3$@.", .units([r, s].sorted()), .digit(p), .digit(q)))
        }
        if !aside.isEmpty {
            conclusion.append(Say("%1$@ et %2$@ prennent toujours un %3$@ et un %4$@ à elles deux. Une case qui les voit toutes les deux ne peut avoir ni l'un ni l'autre : %5$@.", .cell(x), .cell(y), .digit(p), .digit(q), .cells(aside)))
        }
        return CoachStep(tactic, eliminations: elim, beats: bridgeLook(x, y, b, r, s, ds, ds) + [
            Beat(.why, Say("Si %1$@ et %2$@ prenaient toutes les deux le %3$@, ce chiffre n'aurait plus aucune place dans %4$@. C'est impossible, et c'est pareil pour le %5$@ : ces deux cases ont donc des chiffres différents.", .cell(x), .cell(y), .digit(p), .unit(b), .digit(q)),
                 paint: Paint(units: [b], cells: [x, y], otherCells: inUnit(b, p).cells, on: refs(twins, p), otherUnits: [r, s], excluded: refs(inUnit(b, p), p))),
            filled(p, q), filled(q, p),
        ], overview: Paint(units: [b], cells: [x, y], otherCells: spots.cells, on: refs([x, y] + spots.cells, mask: cand[x]), otherUnits: [r, s]),
        conclusion: conclusion)
    }

    // MARK: - Noms des ailes

    /// Le nom d'une chaîne ouverte de trois liens forts et deux liens faibles. Un lien fort est une CASE à deux candidats, ou une
    /// ZONE où un chiffre n'a que deux places. Les cinq noms ne se recouvrent pas et couvrent toutes les suites possibles :
    ///
    /// | Liens forts                | Nom    | Forme |
    /// |----------------------------|--------|-------|
    /// | case, zone, case           | W-Wing | (a=b) - b=b - (b=a) |
    /// | zone, case, zone           | S-Wing | a=a - (a=b) - b=b |
    /// | zone, zone, zone           | L-Wing | a=(a-b)=b - b=b ; a=(a-b)=(b-a)=a ; a=(a-b)=(b-c)=c |
    /// | case, zone, zone, retour à a en passant par une case | M-Wing | (a=b) - b=(b-a)=a |
    /// | case à un bout, zone à l'autre, tout le reste        | H-Wing | (a=b) - b=(b-c)=c ; (a=b) - (b=c) - c=c ou a=a ; (a=b) - b=b - b=b |
    ///
    /// Les auteurs s'accordent sur W, S et M, et sur L pour les chaînes sans case à deux candidats.
    /// (a=b) - b=(b-c)=c s'appelle H-Wing dans « Hybrid Wings » (type 2) et dans Sudoku Studio, mais « M(3) » dans la liste de
    /// StrmCkr de 2024 : on garde H, pour que les deux bouts d'un M-Wing portent toujours le même chiffre. Le « H1 » de
    /// « Hybrid Wings » n'a pas de case à deux candidats : c'est un L-Wing, comme le dit son auteur dans « Local Wing ».
    /// Sources : http://forum.enjoysudoku.com/named-chains-wings-rings-structure-for-i-ding-in-code-t42435.html ;
    /// …/hybrid-wings-work-in-progress-t34212.html ; …/local-wing-t34685.html ; …/split-wing-exemplars-and-examples-t30016.html ;
    /// https://github.com/kyoyama-kazusa/Sudoku, docs/tutorial/chain-theory (« Named Multidigit Chain », « Named Almost Locked Set »).
    ///
    /// `nil` : pas une aile (autre longueur, départ et arrivée identiques). L'appelant écarte les boucles et les chaînes groupées.
    static func wing(_ links: [InferenceLink]) -> Tactic? {
        guard links.count == 5, links[0].from != links[4].to else { return nil }
        let strong = [links[0], links[2], links[4]]
        var sets = 0
        let cell = strong.map { l -> Bool in
            if case .lockedSet = l.reason { sets += 1; return true }
            if case .cell = l.reason { return true }
            return false
        }
        if sets > 0 {
            // ALS-W : W-Wing où au moins une des deux cases jumelles est un groupe.
            let digits = links[0].from.digit == links[4].to.digit && [links[1], links[3]].allSatisfy { $0.from.digit == $0.to.digit }
            return cell == [true, false, true] && digits ? .alsWWing : nil
        }
        switch cell {
        case [true, true, true]: return nil
        case [true, false, true]: return .wWing
        case [false, true, false]: return .sWing
        case [false, false, false]: return .lWing
        default:
            // Le lien faible entre les deux zones passe-t-il par une case ?
            let turn = cell[0] ? links[3] : links[1]
            return !cell[1] && turn.from.digit != turn.to.digit && links[0].from.digit == links[4].to.digit ? .mWing : .hWing
        }
    }

    /// Un M-Wing ou un H-Wing se lit toujours depuis sa case à deux candidats : au besoin, la chaîne est retournée.
    static func fromItsCell(_ links: [InferenceLink], _ tactic: Tactic) -> [InferenceLink] {
        guard tactic == .mWing || tactic == .hWing else { return links }
        if case .cell = links[0].reason { return links }
        return links.reversed().map { InferenceLink(from: $0.to, to: $0.from, isStrong: $0.isStrong, reason: $0.reason) }
    }

    /// La forme de l'aile, puis ses trois appuis, un par image.
    func wingIntro(_ t: Tactic, _ links: [InferenceLink], _ whole: Paint) -> [Beat] {
        let shape = switch t {
        case .mWing: Say("Un M-Wing a trois appuis : une case à deux candidats, puis deux zones où un chiffre n'a que deux places. Ses deux bouts portent le même chiffre, le %1$@.", .digit(links[0].from.digit))
        case .sWing: Say("Un S-Wing a trois appuis. Au milieu, une case à deux candidats. De chaque côté, une zone où l'un de ces deux chiffres n'a que deux places.")
        case .hWing: Say("Un H-Wing a trois appuis. Il part d'une case à deux candidats et finit par une zone où un chiffre n'a que deux places.")
        case .lWing: Say("Un L-Wing a trois appuis, tous du même genre : une zone où un chiffre n'a que deux places.")
        default: Say("Un ALS-W-Wing est un W-Wing où une des deux cases jumelles, ou les deux, est remplacée par un groupe « presque verrouillé » : juste un chiffre de plus que de cases. Une zone fait le pont entre les deux.")
        }
        return [Beat(.look, shape, paint: whole)] + links.filter(\.isStrong).enumerated().map { i, l in
            let ends = l.from.cells | l.to.cells
            var paint = Paint(cells: ends.cells, on: (l.from.candidates + l.to.candidates).uniqued())
            switch l.reason {
            case .cell(let c): return Beat(.look, Say("Appui %1$@ : la case %2$@ n'a que deux candidats, %3$@.", .number(i + 1), .cell(c), .digits([l.from.digit, l.to.digit].sorted())), paint: paint)
            case .unit(let u):
                paint.units = [u]
                return Beat(.look, ends.count == 2 ? Say("Appui %1$@ : dans %2$@, le %3$@ n'a que deux places, %4$@.", .number(i + 1), .unit(u), .digit(l.from.digit), .cells(ends.cells))
                                                   : Say("Appui %1$@ : dans %2$@, le %3$@ n'a que ces places, en deux paquets : %4$@.", .number(i + 1), .unit(u), .digit(l.from.digit), .cells(ends.cells)), paint: paint)
            case .lockedSet(let c, let d):
                paint.cells = c.cells
                return Beat(.look, Say("Appui %1$@ : le groupe %2$@ n'a que ces chiffres, %3$@. S'il en perd un, il utilise tous les autres.", .number(i + 1), .cells(c.cells), .digits(d)), paint: paint)
            default: return Beat(.look, shape, paint: whole)
            }
        }
    }
}

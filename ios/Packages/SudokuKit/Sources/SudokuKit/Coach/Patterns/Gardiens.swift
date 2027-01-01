/// Lot Gardiens : chaînes à partir des gardiens d'un motif, et presque Exocet.
///
/// GARDIENS. Un motif ne peut pas être complet : ou bien il ne se remplit pas (aile brisée, oddagone), ou bien la grille
/// aurait deux solutions (rectangle, rectangle étendu, boucle unique, BUG+n). Ses candidats en plus sont ses gardiens : au
/// moins un est vrai, jamais « exactement un ». Quand aucun retrait direct n'existe, on suppose chaque gardien vrai, l'un après
/// l'autre, et on suit une chaîne.
/// Preuve. Un gardien g est vrai dans la solution. La chaîne partie de g est une suite d'implications (`InferenceGraph`) : sa
/// conclusion est vraie. Toutes les chaînes ont la même conclusion, celle de g comprise. ∎ Il faut donc une chaîne pour CHAQUE
/// gardien. Toutes les cases des motifs cherchés ici sont vides : il n'y a pas de gardien caché dans une case remplie.
///
/// PRESQUE EXOCET. Un seul candidat o empêche un Exocet d'exister, ou gêne une des règles d'un Exocet présent. Si o est faux, on
/// l'ôte de la grille, et tout ce que l'Exocet retire alors est faux (preuve en tête d'Exocets.swift, appliquée aux candidats
/// sans o). Si o est vrai, une chaîne partie de o doit donner le même retrait. Il n'y a pas d'autre cas. ∎
///
/// Une même recherche : `ForcingTrees` (CoachChains.swift) donne les chaînes, `guardedPatterns` les motifs. Dans une
/// résolution, le coup ne sort que si son explication a moins de temps que celle qu'il remplace. Bornes : voir `GuardedPattern`.
/// Sources : README de Sudoku Studio (« Deadly Pattern Forcing Chains »), « JExocet Compendium » pièce 09 (« Almost JE ») ;
/// aucune démonstration publiée n'a été reprise.
extension Tactic {
    /// Les techniques de ce lot. `deadlyPatternChain` : motifs qui supposent une solution unique. `impossiblePatternChain` : les autres.
    static let guardianChains: [Tactic] = [.deadlyPatternChain, .impossiblePatternChain, .almostExocet]
}

/// Un motif qui ne peut pas être complet, et ses gardiens.
struct GuardedPattern {
    enum Kind: String, CaseIterable {
        case uniqueRectangle, extendedRectangle, uniqueLoop, bugPlusN, brokenWing, oddagon

        var needsUniqueness: Bool {
            switch self {
            case .uniqueRectangle, .extendedRectangle, .uniqueLoop, .bugPlusN: true
            case .brokenWing, .oddagon: false
            }
        }
        /// Gardiens au plus. Le coût d'une aile brisée triple à chaque gardien de plus.
        var limit: Int { self == .brokenWing || self == .oddagon ? 4 : 5 }
    }
    /// Cases d'une boucle unique au plus : au-delà, le motif seul demande déjà trop d'attention.
    static let longestLoop = 10

    let kind: Kind
    /// Dans l'ordre du motif : coins, rangée puis rangée, ou tour de la boucle.
    let cells: [Int]
    /// Les chiffres du motif, case par case.
    let keep: [UInt16]
    let guards: [CandidateRef]
    /// Aile brisée : la zone de chaque pas.
    var units: [Int] = []
    /// Nombre de temps qui présentent le motif, sans les deux temps communs à tous. Un test le compare aux temps écrits.
    var look = 2
}

extension CoachBoard {

    // MARK: - Motifs

    /// Les motifs présents avec au moins deux gardiens, toujours dans le même ordre, sans chercher s'ils donnent un retrait.
    func guardedPatterns(_ kinds: [GuardedPattern.Kind]) -> [GuardedPattern] {
        var out: [GuardedPattern] = []
        for k in kinds where uniqueness || !k.needsUniqueness {
            switch k {
            case .uniqueRectangle: shaped(k, Self.rectangles, 2, &out)
            case .extendedRectangle: for n in 3...5 { shaped(k, Self.extendedShapes[n]!, n, &out) }
            case .uniqueLoop: guardedLoops(&out)
            case .bugPlusN: guardedGrave(&out)
            case .brokenWing: guardedWings(&out)
            case .oddagon: guardedOddagons(&out)
            }
        }
        return out
    }

    private func guarded(_ k: GuardedPattern.Kind, _ cells: [Int], _ mask: UInt16, look: Int) -> GuardedPattern {
        GuardedPattern(kind: k, cells: cells, keep: cells.map { _ in mask }, guards: refs(cells.sorted(), mask: ~mask), look: look)
    }

    /// Formes toujours mortelles avec `size` chiffres : rectangles (échange de deux chiffres), rectangles étendus (échange des
    /// deux rangées). Preuves dans CoachUniqueness.swift et Rectangles.swift.
    private func shaped(_ k: GuardedPattern.Kind, _ shapes: [[Int]], _ size: Int, _ out: inout [GuardedPattern]) {
        shape: for cells in shapes {
            var all: UInt16 = 0
            for c in cells { if values[c] != 0 { continue shape }; all |= cand[c] }
            guard (size + 1...size + k.limit).contains(all.nonzeroBitCount) else { continue }
            for digits in combinations(Sudoku.digits(all), size) {
                let mask = digits.reduce(UInt16(0)) { $0 | Sudoku.bit($1) }
                var n = 0, missing = false
                for c in cells {
                    if cand[c] & mask == 0 { n = 99; break }
                    if cand[c] & mask != mask { missing = true }
                    n += (cand[c] & ~mask).nonzeroBitCount
                }
                // Un motif que ses seuls chiffres ne remplissent pas ne menace rien : « deux solutions » serait trompeur.
                guard (2...k.limit).contains(n), canFill(cells, mask) else { continue }
                out.append(guarded(k, cells, mask, look: k == .uniqueRectangle ? (missing ? 3 : 2) : 3))
            }
        }
    }

    private func canFill(_ cells: [Int], _ mask: UInt16) -> Bool {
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

    /// Boucles uniques de 6 à 10 cases : mêmes conditions que `uniqueLoop`, qui garde sa propre coupe (retrait direct).
    /// La première case du tour est la plus petite, et la deuxième est sur sa ligne : chaque boucle est lue une fois.
    private func guardedLoops(_ out: inout [GuardedPattern]) {
        let limit = GuardedPattern.Kind.uniqueLoop.limit, longest = GuardedPattern.longestLoop
        for pair in combinations(Array(UInt8(1)...9), 2) {
            let a = Sudoku.bit(pair[0]), b = Sudoku.bit(pair[1]), mask = a | b
            var pool = CellSet()
            for c in (places[Int(pair[0])] | places[Int(pair[1])]).cells where (cand[c] & ~mask).nonzeroBitCount <= limit { pool.insert(c) }
            guard pool.count >= 6 else { continue }
            var path: [Int] = [], lines = 0, extra = 0
            var boxCount = [Int](repeating: 0, count: 9), boxTurn = boxCount
            /// `ab` : les cases de rang pair peuvent recevoir a, les autres b. `ba` : l'inverse.
            func extend(_ x: Int, _ ab: Bool, _ ba: Bool) {
                let turn = path.count % 2, box = Sudoku.box(x), more = (cand[x] & ~mask).nonzeroBitCount
                let ab = ab && cand[x] & (turn == 0 ? a : b) != 0, ba = ba && cand[x] & (turn == 0 ? b : a) != 0
                guard ab || ba, extra + more <= limit, boxCount[box] < 2, boxCount[box] == 0 || boxTurn[box] != turn else { return }
                path.append(x)
                extra += more
                boxCount[box] += 1
                if boxCount[box] == 1 { boxTurn[box] = turn }
                defer { path.removeLast(); extra -= more; boxCount[box] -= 1 }
                if turn == 0 { // vers une autre case de la même ligne
                    guard path.count < longest else { return }
                    for y in (pool & CellSet.units[Sudoku.row(x)]).cells where y > path[0] && lines & 1 << (9 + Sudoku.col(y)) == 0 { extend(y, ab, ba) }
                } else if Sudoku.col(x) == Sudoku.col(path[0]) { // la boucle se referme
                    guard path.count >= 6, extra >= 2, boxCount.allSatisfy({ $0 != 1 }) else { return }
                    out.append(guarded(.uniqueLoop, path, mask, look: 4))
                } else { // vers une ligne nouvelle, dans la même colonne
                    guard path.count + 2 <= longest else { return }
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
            for s in pool.cells {
                lines = 1 << Sudoku.row(s)
                extend(s, true, true)
            }
        }
    }

    /// BUG+n : toutes les cases vides, deux candidats gardés par case, chacun deux fois par zone. Preuve : `bugPlusN`.
    private func guardedGrave(_ out: inout [GuardedPattern]) {
        let cells = empty.cells, roof = cells.filter { cand[$0].nonzeroBitCount != 2 }
        guard roof.allSatisfy({ cand[$0].nonzeroBitCount > 2 }),
              (2...GuardedPattern.Kind.bugPlusN.limit).contains(roof.reduce(0) { $0 + cand[$1].nonzeroBitCount - 2 }) else { return }
        var count = [Int](repeating: 0, count: 270), pair = cand, found: [GuardedPattern] = []
        func add(_ x: Int, _ m: UInt16, _ n: Int) -> Bool {
            var fits = true
            for d in Sudoku.digits(m) { for u in Sudoku.unitsOfCell[x] { count[u * 10 + Int(d)] += n; if count[u * 10 + Int(d)] > 2 { fits = false } } }
            return fits
        }
        for x in bivalue { guard add(x, cand[x], 1) else { return } }
        func choose(_ i: Int) {
            if i == roof.count {
                if !count.contains(1) {
                    found.append(GuardedPattern(kind: .bugPlusN, cells: cells, keep: cells.map { pair[$0] }, guards: roof.flatMap { refs([$0], mask: ~pair[$0]) }, look: 4))
                }
                return
            }
            for p in combinations(Sudoku.digits(cand[roof[i]]), 2) {
                pair[roof[i]] = Sudoku.bit(p[0]) | Sudoku.bit(p[1])
                if add(roof[i], pair[roof[i]], 1) { choose(i + 1) }
                _ = add(roof[i], Sudoku.bit(p[0]) | Sudoku.bit(p[1]), -1)
            }
        }
        choose(0)
        out += found
    }

    /// Ailes brisées de 5 ou 7 cases. Preuve : `brokenWing`. Les gardiens hors de la boucle seulement : une case à la fois dans
    /// la boucle et gardienne d'un autre pas demanderait une explication de plus.
    private func guardedWings(_ out: inout [GuardedPattern]) {
        let limit = GuardedPattern.Kind.brokenWing.limit
        for length in [5, 7] {
            for d in UInt8(1)...9 where places[Int(d)].count >= length {
                let all = places[Int(d)]
                var steps = [[(to: Int, unit: Int, guards: CellSet)]](repeating: [], count: 81)
                for a in all.cells {
                    for b in (all & CellSet.peers[a]).cells {
                        var kept: [(to: Int, unit: Int, guards: CellSet)] = []
                        for u in CellSet([a, b]).commonUnits {
                            let more = inUnit(u, d) - CellSet([a, b])
                            if more.count > limit || kept.contains(where: { $0.guards.isSubset(of: more) }) { continue }
                            kept.removeAll { more.isSubset(of: $0.guards) }
                            kept.append((b, u, more))
                        }
                        steps[a] += kept
                    }
                }
                func extend(_ cells: [Int], _ units: [Int], _ guards: CellSet) {
                    let closing = cells.count == length
                    for s in steps[cells[cells.count - 1]] {
                        guard closing ? s.to == cells[0] && cells[1] < cells[length - 1] : s.to > cells[0] && !cells.contains(s.to), !units.contains(s.unit) else { continue }
                        if cells.count == length - 1, !CellSet.peers[cells[0]].contains(s.to) { continue }
                        let g = guards | s.guards
                        guard g.count <= limit, (g & CellSet(cells + [s.to])).isEmpty else { continue }
                        if !closing { extend(cells + [s.to], units + [s.unit], g); continue }
                        guard g.count >= 2 else { continue }
                        out.append(GuardedPattern(kind: .brokenWing, cells: cells, keep: cells.map { _ in Sudoku.bit(d) }, guards: refs(g, d), units: units + [s.unit], look: 3))
                    }
                }
                for start in all.cells { extend([start], [], CellSet()) }
            }
        }
    }

    /// Oddagones de 5 ou 7 cases, qui ont toutes les deux chiffres. Preuve : `bivalueOddagon`.
    private func guardedOddagons(_ out: inout [GuardedPattern]) {
        let limit = GuardedPattern.Kind.oddagon.limit
        for pair in combinations(Array(UInt8(1)...9), 2) {
            let mask = Sudoku.bit(pair[0]) | Sudoku.bit(pair[1])
            let pool = (places[Int(pair[0])] & places[Int(pair[1])]).cells.filter { (cand[$0] & ~mask).nonzeroBitCount <= limit }
            guard pool.count >= 5 else { continue }
            for length in [5, 7] {
                func extend(_ path: [Int], _ n: Int) {
                    if path.count == length {
                        if n >= 2, path[1] < path[length - 1], Sudoku.sees(path[length - 1], path[0]) { out.append(guarded(.oddagon, path, mask, look: 2)) }
                        return
                    }
                    for c in pool where c > path[0] && !path.contains(c) && Sudoku.sees(c, path[path.count - 1]) {
                        let more = n + (cand[c] & ~mask).nonzeroBitCount
                        if more <= limit { extend(path + [c], more) }
                    }
                }
                for s in pool { extend([s], (cand[s] & ~mask).nonzeroBitCount) }
            }
        }
    }

    // MARK: - Recherche

    /// Quand il ne reste que des preuves par l'absurde, un coup du lot passe s'il a moins de temps que cela : la longueur
    /// médiane de ces preuves sur 893 coups mesurés.
    static let longestGuardian = 16

    struct GuardianFind {
        let pattern: GuardedPattern
        /// Les gardiens, comme nœuds du graphe.
        let options: [Int]
        /// État que chaque gardien impose : `nœud * 2 + 1` = vrai, `nœud * 2` = faux.
        let target: Int
        let beats: Int
    }

    /// La conclusion dont l'explication a le moins de temps, et moins de `below` ; à égalité, la première trouvée.
    func bestGuardian(_ patterns: [GuardedPattern], _ t: ForcingTrees, below: Int = .max) -> GuardianFind? {
        let singles = t.g.nodes.indices.filter { t.trees[$0] != nil }
        var best: GuardianFind?, limit = below, known = Set<[CandidateRef]>()
        for p in patterns {
            // Mêmes gardiens, présentation aussi longue : mêmes conclusions.
            guard p.look + 3 + p.guards.count < limit, known.insert(p.guards).inserted else { continue }
            let options = p.guards.map { t.g.find($0.digit, cell: $0.cell)! }, dist = options.map { t.trees[$0]!.dist }
            // Une seule case gardienne, ou un candidat que chaque gardien exclut sans chaîne (types 1 et 2 de `guardianResult`) :
            // le motif a une conclusion directe, sous son propre nom. Il n'a rien à faire ici.
            guard p.guards.contains(where: { $0.cell != p.guards[0].cell }), !singles.contains(where: { n in dist.allSatisfy { $0[n * 2] == 2 } }) else { continue }
            for node in singles {
                for state in [node * 2, node * 2 + 1] {
                    if state % 2 == 0, options.contains(node) { continue }
                    var beats = p.look + 3 // les gardiens, le but, la conclusion
                    for d in dist {
                        let k = Int(d[state])
                        if k == 0 { beats = limit; break }
                        beats += max(1, k - 1)
                        if beats >= limit { break }
                    }
                    if beats < limit { limit = beats; best = GuardianFind(pattern: p, options: options, target: state, beats: beats) }
                }
            }
        }
        return best
    }

    /// Le plus court des coups du lot (ou de `only`), si son explication a moins de `below` temps.
    func guardianChain(_ only: Tactic?, _ t: ForcingTrees, below: Int = .max) -> CoachStep? {
        let kinds = GuardedPattern.Kind.allCases.filter { only == nil || only == ($0.needsUniqueness ? .deadlyPatternChain : .impossiblePatternChain) }
        let guardian = bestGuardian(guardedPatterns(kinds), t, below: below)
        if only == nil || only == .almostExocet, let near = nearExocet(t, below: guardian?.beats ?? below) { return almostExocetStep(near, t) }
        return guardian.map { guardianStep($0, t) }
    }

    // MARK: - Explication

    func guardianStep(_ f: GuardianFind, _ t: ForcingTrees) -> CoachStep {
        let p = f.pattern, target = t.g.nodes[f.target / 2], isTrue = f.target % 2 == 1
        let places = p.guards.map(\.cell).uniqued(), (look, whole) = patternBeats(p)
        let paint = Paint(cells: places, off: p.guards)
        var aim = Paint(cells: target.cells.cells, otherCells: places.filter { !target.cells.contains($0) }, off: p.guards)
        if isTrue { aim.off.removeAll(where: target.candidates.contains); aim.on = target.candidates } else { aim.excluded = target.candidates }
        let all = look + [
            Beat(.look, Say("Les candidats en plus du motif s'appellent des gardiens. Il y en a %1$@, en bleu, dans ces cases : %2$@.", .number(p.guards.count), .cells(places)), paint: paint),
            Beat(.look, Say("Au moins un gardien est vrai, peut-être plusieurs. Essaie-les tous."), Self.goal(target, isTrue), paint: aim),
        ]
        return forcingStep(p.kind.needsUniqueness ? .deadlyPatternChain : .impossiblePatternChain, branches: f.options.map { t.branch($0, f.target) },
                           eliminations: isTrue ? [] : target.candidates, placements: isTrue ? [Placement(cell: target.cells.first, digit: target.digit)] : [],
                           look: all, openings: Self.openings(f.options.map { t.g.nodes[$0] }),
                           end: [isTrue ? Say("Toutes les possibilités mènent à la même conclusion : %1$@ est vrai.", .node(target))
                                        : Say("Toutes les possibilités mènent à la même conclusion : %1$@ est faux.", .node(target))], paint: whole)
    }

    /// Le motif de départ, avec son nom, puis pourquoi il ne peut pas être complet. Le dernier résultat est l'image d'ensemble.
    func patternBeats(_ p: GuardedPattern) -> ([Beat], Paint) {
        let mask = p.keep.reduce(0, |), digits = Sudoku.digits(mask), n = p.cells.count
        let on = zip(p.cells, p.keep).flatMap { refs([$0], mask: $1) }, faded = p.guards
        let roof = p.guards.map(\.cell).uniqued()
        let missing = Say("Qu'un candidat manque n'y change rien : l'échange doit respecter les règles du sudoku, pas les candidats déjà retirés.")
        switch p.kind {
        case .uniqueRectangle:
            let c = p.cells, outline = [c[0], c[1], c[3], c[2], c[0]]
            var beats = [
                Beat(.look, Say("Le motif de départ est un rectangle unique : quatre coins, %1$@, posés sur deux blocs seulement. Chacun peut recevoir le %2$@ ou le %3$@.", .cells(c), .digit(digits[0]), .digit(digits[1])),
                     paint: Paint(cells: c, on: on, faded: faded, path: outline)),
                Beat(.why, Say("Le motif serait complet si ces quatre cases ne recevaient que le %1$@ et le %2$@. On pourrait alors échanger ces deux chiffres : chaque ligne, colonne et bloc garderait les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible.", .digit(digits[0]), .digit(digits[1])),
                     paint: Paint(cells: [c[0], c[3]], otherCells: [c[1], c[2]], on: on, faded: faded, path: outline)),
            ]
            let holes = digits.map { d in (digit: d, cells: c.filter { cand[$0] & Sudoku.bit(d) == 0 }) }.filter { !$0.cells.isEmpty }
            if !holes.isEmpty {
                let bare = holes.flatMap(\.cells).uniqued()
                beats.append(Beat(role: .why, lines: holes.map { Say("Le %1$@ manque en %2$@.", .digit($0.digit), .cells($0.cells)) } + [missing],
                                  paint: Paint(cells: c.filter { !bare.contains($0) }, otherCells: bare, on: on, faded: faded, path: outline)))
            }
            return (beats, Paint(cells: c, on: on, off: p.guards, path: outline))
        case .extendedRectangle:
            let k = n / 2, one = Array(p.cells[..<k]), two = Array(p.cells[k...]), byRow = Sudoku.row(one[0]) == Sudoku.row(one[1])
            let lines = [one[0], two[0]].map { byRow ? Sudoku.row($0) : 9 + Sudoku.col($0) }
            return ([
                Beat(.look, Say("Le motif de départ est un rectangle étendu. Dans %1$@, les cases %2$@ forment deux rangées de %3$@ cases, face à face.", .units(lines), .cells(p.cells), .number(k)),
                     paint: Paint(units: lines, cells: one, otherCells: two)),
                Beat(.look, Say("Elles n'ont que les chiffres %1$@, à part des candidats en plus en %2$@.", .digits(digits), .cells(roof)),
                     paint: Paint(cells: p.cells, on: on, off: p.guards)),
                Beat(.why, Say("Le motif serait complet si ces cases ne recevaient que ces %1$@ chiffres. Chaque rangée les aurait alors tous. On pourrait échanger les deux rangées, case contre case : chaque ligne, colonne et bloc garderait les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible.", .number(k)),
                     paint: Paint(cells: one, otherCells: two, on: on, faded: faded)),
            ], Paint(cells: p.cells, on: on, off: p.guards))
        case .uniqueLoop:
            let outline = p.cells + [p.cells[0]], even = p.cells.indices.filter { $0 % 2 == 0 }.map { p.cells[$0] }, odd = p.cells.indices.filter { $0 % 2 == 1 }.map { p.cells[$0] }
            // a : le chiffre que les cases de rang pair peuvent toutes recevoir, quand les autres prennent b.
            let straight = even.allSatisfy { cand[$0] & Sudoku.bit(digits[0]) != 0 } && odd.allSatisfy { cand[$0] & Sudoku.bit(digits[1]) != 0 }
            let (a, b) = straight ? (Sudoku.bit(digits[0]), Sudoku.bit(digits[1])) : (Sudoku.bit(digits[1]), Sudoku.bit(digits[0]))
            var swap = [Say("On pourrait alors échanger le %1$@ et le %2$@ tout le long de la boucle, sans rien toucher d'autre. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible.", .digit(digits[0]), .digit(digits[1]))]
            if on.count < 2 * n { swap.append(missing) }
            return ([
                Beat(.look, Say("Le motif de départ est une boucle unique : %1$@. On passe d'une case à la suivante par la ligne, puis par la colonne, et ainsi de suite. Chaque case peut recevoir le %2$@ ou le %3$@.", .cells(p.cells), .digit(digits[0]), .digit(digits[1])),
                     paint: Paint(cells: p.cells, on: on, faded: faded, path: outline)),
                Beat(.look, Say("Colorie les cases en alternant deux couleurs. Chaque ligne, chaque colonne et chaque bloc contient une case de chaque couleur, ou aucune case de la boucle."),
                     paint: Paint(cells: even, otherCells: odd, path: outline)),
                Beat(.why, Say("Si la boucle ne recevait que le %1$@ et le %2$@, ces deux chiffres alterneraient. Chaque ligne, colonne ou bloc touché aurait donc un %1$@ et un %2$@.", .digit(digits[0]), .digit(digits[1])),
                     paint: Paint(cells: even, otherCells: odd, on: refs(even, mask: a), off: refs(odd, mask: b), faded: faded, path: outline)),
                Beat(role: .why, lines: swap, paint: Paint(cells: even, otherCells: odd, on: refs(odd, mask: a), off: refs(even, mask: b), faded: faded, path: outline)),
            ], Paint(cells: p.cells, on: on, off: p.guards, path: outline))
        case .bugPlusN:
            let kept = Dictionary(uniqueKeysWithValues: zip(p.cells, p.keep)), here = roof.flatMap { refs([$0], mask: kept[$0]!) }
            return ([
                Beat(.look, Say("Le motif de départ est un BUG : toutes les cases vides ont exactement deux candidats, sauf %1$@. Garde aussi deux candidats dans ces cases, et mets de côté les candidats en plus.", .cells(roof)),
                     paint: Paint(cells: roof, otherCells: bivalue, on: here, faded: faded)),
                Beat(.look, Say("Compte les candidats gardés. Dans chaque ligne, chaque colonne et chaque bloc, chaque chiffre qui manque a exactement deux places."),
                     paint: Paint(cells: p.cells, on: on, faded: faded)),
            ] + mateBeats(p.cells, { kept[$0]! }), Paint(cells: roof, on: here, off: p.guards))
        case .brokenWing:
            let d = digits[0], outline = p.cells + [p.cells[0]], last = p.units[n - 1]
            let open = p.units.filter { inUnit($0, d).count > 2 }.sorted(), turn = p.cells.map { CandidateRef(cell: $0, digit: d) }
            return ([
                Beat(.look, Say("Le motif de départ est une aile brisée. Ne regarde que le %1$@ et suis la boucle %2$@ : chaque case voit la suivante, et la dernière voit la première. Elle a %3$@ cases, un nombre impair.", .digit(d), .cells(p.cells), .number(n)),
                     paint: Paint(cells: p.cells, on: on, path: outline)),
                Beat(.look, Say("Chaque pas de la boucle suit une ligne, une colonne ou un bloc. Le %1$@ n'y a que les deux cases du pas, sauf dans %2$@ : là, il a des places de plus, en bleu.", .digit(d), .units(open)),
                     paint: Paint(cells: p.cells, on: on, off: p.guards, otherUnits: open, path: outline)),
                Beat(.why, Say("Suppose qu'aucune place en plus ne contienne le %1$@. À chaque pas, une des deux cases l'aurait et l'autre non : il faudrait alterner. Avec %2$@ cases, %3$@ et %4$@ seraient pareilles, alors qu'elles se suivent aussi. C'est impossible.", .digit(d), .number(n), .cell(p.cells[0]), .cell(p.cells[n - 1])),
                     paint: Paint(units: [last], cells: [p.cells[0], p.cells[n - 1]], on: turn.indices.filter { $0 % 2 == 0 }.map { turn[$0] },
                                  excluded: p.guards, faded: turn.indices.filter { $0 % 2 == 1 }.map { turn[$0] }, path: outline)),
            ], Paint(cells: p.cells, otherCells: roof, on: on, off: p.guards, path: outline))
        case .oddagon:
            let outline = p.cells + [p.cells[0]], turn = p.cells.enumerated().map { CandidateRef(cell: $1, digit: digits[$0 % 2]) }
            return ([
                Beat(.look, Say("Le motif de départ est un oddagone, une boucle impaire à deux chiffres : %1$@. Chaque case voit la suivante, et la dernière voit la première. Le %2$@ et le %3$@ sont possibles dans toutes.", .cells(p.cells), .digit(digits[0]), .digit(digits[1])),
                     paint: Paint(cells: p.cells, on: on, faded: faded, path: outline)),
                Beat(.why, Say("Avec ces deux chiffres seulement, il faudrait alterner d'une case à la suivante. La boucle a %1$@ cases, un nombre impair : la dernière aurait le même chiffre que la première, alors qu'elles se voient. C'est impossible.", .number(n)),
                     paint: Paint(cells: [p.cells[0], p.cells[n - 1]], on: turn, faded: on.filter { !turn.contains($0) } + faded, path: outline)),
            ], Paint(cells: p.cells, on: on, off: p.guards, path: outline))
        }
    }

    // MARK: - Presque Exocet

    struct NearExocet {
        /// La place qui gêne, et son nœud.
        let blocker: CandidateRef, start: Int
        /// La grille sans elle.
        let board: CoachBoard
        let reading: ExocetReading
        /// Le même Exocet existe déjà avec cette place : elle gêne seulement une de ses règles.
        let present: Bool
        /// Ce que l'Exocet montre avant le retrait, puis le retrait lui-même (en dernier).
        let hits: [ExocetHit]
        let target: CandidateRef
        let beats: Int
    }

    /// Formes cherchées : deux cibles proches, ou une seule. Le Senior et le double demandent trop de temps avant la chaîne.
    private static let nearForms: [ExocetForm] = [.diagonal, .aligned, .stacked, .single]
    /// Temps d'un presque Exocet sans la règle ni la chaîne : la place mise de côté, le but, six temps d'Exocet, la conclusion.
    private static let nearFrame = 9

    /// Le presque Exocet le plus court, en moins de `below` temps ; à égalité, le premier trouvé.
    func nearExocet(_ t: ForcingTrees, below: Int) -> NearExocet? {
        var best: NearExocet?, limit = below
        // Une chaîne de un lien, et une règle sans phrase propre : on ne fait pas plus court.
        guard Self.nearFrame + 1 < limit else { return nil }
        let readings = [false, true].flatMap { turned in (0..<3).map { band in exocetsInBand(turned, band, Self.nearForms).compactMap(reading) } }
        // Ce qu'un Exocet retire sans aide n'est pas à démontrer ici.
        let direct = Set(readings.flatMap { $0 }.flatMap(exocetHits).flatMap(\.refs))
        for (turned, band, blocker) in exocetBlockers(readings) {
            let start = t.g.find(blocker.digit, cell: blocker.cell)!, dist = t.trees[start]!.dist
            var left = cand
            left[blocker.cell] &= ~Sudoku.bit(blocker.digit)
            guard left[blocker.cell] != 0 else { continue } // seul candidat : il est vrai, il n'y a pas deux cas
            let b = CoachBoard(CoachSolver(values: values, candidates: left, givens: givens, uniqueness: uniqueness))
            for r in b.exocetsInBand(turned, band, Self.nearForms).compactMap(b.reading) {
                let hits = b.exocetHits(r)
                for (i, h) in hits.enumerated() {
                    // Les règles qui suivent s'appuient sur ce que les cibles et la base ont déjà perdu : on le montre aussi.
                    let before = h.rule.rawValue < ExocetRule.targetPairing.rawValue ? [] : hits[..<i].filter { $0.rule.rawValue <= ExocetRule.basePairing.rawValue }
                    var said = Set<Say>()
                    let own = (before + [h]).filter { !$0.lines.filter { said.insert($0).inserted }.isEmpty }.count
                    guard Self.nearFrame + own + 1 < limit else { continue }
                    for x in h.refs where !direct.contains(x) {
                        let k = Int(dist[t.g.find(x.digit, cell: x.cell)! * 2]), beats = Self.nearFrame + own + k - 1
                        guard k > 0, beats < limit else { continue }
                        limit = beats
                        let present = readings[(turned ? 3 : 0) + band].contains { $0.base == r.base && $0.targets == r.targets && $0.parts[0].columns == r.parts[0].columns }
                        best = NearExocet(blocker: blocker, start: start, board: b, reading: r, present: present, hits: before + [h], target: x, beats: beats)
                    }
                }
            }
        }
        return best
    }

    /// Les places à essayer, bande par bande. D'abord celles qui touchent un Exocet présent : base, cibles, zones suivies, et
    /// cases des trois blocs (compagnes et miroirs). Puis celles dont l'absence en ferait naître un, de trois façons :
    /// - une place de trop, hors de la bande, pour un chiffre de la base (condition C) ;
    /// - une compagne qui a encore un seul candidat de la base ;
    /// - un cinquième candidat dans la base, présent dans une seule de ses deux cases.
    private func exocetBlockers(_ readings: [[ExocetReading]]) -> [(turned: Bool, band: Int, ref: CandidateRef)] {
        var out: [(turned: Bool, band: Int, ref: CandidateRef)] = []
        for turned in [false, true] { for band in 0..<3 {
            func at(_ l: Int, _ k: Int) -> Int { turned ? k * 9 + l : l * 9 + k }
            func holds(_ c: Int) -> UInt16 { values[c] != 0 ? Sudoku.bit(values[c]) : cand[c] }
            var spots = [[UInt16]](repeating: [UInt16](repeating: 0, count: 9), count: 10)
            for l in 0..<9 where l / 3 != band { for k in 0..<9 { for d in Sudoku.digits(holds(at(l, k))) { spots[Int(d)][k] |= 1 << UInt16(l) } } }
            var known = Set<CandidateRef>()
            func add(_ c: Int, _ d: UInt8) {
                let r = CandidateRef(cell: c, digit: d)
                if known.insert(r).inserted { out.append((turned, band, r)) }
            }
            for r in readings[(turned ? 3 : 0) + band] {
                let e = r.parts[0]
                for l in 0..<9 { for k in 0..<9 where values[at(l, k)] == 0 {
                    // Dans la bande, un miroir regarde tous les chiffres. Ailleurs, seuls comptent ceux de la base, dans les zones suivies.
                    guard l / 3 == band || e.columns.contains(k) else { continue }
                    for d in Sudoku.digits(l / 3 == band ? cand[at(l, k)] : cand[at(l, k)] & e.mask) { add(at(l, k), d) }
                } }
            }
            for line in band * 3..<band * 3 + 3 { for stack in 0..<3 { for skip in 0..<3 {
                let base = (0..<3).filter { $0 != skip }.map { at(line, stack * 3 + $0) }
                guard base.allSatisfy({ values[$0] == 0 }) else { continue }
                let full = union(base), size = full.nonzeroBitCount
                guard (3...5).contains(size) else { continue }
                // Base de cinq chiffres : il faut en ôter un, qui n'est que dans une case.
                let lone = cand[base[0]] ^ cand[base[1]]
                let options: [(mask: UInt16, gone: UInt8?)] = size < 5 ? [(full, nil)] : Sudoku.digits(lone).map { (full & ~Sudoku.bit($0), $0) }
                let others = (0..<3).filter { $0 != stack }
                for (mask, gone) in options { for i in 0..<9 {
                    let columns = [stack * 3 + skip, others[0] * 3 + i / 3, others[1] * 3 + i % 3]
                    let around = (band * 3..<band * 3 + 3).filter { $0 != line }.flatMap { l in columns[1...].map { at(l, $0) } }
                    let near = around.filter { holds($0) & mask != 0 }
                    guard (1...3).contains(near.count) else { continue }
                    var free: [UInt8] = []
                    for d in Sudoku.digits(mask) where Exocet.complete(columns.map { spots[Int(d)][$0] }) { free.append(d); if free.count > 2 { break } }
                    // Il doit rester deux cibles et aucun chiffre libre, ou une cible et un chiffre libre.
                    let goal = near.count, filled = near.contains { values[$0] != 0 }
                    if let gone {
                        if !filled, goal == 2 ? free.isEmpty : goal == 1 && free.count == 1 { add(base.first { cand[$0] & Sudoku.bit(gone) != 0 }!, gone) }
                        continue
                    }
                    if !filled, free.count == (goal == 2 ? 1 : goal == 1 ? 2 : 9) {
                        for d in free {
                            for (j, k) in columns.enumerated() { for l in 0..<9 where spots[Int(d)][k] >> UInt16(l) & 1 == 1 && values[at(l, k)] == 0 {
                                var m = columns.map { spots[Int(d)][$0] }
                                m[j] &= ~(1 << UInt16(l))
                                if !Exocet.complete(m) { add(at(l, k), d) }
                            } }
                        }
                    }
                    if goal > 1, free.count == (goal == 3 ? 0 : 1) {
                        for c in near where values[c] == 0 && (cand[c] & mask).nonzeroBitCount == 1 && near.allSatisfy({ $0 == c || values[$0] == 0 }) {
                            add(c, Sudoku.digits(cand[c] & mask)[0])
                        }
                    }
                } }
            } } }
        } }
        return out
    }

    func almostExocetStep(_ n: NearExocet, _ t: ForcingTrees) -> CoachStep {
        let o = t.g.nodes[n.start], x = InferenceNode(n.target.digit, cell: n.target.cell), aside = [n.blocker]
        let form = switch (n.reading.form, n.present) {
        case (.single, true): Say("La grille contient un Exocet à une cible. Sans ce candidat, il donnerait un retrait de plus.")
        case (.single, false): Say("Sans ce candidat, la grille contiendrait un Exocet à une cible.")
        case (.diagonal, true): Say("La grille contient un Exocet. Sans ce candidat, il donnerait un retrait de plus.")
        case (.diagonal, false): Say("Sans ce candidat, la grille contiendrait un Exocet.")
        case (_, true): Say("La grille contient un Exocet à cibles alignées. Sans ce candidat, il donnerait un retrait de plus.")
        case (_, false): Say("Sans ce candidat, la grille contiendrait un Exocet à cibles alignées.")
        }
        var look = [
            Beat(.look, Say("Mets de côté un seul candidat : %1$@.", .node(o)), form,
                 paint: Paint(cells: [n.blocker.cell], otherCells: n.reading.base + n.reading.targets.filter { $0 != n.blocker.cell }, faded: aside)),
            Beat(.look, Say("Il y a deux cas : ce candidat est faux, ou il est vrai."), Self.goal(x, false), paint: Paint(cells: [n.blocker.cell], otherCells: [n.target.cell], excluded: [n.target], faded: aside)),
        ]
        // Premier cas : l'explication de l'Exocet, sur la grille sans ce candidat. Son dernier temps annonce tous ses retraits : on ne garde que le but.
        let inner = n.board.exocetStep(.almostExocet, n.reading, n.hits), exocet = inner.beats.dropLast()
        for (i, b) in exocet.enumerated() {
            var paint = b.paint
            paint.faded += aside
            look.append(Beat(role: b.role, lines: (i == 0 ? [Say("Premier cas : ce candidat est faux.")] : []) + b.lines, paint: paint))
        }
        var whole = inner.overview
        whole.showsResult = false
        whole.off.append(n.blocker)
        return forcingStep(.almostExocet, branches: [t.branch(n.start, t.g.find(x.digit, cell: n.target.cell)! * 2)], eliminations: [n.target], placements: [],
                           look: look, openings: [Say("Second cas. Reviens à la grille de départ. Si %1$@ est vrai :", .node(o))],
                           end: [Say("Dans les deux cas, %1$@ est faux.", .node(x))], paint: whole)
    }
}

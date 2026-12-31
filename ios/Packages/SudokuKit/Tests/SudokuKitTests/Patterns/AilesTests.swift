import Testing
@testable import SudokuKit

/// Lot Ailes : paire et triplet presque verrouillés, paires à distance dans une bande, ERIP, ailes M, S, H, L et ALS-W.
@Suite("Coach : ailes")
struct AilesTests {
    static let wings: [Tactic] = [.mWing, .sWing, .hWing, .lWing, .alsWWing]
    static let tactics: [Tactic] = [.almostLockedPair, .almostLockedTriple, .chuteRemotePair, .erip] + wings

    // MARK: - États

    /// Grille vide, candidats au complet sauf ceux qu'on donne ; `values` : chiffres posés.
    static func state(_ cands: [Int: [UInt8]] = [:], values: [Int: UInt8] = [:], remove: [(UInt8, [Int])] = []) -> CoachSolver {
        var v = [UInt8](repeating: 0, count: 81)
        for (c, d) in values { v[c] = d }
        var c = CoachSolver(values: v, givens: nil).candidates
        for (d, cells) in remove { for x in cells { c[x] &= ~Sudoku.bit(d) } }
        for (x, ds) in cands { c[x] = ds.reduce(0) { $0 | Sudoku.bit($1) } }
        return CoachSolver(values: v, candidates: c, givens: nil)
    }

    /// Par `step(using:)`, puis par la recherche elle-même.
    static func found(_ s: CoachSolver, _ t: Tactic) -> Set<CandidateRef>? {
        let direct = CoachBoard.stages.first { $0.tactics.contains(t) }?.find(CoachBoard(s), t).map { Set($0.eliminations) }
        #expect(direct == s.step(using: t).map { Set($0.eliminations) })
        return direct
    }
    static func at(_ d: UInt8, _ cells: Int...) -> [CandidateRef] { cells.map { CandidateRef(cell: $0, digit: d) } }

    /// Grille à crayon des forums : 81 groupes de candidats ; un seul chiffre = case remplie.
    static func pencil(_ text: String) throws -> CoachSolver {
        let cells = text.split(whereSeparator: { " \n".contains($0) }).map { $0.compactMap { UInt8($0.wholeNumberValue!) } }
        try #require(cells.count == 81)
        return CoachSolver(values: cells.map { $0.count == 1 ? $0[0] : 0 }, candidates: cells.map { $0.count == 1 ? 0 : $0.reduce(0) { $0 | Sudoku.bit($1) } }, givens: nil)
    }

    /// Adresse « S9B… » de sudokuwiki : deux signes par case en base 36. 1 à 9 : départ ; 10 à 18 : posé ; ensuite 18 + candidats (bit 0 = 1).
    static func wiki(_ code: String) throws -> CoachSolver {
        let signs = Array(code.dropFirst(3))
        try #require(signs.count == 162)
        let n = (0..<81).map { Int(String(signs[$0 * 2 ..< $0 * 2 + 2]), radix: 36)! }
        return CoachSolver(values: n.map { $0 > 18 ? 0 : UInt8($0 > 9 ? $0 - 9 : $0) }, candidates: n.map { $0 > 18 ? UInt16($0 - 18) : 0 }, givens: nil)
    }

    /// Tous les coups de cette technique, l'un après l'autre.
    static func all(_ s: CoachSolver, _ t: Tactic) -> [CoachStep] {
        var s = s, out: [CoachStep] = []
        while out.count < 60, let x = s.step(using: t) { out.append(x); s.apply(x) }
        return out
    }

    // MARK: - Exemples publiés

    /// http://forum.enjoysudoku.com/almost-locked-pair-and-almost-locked-triple-t39348.html, premier exemple :
    /// {1, 6} en ligne 3 et bloc 3 ; 1 retiré de L3C1 et L3C6, 6 de L3C6, 9 de L2C9.
    static let ghfickPair = """
    6 1235 258 189 1238 7 359 2359 4 1238 123 4 5 12368 12689 7 239 169 1237 9 257 16 4 126 356 8 156
    179 8 679 2 1567 1469 4569 4579 3 179 147 3 146789 15678 14689 2 4579 56789 5 247 2679 46789 678 3 4689 1 6789
    2378 2357 1 478 9 248 3458 6 578 4 237 2789 678 2678 5 1 379 789 789 6 5789 3 178 148 4589 4579 2
    """
    /// Même page, second exemple : {5, 6, 9} en ligne 5 et bloc 6, dix retraits.
    static let ghfickTriple = """
    5 12678 1467 9 12478 1478 3 1267 267 2789 3 1679 1278 12578 1578 12569 125679 4 2479 1279 1479 1237 6 13457 1259 8 2579
    1 56789 35679 4 789 2 569 569 35689 4789 56789 2 178 3 178 14569 14569 5689 3489 89 349 5 189 6 7 1249 2389
    6 1257 1357 1237 12457 9 8 2457 257 2379 2579 8 2367 2457 3457 24569 245679 1 279 4 1579 12678 12578 1578 2569 3 25679
    """

    @Test func forumAlmostLocked() throws {
        let pair = Self.all(try Self.pencil(Self.ghfickPair), .almostLockedPair)
        #expect(pair.contains { Set($0.eliminations) == Set(Self.at(1, 18, 23) + Self.at(6, 23) + Self.at(9, 17)) })
        let triple = Self.all(try Self.pencil(Self.ghfickTriple), .almostLockedTriple)
        let want = Self.at(5, 35) + Self.at(6, 35) + Self.at(9, 35, 52, 53) + Self.at(4, 36) + Self.at(7, 36, 37) + Self.at(8, 36, 37)
        let step = try #require(triple.first { $0.overview.units == [23] && $0.overview.otherUnits == [4] })
        #expect(Set(step.eliminations) == Set(want), "\(step.eliminations)")
    }

    /// Les trois exemples de https://www.sudokuwiki.org/Chute_Remote_Pairs, et celui qui retire les deux chiffres.
    @Test func wikiChutes() throws {
        let one = try Self.wiki("S9B2j0b5v0962050f2i0c0i5u0e560c566201022i060c0a644c62050i03095u4a054c2d062b0e5u0f03440a0i2c040l040l0g060i0c08052c032c0e4a560r091f08050i1m010c2k2k360f0a0d020i070e0c0h")
        #expect(Self.all(one, .chuteRemotePair).contains { $0.overview.cells == [7, 18] && Set($0.eliminations) == Set(Self.at(4, 0, 24)) }) // L1C8 et L3C1 = {4, 7}
        let two = try Self.wiki("S9B2b0b5v0962050f2i0c0i5u0e560c566201020d060c0a5w445u050i03095u4a054c2d062b0e5u0f03440a0i2c040l040l0g060i0c08052c032c0e4a560r091f08050i1m010c2k2k360f0a0d020i070e0c0h")
        #expect(Self.all(two, .chuteRemotePair).contains { $0.overview.cells == [23, 40] && Set($0.eliminations) == Set(Self.at(2, 22, 32)) }) // L3C6 et L5C5 = {2, 8}
        let three = try Self.wiki("S9B0c057u0f0h0b7u010g0a7u0f050703bg0sb80g02080i0d01030f0e06d69q020e9eb72eb7b6019g0d0c9ec405c40e9e9k0a06087o2e040b0f05080a0d07090c4a5u2b0c09060e0s0l7u037n0g0b0e1n081f")
        #expect(Self.all(three, .chuteRemotePair).contains { $0.overview.cells == [32, 46] && Set($0.eliminations) == Set(Self.at(9, 28, 29)) }) // L4C6 et L6C2 = {7, 9}
        let both = try Self.wiki("S9B310z31030i060h102i0306302s4i6i01092i2i0i0801102i100c0f2302273m1z092i080n090h1r381j2b2i0l050z0713044p4j7o067r2r0c2r0i0d02060z0h0h04091u1v0z0c07021g0z1g080g03820d7n")
        let step = try #require(Self.all(both, .chuteRemotePair).first { Set($0.overview.cells) == [17, 18] }) // L2C9 et L3C1 = {4, 7}
        #expect(Set(step.eliminations).isSuperset(of: Self.at(4, 11) + Self.at(7, 11)))
    }

    /// http://forum.enjoysudoku.com/local-wing-t34685.html : (2)r1c8 = (2-6)r6c8 = (6-7)r4c7 = (7)r1c7 => -2 r1c7.
    static let localWing = """
    37 9 457 1 6 34 2457 28 24578 2 46 467 8 9 5 1 3 47 13 8 145 7 2 34 45 9 6
    568 46 2 34 348 9 567 1 57 59 1 3 6 7 2 8 4 59 689 7 468 5 148 18 3 26 29
    4 23 168 39 5 18 269 7 128 168 5 9 2 148 7 46 68 3 178 23 178 349 1348 6 249 5 1248
    """
    /// http://forum.enjoysudoku.com/m-wings-m-rings-exemplars-examples-t30030.html : (4=7)r3c7 - r3c1 = (7-4)r8c1 = (4)r89c3 => r3c3<>4.
    /// Le dernier lien est groupé : le moteur la trouve, sous le nom de chaîne groupée.
    static let medusaWing = """
    489 489 5 6 7 1 248 289 3 3 17 189 2 4 5 78 6 89 467 2 46 9 8 3 47 5 1
    1689 89 689 4 39 2 5 1378 78 248 458 7 1 35 6 9 238 248 1249 459 3 7 59 8 6 12 24
    89 6 289 3 1 7 28 4 5 478 3 248 5 6 49 1 2789 2789 5 17 14 8 2 49 3 79 6
    """
    /// http://forum.enjoysudoku.com/hybrid-wings-work-in-progress-t34212.html, « H2 » : 8 r7c4 -8- r1c4 -2- r1c6 =2= r8c6 =1= r7c4 => r7c4<>8.
    static let hybridWing = """
    13 5 13 28 278 278 9 6 4 4 6 7 9 1 5 2 8 3 9 2 8 3 6 4 1 7 5
    13568 4 2 158 3789 1789 568 59 689 13568 389 1359 4 389 189 568 2 7 58 7 59 258 289 6 3 4 1
    7 89 6 18 5 3 4 19 2 358 389 3459 6 2489 1289 7 1359 89 2 1 3459 7 489 89 568 359 689
    """

    @Test func forumWings() throws {
        #expect(Self.all(try Self.pencil(Self.localWing), .lWing).contains { $0.eliminations.contains(Self.at(2, 6)[0]) })
        #expect(Self.all(try Self.pencil(Self.hybridWing), .hWing).contains { $0.eliminations.contains(Self.at(8, 57)[0]) })
        #expect(Self.all(try Self.pencil(Self.medusaWing), .groupedAIC).contains { $0.eliminations.contains(Self.at(4, 20)[0]) })
    }

    // MARK: - Un nom, une forme

    enum Kind { case cell, zone, set }
    /// Une chaîne écrite à la main : (genre, case de départ, chiffre, case d'arrivée, chiffre) pour chaque lien fort. Les liens faibles s'en déduisent.
    static func chain(_ strong: [(Kind, Int, UInt8, Int, UInt8)]) -> [InferenceLink] {
        var out: [InferenceLink] = []
        for (k, a, d, b, e) in strong {
            let from = InferenceNode(d, cell: a), to = InferenceNode(e, cell: b)
            if let last = out.last?.to { out.append(InferenceLink(from: last, to: from, isStrong: false, reason: last.cells == from.cells ? .cell(a) : .unit(0))) }
            let why: LinkReason = switch k {
            case .cell: .cell(a)
            case .zone: .unit(0)
            case .set: .lockedSet(cells: CellSet([a, b]), digits: [d, e, 9])
            }
            out.append(InferenceLink(from: from, to: to, isStrong: true, reason: why))
        }
        return out
    }
    /// Le nom, lu dans un sens puis dans l'autre.
    static func name(_ strong: (Kind, Int, UInt8, Int, UInt8)...) -> Tactic {
        let links = chain(strong), back = links.reversed().map { InferenceLink(from: $0.to, to: $0.from, isStrong: $0.isStrong, reason: $0.reason) }
        let t = CoachBoard.name(links, ring: false)
        #expect(CoachBoard.name(back, ring: false) == t)
        return t
    }

    @Test func mWing() {
        #expect(Self.name((.cell, 0, 1, 0, 2), (.zone, 1, 2, 2, 2), (.zone, 2, 1, 3, 1)) == .mWing) // (1=2) - 2=(2-1)=1
        #expect(Self.name((.cell, 0, 1, 0, 2), (.zone, 1, 2, 2, 2), (.zone, 2, 3, 3, 3)) != .mWing) // un troisième chiffre au bout
        #expect(Self.name((.zone, 0, 1, 1, 1), (.zone, 1, 2, 2, 2), (.zone, 2, 1, 3, 1)) != .mWing) // pas de case à deux candidats
    }

    @Test func sWing() {
        #expect(Self.name((.zone, 0, 1, 1, 1), (.cell, 2, 1, 2, 2), (.zone, 3, 2, 4, 2)) == .sWing) // 1=1 - (1=2) - 2=2
        #expect(Self.name((.zone, 0, 1, 1, 1), (.zone, 2, 1, 2, 2), (.zone, 3, 2, 4, 2)) != .sWing) // au milieu, pas une case à deux candidats
        #expect(Self.name((.cell, 0, 1, 0, 2), (.zone, 1, 2, 2, 2), (.zone, 3, 2, 4, 2)) != .sWing) // la case est au bout
    }

    @Test func hWing() {
        #expect(Self.name((.cell, 0, 1, 0, 2), (.zone, 1, 2, 2, 2), (.zone, 2, 3, 3, 3)) == .hWing) // (1=2) - 2=(2-3)=3
        #expect(Self.name((.cell, 0, 1, 0, 2), (.cell, 1, 2, 1, 3), (.zone, 2, 3, 3, 3)) == .hWing) // (1=2) - (2=3) - 3=3
        #expect(Self.name((.cell, 0, 1, 0, 2), (.cell, 1, 2, 1, 1), (.zone, 2, 1, 3, 1)) == .hWing) // (1=2) - (2=1) - 1=1
        #expect(Self.name((.cell, 0, 1, 0, 2), (.zone, 1, 2, 2, 2), (.zone, 3, 2, 4, 2)) == .hWing) // (1=2) - 2=2 - 2=2
        #expect(Self.name((.cell, 0, 1, 0, 2), (.zone, 1, 2, 2, 2), (.cell, 3, 2, 3, 1)) == .wWing) // une case à chaque bout
        #expect(Self.name((.cell, 0, 1, 0, 2), (.cell, 1, 2, 1, 3), (.cell, 2, 3, 2, 1)) == .xyChain) // trois cases : XY-Wing
    }

    @Test func lWing() {
        #expect(Self.name((.zone, 0, 1, 1, 1), (.zone, 1, 2, 2, 2), (.zone, 2, 3, 3, 3)) == .lWing) // 1=(1-2)=(2-3)=3
        #expect(Self.name((.zone, 0, 1, 1, 1), (.zone, 1, 2, 2, 2), (.zone, 3, 2, 4, 2)) == .lWing) // 1=(1-2)=2 - 2=2
        #expect(Self.name((.zone, 0, 1, 1, 1), (.zone, 1, 2, 2, 2), (.zone, 2, 1, 3, 1)) == .lWing) // 1=(1-2)=(2-1)=1
        #expect(Self.name((.zone, 0, 1, 1, 1), (.zone, 2, 1, 3, 1), (.zone, 4, 1, 5, 1)) == .xChain) // un seul chiffre
    }

    @Test func alsWWing() {
        #expect(Self.name((.set, 0, 1, 1, 2), (.zone, 2, 2, 3, 2), (.cell, 4, 2, 4, 1)) == .alsWWing)
        #expect(Self.name((.set, 0, 1, 1, 2), (.zone, 2, 2, 3, 2), (.set, 4, 2, 5, 1)) == .alsWWing)
        #expect(Self.name((.set, 0, 1, 1, 2), (.zone, 2, 2, 3, 2), (.set, 4, 2, 5, 3)) == .alsAIC) // les bouts n'ont pas le même chiffre
        #expect(Self.name((.set, 0, 1, 1, 2), (.zone, 1, 3, 3, 3), (.set, 4, 3, 5, 1)) == .alsAIC) // on change de chiffre dans une case
        #expect(Self.name((.zone, 0, 1, 1, 1), (.set, 2, 1, 3, 2), (.zone, 4, 2, 5, 2)) == .alsAIC) // l'ensemble est au milieu
        #expect(Self.name((.set, 0, 1, 1, 2), (.cell, 2, 2, 2, 3), (.set, 3, 3, 4, 1)) == .alsXYWing) // pas de zone au milieu
    }

    /// Boucles, chaînes plus longues, groupes, ou départ égal à l'arrivée : ce ne sont pas des ailes.
    @Test func notAWing() {
        let m = Self.chain([(.cell, 0, 1, 0, 2), (.zone, 1, 2, 2, 2), (.zone, 2, 1, 3, 1)])
        let close = InferenceLink(from: m[4].to, to: m[0].from, isStrong: false, reason: .unit(0))
        #expect(CoachBoard.name(m + [close], ring: true) == .aic)
        #expect(Self.name((.cell, 0, 1, 0, 2), (.zone, 1, 2, 2, 2), (.zone, 2, 1, 0, 1)) == .aic) // revient sur son départ : un placement
        #expect(Self.name((.cell, 0, 1, 0, 2), (.zone, 1, 2, 2, 2), (.zone, 2, 3, 3, 3), (.zone, 3, 1, 4, 1)) == .aic)
        let group = InferenceNode(1, CellSet([3, 4]))
        let grouped = m.dropLast() + [InferenceLink(from: m[4].from, to: group, isStrong: true, reason: .unit(0))]
        #expect(CoachBoard.name(Array(grouped), ring: false) == .groupedAIC)
        let als = Self.chain([(.set, 0, 1, 1, 2), (.zone, 2, 2, 3, 2), (.set, 4, 2, 5, 1)])
        #expect(CoachBoard.name(als + [InferenceLink(from: als[4].to, to: als[0].from, isStrong: false, reason: .unit(0))], ring: true) == .alsAIC)
    }

    // MARK: - Un presque-motif par condition

    @Test func almostLockedPairNeedsEachCondition() {
        // Ligne 1 : L1C5 = {1, 2}. Bloc 1 : hors de la ligne 1, le 1 et le 2 ne sont qu'en L2C1.
        let gone = [10, 11, 18, 19, 20]
        func t(_ a: [UInt8] = [1, 2], values: [Int: UInt8] = [:], gone: [Int], also: [(UInt8, [Int])] = []) -> Set<CandidateRef>? {
            Self.found(Self.state([4: a], values: values, remove: [(1, gone), (2, gone)] + also), .almostLockedPair)
        }
        let want = Set(Self.at(1, 3, 5, 6, 7, 8) + Self.at(2, 3, 5, 6, 7, 8) + (UInt8(3)...9).flatMap { Self.at($0, 9) })
        #expect(t(gone: gone) == want)
        #expect(t([1, 2, 3], gone: gone) == nil) // trois candidats
        #expect(t(gone: Array(gone.dropLast())) == nil) // une seconde case dans le bloc
        #expect(t(gone: gone, also: [(1, [0, 1, 2]), (2, [0, 1, 2])]) == nil) // rien au croisement
        #expect(t(values: [19: 1], gone: [10, 11, 18, 20]) == nil) // le 1 est déjà posé dans le bloc
        // Miroir : la case est dans le bloc, la case unique dans la ligne.
        let row = [3, 5, 6, 7, 8]
        #expect(Self.found(Self.state([9: [1, 2]], remove: [(1, row), (2, row)]), .almostLockedPair)
            == Set(Self.at(1, 10, 11, 18, 19, 20) + Self.at(2, 10, 11, 18, 19, 20) + (UInt8(3)...9).flatMap { Self.at($0, 4) }))
    }

    @Test func almostLockedTripleNeedsEachCondition() {
        let gone = [11, 18, 19, 20]
        func t(_ a: [UInt8], _ b: [UInt8], gone: [Int]) -> Set<CandidateRef>? {
            Self.found(Self.state([4: a, 7: b], remove: [(1, gone), (2, gone), (3, gone)]), .almostLockedTriple)
        }
        let want = Set((UInt8(1)...3).flatMap { Self.at($0, 3, 5, 6, 8) } + (UInt8(4)...9).flatMap { Self.at($0, 9, 10) })
        #expect(t([1, 2], [2, 3], gone: gone) == want)
        #expect(t([1, 2, 3], [1, 2, 3], gone: gone) == want)
        #expect(t([1, 2], [1, 2], gone: gone) == nil) // une paire nue, pas un groupe à trois chiffres
        #expect(t([1, 2], [3, 4], gone: gone) == nil) // quatre chiffres
        #expect(t([1, 2], [2, 3], gone: Array(gone.dropLast())) == nil) // trois cases dans le bloc
        // Quatre chiffres, tous enfermés dans deux cases du bloc : vrai aussi, mais ce n'est plus un triplet.
        #expect(Self.found(Self.state([4: [1, 2], 7: [3, 4]], remove: (UInt8(1)...4).map { ($0, gone) }), .almostLockedTriple) == nil)
    }

    @Test func chuteNeedsEachCondition() {
        // L1C1 et L2C4 = {1, 2}. Troisième bloc : le 1 manque sur la ligne 3.
        let twins: [Int: [UInt8]] = [0: [1, 2], 12: [1, 2]]
        func t(_ cands: [Int: [UInt8]], _ remove: [(UInt8, [Int])], _ tactic: Tactic = .chuteRemotePair) -> Set<CandidateRef>? {
            Self.found(Self.state(cands, remove: remove), tactic)
        }
        let away = [24, 25, 26]
        #expect(t(twins, [(1, away)]) == Set(Self.at(2, 3, 4, 5, 9, 10, 11)))
        #expect(t(twins, [(1, away)], .erip) == nil)
        #expect(t(twins, [(1, [24, 25])]) == nil) // le 1 reste possible en L3C9
        #expect(t([0: [1, 2], 12: [1, 3]], [(1, away)]) == nil) // pas les mêmes candidats
        #expect(t([0: [1, 2], 12: [1, 2, 3]], [(1, away)]) == nil)
        #expect(t([0: [1, 2], 3: [1, 2]], [(1, away)]) == nil) // elles se voient, sur la ligne
        #expect(t([0: [1, 2], 10: [1, 2]], [(1, away)]) == nil) // ou dans le bloc : une paire nue
        #expect(t([0: [1, 2], 39: [1, 2]], [(1, away)]) == nil) // pas dans la même bande
        #expect(t(twins, [(1, away + [6, 7, 8])]) == nil) // le 1 n'est que d'un côté : la case de l'autre le perd par un simple alignement
        // Les deux chiffres manquent : chaque ligne perd les deux.
        let rows = [1, 2, 3, 4, 5, 9, 10, 11, 13, 14]
        #expect(t(twins, [(1, away), (2, away)]) == Set(rows.flatMap { Self.at(1, $0) + Self.at(2, $0) }))
        // En colonnes aussi.
        #expect(Self.found(Self.state([0: [1, 2], 28: [1, 2]], remove: [(1, [56, 65, 74])]), .chuteRemotePair) == Set(Self.at(2, 1, 10, 19, 27, 36, 45)))
    }

    @Test func eripNeedsEachCondition() {
        // L1C1 et L5C7 = {1, 2}. Bloc 3 : hors de la ligne 1 et de la colonne 7, le 1 manque.
        let twins: [Int: [UInt8]] = [0: [1, 2], 42: [1, 2]], away = [16, 17, 25, 26]
        func t(_ cands: [Int: [UInt8]], _ remove: [(UInt8, [Int])], _ tactic: Tactic = .erip) -> Set<CandidateRef>? { Self.found(Self.state(cands, remove: remove), tactic) }
        #expect(t(twins, [(1, away)]) == Set(Self.at(2, 6, 36)))
        #expect(t(twins, [(1, away)], .chuteRemotePair) == nil)
        #expect(t(twins, [(1, Array(away.dropLast()))]) == nil)
        #expect(t([0: [1, 2], 42: [1, 3]], [(1, away)]) == nil)
        #expect(t(twins, [(1, away + [15, 24])]) == nil) // plus rien sur la colonne 7, sauf le croisement
        let line = [1, 2, 3, 4, 5, 6, 33, 51, 60, 69, 78, 36]
        #expect(t(twins, [(1, away), (2, away)]) == Set(line.flatMap { Self.at(1, $0) + Self.at(2, $0) }))
    }

    /// Une aile demandée seule garde son nom et sa longueur, et se lit depuis sa case à deux candidats.
    @Test func wingsAreOriented() throws {
        for (text, t) in [(Self.hybridWing, Tactic.hWing), (Self.ghfickPair, .mWing), (Self.localWing, .mWing)] {
            for step in Self.all(try Self.pencil(text), t) {
                #expect(step.tactic == t && step.links.count == 5 && !step.isRing)
                if case .cell = step.links[0].reason {} else { Issue.record("\(t) ne commence pas par sa case") }
            }
        }
    }

    // MARK: - Sûreté

    /// Témoin écrit à part : peut-on remplir ces zones en respectant les candidats, une fois `e` posé ? Listes ordinaires seulement.
    static func canFill(_ s: CoachSolver, _ cells: [Int], zones: [Int], with e: CandidateRef) -> Bool {
        var left = [UInt16](repeating: 0, count: 81), need: [(Int, UInt8)] = []
        for c in 0..<81 where s.values[c] == 0 { left[c] = s.candidates[c] }
        for u in zones { for d in UInt8(1)...9 where !Sudoku.units[u].contains(where: { s.values[$0] == d }) { need.append((u, d)) } }
        func put(_ c: Int, _ d: UInt8, _ l: inout [UInt16]) {
            l[c] = 0x8000 | Sudoku.bit(d)
            for p in 0..<81 where p != c && l[p] & 0x8000 == 0 && Sudoku.units.contains(where: { $0.contains(p) && $0.contains(c) }) { l[p] &= ~Sudoku.bit(d) }
        }
        func go(_ l: [UInt16]) -> Bool {
            if cells.contains(where: { l[$0] == 0 }) { return false }
            var best: [(Int, UInt8)]?
            for (u, d) in need {
                if Sudoku.units[u].contains(where: { l[$0] == 0x8000 | Sudoku.bit(d) }) { continue }
                let spots = Sudoku.units[u].filter { l[$0] & 0x8000 == 0 && l[$0] & Sudoku.bit(d) != 0 }.map { ($0, d) }
                if spots.count < best?.count ?? 99 { best = spots }
            }
            guard let best else { return cells.allSatisfy { l[$0] & 0x8000 != 0 } || cells.filter { l[$0] & 0x8000 == 0 }.allSatisfy { c in Sudoku.digits(l[c]).contains { d in var n = l; put(c, d, &n); return go(n) } } }
            for (c, d) in best { var n = l; put(c, d, &n); if go(n) { return true } }
            return false
        }
        put(e.cell, e.digit, &left)
        return go(left)
    }

    @Test func eliminationsAreTrueOnRealGrids() throws {
        var rng = SeededRandom(seed: 31_12), states = 0, proved: [Tactic: Int] = [:], hits: [Tactic: Int] = [:], forms = Set<String>()
        func play(_ puzzle: Grid, _ solution: Grid, times: Int) throws {
            for turn in 0..<times {
                var order = (0..<81).filter { puzzle[$0] == 0 }
                rng.shuffle(&order)
                var v = puzzle.cells
                for c in order.prefix(turn == 0 ? 0 : Int(rng.next() % 30)) { v[c] = solution[c] }
                var s = CoachSolver(values: v, givens: puzzle)
                for _ in 0..<(turn == 0 ? 60 : 12) {
                    states += 1
                    for t in Self.tactics {
                        guard let step = s.step(using: t) else { continue }
                        hits[t, default: 0] += 1
                        #expect(step.tactic == t && !step.eliminations.isEmpty && step.placements.isEmpty)
                        for e in step.eliminations { #expect(solution[e.cell] != e.digit, "\(t) \(puzzle.string) \(Grid(cells: v).string)") }
                        if hits[t, default: 0] % 7 == 0 { try CoachTests.check(step, s, solution) }
                        if Self.wings.contains(t) { forms.insert("\(t) " + Self.form(step.links)); continue }
                        // La conclusion ne doit rien au reste de la grille : les zones citées suffisent à exclure le candidat.
                        guard proved[t, default: 0] < 100 else { continue }
                        let zones = step.overview.units + step.overview.otherUnits, cells = step.overview.cells + step.overview.otherCells
                        for e in step.eliminations { proved[t, default: 0] += 1; #expect(!Self.canFill(s, cells.filter { $0 != e.cell }, zones: zones, with: e), "\(t) \(e)") }
                    }
                    guard let next = s.nextStep(upTo: turn == 0 ? .alsAIC : .xyzWing) else { break }
                    s.apply(next)
                }
            }
        }
        #if DEBUG
        let grids = (extreme: 1, random: 8)
        #else
        let grids = (extreme: 20, random: 100)
        #endif
        for g in Self.extreme.prefix(grids.extreme) {
            let p = try #require(Grid(string: g))
            try play(p, try #require(Solver.solve(p)), times: 10)
        }
        let hard = states
        for _ in 0..<grids.random {
            let (p, solution) = Generator.minimalPuzzle(rng: &rng)
            try play(p, solution, times: 4)
        }
        // Les formes attendues, et aucune autre.
        let known: Set<String> = ["mWing CZZ ab-bb-aa", "sWing ZCZ aa-ab-bb", "hWing CZZ ab-bb-cc", "hWing CZZ ab-bb-bb", "hWing CCZ ab-bc-cc", "hWing CCZ ab-ba-aa",
                                  "lWing ZZZ aa-bb-cc", "lWing ZZZ aa-bb-bb", "lWing ZZZ aa-aa-bb", "lWing ZZZ aa-bb-aa",
                                  "alsWWing AZA ab-bb-ba", "alsWWing AZC ab-bb-ba", "alsWWing CZA ab-bb-ba"]
        #expect(forms.isSubset(of: known), "\(forms.subtracting(known))")
        #if !DEBUG
        #expect(hard >= 500 && states - hard >= 1500 && proved.count == 4 && proved.values.allSatisfy { $0 >= 100 })
        #expect(Self.tactics.allSatisfy { hits[$0, default: 0] > 0 }, "\(states) états, \(hits)")
        #endif
        print("Ailes : \(states) états, dont \(hard) de grilles extrêmes, \(proved.values.reduce(0, +)) retraits prouvés par remplissage, \(forms.count) formes,", Self.tactics.map { "\($0) \(hits[$0, default: 0])" }.joined(separator: ", "))
    }

    /// La forme d'une chaîne, écrite à part de `CoachBoard.wing` : nature des liens forts, puis chiffres dans l'ordre d'apparition.
    static func form(_ links: [InferenceLink]) -> String {
        var letters: [UInt8: Character] = [:], kinds = "", digits: [String] = []
        func letter(_ d: UInt8) -> Character { if letters[d] == nil { letters[d] = Array("abcdefghi")[letters.count] }; return letters[d]! }
        for l in links where l.isStrong {
            switch l.reason { case .cell: kinds += "C"; case .unit: kinds += "Z"; case .lockedSet: kinds += "A"; default: kinds += "?" }
            digits.append(String([letter(l.from.digit), letter(l.to.digit)]))
        }
        return kinds + " " + digits.joined(separator: "-")
    }

    static let extreme = [
        "98.7..6..7...5......4..9.7.4....3.9..9.2.......3.....11..3....2.4...7.8....56....",
        "98.76....5..4.......7..58..7...3..2..9...73....31....63....95......4...2.......1.",
        "4.......9.8...3.5...6...2..3...51.8....3......1.8.7...9.....6...5.1...7...2.....4",
        "98.7..6..5..4.......6.9..5.6...3..9..5......2..3..41..1.....7...6..8..1....6..2..",
        "........1..1..2.3..3..4.5.......6.7..4..3.8..6..7....2..5.9..4..9......83.4..89..",
        ".....6.89...7..1...8..1...62.5.............2..1...76..3..5....4.9...18....4.3....",
        "98.7.....6...8.7....7.56...4......32..86..9......3.....2...1..4..95..6.........1.",
        "98.7..6..5...6......6..8.4.6.......3.2...1..6..9.5.4..1....2.....7.8.5.....3....9",
        "98.7..6..75..6......6..8...4......3...547.9.......3..4.2...7.1...9.5.8.....1....2",
        "98.7..6..7......9...6.95...5...4...3.7.2..1....4..3....2.....86..76...1......27..",
        "98.7.....6...5.8....5....7.4...3..2..2...1..8..82..6....95..7......2..1......4..3",
        "........1.....234..13.4..5...56..7..1...2...53...5...4.3.....8..58..9...4...8...2",
        "........1..2..3.4..5..6.7.....8...3...3..14...9..3..12..1..7..46..5.....9...8....",
        "98.7..6..5...8..7...7..6...4..........8.7.9.....3...24.1...2.....9.6.5.....1....3",
        "98.7.......6.5.9.......9.4.6...9.5...3......4..52...1..6..8.3....31.2...........7",
        "98.7..6..7.5.6........8..4.83..7.4....29........3...1.36...79.........6.........4",
        "..............1..2..3.4..5...42..1...3..6..7.6....8..9.4.8......75...9..3...5..47",
        "........1..2..3.4..5.16.......73..2...7.4.8..2....8.....8..7.3..6.3..9..9.......5",
        "........1.....2.3..34.5.2.......5..3.526..7..3...7...2..3..76..8...6...496..4....",
        "98.7..6..5...9......4....9.3...5.....2.8....7......1...6.1....2...2..8......3..4."
    ]
}

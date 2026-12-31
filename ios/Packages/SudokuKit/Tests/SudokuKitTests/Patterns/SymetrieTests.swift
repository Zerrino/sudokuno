import Testing
@testable import SudokuKit

/// Lot Symetrie : symétrie de Gurth, symétrie impossible, BUG inversé, BUG inversé léger, deux indices dans une bande.
@Suite("Coach : symétrie et chiffres de départ")
struct SymetrieTests {
    static let tactics: [Tactic] = [.clueCover, .gurthSymmetry, .antiGurth, .reverseBugLite, .reverseBug]

    // MARK: - Aides, sans le moteur

    static func zones(_ c: Int) -> [Int] { [c / 9, 9 + c % 9, 18 + c / 27 * 3 + c % 9 / 3] }
    static let cellsOf: [[Int]] = (0..<27).map { u in (0..<81).filter { zones($0).contains(u) } }
    static func isFull(_ g: [UInt8]) -> Bool { cellsOf.allSatisfy { Set($0.map { g[$0] }) == Set(1...9) } }
    static func at(_ d: UInt8, _ cells: Int...) -> [CandidateRef] { cells.map { CandidateRef(cell: $0, digit: d) } }

    static func grid(_ s: String) throws -> Grid { try #require(Grid(string: s)) }

    /// Le coup, par `step(using:)` et par la recherche elle-même.
    static func found(_ s: CoachSolver, _ t: Tactic) -> CoachStep? {
        let direct = CoachBoard.stages.first { $0.tactics.contains(t) }?.find(CoachBoard(s), t), step = s.step(using: t)
        #expect(direct?.eliminations == step?.eliminations && direct?.placements == step?.placements)
        return step
    }

    /// Tous les candidats partout ailleurs que dans les cases remplies ; `given` : chiffres de départ, `mine` : posés en jouant.
    static func state(given: [Int: UInt8], mine: [Int: UInt8] = [:], cands: [Int: [UInt8]] = [:], uniqueness: Bool = true, known: Bool = true) -> CoachSolver {
        var g = [UInt8](repeating: 0, count: 81)
        for (c, d) in given { g[c] = d }
        var v = g
        for (c, d) in mine { v[c] = d }
        var c = CoachSolver(values: v, givens: nil).candidates
        for (x, ds) in cands { c[x] = ds.reduce(0) { $0 | Sudoku.bit($1) } }
        return CoachSolver(values: v, candidates: c, givens: known ? Grid(cells: g) : nil, uniqueness: uniqueness)
    }

    /// Une grille de forum : candidats de chaque case ; un seul chiffre = case remplie.
    static func forum(_ text: String, givens: Grid) -> CoachSolver {
        let cells = text.split { " \n|".contains($0) }.map { t in t.utf8.filter { $0 >= 49 && $0 <= 57 }.map { $0 - 48 } }
        precondition(cells.count == 81)
        return CoachSolver(values: cells.map { $0.count == 1 ? $0[0] : 0 }, candidates: cells.map { $0.count == 1 ? 0 : $0.reduce(0) { $0 | Sudoku.bit($1) } }, givens: givens)
    }

    // MARK: - Les mouvements

    /// Chaque mouvement cherché envoie bien les 27 zones sur les 27 zones, sans perdre une case. Et les cases fixes sont les bonnes.
    @Test func everyMoveIsASudokuSymmetry() {
        for s in GridSymmetry.allCases {
            let t = s.image
            #expect(Set(t) == Set(0..<81))
            #expect(Set(Self.cellsOf.map { Set($0.map { t[$0] }) }) == Set(Self.cellsOf.map(Set.init)), "\(s)")
            #expect(s.fixed == (s.selfPaired == 1 ? [40] : s == .diagonal ? (0..<9).map { $0 * 10 } : (0..<9).map { 8 + $0 * 8 }))
            var x = Array(0..<81), order = 0
            repeat { x = x.map { t[$0] }; order += 1 } while x != Array(0..<81)
            #expect(order == (s == .quarterTurn ? 4 : 2))
        }
        // Le contrôle sait dire non : échanger les lignes 1 et 4 n'est pas une symétrie du sudoku.
        let bad = (0..<81).map { $0 < 9 ? $0 + 27 : (27..<36).contains($0) ? $0 - 27 : $0 }
        #expect(Set(Self.cellsOf.map { Set($0.map { bad[$0] }) }) != Set(Self.cellsOf.map(Set.init)))
    }

    /// Sur des solutions symétriques construites à part : la règle vaut partout, et le nombre de chiffres qui vont avec
    /// eux-mêmes est celui de la preuve. Le miroir gauche-droite n'a aucune solution : aucun partenaire ne convient à une ligne.
    @Test func symmetricSolutionsFollowTheProof() throws {
        for s in GridSymmetry.allCases {
            var rng = SeededRandom(seed: 5 + UInt64(s.rawValue)), seen = 0
            for _ in 0..<60 {
                guard let g = SymmetricPuzzles.solution(s, rng: &rng) else { continue }
                seen += 1
                #expect(Self.isFull(g.cells))
                let t = s.image
                var to: [UInt8: Set<UInt8>] = [:]
                for c in 0..<81 { to[g[c], default: []].insert(g[t[c]]) }
                #expect(to.values.allSatisfy { $0.count == 1 })
                let own = to.filter { $0.value == [$0.key] }.map(\.key)
                #expect(own.count == s.selfPaired)
                #expect(s.fixed.allSatisfy { own.contains(g[$0]) })
                let p = try #require(s.partners(g.cells))
                #expect((1...9).allSatisfy { to[UInt8($0)] == [p[$0]] })
            }
            #expect(seen >= 50, "\(s) \(seen)")
        }
    }

    // MARK: - Énumération : deux indices dans une bande

    /// Toutes les bandes remplies avec 1 en L1C9 et 2 en L3C3, les sept autres chiffres nommés dans l'ordre où on les rencontre.
    /// Pour chacune, on cherche un autre rangement des colonnes qui garde ces deux cases. `step` : une bande sur `step`.
    static func bands(step: Int) -> (all: Int, alone: [String], wrong: Int) {
        var g = [Int](repeating: 0, count: 27), rows = [0, 0, 0], cols = [Int](repeating: 0, count: 9), boxes = [0, 0, 0]
        var all = 0, alone: [String] = [], wrong = 0
        func otherArrangement() -> Bool {
            /// `a`, `b`, `c` : chiffres déjà pris dans chaque rangée.
            func go(_ k: Int, _ a: Int, _ b: Int, _ c: Int, _ moved: Bool) -> Bool {
                if k == 9 { return moved }
                let x = 1 << g[k], y = 1 << g[9 + k], z = 1 << g[18 + k]
                func put(_ p: Int, _ q: Int, _ r: Int, _ same: Bool) -> Bool {
                    a & p == 0 && b & q == 0 && c & r == 0 && go(k + 1, a | p, b | q, c | r, moved || !same)
                }
                // Les deux indices ne bougent pas : le haut de la colonne 9, le bas de la colonne 3.
                if k != 2, put(x, z, y, false) { return true }
                if k != 8, put(y, x, z, false) { return true }
                if k != 2, k != 8, put(y, z, x, false) || put(z, x, y, false) || put(z, y, x, false) { return true }
                return put(x, y, z, true)
            }
            return go(0, 0, 0, 0, false)
        }
        func fill(_ i: Int, _ names: Int) {
            if i == 27 {
                all += 1
                guard all % step == 0, !otherArrangement() else { return }
                alone.append(g.map(String.init).joined())
                // La troisième rangée est la deuxième ligne : en face du 1 (C9) il y a 2, en face du 2 (C3) il y a 1.
                if g[9 + 8] != 2 || g[9 + 2] != 1 { wrong += 1 }
                return
            }
            let r = i / 9, c = i % 9, b = c / 3
            let choice: ClosedRange<Int> = i == 8 ? 1...1 : i == 20 ? 2...2 : 1...min(names + 1, 9)
            for d in choice where (rows[r] | cols[c] | boxes[b]) & 1 << d == 0 {
                rows[r] |= 1 << d; cols[c] |= 1 << d; boxes[b] |= 1 << d
                g[i] = d
                fill(i + 1, max(names, d))
                rows[r] &= ~(1 << d); cols[c] &= ~(1 << d); boxes[b] &= ~(1 << d)
            }
        }
        fill(0, 2)
        return (all, alone, wrong)
    }

    /// La preuve de `clueCover`, refaite en entier (en Debug : une bande sur 500).
    @Test func everyBandWithTwoClues() {
        #if DEBUG
        let n = Self.bands(step: 500)
        #expect(n.all == 2_177_280 && n.wrong == 0)
        #else
        let n = Self.bands(step: 1)
        #expect(n.all == 2_177_280 && n.alone.count == 24 && n.wrong == 0)
        #expect(n.alone == SymmetricPuzzles.coveredBands)
        #endif
        print("Bandes essayées : \(n.all), sans autre rangement : \(n.alone.count), contraires à la règle : \(n.wrong)")
        print("BANDES", n.alone)
    }

    // MARK: - Exemples publiés

    /// JPF et Mauricio, http://sudopedia.enjoysudoku.com/Uniqueness_Clue_Cover.html
    @Test func publishedClueCovers() throws {
        for (text, one, two) in [("000000000000000001000002000002300400005600017080009003040007008053100700720950060", (5, UInt8(1)), (8, UInt8(2))),
                                 ("000000000000000002000001000001030040005607300030020008002060500650008904900400007", (5, 2), (8, 1))] {
            let g = try Self.grid(text), step = try #require(Self.found(CoachSolver(g), .clueCover))
            #expect(Set(step.placements.map { $0.cell * 10 + Int($0.digit) }) == [one.0 * 10 + Int(one.1), two.0 * 10 + Int(two.1)])
            let solution = try #require(Solver.solve(g))
            #expect(step.placements.allSatisfy { solution[$0.cell] == $0.digit })
        }
    }

    /// https://www.sudokuwiki.org/Gurths_Theorem : « Riddle of Sho » (demi-tour) et une grille à diagonale où 2, 4… vont avec
    /// eux-mêmes. Les retraits attendus se recalculent ici : la diagonale perd tout chiffre qui change de nom.
    @Test func publishedSymmetries() throws {
        let sho = try Self.grid("000000605000300090080004001040020970000000000031080060900600020010007000504000000")
        #expect(try #require(Self.found(CoachSolver(sho), .gurthSymmetry)).placements == [Placement(cell: 40, digit: 5)])
        let mirror = try Self.grid("000001002003000040050060700000800070007003800900050001006080200040600007200009060")
        let s = CoachSolver(mirror), step = try #require(Self.found(s, .gurthSymmetry)), solution = try #require(Solver.solve(mirror))
        var own = Set(UInt8(1)...9)
        for c in 0..<81 where solution[c / 9 + c % 9 * 9] != solution[c] { own.remove(solution[c]) }
        #expect(own.count == 3)
        let want = (0..<9).map { $0 * 10 }.filter { mirror[$0] == 0 }.flatMap { c in Sudoku.digits(s.candidates[c]).filter { !own.contains($0) }.map { CandidateRef(cell: c, digit: $0) } }
        #expect(!want.isEmpty && Set(step.eliminations) == Set(want))
    }

    /// RW, http://forum.enjoysudoku.com/the-reverse-bug-t4431.html : quatre retraits publiés, dont un avec trois cases ajoutées.
    @Test func publishedReverseBugs() throws {
        let one = Self.forum("""
        189 7 18 | 2 4 5 | 3 19 6
        6 3 2 | 1 8 9 | 4 5 7
        19 5 4 | 3 7 6 | 129 129 8
        1238 1289 1378 | 5 6 12 | 129 78 4
        124 1249 6 | 8 12 7 | 5 1239 39
        5 128 178 | 9 3 4 | 6 78 12
        7 128 138 | 6 5 12 | 1289 4 39
        123 6 9 | 4 12 8 | 7 123 5
        1248 1248 5 | 7 9 3 | 128 6 12
        """, givens: try Self.grid("070200300602100450000070008000060004000807000500030000700050000069008705005003060"))
        #expect(try #require(Self.found(one, .reverseBug)).eliminations == Self.at(1, 2))
        let two = Self.forum("""
        3 5 6 | 1 2 4 | 9 8 7
        7 1 8 | 9 5 6 | 4 2 3
        9 4 2 | 7 8 3 | 6 5 1
        45 6 3459 | 28 7 19 | 25 13 89
        1 2 39 | 68 4 5 | 7 36 89
        8 79 579 | 26 3 19 | 25 16 4
        45 8 45 | 3 9 2 | 1 7 6
        6 79 79 | 5 1 8 | 3 4 2
        2 3 1 | 4 6 7 | 8 9 5
        """, givens: try Self.grid("000104900700900420000700600060000000020005000800030004080000070000500000231060005"))
        let big = try #require(Self.found(two, .reverseBug))
        #expect(big.eliminations == Self.at(5, 51))
        #expect(Set(big.beats[0].paint.cells) == [1, 5, 13, 15, 19, 25, 40, 41, 53, 66, 70, 75, 80])
        let greg = try Self.grid("300008400007004608000010070900003520001000700034100006010090000603500200002400007")
        let three = Self.forum("""
        3 256 569 | 2679 2567 8 | 4 1 259
        1 25 7 | 239 235 4 | 6 359 8
        2458 24568 5689 | 2369 1 259 | 39 7 2359
        9 678 68 | 678 4 3 | 5 2 1
        258 2568 1 | 2689 2568 259 | 7 34 34
        257 3 4 | 1 25 257 | 89 89 6
        47 1 58 | 238 9 27 | 38 6 345
        6 47 3 | 5 78 1 | 2 489 49
        58 9 2 | 4 38 6 | 1 358 7
        """, givens: greg)
        #expect(try #require(Self.found(three, .reverseBug)).eliminations == Self.at(3, 62))
        let four = Self.forum("""
        3 256 69 | 2679 67 8 | 4 1 25
        1 25 7 | 39 25 4 | 6 39 8
        245 24568 689 | 2369 1 259 | 39 7 25
        9 678 68 | 678 4 3 | 5 2 1
        25 2568 1 | 2689 68 259 | 7 34 34
        257 3 4 | 1 25 257 | 89 89 6
        47 1 5 | 28 9 27 | 38 6 34
        6 47 3 | 5 78 1 | 2 48 9
        8 9 2 | 4 3 6 | 1 5 7
        """, givens: greg)
        #expect(try #require(Self.found(four, .reverseBug)).eliminations == Self.at(2, 57))
    }

    /// Sudopedia : « 1 . . | 2 . . | 3 . . » au-dessus de « 3 . . | 1 . . | . . . » interdit le 2 en L2C7. Même chose en colonnes.
    @Test func publishedReverseBugLite() {
        #expect(Self.found(Self.state(given: [0: 1, 3: 2, 6: 3, 9: 3, 12: 1]), .reverseBugLite)?.eliminations == Self.at(2, 15))
        #expect(Self.found(Self.state(given: [0: 1, 27: 2, 54: 3, 1: 3, 28: 1]), .reverseBugLite)?.eliminations == Self.at(2, 55))
    }

    // MARK: - Un presque-motif par condition

    static let sho = "000000605000300090080004001040020970000000000031080060900600020010007000504000000"

    @Test func symmetryNeedsEachCondition() throws {
        let g = try Self.grid(Self.sho)
        #expect(Self.found(CoachSolver(g, uniqueness: false), .gurthSymmetry) == nil)
        #expect(Self.found(CoachSolver(values: g.cells, givens: nil), .gurthSymmetry) == nil)
        // Un indice de moins, un de plus, un autre chiffre : plus de symétrie.
        for (c, d) in [(6, UInt8(0)), (0, 1), (6, 2)] {
            var h = g
            h[c] = d
            #expect(Self.found(CoachSolver(values: h.cells, givens: h), .gurthSymmetry) == nil)
        }
        // Un chiffre posé en jouant n'est pas un départ : il ne casse rien, et ne complète rien.
        let solution = try #require(Solver.solve(g))
        var played = g.cells
        played[0] = solution[0]
        #expect(Self.found(CoachSolver(values: played, givens: g), .gurthSymmetry) != nil)
        var missing = g
        missing[6] = 0
        #expect(Self.found(CoachSolver(values: g.cells, givens: missing), .gurthSymmetry) == nil)
        // Deux chiffres absents des départs : on ne sait plus qui va avec qui.
        var fewer = g
        for c in 0..<81 where g[c] == 1 || g[c] == 9 { fewer[c] = 0 }
        #expect(GridSymmetry.halfTurn.partners(fewer.cells) == nil)
        // Rien à retirer ni à poser : pas de coup, même si la symétrie est là.
        var done = CoachSolver(g), turns = 0
        while let step = done.step(using: .gurthSymmetry) { done.apply(step); turns += 1; #expect(turns < 81) }
        #expect(turns >= 1 && !done.isSolved)
        // La seconde moitié de la règle : un chiffre posé, puis un candidat retiré, d'un seul côté.
        done.place(0, solution[0])
        #expect(done.step(using: .gurthSymmetry)?.placements == [Placement(cell: 80, digit: solution[80])])
        while let step = done.step(using: .gurthSymmetry) { done.apply(step) }
        let x = try #require((0..<40).first { done.values[$0] == 0 && done.candidates[$0].nonzeroBitCount > 2 }), wrong = try #require(Sudoku.digits(done.candidates[x]).first { $0 != solution[x] })
        var c = done.candidates
        c[x] &= ~Sudoku.bit(wrong)
        let last = CoachSolver(values: done.values, candidates: c, givens: g).step(using: .gurthSymmetry)
        #expect(last?.eliminations.map(\.cell) == [80 - x])
    }

    /// Les partenaires impossibles, et une paire de cases qui se contredisent ; puis les mêmes grilles sans la raison.
    @Test func brokenSymmetryNeedsAReason() throws {
        // Demi-tour, trois chiffres avec eux-mêmes (3, 6 et 9), et la case L9C7 manque.
        let g = try Self.grid("003000079007100600020000100078045030500090007030780450002000010006002500950000000")
        let solution = try #require(Solver.solve(g))
        let step = try #require(Self.found(CoachSolver(g), .antiGurth))
        #expect(step.eliminations == Self.at(3, 78) && solution[78] != 3)
        #expect(Self.found(CoachSolver(g, uniqueness: false), .antiGurth) == nil)
        #expect(Self.found(CoachSolver(values: g.cells, givens: nil), .antiGurth) == nil)
        // Deux cases manquent : rien.
        var two = g
        two[7] = 0
        #expect(Self.found(CoachSolver(values: two.cells, givens: two), .antiGurth) == nil)
        // Le chiffre posé en L9C7 par le joueur ne compte pas comme un départ, et la case n'est plus à remplir : rien.
        var played = g.cells
        played[78] = solution[78]
        #expect(Self.found(CoachSolver(values: played, givens: g), .antiGurth) == nil)
        // Une symétrie juste, avec un seul départ en moins : rien ne la contredit, donc rien à conclure.
        var sho = try Self.grid(Self.sho)
        sho[6] = 0
        #expect(Self.found(CoachSolver(values: sho.cells, givens: sho), .antiGurth) == nil)
        // La même, avec dans une case ce que sa jumelle interdit : le 6 en L1C7 est alors impossible.
        let full = try #require(Solver.solve(try Self.grid(Self.sho)))
        var c = CoachSolver(values: sho.cells, givens: nil).candidates
        let y = try #require((0..<81).first { sho[$0] == 0 && sho[80 - $0] == 0 && $0 != 6 && $0 != 40 })
        c[y] = Sudoku.bit(full[y])
        c[80 - y] &= ~Sudoku.bit(full[80 - y])
        #expect(CoachSolver(values: sho.cells, candidates: c, givens: sho).step(using: .antiGurth)?.eliminations == Self.at(6, 6))
        // Diagonale : trop de chiffres avec eux-mêmes (tous les neuf), puis un seul.
        var same = [Int: UInt8](), one = same
        for (r, k, d) in [(0, 4, 1), (1, 5, 2), (2, 6, 3), (0, 7, 4), (1, 8, 5), (3, 7, 6), (4, 8, 7), (3, 8, 8), (5, 6, 9)] as [(Int, Int, UInt8)] { same[r * 9 + k] = d; same[k * 9 + r] = d }
        same[36] = nil
        #expect(Self.found(Self.state(given: same), .antiGurth)?.eliminations == Self.at(1, 36))
        for (r, k, d, e) in [(0, 4, 1, 2), (1, 5, 3, 4), (2, 6, 5, 6), (0, 7, 7, 8), (1, 8, 9, 9)] as [(Int, Int, UInt8, UInt8)] { one[r * 9 + k] = d; one[k * 9 + r] = e }
        #expect(GridSymmetry.diagonal.partners(Self.state(given: one).values) != nil)
        one[36] = nil
        #expect(Self.found(Self.state(given: one), .antiGurth)?.eliminations == Self.at(2, 36))
        // Deux chiffres absents, même avec celui qu'on essaie : on ne sait plus qui va avec qui.
        one[24] = nil; one[56] = nil
        #expect(Self.found(Self.state(given: one), .antiGurth) == nil)
    }

    @Test func reverseBugNeedsEachCondition() {
        // 1 en L1C1, 2 en L1C4, 2 en L2C1 : le 1 en L2C4 fermerait le groupe.
        let base: [Int: UInt8] = [0: 1, 3: 2, 9: 2]
        func t(_ given: [Int: UInt8], mine: [Int: UInt8] = [:], cands: [Int: [UInt8]] = [:], uniqueness: Bool = true, known: Bool = true) -> [CandidateRef]? {
            Self.found(Self.state(given: given, mine: mine, cands: cands, uniqueness: uniqueness, known: known), .reverseBug)?.eliminations
        }
        #expect(t(base) == Self.at(1, 12))
        #expect(t(base, uniqueness: false) == nil)
        #expect(t(base, known: false) == nil)
        // Un 1 de départ hors du groupe : il ne pourrait pas bouger. Le même, posé en jouant, ne gêne pas.
        #expect(t(base.merging([80: 1]) { $1 })?.contains(Self.at(1, 12)[0]) != true)
        #expect(t(base, mine: [80: 1]) == Self.at(1, 12))
        // Le 2 de L2C1 trouvé en jouant sert aussi à fermer le groupe.
        #expect(t([0: 1, 3: 2], mine: [9: 2]) == Self.at(1, 12))
        // Un groupe à cheval sur quatre blocs : lignes et colonnes sont fermées, pas les blocs.
        #expect(t([0: 1, 3: 2, 27: 2])?.contains(Self.at(1, 30)[0]) != true)
        // Deux cases à ajouter, avec le même candidat en plus : exclusion commune.
        let two: [Int: UInt8] = [0: 1, 3: 2]
        #expect(t(two, cands: [9: [2, 5], 12: [1, 5]])?.contains { $0.digit == 5 && $0.cell / 9 == 1 } == true)
        #expect(t(two, cands: [9: [2, 5], 12: [1, 6]])?.contains { $0.cell == 9 || $0.cell == 12 } != true)
    }

    @Test func reverseBugLiteNeedsEachCondition() {
        let base: [Int: UInt8] = [0: 1, 3: 2, 6: 3, 9: 3, 12: 1]
        func t(_ given: [Int: UInt8], mine: [Int: UInt8] = [:], uniqueness: Bool = true, known: Bool = true) -> [CandidateRef]? {
            Self.found(Self.state(given: given, mine: mine, uniqueness: uniqueness, known: known), .reverseBugLite)?.eliminations
        }
        #expect(t(base, uniqueness: false) == nil)
        #expect(t(base, known: false) == nil)
        // Un départ de plus dans l'une des deux lignes ; le même posé en jouant ne gêne pas.
        #expect(t(base.merging([17: 5]) { $1 })?.contains(Self.at(2, 15)[0]) != true)
        #expect(t(base, mine: [17: 5]) == Self.at(2, 15))
        // Un autre ensemble de chiffres : 1, 2, 4 en haut.
        #expect(t([0: 1, 3: 2, 6: 4, 9: 3, 12: 1])?.contains(Self.at(2, 15)[0]) != true)
        // Deux lignes de bandes différentes : les blocs changeraient.
        #expect(t([0: 1, 3: 2, 6: 3, 27: 3, 30: 1])?.contains(Self.at(2, 33)[0]) != true)
    }

    @Test func clueCoverNeedsEachCondition() {
        func t(_ given: [Int: UInt8], mine: [Int: UInt8] = [:], uniqueness: Bool = true, known: Bool = true) -> [Placement]? {
            Self.found(Self.state(given: given, mine: mine, uniqueness: uniqueness, known: known), .clueCover)?.placements
        }
        let base: [Int: UInt8] = [8: 1, 20: 2], want = [Placement(cell: 17, digit: 2), Placement(cell: 11, digit: 1)]
        #expect(t(base) == want)
        #expect(t([72: 1, 20: 2]) == [Placement(cell: 73, digit: 2), Placement(cell: 19, digit: 1)]) // trois colonnes
        #expect(t(base, uniqueness: false) == nil)
        #expect(t(base, known: false) == nil)
        #expect(t(base.merging([4: 5]) { $1 }) == nil) // trois départs
        #expect(t(base, mine: [4: 5]) == want) // un chiffre posé en jouant ne compte pas
        #expect(t(base, mine: [17: 2]) == [want[1]]) // la moitié est déjà faite
        #expect(t([8: 1, 20: 1]) == nil) // le même chiffre
        #expect(t([8: 1, 2: 2]) == nil) // la même rangée
        #expect(t([8: 1, 24: 2]) == nil) // le même bloc
    }

    // MARK: - Sûreté

    /// Le motif affiché, relu sans le moteur, avec l'échange fait pour de vrai quand la solution s'y prête.
    static func checkMotif(_ s: CoachSolver, _ step: CoachStep) {
        let base = step.beats[0].paint, givens = s.givens!
        let cells = base.cells + base.otherCells
        var v = [Int: UInt8]()
        for c in base.cells { v[c] = s.values[c] }
        for r in base.on { #expect(s.values[r.cell] == 0); v[r.cell] = r.digit }
        switch step.tactic {
        case .reverseBug:
            let digits = Set(v.values)
            #expect(digits.count == 2 && v.count == cells.count && v.count <= 14 && !v.values.contains(0))
            #expect((0..<81).allSatisfy { !digits.contains(givens[$0]) || v[$0] == givens[$0] })
            for z in cellsOf { let here = z.compactMap { v[$0] }; #expect(here.isEmpty || (here.count == 2 && Set(here).count == 2)) }
        case .reverseBugLite:
            let u = base.units, lines = u.map { cellsOf[$0] }
            #expect(u.count == 2 && u[0] / 3 == u[1] / 3 && !v.values.contains(0))
            #expect(lines.joined().allSatisfy { givens[$0] == 0 || v[$0] == givens[$0] })
            #expect(Set(lines[0].compactMap { v[$0] }) == Set(lines[1].compactMap { v[$0] }))
            #expect((0..<9).allSatisfy { (v[lines[0][$0]] == nil) == (v[lines[1][$0]] == nil) } && v.count <= 14)
        default: break
        }
    }

    /// Une solution complète, un motif fermé tiré d'elle : l'échange du reste donne une grille juste, qui garde le motif.
    @Test func swappingTheRestGivesAnotherGrid() {
        var rng = SeededRandom(seed: 4_431), bugs = 0, lites = 0
        for _ in 0..<150 {
            let g = Solver.randomSolution(rng: &rng).cells
            for a in UInt8(1)...8 { for b in (a + 1)...9 {
                // Le morceau fermé qui contient le premier a : on suit les zones.
                var group = Set([g.firstIndex(of: a)!]), grew = true
                while grew { grew = false; for c in 0..<81 where (g[c] == a || g[c] == b) && !group.contains(c) && !Set(zones(c)).isDisjoint(with: group.flatMap(Self.zones)) { group.insert(c); grew = true } }
                guard group.count <= 14 else { continue }
                let h = (0..<81).map { c in group.contains(c) ? g[c] : g[c] == a ? b : g[c] == b ? a : g[c] }
                #expect(Self.isFull(h) && h != g)
                bugs += 1
            } }
            for start in stride(from: 0, to: 18, by: 3) { for (i, j) in [(0, 1), (0, 2), (1, 2)] {
                let p = Self.cellsOf[start + i], q = Self.cellsOf[start + j]
                var free = Set([0]), grew = true
                while grew { grew = false; for k in 0..<9 where !free.contains(k) && free.contains(where: { g[p[$0]] == g[q[k]] || g[q[$0]] == g[p[k]] }) { free.insert(k); grew = true } }
                guard free.count < 9 else { continue }
                var h = g
                for k in free { h.swapAt(p[k], q[k]) }
                #expect(Self.isFull(h) && h != g)
                lites += 1
            } }
        }
        #expect(bugs > 300 && lites > 300, "\(bugs) \(lites)")
        func zones(_ c: Int) -> [Int] { Self.zones(c) }
    }

    struct Hunt {
        var states = 0, grids = 0, hits: [Tactic: Int] = [:]
        /// Résout la grille avec le Coach ; à chaque état, essaie les cinq techniques. Rend celles qui sont sorties.
        mutating func play(_ p: Grid, _ solution: Grid, from v: [UInt8]? = nil, turns: Int = 60) throws -> Set<Tactic> {
            var s = CoachSolver(values: v ?? p.cells, givens: p), out = Set<Tactic>()
            grids += 1
            for _ in 0..<turns {
                states += 1
                for t in SymetrieTests.tactics {
                    guard let step = s.step(using: t) else { continue }
                    hits[t, default: 0] += 1
                    out.insert(t)
                    try CoachTests.check(step, s, solution)
                    SymetrieTests.checkMotif(s, step)
                }
                guard let next = s.nextStep(upTo: .xyChain) else { break }
                s.apply(next)
            }
            return out
        }
        func show() -> String { "\(grids) grilles, \(states) états, " + SymetrieTests.tactics.map { "\($0) \(hits[$0, default: 0])" }.joined(separator: ", ") }
    }

    /// Grilles construites : symétriques (la technique sort et dit vrai), et presque symétriques (`gurthSymmetry` refuse toujours ;
    /// `antiGurth` se tait quand la solution est symétrique, et ne dit rien de faux sinon).
    @Test(arguments: GridSymmetry.allCases) func builtPuzzles(_ s: GridSymmetry) throws {
        #if DEBUG
        let count = 5
        #else
        let count = 150
        #endif
        var rng = SeededRandom(seed: 90 + UInt64(s.rawValue)), good = Hunt(), extra = Hunt(), broken = Hunt()
        for _ in 0..<count * 3 where good.grids < count {
            guard let (p, solution) = SymmetricPuzzles.symmetric(s, rng: &rng) else { continue }
            #expect(Solver.solutions(p, limit: 2) == [solution] && s.partners(p.cells) != nil)
            let out = try good.play(p, solution)
            #expect(!out.contains(.antiGurth))
            #expect(Set(p.cells).subtracting([0]).count >= 8)
        }
        for _ in 0..<count * 3 where extra.grids < count {
            guard let (p, solution) = SymmetricPuzzles.withExtraClue(s, rng: &rng) else { continue }
            let out = try extra.play(p, solution)
            #expect(out.isDisjoint(with: [.gurthSymmetry, .antiGurth]))
        }
        for _ in 0..<count * 10 where broken.grids < count / 3 {
            guard let (p, solution) = SymmetricPuzzles.broken(s, rng: &rng) else { continue }
            #expect(Solver.solutions(p, limit: 2) == [solution] && s.partners(solution.cells) == nil)
            #expect(try !broken.play(p, solution).contains(.gurthSymmetry))
        }
        #expect(good.grids == count && extra.grids == count && broken.grids == count / 3)
        #expect(good.hits[.gurthSymmetry, default: 0] > 0)
        #if !DEBUG
        #expect(broken.hits[.antiGurth, default: 0] > 0)
        #endif
        print("Symetrie : \(s), symétriques : \(good.show()) ; un indice de trop : \(extra.show()) ; cassées : \(broken.show())")
    }

    /// Les variantes gardent le mouvement, et la solution unique.
    @Test func variantsKeepTheMove() throws {
        var rng = SeededRandom(seed: 12)
        for s in GridSymmetry.allCases {
            let (p, _) = try #require(SymmetricPuzzles.symmetric(s, rng: &rng))
            var seen = Set<Grid>()
            for _ in 0..<30 {
                let q = SymmetricPuzzles.variant(p, s, rng: &rng)
                #expect(s.partners(q.cells) != nil && Solver.hasUniqueSolution(q))
                seen.insert(q)
            }
            #expect(seen.count >= 25)
        }
    }

    /// Grilles au hasard et extrêmes, depuis le début, puis parties en cours.
    @Test func conclusionsAreTrueOnRealGrids() throws {
        var rng = SeededRandom(seed: 3_112), hard = Hunt(), random = Hunt()
        #if DEBUG
        let grids = (extreme: 2, random: 10)
        #else
        let grids = (extreme: 20, random: 400)
        #endif
        func playing(_ p: Grid, _ solution: Grid) -> [UInt8] {
            var v = p.cells, order = (0..<81).filter { p[$0] == 0 }
            rng.shuffle(&order)
            for c in order.prefix(rng.next(below: 30)) { v[c] = solution[c] }
            return v
        }
        for text in RectanglesTests.extreme.prefix(grids.extreme) {
            let p = try Self.grid(text), solution = try #require(Solver.solve(p))
            _ = try hard.play(p, solution)
            for _ in 0..<9 { _ = try hard.play(p, solution, from: playing(p, solution), turns: 12) }
        }
        for _ in 0..<grids.random {
            let (p, solution) = Generator.minimalPuzzle(rng: &rng)
            _ = try random.play(p, solution)
            for _ in 0..<3 { _ = try random.play(p, solution, from: playing(p, solution), turns: 12) }
        }
        #if !DEBUG
        #expect(hard.states >= 500 && random.states >= 1500)
        #expect([.reverseBug, .reverseBugLite].allSatisfy { random.hits[$0, default: 0] > 0 })
        #endif
        print("Symetrie : extrêmes \(hard.show()) ; au hasard \(random.show())")
    }
}

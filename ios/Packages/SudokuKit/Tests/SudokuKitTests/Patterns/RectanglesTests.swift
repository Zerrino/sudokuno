import Testing
@testable import SudokuKit

/// Lot Rectangles : rectangle incomplet, évitables types 2 et 3, étendus types 3 et 4, grand rectangle.
@Suite("Coach : rectangles")
struct RectanglesTests {
    static let tactics: [Tactic] = [.incompleteRectangle, .avoidableRectangle2, .avoidableRectangle3, .extendedRectangle4, .extendedRectangle3, .largeRectangle]

    // MARK: - Le motif est mortel (énumération, sans aucune aide du moteur)

    /// Tous les remplissages légaux de ces cases par les chiffres 1…k.
    static func fillings(_ cells: [Int], _ k: Int) -> [[Int]] {
        var out: [[Int]] = [], now: [Int] = []
        func same(_ a: Int, _ b: Int) -> Bool { a / 9 == b / 9 || a % 9 == b % 9 || (a / 27 == b / 27 && a % 9 / 3 == b % 9 / 3) }
        func go() {
            if now.count == cells.count { out.append(now); return }
            for d in 1...k where !now.indices.contains(where: { now[$0] == d && same(cells[$0], cells[now.count]) }) {
                now.append(d); go(); now.removeLast()
            }
        }
        go()
        return out
    }

    /// Ce que le reste de la grille voit : les chiffres mis dans chaque ligne, colonne et bloc.
    static func footprint(_ cells: [Int], _ f: [Int]) -> [Int] {
        var out = [Int](repeating: 0, count: 27)
        for (c, d) in zip(cells, f) { for u in [c / 9, 9 + c % 9, 18 + c / 27 * 3 + c % 9 / 3] { out[u] |= 1 << d } }
        return out
    }

    /// Remplissages sans jumeau, et nombre total.
    static func lonely(_ cells: [Int], _ k: Int) -> (alone: Int, all: Int) {
        let prints = fillings(cells, k).map { footprint(cells, $0) }
        let count = prints.reduce(into: [[Int]: Int]()) { $0[$1, default: 0] += 1 }
        return (prints.filter { count[$0] == 1 }.count, prints.count)
    }

    @Test func everyShapeIsDeadly() throws {
        for r in CoachBoard.rectangles { let n = Self.lonely(r, 2); #expect(n.alone == 0 && n.all == 2) }
        #expect(CoachBoard.rectangles.count == 486)
        #expect(CoachBoard.extendedShapes.mapValues(\.count) == [3: 486, 4: 1944, 5: 1458])
        for k in 3...5 {
            var seen = Set<[Int]>()
            for s in try #require(CoachBoard.extendedShapes[k]) {
                // Deux rangées d'une même bande, face à face ; au plus k cases par bloc.
                let turned = s[0] % 9 == s[1] % 9, line = { turned ? $0 % 9 : $0 / 9 }, place = { turned ? $0 / 9 : $0 % 9 }
                let one = Array(s.prefix(k)), two = Array(s.suffix(k))
                #expect(Set(s).count == 2 * k && Set(one.map(line)).count == 1 && Set(two.map(line)).count == 1)
                #expect(one.map(place) == two.map(place) && line(one[0]) != line(two[0]) && line(one[0]) / 3 == line(two[0]) / 3)
                let blocks = (0..<3).map { b in one.filter { place($0) / 3 == b }.count }
                #expect(blocks.allSatisfy { 2 * $0 <= k })
                // Une forme par répartition dans les blocs : les autres s'en déduisent en permutant lignes et colonnes.
                guard seen.insert([turned ? 1 : 0] + blocks).inserted else { continue }
                let n = Self.lonely(s, k)
                #expect(n.alone == 0 && n.all > 0, "\(s)")
            }
        }
        // Le contrôle sait dire non : sur quatre blocs, ou sur deux bandes, l'échange se voit.
        #expect(Self.lonely([0, 3, 27, 30], 2).alone > 0)
        #expect(Self.lonely([0, 3, 6, 27, 30, 33], 3).alone > 0)
    }

    /// Candidats manquants : on n'autorise qu'une partie des remplissages. Chacun garde son jumeau, autorisé ou non.
    @Test func missingCandidatesKeepTheTwin() {
        var rng = SeededRandom(seed: 5), tried = 0
        let shapes: [([Int], Int)] = [([0, 3, 9, 12], 2), ([0, 1, 27, 28], 2), ([0, 3, 6, 9, 12, 15], 3), ([0, 1, 3, 6, 9, 10, 12, 15], 4)]
        for (cells, k) in shapes {
            let all = Self.fillings(cells, k)
            for _ in 0..<40 {
                let allowed = cells.map { _ in (1...k).filter { _ in rng.next() % 3 != 0 } }
                for f in all where zip(f, allowed).allSatisfy({ $1.contains($0) }) {
                    tried += 1
                    // Le jumeau : les deux rangées échangées.
                    let half = cells.count / 2, twin = Array(f.suffix(half) + f.prefix(half))
                    #expect(twin != f && all.contains(twin) && Self.footprint(cells, twin) == Self.footprint(cells, f))
                }
            }
        }
        #expect(tried > 100)
    }

    // MARK: - Exemples publiés

    /// Format de la bibliothèque HoDoKu : `:technique:chiffres:grille:candidats retirés:éliminations:` (« + » : chiffre posé).
    static func hodoku(_ line: String) -> (solver: CoachSolver, want: Set<CandidateRef>) {
        let f = line.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
        var given = [UInt8](), values = [UInt8](), added = false
        for ch in f[3] {
            if ch == "+" { added = true; continue }
            let d = UInt8(ch.wholeNumberValue ?? 0)
            values.append(d); given.append(added ? 0 : d); added = false
        }
        return (solver(given, values, f[4]), Set(refs(f[5])))
    }

    /// « 512 » : le 5 en ligne 1, colonne 2.
    static func refs(_ s: String) -> [CandidateRef] {
        s.split(separator: " ").map { let n = Int($0)!; return CandidateRef(cell: (n / 10 % 10 - 1) * 9 + n % 10 - 1, digit: UInt8(n / 100)) }
    }

    static func solver(_ given: [UInt8], _ values: [UInt8], _ removed: String) -> CoachSolver {
        var c = CoachSolver(values: values, givens: nil).candidates
        for r in refs(removed) { c[r.cell] &= ~Sudoku.bit(r.digit) }
        return CoachSolver(values: values, candidates: c, givens: Grid(cells: given))
    }

    static let published: [(Tactic, String)] = [
        (.incompleteRectangle, ":0600-2:68:....+3.9.18.+1+97.+4+3.+3.+9.+1....43+85+6+7+2+1+9+9..+48+157+3+71+5+2+9+36..+1..3.9...5+9+3+7+4.+12....1..+3+9.:616 816 626 732 636 836 639 672 296 596 699:899::"),
        (.incompleteRectangle, ":0601-2:15:.32+71.......6+2+37.4...+8.9+3.+2.+2.53.+1..7.+1+2.+68.+3+3..+1..+42.2.+34.+1....1.+9..+23....+3.+25+4+1:511 811 911 518 821 921 522 523 828 928 431 532 433 538 562 972:632 633::"),
        (.incompleteRectangle, ":0603-2:28:+4...+5.1.85+1.2.+4.........4.+59.+4....5....34..+1.+1..+56.2+4....6+15+97+4+641...+5+8+2+7..+4..+63+1:916 323 723 325 725 629 929 734 934 735 836 936 242 744 846 853 256 986 292 892 293 893 995 996:845::"),
        (.incompleteRectangle, ":0604-2:57:1..+4..+93+2.2+6.7+3+1+4+5+4+3..2+1+6+78.4+3+2+1.7+8+6+7.+26.+4+35..+6.3.+7+4+2.6..14.2+9+3+2..+7+3...43.+4..+2..+7:812 815 563 573 586 886 592 892 994 595 895:883::"),
        (.incompleteRectangle, ":0605-2:38:+4+9+3+168+57+252+8...9+6+1+1+6+7+9+2+5...+3+51.7+2+6+9.+6+8+95..2.+7+74+2+6...+5.8.+5....+269.+42.+6..+5+2.6.+5..3+9:437 839 365 366 867:339 367::"),
        (.incompleteRectangle, ":0606-2:56:....17.3+22+7+3+4+6+58+9+1....3+2+7+5..+8.6+5+32+19+531+7+2+9..+8+6+2+9+1..+3+75.4+2+3+9.+58.9..2..+1.+3+3..5..+9+2.:813 431 632 833 683 793 699:613::"),
        (.avoidableRectangle2, ":0608-1:37:9+8....6+4+7..1..6+9387.6.8+9+5+1+2+1...+3.+476+3+741+6+2+8+5+9+65+8947+12+32.....+3.5+8..25.+7.+4....9.+2.1:474 494:943 972 982::"),
        (.avoidableRectangle2, ":0608-1:12:..4+2+38675+82+5+1+6+7+43937+6+45+9+28+1+4...+9+2..75+8+2+716+39+4+7...+45....+376.....+6+5.9..+7.324.+5+7+3.1+6:163 877 278:847 864::"),
        (.avoidableRectangle2, ":0608-1:89:3+1....7+9+5.4....2+1+3+279+13+546872+3....+5+4+8.+4.....9.91.....+71+8+7+352+9+4+6+9..7+4138+24+32+96+8+5+71:614 814 825 626 845 654 255 664 864 666:647 656::")
    ]

    @Test func hodokuExamples() throws {
        for (t, line) in Self.published {
            let (s, want) = Self.hodoku(line)
            let step = try #require(s.step(using: t), "\(line)")
            #expect(step.tactic == t && Set(step.eliminations) == want, "\(line)")
        }
    }

    /// Type 3 à candidat manquant (6 et 9 en L1C1, L1C2, L4C1, L4C2). Le moteur donne d'abord un coup plus simple du même
    /// rectangle, donc on demande le type 3 directement.
    @Test func hodokuType3() throws {
        let (s, want) = Self.hodoku(":0602-2:69:..5....183+7+19.+8...+8..+1.......+45+8+137+2+518.7.+6..+72+3+4..+1+8+54..+8..9.+1+1+8.6..4....+9.1+4+8..:612 214 215 615 216 716 425 625 228 528 932 335 336 238 438 538 638 439 639 739 956 672 273 285 786 692:316::")
        let g = try #require(CoachBoard(s).guardianResult([0, 1, 27, 28], Sudoku.bit(6) | Sudoku.bit(9), types: 3...3))
        #expect(Set(g.eliminations) == want)
        let first = try #require(s.step(using: .incompleteRectangle))
        #expect(first.overview.cells == [0, 1, 27, 28])
    }

    /// Contre-exemple de HoDoKu : aucun rectangle ne doit sortir ici.
    @Test func hodokuFailCase() {
        let s = Self.hodoku(":0606-x:34:.51.+8..4+2....2.3...........3..8.+29.....5.4......1.+9+4.....7+5+6+214.6.+29....2........:432 732 832 932 433 633 733 833 933 334 335 635 735 336 881 383 883 392 492 892 992 393 493 893 993 395:435::").solver
        for t in Self.tactics { #expect(s.step(using: t) == nil) }
    }

    /// https://www.sudokuwiki.org/Extended_Unique_Rectangles, « Pieter's Type 4 EUR » : lignes 4 et 6, colonnes 3, 5 et 7.
    @Test func sudokuWikiType4() throws {
        let g = try #require(Grid(string: "007060200040103070500000001090602080100000004060705020400000002020901030001070600"))
        let v = try #require(Grid(string: "017060200240103076506027001790602080152000764860705020470006012620901437001274600"))
        // La page donne les chiffres posés, pas les candidats : on fait d'abord les coups simples.
        var s = CoachSolver(values: v.cells, givens: g)
        while s.step(using: .extendedRectangle4) == nil, let next = s.nextStep(upTo: .nakedTriple) { s.apply(next) }
        let step = try #require(s.step(using: .extendedRectangle4))
        #expect(step.overview.cells == [29, 31, 33, 47, 49, 51])
        #expect(Set(step.eliminations) == [CandidateRef(cell: 33, digit: 3), CandidateRef(cell: 51, digit: 3)])
    }

    /// Sudoku Studio, « Extended Rectangle Type 3 Cannibalism » : une case du motif perd aussi un candidat.
    @Test func sudokuStudioType3() throws {
        let g = try #require(Grid(string: "030100000100050009004008000005020800060000003200360010700000060090001200002070008"))
        let v = try #require(Grid(string: "030100002100050009004008001315020806460810023200360010701000060093001200042070108"))
        var s = Self.solver(g.cells, v.cells, "611 913 517 418 428 631 537 338 467 569 576 477 577 581 588 596 996 598")
        let solution = try #require(Solver.solve(g))
        var cells = Set<[Int]>()
        while let step = s.step(using: .extendedRectangle3) {
            #expect(step.eliminations.allSatisfy { solution[$0.cell] != $0.digit })
            cells.insert(step.overview.cells.sorted())
            s.apply(step)
        }
        #expect(!cells.isEmpty)
    }

    // MARK: - Un presque-motif par condition

    /// Grille vide, candidats au complet sauf ceux qu'on donne ; `values` : chiffres posés.
    static func state(_ cands: [Int: [UInt8]], values: [Int: UInt8] = [:], remove: [(UInt8, [Int])] = [], givens: Grid? = Grid(), uniqueness: Bool = true) -> CoachSolver {
        var v = [UInt8](repeating: 0, count: 81)
        for (c, d) in values { v[c] = d }
        var c = CoachSolver(values: v, givens: nil).candidates
        for (d, cells) in remove { for x in cells { c[x] &= ~Sudoku.bit(d) } }
        for (x, ds) in cands { c[x] = ds.reduce(0) { $0 | Sudoku.bit($1) } }
        return CoachSolver(values: v, candidates: c, givens: givens, uniqueness: uniqueness)
    }

    /// Par `step(using:)`, puis par la recherche elle-même, que `nextStep` appelle sans autre garde.
    static func found(_ s: CoachSolver, _ t: Tactic) -> Set<CandidateRef>? {
        let direct = CoachBoard.stages.first { $0.tactics.contains(t) }?.find(CoachBoard(s), t).map { Set($0.eliminations) }
        #expect(direct == s.step(using: t).map { Set($0.eliminations) })
        return direct
    }
    static func at(_ d: UInt8, _ cells: Int...) -> [CandidateRef] { cells.map { CandidateRef(cell: $0, digit: d) } }

    @Test func incompleteNeedsEachCondition() {
        // L1C1, L1C4, L2C1 : 1 et 2. L2C4 : il manque le 2.
        let good: [Int: [UInt8]] = [0: [1, 2], 3: [1, 2], 9: [1, 2], 12: [1, 5, 6]]
        func t(_ c: [Int: [UInt8]], uniqueness: Bool = true) -> Set<CandidateRef>? { Self.found(Self.state(c, uniqueness: uniqueness), .incompleteRectangle) }
        #expect(t(good) == Set(Self.at(1, 12)))
        #expect(t(good, uniqueness: false) == nil)
        // Une case n'a aucun des deux chiffres.
        #expect(t([0: [1, 2], 3: [1, 2], 9: [1, 2], 12: [4, 5, 6]]) == nil)
        // Rectangle complet : c'est `uniqueRectangle1`, pas ce cas.
        #expect(t([0: [1, 2], 3: [1, 2], 9: [1, 2], 12: [1, 2, 5, 6]]) == nil)
        // Quatre blocs.
        #expect(t([0: [1, 2], 3: [1, 2], 27: [1, 2], 30: [1, 5, 6]]) == nil)
        // Deux cases gardiennes, chiffres en plus différents : rien ne sort sans autre condition.
        #expect(t([0: [1, 2], 3: [1, 2], 9: [1, 2, 7], 12: [1, 5, 6]]) == nil)
        // Impossible à remplir avec 1 et 2 : le motif ne menace rien.
        #expect(t([0: [1, 2], 3: [1], 9: [1, 2], 12: [1, 5, 6]]) == nil)
        // Un coin déjà rempli : ce n'est plus cette technique.
        #expect(Self.found(Self.state([3: [1, 2], 9: [1, 2], 12: [1, 5, 6]], values: [0: 1]), .incompleteRectangle) == nil)
    }

    @Test func incompleteHiddenNeedsItsPlaces() {
        // L1C1 = {1, 2} ; coin opposé L2C4. Le 1 n'est, sur la ligne 2 et la colonne 4, que dans le rectangle.
        let cands: [Int: [UInt8]] = [0: [1, 2], 3: [1, 2, 7], 9: [1, 8, 9], 12: [1, 2, 5, 6]]
        let row = Array(10..<18).filter { $0 != 12 }, col = [21, 30, 39, 48, 57, 66, 75]
        #expect(Self.found(Self.state(cands, remove: [(1, row + col)]), .incompleteRectangle) == Set(Self.at(2, 12)))
        // Une autre place du 1 sur la ligne, puis sur la colonne.
        #expect(Self.found(Self.state(cands, remove: [(1, row.dropLast() + col)]), .incompleteRectangle) == nil)
        #expect(Self.found(Self.state(cands, remove: [(1, row + col.dropLast())]), .incompleteRectangle) == nil)
        // Le 1 n'est pas possible en L2C1 : « les deux coins voisins prendraient le 1 » serait faux.
        var gone = cands
        gone[9] = [2, 8, 9]
        #expect(Self.found(Self.state(gone, remove: [(1, row + col)]), .incompleteRectangle) == nil)
    }

    @Test func incompleteDiagonalNeedsItsLines() {
        // Gardiens en L1C1 et L2C4 ; le 1 n'est que dans le rectangle sur les lignes 1 et 2. Il manque le 2 en L1C1.
        let cands: [Int: [UInt8]] = [0: [1, 5, 6], 3: [1, 2], 9: [1, 2], 12: [1, 2, 7, 8]]
        let one = [1, 2, 4, 5, 6, 7, 8], two = one.map { $0 + 9 }
        #expect(Self.found(Self.state(cands, remove: [(1, one + two)]), .incompleteRectangle) == Set(Self.at(1, 0, 12)))
        #expect(Self.found(Self.state(cands, remove: [(1, one + two.dropLast())]), .incompleteRectangle) == nil)
    }

    @Test func avoidableNeedsEachCondition() {
        // L1C1 = 1 et L1C4 = 2 posés ; L2C1 attend 2, L2C4 attend 1. Même candidat en plus : 5.
        func t(_ a: [UInt8], _ b: [UInt8], _ values: [Int: UInt8] = [0: 1, 3: 2], givens: Grid? = Grid(), uniqueness: Bool = true,
               _ tactic: Tactic = .avoidableRectangle2) -> Set<CandidateRef>? {
            Self.found(Self.state([9: a, 12: b], values: values, givens: givens, uniqueness: uniqueness), tactic)
        }
        #expect(t([2, 5], [1, 5]) == Set(Self.at(5, 10, 11, 13, 14, 15, 16, 17)))
        #expect(t([2, 5], [1, 5], givens: nil) == nil)
        #expect(t([2, 5], [1, 5], uniqueness: false) == nil)
        for c in [0, 3] { // un chiffre de départ dans le motif
            var g = Grid(); g[c] = c == 0 ? 1 : 2
            #expect(t([2, 5], [1, 5], givens: g) == nil)
        }
        #expect(t([2, 5], [5, 6]) == nil) // L2C4 n'a plus le 1
        #expect(t([2, 5], [1, 6]) == nil) // deux chiffres en plus : pas un type 2
        #expect(t([2, 5], [1, 5], [0: 1, 3: 4]) == nil) // les cases remplies ne suivent pas le motif
        // Quatre blocs.
        #expect(Self.found(Self.state([27: [2, 5], 30: [1, 5]], values: [0: 1, 3: 2]), .avoidableRectangle2) == nil)
    }

    @Test func avoidableType3NeedsItsSet() {
        func t(_ other: [UInt8], givens: Grid? = Grid()) -> Set<CandidateRef>? {
            Self.found(Self.state([9: [2, 5], 12: [1, 6], 17: other], values: [0: 1, 3: 2], givens: givens), .avoidableRectangle3)
        }
        #expect(t([5, 6]) == Set(Self.at(5, 10, 11, 13, 14, 15, 16) + Self.at(6, 10, 11, 13, 14, 15, 16)))
        #expect(t([5, 6, 7]) == nil)
        #expect(t([5, 6], givens: nil) == nil)
    }

    /// Lignes 1 et 2, colonnes 1, 4 et 7, chiffres 1, 2 et 3 ; il manque des candidats.
    static let six: [Int: [UInt8]] = [0: [1, 2], 3: [1, 3], 9: [2, 3], 12: [1, 2, 3], 6: [1, 2, 3, 4], 15: [1, 3, 5]]

    @Test func extendedNeedsEachCondition() {
        let col = [24, 33, 42, 51, 60, 69, 78]
        #expect(Self.found(Self.state(Self.six, remove: [(1, col)]), .extendedRectangle4) == Set(Self.at(2, 6) + Self.at(3, 6, 15)))
        #expect(Self.found(Self.state(Self.six, remove: [(1, col)], uniqueness: false), .extendedRectangle4) == nil)
        #expect(Self.found(Self.state(Self.six, remove: [(1, Array(col.dropLast()))]), .extendedRectangle4) == nil)
        var three = Self.six; three[78] = [4, 5]
        let free = [24, 33, 42, 51, 60, 69]
        #expect(Self.found(Self.state(three), .extendedRectangle3) == Set(free.flatMap { Self.at(4, $0) + Self.at(5, $0) }))
        #expect(Self.found(Self.state(three, uniqueness: false), .extendedRectangle3) == nil)
        three[78] = [4, 5, 6]
        #expect(Self.found(Self.state(three), .extendedRectangle3) == nil)
        // Un seul chiffre en plus : c'est un type 2, pas un type 3.
        three[78] = [4, 5]; three[15] = [1, 3, 4]
        #expect(Self.found(Self.state(three), .extendedRectangle3) == nil)
        three[15] = [1, 3, 5]
        // Un quatrième chiffre dans une case loin des deux autres : trois cases gardiennes sans zone commune.
        three[78] = [4, 5]; three[0] = [1, 2, 7]
        #expect(Self.found(Self.state(three), .extendedRectangle3) == nil)
        // Deux rangées de deux bandes différentes.
        let far = Dictionary(uniqueKeysWithValues: Self.six.map { ($0 >= 9 ? $0 + 18 : $0, $1) })
        #expect(Self.found(Self.state(far, remove: [(1, [15, 24, 42, 51, 60, 69, 78])]), .extendedRectangle4) == nil)
    }

    @Test func largeNeedsEachCondition() {
        // Lignes 1 et 2, quatre colonnes, chiffres 1 à 4.
        func t(_ columns: [Int], second: Int = 9, odd: [UInt8] = [1, 2, 4, 5], uniqueness: Bool = true) -> Set<CandidateRef>? {
            var c: [Int: [UInt8]] = [:]
            for k in columns { c[k] = [1, 2, 3, 4]; c[second + k] = [1, 2, 3, 4] }
            c[second + columns[3]] = odd
            return Self.found(Self.state(c, uniqueness: uniqueness), .largeRectangle)
        }
        #expect(t([0, 1, 3, 6]) == Set(Self.at(1, 15) + Self.at(2, 15) + Self.at(4, 15)))
        #expect(t([0, 1, 3, 4]) != nil) // deux blocs de quatre cases
        #expect(t([0, 1, 3, 6], uniqueness: false) == nil)
        #expect(t([0, 1, 2, 3]) == nil) // six cases dans un bloc pour quatre chiffres : autre impossibilité
        #expect(t([0, 1, 3, 6], second: 27) == nil) // deux bandes
        #expect(t([0, 1, 3, 6], odd: [1, 2, 4]) == nil) // sans gardien, rien à conclure
        #expect(t([0, 1, 3, 6], odd: [5, 6]) == nil) // une case n'a aucun chiffre du motif
    }

    // MARK: - Sûreté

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

    /// Grilles depuis le début, puis parties en cours (chiffres justes posés au hasard, puis quelques coups simples). Aucun retrait ne contredit la solution.
    @Test func eliminationsAreTrueOnRealGrids() throws {
        var rng = SeededRandom(seed: 31_12), states = 0, hits: [Tactic: Int] = [:]
        func play(_ puzzle: Grid, _ solution: Grid, times: Int) {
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
                        for e in step.eliminations {
                            #expect(solution[e.cell] != e.digit, "\(t) \(puzzle.string) \(Grid(cells: v).string)")
                            #expect(s.candidates[e.cell] & Sudoku.bit(e.digit) != 0)
                        }
                        #expect(step.overview.cells.allSatisfy { puzzle[$0] == 0 })
                        for l in step.beats.flatMap(\.lines) { for i in 0..<9 { #expect(l.key.contains("%\(i + 1)$@") == (i < l.args.count), "\(l.key)") } }
                    }
                    guard let next = s.nextStep(upTo: turn == 0 ? .xyChain : .extendedRectangle) else { break }
                    s.apply(next)
                }
            }
        }
        #if DEBUG
        let grids = (extreme: 2, random: 15) // sans optimisation, la série entière prend plus de trois minutes
        #else
        let grids = (extreme: 20, random: 250)
        #endif
        for g in Self.extreme.prefix(grids.extreme) {
            let p = try #require(Grid(string: g))
            play(p, try #require(Solver.solve(p)), times: 10)
        }
        let hard = states
        for _ in 0..<grids.random {
            let (p, solution) = Generator.minimalPuzzle(rng: &rng)
            play(p, solution, times: 4)
        }
        #if !DEBUG
        #expect(hard >= 500 && states - hard >= 1500)
        #expect(Self.tactics.allSatisfy { hits[$0, default: 0] > 0 }, "\(states) états, \(hits)")
        #endif
        print("Rectangles : \(states) états, dont \(hard) de grilles extrêmes,", Self.tactics.map { "\($0) \(hits[$0, default: 0])" }.joined(separator: ", "))
    }
}

import Testing
@testable import SudokuKit

/// Lot Mortels : matrice unique, matrice moins une case, Borescoper, Qiu. Grilles et états publiés : `MortelsGrilles.swift`.
/// Les énumérations n'utilisent aucune fonction du moteur : `RectanglesTests.fillings` et `footprint` sont des listes ordinaires.
@Suite("Coach : motifs mortels rares")
struct MortelsTests {
    static let tactics: [Tactic] = [.uniqueMatrix, .rotatingPattern, .borescoper, .qiuPattern]
    typealias R = RectanglesTests

    // MARK: - Énumérations

    static func touch(_ a: Int, _ b: Int) -> Bool { a / 9 == b / 9 || a % 9 == b % 9 || (a / 27 == b / 27 && a % 9 / 3 == b % 9 / 3) }

    /// Ce qui décide de l'énumération : quelles cases partagent une ligne, une colonne, un bloc. Deux formes de même tableau
    /// ont exactement les mêmes remplissages et les mêmes jumeaux.
    static func table(_ cells: [Int]) -> [Int] {
        var out: [Int] = []
        for a in cells { for b in cells {
            let row = a / 9 == b / 9 ? 1 : 0, col = a % 9 == b % 9 ? 2 : 0, box = a / 27 == b / 27 && a % 9 / 3 == b % 9 / 3 ? 4 : 0
            out.append(row + col + box)
        } }
        return out
    }

    /// [remplissages sans jumeau, nombre total], pour chaque genre de forme de la liste.
    static func results(_ shapes: [[Int]], _ k: Int) -> Set<[Int]> {
        var seen = Set<[Int]>(), out = Set<[Int]>()
        for s in shapes where seen.insert(table(s)).inserted { let n = R.lonely(s, k); out.insert([n.alone, n.all]) }
        return out
    }

    @Test func everyShapeIsDeadly() {
        let matrix = CoachBoard.matrixShapes
        let seven = CoachBoard.borescoperShapes.filter { $0.count == 7 }, eight = CoachBoard.borescoperShapes.filter { $0.count == 8 }
        #expect(matrix.count == 162 && Set(matrix.map { Set($0) }).count == 162 && matrix.allSatisfy { Set($0).count == 9 })
        #expect(seven.count == 11664 && eight.count == 2916 && CoachBoard.borescoperShapes.count == 14580)
        #expect(Set(CoachBoard.borescoperShapes.map { Set($0) }).count == 14580)
        #expect(Self.results(matrix, 4) == [[0, 1056]])
        #expect(Self.results(seven, 3) == [[0, 24]])
        #expect(Self.results(eight, 4) == [[0, 384]])
        #expect(CoachBoard.rotatingShapes.count == 1458 && Set(CoachBoard.rotatingShapes.map { Set($0) }).count == 1458)
    }

    /// Les presque-motifs : un chiffre de plus, une case de moins ou déplacée, et des remplissages restent sans jumeau.
    @Test func almostShapesAreNotDeadly() {
        #expect(Self.results(CoachBoard.rotatingShapes, 4) == [[192, 864]]) // d'où la vérification à chaque fois
        #expect(R.lonely(CoachBoard.matrixShapes[0], 5).alone == 6480)
        #expect(R.lonely([0, 3, 6, 9, 12, 15, 27, 30, 33], 4).alone > 0)    // une ligne d'une autre bande
        #expect(R.lonely([0, 1, 9, 10, 3, 12, 27, 28], 5).alone == 3840)
        #expect(R.lonely([0, 1, 9, 3, 12, 27, 28], 4).alone == 360)
        #expect(R.lonely([0, 1, 9, 10, 3, 12, 27], 4).alone == 96)          // un bras d'une seule case
        #expect(R.lonely([0, 1, 9, 10, 3, 13, 27, 28], 4).alone > 0)        // un bras de travers
    }

    /// Des candidats manquent : tout remplissage encore permis a son jumeau, permis ou non. C'est l'usage qu'en fait le moteur.
    @Test func missingCandidatesKeepTheTwin() {
        var rng = SeededRandom(seed: 7), tried = 0
        let shapes: [([Int], Int)] = [(CoachBoard.matrixShapes[0], 4), (CoachBoard.borescoperShapes[0], 3), (CoachBoard.borescoperShapes[14000], 4)]
        for (cells, k) in shapes {
            let all = R.fillings(cells, k), prints = all.map { R.footprint(cells, $0) }
            let count = prints.reduce(into: [[Int]: Int]()) { $0[$1, default: 0] += 1 }
            for _ in 0..<30 {
                let allowed = cells.map { _ in (1...k).filter { _ in rng.next() % 4 != 0 } }
                for i in all.indices where zip(all[i], allowed).allSatisfy({ $1.contains($0) }) { tried += 1; #expect(count[prints[i]]! >= 2) }
            }
        }
        #expect(tried > 500)
    }

    /// `exchanges` (moteur) contre l'énumération, avec des candidats au hasard dans les huit cases : mêmes remplissages, refus
    /// dès qu'un seul n'a pas de jumeau, et chaque jumeau rendu est juste et différent.
    @Test func conditionalCheckIsExact() {
        var rng = SeededRandom(seed: 8), yes = 0, no = 0
        for turn in 0..<400 {
            let cells = CoachBoard.rotatingShapes[rng.next(below: 1458)]
            let allowed = cells.map { _ in (UInt8(1)...4).filter { _ in rng.next() % 4 < (turn % 2 == 0 ? 2 : 3) } }
            var state = [Int: [UInt8]]()
            for (c, a) in zip(cells, allowed) { state[c] = a }
            let got = CoachBoard(R.state(state)).exchanges(cells, 0b1111, limit: .max)
            let all = R.fillings(cells, 4), prints = Dictionary(grouping: all, by: { R.footprint(cells, $0) })
            let mine = all.filter { zip($0, allowed).allSatisfy { $1.contains(UInt8($0)) } }
            if mine.contains(where: { prints[R.footprint(cells, $0)]!.count == 1 }) { no += 1; #expect(got == nil); continue }
            guard let got else { Issue.record("refusé à tort"); continue }
            if !got.isEmpty { yes += 1 }
            #expect(Set(got.map { $0.fill.map(Int.init) }) == Set(mine) && got.count == mine.count)
            for e in got { #expect(e.fill != e.twin && prints[R.footprint(cells, e.fill.map(Int.init))]!.contains(e.twin.map(Int.init))) }
        }
        #expect(yes > 20 && no > 20, "\(yes) \(no)")
    }

    // MARK: - Qiu, exhaustif

    /// Toutes les paires de rangées d'une bande (la première vaut 1…9 au nom des chiffres près), les deux premières colonnes, x et
    /// y de part et d'autre, et tous les ensembles maximaux de cases remplies à une seule chaîne ouverte. On suit le TEXTE
    /// de l'explication : échanger x et y, puis réparer case après case depuis l'un ou l'autre doublon.
    @Test func qiuAlwaysHasASecondSolution() {
        var rows = 0, cases = 0, almost = 0, stuck = 0
        #if DEBUG
        let step = 40 // sans optimisation, on n'en prend qu'une partie
        #else
        let step = 1
        #endif
        var second = [Int]()
        func each(_ use: ([Int]) -> Void) {
            if second.count == 9 { use(second); return }
            for d in 0..<9 where d / 3 != second.count / 3 && !second.contains(d) { second.append(d); each(use); second.removeLast() }
        }
        each { b in
            rows += 1
            guard rows % step == 0 else { return }
            let g = [Array(0..<9), b]
            // Cases : rangée * 9 + colonne. y est dans la colonne 0, x dans la colonne 1.
            for yRow in 0..<2 { for xRow in 0..<2 {
                let y = g[yRow][0], x = g[xRow][1]
                guard x != g[0][0], x != g[1][0], y != g[0][1], y != g[1][1] else { continue } // C1 et C2 l'interdisent
                var h = g; h[yRow][0] = x; h[xRow][1] = y
                /// Répare en retournant des colonnes, à partir de la colonne `c`, qui porte un des deux doublons.
                func repair(from c: Int) -> Set<Int> {
                    var k = h, now = c, turned = Set<Int>()
                    while Set(k[0]).count < 9, turned.count < 9 {
                        let up = k[0][now]
                        k[0][now] = k[1][now]; k[1][now] = up; turned.insert(now)
                        let d = k[0][now]
                        guard let next = (0..<9).first(where: { $0 != now && k[0][$0] == d }) else { break }
                        now = next
                    }
                    #expect(Set(k[0]).count == 9 && Set(k[1]).count == 9)
                    return turned
                }
                var ways: [Set<Int>] = [[]]
                if xRow != yRow {
                    let double = yRow == 0 ? x : y, two = (0..<9).filter { h[0][$0] == double }
                    #expect(two.count == 2)
                    ways = two.map { repair(from: $0) }
                    #expect(ways[0].isDisjoint(with: ways[1]))
                }
                // Les anneaux de cases liées (face à face, ou même chiffre) dans la grille de départ.
                let gone: Set<Int> = [yRow * 9, xRow * 9 + 1]
                var left = Set(0..<18), rings: [[Int]] = []
                while let start = left.min() {
                    var ring: [Int] = [], at = start
                    while left.contains(at) {
                        let facing = (at + 9) % 18, d = g[facing / 9][facing % 9], other = 1 - facing / 9
                        ring += [at, facing]; left.remove(at); left.remove(facing)
                        at = other * 9 + g[other].firstIndex(of: d)!
                    }
                    rings.append(ring)
                }
                let whole = rings.filter { gone.isDisjoint(with: $0) }.flatMap { $0 }
                var arcs: [[Int]] = []
                for ring in rings {
                    let cut = ring.indices.filter { gone.contains(ring[$0]) }
                    for (i, c) in cut.enumerated() {
                        let end = i + 1 < cut.count ? cut[i + 1] : cut[0] + ring.count
                        arcs.append(((c + 1)..<max(end, c + 1)).map { ring[$0 % ring.count] })
                    }
                }
                func free(_ fixed: [Int]) -> Bool { ways.contains { $0.isDisjoint(with: fixed.map { $0 % 9 }) } }
                for arc in arcs { cases += 1; #expect(free(whole + arc), "\(b) \(x) \(y)") }
                if arcs.filter({ !$0.isEmpty }).count == 2 { almost += 1; if !free(whole + arcs.flatMap { $0 }) { stuck += 1 } }
            } }
        }
        #expect(rows == 12096 && cases > 1000)
        #expect(stuck > 0 && stuck < almost, "avec deux chaînes, la réparation peut être bloquée : \(stuck) sur \(almost)")
        print("Qiu :", rows, "paires de rangées,", cases, "cas ; deux chaînes :", stuck, "bloqués sur", almost)
    }

    // MARK: - Exemples publiés

    /// http://forum.enjoysudoku.com/distinction-theory-t35042.html : « 35 in N4 are in r46c12, so r7c12 must have another digit, so r7c2=8. »
    @Test func forumQiu() throws {
        let line = try #require(Self.published.first { $0.contains("|120000050073105") }), (s, solution) = try Self.state(line)
        let step = try #require(s.step(using: .qiuPattern))
        #expect(Set(step.eliminations) == Set(R.at(3, 55) + R.at(5, 55)) && solution[55] == 8)
        #expect(step.overview.cells == [54, 55])
    }

    /// Tutoriel de Sudoku Studio, premier exemple : huit cases r1c456, r6c46, r8c456, et « r8c5 <> 15 ».
    @Test func studioRotating() throws {
        let line = try #require(Self.published.first { $0.contains("|000000009001408705") }), (s, _) = try Self.state(line)
        let step = try #require(s.step(using: .rotatingPattern))
        #expect(step.overview.cells.sorted() == [3, 4, 5, 48, 50, 66, 67, 68])
        #expect(Set(step.eliminations) == Set(R.at(1, 67) + R.at(5, 67)))
    }

    /// Les états publiés sous ces noms (Sudoku Studio, Test-Examples.txt) : la source ne donne pas les éliminations.
    @Test func publishedStates() throws {
        var hits: [Tactic: Int] = [:]
        for line in Self.published {
            let (s, solution) = try Self.state(line)
            for t in Self.tactics { if let step = s.step(using: t) { hits[t, default: 0] += 1; try CoachTests.check(step, s, solution) } }
        }
        print("États publiés :", hits.map { "\($0) \($1)" }.sorted())
        #expect(hits[.qiuPattern, default: 0] >= 10 && hits[.rotatingPattern, default: 0] >= 5)
    }

    static func state(_ line: String) throws -> (CoachSolver, Grid) {
        let f = line.split(separator: "|", omittingEmptySubsequences: false).map(String.init)
        let g = try #require(Grid(string: f[1])), v = try #require(Grid(string: f[2]))
        return (R.solver(g.cells, v.cells, f[3]), try #require(Solver.solve(g)))
    }

    // MARK: - Un presque-motif par condition

    /// `base` dans les cases du motif, sauf `odd`. Les autres cases ont cinq autres chiffres : aucun motif voisin ne gêne.
    static func quads(_ cells: [Int], _ base: [UInt8] = [1, 2, 3, 4], odd: [Int: [UInt8]], rest: [UInt8] = [5, 6, 7, 8, 9]) -> [Int: [UInt8]] {
        var c = [Int: [UInt8]]()
        for x in 0..<81 { c[x] = rest }
        for x in cells { c[x] = base }
        return c.merging(odd) { $1 }
    }

    @Test func matrixNeedsEachCondition() {
        let m = [0, 3, 6, 9, 12, 15, 18, 21, 24]
        func t(_ cells: [Int], _ base: [UInt8] = [1, 2, 3, 4], _ odd: [Int: [UInt8]] = [0: [1, 2, 3, 7, 8]], values: [Int: UInt8] = [:], uniqueness: Bool = true) -> Set<CandidateRef>? {
            R.found(R.state(Self.quads(cells, base, odd: odd), values: values, uniqueness: uniqueness), .uniqueMatrix)
        }
        let want = Set(R.at(1, 0) + R.at(2, 0) + R.at(3, 0))
        #expect(t(m) == want)
        #expect(t([0, 27, 54, 1, 28, 55, 2, 29, 56]) == want)             // trois colonnes au lieu de trois lignes
        #expect(t(m, uniqueness: false) == nil)
        #expect(t(m, [1, 2, 3, 4, 5]) == nil)                             // cinq chiffres
        #expect(t([0, 3, 6, 9, 12, 15, 27, 30, 33]) == nil)               // une ligne d'une autre bande
        #expect(t([0, 1, 6, 9, 10, 15, 18, 19, 24]) == nil)               // deux colonnes d'un même bloc
        #expect(t(m, [1, 2, 3, 4], [:]) == nil)                           // sans gardien
        #expect(t(m, [1, 2, 3, 4], [0: [7, 8]]) == nil)                   // une case sans aucun des quatre chiffres
        #expect(t(m, [1, 2, 3, 4], [0: [1, 7], 24: [2, 8]]) == nil)       // deux gardiens sans rapport
        #expect(t(Array(m.dropLast()), values: [24: 5]) == nil)           // une case déjà remplie
        #expect(t(m, [1, 2, 3, 4], [0: [1, 7], 3: [2], 6: [2]]) == nil)   // impossible à remplir
        // Quatre coins n'ont que 1 et 2 : c'est un rectangle unique, plus simple.
        let named: [Int: [UInt8]] = [0: [1, 2, 7], 3: [1, 2], 9: [1, 2], 12: [1, 2]]
        #expect(t(m, [1, 2, 3, 4], named) == nil)
        #expect(R.found(R.state(Self.quads(m, odd: named)), .uniqueRectangle1) == Set(R.at(1, 0) + R.at(2, 0)))
    }

    /// Un quart des 864 remplissages (ils ont tous été essayés une fois), chacun seul permis, plus un gardien en première case : le motif ne sort jamais sans jumeau.
    @Test func rotatingNeedsATwinForEveryFilling() {
        let cells = CoachBoard.rotatingShapes[4], all = R.fillings(cells, 4), prints = Dictionary(grouping: all, by: { R.footprint(cells, $0) })
        var found = 0, lonely = 0, named = 0
        #if DEBUG
        let step = 48
        #else
        let step = 4
        #endif
        for f in Swift.stride(from: 0, to: all.count, by: step).map({ all[$0] }) {
            // Un chiffre présent deux fois : sinon le 9 pourrait prendre sa place dans un autre motif, juste lui aussi.
            let i = f.indices.first { i in f.filter { $0 == f[i] }.count > 1 }!
            var c = Self.quads([], odd: [:], rest: [5, 6, 7, 8])
            for (x, d) in zip(cells, f) { c[x] = [UInt8(d)] }
            c[cells[i]]!.append(9)
            let s = R.state(c), got = CoachBoard(s).rotatingPattern().map { Set($0.eliminations) }
            if prints[R.footprint(cells, f)]!.count == 1 { lonely += 1; #expect(got == nil); continue }
            if CoachBoard(s).alreadyNamed(cells, 0b1111) { named += 1; #expect(got == nil); continue }
            found += 1
            #expect(got == [CandidateRef(cell: cells[i], digit: UInt8(f[i]))])
            #expect(CoachBoard(R.state(c, uniqueness: false)).rotatingPattern() == nil)
        }
        #expect(lonely > 0 && found > 0, "\(lonely) \(found) \(named)")
        #expect(step > 4 || (lonely > 30 && found > 30 && named > 0), "\(found) \(named)")
        // Tous les candidats : trop de façons, dont certaines sans jumeau.
        #expect(R.found(R.state(Self.quads(cells, odd: [cells[0]: [1, 2, 3, 4, 9]])), .rotatingPattern) == nil)
    }

    @Test func borescoperNeedsEachCondition() {
        // Carré L1C1, L1C2, L2C1, L2C2 ; bras L1C4, L2C4 et L4C1, L4C2.
        func t(_ cells: [Int], _ base: [UInt8] = [1, 2, 3, 4], odd: [UInt8] = [1, 2, 7, 8], values: [Int: UInt8] = [:], uniqueness: Bool = true) -> Set<CandidateRef>? {
            R.found(R.state(Self.quads(cells, base, odd: [cells[0]: odd]), values: values, uniqueness: uniqueness), .borescoper)
        }
        let eight = [0, 1, 9, 10, 3, 12, 27, 28], seven = [0, 1, 9, 3, 12, 27, 28], want = Set(R.at(1, 0) + R.at(2, 0))
        #expect(t(eight) == want)
        #expect(t(seven, [1, 2, 3]) == want)
        #expect(t([0, 9, 10, 3, 12, 27, 28], [1, 2, 3]) == want)          // une autre case du carré en moins
        #expect(t(eight, uniqueness: false) == nil)
        #expect(t(seven) == nil)                                          // sept cases, quatre chiffres
        #expect(t(eight, [1, 2, 3, 4, 5]) == nil)                         // cinq chiffres
        #expect(t([0, 1, 9, 10, 3, 13, 27, 28]) == nil)                   // bras de travers
        #expect(t([0, 1, 9, 10, 3, 12, 27, 37]) == nil)                   // l'autre bras de travers
        #expect(t([0, 1, 9, 10, 3, 12, 27]) == nil)                       // bras d'une seule case
        #expect(t([0, 3, 9, 12, 6, 15, 27, 30]) == nil)                   // carré sur deux blocs
        #expect(t([0, 1, 9, 10, 3, 12, 28], values: [27: 5]) == nil)      // une case déjà remplie
        #expect(t(eight, odd: [7, 8]) == nil)                             // une case sans chiffre du motif
        // Un rectangle à deux chiffres dans le motif : il garde son nom.
        let named = Self.quads(eight, odd: [0: [1, 2, 7], 9: [1, 2], 3: [1, 2], 12: [1, 2]])
        #expect(R.found(R.state(named), .borescoper) == nil && R.found(R.state(named), .uniqueRectangle1) != nil)
    }

    @Test func qiuNeedsEachCondition() {
        // Lignes 1 et 2, une seule case remplie (L1C9). Dans le bloc 1, le 1, le 2 et le 3 n'ont de place que dans le carré.
        let away = [2, 11, 18, 19, 20], cands: [Int: [UInt8]] = [27: [1, 2], 28: [1, 3, 5]]
        func t(_ c: [Int: [UInt8]], values: [Int: UInt8] = [8: 9], lock: [(UInt8, [Int])]? = nil, uniqueness: Bool = true) -> Set<CandidateRef>? {
            R.found(R.state(c, values: values, remove: lock ?? [(1, away), (2, away), (3, away)], uniqueness: uniqueness), .qiuPattern)
        }
        let want = Set(R.at(1, 28) + R.at(3, 28))
        #expect(t(cands) == want)
        #expect(t(cands, values: [8: 9, 17: 8]) == want)                  // deux cases face à face : une seule chaîne
        #expect(t(cands, values: [8: 7, 9: 7]) == want)                   // le carré peut avoir une case remplie
        #expect(t(cands, uniqueness: false) == nil)
        #expect(t(cands, values: [8: 9, 16: 8]) == nil)                   // deux chaînes
        #expect(t(cands, values: [:]) == nil)                             // aucune case remplie
        #expect(t(cands, lock: [(1, Array(away.dropLast())), (2, away), (3, away)]) == nil) // le 1 a une autre place
        // Le 3 n'a de place que dans la colonne de L4C2 : L4C2 ne pourrait pas l'avoir, aucun remplissage ne menace.
        #expect(t([27: [1, 2], 28: [3, 5]], lock: [(1, away), (2, away), (3, away + [0, 9])])?.contains { $0.cell == 28 } != true)
        // La case déplacée ne perd rien (la règle peut servir ailleurs dans cette grille presque vide).
        #expect(t([27: [1, 2], 37: [1, 3, 5]])?.contains { $0.cell == 37 } != true) // pas sur la même ligne
        #expect(t([27: [1, 2], 29: [1, 3, 5]])?.contains { $0.cell == 29 } != true) // pas dans une colonne du carré
        #expect(t([27: [1, 2, 6], 28: [1, 3, 5]]) == nil)                 // deux gardiens sans rapport
        #expect(t([27: [1, 2]], values: [8: 9, 28: 5]) == nil)            // une des deux cases est déjà remplie
        // Lignes 1 et 4 au lieu de 1 et 2 : deux bandes.
        #expect(R.found(R.state([54: [1, 2], 55: [1, 3, 5]], values: [8: 9], remove: [(1, [2, 9, 10, 11, 18, 19, 20])]), .qiuPattern) == nil)
    }

    // MARK: - Sûreté et images

    @Test func eliminationsAreTrueOnRealGrids() throws {
        var rng = SeededRandom(seed: 2027), states = 0, hits: [Tactic: Int] = [:], pictures = 0
        func play(_ puzzle: Grid, times: Int, upTo limit: Tactic = .xyChain) throws {
            let solution = try #require(Solver.solve(puzzle))
            for turn in 0..<times {
                var order = (0..<81).filter { puzzle[$0] == 0 }
                rng.shuffle(&order)
                var v = puzzle.cells
                for c in order.prefix(turn == 0 ? 0 : Int(rng.next() % 25)) { v[c] = solution[c] }
                var s = CoachSolver(values: v, givens: puzzle)
                while !s.isSolved {
                    guard let next = s.nextStep(upTo: turn == 0 ? limit : .hiddenTriple) else {
                        guard turn == 0, limit > .xyChain else { break }
                        let c = s.mostConstrainedCell() // à court : on révèle une case, comme `Coach.explain`
                        s.place(c, solution[c])
                        continue
                    }
                    if !next.tactic.isPlacement { // les états où un singleton suffit ne sont pas comptés
                        states += 1
                        for t in Self.tactics {
                            guard let step = s.step(using: t) else { continue }
                            hits[t, default: 0] += 1
                            #expect(step.tactic == t && step.placements.isEmpty && step.overview.cells.allSatisfy { s.values[$0] == 0 && puzzle[$0] == 0 })
                            try CoachTests.check(step, s, solution)
                            pictures += Self.checkExchange(step, s)
                        }
                    }
                    s.apply(next)
                }
            }
        }
        #if DEBUG
        let sizes = (seeds: 8, extreme: 1, random: 5)
        #else
        let sizes = (seeds: Self.seeds.count, extreme: 20, random: 900)
        #endif
        for g in Self.seeds.prefix(sizes.seeds) { try play(try #require(Grid(string: g)), times: 6) }
        let before = states
        for g in R.extreme.prefix(sizes.extreme) { try play(try #require(Grid(string: g)), times: 4, upTo: .contradictionChain) }
        let hard = states - before
        for _ in 0..<sizes.random { try play(Generator.minimalPuzzle(rng: &rng).puzzle, times: 4) }
        #if !DEBUG
        #expect(states >= 2000 && hard >= 500, "\(states) \(hard)")
        #expect(Self.tactics.allSatisfy { hits[$0, default: 0] >= 10 } && pictures > 50, "\(hits)")
        #endif
        print("Mortels : \(states) états, dont \(hard) de grilles extrêmes ;", Self.tactics.map { "\($0) \(hits[$0, default: 0])" }.joined(separator: ", "), "; images vérifiées :", pictures)
    }

    /// Les remplissages montrés sont permis, et l'échange annoncé garde les chiffres de chaque zone.
    /// Pour la matrice moins une case, toutes les façons permises doivent être montrées.
    static func checkExchange(_ step: CoachStep, _ s: CoachSolver) -> Int {
        if step.tactic == .qiuPattern { return checkChain(step, s) }
        let cells = step.overview.cells.sorted()
        func fill(_ r: [CandidateRef]) -> [Int]? {
            var by = [Int: Int]()
            for x in r { by[x.cell] = Int(x.digit) }
            return by.count == cells.count && r.count == cells.count ? cells.compactMap { by[$0] } : nil
        }
        func legal(_ f: [Int]) -> Bool {
            f.indices.allSatisfy { i in f.indices.allSatisfy { j in i == j || f[i] != f[j] || !touch(cells[i], cells[j]) } }
        }
        var shown = Set<[Int]>(), n = 0, now: [Int]?
        for b in step.beats {
            if let f = fill(b.paint.on), b.role == .why { now = f; shown.insert(f) }
            guard let first = now else { continue }
            var twin: [Int]?
            for l in b.lines {
                if l.key.hasPrefix("Échange le"), case .digit(let p) = l.args[0], case .digit(let q) = l.args[1], case .cells(let c) = l.args[2] {
                    var f = first
                    for i in f.indices where c.contains(cells[i]) { f[i] = f[i] == Int(p) ? Int(q) : f[i] == Int(q) ? Int(p) : 0 }
                    twin = f
                    let p = b.paint
                    #expect(fill(p.on + p.off + p.faded) == first, "l'image de l'échange n'est pas celle du remplissage")
                    #expect(Set((p.on + p.off).map(\.cell)) == Set(c) && Set(p.on.map(\.digit)).count == 1 && Set(p.off.map(\.digit)).count == 1)
                } else if l.key.hasPrefix("Voici l'autre") {
                    twin = fill(b.paint.off)
                } else if l.key.contains("devient"), case .cell(let c) = l.args[0], case .digit(let p) = l.args[1], case .digit(let q) = l.args[2] {
                    let i = cells.firstIndex(of: c)!
                    #expect(first[i] == Int(p))
                    twin = twin ?? first
                    twin![i] = Int(q)
                }
            }
            if let twin {
                n += 1
                #expect(legal(first) && legal(twin) && first != twin && R.footprint(cells, first) == R.footprint(cells, twin), "\(step.tactic)")
                shown.insert(twin); now = nil
            }
        }
        #expect(n > 0, "\(step.tactic) : aucun échange montré")
        if step.tactic == .rotatingPattern {
            let used = Set(step.overview.on.map(\.digit)).sorted()
            let ways = R.fillings(cells, used.count).map { $0.map { Int(used[$0 - 1]) } }.filter { f in
                zip(cells, f).allSatisfy { s.candidates[$0] & Sudoku.bit(UInt8($1)) != 0 }
            }
            #expect(used.count == 4 && (1...4).contains(ways.count) && shown.isSuperset(of: ways))
        }
        return n
    }

    /// Qiu : la chaîne dessinée est faite de liens vrais, et toute autre case remplie des deux rangées a exactement deux liens.
    static func checkChain(_ step: CoachStep, _ s: CoachSolver) -> Int {
        let p = step.beats[0].paint, lines = p.units, filled = lines.flatMap { Sudoku.units[$0] }.filter { s.values[$0] != 0 }
        func linked(_ a: Int, _ b: Int) -> Bool { a != b && ((lines[0] < 9 ? a % 9 == b % 9 : a / 9 == b / 9) || s.values[a] == s.values[b]) }
        let chain = p.path.isEmpty ? p.cells : p.path
        #expect(lines.count == 2 && Set(chain).count == chain.count && !chain.isEmpty && Set(p.cells + p.otherCells) == Set(filled))
        for (a, b) in zip(chain, chain.dropFirst()) { #expect(linked(a, b)) }
        for c in filled {
            let n = filled.filter { linked(c, $0) }.count, isEnd = c == chain.first || c == chain.last
            #expect(n == (!isEnd ? 2 : chain.count == 1 ? 0 : 1))
        }
        // L'exemple : x en C1 et y en C2, chacun avec au moins une place dans le bloc, dans la colonne (ou ligne) de l'autre.
        let example = step.beats.first { $0.lines[0].key.hasPrefix("Suppose par exemple") }!.paint, pair = step.overview.cells
        for (side, me, other) in [(example.on, pair[0], pair[1]), (example.off, pair[1], pair[0])] {
            let inBlock = side.map(\.cell).filter { $0 != me }
            #expect(Set(side.map(\.digit)).count == 1 && side.contains { $0.cell == me } && !inBlock.isEmpty)
            #expect(inBlock.allSatisfy { lines[0] < 9 ? $0 % 9 == other % 9 : $0 / 9 == other / 9 })
        }
        #expect(example.on[0].digit != example.off[0].digit)
        return 1
    }

    /// « de » ou « à » devant « les lignes 1 et 2 » donnerait « de les », « à les ».
    @Test func sentencesReadWell() throws {
        for t in Self.tactics {
            let e = try #require(t.guide?.example), step = try #require(e.step(t)?.step.step)
            for l in step.beats.flatMap(\.lines) { for (i, a) in l.args.enumerated() {
                if case .units = a { #expect(!l.key.contains(" de %\(i + 1)$@") && !l.key.contains(" à %\(i + 1)$@"), "\(l.key)") }
            } }
        }
    }
}

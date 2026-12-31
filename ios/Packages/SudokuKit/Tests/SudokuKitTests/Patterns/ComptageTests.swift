import Testing
@testable import SudokuKit

/// Lot Comptage : ensemble réparti, comptage de sous-ensemble, anneau XYZ, grand anneau.
@Suite("Coach : comptage")
struct ComptageTests {
    static let tactics: [Tactic] = [.xyzRing, .disjointSubset, .subsetCount, .fatRing]

    // MARK: - Vérificateur à part (listes ordinaires, aucune fonction du Coach)

    static func same(_ a: Int, _ b: Int) -> Bool { a / 9 == b / 9 || a % 9 == b % 9 || (a / 27 == b / 27 && a % 9 / 3 == b % 9 / 3) }

    /// Le plus grand choix de cases sans vue entre elles, en essayant tous les sous-ensembles.
    static func brute(_ cells: [Int]) -> Int {
        var best = 0
        for m in 0..<(1 << cells.count) where m.nonzeroBitCount > best {
            let pick = cells.indices.filter { m >> $0 & 1 == 1 }.map { cells[$0] }
            if pick.enumerated().allSatisfy({ i, a in pick[(i + 1)...].allSatisfy { !same(a, $0) } }) { best = pick.count }
        }
        return best
    }

    /// Peut-on remplir le groupe avec ses candidats quand (x, d) est vrai ? `unit` et `z` : la zone d'appui doit aussi garder une
    /// place pour z. Tous les remplissages légaux sont essayés, sans compter quoi que ce soit.
    static func possible(_ group: [Int], _ cand: [UInt16], _ e: CandidateRef, supports: [(z: UInt8, places: [Int])]) -> Bool {
        var put: [Int: Int] = [e.cell: Int(e.digit)]
        let open = group.filter { $0 != e.cell }.sorted { cand[$0].nonzeroBitCount < cand[$1].nonzeroBitCount }
        func free(_ c: Int, _ d: Int) -> Bool { put.allSatisfy { $0.value != d || $0.key == c || !same($0.key, c) } }
        func go(_ i: Int) -> Bool {
            if i == open.count {
                return supports.allSatisfy { s in s.places.contains { r in put[r] == Int(s.z) || (put[r] == nil && free(r, Int(s.z))) } }
            }
            for d in 1...9 where cand[open[i]] >> UInt16(d - 1) & 1 == 1 && free(open[i], d) {
                put[open[i]] = d
                if go(i + 1) { return true }
                put[open[i]] = nil
            }
            return false
        }
        return go(0)
    }

    /// Chaque retrait se prouve avec le groupe montré et ses zones d'appui, rien d'autre.
    static func proven(_ s: CoachStep, _ cand: [UInt16]) -> Bool {
        // Sur les images : cases du groupe, et pour chaque appui, le chiffre et ses places.
        var supports: [(z: UInt8, places: [Int])] = []
        for b in s.beats where b.lines.contains(where: { $0.key.hasPrefix("Mais dans") }) {
            let z = b.paint.on[0].digit
            supports.append((z, (0..<81).filter { cand[$0] >> UInt16(z - 1) & 1 == 1 && inUnit($0, b.paint.otherUnits[0]) }))
        }
        return s.eliminations.allSatisfy { !possible(s.overview.cells, cand, $0, supports: supports) }
    }
    /// Les nombres écrits dans les phrases, recomptés : cases, chiffres, total après chaque chiffre, reste après un essai.
    static func numbersAreRight(_ s: CoachStep, _ cand: [UInt16]) -> Bool {
        let group = s.overview.cells, digits = (1...9).filter { d in group.contains { cand[$0] >> UInt16(d - 1) & 1 == 1 } }
        var total = 0
        for l in s.beats.flatMap(\.lines) {
            let n = l.args.compactMap { if case .number(let n) = $0 { n } else { nil } }
            let d = l.args.compactMap { if case .digit(let d) = $0 { d } else { nil } }.first
            if l.key.hasPrefix("Prends ces") {
                guard n == [group.count, digits.count] else { return false }
            } else if l.key.contains("Total") {
                let places = group.filter { cand[$0] >> UInt16(d! - 1) & 1 == 1 }
                total += l.key.hasPrefix("Mais dans") ? 1 : brute(places)
                guard n == [total] else { return false }
            } else if l.key.hasPrefix("Le groupe a") {
                guard n == [group.count] && total == group.count || n == [group.count, total] && total == group.count + 1 else { return false }
            } else if l.key.contains("autres cases du groupe ne pourraient") {
                guard n[0] == group.count - 1, n[1] < n[0] else { return false }
            } else if l.key.hasPrefix("Sans le") {
                guard n == [group.count - 1, group.count] else { return false }
            }
        }
        return total >= group.count
    }

    static func inUnit(_ c: Int, _ u: Int) -> Bool { u < 9 ? c / 9 == u : u < 18 ? c % 9 == u - 9 : c / 27 * 3 + c % 9 / 3 == u - 18 }

    // MARK: - Le compte

    @Test func mostMatchesEnumeration() {
        var rng = SeededRandom(seed: 81), seen = [Int](repeating: 0, count: 10)
        for turn in 0..<6000 {
            // Cases au hasard, ou serrées dans deux ou trois zones : c'est là que le compte se trompe.
            var pool = Array(0..<81)
            if turn % 3 > 0 {
                let units = (0..<(1 + turn % 3)).map { _ in Int(rng.next() % 27) }
                pool = pool.filter { c in units.contains { Self.inUnit(c, $0) } }
            }
            rng.shuffle(&pool)
            let cells = Array(pool.prefix(Int(rng.next() % 10)))
            let want = Self.brute(cells)
            seen[want] += 1
            #expect(CoachBoard.most(CellSet(cells)) == want, "\(cells)")
        }
        #expect((0...5).allSatisfy { seen[$0] > 20 }, "\(seen)")
    }

    /// Tous les groupes reliés sont vus : comparé à une énumération des groupes de 3 et 4 cases, chiffre par chiffre.
    @Test func searchMissesNoGroup() throws {
        let p = try #require(Grid(string: ".3...9..5..........8.6...3.4..2...........1..219....6.6.3...72....3....1...45.8.."))
        var s = CoachSolver(p)
        while let n = s.nextStep(upTo: .hiddenPair) { s.apply(n) }
        let b = CoachBoard(s), c = s.candidates, open = (0..<81).filter { s.values[$0] == 0 }
        func least(_ g: [Int]) -> [Int] { [0] + (1...9).map { d in Self.brute(g.filter { c[$0] >> UInt16(d - 1) & 1 == 1 }) } }
        func linked(_ g: [Int]) -> Bool {
            var seen = [g[0]], next = [g[0]]
            while let x = next.popLast() { for y in g where !seen.contains(y) && Self.same(x, y) && c[x] & c[y] != 0 { seen.append(y); next.append(y) } }
            return seen.count == g.count
        }
        for (twice, slack) in [(0, 0), (1, 1), (2, 2)] {
            var found: [[Int]: [Int]] = [:]
            b.counts(size: 4, twice: twice, slack: slack) { cells, most, sum in
                #expect(found[cells.sorted()] == nil && sum == most.reduce(0, +))
                found[cells.sorted()] = most
                return 4
            }
            var want: [[Int]: [Int]] = [:]
            func pick(_ g: [Int], _ from: Int) {
                if g.count >= 3, linked(g) {
                    let m = least(g)
                    if m.reduce(0, +) <= g.count + slack, m.max()! <= 2, m.filter({ $0 == 2 }).count <= twice { want[g] = m }
                }
                if g.count < 4 { for i in from..<open.count { pick(g + [open[i]], i + 1) } }
            }
            pick([], 0)
            #expect(found == want && (slack == 0 || !want.isEmpty), "\(twice) \(slack) : \(found.count) contre \(want.count)")
        }
    }

    // MARK: - Exemples publiés

    /// Grille dessinée comme sur les forums : 81 groupes de candidats, un seul chiffre = case remplie. Les retraits
    /// annoncés (« 8-12 ») y sont encore des candidats.
    static func pencil(_ text: String) -> CoachSolver {
        let cells = text.split(whereSeparator: { !$0.isNumber }).map(String.init)
        precondition(cells.count == 81)
        let values = cells.map { $0.count == 1 ? UInt8($0)! : 0 }
        return CoachSolver(values: values, candidates: cells.map { $0.count == 1 ? 0 : $0.reduce(0) { $0 | Sudoku.bit(UInt8($1.wholeNumberValue!)) } }, givens: nil)
    }
    static func at(_ d: UInt8, _ cells: String...) -> [CandidateRef] {
        cells.map { c in let n = c.compactMap(\.wholeNumberValue); return CandidateRef(cell: n[0] * 9 + n[1] - 10, digit: d) }
    }
    static func found(_ s: CoachSolver, _ t: Tactic) -> Set<CandidateRef>? { s.step(using: t).map { Set($0.eliminations) } }
    /// Ce qu'un groupe précis donne, sans dépendre de l'ordre de recherche.
    static func group(_ s: CoachSolver, _ names: [String]) -> Set<CandidateRef> {
        let b = CoachBoard(s), cells = names.map { at(1, $0)[0].cell }
        let most = [0] + (1...9).map { CoachBoard.most(b.places[$0] & CellSet(cells)) }
        return Set(b.countEliminations(cells, most, most.reduce(0, +)))
    }

    /// Obi-Wahn, http://forum.enjoysudoku.com/distributed-disjoint-subsets-t5423.html : 5, 6 et 8 cases, avec ses retraits.
    @Test func publishedDisjointSubsets() {
        let one = Self.pencil("""
            17 3 6 178 24 9 24 18 5   59 4 127 1578 12378 2357 29 18 6   59 8 12 6 124 45 249 3 7
            4 6 58 2 18 1358 35 7 9   3 7 58 9 6 58 1 4 2   2 1 9 57 347 3457 35 6 8
            6 5 3 18 9 18 7 2 4   8 9 4 3 27 27 6 5 1   17 2 17 4 5 6 8 9 3
            """)
        #expect(Self.group(one, ["15", "35", "36", "45", "56"]) == Set(Self.at(1, "25") + Self.at(2, "25", "26", "85") + Self.at(5, "26", "46", "66") + Self.at(8, "46")))
        let two = Self.pencil("""
            8 246 126 9 56 245 3 7 14   7 234 5 134 13 1234 8 9 6   9 346 16 346 7 8 5 2 14
            256 1 236 7 3568 35 9 4 38   45 7 39 13458 13589 13459 2 6 38   46 8 369 346 2 349 1 5 7
            3 9 4 15 15 6 7 8 2   1 5 8 2 4 7 6 3 9   26 26 7 38 389 39 4 1 5
            """)
        #expect(Self.group(two, ["41", "46", "61", "66", "91", "96"]) == Set(Self.at(3, "26", "56") + Self.at(9, "56") + Self.at(4, "64") + Self.at(5, "45")))
        let three = Self.pencil("""
            4 7 28 289 189 129 5 6 3   9 256 268 23568 3568 236 1 7 4   1 56 3 456 7 46 9 2 8
            8 46 9 4567 56 467 3 1 2   2 34 7 1 39 349 6 8 5   36 1 5 36 2 8 7 4 9
            36 236 14 268 168 5 248 9 7   7 9 26 2368 4 236 28 5 1   5 8 14 279 19 1279 24 3 6
            """)
        #expect(Self.group(three, ["13", "15", "22", "32", "42", "52", "55", "95"])
            == Set(Self.at(8, "14") + Self.at(2, "23") + Self.at(3, "56") + Self.at(6, "72") + Self.at(1, "75")))
        // La recherche elle-même : chaque retrait vient d'un groupe juste.
        for s in [one, two, three] { let step = s.step(using: .disjointSubset); #expect(step.map { Self.proven($0, s.candidates) } == true) }
    }

    /// yzfwsf, http://forum.enjoysudoku.com/xyz-ring-t42209.html : deux anneaux, avec ses retraits.
    @Test func publishedRings() {
        let complete = Self.pencil("""
            136 2 46 139 5 369 7 1349 8   5 34 7 1239 239 8 134 6 49   136 8 9 4 367 367 5 13 2
            4 9 3 8 1 5 2 7 6   2 6 5 39 3479 3479 8 349 1   8 7 1 6 2349 2349 34 5 49
            7 145 8 259 2469 2469 146 124 3   9 134 46 7 8 2346 146 124 5   36 345 2 35 346 1 9 8 7
            """)
        #expect(Self.found(complete, .xyzRing) == Set(Self.at(4, "72", "82") + Self.at(3, "95")))
        let half = Self.pencil("""
            136 2 46 139 5 369 7 1349 8   5 34 7 1239 239 8 14 6 49   136 8 9 4 367 367 5 13 2
            4 9 3 8 1 5 2 7 6   2 6 5 39 3479 3479 8 49 1   8 7 1 6 249 249 3 5 49
            7 15 8 259 2469 2469 146 124 3   9 13 46 7 8 2346 146 124 5   36 345 2 35 46 1 9 8 7
            """)
        #expect(Self.found(half, .xyzRing) == Set(Self.at(6, "86") + Self.at(1, "77")))
    }

    /// États publiés de Sudoku Studio (« Fit Ring », puis « Fat Ring ») : chiffres (« + » : posé en cours de partie), candidats déjà
    /// retirés (chiffre, ligne, colonne), puis nos retraits. La source ne donne que l'état : les retraits sont prouvés à part.
    /// https://github.com/kyoyama-kazusa/Sudoku/blob/4b770f77/src/Sudoku.Analytics/Test-Examples.txt
    static let studio: [(state: String, tactic: Tactic, elim: String)] = [
        (".7.+9+8534.8+9.+2..+5+71+5+3.7.18.9..38+927+542+49+5....+8+75+8+4+162+9+3.+85+629..+7...1.+8+9.59..+35..8.:425 633 171 681 283 483 293 493 693 197",
         .xyzRing, "613"),
        (".4..+12785+5+1+2.+7..49...9+5+42.1.+51+23...47.6549...2.+4+18.5....5.21.......+6...31..79.+4..:626 331 332 632 647 948 358 668 768 671 871 971 372 772 874 678 882 883 788 988 392 698",
         .fatRing, "679"),
        ("5....3..66.+3...2.8...16.37......6....97.4.68...+68......38.72.+6.4+65...+7.27..6..+8.3:112 212 412 213 414 914 915 524 526 428 545 147 148 448 548 948 549 151 554 565 566 167 168 468 568 968 569 179 579 185 985 596",
         .fatRing, "262 945"),
        ("..42+6+5387+2+7.+3...9+1..817942...9.26+1+484.+289.75....4..+2.+95....+2....2.........7...9.2:352 361 362 363 372 381 584 585 391 691 392",
         .fatRing, "195 495 895"),
        ("..24...5.7+1+5.6.4.8..9.+51.6.1.....8...36....4..5+8+1..+6.7..3.7.5+16...51..+8.+5.+1..2.7.:316 442 244 744 446 746 254 472 281 282 482 986 994",
         .fatRing, "346 717 734 756 946 956 682"),
        ("9...+7+6...+7...+21..9.3.4+9..275.176.+9+3.+4...3+957.+3+79.....+6.4+32...98+8+976.+3...+2..98...3:864 165 866 585 489 596 197 598",
         .fatRing, "252 513 523 623"),
        ("+4......+28.7254+8...+8.32.15..+784+1.523.+3+2.78.....19+4+2378...78.24..+24861.........+4+8.2:612 615 915 317 617 621 129 929 735 638 938 639 939 572 975 578 379 579 992 995 598",
         .fatRing, "559 659 679 788"),
        ("+37...8.599...3.+8.7..879..+3...6.....3.31+9..52+82.....6.+1....893.+58...2...415.4...8.:624 626 232 632 636 544 546 756 564 566 672 678 983 684 686 293 797",
         .fatRing, "184 445 446 745 746 526"),
        ("..7..86.+5...2.+5.8.5.....13.+96+185+32....+51..39.3.....+5..2.456.....19+32..5..+5..+8....:415 915 425 725 925 633 739 456 756 459 759 262 862 468 768 469 769 879 889",
         .fatRing, "669 699 781 852"),
    ]

    static func refs(_ text: String) -> [CandidateRef] {
        text.split(separator: " ").map { let n = Int($0)!; return CandidateRef(cell: (n / 10 % 10 - 1) * 9 + n % 10 - 1, digit: UInt8(n / 100)) }
    }

    @Test func publishedFatRings() throws {
        for x in Self.studio {
            let parts = x.state.split(separator: ":").map(String.init)
            let values = parts[0].filter { $0 != "+" }.map { UInt8($0.wholeNumberValue ?? 0) }
            var c = CoachSolver(values: values, givens: nil).candidates
            for r in Self.refs(parts[1]) { c[r.cell] &= ~Sudoku.bit(r.digit) }
            let s = CoachSolver(values: values, candidates: c, givens: nil)
            let step = try #require(s.step(using: x.tactic), "\(x.state)")
            #expect(Set(step.eliminations) == Set(Self.refs(x.elim)), "\(x.state)")
            #expect(Self.proven(step, c), "\(x.state)")
        }
    }

    // MARK: - Un presque-motif par condition

    /// Grille vide : tous les candidats, sauf dans les cases données, et sauf les places retirées.
    static func state(_ cands: [String: [UInt8]], only: [(UInt8, Int, [String])] = []) -> CoachSolver {
        var c = [UInt16](repeating: Sudoku.allDigits, count: 81)
        for (d, u, keep) in only { for x in Sudoku.units[u] where !keep.map({ at(d, $0)[0].cell }).contains(x) { c[x] &= ~Sudoku.bit(d) } }
        for (x, ds) in cands { c[at(1, x)[0].cell] = ds.reduce(0) { $0 | Sudoku.bit($1) } }
        return CoachSolver(values: [UInt8](repeating: 0, count: 81), candidates: c, givens: nil)
    }

    @Test func xyzRingNeedsEachCondition() {
        // Pivot L1C1 {1,2,3}, ailes L1C5 {1,3} et L5C1 {2,3}. Appui : sur la ligne 9, le 3 n'est qu'en L9C1 et L9C5.
        let wing: [String: [UInt8]] = ["11": [1, 2, 3], "15": [1, 3], "51": [2, 3]]
        let good = Self.state(wing, only: [(3, 8, ["91", "95"])])
        let hit = Self.found(good, .xyzRing)
        #expect(hit != nil && hit!.isSuperset(of: Self.at(1, "12", "13", "14", "16", "19") + Self.at(2, "21", "41", "91")))
        #expect(Self.found(Self.state(wing), .xyzRing) == nil) // pas d'appui
        #expect(Self.found(Self.state(wing, only: [(3, 8, ["91", "95", "99"])]), .xyzRing) == nil) // une place de trop
        var more = wing; more["15"] = [1, 3, 4] // un chiffre de trop
        #expect(Self.found(Self.state(more, only: [(3, 8, ["91", "95"])]), .xyzRing) == nil)
        more = wing; more["15"] = nil; more["45"] = [1, 3] // l'aile ne voit plus le pivot
        #expect(Self.found(Self.state(more, only: [(3, 8, ["91", "95"])]), .xyzRing) == nil)
        // Un seul côté est vu : le 3 peut encore aller deux fois.
        #expect(Self.found(Self.state(wing, only: [(3, 8, ["91", "96"])]), .xyzRing) == nil)
    }

    @Test func disjointSubsetNeedsEachCondition() {
        // 1 et 2 sur la ligne 1, 3 et 4 dans la colonne 1, 5 et 6 dans le bloc 1 : six cases, six chiffres.
        let good: [String: [UInt8]] = ["11": [1, 3, 5], "12": [1, 2, 5, 6], "21": [3, 4, 5, 6], "15": [1, 2], "51": [3, 4], "22": [5, 6]]
        let row = ["13", "14", "16", "17", "18", "19"], column = ["31", "41", "61", "71", "81", "91"], box = ["13", "23", "31", "32", "33"]
        let want = row.flatMap { Self.at(1, $0) + Self.at(2, $0) } + column.flatMap { Self.at(3, $0) + Self.at(4, $0) } + box.flatMap { Self.at(5, $0) + Self.at(6, $0) }
        #expect(Self.found(Self.state(good), .disjointSubset) == Set(want))
        var more = good; more["51"] = [3, 4, 7] // sept chiffres pour six cases
        #expect(Self.found(Self.state(more), .disjointSubset) == nil)
        more = good; more["15"] = nil; more["45"] = [1, 2] // le 1 et le 2 ne tiennent plus dans une zone
        #expect(Self.found(Self.state(more), .disjointSubset) == nil)
        more = good; more["22"] = [1, 5, 6] // le 1 est vu par L1C1 et L1C2, pas par L1C5
        #expect(Self.found(Self.state(more), .disjointSubset) == nil)
        // Bloc et ligne seulement : c'est Sue de Coq, le groupe est juste mais garde son nom.
        let two = Self.state(["11": [1, 5], "12": [2, 6], "15": [1, 2], "23": [5, 6]])
        #expect(!Self.group(two, ["11", "12", "15", "23"]).isEmpty)
        #expect(Self.found(two, .disjointSubset) == nil)
    }

    @Test func subsetCountNeedsEachCondition() {
        // Quatre chiffres une fois au plus, le 9 en L1C5 et L5C1 : six fois pour cinq cases.
        let good: [String: [UInt8]] = ["11": [1, 2, 3, 4], "12": [1, 3, 4], "22": [3, 4], "15": [1, 9], "51": [2, 9]]
        #expect(Self.found(Self.state(good), .subsetCount) == Set(Self.at(9, "55")))
        var more = good; more["51"] = [2, 7, 9] // un chiffre de plus
        #expect(Self.found(Self.state(more), .subsetCount) == nil)
        more = good; more["22"] = [3, 4, 9] // le 9 peut servir trois fois
        #expect(Self.found(Self.state(more), .subsetCount) == nil)
        more = good; more["22"] = nil; more["25"] = [3, 4] // le 3 et le 4 peuvent servir deux fois
        #expect(Self.found(Self.state(more), .subsetCount) == nil)
        // Aile XYZ : trois cases, deux zones, elle garde son nom.
        #expect(Self.found(Self.state(["11": [1, 2, 3], "15": [1, 3], "22": [2, 3]]), .subsetCount) == nil)
        // Quatre cases sur une ligne et une colonne : ensembles presque verrouillés (`alsXZ`). Le compte est juste, le nom non.
        let two = Self.state(["11": [1, 2, 3], "15": [1, 9], "18": [1, 2], "51": [3, 9]])
        #expect(Self.group(two, ["11", "15", "18", "51"]) == Set(Self.at(9, "55")))
        #expect(Self.found(two, .subsetCount) == nil)
    }

    @Test func fatRingNeedsEachCondition() {
        // Ligne 1 et colonne 1 ; le 9 est en L1C5 et L5C1, et sur la ligne 9 seulement en L9C1 et L9C5.
        let good: [String: [UInt8]] = ["11": [1, 2, 4], "15": [1, 9], "18": [1, 4], "51": [2, 9]], last: [(UInt8, Int, [String])] = [(9, 8, ["91", "95"])]
        let hit = Self.found(Self.state(good, only: last), .fatRing)
        #expect(hit != nil && hit!.isSuperset(of: Self.at(1, "12", "19") + Self.at(4, "12", "19") + Self.at(2, "21", "91") + Self.at(9, "55")))
        #expect(Self.found(Self.state(good), .fatRing) == nil)
        #expect(Self.found(Self.state(good, only: [(9, 8, ["91", "95", "98"])]), .fatRing) == nil) // une place non vue
        var more = good; more["51"] = [2, 5, 9] // cinq chiffres
        #expect(Self.found(Self.state(more, only: last), .fatRing) == nil)
        more = good; more["18"] = nil; more["28"] = [1, 4] // hors de la ligne et de la colonne
        #expect(Self.found(Self.state(more, only: last), .fatRing) == nil)
        // Le même genre d'anneau avec une case du bloc : juste, mais ni sur la ligne ni sur la colonne.
        let boxed = Self.state(["11": [1, 2, 3, 4], "12": [1, 3, 4], "22": [3, 4], "15": [1, 9], "51": [2, 9]], only: last)
        #expect(CoachBoard(boxed).ring([0, 1, 10, 4, 36], [0, 1, 1, 1, 1, 0, 0, 0, 0, 2], 6) != nil)
        #expect(Self.found(boxed, .fatRing) == nil)
        // Trois cases et un seul appui : c'est l'anneau XYZ.
        #expect(Self.found(Self.state(["11": [1, 2, 3], "15": [1, 3], "51": [2, 3]], only: [(3, 8, ["91", "95"])]), .fatRing) == nil)
    }

    // MARK: - Sûreté

    /// Grilles depuis le début, puis parties en cours. Chaque retrait est juste, prouvé à part, et chaque image dit vrai.
    @Test func eliminationsAreTrueOnRealGrids() throws {
        var rng = SeededRandom(seed: 2027), states = 0, hits: [Tactic: Int] = [:], doubles = 0, inside = 0, cases = 0, twoSupports = 0
        func play(_ puzzle: Grid, _ solution: Grid, times: Int) throws {
            for turn in 0..<times {
                var order = (0..<81).filter { puzzle[$0] == 0 }
                rng.shuffle(&order)
                var v = puzzle.cells
                for c in order.prefix(turn == 0 ? 0 : Int(rng.next() % 25)) { v[c] = solution[c] }
                var s = CoachSolver(values: v, givens: puzzle)
                for _ in 0..<(turn == 0 ? 60 : 12) {
                    states += 1
                    for t in Self.tactics {
                        guard let step = s.step(using: t) else { continue }
                        hits[t, default: 0] += 1
                        #expect(step.tactic == t && step.placements.isEmpty)
                        try CoachTests.check(step, s, solution)
                        #expect(Self.proven(step, s.candidates), "\(t) \(puzzle.string) \(Grid(cells: s.values).string)")
                        #expect(Self.numbersAreRight(step, s.candidates), "\(t) \(puzzle.string) \(Grid(cells: s.values).string)")
                        let keys = step.beats.flatMap(\.lines).map(\.key)
                        if keys.contains(where: { $0.contains("doit servir deux fois") }) { doubles += 1 }
                        if keys.contains(where: { $0.contains("qui est dans le groupe") }) { inside += 1 }
                        if keys.contains(where: { $0.hasPrefix("Essaie") }) { cases += 1 }
                        if keys.filter({ $0.hasPrefix("Mais dans") }).count == 2 { twoSupports += 1 }
                    }
                    guard let next = s.nextStep(upTo: turn == 0 ? .xyChain : .extendedRectangle) else { break }
                    s.apply(next)
                }
            }
        }
        #if DEBUG
        let grids = (extreme: 1, random: 4)
        #else
        let grids = (extreme: 20, random: 150)
        #endif
        for g in RectanglesTests.extreme.prefix(grids.extreme) {
            let p = try #require(Grid(string: g))
            try play(p, try #require(Solver.solve(p)), times: 8)
        }
        let hard = states
        for _ in 0..<grids.random {
            let (p, solution) = Generator.minimalPuzzle(rng: &rng)
            try play(p, solution, times: 3)
        }
        #if !DEBUG
        #expect(hard >= 500 && states - hard >= 1500)
        #expect(Self.tactics.allSatisfy { hits[$0, default: 0] >= 50 } && [doubles, inside, cases, twoSupports].allSatisfy { $0 > 0 })
        #endif
        print("Comptage : \(states) états, dont \(hard) de grilles extrêmes,", Self.tactics.map { "\($0) \(hits[$0, default: 0])" }.joined(separator: ", "),
              ", z deux fois \(doubles), dans le groupe \(inside), par cas \(cases), deux appuis \(twoSupports)")
    }
}

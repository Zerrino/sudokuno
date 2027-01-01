import Testing
@testable import SudokuKit

/// Lot Gardiens : chaînes à partir des gardiens d'un motif, presque Exocet.
///
/// Chaque motif est relu avec des listes ordinaires (`reread`), sans l'aide du moteur : il faut que ses gardiens soient TOUS
/// ses candidats en plus, et qu'il ne puisse pas être complet. Les deux techniques qui ne supposent pas une solution unique
/// sont aussi essayées sur des grilles qui en ont plusieurs : aucun retrait ne doit y contredire une seule des solutions.
@Suite("Gardiens")
struct GardiensTests {
    typealias Kind = GuardedPattern.Kind
    static let tactics: [Tactic] = [.deadlyPatternChain, .impossiblePatternChain, .almostExocet]

    static func ref(_ cell: Int, _ digit: UInt8) -> CandidateRef { CandidateRef(cell: cell, digit: digit) }
    static func has(_ s: CoachSolver, _ r: CandidateRef) -> Bool { s.candidates[r.cell] >> UInt16(r.digit - 1) & 1 == 1 }
    static func zones(_ c: Int) -> [Int] { [c / 9, 9 + c % 9, 18 + c / 27 * 3 + c % 9 / 3] }
    static func bits(_ m: UInt16) -> [UInt8] { (1...9).filter { m >> UInt16($0 - 1) & 1 == 1 } }

    // MARK: - Grilles d'essai

    static let extreme = [
        "98.7..6..75..4......3..8.7.5....7.3...94.........2.1..3.......1.9...5.8...52....6",
        "98.7.....6...9.7....7..5...4....3.2..1......4..68..5....95..8.......2.3.........1",
    ]

    /// Les graines du lot : 3 premières de chaque technique.
    static let seeds: [(Tactic, String)] = [
        (.deadlyPatternChain, "000000001000012034001300500003400010060020000700080900005000009080060000200007050"),
        (.deadlyPatternChain, "000065007000000050510030000080000700006010200700000045000000003060800410490100000"),
        (.deadlyPatternChain, "980700600750000080006000000400030002005900060000004001030001008007800050000020000"),
        (.impossiblePatternChain, "980700600500080000007006000400000030008050900000200004010800000005060700000003021"),
        (.impossiblePatternChain, "000065007000000050510030000080000700006010200700000045000000003060800410490100000"),
        (.impossiblePatternChain, "980700600750000080006000000400030002005900060000004001030001008007800050000020000"),
        (.almostExocet, "000000001000012034001300500003400010060020000700080900005000009080060000200007050"),
        (.almostExocet, "980700600705040300004008000300900700000005060000000023100000036097000100000100000"),
        (.almostExocet, "980700000600090700007005000400003020010000004006800500009500800000002030000000001"),
    ]

    /// Sudoku Studio, Test-Examples.txt : nom | grille du moment | candidats déjà retirés (« 212 » : le 2 en ligne 1, colonne 2).
    static let published = [
        "Unique Rectangle XY-Wing|006050740503400006074009053741905002952040070638721594187004005305108400409530010:212 819 222 357 685",
        "Unique Rectangle XY-Wing|103004580040100300009320014704013800001402930035006001006201053310009008450037100:712 719 821 223 525 725 825 831 632 642 855 659 861 767 268 787",
        "Unique Rectangle XY-Wing|186009200230600010470021006048167025057200641612000870501000700704030102803710060:927 537 538 364 972 874 476 876 479 979 496 997",
        "Unique Rectangle XY-Wing|040700890739008026002009500403280009908060200250913080321090740090000310004301962:515 516 132 742 459 559 574 881 684 686 786",
        "Unique Rectangle XY-Wing|413508900007034001080001030851726349300159006906483100260317008105802700708045010:624 227 228 628 934 635 237 537 239 982",
        "Unique Rectangle XY-Wing|100506090070913002003400015201304009040109200009260040002641857010035926600092030:835 747 767 883 493",
        "Unique Rectangle XYZ-Wing|700050089600079003090480700275964831006510000009320050007690328020730004963842000:412 116 422 136 171 187 587 188",
        "Unique Rectangle XYZ-Wing|000925680000714029290683071002379040900862700070451902109230050020500000003108200:311 413 841 842 547 487",
        "Unique Rectangle WXYZ-Wing|406570293003400006009036840192643578068700400047820609021960300905300060634007900:521 721 122 825 531 732 156 876 186 886 189 789",
        "Unique Rectangle WXYZ-Wing|100460700708003006360057002016075300000310600573649218001704060600001900030086001:518 441 941 458 958 459 959 588 293",
        "Unique Rectangle WXYZ-Wing|008459600006301000400607001004768200729135846863942100601503002000806010007214960:521 228 529 729 538 548 549 789",
        "Unique Rectangle + 3x/1SL|380750964000000238049038715000007306803060009006503000527306801934000600168070003:142 244 548 552 156 268 288",
        "Unique Rectangle + 3x/1SL|046020130000140000020386070002093815030050090005010643050861020200030001014070350:821 829 641 751 851 753 254 754 256 756 861 977 984 986 487 991 999",
        "Unique Rectangle + 3x/1SL|600100209090600050000089613900036105006504900005290067809360000070900006263007091:512 812 713 223 723 425 731 433 443 843 351 152 867 488",
        "Unique Rectangle + 3x/1SL|516280903790600005480095060200009500950020106108500029605900000809000657301056090:442 742 343 744 345 353 754 462 762 365 766 175 375 176 376",
        "Unique Rectangle + 3x/1SL|286397514974156238153002976540600029620000080390020060762000853415738692839265147:156 456",
        "Unique Rectangle + 3x/1SL|607981340004700009039420701060057094700049800495000073000674930370592410940000007:521 522 227 528 628 144 844 253 258 259 667 579 193 893 394 297 898",
        "Unique Rectangle + 3X/1SL|007348265632000748458672319280036070076814023043207006320760000800423607764080032:543 147 967 173 177 578",
        "Unique Rectangle + 4x/1SL|700000400002000000095080002000040027006100845000005910128659734000072501007410200:351 355 382",
        "Unique Rectangle + 4x/1SL|692874531174305089835910004018209045009051308000008910001097803080500100007180406:637 238 652 664 665 572 281 385 685 291 591",
        "Unique Rectangle + 4x/1SL|692874531174305089835910004018209045009051308000008912001097803080500107007180406:637 238 652 461 664 665 572 281 385 685 291 591",
        "Unique Rectangle + 4x/1SL|080492060003716800009358401837265914004937286926184537000040000002070600090623040:521 731 171 571 771 172 572 777 579 181 581",
        "Unique Rectangle + 4X/1SL|008053000070620803900487510752318469369274185184596327090030004007065030000740600:217 918 289 591 196 299",
        "Unique Rectangle + 4X/1SL|208070593705932801930500007057260010000709005690051470500607030376095080109000756:412 435 436 638 452 852 453 257 277 279 494",
        "Unique Rectangle + 4x/2SL|023050167500200000008070295000684002080500600000000000001025479204060510050040026:422 325 326 826 347 151 356 161 162 364 366 367 867",
        "Unique Rectangle + 4x/2SL|093050218042000750510200460026503107139647582050002306975000824284005631361020975:924 925 835 935 175",
        "Unique Rectangle + 4x/2SL|705000036003000890009003075837459621294316587156782943548030060362000010971264358:814 124 134 984 786",
        "Unique Rectangle + 4x/2SL|040306028020048306863001900004802065618579030052604800006005071001067503475103600:711 911 721 921 961 972",
        "Unique Rectangle + 4x/2SL|607981340004700009039420701060057094700049800495000073000674930370592410940000007:521 522 227 528 628 243 144 844 253 258 259 667 271 272 579 193 893 394 297 898",
        "Unique Rectangle + 4X/2SL|859260003640093052002500069208430590500709200090052000980020005003905028425300910:153 458 663 167 467 867 468 669",
        "Unique Rectangle + 4X/2SL|560000700040705906073600050026357000750860002380002675615278000802040567407506218:457 458",
        "Unique Rectangle + 4X/2SL|085714002004639518910080740030040800000308004548007300850400060490000280061890400:233 641 144 246 546 149 649 251 751 653 655 957 969 373 276 779 586 396 399",
        "Unique Rectangle + 4X/2SL|095460020004000056016005490041586900508000604609740085162378549457009863983654000:116 717 719 326 127 367",
        "Unique Rectangle Burred Subset|000006009036940050050270060048003000005007000000894506500002047067409825204705600:112 812 114 115 815 217 317 318 131 252 155 359 162",
        "Unique Loop + n / m SL|013802407240173608007940123100427005372508904400009702721000049506794201004201576:632 842 862 665 368 668 675",
        "Unique Loop + n / m SL|060007541040050700070340900104605079006090104030400265007062050000000692602500017:321 323 826 836 251 851 852 854 865 371 971 872 874 881 183 883 184 385 885 386 397",
        "Bi-value Universal Grave XZ Rule|013802407240173608007940123100427005372508904400009702721000049506794201004201576:632 842 862 665 368 668 675 892",
        "Bi-value Universal Grave XZ Rule|003276005280513470705489230372891654001734928894625713027308500030907042000102307:111 971 679 998",
        "Bi-value Universal Grave XZ Rule|062037598530080016089650403315768000006214385248395167051800602823006050600520800:771 484 989 798 499",
        "Bi-value Universal Grave XZ Rule|003005008800130500050082030512873496300241857478659213000308005085010340937524681:211 611 612 912 914 717 422 622 623 228 929 131 433 933 734 937 272 673",
        "Bi-value Universal Grave XZ Rule|213475689790060005500109000307806490109724008840903070600091004930047800401600950:227 228 337 338 239 563 267 169 272 572 273 274 377 288 289 892 299",
        "Bi-value Universal Grave XZ Rule|105000097020509108869371254276134589591786400008295716010050970053900841980410005:421 276 296",
    ]

    /// Une grille à plusieurs solutions : une grille minimale moins `k` indices.
    static func loose(_ rng: inout SeededRandom, _ k: Int) -> Grid {
        var g = Generator.minimalPuzzle(rng: &rng).puzzle
        var on = (0..<81).filter { g[$0] != 0 }
        rng.shuffle(&on)
        for c in on.prefix(k) { g[c] = 0 }
        return g
    }

    /// Aucune solution de la grille ne contient ce candidat.
    static func isImpossible(_ r: CandidateRef, _ values: [UInt8]) -> Bool {
        var g = Grid(cells: values)
        for c in 0..<81 where g[c] == r.digit && !Set(zones(c)).isDisjoint(with: zones(r.cell)) { return true }
        g[r.cell] = r.digit
        return Solver.solutions(g, limit: 1)?.isEmpty ?? true
    }

    // MARK: - Relecture d'un motif

    /// Le motif ne peut pas être complet, et rien ne manque dans la liste des gardiens.
    static func reread(_ p: GuardedPattern, _ s: CoachSolver) {
        let keep = Dictionary(uniqueKeysWithValues: zip(p.cells, p.keep)), n = p.cells.count
        #expect(Set(p.cells).count == n && p.cells.allSatisfy { s.values[$0] == 0 }, "\(p.kind) : cases vides et différentes")
        #expect((2...p.kind.limit).contains(p.guards.count) && Set(p.guards).count == p.guards.count)
        if p.kind == .brokenWing {
            let d = bits(p.keep[0])[0]
            #expect(n % 2 == 1 && p.units.count == n && p.keep.allSatisfy { bits($0) == [d] })
            var extra = Set<CandidateRef>()
            for i in 0..<n {
                let a = p.cells[i], b = p.cells[(i + 1) % n], u = p.units[i]
                #expect(zones(a).contains(u) && zones(b).contains(u), "le pas suit sa zone")
                #expect(!(0..<81).contains { zones($0).contains(u) && s.values[$0] == d }, "le chiffre n'est pas déjà dans la zone")
                extra.formUnion((0..<81).filter { $0 != a && $0 != b && zones($0).contains(u) }.map { ref($0, d) }.filter { has(s, $0) })
            }
            #expect(extra == Set(p.guards), "toutes les places en plus, et elles seules")
            // Sans gardien, chaque pas a exactement un vrai : aucune des 2^n répartitions ne convient.
            #expect(!(0..<(1 << n)).contains { m in (0..<n).allSatisfy { (m >> $0 & 1) + (m >> (($0 + 1) % n) & 1) == 1 } })
            return
        }
        let extra = p.cells.flatMap { c in bits(s.candidates[c] & ~keep[c]!).map { ref(c, $0) } }
        #expect(Set(extra) == Set(p.guards), "\(p.kind) : tous les candidats en plus, et eux seuls")
        // Tous les remplissages avec les seuls chiffres du motif (au plus 2 000 pour un motif de toute la grille).
        var fills: [[UInt8]] = [], now = [UInt8](repeating: 0, count: n)
        func fill(_ i: Int) {
            if fills.count >= 2000 { return }
            if i == n { fills.append(now); return }
            for d in bits(s.candidates[p.cells[i]] & p.keep[i]) where !(0..<i).contains(where: { now[$0] == d && !Set(zones(p.cells[$0])).isDisjoint(with: zones(p.cells[i])) }) {
                now[i] = d
                fill(i + 1)
            }
        }
        fill(0)
        if p.kind == .oddagon {
            #expect(n % 2 == 1 && fills.isEmpty && (0..<n).allSatisfy { !Set(zones(p.cells[$0])).isDisjoint(with: zones(p.cells[($0 + 1) % n])) }, "une boucle impaire ne se remplit pas")
            return
        }
        #expect(!fills.isEmpty || p.kind == .bugPlusN, "\(p.kind) : un motif qui ne se remplit pas ne menace rien")
        func print(_ f: [UInt8]) -> [Set<UInt8>] {
            var z = [Set<UInt8>](repeating: [], count: 27)
            for (c, d) in zip(p.cells, f) { for u in zones(c) { z[u].insert(d) } }
            return z
        }
        // Une seule vérification pour tous les remplissages : `#expect` coûte cher dans une boucle.
        let sizes = (0..<27).map { u in p.cells.filter { zones($0).contains(u) }.count }
        let wrong = fills.first { f in
            // L'échange annoncé par l'explication : autre remplissage, mêmes chiffres dans chaque zone, un par case.
            let g: [UInt8] = switch p.kind {
            case .extendedRectangle: Array(f[(n / 2)...]) + Array(f[..<(n / 2)])
            default: zip(f, p.keep).map { d, m in bits(m).first { $0 != d }! }
            }
            let after = print(g)
            return g == f || after != print(f) || after.map(\.count) != sizes
        }
        #expect(wrong == nil, "\(p.kind) \(p.cells) : l'échange ne garde pas les chiffres de chaque zone")
    }

    /// Une chaîne par gardien, chacune part de lui et arrive au but ; l'image et le nombre de temps suivent.
    static func reread(_ step: CoachStep, _ guards: [CandidateRef], beats: Int) {
        #expect(step.eliminations.count + step.placements.count == 1 && step.beats.count == beats, "\(step.tactic) : \(step.beats.count) temps au lieu de \(beats)")
        let goal = step.eliminations.first ?? ref(step.placements[0].cell, step.placements[0].digit)
        #expect(step.branches.count == guards.count, "une chaîne pour chaque gardien")
        for (g, b) in zip(guards, step.branches) {
            if b.isEmpty { #expect(g == goal && !step.placements.isEmpty, "sans chaîne, le gardien est la conclusion"); continue }
            #expect(b[0].from.candidates == [g] && !b[0].isStrong, "la chaîne part du gardien vrai")
            #expect(b[b.count - 1].to.candidates == [goal] && b[b.count - 1].isStrong == step.eliminations.isEmpty, "elle arrive au but")
        }
        let keys = step.beats.flatMap(\.lines).map(\.key)
        #expect(!keys.contains { $0.contains("exactement un ") || $0.contains("de le ") || $0.contains("de les ") })
    }

    /// Chaque motif, puis chaque technique, dans un état. `solution` : `nil` si la grille en a plusieurs.
    static func examine(_ s: CoachSolver, _ solution: Grid?, _ seen: inout [String: Int], patterns: Bool = true) throws {
        let b = CoachBoard(s), t = ForcingTrees(b)
        func verify(_ step: CoachStep, _ name: String) throws {
            seen[name, default: 0] += 1
            if let solution { try CoachTests.check(step, s, solution); return }
            #expect(!step.tactic.needsUniqueness)
            for e in step.eliminations { #expect(isImpossible(e, s.values), "\(name) \(s.values)") }
            for p in step.placements { for d in bits(s.candidates[p.cell]) where d != p.digit { #expect(isImpossible(ref(p.cell, d), s.values), "\(name) \(s.values)") } }
        }
        for k in Kind.allCases where patterns {
            let list = b.guardedPatterns([k])
            if !s.uniqueness, k.needsUniqueness { #expect(list.isEmpty); continue }
            for p in list.prefix(3) { reread(p, s) }
            guard let f = b.bestGuardian(list, t) else { continue }
            reread(f.pattern, s)
            let step = b.guardianStep(f, t)
            // Aucun candidat n'est exclu directement par tous les gardiens : la chaîne sert vraiment.
            let places = Set(f.pattern.guards.map(\.cell))
            let direct = (0..<81).flatMap { c in bits(s.candidates[c]).map { ref(c, $0) } }.first { x in
                f.pattern.guards.allSatisfy { g in g.cell == x.cell ? g.digit != x.digit : g.digit == x.digit && !Set(zones(g.cell)).isDisjoint(with: zones(x.cell)) }
            }
            #expect(places.count > 1 && direct == nil, "\(k) : conclusion directe")
            #expect(step.tactic == (k.needsUniqueness ? .deadlyPatternChain : .impossiblePatternChain))
            reread(step, f.pattern.guards, beats: f.beats)
            try verify(step, k.rawValue)
            // Un gardien de plus, qui ne mène pas au but : la conclusion ne tient plus.
            if let stray = t.trees.keys.sorted().first(where: { !f.options.contains($0) && t.trees[$0]!.dist[f.target] == 0 }) {
                var wider = f.pattern
                wider = GuardedPattern(kind: k, cells: wider.cells, keep: wider.keep, guards: wider.guards + t.g.nodes[stray].candidates, units: wider.units, look: wider.look)
                #expect(b.bestGuardian([wider], t)?.target != f.target, "un gardien oublié")
                seen["gardien oublié", default: 0] += 1
            }
        }
        if let n = b.nearExocet(t, below: 99) {
            let step = b.almostExocetStep(n, t)
            reread(step, [n.blocker], beats: n.beats)
            #expect(has(s, n.blocker) && n.board.cand[n.blocker.cell] == s.candidates[n.blocker.cell] & ~(1 << UInt16(n.blocker.digit - 1)))
            #expect((0..<81).allSatisfy { $0 == n.blocker.cell || n.board.cand[$0] == s.candidates[$0] }, "un seul candidat de côté")
            // Présent : le même Exocet existe avec ce candidat. Dans aucun cas il ne donne déjà ce retrait.
            let whole = b.exocetReadings([.diagonal, .aligned, .stacked, .single])
            #expect(n.present == whole.contains { $0.base == n.reading.base && $0.targets == n.reading.targets && $0.parts[0].columnUnits == n.reading.parts[0].columnUnits })
            #expect(!whole.contains { b.exocetHits($0).contains { $0.refs.contains(n.target) } }, "un Exocet suffirait")
            // Le candidat mis de côté est montré à chaque temps du premier cas, et jamais dit faux.
            for beat in step.beats.prefix(while: { !$0.lines[0].key.hasPrefix("Second cas") }) { #expect(beat.paint.faded.contains(n.blocker)) }
            #expect(step.beats.contains { beat in beat.paint.excluded.contains(n.target) && beat.paint.faded.contains(n.blocker) && beat.role == .why }, "le premier cas montre ce retrait")
            try verify(step, "\(n.reading.form)" + (n.present ? "" : " à naître"))
            if let solution { seen[solution[n.blocker.cell] == n.blocker.digit ? "place vraie" : "place fausse", default: 0] += 1 }
        }
    }

    // MARK: - Tests

    /// Le contrôle massif : grilles extrêmes, grilles au hasard, états sans singleton.
    @Test func trueOnRealGrids() throws {
        var rng = SeededRandom(seed: 1412), seen: [String: Int] = [:], states = 0, hard = 0
        #if DEBUG
        let (extreme, random) = (1, 4)
        #else
        let (extreme, random) = (Self.extreme.count + Self.seeds.count, 620)
        #endif
        let grids = (Self.extreme + Self.seeds.map(\.1)).prefix(extreme).map { Grid(string: $0)! } + (0..<random).map { _ in Generator.minimalPuzzle(rng: &rng).puzzle }
        for (i, g) in grids.enumerated() {
            let solution = try #require(Solver.solve(g))
            for turn in 0..<(i < extreme ? 6 : 2) {
                var v = g.cells, order = (0..<81).filter { g[$0] == 0 }
                rng.shuffle(&order)
                for c in order.prefix(turn == 0 ? 0 : i < extreme ? Int(rng.next() % 4) : 6 + Int(rng.next() % 12)) { v[c] = solution[c] }
                var s = CoachSolver(values: v, givens: g)
                while !s.isSolved {
                    guard let next = s.nextStep(upTo: .bivalueOddagon) else {
                        // À court, grille extrême : on ôte un candidat faux au hasard, ce qui garde des états difficiles.
                        let open = (0..<81).flatMap { c in Self.bits(s.candidates[c]).filter { $0 != solution[c] }.map { Self.ref(c, $0) } }
                        if i < extreme, !open.isEmpty {
                            states += 1; hard += 1
                            try Self.examine(s, solution, &seen)
                            var left = s.candidates
                            for _ in 0..<2 { let r = open[Int(rng.next() % UInt64(open.count))]; left[r.cell] &= ~(1 << UInt16(r.digit - 1)) }
                            s = CoachSolver(values: s.values, candidates: left, givens: g)
                            continue
                        }
                        // À court : on révèle une case, comme `Coach.explain`.
                        let c = s.mostConstrainedCell()
                        s.place(c, solution[c])
                        continue
                    }
                    if !next.tactic.isPlacement { states += 1; if i < extreme { hard += 1 }; try Self.examine(s, solution, &seen) }
                    s.apply(next)
                }
            }
        }
        print("Gardiens :", states, "états, dont", hard, "de grilles extrêmes ;", seen.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", "))
        #if !DEBUG
        #expect(states >= 2000 && hard >= 500, "\(states) \(hard)")
        #expect(Kind.allCases.allSatisfy { seen[$0.rawValue, default: 0] >= 10 }, "\(seen)")
        #expect(["diagonal", "aligned à naître", "stacked à naître", "single", "single à naître", "place vraie", "place fausse"].allSatisfy { seen[$0, default: 0] >= 3 }, "\(seen)")
        #endif
    }

    /// Sans solution unique : les motifs d'unicité ne sortent plus, les autres restent justes pour TOUTES les solutions.
    @Test func trueForEverySolution() throws {
        var rng = SeededRandom(seed: 88), seen: [String: Int] = [:], states = 0
        for i in 0..<60 {
            let g = Self.loose(&rng, 1 + i % 3)
            guard Solver.solutions(g, limit: 2)?.count == 2 else { continue }
            var s = CoachSolver(g, uniqueness: false)
            while !s.isSolved, let next = s.nextStep(upTo: .bivalueOddagon) {
                if !next.tactic.isPlacement {
                    states += 1
                    try Self.examine(s, nil, &seen)
                    #expect(s.step(using: .deadlyPatternChain) == nil)
                }
                s.apply(next)
            }
        }
        print("Gardiens, plusieurs solutions :", states, "états ;", seen.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", "))
        #expect(seen["brokenWing", default: 0] >= 10 && seen["oddagon", default: 0] >= 10 && seen["single à naître", default: 0] >= 3, "\(seen)")
    }

    /// L'interrupteur : un état où la chaîne d'unicité sort, puis le même sans l'hypothèse. Les deux autres ne changent pas.
    @Test func switchIsRespected() throws {
        #expect(Tactic.deadlyPatternChain.needsUniqueness && !Tactic.impossiblePatternChain.needsUniqueness && !Tactic.almostExocet.needsUniqueness)
        var stopped = 0, kept = 0
        for (t, grid) in Self.seeds {
            let (s, step) = try #require(Self.first(t, grid))
            let off = CoachSolver(values: s.values, candidates: s.candidates, givens: s.givens, uniqueness: false)
            if t == .deadlyPatternChain {
                #expect(off.step(using: t) == nil && CoachBoard(off).guardedPatterns(Kind.allCases).allSatisfy { !$0.kind.needsUniqueness })
                #expect(CoachBoard(off).forcing(nil)?.tactic.needsUniqueness != true)
                stopped += 1
            } else {
                #expect(CoachTests.text(try #require(off.step(using: t))) == CoachTests.text(step))
                kept += 1
            }
        }
        #expect(stopped >= 3 && kept >= 6)
    }

    /// Le premier état sans singleton où la technique sort.
    static func first(_ t: Tactic, _ grid: String) -> (CoachSolver, CoachStep)? {
        guard let g = Grid(string: grid), let solution = Solver.solve(g) else { return nil }
        var s = CoachSolver(g)
        while !s.isSolved, let next = s.nextStep(solution: solution) {
            if !next.tactic.isPlacement, let x = s.step(using: t) { return (s, x) }
            s.apply(next)
        }
        return nil
    }

    /// Dans une résolution, le coup ne passe que si son explication est plus courte que celle qu'il remplace.
    @Test func onlyWhenShorter() throws {
        var won = 0, kept = 0, alone = 0
        for grid in Self.seeds.map(\.1) {
            let g = try #require(Grid(string: grid)), solution = try #require(Solver.solve(g))
            var s = CoachSolver(g)
            while !s.isSolved {
                if let next = s.nextStep(upTo: .fourDigitPattern) { s.apply(next); continue }
                let b = CoachBoard(s), t = ForcingTrees(b), usual = b.forcing(nil, t), got = b.forcing(nil)
                let mine = got.map { Self.tactics.contains($0.tactic) } ?? false
                let shortest = Self.tactics.compactMap { b.guardianChain($0, t)?.beats.count }.min()
                if mine {
                    #expect(got!.beats.count < usual?.beats.count ?? CoachBoard.longestGuardian && got!.beats.count == shortest)
                    if usual == nil { alone += 1 } else { won += 1 }
                } else {
                    #expect(got.map(CoachTests.text) == usual.map(CoachTests.text), "les autres coups ne changent pas")
                    #expect(shortest ?? .max >= usual?.beats.count ?? CoachBoard.longestGuardian)
                    kept += 1
                }
                if let got { s.apply(got) } else { let c = s.mostConstrainedCell(); s.place(c, solution[c]) }
            }
        }
        #expect(won > 0 && kept > 0 && alone > 0, "\(won) \(kept) \(alone)")
    }

    /// États publiés d'un motif d'unicité suivi d'une chaîne. La source ne donne pas les retraits : on vérifie que la technique
    /// sort dans la plupart, par le motif annoncé ou un autre, et que son retrait est juste.
    @Test func publishedStates() throws {
        var found = 0, named = 0
        for line in Self.published {
            let (s, solution) = try Self.state(line)
            guard let step = s.step(using: .deadlyPatternChain) else { continue }
            try CoachTests.check(step, s, solution)
            let word = line.hasPrefix("Unique Rectangle") ? "rectangle unique" : line.hasPrefix("Unique Loop") ? "boucle unique" : "un BUG"
            found += 1
            if step.beats[0].lines[0].key.contains(word) { named += 1 }
        }
        print("Gardiens, états publiés :", Self.published.count, "essayés,", found, "avec un retrait,", named, "par le motif annoncé")
        #expect(found >= Self.published.count * 2 / 3 && named >= Self.published.count / 3, "\(found) \(named)")
    }

    static func state(_ line: String) throws -> (CoachSolver, Grid) {
        let f = line.split(separator: "|")[1].split(separator: ":"), g = try #require(Grid(string: String(f[0]))), solution = try #require(Solver.solutions(g, limit: 2))
        #expect(solution.count == 1)
        var c = CoachSolver(g).candidates
        for r in f[1].split(separator: " ").map({ Int($0)! }) { c[(r / 10 % 10 - 1) * 9 + r % 10 - 1] &= ~(1 << UInt16(r / 100 - 1)) }
        return (CoachSolver(values: g.cells, candidates: c, givens: nil), solution[0])
    }

    /// La « chaîne à nageoire » (une chaîne dont un lien fort est gâché par une seule place f) n'est pas codée : la case ou la
    /// zone de ce lien, prise comme départ, donne déjà le même retrait par une chaîne forcée. Vérifié sur l'état publié, puis
    /// sur les chaînes trouvées en ôtant chaque candidat à son tour.
    @Test func finnedChainIsAlreadyAForcingChain() throws {
        let (published, _) = try Self.state("Finned Chain|000080000006502100080106030062000890900000007057000420030904050004801900000060000:311 412 217 721 428 345 546 153 354 355 455 356 365 171 271 871 279 679 281 285 785 191 591 292 792 798 299 399")
        #expect(published.step(using: .unitForcingChain) != nil || published.step(using: .cellForcingChain) != nil)
        var found = 0
        let stuck = try Self.seeds.flatMap { seed in
            try [Tactic.hiddenTriple, .remotePair, .bivalueOddagon].map { limit in
                var s = CoachSolver(try #require(Grid(string: seed.1)))
                while let next = s.nextStep(upTo: limit) { s.apply(next) }
                return s
            }
        }
        for s in [published] + stuck {
            let b = CoachBoard(s), t = ForcingTrees(b)
            for c in 0..<81 { for d in Self.bits(s.candidates[c]) {
                var left = s.candidates
                left[c] &= ~(1 << UInt16(d - 1))
                guard left[c] != 0, let chain = CoachBoard(CoachSolver(values: s.values, candidates: left, givens: nil)).chain(.grouped, maxNodes: 12, among: [.xChain, .groupedXChain, .xyChain, .mWing, .sWing, .hWing, .lWing, .aic, .groupedAIC]) else { continue }
                // Les départs : la case ou la zone de chaque lien fort que f gâche. On veut un seul lien gâché.
                let spoiled = chain.links.filter(\.isStrong).compactMap { l -> [CandidateRef]? in
                    switch l.reason {
                    case .cell(c): Self.bits(s.candidates[c]).map { Self.ref(c, $0) }
                    case .unit(let u) where l.from.digit == d && Self.zones(c).contains(u): (0..<81).filter { Self.zones($0).contains(u) }.map { Self.ref($0, d) }.filter { Self.has(s, $0) }
                    default: nil
                    }
                }
                guard spoiled.count == 1 else { continue }
                for e in chain.eliminations {
                    let goal = t.g.find(e.digit, cell: e.cell)! * 2
                    guard t.trees[t.g.find(d, cell: c)!]!.dist[goal] > 0 else { continue }
                    found += 1
                    #expect(spoiled[0].allSatisfy { t.trees[t.g.find($0.digit, cell: $0.cell)!]!.dist[goal] > 0 }, "\(e)")
                }
            } }
        }
        print("Gardiens, chaîne à nageoire :", found, "retraits, tous donnés par une chaîne forcée")
        #expect(found >= 20, "\(found)")
    }
}

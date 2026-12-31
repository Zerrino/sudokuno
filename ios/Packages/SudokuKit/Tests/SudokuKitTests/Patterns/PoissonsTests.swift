import Testing
@testable import SudokuKit

/// Lot Poissons : Jellyfish Franken, mutant et Kraken. Le témoin d'un seul chiffre est dans `DigitWitness.swift`.
@Suite("Coach : grands poissons")
struct PoissonsTests {
    typealias U = UnChiffreTests

    /// Combien de ces zones contiennent la case.
    static func times(_ units: [Int], _ c: Int) -> Int { units.filter { U.zone($0).contains(c) }.count }

    /// HoDoKu, reglib-1.3.txt : `code:chiffre:grille:candidats déjà retirés:retraits`. Toutes les tailles 4, et un choix des plus petites.
    static let hodoku = """
    0332:8:..67..+391..9+3...623......+4.....3...4..72...1+34.+3..1....31..8.75..+49+5+3+1.+6.65....3.:941 547 847 951 557 665 567 475 791 495 496 897:832 835 837 841 842 862 865 867
    0332:8:+34..+6.27.+286......1.+7......+6...5....5+7.21+693..+21.9..567+6..3549.9...........6.+9..3:114 124 127 429 834 443 843 344 346 148 283 883 186 288 889 895:836 839 849 884 886 893
    0332:2:...+4.29+3+6.3..+9...49.+413.+8.7..+3.84..5..83..+46.+4..71.38.5...+6+3.+4.....41+5.+33495..6..:512 121 721 821 123 526 626 741 242 642 742 944 148 248 251 952 259 872 773 274 177 179 279 281 282 884 288 798:223 228
    0332:5:+8+19.+264...638+1....+2....981+612.+9...4+8....+8..513.8+1..7...8+12..9.77...9+8+1....2..1.+8.:314 228 734 535 735 451 756 962 592 594 495 695 397:529 599
    0342:9:.+1.+67+8....68.+1.4..+7....26815+8..37+1+699.+7+5+6+13.+8+6+318.....1.+6.+8..5.+8....6.+1..7.1..8.6:432 433:935
    0342:7:+1.7...8+3.+62..+83+1..+3.81+9.+2+6...64.....5.....6.1....76+4.34.+3.52.1.9.+2+34...6......3+42:514 142 974 582:779
    0342:1:..5.4..32.6...94+5.+4....+5..+6.1..2.+5+48..4.5.6.+9+5......733+5.1.7..+4.49+5.2.6..2......5:714 724 734:198
    0342:3:..+5+648+1..+4...1.+6.86+1+8..75.+4+5+42..186.7+8+6...4.193+1...+7+521+6....34+5+85....+21+7..4+1..+9+86:218 918 222 923 924 344 955 386 986 295 296:319
    0342:7:.5...16..3.6..2.....93..2.4..453.182...8.4...8.512.4..6.1..53.....6..9.1..721..46:825 759 769:736
    0342:8:2..9..8613.126.75..6...132.542.1.69.63.4921.5.196..243...12..36.26..951.1.3..6..2:415 431 731 833 435 473 476 489 892:844
    0342:7:2..9..8613.126.75..6...132.542.1.69.63.4921.5.196..243...12..36.26..951.1.3..6..2:415 431 731 833 435 844 473 476 781 785 489 892 895:765
    0342:7:+5.3+9641+8..+1.+5...69.9+6...53+4..7...84515.4........3+5...+1..+5.+4..1...18.54.+66..21..+58::759
    0342:6:.5+7....8..+3....7+5.+84..57.314.3..2+5.89+8...+54....58+4....+32.+5.4+8+97+5.8739.+42+7+9+42..3.+5:619 123 924 625 655 658 161 267 667:687
    0342:1:4.392..5659...6...6..85..4.1.5.9846.9.426.5...6.5.4...25...9683849632715..6.85294:328 829 759 367 867 269 769:129
    03421:9:+7...52..496+514.+72.3........+6.34.58.......1..68...6.........753.1+3.+5.+4..7+59+7...4..:814 117 118 818 132 832 133 833 139 939 252 452 957 364 273 275:958 967 968
    03421:3:.6....+728...+2671..+2+178.....1.65.+2.4.+98.+7+145...4.3.+6.......2.9..3...754....1......:413 513 915 335 935 349 868 269 573 283 895 995 897:328 329
    03421:4:..6+3..21..+1.2+6.+3.5.3.+184+97+67........1....6.3...98..5.....7......2.+6.3.....152.6..:511 512 916 243 543 445 945 146 946 448 249 455 955 461 465 269 471 571 871 971 472 478 878 978 179 479 879 979 583 891 899:449 459 489
    0362:4:.7+6+1.95..1..+6.5...+98+5+72.16.+7...1+6.......97.3.6+9.2+5.+7188.7.6..5...9+5..3.....+9...4.:211 319 425 227 228 229 443 449 172 272 376 476 885 286 486 289 895 396:419
    0362:4:....27.3+9+3.164+9+2...9+2..+5..+6+13.9...28+9.8..+26+1..+25..13+9...+9+2.8.5+3.....39622.+3.+9...1:447 772 781 782 792 892:417
    0362:5:...+1..24....+9..1....+1327.8.7.68...+9...34.96...1........97+2.1.3512.73..6.....98+7..:512 812 813 615 421 422 423 625 546 349 259 561 563 566 666 369 471 483 499:592
    03621:5:3.+784+62.9+6...1.+7.......7.6....+7.+1..+6+7.642.1....8+6.5.7+22+6.1.3..7.7..6.9.3....7462.:428 531 532 533 335 437 542 943 548 573 191 192 592:539 578
    03621:5:6.+197..+4..+9...4.1+6...+1.+6...+1+82763+95+49.5+4+1.6........1..+8136.+74..2.9+34+1..8.4.82...+1:317 219 238 838 239 758 369 797:527 537
    03621:5:....8.+41+2+94516+2+8372+1+8..45+9+63..+2+4..+81.84..12.+3.2.8.....8..4....9.72...3...+96......:314 714 316 716 946 555 661 965 966 767 375 376 584:586 596
    03621:9:..23.+96.593+6......4...76.+3.1..8...+62+6............671.3..47.138+6+3..+62+4..1.6+1.+384+2.:718 125 525 827 534 452 852 553 753 853 455 957 582 583:952 962
    0310:3:1.........5.....61..8+1..2...7...9.......1.3..4...5...6.+6.+398+14+2+9+42+5+71+6..+8+136+4279+5:962:315 335
    0310:6:2...8.+4+19......+865..+8...7+2+3+17..2.35+8...+8.1+6+728.+2...+1+9+4.8....+9+315+41.7.2869+236+1+8+5+4+7::631
    0310:2:...18.9..3....975..2.+7+5..+1.7........+45832716+9+2......+74+1...+3..8..326+7...1..4.15...:613 944 964 673 973:279
    0311:7:+2.3.+186+5.41+6+75+39+8+2.+5+8.+26.1.84.3+6+2.9+5+62.+8.543.5+3.1+4.+8+2+6.+6+52...+4+83.+4+58.26..+8+2+6.45+7.::737
    0311:2:+1+234.7.+5.+75+4..6..+3698..+5+724+53+7.....8.+8.753...9....+8+53+781....975+3.+58...4...+95.13+8.:124 125 647 948 657 659 495 695:285 295
    0311:7:3+5+84..+6...17.6..+8.....+58.1773+6.24.5+8+5+81..+62...9.58..6384.6.........4.83....+8.5..6:915 216 916 927 229 929 937 467 176 776 177 281 186 786 197:797
    0312:8:+64+12+5.7.3+3826+7..+1+5....+31+6...9+3+1.+6..+74+1+6.27+3.......3.61.+2.+7+65+13.+765+31....+13...+2+576:934 938 939 979 986 993:879
    0312:3:+4..+7.6+9.+1+71..9+4.6.+6..5.14+782+7+1965...+5...4.71+2+3+842+1+7.+9.+1..+6.....92.4..1..8..+1...5.:523 275 376 876 383 385 885 389 295 396:388
    0312:7:64....2+8+5.58..+6+93+1+9..8.547+6.6...8.+19+8.+91+63+5+4.1.+45..+86..926+84+1+5..8....69+4+4+16.+5..28:724 341 741 743 245 383 785:745
    03121:7:.52.+814.+9.8...+4....43.9+568...64.+89.3.......+6+88...6......+8142.....5+9+3782....+8+5+61.7:714 224 724 354 463 364 671 681:725 754 764
    0320:3:......3+8+99.4..2+561....9.72+4+4619+2+78+53+8+5+93+64+17+2..2...+4+9+6.97.1..4+85....8+9.+7.....+9..+5::371
    0320:4:93.4+1.7..+68.9..+13.1........+5.+976.+381+8+63+1+9.2+7.71..83....+9+1...+8.7.5+8.+79.1+3.+76+8.1+952:519 234 536 636 638 439 539 469 569 476:459
    0321:6:5+8.74...+39..+3.8....4319+5..+22.7..+9.3+64.8.3.5+79+39...+72.1+8+2.+97361....5....8+1...84..7:613 122 623 664 686 693:622
    0321:5:+6789+51+423.+1.7....69.....1+7.7.64...+1.13..+7..49..+9..23.7..7.....28....4+7.+129+16+8753+4:421 323 523 325 432 233 235 546 846 572 385:564
    03211:1:...1.7......9.5.....3.8.5...9.....7...52.64..1.......87.......9..6.4.3...2.....1.:431 432 632 438 239 439 639 841 843 345 355 365 375 395:146 175
    03211:2:2.7+89+5+6.+15..7.+4+9.8.9+8..6......+4.+9......6.+8.938.9.5+3764...+3+62......54+7...+7.3+9+814.6::234 245 255
    0322:6:.+489+127+3.2..6..14.....4....9.42..87....+49.+3...32..15+94....2.+4..+471..9..3.+251.49..:331 638 373 678 679 699:637
    0322:6:..+12.5....254+1....6.....1+5+2+2..1+5..7.5.....9.+1.+138...+25...+5..+21.15.+3..79..82.7+1+5.3:411 412 815 419 619 819 826 629 829 833 447 647 849 458 658 685 686:675 676
    03221:8:.+2+1..7+96+4.3..+1+9+7.+27.92+6+4..+1....+9124.+2+18+7+4+5+6+93...62.51...51.+24.+9+1479+5..2+6..24.61.+5:521 821 341 361:837 878 898
    0340:1:4.392..5659...6...6..85..4.1.5.9846.9.426.5...6.5.4...25...9683849632715..6.85294:328 829 759 367 867 269 769:129
    0341:5:.64.+2............2+293.8..4.......7.9..6...+23..1+9..2.86..7..89.5+9.82.1...+6...49...:518 718 724 725 128 728 541 342 542 544 154 371 372 678 482 385 685 789 394 799:525 545
    0341:6:...39..72..3....9597...53............9.1..2..3.7.48.1..69....5..3...982.5.87...4.:821 822 234 834 835 639 349 649 949 359 659 274 197:634
    """

    /// L'état publié, son chiffre, les cases retirées, la taille du poisson.
    static func state(_ line: Substring) throws -> (CoachSolver, UInt8, [Int], Int) {
        let f = line.split(separator: ":", omittingEmptySubsequences: false).map { $0.trimmingCharacters(in: .whitespaces) }
        let d = try #require(UInt8(f[1])), grid = try #require(Grid(string: f[2].filter { $0 != "+" }))
        func refs(_ t: String) -> [CandidateRef] { t.split(separator: " ").map { let n = Int($0)!; return CandidateRef(cell: (n / 10 % 10 - 1) * 9 + n % 10 - 1, digit: UInt8(n / 100)) } }
        var c = CoachSolver(grid).candidates
        for r in refs(f[3]) { c[r.cell] &= ~Sudoku.bit(r.digit) }
        return (CoachSolver(values: grid.cells, candidates: c, givens: nil), d, refs(f[4]).filter { $0.digit == d }.map(\.cell), Int(String(f[0].dropFirst(3).first!))! + 2)
    }

    /// Chaque retrait publié est obtenu, par un poisson qui n'est jamais plus grand que celui de HoDoKu.
    @Test func hodokuFish() throws {
        var cells = 0, four = 0, announced = 0
        for line in Self.hodoku.split(separator: "\n") {
            let (s, d, out, size) = try Self.state(line), b = CoachBoard(s)
            for x in out {
                let fish = try #require(b.fishAgainst(d, x, gone: CellSet.peers[x], upTo: 4), "\(line) \(x)")
                #expect(fish.bases.count <= size, "\(line)")
                cells += 1
                if fish.bases.count == 4 { four += 1 }
            }
            for t in [Tactic.frankenJellyfish, .mutantJellyfish] {
                if let x = s.step(using: t) { Self.reread(x, s); if !Set(x.eliminations.map(\.cell)).isDisjoint(with: out) { announced += 1 } }
            }
        }
        print("HoDoKu : \(cells) retraits publiés obtenus, \(four) demandent la taille 4, \(announced) annoncés au premier coup")
        #expect(cells >= 30 && four >= 10 && announced >= 8)
    }

    // MARK: - Relecture

    /// Relit un Jellyfish Franken ou mutant avec des listes ordinaires : chaque condition du lemme, puis chaque phrase.
    static func reread(_ x: CoachStep, _ s: CoachSolver) {
        let d = x.eliminations[0].digit, all = U.spots(s, d), bases = x.overview.units, covers = x.overview.otherUnits, out = Set(x.eliminations.map(\.cell))
        #expect(bases.count == 4 && covers.count == 4 && Set(bases + covers).count == 8, "quatre et quatre zones différentes")
        for u in bases + covers { #expect(!U.zone(u).contains { s.values[$0] == d }, "le chiffre est déjà dans la zone") }
        let fins = all.filter { times(bases, $0) > times(covers, $0) }, shape = all.filter { times(bases, $0) > 0 }.subtracting(fins)
        #expect(Set(x.overview.otherCells) == fins && Set(x.overview.off.map(\.cell)) == fins && Set(x.overview.cells) == shape && Set(x.overview.on.map(\.cell)) == shape)
        for c in out { #expect(times(bases, c) == 0 && times(covers, c) > 0 && fins.isSubset(of: U.seen(c)), "\(c)") }
        // Franken : lignes d'un côté, colonnes de l'autre, au moins un bloc. Sinon mutant.
        func has(_ u: [Int], _ r: Range<Int>) -> Bool { u.contains { r.contains($0) } }
        let straight = [(0..<9, 9..<18), (9..<18, 0..<9)].contains { a, b in !has(bases, b) && !has(covers, a) }
        #expect(x.tactic == (straight ? .frankenJellyfish : .mutantJellyfish) && has(bases + covers, 18..<27) || (x.tactic == .mutantJellyfish && !straight))

        // Les images : la supposition, puis une zone de départ à la fois, toutes, sans place servant deux fois.
        let why = x.beats.filter { $0.role == .why }
        guard case .cell(let target) = why[0].lines[0].args[1] else { Issue.record("argument"); return }
        #expect(out.contains(target) && Set(why[0].paint.excluded.map(\.cell)) == all.intersection(U.seen(target)))
        guard case .unit(let taken) = why[0].lines[1].args[0], case .units(let rest) = why[0].lines[1].args[1] else { Issue.record("argument"); return }
        #expect(U.zone(taken).contains(target) && rest.count == 3 && Set(rest + [taken]) == Set(covers) && !rest.contains { U.zone($0).contains(target) })
        #expect(why[0].lines[0].key.contains("nageoire") == !fins.isEmpty)
        var used = Set<Int>(), counted: [Int] = []
        for (i, b) in why[1...4].enumerated() {
            let a = b.lines[0].args
            guard case .number(let k) = a[0], case .unit(let u) = a[1], case .cells(let now) = a[3], case .units(let into) = a[4] else { Issue.record("argument"); return }
            #expect(k == i + 1 && Set(now) == all.intersection(U.zone(u)).subtracting(U.seen(target)).subtracting([target]) && !now.isEmpty)
            #expect(now.allSatisfy { times(into, $0) > 0 } && Set(into).isSubset(of: rest) && into.allSatisfy { u in now.contains { U.zone(u).contains($0) } })
            #expect(used.isDisjoint(with: now), "une place servirait deux fois")
            #expect(b.paint.units == [u] && b.paint.otherUnits == into && Set(b.paint.off.map(\.cell)) == Set(now) && b.lines[0].key.contains("plus qu'une") == (now.count == 1))
            used.formUnion(now); counted.append(u)
        }
        #expect(Set(counted) == Set(bases) && Set(why[5].paint.off.map(\.cell)) == used && Set(why[5].paint.otherUnits) == Set(rest))
        #expect(why.count == (out.count > 1 ? 7 : 6))
        // « Le même compte se refait » : on le refait pour chaque autre case.
        for c in out.subtracting([target]) {
            let left = covers.filter { !U.zone($0).contains(c) }, now = bases.map { all.intersection(U.zone($0)).subtracting(U.seen(c)) }
            #expect(left.count < 4 && now.allSatisfy { $0.allSatisfy { times(left, $0) > 0 } } && now.reduce(0) { $0 + $1.count } == now.reduce(Set()) { $0.union($1) }.count)
        }
        if out.count > 1 { #expect(Set(why[6].paint.excluded.map(\.cell)) == out.subtracting([target])) }
        // Les places communes et la nageoire intérieure sont dites quand elles existent, et seulement alors.
        let shared = all.filter { times(bases, $0) > 1 }, inner = fins.filter { times(covers, $0) > 0 }
        func said(_ k: String) -> Set<Int> { Set(x.beats.flatMap(\.lines).filter { $0.key.contains(k) }.flatMap(\.args).flatMap { a -> [Int] in if case .cells(let c) = a { c } else { [] } }) }
        #expect(said("peuvent se croiser") == shared && said("compte dans la nageoire") == inner)
        if !fins.isEmpty { #expect(said("c'est la nageoire (en bleu)") == fins) }
        // Trois zones ne suffisent pas : le motif n'est pas un petit poisson déguisé.
        #expect(!Self.smaller(d, target, bases, rest, all), "une zone de départ est inutile")
    }

    /// Un sous-ensemble strict de ces zones retire-t-il déjà x ?
    static func smaller(_ d: UInt8, _ x: Int, _ bases: [Int], _ rest: [Int], _ all: Set<Int>) -> Bool {
        let alive = all.subtracting(U.seen(x)).subtracting([x])
        return (1..<bases.count).contains { m in
            combinations(bases, m).contains { b in combinations(rest, m - 1).contains { c in
                alive.allSatisfy { times(b, $0) <= times(c, $0) }
            } }
        }
    }

    /// Relit un Jellyfish Kraken : lignes contre colonnes, une chaîne par place de la nageoire, dont une au moins que la case ne voit pas.
    static func reread(kraken x: CoachStep, _ s: CoachSolver) throws {
        let target = try #require(x.eliminations.first), d = target.digit, all = U.spots(s, d), bases = x.overview.units, covers = x.overview.otherUnits
        #expect(x.eliminations.count == 1 && bases.count == 4 && covers.count == 4)
        #expect((bases + covers).allSatisfy { $0 < 18 } && Set(bases.map { $0 / 9 }).count == 1 && Set(covers.map { $0 / 9 }).count == 1 && bases[0] / 9 != covers[0] / 9)
        let fins = all.filter { times(bases, $0) > 0 && times(covers, $0) == 0 }
        #expect(Set(x.overview.otherCells) == fins && (1...3).contains(fins.count) && !fins.isSubset(of: U.seen(target.cell)))
        #expect(times(bases, target.cell) == 0 && times(covers, target.cell) == 1)
        #expect(x.branches.count == fins.count && Set(x.branches.compactMap { $0.first?.from }) == Set(fins.map { InferenceNode(d, cell: $0) }))
        for b in x.branches {
            #expect(b.first?.isStrong == false && b.last?.isStrong == false && b.last?.to == InferenceNode(d, cell: target.cell))
            for (p, q) in zip(b, b.dropFirst()) { #expect(p.to == q.from && p.isStrong != q.isStrong) }
        }
        #expect(!smaller(d, target.cell, bases, covers.filter { !U.zone($0).contains(target.cell) }, all.subtracting(fins)))
    }

    // MARK: - Le lemme, sans le moteur

    /// Zones tirées au hasard dans de vrais états, sans regarder ce que le moteur cherche : chaque conclusion du lemme est comparée au
    /// témoin, nageoires intérieures, places couvertes deux fois et retraits « cannibales » compris. Et chaque retrait cannibale est
    /// aussi obtenu par un poisson plus petit.
    static func lemma(_ d: UInt8, _ s: CoachSolver, _ w: DigitWitness, _ rng: inout SeededRandom, _ seen: inout [String: Int]) {
        let all = U.spots(s, d), free = (0..<27).filter { u in !U.zone(u).isDisjoint(with: all) }, board = CoachBoard(s)
        for k in 0..<120 {
            var units = free
            rng.shuffle(&units)
            let n = 2 + Int(rng.next() % 3)
            guard units.count >= 2 * n else { return }
            // Deux fois sur trois, des zones de départ qui ont peu de places ; une fois sur deux, les zones d'arrivée qui en couvrent le plus.
            if k % 3 > 0 { units = units.prefix(n + 6).sorted { (U.zone($0).intersection(all).count, $0) < (U.zone($1).intersection(all).count, $1) } + units.dropFirst(n + 6) }
            let bases = Array(units.prefix(n)), cells = all.filter { times(bases, $0) > 0 }
            var covers = k % 2 == 0 ? Array(units.dropFirst(n)) : units.dropFirst(n).sorted { a, b in (U.zone(a).intersection(cells).count, a) > (U.zone(b).intersection(cells).count, b) }
            covers = Array(covers.prefix(n))
            let fins = all.filter { times(bases, $0) > times(covers, $0) }
            for x in all where times(covers, x) > times(bases, x) && fins.isSubset(of: U.seen(x)) {
                seen["retraits", default: 0] += 1
                #expect(!w.possible.contains(x), "le lemme est faux : \(d) en \(x), \(bases), \(covers)")
                if fins.contains(where: { times(bases, $0) > 1 && times(covers, $0) > 0 }) { seen["nageoire intérieure", default: 0] += 1 }
                if all.contains(where: { times(covers, $0) > 1 }) { seen["place couverte deux fois", default: 0] += 1 }
                let j = times(bases, x), found = board.fishAgainst(d, x, gone: CellSet.peers[x], upTo: 4)
                // La recherche est complète : elle rend un poisson au moins aussi petit, sans les zones de départ de x.
                #expect((found?.bases.count ?? 99) <= n - j, "\(bases) \(covers) \(x)")
                if j > 0 { seen["cannibale", default: 0] += 1 }
            }
        }
    }

    /// Un candidat de plus casse le motif : le moteur ne l'annonce plus dès que le témoin dit la case possible.
    static func broken(_ x: CoachStep, _ s: CoachSolver, _ seen: inout [String: Int]) {
        guard case .cell(let target)? = x.beats.first(where: { $0.role == .why })?.lines[0].args[1] else { return }
        let d = x.eliminations[0].digit, bases = x.overview.units, covers = x.overview.otherUnits
        for c in 0..<81 where s.values[c] == 0 && !U.has(s, c, d) && !U.seen(target).contains(c) && times(bases, c) > times(covers, c) {
            var cand = s.candidates
            cand[c] |= Sudoku.bit(d)
            let near = CoachSolver(values: s.values, candidates: cand, givens: nil)
            guard DigitWitness(d, values: near.values, candidates: cand).possible.contains(target) else { continue }
            #expect(CoachBoard(near).fishAgainst(d, target, gone: CellSet.peers[target], upTo: 4) == nil)
            seen[times(covers, c) == 0 ? "place non couverte" : "place commune couverte une fois", default: 0] += 1
        }
    }

    // MARK: - Un presque-motif par condition

    @Test func eachConditionMatters() throws {
        // Le genre : lignes contre colonnes, avec un bloc (Franken), ou mêlées (mutant).
        #expect(CoachBoard.fishKind([0, 7, 23, 25], [12, 15, 17, 24]) == 1 && CoachBoard.fishKind([0, 7, 1, 2], [12, 15, 17, 9]) == 0)
        #expect(CoachBoard.fishKind([0, 9, 23, 25], [12, 15, 17, 24]) == 2 && CoachBoard.fishKind([0, 7, 23, 25], [12, 3, 17, 24]) == 2 && CoachBoard.fishKind([9, 10, 23, 25], [1, 3, 4, 24]) == 1)
        // Grille vide : aucun poisson contre aucune case.
        #expect(CoachBoard(U.only(Array(0..<81))).fishAgainst(1, 74, gone: CellSet.peers[74], upTo: 3) == nil)
        // Une nageoire que la case visée ne verrait pas : le poisson n'est plus rendu.
        var tried = 0, refused = 0, four = 0
        for line in Self.hodoku.split(separator: "\n") {
            let (s, d, out, _) = try Self.state(line), b = CoachBoard(s)
            for x in out {
                guard let f = b.fishAgainst(d, x, gone: CellSet.peers[x], upTo: 4) else { continue }
                #expect(f.fins.isSubset(of: CellSet.peers[x]))
                // Une nageoire entièrement vue n'a besoin d'aucune chaîne : ce n'est pas un Kraken, même si quatre zones sont nécessaires.
                if f.bases.count == 4 { #expect(!b.isKrakenJellyfish(d, x, f.fins)); four += 1 }
                for fin in f.fins.cells {
                    let less = CellSet.peers[x] - CellSet([fin]), other = b.fishAgainst(d, x, gone: less, upTo: 4)
                    #expect(other.map { !$0.fins.contains(fin) && $0.fins.isSubset(of: less) } ?? true)
                    tried += 1
                    if other == nil { refused += 1 }
                }
            }
        }
        print("Nageoire non vue : \(tried) essais, \(refused) sans aucun autre poisson")
        #expect(four >= 10 && tried >= 60 && refused >= 30, "\(refused) sur \(tried)")
    }

    // MARK: - Sûreté

    @Test func everythingIsTrueOnRealGrids() throws {
        let mine: [Tactic] = [.frankenJellyfish, .mutantJellyfish, .krakenJellyfish]
        var rng = SeededRandom(seed: 13_31_12), states = 0, hits: [Tactic: Int] = [:], proof: [String: Int] = [:], near: [String: Int] = [:]
        func play(_ puzzle: Grid, _ solution: Grid, times: Int) throws {
            for turn in 0..<times {
                var order = (0..<81).filter { puzzle[$0] == 0 }
                rng.shuffle(&order)
                var v = puzzle.cells
                for c in order.prefix(turn == 0 ? 0 : Int(rng.next() % 25)) { v[c] = solution[c] }
                var s = CoachSolver(values: v, givens: nil, uniqueness: false)
                while true {
                    while let single = s.nextStep(upTo: .nakedSingle) { s.apply(single) }
                    if s.isSolved { break }
                    states += 1
                    for t in mine where t != .krakenJellyfish || states % 4 == 0 {
                        guard let step = s.step(using: t) else { continue }
                        hits[t, default: 0] += 1
                        #expect(step.tactic == t)
                        for e in step.eliminations { #expect(solution[e.cell] != e.digit && U.has(s, e.cell, e.digit), "\(t) \(puzzle.string)") }
                        if t == .krakenJellyfish { try Self.reread(kraken: step, s) } else {
                            DigitWitness.check(step, s)
                            Self.reread(step, s)
                            Self.broken(step, s, &near)
                        }
                        try CoachTests.check(step, s, solution)
                    }
                    // Le lemme se vérifie là où un chiffre seul permet de conclure.
                    if states % 3 == 0, let d = (UInt8(1)...9).first(where: { d in !(CoachBoard(s).places[Int(d)] - CoachBoard(s).digitPatterns(d).possible).isEmpty }) {
                        let w = DigitWitness(d, values: s.values, candidates: s.candidates)
                        Self.lemma(d, s, w, &rng, &proof)
                        // Une place possible n'est jamais visée, quelles que soient les bornes de la recherche.
                        for c in w.possible.sorted().prefix(4) { #expect(CoachBoard(s).fishAgainst(d, c, gone: CellSet.peers[c], upTo: 4) == nil) }
                    }
                    guard let next = turn == 0 ? s.nextStep(solution: solution) : s.nextStep(upTo: .xyzWing) else { break }
                    s.apply(next)
                }
            }
        }
        #if DEBUG
        let grids = (extreme: 0, random: 4)
        #else
        let grids = (extreme: 12, random: 800)
        #endif
        for g in AilesTests.extreme.prefix(grids.extreme) {
            let p = try #require(Grid(string: g))
            try play(p, try #require(Solver.solve(p)), times: 2)
        }
        let hard = states
        for _ in 0..<grids.random {
            let (p, solution) = Generator.minimalPuzzle(rng: &rng)
            try play(p, solution, times: 2)
        }
        print("Poissons : \(states) états sans singleton, dont \(hard) de grilles extrêmes ;", mine.map { "\($0) \(hits[$0, default: 0])" }.joined(separator: ", "),
              "; lemme :", proof.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", "), "; motifs cassés :", near.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }.joined(separator: ", "))
        #if !DEBUG
        #expect(hard >= 500 && states >= 2000 && mine.allSatisfy { hits[$0, default: 0] >= 20 }, "\(states), \(hard), \(hits)")
        #expect(["retraits", "nageoire intérieure", "place couverte deux fois", "cannibale"].allSatisfy { proof[$0, default: 0] >= 50 }, "\(proof)")
        #expect(near["place non couverte", default: 0] >= 25 && near["place commune couverte une fois", default: 0] >= 4, "\(near)")
        #endif
    }
}

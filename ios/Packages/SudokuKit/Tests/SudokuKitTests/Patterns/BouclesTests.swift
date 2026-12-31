import Testing
@testable import SudokuKit

/// Lot Boucles : boucle unique, BUG Lite, BUG+n.
@Suite("Coach : boucles et BUG")
struct BouclesTests {
    static let tactics: [Tactic] = [.uniqueLoop, .bugPlusN, .bugLite]

    // MARK: - Énumération, sans aucune aide du moteur

    static func zones(_ c: Int) -> [Int] { [c / 9, 9 + c % 9, 18 + c / 27 * 3 + c % 9 / 3] }

    /// Tous les remplissages légaux de ces cases, chacune par un de ses chiffres ; combien n'ont aucun jumeau (un autre
    /// remplissage qui met les mêmes chiffres dans chaque ligne, colonne et bloc).
    static func lonely(_ cells: [Int], _ digits: [[Int]]) -> (alone: Int, all: Int) {
        var now: [Int] = [], prints: [[Int]: Int] = [:], used = [Int](repeating: 0, count: 27)
        func go() {
            let i = now.count
            if i == cells.count { prints[used, default: 0] += 1; return }
            let z = zones(cells[i])
            for d in digits[i] where z.allSatisfy({ used[$0] & 1 << d == 0 }) {
                for u in z { used[u] |= 1 << d }
                now.append(d); go(); now.removeLast()
                for u in z { used[u] &= ~(1 << d) }
            }
        }
        go()
        return (prints.values.filter { $0 == 1 }.count, prints.values.reduce(0, +))
    }

    /// Toutes les boucles « ligne, colonne, ligne, colonne… » de cette longueur, à un changement de numéros près : lignes et
    /// colonnes reçoivent leur numéro dans l'ordre où on les rencontre, bande par bande. Aucune condition sur les blocs.
    static func loops(_ length: Int, _ visit: ([Int]) -> Void) {
        var path: [Int] = []
        /// Numéros possibles pour une rangée nouvelle : une par bande déjà ouverte, et la première d'une bande neuve.
        func fresh(_ used: [Int]) -> [Int] {
            var out: [Int] = []
            for band in 0..<3 {
                let n = used.filter { $0 / 3 == band }.count
                if n < 3 { out.append(band * 3 + n) }
                if n == 0 { break }
            }
            return out
        }
        func go(_ rows: [Int], _ cols: [Int]) {
            let last = path[path.count - 1]
            if path.count % 2 == 1 {
                if path.count == length - 1 { path.append(last / 9 * 9 + cols[0]); visit(path); path.removeLast(); return }
                for c in fresh(cols) { path.append(last / 9 * 9 + c); go(rows, cols + [c]); path.removeLast() }
            } else {
                for r in fresh(rows) { path.append(r * 9 + last % 9); go(rows + [r], cols); path.removeLast() }
            }
        }
        path = [0]
        go([0], [0])
    }

    /// Les conditions du moteur, écrites autrement : chaque bloc a deux cases de la boucle ou aucune, de rangs de parité opposée.
    static func isSound(_ loop: [Int]) -> Bool {
        (0..<9).allSatisfy { b in
            let ranks = loop.indices.filter { zones(loop[$0])[2] == 18 + b }
            return ranks.isEmpty || (ranks.count == 2 && (ranks[0] + ranks[1]) % 2 == 1)
        }
    }

    /// Pour CHAQUE boucle de 6 à 14 cases : conditions remplies = deux remplissages, jumeaux l'un de l'autre. Conditions
    /// non remplies = aucun remplissage, ou des remplissages sans jumeau. Les conditions sont donc exactement les bonnes.
    @Test func everyLoopIsDeadlyExactlyWhenAccepted() {
        #if DEBUG
        let longest = 10
        #else
        let longest = 14
        #endif
        var sound = [Int: Int](), seen = 0
        for length in stride(from: 6, through: longest, by: 2) {
            var wrong = 0, count = 0
            Self.loops(length) { loop in
                seen += 1
                let n = Self.lonely(loop, loop.map { _ in [1, 2] })
                if Self.isSound(loop) { count += 1; if n.alone != 0 || n.all != 2 { wrong += 1 } } else if n.alone != n.all { wrong += 1 }
            }
            sound[length] = count
            #expect(wrong == 0, "longueur \(length)")
        }
        print("Boucles essayées : \(seen), admises par longueur : \(sound.sorted { $0.key < $1.key }.map { "\($0.key): \($0.value)" })")
        #expect(sound[6]! > 0 && sound[8]! > 0 && sound[10]! > 0)
    }

    /// Le moteur trouve une boucle admise, et ne trouve rien avec une boucle refusée : toutes celles de 6 et 8 cases, et une
    /// partie des plus longues. À huit cases, l'une a deux cases par bloc mais de même couleur : elle est refusée aussi.
    @Test func engineAcceptsTheSameLoops() {
        for length in [6, 8, 10, 12, 14] {
            #if DEBUG
            if length > 8 { continue }
            let step = length == 6 ? 1 : 5
            #else
            let step = [6: 1, 8: 1, 10: 40, 12: 1500, 14: 30_000][length]!
            #endif
            var i = 0, found = 0, turn = 0
            Self.loops(length) { loop in
                let good = Self.isSound(loop)
                if good { i += 1 } else { turn += 1 }
                // Refusée de peu : chaque bloc a deux cases ou plus, mais trois ou quatre, ou deux de même couleur.
                let near = !good && Dictionary(grouping: loop) { Self.zones($0)[2] }.values.allSatisfy { $0.count > 1 }
                guard good ? i % step == 0 : length <= 8 || near || turn % (step * 7) == 0 else { return }
                // Partout ailleurs, ni 1 ni 2 : la seule boucle possible est celle-ci.
                var c = Dictionary(uniqueKeysWithValues: (0..<81).map { ($0, [UInt8(9)]) })
                for x in loop { c[x] = [1, 2] }
                let odd = loop[length / 2]
                c[odd] = [1, 2, 7, 8]
                let hit = Self.found(Self.state(c), .uniqueLoop)
                if hit != (good ? Set(Self.at(1, odd) + Self.at(2, odd)) : nil) { Issue.record("\(loop) \(good)") }
                if good { found += 1 }
            }
            #expect(found > 0 || length > 8, "\(length)")
        }
    }

    /// BUG Lite : toutes les façons de donner une paire (parmi quatre chiffres) aux cases de plusieurs formes, avec chaque
    /// chiffre deux fois ou jamais par zone. Chaque remplissage a son jumeau, et c'est l'autre chiffre de chaque paire.
    @Test func everyPairChoiceIsDeadly() {
        let shapes = [[0, 1, 2, 27, 28, 29], [0, 3, 6, 9, 12, 15], [0, 3, 6, 9, 12, 33, 35], [0, 3, 5, 6, 9, 12, 14, 15], [0, 1, 9, 10, 27, 28], [0, 1, 9, 11, 28, 29], [0, 1, 3, 4, 9, 10, 12, 13], [0, 3, 7, 9, 12, 17, 34, 35]]
        let pairs = (0..<4).flatMap { a in ((a + 1)..<4).map { [a, $0] } }
        var motifs = 0, fillings = 0
        for cells in shapes {
            var choice: [[Int]] = [], count = [Int](repeating: 0, count: 27 * 4)
            func go() {
                if choice.count == cells.count {
                    guard !count.contains(1) else { return }
                    let n = Self.lonely(cells, choice)
                    motifs += 1; fillings += n.all
                    #expect(n.alone == 0, "\(cells) \(choice)")
                    return
                }
                for p in pairs {
                    let slots = p.flatMap { d in Self.zones(cells[choice.count]).map { $0 * 4 + d } }
                    guard slots.allSatisfy({ count[$0] < 2 }) else { continue }
                    for s in slots { count[s] += 1 }
                    choice.append(p); go(); choice.removeLast()
                    for s in slots { count[s] -= 1 }
                }
            }
            go()
        }
        #expect(motifs > 100 && fillings > 200, "\(motifs) motifs, \(fillings) remplissages")
        // Le contrôle sait dire non : le chiffre c n'est qu'une fois dans les colonnes 7 et 9 (contre-exemple de Myth Jellies).
        let bad = Self.lonely([2, 3, 8, 20, 21, 24, 33, 35], [[1, 2], [2, 3], [3, 4], [1, 2], [2, 3], [3, 4], [1, 4], [1, 4]])
        #expect(bad.alone > 0)
    }

    // MARK: - Exemples publiés

    /// Une grille de forum : candidats de chaque case, un seul chiffre = case remplie. Les cases remplies sont tenues pour des
    /// chiffres de départ : sans effet ici, le motif n'est fait que de cases vides.
    static func forum(_ text: String) -> CoachSolver {
        let cells = text.split { $0 == " " || $0 == "\n" || $0 == "|" }.map { t in t.utf8.filter { $0 >= 49 && $0 <= 57 }.map { $0 - 48 } }
        precondition(cells.count == 81)
        let values = cells.map { $0.count == 1 ? $0[0] : 0 }
        return CoachSolver(values: values, candidates: cells.map { $0.count == 1 ? 0 : $0.reduce(0) { $0 | Sudoku.bit($1) } }, givens: Grid(cells: values))
    }

    /// http://forum.enjoysudoku.com/post281583.html : boucle de dix cases en 6 et 8, « +23 r6c5 », une fois le 4 posé en L5C3.
    @Test func publishedLoop() throws {
        var s = Self.forum("""
        2 3 9 | 7 68 4 | 5 1 68
        4 5 1 | 68 239 239 | 27 79 68
        68 7 68 | 1 29 5 | 24 49 3
        3 9 5 | 46 16 17 | 467 8 2
        68 2 468 | 468 5 37 | 9 37 1
        7 1 468 | 9 2368 23 | 46 34 5
        9 8 2 | 3 7 6 | 1 5 4
        5 4 3 | 2 19 19 | 8 6 7
        1 6 7 | 5 4 8 | 3 2 9
        """)
        s.place(38, 4)
        let step = try #require(s.step(using: .uniqueLoop))
        #expect(Set(step.overview.cells) == [18, 20, 36, 47, 39, 49, 4, 12, 8, 17])
        #expect(Set(step.eliminations) == Set(Self.at(6, 49) + Self.at(8, 49)))
    }

    /// Myth Jellies, http://forum.enjoysudoku.com/between-uniqueness-and-bug-bug-lite-t3056.html : un type 4, deux types 1.
    @Test func publishedBugLites() throws {
        let first = Self.forum("""
        7 589 59 | 6 259 258 | 3 4 1
        18 4 6 | 35 357 18 | 257 9 25
        2 1359 1359 | 579 4 15 | 6 8 57
        19 169 7 | 4 259 3 | 25 256 8
        389 389 4 | 259 6 25 | 1 2357 257
        5 36 2 | 8 1 7 | 49 36 49
        169 2 159 | 157 8 46 | 49 57 3
        369 7 359 | 235 235 46 | 8 1 49
        4 135 8 | 135 357 9 | 257 25 6
        """)
        #expect(try #require(first.step(using: .bugLite)).overview.cells == [51, 53, 54, 59, 60, 63, 68, 71])
        #expect(Self.found(first, .bugLite) == Set(Self.at(9, 54, 63)))
        let second = Self.forum("""
        7 49 6 | 5 1 3 | 48 489 2
        14 1439 2 | 8 6 49 | 7 5 349
        5 349 8 | 7 49 2 | 34 1 6
        3 6 7 | 9 2 5 | 148 48 14
        9 2 5 | 4 8 1 | 36 367 37
        48 48 1 | 6 3 7 | 9 2 5
        6 7 39 | 1 5 49 | 2 34 8
        2 5 4 | 3 7 8 | 16 69 19
        18 18 39 | 2 49 6 | 5 347 347
        """)
        // Celui-ci tient sur deux colonnes, avec trois chiffres : c'est un rectangle étendu, que le moteur nomme ainsi.
        #expect(Self.found(second, .bugLite) == nil)
        #expect(Self.found(second, .extendedRectangle)?.isSuperset(of: Self.at(1, 10) + Self.at(4, 10)) == true)
        let third = Self.forum("""
        9 6 8 | 24 7 24 | 3 5 1
        57 3 4 | 8 1 56 | 9 2 67
        57 1 2 | 56 3 9 | 4 67 8
        13 28 9 | 247 248 1247 | 6 38 5
        4 7 56 | 3 89 56 | 28 1 29
        13 28 56 | 56 289 12 | 7 389 4
        2 59 1 | 79 6 38 | 58 4 37
        8 59 3 | 1 24 247 | 25 67 6729
        6 4 7 | 29 5 38 | 1 89 239
        """)
        #expect(Self.found(third, .bugLite) == Set(Self.at(6, 71) + Self.at(7, 71)))
    }

    /// Même fil : un motif que son auteur a d'abord cru bon, puis retiré (« neither r3c2 = 4 nor r9c8 = 7 are valid moves »).
    @Test func publishedWrongPattern() {
        let s = Self.forum("""
        7 49 6 | 5 1 3 | 48 489 2
        1 39 2 | 8 6 49 | 7 5 349
        5 349 8 | 7 49 2 | 34 1 6
        3 6 7 | 9 2 5 | 148 48 14
        9 2 5 | 4 8 1 | 36 367 37
        4 8 1 | 6 3 7 | 9 2 5
        6 7 39 | 1 5 49 | 2 34 8
        2 5 4 | 3 7 8 | 16 69 19
        8 1 39 | 2 49 6 | 5 347 347
        """)
        let step = s.step(using: .bugLite)
        #expect(step.map { Set($0.overview.cells) != [10, 14, 19, 22, 59, 61, 76, 79] } ?? true)
        #expect(step?.eliminations.contains { $0.cell == 19 || $0.cell == 79 } != true)
    }

    /// Nick70, http://forum.enjoysudoku.com/post14904.html : « either r1c8=8, r8c8=19 or r8c9=8 (each one forces the other two) ».
    @Test func publishedBugPlusThree() throws {
        let s = Self.forum("""
        1 28 3 | 4 5 6 | 7 289 89
        4 5 7 | 3 89 29 | 12 6 18
        6 28 9 | 7 18 12 | 4 5 3
        9 7 4 | 5 3 8 | 12 12 6
        5 3 6 | 19 2 19 | 8 4 7
        8 1 2 | 6 4 7 | 9 3 5
        27 9 1 | 28 6 3 | 5 78 4
        27 6 5 | 28 19 4 | 3 1789 189
        3 4 8 | 19 7 5 | 6 19 2
        """)
        let step = try #require(s.step(using: .bugPlusN))
        #expect(Set(step.overview.off) == Set(Self.at(8, 7, 71) + Self.at(1, 70) + Self.at(9, 70)))
        #expect(step.eliminations == Self.at(8, 70))
    }

    // MARK: - Un presque-motif par condition

    /// Cases et candidats donnés ; ailleurs, tous les candidats, sauf ceux qu'on retire.
    static func state(_ cands: [Int: [UInt8]], remove: [(UInt8, [Int])] = [], uniqueness: Bool = true) -> CoachSolver {
        var c = [UInt16](repeating: Sudoku.allDigits, count: 81)
        for (d, cells) in remove { for x in cells { c[x] &= ~Sudoku.bit(d) } }
        for (x, ds) in cands { c[x] = ds.reduce(0) { $0 | Sudoku.bit($1) } }
        return CoachSolver(values: [UInt8](repeating: 0, count: 81), candidates: c, givens: Grid(), uniqueness: uniqueness)
    }

    /// Par `step(using:)`, puis par la recherche elle-même, que `nextStep` appelle sans autre garde.
    static func found(_ s: CoachSolver, _ t: Tactic) -> Set<CandidateRef>? {
        let direct = CoachBoard.stages.first { $0.tactics.contains(t) }?.find(CoachBoard(s), t).map { Set($0.eliminations) }
        #expect(direct == s.step(using: t).map { Set($0.eliminations) })
        return direct
    }
    static func at(_ d: UInt8, _ cells: Int...) -> [CandidateRef] { cells.map { CandidateRef(cell: $0, digit: d) } }

    /// L1C1, L1C4, L2C4, L2C7, L3C7, L3C1 (blocs 1, 2 et 3).
    static let six = [0, 3, 12, 15, 24, 18]

    @Test func loopNeedsEachCondition() {
        func t(_ change: [Int: [UInt8]] = [:], loop: [Int] = Self.six, remove: [(UInt8, [Int])] = [], uniqueness: Bool = true) -> Set<CandidateRef>? {
            var c = Dictionary(uniqueKeysWithValues: loop.map { ($0, [UInt8(1), 2]) })
            for (k, v) in change { c[k] = v }
            return Self.found(Self.state(c, remove: remove, uniqueness: uniqueness), .uniqueLoop)
        }
        #expect(t([18: [1, 2, 5, 6]]) == Set(Self.at(1, 18) + Self.at(2, 18)))
        #expect(t([18: [1, 2, 5, 6]], uniqueness: false) == nil)
        #expect(t() == nil) // sans gardien, rien à conclure
        #expect(t([18: [5, 6]]) == nil) // une case n'a ni 1 ni 2
        // Il manque un candidat : le motif reste bon, tant qu'on peut encore alterner.
        #expect(t([18: [1, 5, 6]]) == Set(Self.at(1, 18)))
        #expect(t([18: [1, 5, 6], 0: [1]]) == nil) // deux 1 de suite : la boucle ne peut pas alterner
        #expect(t([18: [1, 5, 6], 12: [1]]) == nil) // même chose à trois cases de distance
        // Un bloc avec une seule case de la boucle : L2C4 et L2C7 descendent en ligne 4.
        #expect(t([18: [1, 2, 5, 6]], loop: [0, 3, 30, 33, 24, 18]) == nil)
        // Quatre cases : c'est un rectangle unique.
        #expect(t([12: [1, 2, 5, 6]], loop: [0, 3, 9, 12]) == nil)
        // Type 2 : le même chiffre en plus, dans deux cases que d'autres voient.
        #expect(t([18: [1, 2, 5], 24: [1, 2, 5]]) == Set(Self.at(5, 19, 20, 21, 22, 23, 25, 26)))
        #expect(t([18: [1, 2, 5], 24: [1, 2, 6]]) == nil)
        // Type 4 : le 1 enfermé dans les deux cases de la ligne 3.
        let row = [19, 20, 21, 22, 23, 25, 26]
        #expect(t([18: [1, 2, 5], 24: [1, 2, 6]], remove: [(1, row)]) == Set(Self.at(2, 18, 24)))
        #expect(t([18: [1, 2, 5], 24: [1, 2, 6]], remove: [(1, Array(row.dropLast()))]) == nil)
        // Type 3 : 5 et 6, avec une autre case qui n'a que ceux-là.
        #expect(t([18: [1, 2, 5], 24: [1, 2, 6], 26: [5, 6]]) == Set([19, 20, 21, 22, 23, 25].flatMap { Self.at(5, $0) + Self.at(6, $0) }))
        #expect(t([18: [1, 2, 5], 24: [1, 2, 6], 26: [5, 6, 7]]) == nil)
    }

    /// Lignes 1 et 4, colonnes 1 à 3 : paires 1 2, 2 3, 1 3. Les blocs 1 et 4 ont chacun les trois chiffres deux fois.
    static let lite: [Int: [UInt8]] = [0: [1, 2], 1: [2, 3], 2: [1, 3], 27: [1, 2], 28: [2, 3], 29: [1, 3]]

    @Test func bugLiteNeedsEachCondition() {
        func t(_ change: [Int: [UInt8]] = [:], remove: [(UInt8, [Int])] = [], uniqueness: Bool = true) -> Set<CandidateRef>? {
            Self.found(Self.state(Self.lite.merging(change) { $1 }, remove: remove, uniqueness: uniqueness), .bugLite)
        }
        #expect(t([29: [1, 3, 5, 6]]) == Set(Self.at(1, 29) + Self.at(3, 29)))
        #expect(t([29: [1, 3, 5, 6]], uniqueness: false) == nil)
        #expect(t() == nil)
        #expect(t([29: [1, 4, 5, 6]]) == nil) // le 3 n'est qu'une fois en ligne 4
        // Une rangée plus bas dans un autre bloc : la colonne garde ses paires, mais plus les blocs.
        var moved = Self.lite
        moved[29] = nil; moved[28] = nil; moved[2] = nil; moved[1] = nil
        for (x, d) in [(1, [2, 3]), (3, [1, 3]), (28, [2, 3]), (30, [1, 3, 5, 6])] as [(Int, [UInt8])] { moved[x] = d }
        #expect(Self.found(Self.state(moved), .bugLite) == nil)
        // Rectangle étendu : trouvé ailleurs, avec moins de gardiens.
        let extended: [Int: [UInt8]] = [0: [1, 2], 3: [2, 3], 6: [1, 3], 9: [1, 2], 12: [2, 3], 15: [1, 3, 5, 6]]
        #expect(Self.found(Self.state(extended), .bugLite) == nil && Self.found(Self.state(extended), .extendedRectangle) != nil)
        // Chaque chiffre deux fois par zone, et pourtant aucun remplissage : ce motif ne menace pas d'une seconde solution.
        let empty: [Int: [UInt8]] = [0: [1, 2], 1: [1, 2], 27: [1, 3], 28: [2, 3], 29: [1, 2], 54: [2, 3], 55: [1, 3], 56: [1, 2]]
        #expect(Self.lonely(empty.keys.sorted(), empty.sorted { $0.key < $1.key }.map { $0.value.map(Int.init) }) == (0, 0))
        #expect(Self.found(Self.state(empty.merging([56: [1, 2, 5, 6]]) { $1 }), .bugLite) == nil)
        // Type 4 avec deux paires différentes : le 3 est enfermé en L4C2 et L4C3, qui perdent leur AUTRE chiffre gardé.
        let row = [30, 31, 32, 33, 34, 35]
        #expect(t([28: [2, 3, 5, 6], 29: [1, 3, 7, 8]], remove: [(3, row)]) == Set(Self.at(2, 28) + Self.at(1, 29)))
        #expect(t([28: [2, 3, 5, 6], 29: [1, 3, 7, 8]], remove: [(3, Array(row.dropLast()))]) == nil)
        // Type 2 sur une case gardienne : le 1 est en plus en L4C2, et gardé en L4C3.
        #expect(t([28: [1, 2, 3], 29: [1, 3, 5, 6]]) == Set(Self.at(1, 29)))
        #expect(t([28: [2, 3, 7], 29: [1, 3, 5, 6]]) == nil)
        // Type 3 : 5 et 6 en plus, et une case de la ligne qui n'a que ceux-là.
        #expect(t([28: [2, 3, 5], 29: [1, 3, 6], 35: [5, 6]]) == Set([30, 31, 32, 33, 34].flatMap { Self.at(5, $0) + Self.at(6, $0) }))
        #expect(t([28: [2, 3, 5], 29: [1, 3, 6], 35: [4, 5, 6]]) == nil)
    }

    @Test func bugPlusNNeedsEachCondition() {
        // Une grille dont il ne reste que les six cases du BUG Lite ci-dessus.
        var values = [UInt8](repeating: 9, count: 81)
        func t(_ change: [Int: [UInt8]], uniqueness: Bool = true) -> Set<CandidateRef>? {
            var c = [UInt16](repeating: 0, count: 81)
            values = [UInt8](repeating: 9, count: 81)
            for (x, d) in Self.lite.merging(change, uniquingKeysWith: { $1 }) { c[x] = d.reduce(0) { $0 | Sudoku.bit($1) }; values[x] = 0 }
            return Self.found(CoachSolver(values: values, candidates: c, givens: Grid(), uniqueness: uniqueness), .bugPlusN)
        }
        #expect(t([29: [1, 3, 5, 6]]) == Set(Self.at(1, 29) + Self.at(3, 29)))
        #expect(t([29: [1, 3, 5, 6]], uniqueness: false) == nil)
        #expect(t([:]) == nil)
        #expect(t([29: [1, 3, 5]]) == nil) // une seule case à trois candidats : c'est BUG+1
        #expect(t([28: [1, 2, 3], 29: [1, 3, 5, 6]]) == Set(Self.at(1, 29)))
        #expect(t([28: [2, 3, 5, 6], 29: [1, 3, 7, 8]]) == Set(Self.at(2, 28) + Self.at(1, 29))) // le 3 n'a pas d'autre place
        #expect(t([28: [2, 3, 5], 29: [1, 3, 5], 0: [1, 4]]) == nil) // le 4 n'est qu'une fois
        #expect(t([28: [2, 3, 5], 29: [1, 3, 5], 30: [6, 7]]) == nil) // une septième case, hors du compte
        #expect(t([28: [2, 3, 5], 29: [1, 3, 5], 1: [3]]) == nil) // une case à un seul candidat
    }

    // MARK: - Sûreté

    /// Avec les mêmes chiffres gardés partout, `guardianResult(_:keep:)` et `guardianResult(_:_:)` concluent pareil. On compare
    /// deux fonctions : des candidats au hasard autour d'un rectangle suffisent, la grille n'a pas besoin d'une solution.
    @Test func sameConclusionsAsTheSharedRule() {
        var rng = SeededRandom(seed: 99), hits = [0, 0, 0, 0, 0]
        let r = [0, 3, 9, 12], mask = Sudoku.bit(1) | Sudoku.bit(2)
        for _ in 0..<3000 {
            var c = [UInt16](repeating: Sudoku.bit(8) | Sudoku.bit(9), count: 81)
            for x in 0..<81 { c[x] |= UInt16(truncatingIfNeeded: rng.next()) & (rng.next(below: 4) == 0 ? 0b1111111 : 0b1110000) }
            for x in Array(9..<18) where rng.nextBool() { c[x] = UInt16(truncatingIfNeeded: rng.next()) & 0b1110000 | Sudoku.bit(5) }
            for x in r { c[x] = mask | (rng.next(below: x < 9 ? 6 : 2) == 0 ? UInt16(truncatingIfNeeded: rng.next()) & 0b0110000 : 0) }
            let b = CoachBoard(CoachSolver(values: [UInt8](repeating: 0, count: 81), candidates: c, givens: Grid()))
            let mine = b.guardianResult(r, keep: { _ in mask }), one = (b.union(r) & ~mask).nonzeroBitCount == 1
            let theirs = b.guardianResult(r, mask, types: 1...2) ?? b.guardianResult(r, mask, types: 4...4) ?? (one ? nil : b.guardianResult(r, mask, types: 3...3))
            #expect(mine?.type == theirs?.type && mine.map { Set($0.eliminations) } == theirs.map { Set($0.eliminations) })
            if let mine { hits[mine.type] += 1 }
        }
        #expect(hits[1...].allSatisfy { $0 >= 20 }, "\(hits)")
    }

    /// Le motif affiché, relu sans le moteur : cases vides, compte des chiffres gardés dans les 27 zones, jumeau de chaque
    /// remplissage. `kept` : les candidats gardés de chaque case.
    static func checkMotif(_ s: CoachSolver, _ step: CoachStep) {
        let kept: [Int: [Int]]
        let loop = step.tactic == .uniqueLoop
        if loop {
            let p = Array(step.overview.path.dropLast()), digits = Set(step.overview.on.map(\.digit)).sorted().map(Int.init)
            #expect(step.overview.path.last == p[0] && Set(p).count == p.count && (6...14).contains(p.count) && digits.count == 2)
            for i in p.indices { let q = p[(i + 1) % p.count]; #expect(i % 2 == 0 ? p[i] / 9 == q / 9 : p[i] % 9 == q % 9) }
            kept = Dictionary(uniqueKeysWithValues: p.map { ($0, digits) })
        } else {
            // Le deuxième temps colorie tous les candidats gardés.
            let paint = step.beats[1].paint
            kept = Dictionary(grouping: paint.on + paint.off, by: \.cell).mapValues { $0.map { Int($0.digit) } }
            #expect(kept.values.allSatisfy { $0.count == 2 })
        }
        #expect(kept.keys.allSatisfy { s.values[$0] == 0 })
        if step.tactic == .bugPlusN { #expect(kept.count == s.values.filter { $0 == 0 }.count) }
        for u in 0..<27 {
            let here = kept.filter { zones($0.key).contains(u) }
            for d in 1...9 { #expect([0, 2].contains(here.values.filter { $0.contains(d) }.count)) }
        }
        let cells = kept.keys.sorted()
        if cells.count <= 16 {
            let n = lonely(cells, cells.map { kept[$0]! })
            #expect(n.alone == 0 && (step.tactic == .bugPlusN || n.all >= 2))
        }
    }

    /// Grilles depuis le début, puis parties en cours. Aucun retrait ne contredit la solution, et chaque image dit vrai.
    @Test func eliminationsAreTrueOnRealGrids() throws {
        var rng = SeededRandom(seed: 3_112), states = 0, hits: [Tactic: Int] = [:]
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
                        try CoachTests.check(step, s, solution)
                        Self.checkMotif(s, step)
                    }
                    guard let next = s.nextStep(upTo: turn == 0 ? .xyChain : .extendedRectangle) else { break }
                    s.apply(next)
                }
            }
        }
        #if DEBUG
        let grids = (extreme: 2, random: 15)
        #else
        let grids = (extreme: 20, random: 400)
        #endif
        for g in RectanglesTests.extreme.prefix(grids.extreme) {
            let p = try #require(Grid(string: g))
            try play(p, try #require(Solver.solve(p)), times: 10)
        }
        let hard = states
        for _ in 0..<grids.random {
            let (p, solution) = Generator.minimalPuzzle(rng: &rng)
            try play(p, solution, times: 4)
        }
        #if !DEBUG
        #expect(hard >= 500 && states - hard >= 1500)
        #expect(Self.tactics.allSatisfy { hits[$0, default: 0] > 0 }, "\(states) états, \(hits)")
        #endif
        print("Boucles : \(states) états, dont \(hard) de grilles extrêmes,", Self.tactics.map { "\($0) \(hits[$0, default: 0])" }.joined(separator: ", "))
    }
}

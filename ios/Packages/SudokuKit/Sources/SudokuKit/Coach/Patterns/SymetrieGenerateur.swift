/// Grilles pour les techniques de symétrie. Au hasard, une grille n'est presque jamais symétrique : il faut la construire.
/// Déterministe : même générateur aléatoire, même grille. `nil` : essai manqué, recommencer (c'est rapide).
public enum SymmetricPuzzles {
    public typealias Puzzle = (puzzle: Grid, solution: Grid)

    /// Les groupes de cases qui se répondent, dans l'ordre de leur première case.
    public static func orbits(_ s: GridSymmetry) -> [[Int]] {
        let t = s.image
        var seen = [Bool](repeating: false, count: 81), out: [[Int]] = []
        for c in 0..<81 where !seen[c] {
            var o: [Int] = [], x = c
            while !seen[x] { seen[x] = true; o.append(x); x = t[x] }
            out.append(o)
        }
        return out
    }

    /// Les partenaires au hasard, avec le bon nombre de chiffres qui vont avec eux-mêmes. Indice 0 inutilisé.
    static func partners(_ s: GridSymmetry, rng: inout SeededRandom) -> [UInt8] {
        var d = Array(UInt8(1)...9), p = Array(UInt8(0)...9)
        rng.shuffle(&d)
        let cycle = s == .quarterTurn ? 4 : 2
        for start in stride(from: 0, to: 9 - s.selfPaired, by: cycle) {
            for i in 0..<cycle { p[Int(d[start + i])] = d[start + (i + 1) % cycle] }
        }
        return p
    }

    /// Une grille remplie symétrique, au hasard : à chaque essai, on remplit d'un coup toutes les cases qui se répondent.
    public static func solution(_ s: GridSymmetry, rng: inout SeededRandom) -> Grid? {
        let p = partners(s, rng: &rng), all = orbits(s)
        var v = [UInt8](repeating: 0, count: 81), nodes = 0
        func free(_ c: Int) -> UInt16 { Sudoku.peers[c].reduce(Sudoku.allDigits) { v[$1] == 0 ? $0 : $0 & ~Sudoku.bit(v[$1]) } }
        func fill(_ o: [Int], _ d: UInt8) -> Bool {
            var e = d
            for c in o {
                guard free(c) & Sudoku.bit(e) != 0 else { return false }
                v[c] = e
                e = p[Int(e)]
            }
            return e == d // de retour à la première case
        }
        func search() -> Bool {
            nodes += 1
            guard nodes < 3000 else { return false }
            var best: [Int]?, fewest = 10
            for o in all where v[o[0]] == 0 {
                let n = free(o[0]).nonzeroBitCount
                if n < fewest { fewest = n; best = o }
            }
            guard let o = best else { return true }
            var digits = Sudoku.digits(free(o[0]))
            rng.shuffle(&digits)
            for d in digits {
                if fill(o, d), search() { return true }
                for c in o { v[c] = 0 }
            }
            return false
        }
        return search() ? Grid(cells: v) : nil
    }

    /// Départs symétriques, solution unique : on part d'une solution symétrique et l'on retire des groupes entiers, tant que
    /// la solution reste unique. Aucun groupe ne peut plus être retiré à la fin.
    public static func symmetric(_ s: GridSymmetry, rng: inout SeededRandom) -> Puzzle? {
        guard let solution = solution(s, rng: &rng) else { return nil }
        return (dig(solution, solution, orbits(s), rng: &rng), solution)
    }

    private static func dig(_ puzzle: Grid, _ solution: Grid, _ groups: [[Int]], rng: inout SeededRandom) -> Grid {
        var puzzle = puzzle, order = groups
        rng.shuffle(&order)
        for o in order where o.contains(where: { puzzle[$0] != 0 }) {
            let before = puzzle
            for c in o { puzzle[c] = 0 }
            if !Solver.hasUniqueSolution(puzzle) { puzzle = before }
        }
        return puzzle
    }

    /// Presque symétriques, solution symétrique : un seul indice de trop, juste. Ni `gurthSymmetry` ni `antiGurth` ne doivent
    /// conclure.
    public static func withExtraClue(_ s: GridSymmetry, rng: inout SeededRandom) -> Puzzle? {
        guard var (puzzle, solution) = symmetric(s, rng: &rng) else { return nil }
        let t = s.image, free = (0..<81).filter { puzzle[$0] == 0 && t[$0] != $0 }
        guard !free.isEmpty else { return nil }
        let c = free[rng.next(below: free.count)]
        puzzle[c] = solution[c]
        return (puzzle, solution)
    }

    /// Presque symétriques, solution NON symétrique : départs symétriques qui laissent plusieurs solutions, plus un indice seul
    /// qui en choisit une que le mouvement ne garde pas. C'est le terrain de `antiGurth`.
    public static func broken(_ s: GridSymmetry, rng: inout SeededRandom) -> Puzzle? {
        guard let (full, base) = symmetric(s, rng: &rng) else { return nil }
        var puzzle = full, groups = orbits(s).filter { $0.count > 1 && full[$0[0]] != 0 }
        rng.shuffle(&groups)
        for o in groups.prefix(1) { for c in o { puzzle[c] = 0 } }
        guard var found = Solver.solutions(puzzle, limit: 40), found.count > 1 else { return nil }
        rng.shuffle(&found)
        let t = s.image
        for solution in found where s.partners(solution.cells) == nil {
            var cells = (0..<81).filter { puzzle[$0] == 0 && t[$0] != $0 && solution[$0] != base[$0] }
            rng.shuffle(&cells)
            for c in cells {
                var one = puzzle
                one[c] = solution[c]
                if Solver.hasUniqueSolution(one) { return (one, solution) }
            }
        }
        return nil
    }

    /// Presque symétriques, avec des partenaires qu'aucune grille remplie n'admet (`p` a trop ou trop peu de chiffres qui vont
    /// avec eux-mêmes) : le cas 1 de `antiGurth`. On ajoute des groupes tant que la grille a une solution, puis un indice seul.
    public static func impossible(_ s: GridSymmetry, partners p: [UInt8], rng: inout SeededRandom) -> Puzzle? {
        var puzzle = Grid(), groups = orbits(s)
        rng.shuffle(&groups)
        for o in groups {
            var digits = Array(UInt8(1)...9)
            rng.shuffle(&digits)
            for d in digits {
                var one = puzzle, e = d
                for c in o { one[c] = e; e = p[Int(e)] }
                guard e == d, o.allSatisfy({ c in Sudoku.peers[c].allSatisfy { one[$0] != one[c] } }), Solver.solutions(one, limit: 1, maxNodes: 3000)?.count == 1 else { continue }
                puzzle = one
                break
            }
        }
        guard let found = Solver.solutions(puzzle, limit: 60, maxNodes: 50_000), found.count > 1 else { return nil }
        let t = s.image
        for solution in found {
            for c in 0..<81 where puzzle[c] == 0 && t[c] != c && puzzle[t[c]] == 0 {
                var one = puzzle
                one[c] = solution[c]
                guard Solver.hasUniqueSolution(one) else { continue }
                return (dig(one, solution, groups.filter { !$0.contains(c) }, rng: &rng), solution)
            }
        }
        return nil
    }

    // MARK: - Deux indices dans une bande

    /// Les 24 bandes que deux indices suffisent à fixer : 1 en L1C9, 2 en L3C3, les autres chiffres nommés dans l'ordre où on les
    /// rencontre. Recalculées par `SymetrieTests.everyBandWithTwoClues`.
    static let coveredBands: [String] = [
        "345267891891345672672891453", "345267891891354762762819453", "345267891891435762762981534", "345267891891453672672918534",
        "345267891981345762672981543", "345267891981354672762918543", "345267891981435672762891354", "345267891981453762672819354",
        "345627891891345762762891534", "345627891891435672672981453", "345627891891534762762189453", "345627891891543672672198534",
        "345627891981345672762981354", "345627891981435762672891543", "345627891981534672762198543", "345627891981543762672189354",
        "345672891891354762762819534", "345672891891453672672918453", "345672891891534672672189534", "345672891891543762762198453",
        "345672891981354672762918354", "345672891981453762672819543", "345672891981534762672198354", "345672891981543672762189543",
    ]

    /// Une grille où une bande n'a que deux départs : une de ces bandes, une fin de grille au hasard, puis on retire des indices
    /// ailleurs. `GridTransform` mélange le tout : la règle ne dépend pas de la place des lignes.
    public static func clueCover(rng: inout SeededRandom) -> Puzzle? {
        let band = coveredBands[rng.next(below: coveredBands.count)]
        var v = band.utf8.map { $0 - 48 } + [UInt8](repeating: 0, count: 54), nodes = 0
        func search() -> Bool {
            nodes += 1
            guard nodes < 3000 else { return false }
            var best = -1, mask = UInt16(0)
            for c in 27..<81 where v[c] == 0 {
                let m = Sudoku.peers[c].reduce(Sudoku.allDigits) { v[$1] == 0 ? $0 : $0 & ~Sudoku.bit(v[$1]) }
                if best < 0 || m.nonzeroBitCount < mask.nonzeroBitCount { best = c; mask = m }
            }
            guard best >= 0 else { return true }
            var digits = Sudoku.digits(mask)
            rng.shuffle(&digits)
            for d in digits { v[best] = d; if search() { return true } }
            v[best] = 0
            return false
        }
        guard search() else { return nil }
        let move = GridTransform(rng: &rng), solution = Grid(cells: v)
        var puzzle = solution
        for c in 0..<27 where c != 8 && c != 20 { puzzle[c] = 0 }
        guard Solver.hasUniqueSolution(puzzle) else { return nil }
        puzzle = dig(puzzle, solution, (27..<81).map { [$0] }, rng: &rng)
        return (move.apply(puzzle), move.apply(solution))
    }

    // MARK: - Variantes

    /// Une autre grille de même logique qui garde le mouvement s. `GridTransform` ne convient pas : il déplace les lignes sans
    /// tenir compte de s, et la symétrie ne se voit plus. Ici l'ordre des colonnes suit celui des lignes pour une diagonale ;
    /// pour le demi-tour, deux lignes qui se répondent bougent ensemble ; pour le quart de tour, les deux à la fois.
    public static func variant(_ grid: Grid, _ s: GridSymmetry, rng: inout SeededRandom) -> Grid {
        var digits = Array(UInt8(1)...9)
        rng.shuffle(&digits)
        /// Bandes et lignes au hasard, libres.
        func anyOrder() -> [Int] {
            var bands = [0, 1, 2]
            rng.shuffle(&bands)
            return bands.flatMap { b in
                var inner = [0, 1, 2]
                rng.shuffle(&inner)
                return inner.map { b * 3 + $0 }
            }
        }
        /// Ordre où la place 8 - i reçoit la ligne opposée à celle de la place i.
        func centredOrder() -> [Int] {
            var top = [0, 1, 2]
            rng.shuffle(&top)
            if rng.nextBool() { top = top.map { 8 - $0 } }
            let middle = rng.nextBool() ? 3 : 5
            return top + [middle, 4, 8 - middle] + top.reversed().map { 8 - $0 }
        }
        let rows = s == .halfTurn || s == .quarterTurn ? centredOrder() : anyOrder()
        let columns: [Int] = switch s {
        case .halfTurn: centredOrder()
        case .diagonal, .quarterTurn: rows
        case .antidiagonal: (0..<9).map { 8 - rows[8 - $0] }
        }
        var out = Grid()
        for r in 0..<9 { for c in 0..<9 {
            let v = grid[rows[r] * 9 + columns[c]]
            out[r * 9 + c] = v == 0 ? 0 : digits[Int(v) - 1]
        } }
        return out
    }
}

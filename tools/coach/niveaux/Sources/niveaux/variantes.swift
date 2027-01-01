import SudokuKit

/// Une présentation de la grille, avec le chemin du retour.
struct View {
    var cell = [Int](repeating: 0, count: 81) // case d'origine -> case affichée
    var digit = [UInt8](repeating: 0, count: 10)

    init(rng: inout SeededRandom) {
        func lines() -> [Int] {
            var bands = [0, 1, 2]; rng.shuffle(&bands)
            return bands.flatMap { b in var i = [0, 1, 2]; rng.shuffle(&i); return i.map { b * 3 + $0 } }
        }
        let r = lines(), c = lines(), t = rng.nextBool()
        var d: [UInt8] = Array(1...9); rng.shuffle(&d)
        digit = [0] + d
        for i in 0..<81 { let a = r[i / 9], b = c[i % 9]; cell[i] = t ? b * 9 + a : a * 9 + b }
    }

    func grid(_ g: [UInt8]) -> [UInt8] { var o = g; for i in 0..<81 { o[cell[i]] = digit[Int(g[i])] }; return o }
    func cand(_ m: [UInt16]) -> [UInt16] {
        var o = m
        for i in 0..<81 { o[cell[i]] = Sudoku.digits(m[i]).reduce(0) { $0 | Sudoku.bit(digit[Int($1)]) } }
        return o
    }
    /// Empreinte d'un coup ramenée à la grille d'origine.
    func origin(_ s: CoachStep) -> Set<Int> {
        let back = Dictionary(uniqueKeysWithValues: cell.enumerated().map { ($1, $0) })
        func key(_ c: Int, _ d: UInt8) -> Int { back[c]! * 10 + digit.firstIndex(of: d)! }
        return Set(s.placements.map { 1000 + key($0.cell, $0.digit) } + s.eliminations.map { key($0.cell, $0.digit) })
    }
}

/// Écart de note sur `n` variantes, sans puis avec la forme canonique.
func variantes(_ a: [String]) {
    let n = Int(a[3])!
    var rng = SeededRandom(seed: 42)
    for (label, g) in readGrids(a[2]) {
        let sol = Solver.solve(g)!
        let ref = PuzzleRating(g, solution: sol)!
        var raw: [Int] = [], canon: Set<Int> = [ref.tenths], hard: Set<String> = []
        for _ in 0..<n {
            let v = View(rng: &rng)
            let p = Grid(cells: v.grid(g.cells)), s = Grid(cells: v.grid(sol.cells))
            let b = PuzzleRating(PuzzleProfile(asPresented: p, solution: s))!
            raw.append(b.tenths); hard.insert(b.hardest?.rawValue ?? "-")
            canon.insert(PuzzleRating(p, solution: s)!.tenths)
        }
        print(label, ref.tenths, raw.min()!, raw.max()!, canon.count, hard.count, raw.map(String.init).joined(separator: ","), separator: ";")
    }
}

/// À chaque état sans chiffre évident : combien de coups différents le Coach propose-t-il sous 12 présentations ?
/// C'est un minimum : il peut en exister d'autres, plus durs, qu'il ne cite pas.
func choix(_ a: [String]) {
    var rng = SeededRandom(seed: 7)
    for (label, g) in readGrids(a[2]) {
        let sol = Solver.solve(g)!
        var out: [String] = []
        for s in Coach.explain(g, solution: sol, uniqueness: false)!.steps where s.isKey {
            var seen: Set<Set<Int>> = [], t: Set<String> = []
            for _ in 0..<12 {
                let v = View(rng: &rng)
                let b = CoachSolver(values: v.grid(s.values), candidates: v.cand(s.candidates), givens: nil, uniqueness: false)
                let m = b.nextStep(solution: Grid(cells: v.grid(sol.cells)))!
                seen.insert(v.origin(m)); t.insert(m.tactic.rawValue)
            }
            out.append("\(s.tactic!.rawValue):\(seen.count):\(t.count)")
        }
        print(label, out.joined(separator: ","), separator: ";")
    }
}

func noter(_ a: [String]) {
    for (label, g) in readGrids(a[2]) {
        guard let sol = Solver.solve(g), let r = PuzzleRating(g, solution: sol) else { print(label, "sans note", separator: ";"); continue }
        print(label, r.tenths, r.hardest?.rawValue ?? "-", r.passages, r.passagesAtLevel, (r.effort * 10).rounded() / 10, r.usesLastResort, g.clueCount, g.string, separator: ";")
    }
}

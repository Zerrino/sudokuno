/// Le déroulé d'une grille tel que le Coach le joue, réduit à ce qui fait sa difficulté : les tours de chiffres
/// faciles et les passages difficiles entre eux. Lecture seule : n'influence ni les codes, ni `Grader`, ni le score.
public struct PuzzleProfile: Sendable {
    /// Un tour : tous les chiffres qu'on peut poser d'un coup avec le genre de singleton le plus simple présent.
    public struct Round: Sendable {
        public enum Kind: Int, Sendable { case box, line, naked }
        public let kind: Kind
        /// Chiffres posés à ce tour.
        public let placed: Int
        /// Tous les chiffres trouvables à ce moment-là, tous genres de singletons confondus.
        public let options: Int
        /// Cases vides au début du tour.
        public let empty: Int
    }

    /// Un passage difficile : plus aucun chiffre évident, jusqu'au prochain chiffre trouvé.
    public struct Passage: Sendable {
        public let tactics: [Tactic]
        /// Temps d'explication, tous coups du passage.
        public let beats: Int
        public let empty: Int
        public var hardest: Tactic { tactics.max()! }
    }

    public let givens: Int
    public let rounds: [Round]
    public let passages: [Passage]
    /// Chiffres que le Coach n'a pas su déduire (jamais vu à ce jour).
    public let reveals: Int

    public var hardest: Tactic? { passages.map(\.hardest).max() }

    init(givens: Int, rounds: [Round], passages: [Passage], reveals: Int) {
        (self.givens, self.rounds, self.passages, self.reveals) = (givens, rounds, passages, reveals)
    }

    /// `solution` : la seule solution de `puzzle`. Sans les techniques d'unicité : la grille doit se résoudre sans elles.
    public init(_ puzzle: Grid, solution: Grid) {
        let (grid, solution) = PuzzleCanon.canonical(puzzle, solution: solution)
        self.init(asPresented: grid, solution: solution)
    }

    /// Sans passer par la forme canonique : pour mesurer ce que la présentation change.
    public init(asPresented grid: Grid, solution: Grid) {
        var solver = CoachSolver(grid, uniqueness: false)
        var rounds: [Round] = []
        var passages: [Passage] = []
        var tactics: [Tactic] = []
        var beats = 0, passageEmpty = 0, reveals = 0
        while !solver.isSolved {
            let empty = solver.values.reduce(0) { $0 + ($1 == 0 ? 1 : 0) }
            let s = Self.singles(solver)
            if let kind = s.easiest {
                if !tactics.isEmpty {
                    passages.append(Passage(tactics: tactics, beats: beats, empty: passageEmpty))
                    tactics = []; beats = 0
                }
                let now = s.found.filter { $0.kind == kind }
                rounds.append(Round(kind: kind, placed: now.count, options: s.found.count, empty: empty))
                for f in now { solver.place(f.cell, f.digit) }
            } else if let step = solver.nextStep(solution: solution) {
                if tactics.isEmpty { passageEmpty = empty }
                tactics.append(step.tactic)
                beats += step.beats.count
                solver.apply(step)
            } else {
                let cell = solver.mostConstrainedCell()
                reveals += 1
                solver.place(cell, solution[cell])
            }
        }
        // Un passage qui pose lui-même le dernier chiffre.
        if !tactics.isEmpty { passages.append(Passage(tactics: tactics, beats: beats, empty: passageEmpty)) }
        givens = grid.clueCount
        self.rounds = rounds
        self.passages = passages
        self.reveals = reveals
    }

    /// Nombre de cases qu'on peut remplir tout de suite avec un singleton.
    public static func singleCount(_ s: CoachSolver) -> Int { singles(s).found.count }

    /// Chaque case qu'on peut remplir tout de suite, avec la façon la plus simple de la trouver.
    static func singles(_ s: CoachSolver) -> (found: [(cell: Int, digit: UInt8, kind: Round.Kind)], easiest: Round.Kind?) {
        var kinds = [Round.Kind?](repeating: nil, count: 81)
        var digits = [UInt8](repeating: 0, count: 81)
        func note(_ cell: Int, _ digit: UInt8, _ kind: Round.Kind) {
            if let k = kinds[cell], k.rawValue <= kind.rawValue { return }
            kinds[cell] = kind; digits[cell] = digit
        }
        for u in 0..<27 {
            var once: UInt16 = 0, twice: UInt16 = 0, empty = 0
            for c in Sudoku.units[u] where s.values[c] == 0 {
                twice |= once & s.candidates[c]
                once |= s.candidates[c]
                empty += 1
            }
            once &= ~twice
            guard once != 0 else { continue }
            for c in Sudoku.units[u] where s.values[c] == 0 {
                let m = s.candidates[c] & once
                // Dernière case libre d'une unité : aussi simple qu'une recherche dans un bloc.
                if m.nonzeroBitCount == 1 { note(c, UInt8(m.trailingZeroBitCount + 1), u >= 18 || empty == 1 ? .box : .line) }
            }
        }
        for c in 0..<81 where s.values[c] == 0 && s.candidates[c].nonzeroBitCount == 1 {
            note(c, UInt8(s.candidates[c].trailingZeroBitCount + 1), .naked)
        }
        var found: [(cell: Int, digit: UInt8, kind: Round.Kind)] = []
        var easiest: Round.Kind?
        for c in 0..<81 {
            guard let k = kinds[c] else { continue }
            found.append((c, digits[c], k))
            if easiest.map({ k.rawValue < $0.rawValue }) ?? true { easiest = k }
        }
        return (found, easiest)
    }
}

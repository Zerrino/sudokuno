import Foundation
import SudokuKit

/// Niveau et note d'une grille, calculés avec `PuzzleRating`. Pour les grilles créées (code `C`), et pour dire où une
/// ancienne partie se placerait aujourd'hui. Long en Légende : à calculer hors du fil de l'écran.
nonisolated struct RatedLevel: Hashable, Sendable {
    let level: Level
    /// Note en dixièmes (34 = « 3,4 »). `nil` : une des grilles célèbres, ou une grille que le Coach ne déduit pas.
    let tenths: Int?
    /// Technique la plus dure. `nil` avec une note : la grille se fait sans notes.
    let hardest: Tactic?

    /// `solution` doit être la seule solution de `grid`.
    init(_ grid: Grid, solution: Grid) {
        if Legends.find(grid) != nil {
            (level, tenths, hardest) = (.legende, nil, nil)
        } else if let r = PuzzleRating(grid, solution: solution) {
            (level, tenths, hardest) = (r.level, r.tenths, r.hardest)
        } else {
            (level, tenths, hardest) = (Grader.grade(grid), nil, nil)
        }
    }

    /// Niveau d'une grille sans solution connue. `nil` : pas de solution unique.
    static func of(_ grid: Grid) async -> RatedLevel? {
        await Task.detached(priority: .utility) {
            guard let solutions = Solver.solutions(grid, limit: 2), solutions.count == 1 else { return nil }
            return RatedLevel(grid, solution: solutions[0])
        }.value
    }
}

/// Une grille prête à jouer, avec sa note quand elle est connue.
nonisolated struct RatedPuzzle: Sendable {
    let puzzle: Puzzle
    let rating: Int?

    init(_ puzzle: Puzzle, rating: Int? = nil) {
        self.puzzle = puzzle
        self.rating = rating ?? puzzle.rating
    }

    /// Un code `B` dont la note n'est pas confirmée devient ici une grille créée (`PuzzleFactory.make`). Une grille créée prend
    /// le niveau de sa note : le même que dans le bac à sable et Mes grilles. Hors du fil de l'écran.
    static func make(_ code: PuzzleCode) -> RatedPuzzle {
        let puzzle = PuzzleFactory.make(code)
        guard case .custom(let grid) = puzzle.code else { return RatedPuzzle(puzzle) }
        let rated = RatedLevel(grid, solution: puzzle.solution)
        return RatedPuzzle(Puzzle(code: puzzle.code, level: rated.level, givens: grid, solution: puzzle.solution), rating: rated.tenths)
    }
}

extension PuzzleCode {
    /// Clé d'une grille dans l'état de l'app. Une même grille peut avoir un code `C` et un code `B` (ou plusieurs `B`) : tous
    /// donnent la même clé, celle du code `C`, déjà utilisée par les anciennes sauvegardes.
    var gridKey: String { grid.map { PuzzleCode.custom($0).string } ?? string }

    /// Même grille, quel que soit le code. À utiliser partout à la place de `==` pour « déjà jouée » ou « en cours ».
    func isSameGrid(as other: PuzzleCode) -> Bool {
        guard let grid, let theirs = other.grid else { return self == other }
        return grid == theirs
    }
}

extension Scoring {
    /// Le niveau à donner au calcul du score : il ne sert qu'à chercher plus loin en `.legende`. Une grille créée qui bloque
    /// `LogicalSolver` garde cette recherche même si sa note la place plus bas, sinon ses chiffres compteraient comme de la chance.
    nonisolated static func searchLevel(code: PuzzleCode, level: Level, givens: Grid) -> Level {
        guard case .custom = code, level != .legende, Grader.grade(givens) == .legende else { return level }
        return .legende
    }
}

enum RatingText {
    /// 34 → « 3,4 », avec le séparateur de la langue de l'app.
    static func number(_ tenths: Int) -> String {
        (Double(tenths) / 10).formatted(.number.precision(.fractionLength(1)).locale(L10n.locale))
    }

    /// Ce que veut dire la note : trois phrases, reprises de `docs/coach/niveaux.md`.
    static var explanation: String {
        L("La technique la plus dure dont tu as besoin donne le niveau. Plus il y a de passages difficiles, plus la note monte dans ce niveau. Elle monte aussi quand il y a peu de chiffres trouvables en même temps.")
    }
}

extension Level {
    /// « Difficile 3,4 » ; le nom seul sans note (anciennes parties, Légende, grille du jour).
    func label(_ rating: Int?) -> String { rating.map { name + " " + RatingText.number($0) } ?? name }
}

extension Tactic {
    /// Niveau d'une grille dont cette technique est la plus dure : celui qu'annonce l'accueil. `Tactic.level` suit encore
    /// l'ancien découpage (paires en Moyen). Un singleton nu suffit à faire passer une grille en Moyen.
    var gridLevel: Level { self == .nakedSingle ? .moyen : Level(rawValue: PuzzleRating.levelNumber(self) - 1)! }
}

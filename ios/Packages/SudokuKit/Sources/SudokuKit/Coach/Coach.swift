/// Une étape du Coach : l'état de la grille AVANT le coup, puis le coup et son explication.
public struct CoachedStep: Sendable {
    public let values: [UInt8]
    public let candidates: [UInt16]
    /// `nil` : aucune technique ne s'applique, on pose un chiffre de la solution (`reveal`). Jamais vu à ce jour.
    public let step: CoachStep?
    public let reveal: Placement?

    public var tactic: Tactic? { step?.tactic }
    public var placements: [Placement] { step?.placements ?? reveal.map { [$0] } ?? [] }
    public var eliminations: [CandidateRef] { step?.eliminations ?? [] }
    /// Un coup qui demande plus qu'un singleton : c'est là que la grille se joue.
    public var isKey: Bool { tactic.map { !$0.isPlacement } ?? true }
}

/// Résolution complète expliquée par le Coach.
public struct CoachedSolution: Sendable {
    public let steps: [CoachedStep]
    /// Techniques utilisées, de la plus simple à la plus difficile, avec leur nombre de coups.
    public let tactics: [(tactic: Tactic, count: Int)]
    public let reveals: Int
}

public enum Coach {
    /// Explique la résolution de `grid`, la technique la plus simple d'abord. `solution` doit être sa seule solution.
    /// `nil` si la grille contredit la solution, ou si `onStep` a demandé l'arrêt (en rendant `false`).
    public static func explain(_ grid: Grid, solution: Grid, uniqueness: Bool = true,
                               onStep: ((CoachedStep) -> Bool)? = nil) -> CoachedSolution? {
        guard (0..<81).allSatisfy({ grid[$0] == 0 || grid[$0] == solution[$0] }) else { return nil }
        var solver = CoachSolver(grid, uniqueness: uniqueness)
        var steps: [CoachedStep] = []
        var counts: [Tactic: Int] = [:]
        var reveals = 0
        while !solver.isSolved {
            let next: CoachedStep
            if let step = solver.nextStep(solution: solution) {
                next = CoachedStep(values: solver.values, candidates: solver.candidates, step: step, reveal: nil)
                counts[step.tactic, default: 0] += 1
                solver.apply(step)
            } else {
                let cell = (0..<81).filter { solver.values[$0] == 0 }.min { solver.candidates[$0].nonzeroBitCount < solver.candidates[$1].nonzeroBitCount }!
                next = CoachedStep(values: solver.values, candidates: solver.candidates, step: nil, reveal: Placement(cell: cell, digit: solution[cell]))
                reveals += 1
                solver.place(cell, solution[cell])
            }
            steps.append(next)
            if let onStep, !onStep(next) { return nil }
        }
        return CoachedSolution(steps: steps, tactics: Tactic.allCases.compactMap { t in counts[t].map { (t, $0) } }, reveals: reveals)
    }
}

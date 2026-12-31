/// La fiche d'une technique : de quoi l'apprendre sans attendre qu'elle se présente dans une partie.
/// Les textes viennent de `tools/coach/` (voir `tools/coach/fiches.py`, qui écrit `TacticGuides.swift`).
public struct TacticGuide: Sendable {
    /// L'idée, en une phrase.
    public let idea: Say
    /// À quel moment y penser.
    public let whenToLook: Say
    /// Comment la repérer, geste par geste.
    public let spotting: [Say]
    public let why: Say
    /// L'erreur courante.
    public let trap: Say
    public let example: CoachExample?
}

/// Une vraie grille où la technique s'applique. Seul l'état est enregistré : le coup et son explication sont recalculés par
/// le moteur, ils suivent donc ses phrases et ses images.
public struct CoachExample: Sendable {
    public let givens: Grid
    public let values: [UInt8]
    public let candidates: [UInt16]

    /// `candidates` : deux signes par case en base 32 (bit 0 = chiffre 1).
    init(givens: String, values: String, candidates: String) {
        self.givens = Grid(string: givens)!
        self.values = Grid(string: values)!.cells
        let signs = candidates.unicodeScalars.map { UInt16($0.value >= 97 ? $0.value - 87 : $0.value - 48) }
        self.candidates = (0..<81).map { signs[$0 * 2] << 5 | signs[$0 * 2 + 1] }
    }

    /// Le coup de cette technique dans cet état, avec la solution de la grille. Peut prendre un instant : hors de l'écran.
    public func step(_ tactic: Tactic) -> (step: CoachedStep, solution: Grid)? {
        guard let found = Solver.solutions(givens, limit: 2), found.count == 1, let solution = found.first,
              let step = CoachSolver(values: values, candidates: candidates, givens: givens).step(using: tactic, solution: solution) else { return nil }
        return (CoachedStep(values: values, candidates: candidates, step: step, reveal: nil), solution)
    }
}

extension Tactic {
    /// `nil` : technique ajoutée au moteur avant sa fiche (un test le signale).
    public var guide: TacticGuide? { TacticGuide.written(self) }
}

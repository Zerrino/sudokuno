/// Un indice, présenté au joueur en 3 étapes :
/// 1. la zone (`region`) et la technique ; 2. la case et le motif (`cell`, `focus`) ; 3. le coup appliqué.
public struct Hint: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        /// Un chiffre placé par le joueur est faux : l'étape 3 l'efface.
        case mistake
        /// Les notes d'une case vide ne contiennent pas le chiffre de la solution : l'étape 3 l'ajoute aux notes.
        case noteMistake
        /// Un chiffre peut être placé logiquement.
        case placement
        /// Aucune de nos techniques ne trouve de coup : on révèle une case.
        case revelation
    }

    public let kind: Kind
    public let cell: Int
    public let digit: UInt8
    /// Technique qui permet de placer le chiffre.
    public let technique: Tactic?
    /// Technique d'élimination la plus difficile utilisée avant (ex. une paire), s'il y en a une.
    public let supportingTechnique: Tactic?
    public let region: [Int]
    public let focus: [Int]
}

public enum HintEngine {

    /// Calcule un indice à partir de l'état ACTUEL de la grille du joueur, sans tenir compte de ses notes
    /// (équivaut à `hint(values:notes:solution:)` avec des notes vides).
    public static func hint(values: [UInt8], givens: Grid? = nil, solution: Grid, uniqueness: Bool = true) -> Hint? {
        hint(values: values, notes: [UInt16](repeating: 0, count: 81), givens: givens, solution: solution, uniqueness: uniqueness)
    }

    /// Calcule un indice à partir de l'état ACTUEL de la grille et des notes du joueur.
    /// `notes[i]` : masque des chiffres notés dans la case i (`Sudoku.bit(d)` = `1 << (d - 1)`, chiffre 1 = bit 0).
    /// Priorité : 1) chiffre faux posé ; 2) première case vide (0…80) dont les notes, non vides, n'ont pas le chiffre
    /// de la solution ; 3) placement logique ; 4) révélation.
    /// Le placement vient du moteur du Coach (`uniqueness` : techniques qui supposent une solution unique).
    /// `givens` : chiffres de départ. Sans eux, les techniques qui en dépendent (symétries, rectangles évitables…) ne sortent pas.
    public static func hint(values: [UInt8], notes: [UInt16], givens: Grid? = nil, solution: Grid, uniqueness: Bool = true) -> Hint? {
        if let wrong = (0..<81).first(where: { values[$0] != 0 && values[$0] != solution[$0] }) {
            return Hint(kind: .mistake, cell: wrong, digit: solution[wrong], technique: nil, supportingTechnique: nil,
                        region: Sudoku.units[18 + Sudoku.box(wrong)], focus: [wrong])
        }
        guard values.contains(0) else { return nil }

        if let bad = (0..<81).first(where: { i in
            values[i] == 0 && i < notes.count && notes[i] != 0 && notes[i] & Sudoku.bit(solution[i]) == 0
        }) {
            return Hint(kind: .noteMistake, cell: bad, digit: solution[bad], technique: nil, supportingTechnique: nil,
                        region: Sudoku.units[18 + Sudoku.box(bad)], focus: [bad])
        }

        var solver = CoachSolver(values: values, givens: givens, uniqueness: uniqueness)
        var supporting: Tactic?
        while let step = solver.nextStep() {
            if let p = step.placements.first {
                // Une seule unité en jeu : c'est elle qu'on montre. Sinon, le bloc de la case.
                let units = step.overview.units
                let region = Sudoku.units[units.count == 1 ? units[0] : 18 + Sudoku.box(p.cell)]
                return Hint(kind: .placement, cell: p.cell, digit: p.digit, technique: step.tactic,
                            supportingTechnique: supporting, region: region, focus: step.overview.cells)
            }
            supporting = max(supporting ?? step.tactic, step.tactic)
            solver.apply(step)
        }

        // Bloqué : on révèle la case vide la plus contrainte.
        let cell = solver.mostConstrainedCell()
        return Hint(kind: .revelation, cell: cell, digit: solution[cell], technique: nil, supportingTechnique: nil,
                    region: Sudoku.units[18 + Sudoku.box(cell)], focus: [cell])
    }
}

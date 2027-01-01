/// Transformation d'une grille de la banque avant de la donner au joueur : chiffres, lignes, colonnes, transposition.
/// Comme `GridTransform` (figé), mais le motif des chiffres donnés reste symétrique par demi-tour s'il l'était :
/// les lignes 1 à 3 et 7 à 9 bougent en miroir. 1 152 présentations × 362 880 numérotations.
public struct PuzzleVariant: Sendable {
    let digitMap: [UInt8]
    let rows: [Int]
    let cols: [Int]
    let transpose: Bool

    public init(rng: inout SeededRandom) {
        var digits: [UInt8] = Array(1...9)
        rng.shuffle(&digits)
        digitMap = [0] + digits
        func lines() -> [Int] {
            var outer = [0, 1, 2]
            rng.shuffle(&outer)
            var order = outer + (rng.nextBool() ? [3, 4, 5] : [5, 4, 3]) + outer.reversed().map { 8 - $0 }
            if rng.nextBool() { order = order.map { 8 - $0 } }
            return order
        }
        rows = lines()
        cols = lines()
        transpose = rng.nextBool()
    }

    public func apply(_ grid: Grid) -> Grid {
        var out = Grid()
        for r in 0..<9 {
            for c in 0..<9 {
                let v = digitMap[Int(grid[rows[r] * 9 + cols[c]])]
                out[transpose ? c * 9 + r : r * 9 + c] = v
            }
        }
        return out
    }
}

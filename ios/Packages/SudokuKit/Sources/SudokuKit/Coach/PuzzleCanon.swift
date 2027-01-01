/// Forme canonique d'une grille : deux grilles qui ne diffèrent que par les chiffres, l'ordre des lignes et des colonnes
/// (dans leur bande, et bandes entre elles) ou une transposition ont la même. La note est calculée sur cette forme :
/// toutes les variantes d'une grille reçoivent donc exactement la même note.
public enum PuzzleCanon {
    /// `solution` : la seule solution de `puzzle`. Parmi toutes les présentations, on garde celle dont la solution est la
    /// plus petite dans l'ordre de lecture ; en cas d'égalité (solution symétrique), celle dont la grille est la plus petite.
    public static func canonical(_ puzzle: Grid, solution: Grid) -> (puzzle: Grid, solution: Grid) {
        var best = [UInt8](repeating: 9, count: 81)
        var bestPuzzle: [UInt8]?
        var candidate = best
        var rows = [Int](repeating: 0, count: 9)
        var map = [UInt8](repeating: 0, count: 10)
        for transposed in [false, true] {
            // `at(r, c)` : indice dans la grille d'origine.
            func at(_ r: Int, _ c: Int) -> Int { transposed ? c * 9 + r : r * 9 + c }
            for cols in columnOrders {
                for top in 0..<9 {
                    for c in 0..<9 { map[Int(solution[at(top, cols[c])])] = UInt8(c + 1) }
                    func first(_ r: Int) -> UInt8 { map[Int(solution[at(r, cols[0])])] }
                    // La première colonne fixe l'ordre des autres lignes : ses neuf chiffres sont différents.
                    let band = top / 3
                    var m0 = band * 3 + (top % 3 == 0 ? 1 : 0), m1 = band * 3 + (top % 3 == 2 ? 1 : 2)
                    if first(m1) < first(m0) { swap(&m0, &m1) }
                    // La deuxième ligne suffit presque toujours à écarter la présentation.
                    var second = 0
                    for c in 0..<9 {
                        let v = map[Int(solution[at(m0, cols[c])])]
                        if v != best[9 + c] { second = v < best[9 + c] ? -1 : 1; break }
                    }
                    if second == 1 { continue }
                    let mates = [m0, m1]
                    let others = (0..<3).filter { $0 != band }
                        .map { b in (0..<3).map { b * 3 + $0 }.sorted { first($0) < first($1) } }
                        .sorted { first($0[0]) < first($1[0]) }
                    rows[0] = top; rows[1] = mates[0]; rows[2] = mates[1]
                    for k in 0..<3 { rows[3 + k] = others[0][k]; rows[6 + k] = others[1][k] }

                    var order = 0 // -1 : plus petite que la meilleure, 0 : égale jusqu'ici, 1 : plus grande
                    scan: for r in 0..<9 {
                        for c in 0..<9 {
                            let v = map[Int(solution[at(rows[r], cols[c])])]
                            let k = r * 9 + c
                            candidate[k] = v
                            if order == 0, v != best[k] { order = v < best[k] ? -1 : 1 }
                            if order == 1 { break scan }
                        }
                    }
                    if order == 1 { continue }
                    var p = [UInt8](repeating: 0, count: 81)
                    for r in 0..<9 {
                        for c in 0..<9 { p[r * 9 + c] = map[Int(puzzle[at(rows[r], cols[c])])] }
                    }
                    if order == 0, let b = bestPuzzle, !p.lexicographicallyPrecedes(b) { continue }
                    best = candidate
                    bestPuzzle = p
                }
            }
        }
        return (Grid(cells: bestPuzzle!), Grid(cells: best))
    }

    /// Les 1 296 ordres de colonnes permis.
    private static let columnOrders: [[Int]] = {
        let p = [[0, 1, 2], [0, 2, 1], [1, 0, 2], [1, 2, 0], [2, 0, 1], [2, 1, 0]]
        var out: [[Int]] = []
        for s in p { for a in p { for b in p { for c in p {
            out.append(a.map { s[0] * 3 + $0 } + b.map { s[1] * 3 + $0 } + c.map { s[2] * 3 + $0 })
        } } } }
        return out
    }()
}

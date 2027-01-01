import Foundation
import SudokuKit

/// Une grille de la banque, avec ce qui permet de la refaire (`graine`).
struct BankGrid { let puzzle: Grid, solution: Grid, rating: PuzzleRating, key: String }

/// Un essai : solution au hasard, retrait symétrique jusqu'à la grille minimale, puis retour de chiffres (par paires
/// symétriques) tant qu'elle est trop dure. Les grilles sont notées telles quelles pendant la recherche, et sur la forme
/// canonique à la fin. Même graine, même grille.
func essai(niveau: Int, graine: UInt64, ouvertes: Set<Int>, motifs: inout [String: Int]) -> BankGrid? {
    func refus(_ m: String) -> BankGrid? { motifs[m, default: 0] += 1; return nil }
    var rng = SeededRandom(seed: graine)
    var (p, sol) = Generator.minimalPuzzle(rng: &rng)
    func brute() -> PuzzleRating? { PuzzleRating(PuzzleProfile(asPresented: p, solution: sol)) }
    guard var r = brute() else { return refus("sans note") }
    guard let bas = ouvertes.min() else { return nil }
    if r.tenths < bas { return refus("trop facile") }
    var paires = (0...40).filter { p[$0] == 0 }
    rng.shuffle(&paires)
    // Pas de goulot unique : la technique du niveau doit servir au moins deux fois.
    func convient(_ r: PuzzleRating) -> Bool { ouvertes.contains(r.tenths) && (!(3...5).contains(niveau) || r.passagesAtLevel >= 2) }
    while !convient(r) {
        guard let i = paires.popLast() else { return refus("rien a ce niveau") }
        p[i] = sol[i]; p[80 - i] = sol[80 - i]
        guard let n = brute() else { return refus("sans note") }
        r = n
        if r.tenths < bas { return refus("rien a ce niveau") }
    }
    if r.usesLastResort { return refus("dernier recours") }
    guard Solver.hasUniqueSolution(p) else { return refus("plusieurs solutions") }
    // Même niveau sous huit autres présentations, et avec les techniques d'unicité permises.
    for _ in 0..<8 {
        let t = GridTransform(rng: &rng)
        guard let v = PuzzleRating(PuzzleProfile(asPresented: t.apply(p), solution: t.apply(sol))), v.level == r.level, !v.usesLastResort
        else { return refus("instable") }
    }
    if niveau >= 4 {
        let u = Coach.explain(p, solution: sol, uniqueness: true)!
        let plusDure = u.tactics.last(where: { !$0.tactic.needsUniqueness })?.tactic
        if PuzzleRating.levelNumber(plusDure) < niveau { return refus("raccourci d'unicite") }
    }
    // Le score (figé) ne connaît pas toutes les techniques du Coach : hors Légende, il doit savoir déduire chaque chiffre.
    if niveau < 6, Grader.grade(p) == .legende { return refus("score bloque") }
    let canon = PuzzleCanon.canonical(p, solution: sol)
    guard let final = PuzzleRating(PuzzleProfile(asPresented: canon.puzzle, solution: canon.solution)), ouvertes.contains(final.tenths)
    else { return refus("note finale") }
    return BankGrid(puzzle: p, solution: sol, rating: final, key: canon.solution.string)
}

/// banque <niveau 1-6> <combien> <graine de départ> <secondes au plus>
func banque(_ a: [String]) {
    let niveau = Int(a[2])!, combien = Int(a[3])!, depart = UInt64(a[4])!, limite = Double(a[5])!
    let t0 = Date()
    var motifs: [String: Int] = [:], vues: Set<String> = [], parNote: [Int: Int] = [:], n = 0, essais: UInt64 = 0
    while n < combien, Date().timeIntervalSince(t0) < limite {
        let g = depart + essais
        essais += 1
        // Un dixième reçoit au plus un septième des grilles (Facile, Moyen) ou un quart (au-dessus, où les notes basses sont
        // rares) : le niveau a des grilles de notes variées.
        // On vise l'intérieur du niveau (x,2 à x,8), pas la frontière.
        let ouvertes = niveau == 6 ? Set(60...69) : Set((niveau * 10 + 2...niveau * 10 + 8).filter { parNote[$0, default: 0] < (niveau < 3 ? (combien + 6) / 7 : (combien + 3) / 4) })
        guard let b = essai(niveau: niveau, graine: g, ouvertes: ouvertes, motifs: &motifs) else { continue }
        guard vues.insert(b.key).inserted else { motifs["solution deja vue", default: 0] += 1; continue }
        n += 1
        parNote[b.rating.tenths, default: 0] += 1
        let r = b.rating
        print(niveau, r.tenths, r.hardest?.rawValue ?? "-", r.passages, r.passagesAtLevel, b.puzzle.clueCount, g, b.puzzle.string, b.solution.string, separator: ";")
    }
    let s = Date().timeIntervalSince(t0)
    let m = motifs.sorted { $0.value > $1.value }.map { "\($0.key) \($0.value)" }.joined(separator: ", ")
    FileHandle.standardError.write(Data("niveau \(niveau): \(n) grilles, \(essais) essais, \(String(format: "%.1f", s)) s ; refus : \(m)\n".utf8))
}

/// Ce que le score figé (`Scoring`, v4) donne sur ces grilles, jouées dans l'ordre de l'explication, au temps de référence
/// le plus favorable (instantané). Colonnes : niveau ; points ; chiffres comptés « chance » ; idem si l'app passe `.legende`.
func points(_ a: [String]) {
    for l in try! String(contentsOfFile: a[2], encoding: .utf8).split(separator: "\n") {
        let c = l.split(separator: ";").map(String.init)
        let (label, p) = c.count > 3 ? (c[0], c[7]) : (String(c[0].prefix { !$0.isNumber }), c[1])
        let g = Grid(string: p)!, sol = Solver.solve(g)!
        let moves = Coach.explain(g, solution: sol, uniqueness: false)!.steps.flatMap(\.placements).map { ScoredMove(cell: $0.cell, digit: $0.digit, hint: false) }
        let s = Scoring.score(givens: g, solution: sol, level: .diabolique, moves: moves, mistakes: 0)
        let t = Scoring.score(givens: g, solution: sol, level: .legende, moves: moves, mistakes: 0)
        print(label, s.total, s.guessed, t.total, t.guessed, Grader.grade(g).rawValue, separator: ";")
    }
}

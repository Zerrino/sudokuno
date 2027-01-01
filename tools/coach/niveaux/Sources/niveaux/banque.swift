import Foundation
import SudokuKit

/// Une grille de la réserve. `seed` : la graine qui la refait, avec la recette du niveau.
struct BankGrid { let puzzle: Grid, solution: Grid, rating: PuzzleRating, key: String }

/// Ce qu'on veut dans un niveau. `total` : banque des parties plus grille du jour.
struct Recette {
    let niveau: Int
    let total: Int
    /// Dixièmes acceptés, et combien de grilles au plus pour chacun.
    let dixiemes: [Int: Int]
    /// Difficile seulement : grilles à un seul passage du niveau, gardées pour les notes basses (en tout, et par dixième).
    var seuls = 0, seulsParNote = 0, notesSeules: ClosedRange<Int> = 0...0
    /// Grilles au plus dont la technique la plus dure est `alignedPair`.
    var paires = Int.max
    /// Quand un niveau piétine (les notes basses d'Expert sont rares), ses quotas par dixième s'élargissent à partir de ce nombre.
    var elargi: (apres: Int, max: Int)?

    static func de(_ n: Int) -> Recette {
        /// Au plus `part` % du total par dixième.
        func parts(_ notes: ClosedRange<Int>, _ part: Int, _ total: Int) -> [Int: Int] { Dictionary(uniqueKeysWithValues: notes.map { ($0, total * part / 100) }) }
        switch n {
        case 1: return Recette(niveau: 1, total: 2240, dixiemes: parts(12...18, 15, 2240))
        case 2: return Recette(niveau: 2, total: 2460, dixiemes: parts(22...28, 15, 2460))
        case 3: return Recette(niveau: 3, total: 2460, dixiemes: parts(31...38, 21, 2460), seuls: 600, seulsParNote: 175, notesSeules: 31...34)
        case 4: return Recette(niveau: 4, total: 2460, dixiemes: parts(42...48, 18, 2460), elargi: (2202, 500))
        default: return Recette(niveau: 5, total: 2010, dixiemes: parts(52...58, 22, 2000), paires: 200)
        }
    }
}

/// Ce qui est déjà fait : les quotas ne dépendent que des grilles acceptées, dans l'ordre des graines.
struct Reserve {
    let recette: Recette
    var n = 0, parNote: [Int: Int] = [:], seuls = 0, seulsParNote: [Int: Int] = [:], paires = 0, vues: Set<String> = []

    func quota(_ tenths: Int) -> Int? {
        recette.dixiemes[tenths].map { q in recette.elargi.map { n >= $0.apres ? max(q, $0.max) : q } ?? q }
    }

    /// La technique du niveau sert au moins deux fois (pas de goulot unique), sauf les Difficile à note basse.
    func convient(_ r: PuzzleRating) -> Bool {
        guard let max = quota(r.tenths), parNote[r.tenths, default: 0] < max else { return false }
        if r.hardest == .alignedPair, paires >= recette.paires { return false }
        if recette.niveau < 3 || r.passagesAtLevel >= 2 { return true }
        return recette.notesSeules.contains(r.tenths) && seuls < recette.seuls && seulsParNote[r.tenths, default: 0] < recette.seulsParNote
    }

    var plusBas: Int { recette.dixiemes.keys.filter { parNote[$0, default: 0] < quota($0)! }.min() ?? 99 }

    mutating func ajoute(tenths: Int, hardest: String, auNiveau: Int, cle: String) -> Bool {
        guard vues.insert(cle).inserted else { return false }
        n += 1
        parNote[tenths, default: 0] += 1
        if hardest == Tactic.alignedPair.rawValue { paires += 1 }
        if recette.niveau >= 3, auNiveau < 2 { seuls += 1; seulsParNote[tenths, default: 0] += 1 }
        return true
    }
}

/// Un essai : solution au hasard, retrait symétrique jusqu'à la grille minimale, puis retour de chiffres (par paires
/// symétriques) tant qu'elle ne convient pas. Les grilles sont notées telles quelles pendant la recherche, et sur la forme
/// canonique à la fin. Même graine et mêmes quotas, même grille.
func essai(_ reserve: Reserve, graine: UInt64, motifs: inout [String: Int]) -> BankGrid? {
    func refus(_ m: String) -> BankGrid? { motifs[m, default: 0] += 1; return nil }
    let niveau = reserve.recette.niveau, bas = reserve.plusBas
    var rng = SeededRandom(seed: graine)
    var (p, sol) = Generator.minimalPuzzle(rng: &rng)
    func brute() -> PuzzleRating? { PuzzleRating(PuzzleProfile(asPresented: p, solution: sol)) }
    guard var r = brute() else { return refus("sans note") }
    if r.tenths < bas { return refus("trop facile") }
    var paires = (0...40).filter { p[$0] == 0 }
    rng.shuffle(&paires)
    while !reserve.convient(r) {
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
    // Le score (figé) ne connaît pas toutes les techniques du Coach : il doit savoir déduire chaque chiffre.
    if Grader.grade(p) == .legende { return refus("score bloque") }
    let canon = PuzzleCanon.canonical(p, solution: sol)
    guard let final = PuzzleRating(PuzzleProfile(asPresented: canon.puzzle, solution: canon.solution)), !final.usesLastResort, reserve.convient(final)
    else { return refus("note finale") }
    return BankGrid(puzzle: p, solution: sol, rating: final, key: canon.solution.string)
}

/// fabriquer <niveau 1-5> <dossier> <secondes au plus>
///
/// Complète `<dossier>/niveau<n>.csv`. Relancer la même commande reprend après la dernière graine écrite : le fichier final
/// est le même, quelles que soient les interruptions. Colonnes : niveau ; note ; technique ; passages ; du niveau ;
/// chiffres donnés ; graine ; grille ; solution ; solution canonique.
func fabriquer(_ a: [String]) {
    let recette = Recette.de(Int(a[2])!), chemin = a[3] + "/niveau\(a[2]).csv", limite = Double(a[4])!
    let t0 = Date()
    var reserve = Reserve(recette: recette), graine = UInt64(recette.niveau) * 1_000_000_000_000, motifs: [String: Int] = [:], essais = 0
    // Une ligne coupée par un arrêt brutal est oubliée, puis refaite.
    let lignes = ((try? String(contentsOfFile: chemin, encoding: .utf8)) ?? "").split(separator: "\n", omittingEmptySubsequences: false).dropLast()
    for l in lignes {
        let c = l.split(separator: ";").map(String.init)
        precondition(c.count == 10 && reserve.ajoute(tenths: Int(c[1])!, hardest: c[2], auNiveau: Int(c[4])!, cle: c[9]), "réserve abîmée : \(l)")
        graine = UInt64(c[6])! + 1
    }
    try! lignes.map { $0 + "\n" }.joined().write(toFile: chemin, atomically: true, encoding: .utf8)
    let sortie = FileHandle(forWritingAtPath: chemin)!
    sortie.seekToEndOfFile()
    let avant = reserve.n
    while reserve.n < recette.total, Date().timeIntervalSince(t0) < limite {
        let g = graine
        graine += 1; essais += 1
        guard let b = essai(reserve, graine: g, motifs: &motifs) else { continue }
        let r = b.rating, nom = r.hardest?.rawValue ?? "-"
        guard reserve.ajoute(tenths: r.tenths, hardest: nom, auNiveau: r.passagesAtLevel, cle: b.key) else { motifs["solution deja vue", default: 0] += 1; continue }
        let c = ["\(recette.niveau)", "\(r.tenths)", nom, "\(r.passages)", "\(r.passagesAtLevel)", "\(b.puzzle.clueCount)", "\(g)", b.puzzle.string, b.solution.string, b.key]
        sortie.write(Data((c.joined(separator: ";") + "\n").utf8))
    }
    let m = motifs.sorted { ($1.value, $0.key) < ($0.value, $1.key) }.map { "\($0.key) \($0.value)" }.joined(separator: ", ")
    print("niveau \(recette.niveau) : \(reserve.n)/\(recette.total) (+\(reserve.n - avant)), \(essais) essais, \(Int(Date().timeIntervalSince(t0))) s ; un seul passage \(reserve.seuls), paires alignées \(reserve.paires)")
    print("  notes", reserve.parNote.sorted { $0.key < $1.key }.map { "\($0.key):\($0.value)" }.joined(separator: " "), "; refus :", m)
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

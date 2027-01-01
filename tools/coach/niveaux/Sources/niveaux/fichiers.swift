import Foundation
import SudokuKit

/// Une ligne de la réserve, voir `fabriquer`.
struct Ligne {
    let tenths: Int, hardest: String, auNiveau: Int, grille: Grid, cle: String
    init(_ l: Substring) {
        let c = l.split(separator: ";").map(String.init)
        (tenths, hardest, auNiveau, grille, cle) = (Int(c[1])!, c[2], Int(c[4])!, Grid(string: c[7])!, c[9])
    }
}

let semaines = 216, parNiveau = 2000

/// assembler <réserve> <dossier Resources> : écrit `puzzle-bank.bin` et `daily-puzzles.bin`. Même réserve, mêmes fichiers.
func assembler(_ a: [String]) {
    var rng = SeededRandom(seed: 20_270_101), vues: Set<String> = []
    var banque: [(level: Int, puzzles: [(givens: Grid, tenths: Int)])] = [], jour: [[Ligne]] = []
    for n in 1...5 {
        // Une même solution ne sert qu'une fois, tous niveaux et les deux fichiers confondus.
        var lignes = try! String(contentsOfFile: a[2] + "/niveau\(n).csv", encoding: .utf8).split(separator: "\n").map(Ligne.init).filter { vues.insert($0.cle).inserted }
        rng.shuffle(&lignes)
        /// Les premières qui respectent les limites du niveau, retirées de la réserve : au plus un quart à un seul passage, un
        /// dixième à `alignedPair`.
        func prendre(_ combien: Int) -> [Ligne] {
            var pris: [Ligne] = [], reste: [Ligne] = [], seuls = 0, paires = 0
            for l in lignes {
                let seul = n >= 3 && l.auNiveau < 2, paire = l.hardest == Tactic.alignedPair.rawValue
                if pris.count == combien || seul && seuls >= combien / 4 || paire && paires >= combien / 10 { reste.append(l); continue }
                seuls += seul ? 1 : 0; paires += paire ? 1 : 0
                pris.append(l)
            }
            precondition(pris.count == combien, "niveau \(n) : réserve trop petite")
            lignes = reste
            return pris
        }
        jour.append(prendre(semaines * DailySchedule.levels.filter { $0.rawValue == n - 1 }.count))
        banque.append((n, prendre(parNiveau).map { ($0.grille, $0.tenths) }))
        print("niveau \(n) : banque \(parNiveau), du jour \(jour[n - 1].count), reste \(lignes.count)")
    }
    var liste: [(givens: Grid, tenths: Int)] = [], pris = [0, 0, 0, 0, 0]
    for _ in 0..<semaines {
        for l in DailySchedule.levels {
            let x = jour[l.rawValue][pris[l.rawValue]]
            pris[l.rawValue] += 1
            liste.append((x.grille, x.tenths))
        }
    }
    for (nom, sections) in [("puzzle-bank", banque), ("daily-puzzles", [(level: 0, puzzles: liste)])] {
        let octets = PuzzleFile.encode(edition: 1, sections: sections)
        try! Data(octets).write(to: URL(fileURLWithPath: a[3] + "/\(nom).bin"))
        print(nom, octets.count, "octets")
    }
}

/// relire <dossier Resources> <fichier> <de> <à> : recalcule tout ce qui est promis, pour les grilles de ce rang (toutes sections à la
/// suite). S'arrête avec une erreur au premier défaut.
func relire(_ a: [String]) {
    let f = PuzzleFile([UInt8](try! Data(contentsOf: URL(fileURLWithPath: a[2] + "/\(a[3]).bin"))))!
    precondition(f.ratingVersion == PuzzleRating.version)
    let toutes = f.sections.flatMap { s in s.starts.enumerated().map { (s.level == 0 ? DailySchedule.levels[$0.offset % 7].rawValue + 1 : s.level, $0.element) } }
    let t0 = Date()
    var vus: [Int: (n: Int, seuls: Int, paires: Int, notes: [Int: Int])] = [:]
    for k in Int(a[4])!..<min(Int(a[5])!, toutes.count) {
        let (niveau, debut) = toutes[k], (g, note) = f.puzzle(at: debut)
        func exige(_ ok: Bool, _ m: String) { if !ok { print("DÉFAUT", k, m, g.string); exit(1) } }
        let s = Solver.solutions(g, limit: 2)!
        exige(s.count == 1, "solution pas unique")
        let r = PuzzleRating(g, solution: s[0])!
        exige(r.tenths == note && note / 10 == niveau, "note \(r.tenths) au lieu de \(note)")
        exige(!r.usesLastResort, "dernier recours")
        exige(PuzzleAnalysis.isSymmetric(g), "pas symétrique")
        exige(Grader.grade(g) != .legende, "score bloqué")
        if niveau >= 4 {
            let u = Coach.explain(g, solution: s[0], uniqueness: true)!
            exige(PuzzleRating.levelNumber(u.tactics.last(where: { !$0.tactic.needsUniqueness })?.tactic) >= niveau, "raccourci d'unicité")
        }
        exige(PuzzleCode(string: PuzzleCode.bank(g, tenths: note).string) == .bank(g, tenths: note), "code")
        var v = vus[niveau] ?? (0, 0, 0, [:])
        v.n += 1; v.notes[note, default: 0] += 1
        if niveau >= 3, r.passagesAtLevel < 2 { v.seuls += 1; exige(niveau == 3, "un seul passage") }
        if r.hardest == .alignedPair { v.paires += 1 }
        vus[niveau] = v
    }
    for (n, v) in vus.sorted(by: { $0.key < $1.key }) {
        print("\(a[3]) niveau \(n) : \(v.n) relues, un seul passage \(v.seuls), paires alignées \(v.paires), notes", v.notes.sorted { $0.key < $1.key }.map { "\($0.key):\($0.value)" }.joined(separator: " "))
    }
    print("zéro défaut, \(Int(Date().timeIntervalSince(t0))) s")
}

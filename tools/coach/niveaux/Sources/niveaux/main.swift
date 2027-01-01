import Foundation
import SudokuKit

setvbuf(stdout, nil, _IOLBF, 0)
let args = CommandLine.arguments

func readGrids(_ path: String) -> [(label: String, grid: Grid)] {
    try! String(contentsOfFile: path, encoding: .utf8).split(separator: "\n").compactMap {
        let p = $0.split(separator: ";")
        return Grid(string: String(p[1])).map { (String(p[0]), $0) }
    }
}

switch args[1] {
case "tirer": tirer(args)       // tirer <n par niveau> <n sans contrainte>
case "mesurer": mesurer(args)   // mesurer <fichier etiquette;grille>
case "noter": noter(args)       // noter <fichier>
case "variantes": variantes(args) // variantes <fichier> <n>
case "choix": choix(args)       // choix <fichier>
case "fabriquer": fabriquer(args) // fabriquer <niveau> <dossier> <secondes>
case "assembler": assembler(args) // assembler <réserve> <Resources>
case "relire": relire(args)     // relire <Resources> <fichier> <de> <à>
case "points": points(args)     // points <banque ou fichier>
default: print("tirer | mesurer | noter | variantes | choix | fabriquer | assembler | relire | points")
}

/// Grilles du générateur actuel (figé) et grilles sans contrainte de niveau.
func tirer(_ a: [String]) {
    for level in Level.generated {
        for k in 0..<Int(a[2])! {
            let p = PuzzleFactory.make(.level(level, seed: 9_000_000 + UInt64(k)))
            print("\(level.codeLetter)\(k);\(p.givens.string)")
        }
    }
    var rng = SeededRandom(seed: 20_270_101)
    for k in 0..<Int(a[3])! { print("libre\(k);\(Generator.minimalPuzzle(rng: &rng).puzzle.string)") }
    for (k, g) in Legends.all.enumerated() { print("L\(k);\(g.givens.string)") }
}

/// Une ligne JSON par grille. Deux lectures : la résolution du Coach coup par coup (`uniqueness: false`, comme la note),
/// et le profil par tours de `PuzzleProfile`.
func mesurer(_ a: [String]) {
    for (label, g) in readGrids(a[2]) {
        guard let solution = Solver.solve(g) else { continue }
        let old = Grader.analyze(g)
        let t0 = ContinuousClock.now
        let c = Coach.explain(g, solution: solution, uniqueness: false)!
        let t1 = ContinuousClock.now
        let u = Coach.explain(g, solution: solution, uniqueness: true)!
        var singles: [Int] = [], keys: [String] = [], beats = 0
        for s in c.steps {
            beats += s.step?.beats.count ?? 0
            let state = CoachSolver(values: s.values, candidates: s.candidates, givens: g, uniqueness: false)
            let n = PuzzleProfile.singleCount(state)
            singles.append(n)
            if s.isKey { keys.append(s.tactic?.rawValue ?? "reveal") }
        }
        let t2 = ContinuousClock.now
        let p = PuzzleProfile(g, solution: solution)
        let t3 = ContinuousClock.now
        let o: [String: Any] = [
            "id": label, "grille": g.string, "ancien": old.level.rawValue, "ancienTech": old.hardest.map { "\($0)" } ?? "",
            "donnes": g.clueCount, "coups": keys, "duU": u.steps.filter(\.isKey).map { $0.tactic?.rawValue ?? "reveal" },
            "singl": singles, "temps": beats, "ms": Double((t1 - t0).components.attoseconds) / 1e15, "msP": Double((t3 - t2).components.attoseconds) / 1e15,
            "rev": c.reveals + p.reveals,
            "tours": p.rounds.map { [$0.kind.rawValue, $0.placed, $0.options, $0.empty] },
            "pass": p.passages.map { ["t": $0.tactics.map(\.rawValue), "b": $0.beats, "v": $0.empty] as [String: Any] },
        ]
        print(String(data: try! JSONSerialization.data(withJSONObject: o, options: .sortedKeys), encoding: .utf8)!)
    }
}

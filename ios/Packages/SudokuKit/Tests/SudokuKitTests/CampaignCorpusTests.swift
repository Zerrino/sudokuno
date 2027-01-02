import Foundation
import Testing
@testable import SudokuKit

/// Le corpus `tools/campagne-corpus.txt` est commun à iOS et Android : tirages, jugements, mélanges, grilles, progression.
/// Une ligne par cas, champs séparés par une espace : un genre, ses entrées, `>`, puis ce que le moteur répond. « - » : vide.
/// - `lecon technique graine > identifiant exercice coups zone chiffre temps` : premier tirage (`exercise`, rôle `solo`, progression vide). Exercice : ligne de
///   `practice-bank.txt` sans origine. Coups : `technique:code,code` séparés par `/`, dans l'ordre, le coup demandé d'abord. Chiffre et nombre de temps : deuxième aide.
/// - `melange chapitre graine > identifiant exercice coups zone chiffre temps` ; `grille chapitre graine > identifiant départs techniques`.
/// - `suite genre nom graine n > identifiants` : n tirages de suite, un sur trois avec aide (k % 3 == 2), graines graine, graine + 1… Genre `lecon` : les deux premiers
///   sont guidés (sauf Maître), les suivants seul.
/// - `juge genre nom graine geste > verdict coup manquants en-plus faux` : l'exercice du tirage, puis le geste (code d'un coup : `=` pose, le reste retire).
/// - `fusion json json > json ouverts finis acquises` : `merged`, réécrit clés et listes triées.
/// - `suivant départs chapitre > techniques` : la résolution par `nextStep(among:)` avec les techniques vues à ce chapitre (`bloqué` à la fin si elle s'arrête).
/// Corpus entier : `swift test -c release -Xswiftc -enable-testing --filter CampaignCorpusTests` (en Debug, quelques lignes).
/// Après un changement VOULU : la même commande avec `CAMPAGNE_RECORD=1` devant (les entrées sont refaites aussi), puis relancer les tests Android.
struct CampaignCorpusTests {
    static let corpusURL = CoachTests.corpusURL.deletingLastPathComponent().appending(path: "campagne-corpus.txt")
    static let bank = CampaignBank.shared

    static func draw(_ kind: String, _ name: String, _ seed: UInt64, _ p: CampaignProgress = CampaignProgress(), role: CampaignExercise.Role = .solo) throws -> CampaignExercise {
        let x = kind == "melange" ? Campaign.Chapter(rawValue: name).flatMap { bank.mixed($0, progress: p, seed: seed) }
            : Tactic(rawValue: name).flatMap { bank.exercise($0, role: role, progress: p, seed: seed) }
        return try #require(x, "\(kind) \(name) \(seed)")
    }

    static func dash(_ s: String) -> String { s.isEmpty ? "-" : s }
    static func code(_ r: [CandidateRef]) -> String { r.isEmpty ? "-" : CampaignMove(tactic: .xWing, eliminations: r).code }

    static func text(_ x: CampaignExercise) -> String {
        var moves = "", last: Tactic?
        for m in x.moves { moves += m.tactic == last ? ",\(m.code)" : "\(last == nil ? "" : "/")\(m.tactic.rawValue):\(m.code)"; last = m.tactic }
        return "\(x.id) \(x.practice.line(origin: "").replacingOccurrences(of: " ", with: ",")) \(moves) \(x.zone.map(String.init).joined(separator: ",")) \(x.help(.pattern).digit ?? 0) \(x.help(.pattern).beats.count)"
    }

    static func json(_ p: CampaignProgress) throws -> String {
        let e = JSONEncoder()
        e.outputFormatting = .sortedKeys
        return String(decoding: try e.encode(p), as: UTF8.self)
    }

    static func answer(_ input: [String]) throws -> String {
        let name = input.count > 1 ? input[1] : ""
        switch input[0] {
        case "lecon", "melange": return text(try draw(input[0], name, UInt64(input[2])!))
        case "grille":
            let g = try #require(bank.grid(Campaign.Chapter(rawValue: name)!, progress: CampaignProgress(), seed: UInt64(input[2])!))
            return "\(g.id) \(g.givens.string) \(g.tactics.map(\.rawValue).joined(separator: ","))"
        case "suite":
            var p = CampaignProgress(), ids: [String] = []
            let seed = UInt64(input[3])!
            for k in 0..<Int(input[4])! {
                if input[1] == "grille" {
                    let g = try #require(bank.grid(Campaign.Chapter(rawValue: input[2])!, progress: p, seed: seed + UInt64(k)))
                    ids.append(g.id); p.begin(g)
                    if k % 3 != 2 { p.finish(g) }
                } else {
                    let guided = Tactic(rawValue: input[2]).flatMap(Campaign.chapter)?.guidedCount ?? 0
                    let x = try draw(input[1], input[2], seed + UInt64(k), p, role: k < guided ? .guided : .solo)
                    ids.append(x.id); p.begin(x); p.finish(x, aided: k % 3 == 2)
                }
            }
            return ids.joined(separator: ",")
        case "juge":
            let x = try draw(input[1], input[2], UInt64(input[3])!), m = input[4] == "-" ? CampaignMove(tactic: x.tactic) : try #require(CampaignMove(tactic: x.tactic, code: input[4]))
            var v = x.practice.values, c = x.practice.candidates
            for a in m.placements { v[a.cell] = a.digit }
            for r in m.eliminations { c[r.cell] &= ~Sudoku.bit(r.digit) }
            let j = x.judge(values: v, candidates: x.showsCandidates ? c : nil)
            return "\(j.verdict.rawValue) \(j.move.map { "\($0.tactic.rawValue):\($0.code)" } ?? "-") \(code(j.missing)) \(code(j.extra)) \(code(j.wrong))"
        case "fusion":
            func read(_ s: String) throws -> CampaignProgress { try JSONDecoder().decode(CampaignProgress.self, from: Data(s.utf8)) }
            let p = try read(input[1]).merged(with: try read(input[2])), all = Campaign.Chapter.allCases
            return "\(try json(p)) \(all.filter(p.isOpen).map(\.rawValue).joined(separator: ",")) \(dash(all.filter(p.isFinished).map(\.rawValue).joined(separator: ","))) \(dash(Tactic.allCases.filter(p.isAcquired).map(\.rawValue).joined(separator: ",")))"
        case "suivant":
            var s = CoachSolver(try #require(Grid(string: input[1]))), out: [String] = []
            let allowed = Campaign.Chapter(rawValue: input[2])!.learned
            while let step = s.nextStep(among: allowed) { out.append(step.tactic.rawValue); s.apply(step) }
            return (out + (s.isSolved ? [] : ["bloqué"])).joined(separator: ",")
        default: throw CocoaError(.formatting)
        }
    }

    /// Les entrées du corpus. Les gestes sont tirés au hasard ici, et écrits dans le fichier : Kotlin n'a qu'à les lire.
    static func inputs() throws -> [[String]] {
        var out: [[String]] = [], rng = SeededRandom(seed: 2027)
        let seeds: [UInt64] = [1, 42, .max]
        func gestures(_ kind: String, _ name: String, _ seed: UInt64) throws {
            let x = try draw(kind, name, seed), p = x.practice, empty = (0..<81).filter { p.values[$0] == 0 }
            func add(_ place: [Placement], _ cut: [CandidateRef]) {
                out.append(["juge", kind, name, "\(seed)", place.isEmpty && cut.isEmpty ? "-" : CampaignMove(tactic: x.tactic, placements: place, eliminations: cut).code])
            }
            func pick(right: Bool) -> CandidateRef? { // un candidat à retirer, justement ou non
                let c = empty[rng.next(below: empty.count)], ds = Sudoku.digits(p.candidates[c]).filter { ($0 != x.solution[c]) == right }
                return ds.isEmpty ? nil : CandidateRef(cell: c, digit: ds[rng.next(below: ds.count)])
            }
            let asked = x.moves[0]
            add(asked.placements, asked.eliminations)
            if let other = x.moves.dropFirst().last { add(other.placements, other.eliminations) }
            if x.showsCandidates {
                if asked.eliminations.count > 1 { add([], Array(asked.eliminations.dropLast())) }
                if let r = pick(right: true) { add([], [r]); add(asked.placements, asked.eliminations + (asked.eliminations.contains(r) || asked.placements.contains { $0.cell == r.cell } ? [] : [r])) }
                if let r = pick(right: false) { add([], [r]) }
                // Tout retirer autour de la première case du coup, puis poser son chiffre.
                let c = (asked.eliminations.map(\.cell) + asked.placements.map(\.cell))[0]
                add([], Sudoku.digits(p.candidates[c]).filter { $0 != x.solution[c] }.map { CandidateRef(cell: c, digit: $0) })
                add([Placement(cell: c, digit: x.solution[c])], [])
                // Le même, quand l'écran efface lui-même ce chiffre des cases vues.
                add([Placement(cell: c, digit: x.solution[c])], empty.filter { Sudoku.sees($0, c) && p.candidates[$0] & Sudoku.bit(x.solution[c]) != 0 }.map { CandidateRef(cell: $0, digit: x.solution[c]) })
            }
            let c = empty[rng.next(below: empty.count)]
            add([Placement(cell: c, digit: x.solution[c])], [])
            add([Placement(cell: c, digit: x.solution[c] % 9 + 1)], [])
        }
        for t in Campaign.Chapter.allCases.flatMap(\.tactics) {
            for s in t >= .forcingChain ? [1] : seeds { out.append(["lecon", t.rawValue, "\(s)"]) }
            try gestures("lecon", t.rawValue, 1)
        }
        for c in Campaign.main {
            for s in seeds + [7, 8, 9] { out.append(["melange", c.rawValue, "\(s)"]) }
            for s in seeds { out.append(["grille", c.rawValue, "\(s)"]); try gestures("melange", c.rawValue, s) }
            out.append(["suite", "melange", c.rawValue, "10", "8"])
            let g = bank.grids[c]![3].givens.string
            out.append(["suivant", g, c.rawValue])
            if let before = c.previous { out.append(["suivant", g, before.rawValue]) }
        }
        out += [["suite", "melange", "groups", "500", "60"], ["suite", "grille", "wings", "3", "30"], ["suite", "lecon", "xWing", "100", "45"],
                ["suite", "lecon", "nakedSingle", "7", "32"], ["suite", "lecon", "clueCover", "9", "40"]]
        out.append(["juge", "lecon", "xWing", "1", "-"])
        // Progressions : vide, première étape seule, mélanges seuls, chapitre fini, deux appareils, fichier d'une autre version.
        func played(_ steps: (inout CampaignProgress) throws -> Void) throws -> String { var p = CampaignProgress(); try steps(&p); return try json(p) }
        let list = [try played { _ in }, try played { try CampaignTests.play(&$0, .firstSteps, mixed: false) }, try played { try CampaignTests.play(&$0, .firstSteps, lessons: false, grid: false) },
                    try played { for c in [Campaign.Chapter.firstSteps, .firstNotes, .masterSymmetry] { try CampaignTests.play(&$0, c) }; $0.readLesson(.xWing) },
                    try played { for c in Campaign.main.prefix(4) { try CampaignTests.play(&$0, c, lessons: false, grid: false) }; $0.readLesson(.aic) },
                    #"{"autre":{"x":[1]},"guided":7,"lessons":null,"seen":{"a":3,"b":-1},"solo":{"future":["c"],"xWing":["b","a"]}}"#, "[]",
                    #"{"guided":{"xWing":["d"]},"seen":{"a":1,"d":2},"solo":{"xWing":["a","z"]}}"#, try played { try CampaignTests.play(&$0, .wings, lessons: false, grid: false) }]
        for a in list { for b in list { out.append(["fusion", a, b]) } }
        return out
    }

    @Test func corpusMatches() throws {
        if ProcessInfo.processInfo.environment["CAMPAGNE_RECORD"] != nil {
            let lines = try Self.inputs().map { "\($0.joined(separator: " ")) > \(try Self.answer($0))" }
            let head = "# Corpus commun de la campagne (iOS, Android). Format et réenregistrement : CampaignCorpusTests.swift.\n"
            try (head + lines.joined(separator: "\n") + "\n").write(to: Self.corpusURL, atomically: true, encoding: .utf8)
            return
        }
        var lines = try String(contentsOf: Self.corpusURL, encoding: .utf8).split(separator: "\n").filter { !$0.hasPrefix("#") }.map(String.init)
        #expect(lines.count > 1400)
        // Le corpus couvre tout : chaque technique, chaque chapitre, chaque verdict.
        for t in Tactic.allCases { #expect(lines.contains { $0.hasPrefix("lecon \(t.rawValue) ") }, "\(t)") }
        for c in Campaign.main { for kind in ["melange", "grille"] { #expect(lines.contains { $0.hasPrefix("\(kind) \(c.rawValue) ") }) } }
        for v in CampaignJudgement.Verdict.allCases { #expect(lines.contains { $0.hasPrefix("juge ") && $0.contains(" > \(v.rawValue) ") }, "\(v)") }
        #if DEBUG
        lines = stride(from: 0, to: lines.count, by: 40).map { lines[$0] }
        #endif
        for line in lines {
            let parts = line.components(separatedBy: " > ")
            try #require(parts.count == 2)
            #expect(try Self.answer(parts[0].split(separator: " ").map(String.init)) == parts[1], "\(parts[0].prefix(120))")
        }
    }
}

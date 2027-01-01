import Foundation
import Testing
@testable import SudokuKit

/// Le corpus `tools/exercices-corpus.txt` est commun à iOS et Android : le tirage d'un exercice (`PracticeBank.draw`).
/// Une ligne par tirage, champs séparés par une espace : technique, graine, rang dans la banque, variante (1) ou grille d'origine (0),
/// puis l'exercice rendu, écrit comme une ligne de la banque sans origine (`usage;plus simple;;état;coup`).
/// Ou un mouvement seul : `mouvement`, symétrie gardée (`aucune`), graine, chiffres, les 81 cases d'origine, puis le tirage suivant du
/// hasard (il prouve que le mouvement en a consommé autant des deux côtés). La banque n'a aucune grille en quart de tour : sans ces
/// lignes, ce cas ne serait pas comparé.
/// Corpus entier : `swift test -c release -Xswiftc -enable-testing --filter PracticeCorpusTests` (en Debug, quelques lignes).
/// Après un changement VOULU du moteur, du tirage ou de la banque : la même commande avec `EXERCICES_RECORD=1` devant, puis relancer les
/// tests Android. Pour ajouter un tirage : une ligne « technique graine » (ou « mouvement symétrie graine »), puis réenregistrer.
struct PracticeCorpusTests {
    static let corpusURL = CoachTests.corpusURL.deletingLastPathComponent().appending(path: "exercices-corpus.txt")

    static func line(_ t: Tactic, seed: UInt64) -> String {
        guard let d = PracticeBankTests.bank.draw(t, seed: seed) else { return "\(t.rawValue) \(seed) -" }
        return "\(t.rawValue) \(seed) \(d.index) \(d.isVariant ? 1 : 0) \(d.exercise.line(origin: ""))"
    }

    static func move(_ name: String, seed: UInt64) throws -> String {
        let symmetry = GridSymmetry.allCases.first { "\($0)" == name }
        try #require(symmetry != nil || name == "aucune")
        var rng = SeededRandom(seed: seed)
        let m = PracticeMove(keeping: symmetry, rng: &rng)
        return "mouvement \(name) \(seed) \(m.digits.dropFirst().map(String.init).joined()) \(m.source.map(String.init).joined(separator: ",")) \(rng.next(below: 1_000_000))"
    }

    @Test func corpusMatches() throws {
        let record = ProcessInfo.processInfo.environment["EXERCICES_RECORD"] != nil
        var lines = try String(contentsOf: Self.corpusURL, encoding: .utf8).split(separator: "\n").filter { !$0.hasPrefix("#") }.map(String.init)
        #if DEBUG
        try #require(!record, "réenregistrer en release : en Debug, le corpus n'est lu qu'en partie")
        lines = stride(from: 0, to: lines.count, by: 40).map { lines[$0] }
        #endif
        var out: [String] = [], seeds: [Tactic: Set<UInt64>] = [:], moves: [Substring: Int] = [:], plain = 0, symmetries = Set<GridSymmetry>()
        for line in lines {
            let parts = line.split(separator: " ")
            if parts[0] == "mouvement" {
                let now = try Self.move(String(parts[1]), seed: try #require(UInt64(parts[2])))
                if !record { #expect(line == now) }
                out.append(now)
                moves[parts[1], default: 0] += 1
                continue
            }
            let t = try #require(Tactic(rawValue: String(parts[0]))), seed = try #require(UInt64(parts[1]))
            let now = Self.line(t, seed: seed), new = now.split(separator: " ")
            if !record { #expect(line == now) }
            out.append(now)
            try #require(new.count > 4, "\(t) \(seed) : rien à tirer")
            seeds[t, default: []].insert(seed)
            if new[3] == "0" { plain += 1 }
            if t.needsSymmetry { symmetries.insert(PracticeMove.closestSymmetry(PracticeBankTests.bank.shelves[t]!.exercises[Int(new[2])!].givens)) }
        }
        #if !DEBUG
        for t in Tactic.allCases { #expect(seeds[t, default: []].count >= 3, "\(t)") }
        // Les chemins rares y sont aussi : grille rendue telle quelle, chaque symétrie présente dans la banque, chaque mouvement.
        #expect(plain > 0 && symmetries.isSuperset(of: [.halfTurn, .diagonal, .antidiagonal]))
        for s in GridSymmetry.allCases.map({ "\($0)" }) + ["aucune"] { #expect(moves[Substring(s), default: 0] >= 3, "\(s)") }
        #endif
        if record {
            let head = "# Corpus commun du tirage des exercices (iOS, Android). Format et réenregistrement : PracticeCorpusTests.swift.\n"
            try (head + out.joined(separator: "\n") + "\n").write(to: Self.corpusURL, atomically: true, encoding: .utf8)
        }
    }
}

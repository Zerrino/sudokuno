import Foundation
import Testing
@testable import SudokuKit

/// Le corpus `tools/niveaux-corpus.txt` est commun à iOS et Android : la note des grilles (`PuzzleRating`) et tout ce qui y
/// mène. Une ligne par grille, champs séparés par une espace :
/// grille, graine, forme canonique, sa solution, tours (genre, posés/trouvables/vides), passages (techniques:temps/vides),
/// effort, note (dixièmes/passages du palier/dernier recours), technique la plus dure, deux variantes tirées de la graine.
/// « - » : vide, ou grille non notée (les dernières ont plusieurs solutions, pour que le Coach doive révéler un chiffre).
/// Corpus entier : `swift test -c release -Xswiftc -enable-testing --filter PuzzleCorpusTests` (en Debug, quelques grilles).
/// Après un changement VOULU : augmenter `PuzzleRating.version`, la même commande avec `NIVEAUX_RECORD=1` devant, puis
/// relancer les tests Android. Pour ajouter une grille : une ligne « grille graine », puis réenregistrer.
struct PuzzleCorpusTests {
    static let corpusURL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .appending(path: "../../../../../tools/niveaux-corpus.txt").standardizedFileURL

    static func line(_ grid: Grid, seed: UInt64) -> String {
        let solution = Solver.solve(grid)!
        let canon = PuzzleCanon.canonical(grid, solution: solution)
        let profile = PuzzleProfile(grid, solution: solution), rating = PuzzleRating(profile)
        let rounds = profile.rounds.map { "\($0.kind)\($0.placed)/\($0.options)/\($0.empty)" }.joined(separator: ",")
        let passages = profile.passages.map { "\($0.tactics.map(\.rawValue).joined(separator: "+")):\($0.beats)/\($0.empty)" }.joined(separator: ",")
        var rng = SeededRandom(seed: seed)
        // La seconde variante prouve que la première a consommé autant de tirages des deux côtés.
        let variants = (0..<2).map { _ in PuzzleVariant(rng: &rng).apply(grid).string }
        return ([grid.string, String(seed), canon.puzzle.string, canon.solution.string, rounds.isEmpty ? "-" : rounds, passages.isEmpty ? "-" : passages,
                 rating.map { "\($0.effort)" } ?? "-", rating.map { "\($0.tenths)/\($0.passagesAtLevel)/\($0.usesLastResort ? 1 : 0)" } ?? "-",
                 rating?.hardest?.rawValue ?? "-"] + variants).joined(separator: " ")
    }

    @Test func corpusMatches() throws {
        let record = ProcessInfo.processInfo.environment["NIVEAUX_RECORD"] != nil
        var lines = try String(contentsOf: Self.corpusURL, encoding: .utf8).split(separator: "\n").filter { !$0.hasPrefix("#") }.map(String.init)
        #expect(lines.count >= 300)
        #if DEBUG
        try #require(!record, "réenregistrer en release : en Debug, le corpus n'est lu qu'en partie")
        lines = stride(from: 0, to: lines.count, by: 40).map { lines[$0] }
        #endif
        var out: [String] = [], levels = Set<Int>(), unrated = 0
        for line in lines {
            let parts = line.split(separator: " ")
            let now = Self.line(try #require(Grid(string: String(parts[0]))), seed: try #require(UInt64(parts[1])))
            if !record { #expect(line == now) }
            out.append(now)
            let note = now.split(separator: " ")[7]
            if note == "-" { unrated += 1 } else { levels.insert(Int(note.prefix(1))!) }
        }
        #if !DEBUG
        #expect(levels == Set(1...6) && unrated > 0)
        for l in Legends.all { #expect(lines.contains { $0.hasPrefix(l.givens.string) }, "\(l.id)") }
        #endif
        if record {
            let head = "# Corpus commun de la note des grilles (iOS, Android). Format et réenregistrement : PuzzleCorpusTests.swift.\n"
            try (head + out.joined(separator: "\n") + "\n").write(to: Self.corpusURL, atomically: true, encoding: .utf8)
        }
    }
    /// « Dernier recours » commence exactement à `blossomLoop` : aucune grille du corpus n'a la première de ces techniques seule.
    @Test func lastResortBoundary() throws {
        for t in Tactic.allCases where !t.isPlacement {
            let passage = PuzzleProfile.Passage(tactics: [.pointing, t], beats: 3, empty: 40)
            let r = try #require(PuzzleRating(PuzzleProfile(givens: 30, rounds: [], passages: [passage], reveals: 0)))
            #expect(r.usesLastResort == (t.rank >= Tactic.blossomLoop.rank), "\(t)")
        }
    }
}

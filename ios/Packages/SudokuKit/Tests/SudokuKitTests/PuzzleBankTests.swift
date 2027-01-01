import Foundation
import Testing
@testable import SudokuKit

/// La banque des parties, la grille du jour de la liste et le code `SKN1-B-…`. Toutes les grilles sont relues par l'outil
/// (`tools/coach/niveaux`, commande `relire`) ; ici, un échantillon.
@Suite("Banque de grilles")
struct PuzzleBankTests {
    static let bank = PuzzleBank.shared
    static let levels = Level.generated
    /// Date d'essai, un mercredi. Ce n'est pas la date de bascule : elle n'est pas choisie.
    static let trial = DayStamp(year: 2030, month: 1, day: 2)!

    static func check(_ g: Grid, _ tenths: Int, _ level: Level) throws {
        let solutions = try #require(Solver.solutions(g, limit: 2))
        try #require(solutions.count == 1)
        let r = try #require(PuzzleRating(g, solution: solutions[0]))
        #expect(r.tenths == tenths && r.level == level && !r.usesLastResort, "\(g.string)")
        #expect(PuzzleAnalysis.isSymmetric(g))
    }

    // MARK: - Fichiers livrés

    @Test func bankHasTwoThousandPuzzlesPerLevel() {
        #expect(Self.bank.file.ratingVersion == PuzzleRating.version)
        #expect(Self.bank.file.sections.map(\.level) == [1, 2, 3, 4, 5])
        for l in Self.levels {
            #expect(Self.bank.count(l) == 2_000)
            let notes = Self.bank.file.sections[l.rawValue].starts.map { Self.bank.file.puzzle(at: $0).tenths }
            #expect(notes.allSatisfy { $0 / 10 == l.rawValue + 1 })
            // Aucune note ne fait plus du quart d'un niveau.
            #expect(Dictionary(grouping: notes) { $0 }.values.allSatisfy { $0.count <= 500 })
        }
        #expect(Self.bank.count(.legende) == 0)
    }

    @Test func sampleKeepsItsPromise() throws {
        for s in Self.bank.file.sections {
            for k in stride(from: 7, to: 2_000, by: 401) {
                let p = Self.bank.file.puzzle(at: s.starts[k])
                try Self.check(p.givens, p.tenths, Level(rawValue: s.level - 1)!)
            }
        }
    }

    @Test func noPuzzleIsGivenTwice() {
        let files = [Self.bank.file, DailyList.file]
        let all = files.flatMap { f in f.sections.flatMap { $0.starts.map { f.puzzle(at: $0).givens } } }
        #expect(all.count == 11_512 && Set(all).count == all.count)
    }

    // MARK: - Format

    @Test func fileRoundTripAndDamage() throws {
        var full = Grid()
        full[0] = 9; full[80] = 1; full[7] = 8
        let wanted: [(level: Int, puzzles: [(givens: Grid, tenths: Int)])] = [(1, [(full, 12), (Grid(string: GOLDEN_FACILE)!, 17)]), (5, []), (0, [(Grid(string: GOLDEN_DIABOLIQUE)!, 58)])]
        let bytes = PuzzleFile.encode(edition: 3, sections: wanted)
        let f = try #require(PuzzleFile(bytes))
        #expect(f.edition == 3 && f.sections.map(\.level) == [1, 5, 0])
        for (s, w) in zip(f.sections, wanted) {
            #expect(s.starts.map { f.puzzle(at: $0).givens } == w.puzzles.map(\.givens) && s.starts.map { f.puzzle(at: $0).tenths } == w.puzzles.map(\.tenths))
        }
        for i in bytes.indices {
            var b = bytes
            b[i] ^= 1 << UInt8(i % 8)
            #expect(PuzzleFile(b) == nil, "octet \(i)")
            #expect(PuzzleFile(Array(bytes[0..<i])) == nil)
        }
        // Somme juste, mais contenu qui déborde : refusé sans planter.
        func sealed(_ b: [UInt8]) -> [UInt8] { let s = PuzzleFile.checksum(b[...]); return b + [24, 16, 8, 0].map { UInt8(truncatingIfNeeded: s >> UInt32($0)) } }
        #expect(PuzzleFile(sealed(Array("SKNB".utf8) + [1, 1, 1, 9])) == nil)
        #expect(PuzzleFile(sealed(Array("SKNB".utf8) + [1, 1, 1, 1, 1, 0, 2])) == nil)
        #expect(PuzzleFile(sealed(Array("SKNB".utf8) + [2, 1, 1, 0])) == nil)
        #expect(PuzzleFile(sealed(Array("SKNB".utf8) + [1, 1, 1, 0, 7])) == nil)
    }

    // MARK: - Tirage

    @Test func drawIsDeterministicAndReadyToPlay() throws {
        for l in Self.levels {
            let a = try #require(Self.bank.draw(l, given: [], seed: 5)), b = try #require(Self.bank.draw(l, given: [], seed: 5))
            #expect(a.id == b.id && a.puzzle == b.puzzle && !a.restarted)
            #expect(Self.bank.draw(l, given: [], seed: 6)?.puzzle != a.puzzle)
            #expect(a.puzzle.level == l && PuzzleBank.level(of: a.id) == l)
            try Self.check(a.puzzle.givens, try #require(a.puzzle.rating), l)
            #expect(Solver.solutions(a.puzzle.givens)! == [a.puzzle.solution])
            // Le code partagé rend la même grille, avec son niveau et sa note.
            #expect(PuzzleFactory.make(try #require(PuzzleCode(string: a.puzzle.code.string))) == a.puzzle)
        }
        #expect(Self.bank.draw(.legende, given: [], seed: 1) == nil)
    }

    @Test func neverRepeatsUntilTheLevelIsExhausted() throws {
        // Une petite banque : 40 grilles de deux niveaux.
        let f = Self.bank.file
        let small = PuzzleFile.encode(edition: 2, sections: [0, 2].map { k in (f.sections[k].level, f.sections[k].starts.prefix(40).map(f.puzzle(at:))) })
        let bank = PuzzleBank(file: try #require(PuzzleFile(small)))
        var given: Set<Int> = [-4, 7, 110_000, 230_999]
        var seen: Set<Int> = []
        for seed in 0..<40 {
            let d = try #require(bank.draw(.difficile, given: given, seed: UInt64(seed)))
            #expect(!d.restarted && seen.insert(d.id).inserted && PuzzleBank.level(of: d.id) == .difficile)
            given.insert(d.id)
        }
        let again = try #require(bank.draw(.difficile, given: given, seed: 99))
        #expect(again.restarted && seen.contains(again.id))
        // L'autre niveau n'a rien perdu, et un niveau absent du fichier ne donne rien.
        #expect(bank.draw(.facile, given: given, seed: 1)?.restarted == false)
        #expect(bank.draw(.expert, given: [], seed: 1) == nil)
        #expect(PuzzleBank.level(of: -4) == nil && PuzzleBank.level(of: 7) == nil)
    }

    /// Toutes les grilles libres peuvent sortir, la première et la dernière comprises.
    @Test func lastFreePuzzleIsFound() throws {
        for rank in [0, 1_999] {
            let wanted = Self.bank.id(.facile, rank)
            let given = Set((0..<2_000).map { Self.bank.id(.facile, $0) }).subtracting([wanted])
            #expect(Self.bank.draw(.facile, given: given, seed: 3)?.id == wanted)
        }
    }

    // MARK: - Code B

    static var codes: [PuzzleCode] { levels.map { bank.draw($0, given: [], seed: 21)!.puzzle.code } }

    @Test func bankCodeRoundTrip() throws {
        for code in Self.codes {
            let s = code.string
            #expect(s.hasPrefix("SKN1-B-") && PuzzleCode(string: s) == code)
            #expect(PuzzleCode(string: s.lowercased().replacingOccurrences(of: "-", with: " ")) == code)
            #expect(PuzzleCode(string: s.replacingOccurrences(of: "0", with: "o").replacingOccurrences(of: "1", with: "l").replacingOccurrences(of: "SKNl", with: "SKN1")) == code)
            #expect(PuzzleCode.find(in: "Essaie : \(s) !") == code)
            #expect(PuzzleCode.find(in: "Essaie : \(s.replacingOccurrences(of: "-", with: " ")) bonne chance") == code)
            #expect(PuzzleCode.find(in: "https://sudokuno.app/p/?c=\(s)&t=402&h=1") == code)
            #expect(try JSONDecoder().decode(PuzzleCode.self, from: JSONEncoder().encode(code)) == code)
            #expect(PuzzleAnalysis.isPlayable(code) && PuzzleFactory.isConfirmed(code))
            guard case .bank(let g, let t) = code else { Issue.record("code B attendu"); return }
            #expect(code.grid == g && PuzzleCode.custom(g).grid == g && PuzzleCode.level(.facile, seed: 1).grid == nil)
            #expect(code.level?.rawValue == t / 10 - 1 && PuzzleFactory.make(code).rating == t)
        }
    }

    /// Chaque symbole, lettre du code comprise, remplacé par chacun des autres ; puis deux symboles échangés, un oublié, un de trop.
    @Test func everyTypoIsRefused() {
        for code in Self.codes {
            let s = Array(code.string)
            let places = s.indices.filter { s[$0] != "-" }
            for k in places {
                for ch in PuzzleCode.alphabet where ch != s[k] {
                    var t = s
                    t[k] = ch
                    #expect(PuzzleCode(string: String(t)) == nil, "\(String(s)) : \(k) \(ch)")
                }
                var less = s, more = s
                less.remove(at: k)
                more.insert(s[k], at: k)
                #expect(PuzzleCode(string: String(less)) == nil && PuzzleCode(string: String(more)) == nil)
            }
            for (n, i) in places.enumerated() where i >= 7 {
                for j in places[(n + 1)...] where s[i] != s[j] {
                    var t = s
                    t.swapAt(i, j)
                    #expect(PuzzleCode(string: String(t)) == nil, "\(String(s)) : \(i)-\(j)")
                }
            }
        }
    }

    /// La lettre d'un code créé changée en `B` : refusée aussi.
    @Test func createdCodeIsNeverReadAsABankCode() {
        for s in [GOLDEN_FACILE, GOLDEN_DIFFICILE, GOLDEN_DIABOLIQUE_V2, GOLDEN_DAILY] {
            let c = PuzzleCode.custom(Grid(string: s)!).string
            #expect(PuzzleCode(string: c.replacingOccurrences(of: "-C-", with: "-B-")) == nil)
        }
    }

    /// Code bien formé, note fausse : même grille, jouée comme une grille créée.
    @Test func falseRatingIsNotTrusted() throws {
        for code in Self.codes {
            guard case .bank(let g, let t) = code else { continue }
            for lie in 1...5 where lie != t / 10 {
                let fake = PuzzleCode.bank(g, tenths: lie * 10 + 5)
                let read = try #require(PuzzleCode(string: fake.string))
                #expect(read == fake && !PuzzleFactory.isConfirmed(read))
                let p = PuzzleFactory.make(read)
                #expect(p == PuzzleFactory.make(.custom(g)) && p.code == .custom(g) && p.rating == nil)
            }
            // Même niveau, autre dixième : accepté.
            #expect(PuzzleFactory.isConfirmed(.bank(g, tenths: t / 10 * 10 + (t + 1) % 10)))
        }
        // Note hors des niveaux de la banque : pas un code.
        let g = Grid(string: GOLDEN_FACILE)!
        for t in [0, 9, 60, 69, 255] { #expect(PuzzleCode(string: PuzzleCode.bank(g, tenths: t).string) == nil) }
        // Deux solutions, aucune solution : ni confirmé, ni jouable.
        var open = g
        for c in 0..<40 { open[c] = 0 }
        var dead = Grid()
        for c in 0..<8 { dead[c] = UInt8(c + 1) }
        dead[17] = 9
        for bad in [open, dead] {
            let code = try #require(PuzzleCode(string: PuzzleCode.bank(bad, tenths: 15).string))
            #expect(!PuzzleAnalysis.isPlayable(code) && !PuzzleFactory.isConfirmed(code))
        }
        for code in [PuzzleCode.custom(g), .level(.facile, seed: 1), .daily(Self.trial)] { #expect(!PuzzleFactory.isConfirmed(code)) }
    }

    /// Les anciens codes s'écrivent et se lisent comme avant ; aucune ancienne grille n'a de note.
    @Test func oldCodesAreUnchanged() throws {
        let day = DayStamp(year: 2026, month: 11, day: 10)!
        let old: [(PuzzleCode, String)] = [
            (.level(.facile, seed: 1), "SKN1-F-0000-0000-0000-1N"), (.level(.expert, seed: 987_654_321), "SKN1-E-0000-000X-DWT5-H9"),
            (.diaboliqueV1(seed: 3), "SKN1-X-0000-0000-0000-3F"), (.daily(day), "SKN1-J-20261110"),
            (.custom(Grid(string: GOLDEN_FACILE)!), "SKN1-C-A9B3-CVE9-CDSJ-4CB5-0GH9-4EY1-G4N4-10C1-4EW9-RCHB-K8M1-62GE"),
        ]
        for (code, s) in old {
            #expect(code.string == s)
            #expect(PuzzleCode(string: s) == code)
            #expect(PuzzleFactory.make(code).rating == nil)
        }
    }

    // MARK: - Grille du jour

    /// Tant qu'aucune date n'est choisie, rien ne change : ancien chemin, pour toutes les dates.
    @Test func withoutADateTheOldPathIsUsed() {
        #expect(DailyList.firstDay == nil, "date choisie : remplacer ce test par les grilles de la veille et du jour de bascule")
        for n in [0, 20_767, 22_000, 60_000] {
            let day = DayStamp(dayNumber: n)
            #expect(DailyList.puzzle(for: day) == nil)
            let p = PuzzleFactory.make(.daily(day)), old = PuzzleFactory.makeLevel(DailySchedule.level(for: day), seed: DailySchedule.seed(for: day))
            #expect(p.givens == old.puzzle && p.solution == old.solution && p.level == DailySchedule.level(for: day) && p.rating == nil)
        }
    }

    @Test func listStartsOnTheChosenDay() throws {
        #expect(DailyList.puzzle(for: Self.trial.adding(days: -1), firstDay: Self.trial) == nil)
        for n in [0, 1, 2, 3, 4, 5, 6, 700, 1_499] {
            let day = Self.trial.adding(days: n)
            let p = try #require(DailyList.puzzle(for: day, firstDay: Self.trial))
            try Self.check(p.givens, p.tenths, DailySchedule.level(for: day))
            let puzzle = PuzzleFactory.dailyPuzzle(day, p)
            #expect(puzzle.code == .daily(day) && puzzle.level == DailySchedule.level(for: day) && puzzle.solution.isFilled)
        }
    }

    /// Quel que soit le jour de la semaine choisi : au moins 1 506 jours sans répétition, au niveau du jour ; puis les mêmes
    /// grilles présentées autrement, sans fin.
    @Test func listLastsAndThenTurns() throws {
        #expect(DailyList.file.sections[0].starts.count == 216 * 7)
        for w in 0..<7 {
            let first = Self.trial.adding(days: w)
            var seen: Set<Grid> = []
            for n in 0..<1_506 {
                let p = try #require(DailyList.puzzle(for: first.adding(days: n), firstDay: first))
                #expect(p.tenths / 10 - 1 == DailySchedule.level(for: first.adding(days: n)).rawValue)
                seen.insert(p.givens)
            }
            #expect(seen.count == 1_506)
        }
        for n in [1_510, 1_600, 3_100] {
            let day = Self.trial.adding(days: n)
            let p = try #require(DailyList.puzzle(for: day, firstDay: Self.trial))
            // La date d'essai est un mercredi : deux jours après le début de la liste.
            let base = DailyList.file.puzzle(at: DailyList.file.sections[0].starts[(n + 2) % 1_512])
            #expect(p.givens != base.givens && p.tenths == base.tenths && p.givens.clueCount == base.givens.clueCount)
            try Self.check(p.givens, p.tenths, DailySchedule.level(for: day))
        }
    }

    // MARK: - Valeurs communes avec Kotlin

    /// `tools/puzzle-bank-corpus.txt`. À réécrire avec `BANK_RECORD=1`, seulement si la banque change d'édition.
    @Test func corpusMatches() throws {
        let url = CoachTests.corpusURL.deletingLastPathComponent().appending(path: "puzzle-bank-corpus.txt")
        var out = ["# Valeurs communes à iOS et Android (PuzzleBankTests.swift, puis le test Kotlin). Écrit par BANK_RECORD=1, ne pas modifier.",
                   "# fichier;nom;octets;somme FNV-1a 32 bits",
                   "# tirage;niveau 0-4;graine;rangs déjà donnés (de-à exclu);identifiant;recommencé;note;code;solution",
                   "# code;texte saisi;code lu (vide : refusé);note confirmée",
                   "# jour;premier jour;jour;note;grille (jours depuis le 1er janvier 1970)"]
        for (name, f) in [("puzzle-bank", Self.bank.file), ("daily-puzzles", DailyList.file)] {
            out.append("fichier;\(name);\(f.bytes.count);\(PuzzleFile.checksum(f.bytes[...]))")
        }
        for l in Self.levels {
            for (seed, given) in [(UInt64(0), 0..<0), (1, 0..<1_990), (.max, 1..<2_000), (20_270_101, 0..<2_000)] {
                let d = try #require(Self.bank.draw(l, given: Set(given.map { Self.bank.id(l, $0) }), seed: seed))
                out.append("tirage;\(l.rawValue);\(seed);\(given.lowerBound)-\(given.upperBound);\(d.id);\(d.restarted ? 1 : 0);\(d.puzzle.rating!);\(d.puzzle.code.string);\(d.puzzle.solution.string)")
            }
        }
        for code in Self.codes {
            guard case .bank(let g, let t) = code else { continue }
            let s = code.string
            let typo = String(s.dropLast()) + (s.last == "7" ? "8" : "7")
            for text in [s, s.lowercased().replacingOccurrences(of: "0", with: "O"), typo, PuzzleCode.bank(g, tenths: t / 10 % 5 * 10 + 15).string, s.replacingOccurrences(of: "-B-", with: "-C-")] {
                let read = PuzzleCode(string: text)
                out.append("code;\(text);\(read?.string ?? "");\(read.map(PuzzleFactory.isConfirmed) == true ? 1 : 0)")
            }
        }
        for first in [Self.trial, Self.trial.adding(days: 5)] {
            for n in [-1, 0, 1, 2, 3, 6, 365, 1_505, 1_512, 1_513, 5_000] {
                let day = first.adding(days: n), p = DailyList.puzzle(for: day, firstDay: first)
                out.append("jour;\(first.dayNumber);\(day.dayNumber);\(p.map { "\($0.tenths)" } ?? "");\(p?.givens.string ?? "")")
            }
        }
        if ProcessInfo.processInfo.environment["BANK_RECORD"] == "1" { try (out.joined(separator: "\n") + "\n").write(to: url, atomically: true, encoding: .utf8) }
        #expect(try String(contentsOf: url, encoding: .utf8).split(separator: "\n").map(String.init) == out)
    }
}

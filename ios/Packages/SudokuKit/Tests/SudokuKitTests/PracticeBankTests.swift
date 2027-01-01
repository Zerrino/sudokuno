import Foundation
import Testing
@testable import SudokuKit

/// La banque d'exercices `tools/coach/banque/practice-bank.txt`, commune à iOS et Android. Chaque exercice est relu depuis le départ :
/// `swift test -c release -Xswiftc -enable-testing --filter PracticeBankTests` (en Debug, un exercice par technique).
@Suite("Exercices par technique")
struct PracticeBankTests {
    static let text = (try? String(contentsOf: CoachTests.corpusURL.deletingLastPathComponent().appending(path: "coach/banque/practice-bank.txt"), encoding: .utf8)) ?? ""
    static let bank = PracticeBank(text: text)

    static func sample(_ t: Tactic) -> [PracticeExercise] {
        let list = bank.shelves[t]?.exercises ?? []
        #if DEBUG
        return Array(list.prefix(1))
        #else
        return list
        #endif
    }

    static func solution(_ e: PracticeExercise) throws -> Grid {
        let found = try #require(Solver.solutions(e.givens, limit: 2))
        try #require(found.count == 1, "\(e.tactic) : solution pas unique")
        return found[0]
    }

    /// L'état, le coup et l'usage annoncés sont vrais. Écrit sans `PracticeBank.check`, sans `PracticeExercise.step` et sans l'outil
    /// de fabrication. Rend la première faute.
    static func fault(_ e: PracticeExercise) throws -> String? {
        let found = Solver.solutions(e.givens, limit: 2) ?? []
        guard found.count == 1 else { return "solution pas unique" }
        let solution = found[0]
        for c in 0..<81 {
            if e.givens[c] != 0, e.values[c] != e.givens[c] { return "départ perdu" }
            if e.values[c] != 0 { if e.values[c] != solution[c] || e.candidates[c] != 0 { return "chiffre faux" } } else if e.candidates[c] & Sudoku.bit(solution[c]) == 0 { return "candidat juste absent" }
        }
        for p in e.placements where e.values[p.cell] != 0 || solution[p.cell] != p.digit { return "placement faux" }
        for x in e.eliminations where e.candidates[x.cell] & Sudoku.bit(x.digit) == 0 || solution[x.cell] == x.digit { return "retrait faux" }
        if e.placements.isEmpty && e.eliminations.isEmpty { return "coup vide" }

        // Depuis le départ, le Coach passe par cet état. On note la technique la plus avancée déjà jouée.
        var s = CoachSolver(e.givens), highest = -1
        while s.values != e.values || s.candidates != e.candidates {
            guard !s.isSolved, let next = s.nextStep(solution: solution) else { return "état jamais atteint" }
            highest = max(highest, next.tactic.searchRank)
            s.apply(next)
        }
        let next = s.nextStep(solution: solution), asked = s.step(using: e.tactic, solution: solution)
        let played = next?.tactic == e.tactic
        guard let move = played ? next : asked else { return "technique absente" }
        if Set(move.placements) != Set(e.placements) || Set(move.eliminations) != Set(e.eliminations) { return "autre coup" }
        let rank = e.tactic.searchRank
        switch e.usage {
        case .used:
            if !played { return "le Coach joue \(next?.tactic.rawValue ?? "rien")" }
        case .necessary:
            if highest > rank { return "une technique plus avancée a servi avant" }
            if !played, !Tactic.onDemand.contains(e.tactic), !Tactic.tiedTogether.contains(e.tactic) { return "le Coach joue \(next?.tactic.rawValue ?? "rien")" }
            // Toutes celles qui précèdent, demandées une par une (les deux essayées deux fois vont plus loin la seconde).
            let again: Set<Tactic> = [.alsXZ, .subsetCount, .fatRing, .aic, .groupedAIC]
            for t in Tactic.searchOrder.prefix(rank) where !Tactic.onDemand.contains(t) && !again.contains(t) {
                guard let before = s.step(using: t, solution: solution) else { continue }
                // Seule exception : une chaîne de gardiens trop longue à lire, que le Coach ne joue jamais (`longestGuardian`).
                if Tactic.guardianChains.contains(t), before.beats.count >= CoachBoard.longestGuardian { continue }
                return "\(t) est possible avant"
            }
        case .present:
            if played { return "présente, alors que le Coach la joue" }
        }
        if e.usage == .present, let simpler = e.simpler {
            if s.step(using: simpler, solution: solution) == nil { return "\(simpler) n'est pas possible" }
        } else if let next, next.tactic.searchRank < rank { return "plus simple non marquée : \(next.tactic)" }
        return nil
    }

    // MARK: - La banque livrée

    @Test func everyTacticHasExercises() {
        #expect(Self.bank.rejected == 0)
        for t in Tactic.allCases {
            let shelf = Self.bank.shelves[t], list = shelf?.exercises ?? []
            #expect(list.count >= (shelf?.status == .limited ? 15 : 30), "\(t) : \(list.count)")
            #expect(Set(list).count == list.count, "\(t) : doublon")
            #expect(list.allSatisfy { $0.tactic == t })
        }
    }

    /// Chaque exercice est rejoué depuis ses départs.
    @Test(arguments: Tactic.allCases) func exercisesKeepTheirPromise(_ t: Tactic) throws {
        for e in Self.sample(t) {
            let fault = try Self.fault(e)
            #expect(fault == nil, "\(t) \(e.givens.string)")
        }
    }

    /// Écrire puis relire une ligne ne change rien.
    @Test func linesAreStable() {
        var n = 0
        for t in Tactic.allCases { for e in Self.sample(t) {
            n += 1
            #expect(PracticeExercise(tactic: t, line: e.line(origin: "h")) == e)
        } }
        #expect(n >= 124)
    }

    // MARK: - Tirage

    @Test(arguments: Tactic.allCases) func drawsAlwaysHoldTheTactic(_ t: Tactic) throws {
        #if DEBUG
        let seeds = UInt64(0)..<1
        #else
        let seeds = UInt64(100)..<112
        #endif
        var puzzles = Set<Grid>()
        for seed in seeds {
            let d = try #require(Self.bank.draw(t, seed: seed), "\(t) \(seed)"), e = d.exercise
            #expect(d.step.tactic == t)
            #expect(try Self.solution(e) == d.solution)
            #expect(d.step.placements == e.placements && d.step.eliminations == e.eliminations)
            try CoachTests.check(d.step, e.solver, d.solution)
            // Ce que l'usage promet encore après transformation.
            if e.usage != .present, !Tactic.onDemand.contains(t) { #expect(e.solver.nextStep(solution: d.solution)?.tactic == t, "\(t) \(seed)") }
            // Même graine, même exercice.
            let again = try #require(Self.bank.draw(t, seed: seed))
            #expect(again.exercise == e && again.index == d.index)
            puzzles.insert(e.givens)
        }
        #expect(puzzles.count > seeds.count / 2, "\(t) : toujours les mêmes")
    }

    /// Une transformation garde la grille valide, son unicité et la validité des candidats, et garde la symétrie quand il le faut.
    @Test func movesKeepTheLogic() throws {
        for t in [Tactic.nakedPair, .xWing, .uniqueRectangle1, .gurthSymmetry, .antiGurth] {
            for (i, e) in (Self.bank.shelves[t]?.exercises ?? []).prefix(6).enumerated() {
                var rng = SeededRandom(seed: UInt64(i))
                let move = PracticeMove(for: e, rng: &rng), new = move.apply(e), solution = Grid(cells: move.apply(try Self.solution(e).cells))
                #expect(Set(move.source).count == 81 && solution.isConsistent && solution.isFilled)
                #expect(try Self.solution(new) == solution)
                #expect(new.givens.clueCount == e.givens.clueCount)
                for c in 0..<81 { #expect(new.values[c] != 0 ? new.values[c] == solution[c] : new.candidates[c] & Sudoku.bit(solution[c]) != 0) }
                for (a, b) in zip(e.eliminations, new.eliminations) { #expect(move.source[b.cell] == a.cell && move.digits[Int(a.digit)] == b.digit && new.candidates[b.cell] & Sudoku.bit(b.digit) != 0) }
                #expect(new.solver.step(using: t, solution: solution) != nil, "\(t)")
            }
        }
    }

    /// Dernière étape du moteur : la place des cases décide entre des coups de même longueur. Une variante ne promet donc que la
    /// présence, ce qui évite aussi plusieurs recherches longues par tirage.
    @Test func lastStageVariantsPromiseLess() throws {
        for t in [Tactic.krakenFish, .unitForcingChain] {
            let e = try #require(Self.bank.shelves[t]?.exercises.first { $0.usage != .present })
            var rng = SeededRandom(seed: 5)
            #expect(PracticeMove(for: e, rng: &rng).apply(e).usage == .present, "\(t)")
            for seed in UInt64(0)..<10 { #expect(try #require(Self.bank.draw(t, seed: seed)).isVariant, "\(t) \(seed)") }
        }
        let fish = try #require(Self.bank.shelves[.xWing]?.exercises.first { $0.usage != .present })
        var rng = SeededRandom(seed: 5)
        #expect(PracticeMove(for: fish, rng: &rng).apply(fish).usage == fish.usage)
    }

    // MARK: - Banque abîmée

    /// Jamais une grille sans la technique : un coup impossible est sauté, et s'il n'y a rien d'autre, le tirage rend `nil`.
    @Test func neverAGridWithoutTheTactic() throws {
        let good = try #require(Self.bank.shelves[.xWing]?.exercises.first), other = try #require(Self.bank.shelves[.fullHouse]?.exercises.first)
        // L'état d'une case pleine, rangé sous X-Wing : il faut qu'il n'en contienne pas.
        try #require(other.solver.step(using: .xWing) == nil)
        func text(_ l: [PracticeExercise]) -> String { "@xWing NOUVELLES\n" + l.map { $0.line(origin: "h") + "\n" }.joined() }
        #expect(PracticeBank(text: text([other])).draw(.xWing, seed: 1) == nil)
        for seed in UInt64(0)..<20 {
            let d = try #require(PracticeBank(text: text([other, good, other])).draw(.xWing, seed: seed))
            #expect(d.index == 1 && d.step.tactic == .xWing)
        }
        #expect(Self.bank.draw(.xWing, seed: 1) != nil && PracticeBank(text: "").draw(.xWing, seed: 1) == nil)
    }

    /// Aucune variante ne convient : la grille de la banque est rendue telle quelle, pas un échec.
    @Test func fallsBackToTheSeed() throws {
        // Une aile, dont les variantes sont souvent devancées par une autre technique de la même étape.
        var plain = 0, moved = 0
        for t in [Tactic.lWing, .hWing, .mWing] { for seed in UInt64(0)..<60 {
            let d = try #require(Self.bank.draw(t, seed: seed))
            if d.isVariant { moved += 1 } else { plain += 1; #expect(d.exercise == Self.bank.shelves[t]!.exercises[d.index]) }
        } }
        #expect(plain > 0 && moved > plain)
    }

    @Test func damagedLinesAreRefused() throws {
        let line = try #require(Self.bank.shelves[.xWing]?.exercises.first).line(origin: "h")
        #expect(PracticeExercise(tactic: .xWing, line: line) != nil)
        let parts = line.split(separator: ";", omittingEmptySubsequences: false).map(String.init)
        for (i, bad) in [(0, "z"), (1, "inconnue"), (3, String(parts[3].dropLast())), (3, "zz" + parts[3].dropFirst(2)), (3, "00" + parts[3].dropFirst(2)), (4, ""), (4, "-019"), (4, "+111"), (4, "-11")] {
            var p = parts
            p[i] = bad
            #expect(PracticeExercise(tactic: .xWing, line: p.joined(separator: ";")) == nil, "\(i) \(bad)")
        }
        #expect(PracticeExercise(tactic: .xWing, line: line + ";") == nil)
        let bank = PracticeBank(text: "# x\n@inconnue NOUVELLES\n\(line)\n@xWing NOUVELLES\n\(line)\nabîmée\n")
        #expect(bank.rejected == 3 && bank.shelves[.xWing]?.exercises.count == 1 && bank.shelves.count == 1)
    }

    /// Fautes posées exprès dans de vrais exercices : la relecture doit toutes les voir.
    @Test func theCheckSeesFaults() throws {
        let e = try #require(Self.bank.shelves[.xWing]?.exercises.first { $0.usage == .necessary }), solution = try Self.solution(e)
        #expect(try Self.fault(e) == nil)
        func with(_ usage: PracticeUsage? = nil, _ simpler: Tactic? = nil, tactic: Tactic? = nil, values: [UInt8]? = nil, candidates: [UInt16]? = nil, eliminations: [CandidateRef]? = nil) -> PracticeExercise {
            PracticeExercise(tactic: tactic ?? e.tactic, usage: usage ?? e.usage, simpler: simpler, givens: e.givens, values: values ?? e.values, candidates: candidates ?? e.candidates,
                             placements: e.placements, eliminations: eliminations ?? e.eliminations)
        }
        let empty = try #require((0..<81).first { e.values[$0] == 0 })
        var v = e.values, c = e.candidates
        v[empty] = solution[empty] % 9 + 1
        #expect(try Self.fault(with(values: v)) == "chiffre faux")
        c[empty] &= ~Sudoku.bit(solution[empty])
        #expect(try Self.fault(with(candidates: c)) == "candidat juste absent")
        c = e.candidates
        c[e.eliminations[0].cell] &= ~Sudoku.bit(e.eliminations[0].digit)
        #expect(try Self.fault(with(candidates: c)) == "retrait faux")
        #expect(try Self.fault(with(candidates: c, eliminations: Array(e.eliminations.dropFirst()) + [CandidateRef(cell: empty, digit: solution[empty])])) == "retrait faux")
        let extra = try #require((0..<81).first { c in e.values[c] == 0 && !e.eliminations.contains { $0.cell == c } })
        let wrong = try #require(Sudoku.digits(e.candidates[extra]).first { $0 != solution[extra] })
        #expect(try Self.fault(with(eliminations: [CandidateRef(cell: extra, digit: wrong)])) == "autre coup")
        #expect(try Self.fault(with(.present)) == "présente, alors que le Coach la joue")
        let fish = try #require(Self.bank.shelves[.xWing]?.exercises.first { $0.usage == .used })
        let boast = PracticeExercise(tactic: .xWing, usage: .necessary, simpler: nil, givens: fish.givens, values: fish.values, candidates: fish.candidates, placements: [], eliminations: fish.eliminations)
        #expect(try Self.fault(boast) == "une technique plus avancée a servi avant")
        let masked = try #require(Self.bank.shelves[.remotePair]?.exercises.first { $0.simpler != nil })
        let silent = PracticeExercise(tactic: .remotePair, usage: .present, simpler: nil, givens: masked.givens, values: masked.values, candidates: masked.candidates, placements: masked.placements, eliminations: masked.eliminations)
        #expect(try Self.fault(silent)?.hasPrefix("plus simple non marquée") == true)
    }

    // MARK: - Ordre du moteur

    @Test func searchOrderIsComplete() {
        #expect(Tactic.searchOrder.count == Tactic.allCases.count && Set(Tactic.searchOrder).count == Tactic.allCases.count)
        #expect(Tactic.clueCover.searchRank < Tactic.xWing.searchRank && Tactic.clueCover > .xWing)
        #expect(Tactic.tiedTogether.contains(.krakenFish) && Tactic.tiedTogether.contains(.contradictionChain))
        // Ces trois-là existent dans les étapes, mais ne sortent que demandées : dans la banque, le Coach joue toujours autre chose.
        for t in Tactic.onDemand { for e in Self.sample(t).prefix(5) { #expect(e.solver.nextStep()?.tactic != t, "\(t)") } }
    }
}

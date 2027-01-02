import Foundation
import Testing
@testable import SudokuKit

/// La campagne : plan, jugement, tirages, mélanges, grilles, progression.
/// En entier : `swift test -c release -Xswiftc -enable-testing --filter CampaignTests` (en Debug, un échantillon).
@Suite("Campagne")
struct CampaignTests {
    static let bank = CampaignBank.shared
    static let docs = CoachTests.corpusURL.deletingLastPathComponent().deletingLastPathComponent().appending(path: "ios/docs/coach/campagne.md")
    /// Techniques dont la liste de coups vient d'une énumération (`tools/coach/campagne`), et pas seulement d'un sondage.
    static let listed: [Tactic] = Campaign.main.flatMap(\.tactics)
        + [.nakedQuad, .hiddenQuad, .mWing, .sWing, .hWing, .lWing, .groupedXChain, .sashimiXWing, .sashimiSwordfish, .jellyfish, .finnedJellyfish, .sashimiJellyfish,
           .uniqueRectangle2, .uniqueRectangle3, .uniqueRectangle5, .uniqueRectangle6, .alsWWing, .alsChain, .alsAIC, .rectangleAIC]

    static func sample<T>(_ list: [T], _ n: Int = 1) -> [T] {
        #if DEBUG
        return Array(list.prefix(n))
        #else
        return list
        #endif
    }

    /// L'exercice tel qu'il est rangé, sans transformation.
    static func raw(_ e: CampaignBank.Entry) throws -> (state: PracticeExercise, solution: Grid) {
        let s = try #require(bank.state(e), "\(e.tactic) \(e.id) : état introuvable, refaire campaign.txt")
        return (s, try PracticeBankTests.solution(s))
    }

    static func ref(_ c: Int, _ d: UInt8) -> CandidateRef { CandidateRef(cell: c, digit: d) }

    // MARK: - Plan

    @Test func everyTacticIsInThePlanOnce() {
        let all = Campaign.Chapter.allCases.flatMap(\.tactics)
        #expect(all.count == 124 && Set(all) == Set(Tactic.allCases) && Tactic.allCases.count == 124)
        #expect(Campaign.main.count == 9 && Campaign.main.flatMap(\.tactics).count == 40)
        #expect(Campaign.master.count == 8 && Campaign.master.flatMap(\.tactics).count == 84)
        for c in Campaign.Chapter.allCases { for t in c.tactics { #expect(Campaign.chapter(of: t) == c) } }
        #expect(Campaign.main.reduce(0) { $0 + $1.tactics.count * ($1.guidedCount + $1.soloCount) } == 200)
        #expect(Campaign.main.reduce(0) { $0 + $1.mixedCount } == 45 && Campaign.main.reduce(0) { $0 + $1.gridCount } == 9)
        #expect(Campaign.master.allSatisfy { $0.guidedCount == 0 && $0.soloCount == 3 && $0.mixedCount == 0 && $0.gridCount == 0 })
    }

    /// Titres, ordre et effectifs, relus dans le plan validé.
    @Test func chaptersFollowTheDocument() throws {
        let rows = try String(contentsOf: Self.docs, encoding: .utf8).split(separator: "\n").filter { $0.hasPrefix("|") }
            .map { $0.split(separator: "|").map { $0.trimmingCharacters(in: .whitespaces) } }
        for (i, c) in Campaign.main.enumerated() {
            let row = try #require(rows.first { $0[0] == "\(i + 1). \(c.title)" }, "\(c)")
            #expect(c.tactics.map { "`\($0.rawValue)`" }.joined(separator: ", ") == row[1])
        }
        for c in Campaign.master {
            let row = try #require(rows.first { $0[0] == c.title }, "\(c)")
            #expect(row[1] == "\(c.tactics.count)")
            for name in row[2].split(separator: "`").map(String.init) { if let t = Tactic(rawValue: name) { #expect(c.tactics.contains(t), "\(c) \(t)") } }
        }
    }

    /// Ces noms sont dans les sauvegardes : en changer un ferait perdre sa progression au joueur.
    @Test func identifiersNeverChange() {
        #expect(Campaign.Chapter.allCases.map(\.rawValue) == ["firstSteps", "firstNotes", "groups", "oneDigit", "wings", "oneSolution", "fishAndColors", "lockedSets", "chains",
            "masterWings", "masterOneDigit", "masterFish", "masterUniqueness", "masterSymmetry", "masterSets", "masterExtreme", "masterLastResort"])
        #expect(CampaignBank.hash([]) == "811c9dc5" && CampaignBank.hash(Array("a".utf8)) == "e40c292c")
    }

    // MARK: - Jugement, cas par cas

    /// Une petite position inventée : solution connue, candidats choisis à la main.
    struct Board {
        var solution = Grid(string: "534678912672195348198342567859761423426853791713924856961537284287419635345286179")!
        var candidates = [UInt16](repeating: 0, count: 81)
        init(_ open: [Int: [UInt8]]) { for (c, ds) in open { candidates[c] = ds.reduce(0) { $0 | Sudoku.bit($1) } } }
        func judge(_ place: [(Int, UInt8)] = [], _ out: [(Int, UInt8)] = [], _ moves: [CampaignMove]) -> CampaignJudgement {
            CampaignJudge.judge(placements: place.map { Placement(cell: $0.0, digit: $0.1) }, eliminations: out.map { ref($0.0, $0.1) }, moves: moves, candidates: candidates, solution: solution)
        }
    }

    static func cut(_ out: [(Int, UInt8)]) -> CampaignMove { CampaignMove(tactic: .nakedPair, eliminations: out.map { ref($0.0, $0.1) }) }

    @Test func verdicts() {
        // Cases 0 (solution 5), 1 (3), 2 (4), 40 (5).
        let b = Board([0: [5, 1, 2], 1: [3, 1, 2], 2: [4, 1, 2, 8], 40: [5, 7, 9]])
        let asked = Self.cut([(0, 1), (1, 1)]), other = Self.cut([(2, 8)])
        let moves = [asked, other]
        #expect(b.judge([], [], moves).verdict == .nothing)
        #expect(b.judge([], [(0, 1), (1, 1)], moves) == CampaignJudgement(verdict: .asked, move: asked))
        #expect(b.judge([], [(1, 1)], moves) == CampaignJudgement(verdict: .incomplete, move: asked, missing: [Self.ref(0, 1)]))
        #expect(b.judge([], [(2, 8)], moves) == CampaignJudgement(verdict: .other, move: other))
        #expect(b.judge([], [(40, 7)], moves).verdict == .unrelated)
        #expect(b.judge([], [(40, 5)], moves) == CampaignJudgement(verdict: .wrong, wrong: [Self.ref(40, 5)]))
        // Le coup est là : le reste, juste, ne l'annule pas. Mais un seul retrait faux suffit.
        #expect(b.judge([], [(0, 1), (1, 1), (40, 7)], moves) == CampaignJudgement(verdict: .asked, move: asked, extra: [Self.ref(40, 7)]))
        #expect(b.judge([], [(0, 1), (1, 1), (40, 5)], moves) == CampaignJudgement(verdict: .wrong, wrong: [Self.ref(40, 5)]))
        // Un candidat déjà absent ne compte ni pour ni contre.
        #expect(b.judge([], [(0, 9)], moves).verdict == .nothing)
        #expect(Set(CampaignJudgement.Verdict.allCases.filter(\.succeeds)) == [.asked, .other])
    }

    @Test func placingIsRemovingTheRest() {
        let b = Board([0: [5, 1], 1: [3, 1, 2], 2: [4], 10: [5, 7]])
        // Le retrait demandé laisse un seul candidat : poser ce chiffre, c'est faire le coup.
        let cut = Self.cut([(0, 1)])
        #expect(b.judge([(0, 5)], [], [cut]).verdict == .asked)
        // Ce chiffre ferme aussi des places ailleurs : une conséquence, pas un retrait en plus.
        #expect(b.judge([(0, 5)], [(10, 5)], [cut]) == CampaignJudgement(verdict: .asked, move: cut))
        // Le coup demandé pose un chiffre : retirer tous les autres candidats revient au même, en retirer une partie le commence.
        let place = CampaignMove(tactic: .bugPlusOne, placements: [Placement(cell: 1, digit: 3)])
        #expect(b.judge([(1, 3)], [], [place]).verdict == .asked)
        #expect(b.judge([], [(1, 1), (1, 2)], [place]).verdict == .asked)
        #expect(b.judge([], [(1, 1)], [place]) == CampaignJudgement(verdict: .incomplete, move: place, missing: [Self.ref(1, 2)]))
        // Un singleton n'a rien à retirer : il faut le poser.
        let single = CampaignMove(tactic: .nakedSingle, placements: [Placement(cell: 2, digit: 4)])
        #expect(b.judge([], [(1, 1)], [single]).verdict == .unrelated)
        #expect(b.judge([(2, 4)], [], [single]).verdict == .asked)
        #expect(b.judge([(0, 5)], [], [single]).verdict == .unrelated)
        #expect(b.judge([(2, 8)], [], [single]) == CampaignJudgement(verdict: .wrong, wrong: [Self.ref(2, 8)]))
        // Poser un chiffre juste trouvé autrement n'est pas « commencer » un coup qui touche la même case.
        #expect(b.judge([(1, 3)], [], [Self.cut([(1, 1), (10, 7)])]).verdict == .unrelated)
    }

    @Test func consequencesAreNotExtra() {
        // 5 en case 0 : les 5 des cases qu'elle voit tombent tout seuls.
        let b = Board([0: [5, 1], 3: [6, 5], 40: [5, 7]])
        let j = b.judge([(0, 5)], [(3, 5)], [CampaignMove(tactic: .bugPlusOne, placements: [Placement(cell: 0, digit: 5)])])
        #expect(j.verdict == .asked && j.extra.isEmpty)
        // La conséquence d'un chiffre sans rapport ne commence pas un coup.
        #expect(b.judge([(0, 5)], [(3, 5)], [Self.cut([(3, 5), (40, 7)])]).verdict == .unrelated)
    }

    @Test func halfOfTwoMovesIsIncomplete() {
        let b = Board([0: [5, 1, 2], 1: [3, 1, 2], 2: [4, 1, 2, 8]])
        let asked = Self.cut([(0, 1), (1, 1)]), other = Self.cut([(1, 2), (2, 2), (2, 8)])
        #expect(b.judge([], [(0, 1), (2, 8)], [asked, other]).move == asked)
        let j = b.judge([], [(0, 1), (2, 8), (2, 2)], [asked, other])
        #expect(j.verdict == .incomplete && j.move == other && j.missing == [Self.ref(1, 2)])
    }

    // MARK: - Jugement, sur toute la banque

    /// Chaque coup connu est accepté ; ses morceaux ne sont jamais « sans rapport » ni faux ; « faux » veut toujours dire contraire à la solution.
    @Test(arguments: Tactic.allCases) func knownMovesAreJudgedFairly(_ t: Tactic) throws {
        var rng = SeededRandom(seed: 3)
        for (k, e) in Self.sample(Self.bank.lessons[t] ?? []).enumerated() {
            let x = try #require(CampaignBank.exercise(try Self.raw(e).state, e, Campaign.chapter(of: t)!, .solo, &rng))
            try Self.checkJudge(x, seed: UInt64(k))
        }
    }

    @Test(arguments: Campaign.main) func mixedMovesAreJudgedFairly(_ c: Campaign.Chapter) throws {
        var rng = SeededRandom(seed: 4)
        for (k, e) in Self.sample(Self.bank.mixes[c] ?? [], 2).enumerated() {
            try Self.checkJudge(try #require(CampaignBank.exercise(try Self.raw(e).state, e, c, .mixed, &rng)), seed: UInt64(k))
        }
    }

    static func checkJudge(_ x: CampaignExercise, seed: UInt64) throws {
        let p = x.practice, name = "\(x.tactic) \(x.id)"
        /// La grille du joueur après ces gestes, comme l'écran la donne.
        func judge(_ place: [Placement], _ out: [CandidateRef]) -> CampaignJudgement {
            var v = p.values, c = p.candidates
            for a in place { v[a.cell] = a.digit; c[a.cell] = 0 }
            for r in out { c[r.cell] &= ~Sudoku.bit(r.digit) }
            return x.judge(values: v, candidates: x.showsCandidates ? c : nil)
        }
        #expect(judge([], []).verdict == .nothing)
        #expect(x.moves[0] == CampaignMove(x.step) && judge(x.step.placements, x.step.eliminations).verdict == .asked, "\(name)")
        for m in x.moves {
            #expect(m.placements.allSatisfy { x.solution[$0.cell] == $0.digit } && m.eliminations.allSatisfy { x.solution[$0.cell] != $0.digit && p.candidates[$0.cell] & Sudoku.bit($0.digit) != 0 }, "\(name) : coup contraire à la solution")
            let j = judge(m.placements, m.eliminations)
            #expect(j.verdict.succeeds && j.extra.isEmpty, "\(name) \(m.code)")
            for skip in m.eliminations.indices where m.eliminations.count > 1 {
                var part = m.eliminations
                part.remove(at: skip)
                let j = judge([], part)
                #expect(j.verdict == .incomplete || j.verdict.succeeds, "\(name) \(m.code)")
                if j.verdict == .incomplete { #expect(!j.missing.isEmpty && j.missing.allSatisfy { x.solution[$0.cell] != $0.digit }) }
            }
        }
        // Gestes au hasard : « faux » si et seulement si la solution dit le contraire.
        var rng = SeededRandom(seed: seed)
        let empty = (0..<81).filter { p.values[$0] == 0 }
        for _ in 0..<40 {
            let c = empty[rng.next(below: empty.count)], ds = Sudoku.digits(p.candidates[c]), d = ds[rng.next(below: ds.count)]
            let place = !x.showsCandidates || rng.nextBool(), right = (x.solution[c] == d) == place
            let j = place ? judge([Placement(cell: c, digit: d)], []) : judge([], [ref(c, d)])
            #expect((j.verdict == .wrong) == !right, "\(name) \(c) \(d) \(place)")
            if !right { #expect(j.wrong == [ref(c, d)]) }
        }
    }

    /// Le Coach, devant d'autres présentations du même état : ses coups sont-ils tous connus ? Oui pour les techniques énumérées. Pour les
    /// autres, on compte.
    @Test func coachMovesAreKnown() throws {
        var unknown: [Tactic: Int] = [:], tried: [Tactic: Int] = [:]
        for t in Self.sample(Tactic.allCases, 30) { for (i, e) in Self.sample(Self.bank.lessons[t] ?? []).enumerated() {
            let (state, solution) = try Self.raw(e)
            var rng = SeededRandom(seed: 0xF2E5 + UInt64(i))
            for _ in 0..<(Self.listed.contains(t) ? 12 : 3) {
                let move = PracticeMove(for: state, rng: &rng), v = move.apply(state), full = Grid(cells: move.apply(solution.cells))
                guard let s = v.solver.step(using: t, solution: full) else { continue }
                let j = CampaignJudge.judge(placements: s.placements, eliminations: s.eliminations, moves: e.moves.map(move.apply), candidates: v.candidates, solution: full)
                tried[t, default: 0] += 1
                if !j.verdict.succeeds || !j.extra.isEmpty { unknown[t, default: 0] += 1 }
            }
        } }
        for t in Self.listed { #expect(unknown[t] == nil, "\(t)") }
        let all = tried.values.reduce(0, +), missed = unknown.values.reduce(0, +)
        print("coups du Coach inconnus : \(missed) sur \(all) ; " + unknown.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)/\(tried[$0.key]!)" }.joined(separator: ", "))
        #expect(missed * 50 <= all)
    }

    // MARK: - Banque

    @Test func theBankIsComplete() throws {
        #expect(Self.bank.rejected == 0)
        var ids: [String: Tactic] = [:]
        for t in Tactic.allCases { for e in PracticeBank.shared.shelves[t]!.exercises { #expect(ids.updateValue(t, forKey: CampaignBank.id(e)) == nil, "deux exercices de même identifiant") } }
        for c in Campaign.Chapter.allCases {
            var mixed = Set<String>()
            for e in Self.bank.mixes[c] ?? [] { #expect(mixed.insert(e.id).inserted && c.tactics.contains(e.tactic)) }
            for t in c.tactics {
                let l = Self.bank.lessons[t] ?? []
                #expect(l.count >= (c.isMaster ? 17 : 20), "\(t)")
                #expect(Set(l.map(\.id)).count == l.count && l.allSatisfy { $0.tactic == t && !mixed.contains($0.id) && Self.bank.state($0) != nil })
                if !c.isMaster { #expect((Self.bank.mixes[c] ?? []).count { $0.tactic == t } == 10, "\(t)") }
            }
            #expect((Self.bank.grids[c]?.count ?? 0) == (c.isMaster ? 0 : 20), "\(c)")
        }
    }

    /// Ceux à un seul coup d'abord, et dans chaque groupe les cases vides augmentent.
    @Test func readableExercisesComeFirst() throws {
        for t in Campaign.main.flatMap(\.tactics) {
            var last = [0, 0]
            for e in Self.bank.lessons[t]! {
                let a = Set(e.moves[0].eliminations)
                let rival = e.moves.dropFirst().contains { m in t.isPlacement || !(a.isSubset(of: m.eliminations) || a.isSuperset(of: m.eliminations)) || !m.placements.isEmpty }
                let key = [rival && e.moves.count > 1 ? 1 : 0, Self.bank.state(e)!.values.count { $0 == 0 }]
                #expect(!key.lexicographicallyPrecedes(last), "\(t) \(e.id)")
                last = key
            }
        }
    }

    /// Chapitre 1 : rien d'affiché, donc tout se lit sur les chiffres posés. Vérifié sans aucune fonction du Coach.
    @Test func firstChapterIsVisibleOnDigitsAlone() throws {
        for e in Campaign.Chapter.firstSteps.tactics.flatMap({ Self.bank.lessons[$0]! }) + Self.bank.mixes[.firstSteps]! {
            let (s, _) = try Self.raw(e), p = try #require(e.moves[0].placements.first), v = s.values
            func blocked(_ c: Int, _ d: UInt8) -> Bool { v[c] != 0 || (0..<81).contains { v[$0] == d && Sudoku.sees($0, c) } }
            func only(_ units: Range<Int>) -> Bool { units.contains { u in Sudoku.units[u].contains(p.cell) && Sudoku.units[u].allSatisfy { $0 == p.cell || blocked($0, p.digit) } } }
            #expect(v[p.cell] == 0 && !blocked(p.cell, p.digit))
            switch e.tactic {
            case .fullHouse: #expect(Sudoku.units.contains { u in u.contains(p.cell) && u.count { v[$0] == 0 } == 1 })
            case .hiddenSingleBox: #expect(only(18..<27))
            case .hiddenSingleLine: #expect(only(0..<18) && !only(18..<27))
            default: #expect((UInt8(1)...9).allSatisfy { $0 == p.digit || blocked(p.cell, $0) } && !only(0..<27))
            }
            for c in 0..<81 where v[c] == 0 { for d in UInt8(1)...9 { #expect((s.candidates[c] & Sudoku.bit(d) != 0) == !blocked(c, d)) } }
        }
    }

    // MARK: - Mélanges

    /// Sous plusieurs présentations : le coup le plus simple est d'une technique du chapitre, et tous les coups acceptés sont de techniques déjà vues.
    @Test(arguments: Campaign.main) func mixesNeedOnlyWhatWasSeen(_ c: Campaign.Chapter) throws {
        for (i, e) in Self.sample(Self.bank.mixes[c]!, 3).enumerated() {
            let (state, _) = try Self.raw(e)
            #expect(state.usage != .present)
            var rng = SeededRandom(seed: UInt64(i))
            for _ in 0..<5 {
                let x = try #require(CampaignBank.exercise(state, e, c, .mixed, &rng)), next = try #require(x.practice.solver.nextStep(solution: x.solution))
                #expect(next.tactic == e.tactic && c.tactics.contains(next.tactic) && x.step.tactic == next.tactic, "\(c) \(e.id)")
                #expect(x.moves.allSatisfy { c.learned.contains($0.tactic) })
                for t in c.learned { // toute technique vue que le Coach trouve ici est acceptée
                    guard let s = x.practice.solver.step(using: t) else { continue }
                    let j = CampaignJudge.judge(placements: s.placements, eliminations: s.eliminations, moves: x.moves, candidates: x.practice.candidates, solution: x.solution)
                    #expect(j.verdict.succeeds, "\(c) \(e.id) \(t)")
                    // Essayées deux fois par le Coach : les grands ensembles et les longues chaînes viennent après leur première place.
                    if ![.alsXZ, .fatRing, .aic, .groupedAIC].contains(t) { #expect(t.searchRank >= next.tactic.searchRank, "\(c) \(e.id) \(t)") }
                }
            }
        }
    }

    @Test func mixedSetsCoverTheChapter() throws {
        for c in Campaign.main {
            var p = CampaignProgress(), tactics: [Tactic] = []
            for k in 0..<c.mixedCount {
                let x = try #require(Self.bank.mixed(c, progress: p, seed: UInt64(k)))
                #expect(x.role == .mixed && !x.isNamed)
                tactics.append(x.tactic); p.begin(x); p.finish(x, aided: false)
            }
            #expect(Set(tactics) == Set(c.tactics) && p.mixedDone(c) == 5)
        }
    }

    // MARK: - Grilles

    @Test(arguments: Campaign.main) func gridsNeedTheirChapter(_ c: Campaign.Chapter) throws {
        func play(_ g: Grid, _ allowed: [Tactic]) -> (solved: Bool, used: Set<Tactic>, values: [UInt8]) {
            var s = CoachSolver(g), used = Set<Tactic>()
            while let step = s.nextStep(among: allowed) { used.insert(step.tactic); s.apply(step) }
            return (s.isSolved, used, s.values)
        }
        let before = c.previous?.learned ?? []
        var served = Set<Tactic>()
        for (i, e) in Self.sample(Self.bank.grids[c]!, 2).enumerated() {
            let solution = try #require(Solver.solutions(e.givens, limit: 2).flatMap { $0.count == 1 ? $0[0] : nil }, "solution pas unique")
            #expect((0..<81).allSatisfy { (e.givens[$0] == 0) == (e.givens[80 - $0] == 0) }, "départs pas symétriques")
            let whole = play(e.givens, c.learned)
            #expect(whole.solved && whole.values == solution.cells && Set(e.tactics) == whole.used.intersection(c.tactics) && !e.tactics.isEmpty)
            #expect(!play(e.givens, before).solved, "\(c) : les chapitres d'avant suffisent")
            served.formUnion(e.tactics)
            // Présentations que l'app peut donner, avec d'autres graines que celles de l'outil.
            var rng = SeededRandom(seed: 900 + UInt64(i))
            for _ in 0..<4 {
                let g = PuzzleVariant(rng: &rng).apply(e.givens)
                #expect(play(g, c.learned).solved && !play(g, before).solved, "\(c) \(e.id)")
            }
        }
        #if !DEBUG
        #expect(served == Set(c.tactics))
        #endif
        let d = try #require(Self.bank.grid(c, progress: CampaignProgress(), seed: 5))
        #expect(Solver.solutions(d.givens, limit: 2) == [d.solution] && d.nextStep(CoachSolver(d.givens)) != nil)
    }

    /// Une grille de la campagne n'est ni un exercice, ni une grille des niveaux, ni une Légende.
    @Test func gridsAreTheirOwn() throws {
        var seen = Set<Grid>()
        func key(_ g: Grid) -> Grid { PuzzleCanon.canonical(g, solution: Solver.solve(g)!).solution }
        for g in Self.bank.grids.values.flatMap({ $0 }) { #expect(seen.insert(key(g.givens)).inserted) }
        #if !DEBUG
        for s in PuzzleFile.bundled("puzzle-bank").sections { for k in stride(from: 0, to: s.starts.count, by: 7) { #expect(!seen.contains(key(PuzzleFile.bundled("puzzle-bank").puzzle(at: s.starts[k]).givens))) }; break }
        #endif
        for l in Legends.all { #expect(!seen.contains(key(l.givens))) }
    }

    /// `nextStep(among:)` avec tout le catalogue rend le même coup que le Coach, tant qu'aucune étape à égalité n'entre en jeu.
    @Test func restrictedSearchKeepsTheOrder() throws {
        for c in Campaign.main { for e in Self.sample(Self.bank.grids[c]!, 1).prefix(3) {
            var s = CoachSolver(e.givens)
            while !s.isSolved, let next = s.nextStep(upTo: .groupedAIC), let same = s.nextStep(among: Tactic.allCases.filter { $0 <= .groupedAIC }) {
                #expect(CoachTests.text(next) == CoachTests.text(same))
                s.apply(next)
            }
            #expect(s.isSolved)
        } }
    }

    // MARK: - Tirage

    @Test func drawsNeverRepeatTooEarly() throws {
        for t in [Tactic.nakedSingle, .xWing, .alsXZ, .forcingNet] {
            let n = Self.bank.lessons[t]!.count
            var p = CampaignProgress(), ids: [String] = []
            for k in 0..<(n + 3) {
                let x = try #require(Self.bank.exercise(t, role: .solo, progress: p, seed: UInt64(k)))
                let again = try #require(Self.bank.exercise(t, role: .solo, progress: p, seed: UInt64(k)))
                #expect(again.practice == x.practice && again.moves == x.moves && again.id == x.id)
                ids.append(x.id); p.begin(x); p.finish(x, aided: true)
            }
            #expect(Set(ids.prefix(n)).count == n, "\(t) : redonné trop tôt")
            #expect(Set(ids.suffix(3)).count == 3)
            // Des plus lisibles aux plus chargés : jamais plus loin que la fenêtre.
            for (k, id) in ids.prefix(5).enumerated() { #expect(Self.bank.lessons[t]!.firstIndex { $0.id == id }! < k + 3) }
            #expect(p.soloDone(t) == 0)
        }
    }

    /// Un exercice réussi ne revient pas tant qu'il en reste un autre, même quand tous ont été montrés.
    @Test func solvedExercisesStayAway() throws {
        var p = CampaignProgress(), solved = Set<String>()
        for k in 0..<60 {
            let x = try #require(Self.bank.exercise(.xWing, role: k < 2 ? .guided : .solo, progress: p, seed: UInt64(k)))
            #expect(!solved.contains(x.id))
            p.begin(x)
            if k < 5 { p.finish(x, aided: false); solved.insert(x.id) }
        }
        #expect(p.isAcquired(.xWing))
    }

    /// La zone aide sans donner la case.
    @Test func zonesDoNotGiveTheAnswer() throws {
        for t in Campaign.main.flatMap(\.tactics) { for e in Self.sample(Self.bank.lessons[t]!) {
            let (s, solution) = try Self.raw(e), step = try #require(PracticeBank.check(s, solution)), zone = CampaignExercise.zone(step, s.values)
            let cells = Set(zone.flatMap { Sudoku.units[$0] }), targets = Set(step.placements.map(\.cell) + step.eliminations.map(\.cell))
            #expect(!zone.isEmpty && Set(zone).count == zone.count && !cells.isDisjoint(with: step.overview.cells + step.overview.otherCells + Array(targets)), "\(t)")
            // Deux zones ne se croisent jamais sur une case du coup : ce croisement la montrerait.
            #expect(!targets.union(step.overview.cells).contains { c in zone.count { Sudoku.units[$0].contains(c) } > 1 }, "\(t) \(e.id)")
            #expect(cells.count { s.values[$0] == 0 && !targets.contains($0) } >= 2 || s.values.count { $0 == 0 } < 12, "\(t) \(e.id)")
        } }
    }

    @Test func helpComesInThreeSteps() throws {
        for t in Campaign.main.flatMap(\.tactics) + [.skLoop] {
            let x = try #require(Self.bank.exercise(t, role: .guided, progress: CampaignProgress(), seed: 1))
            let (a, b, c) = (x.help(.zone), x.help(.pattern), x.help(.explanation))
            #expect(a.units == x.zone && a.beats.isEmpty && a.paint == nil && a.digit == nil)
            #expect(c.beats == x.step.beats)
            if t.isPlacement {
                #expect(b.beats.isEmpty && b.paint?.showsResult == false && b.paint!.on.isEmpty)
                #expect((b.digit == nil) == [.fullHouse, .nakedSingle].contains(t))
                if b.digit != nil { #expect(!b.paint!.cells.contains(x.step.placements[0].cell)) }
            } else { #expect(!b.beats.isEmpty && b.beats.allSatisfy { $0.role == .look && !$0.paint.showsResult }) }
        }
    }

    // MARK: - Progression

    static func play(_ p: inout CampaignProgress, _ c: Campaign.Chapter, lessons: Bool = true, mixed: Bool = true, grid: Bool = true) throws {
        if lessons { for t in c.tactics { for k in 0..<(c.guidedCount + c.soloCount) {
            let x = try #require(bank.exercise(t, role: k < c.guidedCount ? .guided : .solo, progress: p, seed: UInt64(k)))
            p.begin(x); p.finish(x, aided: false)
        } } }
        if mixed { for k in 0..<c.mixedCount { let x = try #require(bank.mixed(c, progress: p, seed: UInt64(k))); p.begin(x); p.finish(x, aided: false) } }
        if grid, c.gridCount > 0 { let g = try #require(bank.grid(c, progress: p, seed: 1)); p.begin(g); p.finish(g) }
    }

    @Test func chaptersOpenInOrder() throws {
        var p = CampaignProgress()
        func open() -> [Campaign.Chapter] { Campaign.main.filter(p.isOpen) }
        #expect(open() == [.firstSteps] && Campaign.master.allSatisfy(p.isOpen))
        try Self.play(&p, .firstSteps, mixed: false)
        #expect(open() == [.firstSteps] && !p.isFinished(.firstSteps) && p.isAcquired(.nakedSingle))
        try Self.play(&p, .firstSteps, lessons: false, grid: false)
        #expect(open() == [.firstSteps, .firstNotes] && p.isFinished(.firstSteps))
        // « Je connais déjà » : les mélanges seuls ouvrent la suite, sans rien marquer d'acquis.
        try Self.play(&p, .firstNotes, lessons: false, grid: false)
        #expect(open() == [.firstSteps, .firstNotes, .groups] && !p.isFinished(.firstNotes) && !p.isAcquired(.pointing))
        // Avec des aides, rien ne compte, et l'exercice suivant est un autre.
        let x = try #require(Self.bank.mixed(.groups, progress: p, seed: 1))
        p.begin(x)
        #expect(!p.finish(x, aided: true) && p.mixedDone(.groups) == 0)
        #expect(try #require(Self.bank.mixed(.groups, progress: p, seed: 1)).id != x.id)
        // Des mélanges réussis plus loin n'ouvrent rien tant que le chemin n'est pas continu.
        var far = CampaignProgress()
        try Self.play(&far, .wings, lessons: false, grid: false)
        #expect(Campaign.main.filter(far.isOpen) == [.firstSteps])
        try Self.play(&p, .masterSymmetry)
        #expect(p.isFinished(.masterSymmetry) && p.isAcquired(.clueCover))
    }

    @Test func stagesFollowTheLesson() throws {
        var p = CampaignProgress(), stages: [CampaignProgress.Stage] = [p.stage(.xWing)]
        p.readLesson(.xWing)
        for k in 0..<5 {
            stages.append(p.stage(.xWing))
            let x = try #require(Self.bank.exercise(.xWing, role: p.stage(.xWing) == .guided ? .guided : .solo, progress: p, seed: UInt64(k)))
            p.begin(x); p.finish(x, aided: false)
        }
        #expect(stages + [p.stage(.xWing)] == [.lesson, .guided, .guided, .solo, .solo, .solo, .acquired])
        p.readLesson(.skLoop)
        #expect(p.stage(.skLoop) == .solo)
    }

    @Test func mergingLosesNothing() throws {
        var common = CampaignProgress()
        try Self.play(&common, .firstSteps)
        var a = common, b = common, c = CampaignProgress()
        try Self.play(&a, .firstNotes, lessons: false)
        let x = try #require(Self.bank.exercise(.xyWing, role: .solo, progress: b, seed: 1)), y = try #require(Self.bank.exercise(.xyWing, role: .solo, progress: b, seed: 2))
        try #require(x.id != y.id)
        b.readLesson(.xyWing); b.begin(x); b.finish(x, aided: false)
        c.begin(y); c.finish(y, aided: false)
        let m = a.merged(with: b).merged(with: c)
        #expect(m == c.merged(with: b).merged(with: a) && m == a.merged(with: b.merged(with: c)) && m.merged(with: m) == m && m.merged(with: a) == m)
        #expect(m.soloDone(.xyWing) == 2 && m.isFinished(.firstSteps) && m.isOpen(.groups) && m.lessons == ["xyWing"])
        for id in Set(a.seen.keys).union(b.seen.keys).union(c.seen.keys) { #expect(m.seen[id]! >= max(a.seen[id] ?? 0, b.seen[id] ?? 0, c.seen[id] ?? 0)) }
    }

    @Test func savesAreTolerant() throws {
        func read(_ s: String) throws -> CampaignProgress { try JSONDecoder().decode(CampaignProgress.self, from: Data(s.utf8)) }
        #expect(try read("{}") == CampaignProgress() && read("[]") == CampaignProgress() && read("3") == CampaignProgress())
        // Une technique d'une version future reste ; un champ inconnu ou illisible n'emporte pas les autres.
        let p = try read(#"{"solo":{"xWing":["a","b"],"future":["c"]},"guided":7,"seen":{"a":2,"b":-1},"neuf":{"x":[1]},"lessons":null}"#)
        #expect(p.soloDone(.xWing) == 2 && p.solo["future"] == ["c"] && p.seen == ["a": 2] && p.guided.isEmpty && p.lessons.isEmpty)
        var full = CampaignProgress()
        try Self.play(&full, .firstSteps)
        full.readLesson(.pointing)
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let data = try encoder.encode(full)
        #expect(try JSONDecoder().decode(CampaignProgress.self, from: data) == full && encoder.encode(full) == data)
        // Un compteur abîmé ne fait pas planter le tirage suivant.
        let ids = Self.bank.lessons[.xWing]!.map { "\"\($0.id)\":9223372036854775807" }.joined(separator: ",")
        var huge = try read("{\"seen\":{\(ids)}}")
        let x = try #require(Self.bank.exercise(.xWing, role: .solo, progress: huge, seed: 1))
        huge.begin(x)
        #expect(huge.seen[x.id] == 1000)
    }

    // MARK: - Fichier abîmé

    @Test func damagedLinesAreRefused() throws {
        let e = Self.bank.lessons[.xWing]![0], good = "\(e.id) \(e.moves.map(\.code).joined(separator: " "))"
        func bank(_ body: String, head: String = "campaign 1") -> CampaignBank { CampaignBank(text: head + "\n" + body + "\n", practice: .shared) }
        #expect(bank("@exercices xWing\n" + good).lessons[.xWing] == [e] && bank("@exercices xWing\n" + good).rejected == 0)
        for bad in [e.id, "\(e.id) 0", "\(e.id) zz", "\(e.id) =", "\(e.id) ms", "\(e.id) inconnue: 00", "court 00", "\(e.id) 0=0"] { #expect(bank("@exercices xWing\n" + bad).rejected == 1, "\(bad)") }
        #expect(bank("@exercices inconnue\n" + good).rejected == 2 && bank("@autre xWing\n" + good).rejected == 2)
        #expect(bank("@grilles wings\n" + String(repeating: "0", count: 80) + " xyWing").rejected == 1 && bank("@grilles wings\n" + String(repeating: "0", count: 81) + " rien").rejected == 1)
        #expect(bank("@exercices xWing\n" + good, head: "campaign 2").lessons.isEmpty)
        // Un identifiant sans exercice est sauté ; s'il n'y a rien d'autre, rien n'est donné.
        #expect(bank("@exercices xWing\n00000000 00\n" + good).exercise(.xWing, role: .solo, progress: CampaignProgress(), seed: 1)?.id == e.id)
        #expect(bank("@exercices xWing\n00000000 00").exercise(.xWing, role: .solo, progress: CampaignProgress(), seed: 1) == nil)
        for m in e.moves { #expect(CampaignMove(tactic: .xWing, code: m.code) == m) }
        #expect(Self.bank.exercise(.xWing, role: .mixed, progress: CampaignProgress(), seed: 1) == nil && Self.bank.mixed(.masterFish, progress: CampaignProgress(), seed: 1) == nil)
    }

    #if !DEBUG
    /// Temps d'un tirage et d'un jugement, pour le rapport. Aucune limite stricte : la machine est partagée.
    @Test func timings() throws {
        _ = Self.bank
        let clock = ContinuousClock()
        func ms(_ d: Duration) -> Double { Double(d.components.attoseconds) / 1e15 + Double(d.components.seconds) * 1000 }
        func text(_ l: [Double]) -> String { String(format: "moyenne %.3f ms, pire %.2f ms", l.reduce(0, +) / Double(l.count), l.max()!) }
        for (name, list) in [("parcours", Campaign.main.flatMap(\.tactics)), ("Maître", Campaign.master.flatMap(\.tactics))] {
            var draw: [Double] = [], judge: [Double] = []
            for t in list { for k in 0..<5 {
                var x: CampaignExercise?
                draw.append(ms(clock.measure { x = Self.bank.exercise(t, role: .solo, progress: CampaignProgress(), seed: UInt64(k)) }))
                var v = x!.practice.values
                let c = (0..<81).first { v[$0] == 0 }!
                v[c] = x!.solution[c]
                judge.append(ms(clock.measure { _ = x!.judge(values: v, candidates: x!.practice.candidates) }))
            } }
            print("temps \(name) : tirage \(text(draw)) ; jugement \(text(judge))")
        }
        print("temps mélange : " + text(Campaign.main.flatMap { c in (0..<5).map { k in ms(clock.measure { _ = Self.bank.mixed(c, progress: CampaignProgress(), seed: UInt64(k)) }) } }))
        print("temps grille : " + text(Campaign.main.flatMap { c in (0..<5).map { k in ms(clock.measure { _ = Self.bank.grid(c, progress: CampaignProgress(), seed: UInt64(k)) }) } }))
        let text0 = try String(contentsOf: Bundle.module.url(forResource: "campaign", withExtension: "txt")!, encoding: .utf8)
        print("temps lecture : \(ms(clock.measure { _ = CampaignBank(text: text0, practice: .shared) })) ms")
    }
    #endif
}

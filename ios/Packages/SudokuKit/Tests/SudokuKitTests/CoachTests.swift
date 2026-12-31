import Foundation
import Testing
@testable import SudokuKit

/// Le moteur du Coach. Le corpus `tools/coach-corpus.txt` est commun à iOS et Android : une grille par ligne, suivie de
/// deux empreintes (résolution complète, puis chaque technique essayée isolément), textes d'explication compris.
/// Corpus entier : `swift test -c release -Xswiftc -enable-testing --filter CoachTests` (en Debug, six grilles seulement).
/// Après un changement VOULU du moteur : la même commande avec `COACH_RECORD=1` devant, puis relancer les tests Android.
@Suite("Coach")
struct CoachTests {
    static let corpusURL = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
        .appending(path: "../../../../../tools/coach-corpus.txt").standardizedFileURL

    // MARK: - Empreinte

    static func text(_ a: Say.Arg) -> String {
        switch a {
        case .digit(let d): "d\(d)"
        case .digits(let d): "D" + d.map { "\($0)" }.joined(separator: ".")
        case .cell(let c): "c\(c)"
        case .cells(let c): "C" + c.map { "\($0)" }.joined(separator: ".")
        case .unit(let u): "u\(u)"
        case .units(let u): "U" + u.map { "\($0)" }.joined(separator: ".")
        case .number(let n): "n\(n)"
        case .node(let n): "N\(n.digit)@" + n.cells.cells.map { "\($0)" }.joined(separator: ".")
        case .color(let k): "k\(k)"
        }
    }

    static func refs(_ r: [CandidateRef]) -> String { r.map { "\($0.cell)-\($0.digit)" }.joined(separator: ",") }

    static func text(_ s: CoachStep) -> String {
        var out = "\(s.tactic.rawValue)|\(s.isRing ? 1 : 0)|" + s.placements.map { "\($0.cell)=\($0.digit)" }.joined(separator: ",") + "|" + refs(s.eliminations)
        for b in s.beats {
            out += "|\(b.role.rawValue):" + b.lines.map { "\($0.key){\($0.args.map(text).joined(separator: ";"))}" }.joined(separator: "/")
            out += "#\(b.paint.otherUnits)#\(refs(b.paint.excluded))#\(refs(b.paint.faded))#\(b.paint.path)#\(b.paint.units)#\(b.paint.cells)#\(b.paint.otherCells)#\(refs(b.paint.on))#\(refs(b.paint.off))#\(b.paint.links.count)".replacingOccurrences(of: " ", with: "")
        }
        return out
    }

    struct FNV { // FNV-1a, 64 bits
        var h: UInt64 = 0xcbf29ce484222325
        mutating func add(_ s: String) { for b in s.utf8 { h = (h ^ UInt64(b)) &* 0x100000001b3 } }
        var hex: String { let s = String(h, radix: 16); return String(repeating: "0", count: 16 - s.count) + s }
    }

    static func solveSignature(_ grid: Grid, _ seen: inout Set<Tactic>) throws -> String {
        let solution = try #require(Solver.solutions(grid, limit: 2)?.first)
        let e = try #require(Coach.explain(grid, solution: solution))
        #expect(e.reveals == 0)
        var f = FNV()
        for s in e.steps { let step = try #require(s.step); seen.insert(step.tactic); f.add(text(step)) }
        return "\(e.steps.count)-\(f.hex)"
    }

    /// Chaque technique, une par une, sur les deux premiers états où les singletons ne suffisent plus.
    static func toolboxSignature(_ grid: Grid, _ seen: inout Set<Tactic>) throws -> String {
        let solution = try #require(Solver.solutions(grid, limit: 2)?.first)
        var solver = CoachSolver(grid), f = FNV(), states = 0, found = 0
        while states < 2, !solver.isSolved, let step = solver.nextStep(solution: solution) {
            if step.placements.isEmpty {
                states += 1
                for t in Tactic.allCases where t != .forcingChain && t != .forcingNet {
                    if let s = solver.step(using: t) { seen.insert(t); found += 1; f.add(text(s)); try check(s, solver, solution) }
                }
            }
            solver.apply(step)
        }
        return "\(found)-\(f.hex)"
    }

    // MARK: - Vérification indépendante

    /// Le coup est juste, utile, et chaque lien se vérifie avec des listes ordinaires (aucune fonction du Coach).
    static func check(_ s: CoachStep, _ solver: CoachSolver, _ solution: Grid) throws {
        let c = solver.candidates
        #expect(!s.placements.isEmpty || !s.eliminations.isEmpty)
        #expect(Set(s.eliminations).count == s.eliminations.count)
        for p in s.placements { #expect(solution[p.cell] == p.digit && solver.values[p.cell] == 0, "\(s.tactic)") }
        for e in s.eliminations { #expect(solution[e.cell] != e.digit && c[e.cell] & Sudoku.bit(e.digit) != 0, "\(s.tactic)") }
        #expect(s.beats.first?.role == .look && s.beats.last?.role == .conclude)
        for chain in [s.links] + s.branches {
            for (a, b) in zip(chain, chain.dropFirst()) { #expect(a.to == b.from && a.isStrong != b.isStrong) }
            for l in chain { #expect(isValid(l, c), "\(s.tactic) \(l)") }
        }
        checkPictures(s, c)
        for b in s.beats { for l in b.lines { for i in 0..<9 { #expect(l.key.contains("%\(i + 1)$@") == (i < l.args.count), "\(l.key)") } } }
    }

    /// L'image de chaque temps montre les cases que ses phrases citent, et ne colorie que de vrais candidats.
    static func checkPictures(_ s: CoachStep, _ c: [UInt16]) {
        for b in s.beats {
            let p = b.paint
            #expect(!b.lines.isEmpty)
            for r in p.on + p.off + p.excluded + p.faded { #expect(c[r.cell] & Sudoku.bit(r.digit) != 0, "\(s.tactic) \(r)") }
            #expect(Set(p.on).isDisjoint(with: p.off) && Set(p.on + p.off).isDisjoint(with: p.excluded) && Set(p.on + p.off + p.excluded).isDisjoint(with: p.faded), "\(s.tactic) \(b.role) : un candidat a deux couleurs")
            var shown = Set(p.cells + p.otherCells + p.path + (p.on + p.off + p.excluded + p.faded).map(\.cell))
            if p.showsResult { shown.formUnion(s.eliminations.map(\.cell) + s.placements.map(\.cell)) }
            for l in b.lines { for a in l.args {
                switch a {
                case .cell(let x): #expect(shown.contains(x), "\(s.tactic) : L\(x / 9 + 1)C\(x % 9 + 1) citée mais pas montrée. \(l.key)")
                case .cells(let x): #expect(shown.isSuperset(of: x), "\(s.tactic) : cases citées mais pas montrées. \(l.key)")
                case .node(let n): #expect(shown.isSuperset(of: n.cells.cells), "\(s.tactic) \(l.key)")
                case .unit(let u) where b.role != .conclude: #expect(p.units.contains(u) || p.otherUnits.contains(u) || shown.contains { Sudoku.units[u].contains($0) }, "\(s.tactic) \(l.key)")
                default: break
                }
            } }
        }
    }

    static func isValid(_ l: InferenceLink, _ c: [UInt16]) -> Bool {
        let a = Set(l.from.cells.cells), b = Set(l.to.cells.cells)
        let da = l.from.digit, db = l.to.digit
        func has(_ x: Int, _ d: UInt8) -> Bool { c[x] & Sudoku.bit(d) != 0 }
        guard a.allSatisfy({ has($0, da) }), b.allSatisfy({ has($0, db) }) else { return false }
        if !l.isStrong {
            return da == db ? a.allSatisfy { x in b.allSatisfy { Sudoku.peers[x].contains($0) } } : a == b && a.count == 1
        }
        switch l.reason {
        case .cell(let x): return a == [x] && b == [x] && da != db && c[x] == Sudoku.bit(da) | Sudoku.bit(db)
        case .unit(let u): return da == db && Set(Sudoku.units[u].filter { has($0, da) }) == a.union(b)
        case .lockedSet(let set, let digits):
            let cells = set.cells, mask = cells.reduce(UInt16(0)) { $0 | c[$1] }
            return Sudoku.units.contains { u in cells.allSatisfy(u.contains) } && digits.count == cells.count + 1 && Sudoku.digits(mask) == digits
                && da != db && Set(cells.filter { has($0, da) }) == a && Set(cells.filter { has($0, db) }) == b
        case .rectangle(let set, let digits):
            let cells = set.cells, ab = Sudoku.bit(digits[0]) | Sudoku.bit(digits[1])
            return cells.count == 4 && Set(cells.map(Sudoku.row)).count == 2 && Set(cells.map(Sudoku.col)).count == 2 && Set(cells.map(Sudoku.box)).count == 2
                && cells.allSatisfy { c[$0] & ab == ab } && cells.reduce(UInt16(0)) { $0 | c[$1] } & ~ab == Sudoku.bit(da) | Sudoku.bit(db)
                && Set(cells.filter { has($0, da) }) == a && Set(cells.filter { has($0, db) }) == b
        case .sight: return false
        }
    }

    // MARK: - Tests

    @Test func corpusMatches() throws {
        var lines = try String(contentsOf: Self.corpusURL, encoding: .utf8).split(separator: "\n").filter { !$0.hasPrefix("#") }
        #expect(lines.count >= 30)
        #if DEBUG
        lines = Array(lines.suffix(6)) // sans optimisation, le corpus entier prend sept minutes
        #endif
        let record = ProcessInfo.processInfo.environment["COACH_RECORD"] != nil
        var out: [String] = [], seen = Set<Tactic>()
        for line in lines {
            let parts = line.split(separator: " ").map(String.init)
            let grid = try #require(Grid(string: parts[0]))
            let now = [try Self.solveSignature(grid, &seen), try Self.toolboxSignature(grid, &seen)]
            if !record { #expect(Array(parts.dropFirst()) == now, "\(parts[0])") }
            out.append(([parts[0]] + now).joined(separator: " "))
        }
        #if !DEBUG
        let missing = Tactic.allCases.filter { !seen.contains($0) }.map(\.rawValue).joined(separator: ", ")
        #expect(missing == "", "chaque technique doit apparaître dans le corpus")
        #endif
        if record {
            let head = "# Corpus commun du Coach (iOS, Android) : grille, résolution, techniques isolées. Voir CoachTests.swift.\n"
            try (head + out.joined(separator: "\n") + "\n").write(to: Self.corpusURL, atomically: true, encoding: .utf8)
        }
    }

    /// Grilles générées : résolues, chaque coup vérifié, et sans jamais recourir à l'absurde.
    @Test(arguments: Level.generated) func generatedPuzzlesNeedNoContradiction(_ level: Level) throws {
        for seed in 1...3 {
            var rng = SeededRandom(seed: UInt64(seed * 104_729))
            let p = try #require(Generator.generate(level: level, rng: &rng))
            var solver = CoachSolver(p.puzzle)
            while !solver.isSolved, let s = solver.nextStep(upTo: .rectangleAIC) {
                try Self.check(s, solver, p.solution)
                solver.apply(s)
            }
            #expect(solver.values == p.solution.cells)
        }
    }

    /// Sans l'hypothèse de solution unique, aucune technique d'unicité n'apparaît.
    @Test func uniquenessCanBeTurnedOff() throws {
        var rng = SeededRandom(seed: 11)
        let p = try #require(Generator.generate(level: .diabolique, rng: &rng))
        let e = try #require(Coach.explain(p.puzzle, solution: p.solution, uniqueness: false))
        #expect(e.tactics.allSatisfy { !$0.tactic.needsUniqueness })
        #expect(e.reveals == 0)
    }

    // MARK: - Fiches

    struct Example: Codable {
        struct Cell: Codable, Hashable { let cell: Int; let digit: UInt8 }
        let tactic: String, givens: String, values: String, candidates: [UInt16], eliminations: [Cell], placements: [Cell]
    }

    /// Chaque technique a sa fiche et son exemple : le moteur y retrouve la technique, et chaque image dit vrai.
    @Test func everyTacticHasAGuideAndAWorkingExample() throws {
        for t in Tactic.allCases {
            let guide = try #require(t.guide, "pas de fiche : \(t)")
            #expect((2...6).contains(guide.spotting.count), "\(t)")
            let example = try #require(guide.example, "pas d'exemple : \(t)")
            let (coached, solution) = try #require(example.step(t), "le moteur ne trouve pas \(t) dans son exemple")
            let step = try #require(coached.step)
            #expect(step.tactic == t && step.beats.count >= 2)
            try Self.check(step, CoachSolver(values: coached.values, candidates: coached.candidates, givens: example.givens), solution)
        }
    }

    /// La conclusion trouvée dans l'exemple est celle qui a été vérifiée à part (`tools/coach/exemples*.json`).
    @Test func examplesKeepTheirConclusion() throws {
        let folder = Self.corpusURL.deletingLastPathComponent().appending(path: "coach")
        var list = try JSONDecoder().decode([Example].self, from: Data(contentsOf: folder.appending(path: "exemples.json")))
        for f in (try? FileManager.default.contentsOfDirectory(at: folder.appending(path: "exemples"), includingPropertiesForKeys: nil)) ?? [] where f.pathExtension == "json" {
            let one = try JSONDecoder().decode(Example.self, from: Data(contentsOf: f))
            list.removeAll { $0.tactic == one.tactic }
            list.append(one)
        }
        #expect(list.count >= 75)
        for e in list {
            guard let t = Tactic(rawValue: e.tactic) else { continue } // technique pas encore ajoutée au moteur
            let example = try #require(t.guide?.example), step = try #require(example.step(t)?.step.step)
            #expect(example.values == Grid(string: e.values)?.cells && example.candidates == e.candidates, "\(t) : relancer tools/coach/fiches.py")
            #expect(Set(step.eliminations.map { Example.Cell(cell: $0.cell, digit: $0.digit) }) == Set(e.eliminations), "\(t)")
            #expect(Set(step.placements.map { Example.Cell(cell: $0.cell, digit: $0.digit) }) == Set(e.placements), "\(t)")
        }
    }

    /// `COACH_EXAMPLES=1` : cherche un exemple pour chaque technique qui n'en a pas, dans `tools/coach/grilles/<technique>.txt`
    /// (`grille;usage;source`), au premier moment de la résolution où elle s'applique. Relancer ensuite `tools/coach/fiches.py`.
    @Test(.enabled(if: ProcessInfo.processInfo.environment["COACH_EXAMPLES"] != nil)) func recordMissingExamples() throws {
        let folder = Self.corpusURL.deletingLastPathComponent().appending(path: "coach")
        try FileManager.default.createDirectory(at: folder.appending(path: "exemples"), withIntermediateDirectories: true)
        for t in Tactic.allCases where t.guide?.example == nil {
            let seeds = (try? String(contentsOf: folder.appending(path: "grilles/\(t.rawValue).txt"), encoding: .utf8)) ?? ""
            search: for line in seeds.split(separator: "\n") where !line.hasPrefix("#") {
                guard let grid = Grid(string: String(line.split(separator: ";")[0])), let solution = Solver.solutions(grid, limit: 2)?.first else { continue }
                var solver = CoachSolver(grid)
                while !solver.isSolved, let next = solver.nextStep(solution: solution) {
                    if !next.tactic.isPlacement, let s = solver.step(using: t, solution: solution) {
                        let e = Example(tactic: t.rawValue, givens: grid.cells.map(String.init).joined(), values: solver.values.map(String.init).joined(), candidates: solver.candidates,
                                        eliminations: s.eliminations.map { .init(cell: $0.cell, digit: $0.digit) }, placements: s.placements.map { .init(cell: $0.cell, digit: $0.digit) })
                        try JSONEncoder().encode(e).write(to: folder.appending(path: "exemples/\(t.rawValue).json"))
                        break search
                    }
                    solver.apply(next)
                }
            }
        }
    }

    @Test func easterMonsterHasItsLoop() throws {
        let g = try #require(Legends.find(id: "easter-monster")).givens
        let step = try #require(CoachSolver(g).step(using: .skLoop))
        #expect(step.eliminations.count == 13)
    }

    @Test func wrongGridIsRefused() throws {
        var rng = SeededRandom(seed: 3)
        let p = try #require(Generator.generate(level: .facile, rng: &rng))
        var wrong = p.puzzle
        let c = try #require((0..<81).first { wrong[$0] != 0 })
        wrong[c] = wrong[c] % 9 + 1
        #expect(Coach.explain(wrong, solution: p.solution) == nil)
    }
}

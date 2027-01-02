// Fabrique `campaign.txt` : l'ordre des exercices de la campagne, tous les coups connus de chacun, et les grilles entières de fin de
// chapitre. Ne touche jamais à `practice-bank.txt`.
//
//   swift build -c release -Xswiftc -enable-testing
//   campagne grilles  <pool> <secondes>     tire des grilles au hasard et les range par chapitre (reprend où il en était)
//   campagne etats    <pool> <secondes>     exercices neufs du chapitre 1, visibles sur les chiffres posés seuls
//   campagne sonder   <pool> <secondes>     coups des techniques sans énumération (reprend où il en était)
//   campagne banque   <pool> <fichier>      écrit la banque (deux minutes, quand tout est sondé)
//   campagne recouper <n> [technique]       énumération comparée à n présentations de chaque exercice (techniques énumérées)
//   campagne tableau  [fichier]             chiffres par technique et par chapitre de la banque livrée (ou de ce fichier)
import Foundation
@testable import SudokuKit

setvbuf(stdout, nil, _IOLBF, 0)
func now() -> Double { Double(DispatchTime.now().uptimeNanoseconds) / 1e9 }
let args = CommandLine.arguments, started = now()
guard args.count > 1 else { print("campagne grilles | etats | sonder | banque | recouper | tableau (voir l'en-tête de main.swift)"); exit(1) }

/// Présentations essayées pour une technique sans énumération.
let probes = 300
/// Par technique du parcours : exercices gardés pour les mélanges, le reste va aux leçons.
let mixedPerTactic = 10
let gridsPerChapter = 20, gridChecks = 20

// MARK: - Exercices

func atoms(_ m: CampaignMove) -> Set<[Int]> { Set(m.eliminations.map { [$0.cell, Int($0.digit), 0] } + m.placements.map { [$0.cell, Int($0.digit), 1] }) }

/// Garde le coup demandé, puis les plus petits, puis les plus grands seulement s'ils touchent un candidat que les autres ne touchent pas.
/// Rien n'est perdu pour le jugement : un grand coup contient un coup déjà gardé, entier.
func trimmed(_ moves: [CampaignMove], asked: CampaignMove) -> [CampaignMove] {
    var kept = [asked], sets = [atoms(asked)], union = sets[0]
    for m in moves.sorted(by: { ($0.eliminations.count + $0.placements.count, $0.code) < ($1.eliminations.count + $1.placements.count, $1.code) }) {
        let a = atoms(m)
        if sets.contains(a) || (sets.contains { $0.isSubset(of: a) } && a.isSubset(of: union)) { continue }
        kept.append(m); sets.append(a); union.formUnion(a)
    }
    return kept
}

/// D'autres coups que celui demandé, qui ne sont ni une partie de lui, ni lui avec des retraits en plus.
func rivals(_ moves: [CampaignMove]) -> Int {
    let a = atoms(moves[0])
    return moves.dropFirst().count { let m = atoms($0); return !m.isSubset(of: a) && !a.isSubset(of: m) }
}

struct Ready { let id: String, base: PracticeExercise, moves: [CampaignMove], solution: Grid, rivals: Int, empty: Int, weight: Int }

extension PracticeExercise {
    /// Dernière étape du Coach : ses variantes ne promettent que la présence (`PracticeMove.apply`). On demande donc la technique par son nom.
    var asPresent: PracticeExercise { PracticeExercise(tactic: tactic, usage: .present, simpler: simpler, givens: givens, values: values, candidates: candidates, placements: placements, eliminations: eliminations) }
}

func honest(_ m: CampaignMove, _ e: PracticeExercise, _ solution: Grid) -> Bool {
    m.placements.allSatisfy { solution[$0.cell] == $0.digit && e.values[$0.cell] == 0 } && m.eliminations.allSatisfy { solution[$0.cell] != $0.digit && e.candidates[$0.cell] & Sudoku.bit($0.digit) != 0 }
}

/// Exercices neufs (`etats.txt`), en plus de ceux de la banque d'exercices.
func fresh(_ pool: URL) -> [Tactic: [PracticeExercise]] {
    ((try? String(contentsOf: pool.appending(path: "etats.txt"), encoding: .utf8)) ?? "").split(separator: "\n").reduce(into: [:]) { out, l in
        let p = l.split(separator: " ", maxSplits: 1), t = Tactic(rawValue: String(p[0]))!
        out[t, default: []].append(PracticeExercise(tactic: t, line: p[1])!)
    }
}

/// Coups déjà sondés : identifiant, puis les coups.
func probed(_ pool: URL) -> [String: [String]] {
    ((try? String(contentsOf: pool.appending(path: "sondes.txt"), encoding: .utf8)) ?? "").split(separator: "\n").reduce(into: [:]) { out, l in
        let p = l.split(separator: " ").map(String.init)
        out[p[0]] = Array(p.dropFirst())
    }
}

/// Les exercices d'une technique qui tiennent leur promesse, du plus lisible au plus chargé ; ceux à un seul coup d'abord.
func ready(_ t: Tactic, _ more: [PracticeExercise], _ known: [String: [String]], dropped: inout Int) -> [Ready] {
    let chapter = Campaign.chapter(of: t)!
    var out: [Ready] = []
    for original in PracticeBank.shared.shelves[t]!.exercises + more {
        // Chapitre 1 : l'exercice doit tenir sur les chiffres posés seuls.
        let e = chapter.showsCandidates ? original : original.onDigitsAlone
        guard let solution = Solver.solutions(e.givens).flatMap({ $0.count == 1 ? $0[0] : nil }), let step = PracticeBank.check(Tactic.tiedTogether.contains(t) ? e.asPresent : e, solution),
              chapter.isMaster || e.usage != .present else { dropped += 1; continue }
        let id = CampaignBank.id(original)
        guard let all = Enumerator.moves(t, e.solver) ?? known[id].map({ $0.map { CampaignMove(tactic: t, code: $0)! } }) else { fatalError("\(t) \(id) : relancer `sonder`") }
        for m in all where !honest(m, e, solution) { fatalError("coup contraire à la solution : \(t) \(original.line(origin: "")) \(m.code)") }
        let moves = trimmed(all, asked: CampaignMove(step))
        out.append(Ready(id: id, base: e, moves: moves, solution: solution, rivals: rivals(moves), empty: e.values.count { $0 == 0 }, weight: e.candidates.reduce(0) { $0 + $1.nonzeroBitCount }))
    }
    func key(_ r: Ready) -> [Int] { [r.base.usage == .present ? 1 : 0, r.rivals == 0 ? 0 : 1, r.empty, r.weight] }
    return out.sorted { (key($0) + [0]).lexicographicallyPrecedes(key($1) + [0]) || key($0) == key($1) && $0.id < $1.id }
}

// MARK: - Grilles

func solves(_ g: Grid, _ allowed: [Tactic], _ log: inout [Tactic]) -> Bool {
    var s = CoachSolver(g)
    while !s.isSolved {
        guard let step = s.nextStep(among: allowed) else { return false }
        log.append(step.tactic)
        s.apply(step)
    }
    return true
}

/// Le premier chapitre dont les techniques, avec celles d'avant, suffisent. Avec les seuls chapitres d'avant, le Coach se bloque.
func chapter(of g: Grid) -> (Campaign.Chapter, [Tactic])? {
    for c in Campaign.main { var log: [Tactic] = []; if solves(g, c.learned, &log) { return (c, log) } }
    return nil
}

struct Found { let chapter: Campaign.Chapter, givens: Grid, log: [Tactic]; var hard: Int { log.count { !$0.isPlacement } } }

func readGrids(_ pool: URL) -> [Found] {
    ((try? String(contentsOf: pool.appending(path: "grilles.txt"), encoding: .utf8)) ?? "").split(separator: "\n").map {
        let p = $0.split(separator: " ").map(String.init)
        return Found(chapter: Campaign.Chapter(rawValue: p[0])!, givens: Grid(string: p[1])!, log: p[2].split(separator: ",").map { Tactic(rawValue: String($0))! })
    }
}

switch args[1] {
case "grilles":
    let pool = URL(fileURLWithPath: args[2]), end = started + Double(args[3])!
    try! FileManager.default.createDirectory(at: pool, withIntermediateDirectories: true)
    let file = pool.appending(path: "grilles.txt"), state = pool.appending(path: "grilles.etat")
    if !FileManager.default.fileExists(atPath: file.path) { FileManager.default.createFile(atPath: file.path, contents: nil) }
    var n = (try? String(contentsOf: state, encoding: .utf8)).flatMap { UInt64($0) } ?? 0, tally: [Campaign.Chapter: Int] = [:], none = 0
    let from = n, out = FileHandle(forWritingAtPath: file.path)!
    out.seekToEndOfFile()
    for f in readGrids(pool) { tally[f.chapter, default: 0] += 1 }
    while now() < end {
        var rng = SeededRandom(seed: 0xCA3_0000_0000 &+ n)
        n += 1
        let solution = Solver.randomSolution(rng: &rng)
        // Départs symétriques par demi-tour, comme les grilles des niveaux. On retire des paires tant que la solution reste unique.
        var g = solution, order = Array(0...40), gone: [Int] = []
        rng.shuffle(&order)
        for c in order {
            let keep = g
            g[c] = 0; g[80 - c] = 0
            if Solver.hasUniqueSolution(g) { gone.append(c) } else { g = keep }
        }
        // Quelques paires rendues : une grille plus lisible, pas la plus vide possible.
        for c in gone.suffix(rng.next(below: 5)) { g[c] = solution[c]; g[80 - c] = solution[80 - c] }
        if let (c, log) = chapter(of: g) {
            tally[c, default: 0] += 1
            // Les deux premiers chapitres débordent vite : on n'en garde qu'une réserve.
            if tally[c]! <= 600 { out.write("\(c.rawValue) \(g.string) \(log.map(\.rawValue).joined(separator: ","))\n".data(using: .utf8)!) }
        } else { none += 1 }
        if n % 200 == 0 { try! "\(n)".write(to: state, atomically: true, encoding: .utf8) }
    }
    try! "\(n)".write(to: state, atomically: true, encoding: .utf8)
    print("\(n - from) grilles tirées (\(n) en tout), \(none) hors des 9 chapitres. " + Campaign.main.map { "\($0) \(tally[$0] ?? 0)" }.joined(separator: ", "))

case "etats":
    // On déroule des grilles au hasard avec les seuls singletons : rien n'y a été retiré, l'état se voit donc sur les chiffres.
    let pool = URL(fileURLWithPath: args[2]), end = started + Double(args[3])!, wanted = 30
    var best: [Tactic: [(key: [Int], exercise: PracticeExercise)]] = [:], n: UInt64 = 0
    let lacking = Campaign.Chapter.firstSteps.tactics.reduce(into: [Tactic: Int]()) { out, t in
        let kept = PracticeBank.shared.shelves[t]!.exercises.count { let e = $0.onDigitsAlone; return PracticeBank.check(e, Solver.solve(e.givens)!) != nil }
        if kept < wanted { out[t] = wanted - kept }
    }
    while now() < end {
        var rng = SeededRandom(seed: 0xE7A7_0000_0000 &+ n)
        n += 1
        let solution = Solver.randomSolution(rng: &rng)
        var g = solution, order = Array(0..<81)
        rng.shuffle(&order)
        for c in order.prefix(40 + rng.next(below: 42)) { let d = g[c]; g[c] = 0; if !Solver.hasUniqueSolution(g) { g[c] = d } }
        var s = CoachSolver(g), here: [Tactic: (key: [Int], exercise: PracticeExercise)] = [:]
        while let step = s.nextStep(among: Campaign.Chapter.firstSteps.tactics) {
            if lacking[step.tactic] != nil {
                let e = PracticeExercise(tactic: step.tactic, usage: .necessary, simpler: nil, givens: g, values: s.values, candidates: s.candidates, placements: step.placements, eliminations: [])
                let key = [Enumerator.moves(step.tactic, s)!.count > 1 ? 1 : 0, s.values.count { $0 == 0 }]
                if here[step.tactic].map({ key.lexicographicallyPrecedes($0.key) }) ?? true { here[step.tactic] = (key, e) }
            }
            s.apply(step)
        }
        for (t, x) in here {
            best[t, default: []].append(x)
            best[t]!.sort { $0.key.lexicographicallyPrecedes($1.key) || $0.key == $1.key && $0.exercise.givens.string < $1.exercise.givens.string }
            if best[t]!.count > lacking[t]! { best[t]!.removeLast() }
        }
    }
    try! Campaign.Chapter.firstSteps.tactics.flatMap { t in (best[t] ?? []).map { "\(t.rawValue) \($0.exercise.line(origin: "h"))\n" } }.joined().write(to: pool.appending(path: "etats.txt"), atomically: true, encoding: .utf8)
    print("\(n) grilles ; " + Campaign.Chapter.firstSteps.tactics.map { t in "\(t) \(best[t]?.count ?? 0), cases vides \((best[t] ?? []).map { $0.key[1] })" }.joined(separator: " ; "))

case "sonder":
    let pool = URL(fileURLWithPath: args[2]), end = started + Double(args[3])!, file = pool.appending(path: "sondes.txt"), known = probed(pool)
    if !FileManager.default.fileExists(atPath: file.path) { FileManager.default.createFile(atPath: file.path, contents: nil) }
    let out = FileHandle(forWritingAtPath: file.path)!
    out.seekToEndOfFile()
    var left = 0, done = 0
    for t in Tactic.allCases { for (i, e) in PracticeBank.shared.shelves[t]!.exercises.enumerated() {
        let id = CampaignBank.id(e)
        if i == 0, Enumerator.moves(t, e.solver) != nil { break }
        if known[id] != nil { continue }
        if now() > end { left += 1; continue }
        let p = probe(e, solution: Solver.solve(e.givens)!, times: probes, seed: UInt64(i))
        out.write("\(id) \(p.moves.map(\.code).joined(separator: " "))\n".data(using: .utf8)!)
        done += 1
    } }
    print("\(done) exercices sondés, il en reste \(left), \(Int(now() - started)) s")

case "banque":
    var text = """
    # Campagne, commune à iOS et Android. Écrite par tools/coach/campagne : ne pas modifier à la main. Format exact : CampaignBank.swift.
    # Les exercices renvoient à practice-bank.txt par un identifiant calculé sur leur état. Grilles entières : tirées au hasard par l'outil.
    campaign \(CampaignBank.version)

    """
    var mixes: [Campaign.Chapter: [Ready]] = [:]
    let pool = URL(fileURLWithPath: args[2]), more = fresh(pool), known = probed(pool)
    for c in Campaign.Chapter.allCases { for t in c.tactics {
        var dropped = 0
        let list = ready(t, more[t] ?? [], known, dropped: &dropped)
        if dropped > 0 || more[t] != nil { print("\(t) : \(dropped) exercices écartés, \(more[t]?.count ?? 0) neufs") }
        if let new = more[t] { text += "@etats \(t.rawValue)\n" + new.map { $0.line(origin: "h") + "\n" }.joined() }
        // Un sur trois va aux mélanges : les deux réserves vont ainsi du lisible au chargé, et n'ont rien en commun.
        let step = c.isMaster ? Int.max : max(2, list.count / mixedPerTactic)
        let mixed = c.isMaster ? [] : list.enumerated().filter { $0.offset % step == step - 1 }.prefix(mixedPerTactic).map(\.element)
        mixes[c, default: []] += mixed
        text += "@exercices \(t.rawValue)\n" + list.filter { r in !mixed.contains { $0.id == r.id } }.map { "\($0.id) \($0.moves.map(\.code).joined(separator: " "))\n" }.joined()
    } }
    for c in Campaign.main {
        text += "@melange \(c.rawValue)\n"
        for r in mixes[c]! {
            // Toute technique déjà vue est acceptée : chapitres 1 à n. Chacune dans l'ordre du Coach, qui lui donne son nom.
            var groups: [(Tactic, [CampaignMove])] = [(r.base.tactic, r.moves)], known = r.moves.map(atoms)
            for t in c.learned.sorted(by: { $0.searchRank < $1.searchRank }) where t != r.base.tactic {
                let found = Enumerator.moves(t, r.base.solver)!
                for m in found where !honest(m, r.base, r.solution) { fatalError("coup contraire à la solution : \(t) \(m.code)") }
                guard let least = found.min(by: { ($0.eliminations.count, $0.code) < ($1.eliminations.count, $1.code) }) else { continue }
                let new = trimmed(found, asked: least).filter { m in !known.contains(atoms(m)) && !known.contains { $0.isSubset(of: atoms(m)) } }
                if !new.isEmpty { groups.append((t, new)); known += new.map(atoms) }
            }
            text += "\(r.id) " + groups.map { "\($0.0.rawValue): \($0.1.map(\.code).joined(separator: " "))" }.joined(separator: " ") + "\n"
        }
    }
    let found = readGrids(pool)
    for c in Campaign.main {
        // Les plus courtes d'abord, mais chaque technique du chapitre doit servir dans plusieurs grilles.
        var left = found.filter { $0.chapter == c }.sorted { ($0.hard, 81 - $0.givens.clueCount, $0.givens.string) < ($1.hard, 81 - $1.givens.clueCount, $1.givens.string) }
        var chosen: [Found] = [], served: [Tactic: Int] = [:], refused = 0
        while chosen.count < gridsPerChapter, !left.isEmpty {
            let poorest = c.tactics.filter { t in left.contains { $0.log.contains(t) } }.min { (served[$0] ?? 0) < (served[$1] ?? 0) }!
            let g = left.remove(at: left.firstIndex { $0.log.contains(poorest) }!)
            // La promesse doit tenir sous les présentations que l'app donnera.
            var rng = SeededRandom(seed: 7), ok = Solver.hasUniqueSolution(g.givens)
            for _ in 0..<gridChecks where ok { ok = chapter(of: PuzzleVariant(rng: &rng).apply(g.givens))?.0 == c }
            guard ok else { refused += 1; continue }
            chosen.append(g)
            for t in Set(g.log) { served[t, default: 0] += 1 }
        }
        chosen.sort { ($0.hard, 81 - $0.givens.clueCount, $0.givens.string) < ($1.hard, 81 - $1.givens.clueCount, $1.givens.string) }
        text += "@grilles \(c.rawValue)\n" + chosen.map { g in "\(g.givens.cells.map(String.init).joined()) \(c.tactics.filter(g.log.contains).map(\.rawValue).joined(separator: ","))\n" }.joined()
        print("\(c) : \(chosen.count) grilles (\(refused) refusées sous une autre présentation), " + c.tactics.map { "\($0) \(served[$0] ?? 0)" }.joined(separator: ", "))
    }
    let bank = CampaignBank(text: text, practice: .shared)
    precondition(bank.rejected == 0)
    try! text.write(toFile: args[3], atomically: true, encoding: .utf8)
    print("\(text.utf8.count) octets, \(Int(now() - started)) s")

case "recouper":
    let times = Int(args[2])!
    print("| Technique | Exercices | À plusieurs coups | dont vraiment autres | Coups | Vus par sondage | Manqués par l'énumération | Vus une seule fois | Dernier coup nouveau à |")
    print("|---|---|---|---|---|---|---|---|---|")
    for t in args.count > 3 ? [Tactic(rawValue: args[3])!] : Campaign.Chapter.allCases.flatMap(\.tactics) {
        var several = 0, others = 0, total = 0, seen = 0, missed = 0, once = 0, last = 0
        let list = PracticeBank.shared.shelves[t]!.exercises
        if Enumerator.moves(t, list[0].solver) == nil { continue }
        for (i, e) in list.enumerated() {
            let solution = Solver.solve(e.givens)!, p = probe(e, solution: solution, times: times, seed: 1000 + UInt64(i)), all = Enumerator.moves(t, e.solver)!
            for x in p.moves where !all.contains(x) { missed += 1; print("MANQUE \(t) \(e.line(origin: "")) \(x.code)") }
            several += all.count > 1 ? 1 : 0
            if let s = PracticeBank.check(e, solution) { others += rivals([CampaignMove(s)] + all) > 0 ? 1 : 0 }
            total += all.count; seen += p.moves.count; once += p.once; last = max(last, p.last)
        }
        print("| `\(t)` | \(list.count) | \(several) | \(others) | \(total) | \(seen) | \(missed) | \(once) | \(last) |")
    }
    print("\(Int(now() - started)) s")

case "tableau":
    let bank = args.count > 2 ? CampaignBank(text: try! String(contentsOfFile: args[2], encoding: .utf8), practice: .shared) : .shared
    for c in Campaign.Chapter.allCases {
        print("\n\(c.title)")
        for t in c.tactics {
            let l = bank.lessons[t] ?? [], m = (bank.mixes[c] ?? []).filter { $0.tactic == t }
            func empties(_ e: CampaignBank.Entry) -> Int { bank.state(e)!.values.count { $0 == 0 } }
            let one = l.count { rivals($0.moves) == 0 }
            print("  \(t) : \(l.count) exercices (\(one) à un seul coup), cases vides \(l.prefix(5).map(empties)) … \(l.last.map(empties) ?? 0), \(m.count) mélanges, dont \(m.count { Set($0.moves.map(\.tactic)).count > 1 }) où une autre technique vue sert")
        }
        if !c.isMaster { print("  grilles : \(bank.grids[c]?.count ?? 0), mélanges : \(bank.mixes[c]?.count ?? 0)") }
    }
    print("\nlignes refusées : \(bank.rejected)")
default: print("commande inconnue"); exit(1)
}

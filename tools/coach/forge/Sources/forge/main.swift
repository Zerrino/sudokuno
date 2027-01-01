// Fabrique la banque d'exercices du Coach. Chaque commande reprend la réserve (`pool/`) là où elle en était et s'arrête au temps demandé.
//
//   forge graines  <pool> <tools/coach> <sortie>   usage recalculé de chaque graine, et graines mises dans la réserve
//   forge hasard   <pool> <secondes>               grilles tirées au hasard
//   forge construit <pool> <secondes>              symétries et bandes à deux indices
//   forge matrice  <pool> <secondes>               matrice unique
//   forge voisines <pool> <tools/coach> <secondes> [techniques]   indices déplacés, solution changée, pour ce qui manque
//   forge etat     <pool>                          où en est la réserve
//   forge banque   <pool> <fichier>                choisit les exercices et écrit la banque
//   forge tableau  <banque> <pool>                 variantes, temps d'un tirage, statut
//   forge exclure  <pool> <recueil>                solutions de ce recueil à laisser de côté (avant `banque`)
//   forge absent   <banque> <recueil>              la banque ne reprend aucune solution de ce recueil
import Foundation
import SudokuKit

setvbuf(stdout, nil, _IOLBF, 0)
let args = CommandLine.arguments
guard args.count > 2 else { print("forge graines | hasard | construit | matrice | voisines | etat | banque | tableau | exclure | absent (voir l'en-tête de main.swift)"); exit(1) }

func now() -> Double { Double(DispatchTime.now().uptimeNanoseconds) / 1e9 }
let started = now()
/// Cibles de la banque.
let wantedExercises = 30, wantedSolutions = 10
var walker = Walker()

func best(_ hits: [Hit], _ rng: inout SeededRandom) -> Hit {
    func tier(_ h: Hit) -> Int { h.exercise.usage != .present ? 0 : h.exercise.simpler == nil ? 1 : 2 }
    let low = hits.map(tier).min()!
    var good = hits.filter { tier($0) == low }
    if low == 2 { // plus simple disponible : au moins, que ce soit le plus tard possible dans l'ordre du Coach
        let latest = good.map { $0.exercise.simpler!.searchRank }.max()!
        good = good.filter { $0.exercise.simpler!.searchRank == latest }
    }
    return good[rng.next(below: good.count)]
}

/// Combien de solutions n'ont, deux à deux, pas plus de la moitié de leurs cases en commun. Plus strict que la forme canonique : deux
/// voisines d'une même graine sont des grilles différentes, mais un joueur qui les enchaîne peut les trouver semblables.
func distinct(_ all: [[UInt8]]) -> Int {
    var kept: [[UInt8]] = []
    for g in all where kept.allSatisfy({ k in zip(k, g).count { $0 == $1 } <= 40 }) { kept.append(g) }
    return kept.count
}

/// Met dans la réserve le meilleur coup de chaque technique.
@discardableResult func store(_ out: [Tactic: [Hit]], _ pool: inout Pool, solution: Grid, origin: String, family: String, rng: inout SeededRandom) -> [Tactic] {
    var key: String?, added: [Tactic] = []
    for t in out.keys.sorted() {
        let h = best(out[t]!, &rng)
        if key == nil { key = Canon.key(solution.cells) }
        if pool.offer(Found(h.exercise, h.step, origin: origin, family: family, solution: key!)) { added.append(t) }
    }
    return added
}

func randomSolution(_ rng: inout SeededRandom) -> [UInt8] {
    Fast.solutions([UInt8](repeating: 0, count: 81), limit: 1, shuffled: SeededRandom(seed: rng.next())).found[0]
}

func dig(_ solution: [UInt8], _ rng: inout SeededRandom) -> [UInt8] {
    var g = solution, order = Array(0..<81)
    rng.shuffle(&order)
    for c in order { let d = g[c]; g[c] = 0; if !Fast.isUnique(g) { g[c] = d } }
    return g
}

func readNumber(_ pool: Pool, _ name: String) -> UInt64 {
    (try? String(contentsOf: pool.folder.appending(path: name), encoding: .utf8)).flatMap { UInt64($0.trimmingCharacters(in: .whitespacesAndNewlines)) } ?? 0
}

func writeNumber(_ pool: Pool, _ name: String, _ n: UInt64) { try! "\(n)\n".write(to: pool.folder.appending(path: name), atomically: true, encoding: .utf8) }

/// Ce qui manque encore à une technique pour avoir ses 30 exercices, chacun d'une solution différente.
func lacking(_ pool: Pool) -> [Tactic] { Tactic.allCases.filter { pool.solutions($0, tier: 0) < wantedExercises } }

func report(_ pool: Pool, _ note: String) {
    print("\(note), \(Int(now() - started)) s. Il manque des solutions à : " + lacking(pool).map { "\($0.rawValue) \(pool.solutions($0, tier: 0))/\(pool.solutions($0, tier: 1))/\(pool.solutions($0, tier: 2))" }.joined(separator: ", "))
    for d in walker.defects { print("DÉFAUT DU MOTEUR : \(d)") }
}

struct Seed { let tactic: Tactic?, name: String, grid: Grid, usage: String, source: String, file: String }

func readSeeds(_ root: String) -> [Seed] {
    var out: [Seed] = []
    let base = URL(fileURLWithPath: root)
    for t in Tactic.allCases {
        for line in ((try? String(contentsOf: base.appending(path: "grilles/\(t.rawValue).txt"), encoding: .utf8)) ?? "").split(separator: "\n") where !line.hasPrefix("#") {
            let p = line.split(separator: ";", maxSplits: 2).map(String.init)
            guard p.count == 3, let g = Grid(string: p[0]) else { print("ligne illisible : \(t) \(line)"); continue }
            out.append(Seed(tactic: t, name: t.rawValue, grid: g, usage: p[1], source: p[2], file: "grilles"))
        }
    }
    let same: [String: Tactic] = ["avoidable2": .avoidableRectangle2, "rectangleManquant": .incompleteRectangle, "complexFish": .frankenJellyfish,
                                  "gurth": .gurthSymmetry, "reverseBug": .reverseBug, "rectangleChaine": .rectangleAIC, "exocetAligne": .alignedExocet]
    for line in ((try? String(contentsOf: base.appending(path: "graines-sources.txt"), encoding: .utf8)) ?? "").split(separator: "\n") where !line.hasPrefix("#") {
        let p = line.split(separator: ";", maxSplits: 3).map(String.init)
        guard p.count == 4, let g = Grid(string: p[1]) else { print("ligne illisible : \(line)"); continue }
        out.append(Seed(tactic: Tactic(rawValue: p[0]) ?? same[p[0]], name: p[0], grid: g, usage: p[2], source: p[3], file: "sources"))
    }
    // Les exemples des fiches : points de départ seulement (leur source n'y est pas écrite).
    struct Example: Codable { let tactic: String, givens: String }
    var files = [base.appending(path: "exemples.json")]
    files += ((try? FileManager.default.contentsOfDirectory(at: base.appending(path: "exemples"), includingPropertiesForKeys: nil)) ?? []).sorted { $0.path < $1.path }
    for f in files {
        guard let data = try? Data(contentsOf: f) else { continue }
        for e in (try? JSONDecoder().decode([Example].self, from: data)) ?? (try? [JSONDecoder().decode(Example.self, from: data)]) ?? [] {
            out.append(Seed(tactic: Tactic(rawValue: e.tactic), name: e.tactic, grid: Grid(string: e.givens)!, usage: "", source: "recueil (exemple de fiche)", file: "exemples"))
        }
    }
    return out
}

func origin(_ source: String) -> String {
    if source.contains("hard.txt") || source.contains("recueil") || source.contains("hard100") { return "x" } // origine inconnue : jamais livrée telle quelle
    if source.hasPrefix("construite") { return "c" }
    if source.contains("hasard") { return "h" }
    if source.hasPrefix("voisine") || source.hasPrefix("nouvelle") { return "v" }
    return "g"
}

switch args[1] {
case "graines":
    var pool = Pool(args[2]), rng = SeededRandom(seed: 1)
    let words: [PracticeUsage: String] = [.necessary: "necessaire", .used: "utilisee", .present: "presente"]
    let done = Set(((try? String(contentsOfFile: args[4], encoding: .utf8)) ?? "").split(separator: "\n").map { $0.split(separator: ";").prefix(3).joined(separator: ";") })
    if done.isEmpty { FileManager.default.createFile(atPath: args[4], contents: nil) }
    let out = FileHandle(forWritingAtPath: args[4])!
    out.seekToEndOfFile()
    for s in readSeeds(args[3]) where !done.contains("\(s.file);\(s.name);\(s.grid.string)") {
        var now = "sans technique de ce nom"
        let f = Fast.solutions(s.grid.cells)
        if f.found.count != 1 { now = "pas unique" } else if let t = s.tactic {
            let solution = Grid(cells: f.found[0])
            let hits = walker.run(s.grid, solution, wanted: { x, _ in x == t }, present: [t])
            let usages = Set((hits[t] ?? []).map(\.exercise.usage))
            now = PracticeUsage.allCases.first(where: usages.contains).map { words[$0]! } ?? "absente"
            if origin(s.source) != "x" { store(hits, &pool, solution: solution, origin: origin(s.source), family: "g" + Canon.hash(s.grid.cells), rng: &rng) }
        }
        out.write("\(s.file);\(s.name);\(s.grid.string);\(s.usage);\(now)\n".data(using: .utf8)!)
        pool.save()
    }
    report(pool, "graines relues")

case "hasard":
    var pool = Pool(args[2]), n = readNumber(pool, "hasard.etat"), asked: [Tactic] = []
    let end = started + Double(args[3])!, from = n
    var last = now()
    while now() < end {
        if (n - from) % 500 == 0 { // présence seulement : pour ce que le hasard ne fait presque jamais servir
            asked = Tactic.allCases.filter { $0 < .forcingChain && pool.solutions($0, tier: 2) < 2 * wantedExercises }
        }
        var rng = SeededRandom(seed: 0x5EED_0000 &+ n)
        let solution = randomSolution(&rng)
        var g = dig(solution, &rng)
        // Des indices en plus sur une partie des grilles : des états plus lisibles pour les techniques courantes.
        let extra = n % 25 == 0 ? 15 + rng.next(below: 12) : n % 5 == 0 ? 3 + rng.next(below: 10) : 0
        var empty = (0..<81).filter { g[$0] == 0 }
        rng.shuffle(&empty)
        for c in empty.prefix(extra) { g[c] = solution[c] }
        let full = Grid(cells: solution)
        let out = walker.run(Grid(cells: g), full, wanted: { pool.wants($0, flaw: $1) }, present: n % 64 == 1 ? asked : [])
        store(out, &pool, solution: full, origin: "h", family: "h\(n)", rng: &rng)
        n += 1
        if now() - last > 60 { pool.save(); writeNumber(pool, "hasard.etat", n); last = now() }
    }
    pool.save()
    writeNumber(pool, "hasard.etat", n)
    report(pool, "\(n - from) grilles au hasard (\(n) en tout)")

case "construit":
    var pool = Pool(args[2]), n = readNumber(pool, "construit.etat")
    let end = started + Double(args[3])!, from = n
    func badPartners(_ s: GridSymmetry, _ rng: inout SeededRandom) -> [UInt8] {
        var d = Array(UInt8(1)...9), p = Array(UInt8(0)...9)
        rng.shuffle(&d)
        let choices = s == .quarterTurn ? [0, 1] : s == .halfTurn ? [0, 1, 2, 3] : [0, 1, 2, 4]
        let k = choices[rng.next(below: choices.count)], m = s == .quarterTurn ? 4 : 2
        for j in 0..<k { for i in 0..<m { p[Int(d[j * m + i])] = d[j * m + (i + 1) % m] } }
        return p
    }
    while now() < end {
        var rng = SeededRandom(seed: 0xC057_0000 &+ n)
        let s = GridSymmetry.allCases[rng.next(below: 4)], kind = Int(n % 4)
        let made = kind == 0 ? SymmetricPuzzles.symmetric(s, rng: &rng) : kind == 1 ? SymmetricPuzzles.broken(s, rng: &rng)
            : kind == 2 ? SymmetricPuzzles.impossible(s, partners: badPartners(s, &rng), rng: &rng) : SymmetricPuzzles.clueCover(rng: &rng)
        let t: Tactic = kind == 0 ? .gurthSymmetry : kind == 3 ? .clueCover : .antiGurth
        if let made, pool.wants(t, flaw: 0) {
            let out = walker.run(made.puzzle, made.solution, wanted: { x, _ in x == t }, goal: t, patience: 0, deep: false)
            store(out, &pool, solution: made.solution, origin: "c", family: "c\(n)", rng: &rng)
        }
        n += 1
        if [.gurthSymmetry, .antiGurth, .clueCover].allSatisfy({ pool.solutions($0, tier: 0) >= 3 * wantedExercises }) { break }
    }
    pool.save()
    writeNumber(pool, "construit.etat", n)
    report(pool, "\(n - from) constructions")

case "matrice": // uniqueMatrix : une solution où la matrice n'a que cinq chiffres, dont un une seule fois, et ses neuf cases vides
    var pool = Pool(args[2]), n = readNumber(pool, "matrice.etat"), built = 0
    let end = started + Double(args[3])!, from = n
    let thirds = (0..<27).map { [$0 / 9, 3 + $0 / 3 % 3, 6 + $0 % 3] }
    let shapes = (0..<3).flatMap { band in thirds.flatMap { cols in
        [false, true].map { turned in (0..<9).map { i in turned ? cols[i % 3] * 9 + band * 3 + i / 3 : (band * 3 + i / 3) * 9 + cols[i % 3] } }
    } }
    while now() < end {
        var rng = SeededRandom(seed: 0x3A7_0000_0000 &+ n)
        n += 1
        let solution = randomSolution(&rng), full = Grid(cells: solution)
        for shape in shapes {
            var count = [Int](repeating: 0, count: 10)
            for c in shape { count[Int(solution[c])] += 1 }
            let few = count.filter { $0 > 0 }.sorted()
            guard few.count == 5, few[0] == 1 else { continue }
            var open = solution
            for c in shape { open[c] = 0 }
            guard Fast.isUnique(open) else { continue }
            for _ in 0..<3 {
                var g = open, order = (0..<81).filter { open[$0] != 0 }
                rng.shuffle(&order)
                for c in order { let d = g[c]; g[c] = 0; if !Fast.isUnique(g) { g[c] = d } }
                built += 1
                let out = walker.run(Grid(cells: g), full, wanted: { x, flaw in pool.wants(x, flaw: flaw) }, present: [.uniqueMatrix], goal: .uniqueMatrix, patience: 2, deep: false)
                store(out, &pool, solution: full, origin: "c", family: "m\(n)", rng: &rng)
            }
        }
    }
    pool.save()
    writeNumber(pool, "matrice.etat", n)
    report(pool, "\(built) grilles construites sur \(n - from) solutions")

case "voisines":
    var pool = Pool(args[2]), n = readNumber(pool, "voisines.etat")
    let end = started + Double(args[4])!
    let chosen = args.count > 5 ? args[5].split(separator: ",").map { Tactic(rawValue: String($0))! } : nil
    let seeds = readSeeds(args[3])
    var fronts: [Tactic: [(grid: [UInt8], solution: [UInt8], family: String, good: Bool)]] = [:]
    var tried: [Tactic: Int] = [:], gained: [Tactic: Int] = [:], spent: [Tactic: Double] = [:]
    func front(_ t: Tactic) {
        var list = pool.items[t]!.filter { !t.isPlacement && $0.tier < 2 || pool.solutions(t, tier: 1) == 0 }.map { ($0.exercise.givens.cells, [UInt8](), $0.family, $0.tier == 0) }
        for s in seeds where s.tactic == t { list.append((s.grid.cells, [], "g" + Canon.hash(s.grid.cells), false)) }
        // Les derniers recours sortent surtout des grilles les plus dures : on part aussi des Légendes de l'app.
        if t >= .blossomLoop || list.isEmpty { for l in Legends.all { list.append((l.givens.cells, [], "légende " + l.id, false)) } }
        fronts[t] = list.compactMap { x in
            let f = Fast.solutions(x.0)
            return f.found.count == 1 ? (x.0, f.found[0], x.2, x.3) : nil
        }
    }
    var rng = SeededRandom(seed: 0x0151_0000 &+ n)
    while now() < end {
        let list = (chosen ?? lacking(pool)).filter { pool.solutions($0, tier: 0) < 2 * wantedExercises }
        if list.isEmpty { break }
        // D'abord celles qui ont reçu le moins de temps.
        let t = list.min { (spent[$0] ?? 0, $0.searchRank) < (spent[$1] ?? 0, $1.searchRank) }!
        if fronts[t] == nil { front(t) }
        let slot = min(end, now() + 12), begin = now()
        while now() < slot, pool.solutions(t, tier: 0) < 2 * wantedExercises {
            n += 1
            let f = fronts[t]!, goods = f.indices.filter { f[$0].good }
            let from = !goods.isEmpty && rng.next(below: 10) < 7 ? f[goods[rng.next(below: goods.count)]] : f[rng.next(below: f.count)]
            var g = from.grid, clues = (0..<81).filter { g[$0] != 0 }
            rng.shuffle(&clues)
            let removed = 1 + rng.next(below: 3)
            for c in clues.prefix(removed) { g[c] = 0 }
            // Une AUTRE solution, chaque fois que c'est possible : sinon on ne fabrique que d'autres énoncés de la même grille.
            let other = Fast.solutions(g, limit: 40, shuffled: SeededRandom(seed: rng.next())).found.filter { $0 != from.solution }
            guard !other.isEmpty else { continue }
            let solution = other[rng.next(below: other.count)]
            var free = (0..<81).filter { g[$0] == 0 }
            rng.shuffle(&free)
            var left = removed + 2, unique = false
            while left > 0 {
                let two = Fast.solutions(g).found
                if two.count == 1 { unique = true; break }
                guard let rival = two.first(where: { $0 != solution }), let c = free.first(where: { rival[$0] != solution[$0] && g[$0] == 0 }) else { break }
                g[c] = solution[c]
                left -= 1
            }
            if !unique { unique = Fast.isUnique(g) }
            guard unique else { continue }
            tried[t, default: 0] += 1
            let full = Grid(cells: solution)
            let out = walker.run(Grid(cells: g), full, wanted: { x, flaw in x == t || pool.solutions(x, tier: 0) < wantedExercises && pool.wants(x, flaw: flaw) }, present: [t], goal: t, patience: 3, deep: false)
            let added = store(out, &pool, solution: full, origin: "v", family: from.family, rng: &rng)
            guard let mine = out[t] else { continue }
            let served = mine.contains { $0.exercise.usage != .present }
            if served || goods.count < 5 && fronts[t]!.count < 400 { fronts[t]!.append((g, solution, from.family, served)) }
            if served, added.contains(t) { gained[t, default: 0] += 1 }
        }
        spent[t, default: 0] += now() - begin
        pool.save()
        writeNumber(pool, "voisines.etat", n)
    }
    print("essais et gains : " + Tactic.allCases.filter { tried[$0] != nil }.map { "\($0.rawValue) \(tried[$0]!)→\(gained[$0] ?? 0) (\(Int(spent[$0] ?? 0)) s)" }.joined(separator: ", "))
    report(pool, "voisines")

case "etat":
    let pool = Pool(args[2])
    for t in Tactic.searchOrder {
        let l = pool.items[t]!
        print("\(t.rawValue) : \(l.count) exercices ; solutions \(pool.solutions(t, tier: 0))/\(pool.solutions(t, tier: 1))/\(pool.solutions(t, tier: 2)) ; familles \(Set(l.map(\.family)).count) ; formes \(Set(l.map(\.form)).count)")
    }
    report(pool, "réserve")

case "banque":
    let pool = Pool(args[2])
    let excluded = Set(((try? String(contentsOf: pool.folder.appending(path: "exclues.etat"), encoding: .utf8)) ?? "").split(separator: "\n").map(String.init))
    var text = """
    # Banque d'exercices du Coach, commune à iOS et Android. Écrite par tools/coach/forge : ne pas modifier à la main.
    # @technique statut, puis un exercice par ligne : usage;plus simple;origine;état;coup. Format exact : PracticeBank.swift.
    # Usage : n nécessaire, u utilisée, p présente. Origine : h tirée au hasard, c construite, v voisine d'une graine (autre solution ou autres indices), g graine publiée.

    """
    for t in Tactic.searchOrder {
        var left = pool.items[t]!.filter { !excluded.contains($0.solution) }, chosen: [Found] = []
        // D'abord nos propres grilles. Une graine publiée ne sert que s'il en manque.
        let own = left.filter { $0.origin != "g" }
        if own.count >= wantedExercises { left = own }
        // Deux voisines d'une même graine peuvent se ressembler case par case : on évite les solutions proches.
        var full: [String: [UInt8]] = [:]
        func whole(_ f: Found) -> [UInt8] {
            let id = f.exercise.givens.string
            if full[id] == nil { full[id] = Fast.solutions(f.exercise.givens.cells).found[0] }
            return full[id]!
        }
        func alike(_ a: Found, _ b: Found) -> Int { zip(whole(a), whole(b)).count { $0 == $1 } }
        var close: [String: Int] = [:] // ressemblance avec la plus proche déjà prise
        while chosen.count < wantedExercises, !left.isEmpty {
            func cost(_ f: Found) -> Double {
                let late = Double(f.exercise.simpler?.searchRank ?? 0) / Double(Tactic.searchOrder.count)
                var c = [0, 4, 13 - 4 * late][f.tier] + Double(max(f.weight, 50)) / 40 + (f.origin == "g" ? 8 : 0)
                c += Double(max(0, (close[f.exercise.givens.string] ?? 0) - 30)) / 3
                for x in chosen {
                    if x.solution == f.solution { c += 12 }
                    if x.family == f.family { c += 1 }
                    if x.form == f.form { c += 0.5 }
                    if x.boxes == f.boxes { c += 0.5 }
                }
                return c
            }
            let k = left.indices.map { (cost(left[$0]), $0) }.min { $0 < $1 }!.1
            let taken = left.remove(at: k)
            chosen.append(taken)
            for f in left where f.family == taken.family { close[f.exercise.givens.string] = max(close[f.exercise.givens.string] ?? 0, alike(f, taken)) }
        }
        let solutions = distinct(chosen.map(whole)), played = Set(chosen.filter { $0.tier == 0 }.map(\.solution)).count
        let status: PracticeStatus = played < wantedSolutions || chosen.count < wantedExercises ? .limited : solutions < wantedSolutions ? .variants : .new
        text += "@\(t.rawValue) \(status.rawValue)\n" + chosen.map { $0.exercise.line(origin: $0.origin) + "\n" }.joined()
    }
    try! text.write(toFile: args[3], atomically: true, encoding: .utf8)
    print("\(text.utf8.count) octets")

case "tableau":
    let text = try! String(contentsOfFile: args[2], encoding: .utf8), bank = PracticeBank(text: text), pool = Pool(args[3])
    guard bank.rejected == 0 else { fatalError("\(bank.rejected) lignes refusées") }
    var origins: [Tactic: [String: Int]] = [:], current = Tactic.fullHouse
    for l in text.split(separator: "\n") where !l.hasPrefix("#") {
        if l.hasPrefix("@") { current = Tactic(rawValue: String(l.dropFirst().split(separator: " ")[0]))! } else { origins[current, default: [:]][String(l.split(separator: ";", omittingEmptySubsequences: false)[2]), default: 0] += 1 }
    }
    print("| Technique | Statut | Exercices | Solutions | Familles | Solutions éloignées | Formes | n / u / p (plus simple) | Origines h/c/v/g | Variantes sur 20 | dont même usage | Tirage moyen / pire | Rendues telles quelles sur 20 |")
    print("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
    for t in Tactic.searchOrder {
        let shelf = bank.shelves[t]!, list = shelf.exercises
        let found = list.compactMap { e in pool.items[t]!.first { $0.exercise == e } }
        guard found.count == list.count else { fatalError("\(t) : banque et réserve différentes") }
        var rng = SeededRandom(seed: 20), good = 0, kept = 0
        for i in 0..<20 where !list.isEmpty {
            let base = list[i % list.count], move = PracticeMove(for: base, rng: &rng), e = move.apply(base)
            let solution = Fast.solutions(e.givens.cells).found
            guard solution.count == 1 else { fatalError("variante sans solution unique") }
            if ProcessInfo.processInfo.environment["FORGE_ECHECS"] != nil, e.solver.step(using: t, solution: Grid(cells: solution[0])) == nil { print("ÉCHEC \(t) graine \(base.line(origin: "-"))\n  variante \(e.line(origin: "-"))") }
            guard let s = e.solver.step(using: t, solution: Grid(cells: solution[0])), s.tactic == t,
                  s.eliminations.allSatisfy({ solution[0][$0.cell] != $0.digit }), s.placements.allSatisfy({ solution[0][$0.cell] == $0.digit }) else { continue }
            good += 1
            let same = PracticeExercise(tactic: t, usage: base.usage, simpler: nil, givens: e.givens, values: e.values, candidates: e.candidates, placements: [], eliminations: [])
            if same.step(solution: Grid(cells: solution[0])) != nil { kept += 1 }
        }
        let whole = list.map { Fast.solutions($0.givens.cells).found[0] }
        var times: [Double] = [], missing = 0, plain = 0
        for seed in 0..<20 { let a = now(); let d = bank.draw(t, seed: UInt64(seed)); if d == nil { missing += 1 } else if !d!.isVariant { plain += 1 }; times.append(now() - a) }
        let n = PracticeUsage.allCases.map { u in list.count { $0.usage == u } }, simpler = list.count { $0.simpler != nil }, o = origins[t] ?? [:]
        print("| `\(t.rawValue)` | \(shelf.status.rawValue) | \(list.count) | \(Set(found.map(\.solution)).count) | \(Set(found.map(\.family)).count) | \(distinct(whole)) | \(Set(found.map(\.form)).count) | \(n[0]) / \(n[1]) / \(n[2]) (\(simpler)) | \(["h", "c", "v", "g"].map { "\(o[$0] ?? 0)" }.joined(separator: "/")) | \(good) | \(kept) | \(String(format: "%.0f / %.0f ms", times.reduce(0, +) / 20 * 1000, times.max()! * 1000))\(missing > 0 ? " ; \(missing) SANS RÉSULTAT" : "") | \(plain) |")
    }

case "exclure":
    // Une voisine de graine peut retomber sur une solution d'un recueil sans licence connue : `banque` laissera ces solutions de côté.
    let pool = Pool(args[2]), ours = Set(Tactic.allCases.flatMap { pool.items[$0]!.map(\.solution) })
    var out = Set<String>()
    for line in try! String(contentsOfFile: args[3], encoding: .utf8).split(separator: "\n") {
        guard let g = Grid(string: String(line.prefix(81))), let s = Fast.solutions(g.cells, limit: 1).found.first else { continue }
        let key = Canon.key(s)
        if ours.contains(key) { out.insert(key) }
    }
    try! (out.sorted().joined(separator: "\n") + "\n").write(to: pool.folder.appending(path: "exclues.etat"), atomically: true, encoding: .utf8)
    print("\(out.count) solutions écartées")

case "absent":
    // Aucune solution de la banque ne se trouve, même transformée, dans ce recueil : aucune de ses grilles n'est donc livrée.
    let bank = PracticeBank(text: try! String(contentsOfFile: args[2], encoding: .utf8))
    var ours: [String: Tactic] = [:], read = 0, common: [String] = []
    for t in Tactic.allCases { for e in bank.shelves[t]?.exercises ?? [] { ours[Canon.key(Fast.solutions(e.givens.cells).found[0])] = t } }
    for line in try! String(contentsOfFile: args[3], encoding: .utf8).split(separator: "\n") {
        guard let g = Grid(string: String(line.prefix(81))), let s = Fast.solutions(g.cells, limit: 1).found.first else { continue }
        read += 1
        if let t = ours[Canon.key(s)] { common.append("\(t) \(g.string)") }
    }
    print("\(read) grilles lues, \(ours.count) solutions différentes dans la banque, \(common.count) en commun")
    common.forEach { print($0) }

default: print("commande inconnue"); exit(1)
}

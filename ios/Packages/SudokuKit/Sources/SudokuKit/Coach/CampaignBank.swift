// Les exercices et les grilles de la campagne. `Resources/campaign.txt`, commun à iOS et Android, est fabriqué et vérifié par
// `tools/coach/campagne` : il range les exercices de `practice-bank.txt` du plus lisible au plus chargé et donne TOUS les coups connus
// de chacun. L'app tire, transforme, revérifie par une recherche du Coach, puis juge sans chercher.

import Foundation

/// Un exercice de la campagne, prêt à jouer.
public struct CampaignExercise: Sendable {
    public enum Role: String, CaseIterable, Sendable { case guided, solo, mixed }
    /// À donner à `CampaignProgress`. Le même pour toutes les présentations de l'exercice.
    public let id: String
    public let chapter: Campaign.Chapter
    public let role: Role
    /// L'état à montrer : départs, chiffres posés, candidats (ceux déjà retirés avant ce coup n'y sont plus).
    public let practice: PracticeExercise
    public let solution: Grid
    /// Le coup demandé, expliqué.
    public let step: CoachStep
    /// Les coups acceptés, celui demandé d'abord.
    public let moves: [CampaignMove]

    public var tactic: Tactic { practice.tactic }
    /// Un exercice mélangé ne dit pas le nom de la technique.
    public var isNamed: Bool { role != .mixed }
    public var showsCandidates: Bool { chapter.showsCandidates }

    /// Juge la grille du joueur : ses chiffres, et les candidats qu'il a laissés (`nil` : rien n'est affiché, chapitre 1). Tout est
    /// comparé à l'état de départ, donc un retrait annulé ne compte pas.
    public func judge(values: [UInt8], candidates: [UInt16]? = nil) -> CampaignJudgement {
        var placed: [Placement] = [], removed: [CandidateRef] = []
        for c in 0..<81 where practice.values[c] == 0 {
            if values[c] != 0 { placed.append(Placement(cell: c, digit: values[c])) } else if let candidates {
                removed += Sudoku.digits(practice.candidates[c] & ~candidates[c]).map { CandidateRef(cell: c, digit: $0) }
            }
        }
        return CampaignJudge.judge(placements: placed, eliminations: removed, moves: moves, candidates: practice.candidates, solution: solution)
    }

    /// Les zones à regarder (`Sudoku.units`), tirées de l'explication, sans montrer les cases du coup. Montrées d'office dans un
    /// exercice guidé ; première aide dans les autres.
    public var zone: [Int] { Self.zone(step, practice.values) }

    static func zone(_ step: CoachStep, _ values: [UInt8]) -> [Int] {
        let look = step.beats.first { $0.role == .look }?.paint, o = step.overview
        var units = (o.units.isEmpty ? (look?.units ?? []) + (look?.otherUnits ?? []) : o.units).uniqued().sorted()
        let targets = Set(step.placements.map(\.cell) + step.eliminations.map(\.cell))
        let pattern = Set(o.cells + (o.on + o.off).map(\.cell)).union(targets)
        // Deux zones qui se croisent sur une case du motif la désigneraient.
        let crossing = units.indices.contains { i in units[(i + 1)...].contains { u in !pattern.isDisjoint(with: Set(Sudoku.units[units[i]]).intersection(Sudoku.units[u])) } }
        // Sans zone dans l'explication : les blocs du motif. Pour un chiffre à poser, le seul bloc de sa case.
        if units.isEmpty || crossing { units = Set((step.placements.isEmpty ? pattern : targets).map { 18 + Sudoku.box($0) }).sorted() }
        // Il faut au moins deux autres cases vides, sinon la zone donne la réponse : on montre alors une bande entière de trois blocs.
        func open(_ units: [Int]) -> Int { Set(units.flatMap { Sudoku.units[$0] }).filter { values[$0] == 0 && !targets.contains($0) }.count }
        if open(units) < 2, let c = targets.min() {
            let across = (0..<3).map { 18 + Sudoku.box(c) / 3 * 3 + $0 }, down = (0..<3).map { 18 + Sudoku.box(c) % 3 + $0 * 3 }
            units = open(across) >= open(down) ? across : down
        }
        return units
    }

    public enum Aid: Int, CaseIterable, Comparable, Sendable {
        /// Où regarder, puis le motif, puis l'explication complète.
        case zone = 1, pattern, explanation
        public static func < (a: Aid, b: Aid) -> Bool { a.rawValue < b.rawValue }
    }

    public struct Help: Sendable {
        public let units: [Int]
        /// Chiffre à chercher (singletons cachés seulement).
        public var digit: UInt8?
        /// Ce qu'il faut montrer. Singletons, deuxième aide : une image sans phrase, car les phrases du Coach donnent déjà la case.
        public var beats: [Beat] = []
        public var paint: Paint?
    }

    /// Chaque aide contient la précédente. Dès la première, l'exercice ne compte plus (`CampaignProgress.finish`).
    public func help(_ aid: Aid) -> Help {
        switch aid {
        case .zone: return Help(units: zone)
        case .pattern:
            guard tactic.isPlacement else { return Help(units: zone, beats: step.beats.filter { $0.role == .look }) }
            let o = step.overview
            // Case pleine : sa zone. Singleton caché : le chiffre, sa zone, ceux qui ferment les autres cases. Singleton nu : la case.
            if tactic == .nakedSingle { return Help(units: zone, paint: Paint(units: o.units, cells: o.cells)) }
            return Help(units: o.units, digit: tactic == .fullHouse ? nil : step.placements[0].digit, paint: Paint(units: o.units, otherCells: o.otherCells))
        case .explanation: return Help(units: zone, beats: step.beats, paint: step.overview)
        }
    }
}

/// Une grille entière de fin de chapitre.
public struct CampaignGrid: Sendable {
    public let id: String
    public let chapter: Campaign.Chapter
    public let givens: Grid
    public let solution: Grid
    /// Les techniques du chapitre que le Coach y joue.
    public let tactics: [Tactic]

    /// Le prochain coup, avec les seules techniques déjà vues. Partir des chiffres justes du joueur.
    public func nextStep(_ solver: CoachSolver) -> CoachStep? { solver.nextStep(among: chapter.learned) }
}

public struct CampaignBank: Sendable {
    struct Entry: Hashable, Sendable { let id: String; let tactic: Tactic; let moves: [CampaignMove] }
    struct GridEntry: Hashable, Sendable { let id: String; let givens: Grid; let tactics: [Tactic] }

    public static let version = 1
    /// La banque livrée. À appeler hors du thread principal.
    public static let shared: CampaignBank = {
        guard let url = Bundle.module.url(forResource: "campaign", withExtension: "txt"), let text = try? String(contentsOf: url, encoding: .utf8)
        else { fatalError("Ressource campaign.txt absente") }
        return CampaignBank(text: text, practice: .shared)
    }()

    let practice: PracticeBank
    /// États qui ne sont que dans `campaign.txt` (chapitre 1).
    private(set) var states: [Tactic: [PracticeExercise]] = [:]
    private(set) var lessons: [Tactic: [Entry]] = [:]
    private(set) var mixes: [Campaign.Chapter: [Entry]] = [:]
    private(set) var grids: [Campaign.Chapter: [GridEntry]] = [:]
    /// Lignes refusées : l'app s'en passe, un test exige zéro.
    public private(set) var rejected = 0

    /// Combien d'exercices, parmi les plus lisibles qui restent, le tirage peut choisir.
    static let window = 3

    // MARK: - Lecture

    /// `#` commentaire ; `campaign N` : version ; `@etats technique` : états en plus, écrits comme dans `practice-bank.txt` ;
    /// `@exercices technique`, `@melange chapitre`, `@grilles chapitre`, puis une ligne par exercice ou par grille, dans l'ordre où les donner.
    /// Exercice : `identifiant coup coup…`. Un coup est une suite de codes de deux signes en base 32 (case × 9 + chiffre − 1), `=` devant
    /// un chiffre à poser ; les autres sont à retirer. `technique:` change la technique des coups suivants ; la première est celle du
    /// coup demandé. Grille : `départs technique,technique`.
    public init(text: String, practice: PracticeBank) {
        self.practice = practice
        enum Part { case states(Tactic), lessons(Tactic), mix(Campaign.Chapter), grids(Campaign.Chapter) }
        var part: Part?, known = false
        for line in text.split(whereSeparator: \.isNewline) where !line.hasPrefix("#") {
            let words = line.split(separator: " ").map(String.init)
            if words[0] == "campaign" { known = words.count == 2 && Int(words[1]) == Self.version; if !known { rejected += 1 }; continue }
            guard known else { rejected += 1; continue }
            if words[0].hasPrefix("@") {
                let name = words.count == 2 ? words[1] : ""
                switch words[0] {
                case "@etats": part = Tactic(rawValue: name).map { .states($0) }
                case "@exercices": part = Tactic(rawValue: name).map { .lessons($0) }
                case "@melange": part = Campaign.Chapter(rawValue: name).map { .mix($0) }
                case "@grilles": part = Campaign.Chapter(rawValue: name).map { .grids($0) }
                default: part = nil
                }
                if part == nil { rejected += 1 }
                continue
            }
            switch part {
            case .states(let t): if let e = PracticeExercise(tactic: t, line: line) { states[t, default: []].append(e) } else { rejected += 1 }
            case .lessons(let t): if let e = Self.entry(words, t) { lessons[t, default: []].append(e) } else { rejected += 1 }
            case .mix(let c): if let e = Self.entry(words, nil) { mixes[c, default: []].append(e) } else { rejected += 1 }
            case .grids(let c):
                let ts = words.count == 2 ? words[1].split(separator: ",").map { Tactic(rawValue: String($0)) } : []
                if words[0].utf8.count == 81, let g = Grid(string: words[0]), !ts.isEmpty, !ts.contains(nil) {
                    grids[c, default: []].append(GridEntry(id: Self.hash(g.cells), givens: g, tactics: ts.map { $0! }))
                } else { rejected += 1 }
            case nil: rejected += 1
            }
        }
    }

    private static func entry(_ words: [String], _ tactic: Tactic?) -> Entry? {
        var current = tactic, moves: [CampaignMove] = []
        for w in words.dropFirst() {
            if w.hasSuffix(":") { guard let t = Tactic(rawValue: String(w.dropLast())) else { return nil }; current = t; continue }
            guard let t = current, let m = CampaignMove(tactic: t, code: w) else { return nil }
            moves.append(m)
        }
        return moves.isEmpty || words[0].utf8.count != 8 ? nil : Entry(id: words[0], tactic: moves[0].tactic, moves: moves)
    }

    /// FNV-1a 32 bits, en huit signes.
    static func hash(_ bytes: some Sequence<UInt8>) -> String {
        let h = String(bytes.reduce(UInt32(0x811C_9DC5)) { ($0 ^ UInt32($1)) &* 0x0100_0193 }, radix: 16)
        return String(repeating: "0", count: 8 - h.utf8.count) + h
    }

    /// Identifiant d'un exercice : sa technique et son état. Il ne dépend pas de sa place dans la banque.
    static func id(_ e: PracticeExercise) -> String {
        hash(Array(e.tactic.rawValue.utf8) + e.givens.cells + e.values + e.candidates.flatMap { [UInt8($0 >> 8), UInt8($0 & 255)] })
    }

    // MARK: - Tirage

    /// Le prochain exercice d'une technique, guidé ou seul (même réserve). Même graine, même progression : même exercice.
    /// D'abord ceux jamais montrés, des plus lisibles aux plus chargés ; ensuite, ceux montrés le moins souvent. Pas un exercice déjà
    /// réussi, tant qu'il en reste un autre. À appeler hors de l'écran. `nil` : rien à donner.
    public func exercise(_ tactic: Tactic, role: CampaignExercise.Role, progress: CampaignProgress, seed: UInt64) -> CampaignExercise? {
        guard role != .mixed, let list = lessons[tactic], let chapter = Campaign.chapter(of: tactic) else { return nil }
        var rng = SeededRandom(seed: seed)
        return first(list, chapter, role, progress, done: progress.solved(tactic), &rng)
    }

    /// Le prochain exercice mélangé. Il est d'une technique du chapitre, la moins vue parmi les mélanges déjà réussis.
    public func mixed(_ chapter: Campaign.Chapter, progress: CampaignProgress, seed: UInt64) -> CampaignExercise? {
        guard let list = mixes[chapter] else { return nil }
        let done = progress.mixed[chapter.rawValue] ?? []
        var rng = SeededRandom(seed: seed), order = chapter.tactics
        rng.shuffle(&order)
        func count(_ t: Tactic) -> Int { list.count { $0.tactic == t && done.contains($0.id) } }
        // Tri stable : à égalité, l'ordre du hasard reste.
        for (_, t) in order.enumerated().sorted(by: { (count($0.element), $0.offset) < (count($1.element), $1.offset) }) {
            if let e = first(list.filter { $0.tactic == t }, chapter, .mixed, progress, done: done, &rng) { return e }
        }
        return nil
    }

    public func grid(_ chapter: Campaign.Chapter, progress: CampaignProgress, seed: UInt64) -> CampaignGrid? {
        guard let list = grids[chapter] else { return nil }
        var rng = SeededRandom(seed: seed)
        guard let id = Self.order(list.map(\.id), progress, done: progress.grids[chapter.rawValue] ?? [], &rng).first, let e = list.first(where: { $0.id == id }) else { return nil }
        let givens = PuzzleVariant(rng: &rng).apply(e.givens)
        return Solver.solve(givens).map { CampaignGrid(id: id, chapter: chapter, givens: givens, solution: $0, tactics: e.tactics) }
    }

    /// Ordre des essais : un tirage parmi les premiers des moins montrés, puis les autres (si un exercice ne tenait plus sa promesse).
    static func order(_ ids: [String], _ progress: CampaignProgress, done: Set<String>, _ rng: inout SeededRandom) -> [String] {
        let left = ids.filter { !done.contains($0) }, pool = left.isEmpty ? ids : left
        guard let least = pool.map({ progress.seen[$0] ?? 0 }).min() else { return [] }
        let free = pool.filter { (progress.seen[$0] ?? 0) == least }, k = rng.next(below: min(window, free.count))
        return [free[k]] + ids.filter { $0 != free[k] }
    }

    private func first(_ list: [Entry], _ chapter: Campaign.Chapter, _ role: CampaignExercise.Role, _ progress: CampaignProgress, done: Set<String>, _ rng: inout SeededRandom) -> CampaignExercise? {
        for id in Self.order(list.map(\.id), progress, done: done, &rng) {
            let e = list.first { $0.id == id }!
            if let base = state(e), let x = Self.exercise(base, e, chapter, role, &rng) { return x }
        }
        return nil
    }

    /// L'état d'un exercice, tel qu'il sera montré. `nil` : la banque d'exercices a changé sans refaire `campaign.txt`.
    func state(_ e: Entry) -> PracticeExercise? {
        let all = (practice.shelves[e.tactic]?.exercises ?? []) + (states[e.tactic] ?? [])
        return all.first { Self.id($0) == e.id }.map { Campaign.Chapter.firstSteps.tactics.contains(e.tactic) ? $0.onDigitsAlone : $0 }
    }

    static func exercise(_ base: PracticeExercise, _ e: Entry, _ chapter: Campaign.Chapter, _ role: CampaignExercise.Role, _ rng: inout SeededRandom) -> CampaignExercise? {
        guard let solution = Solver.solutions(base.givens, limit: 2).flatMap({ $0.count == 1 ? $0[0] : nil }),
              let p = PracticeBank.present(base, solution, rng: &rng) else { return nil }
        let asked = CampaignMove(p.step), known = p.move.map { m in e.moves.map(m.apply) } ?? e.moves
        // Le Coach peut choisir un autre des coups connus dans cette présentation : c'est lui qu'on explique, donc lui qu'on demande.
        let moves = [asked] + known.filter { $0.placements != asked.placements || $0.eliminations != asked.eliminations }
        return CampaignExercise(id: e.id, chapter: chapter, role: role, practice: p.exercise, solution: p.solution, step: p.step, moves: moves)
    }
}

extension CampaignMove {
    private static let signs = Array("0123456789abcdefghijklmnopqrstuv")

    init?(tactic: Tactic, code: String) {
        var placements: [Placement] = [], eliminations: [CandidateRef] = [], high: Int?, places = false
        for b in code.utf8 {
            if b == 61, high == nil, !places { places = true; continue }
            guard let v = b >= 48 && b <= 57 ? Int(b) - 48 : b >= 97 && b <= 118 ? Int(b) - 87 : nil else { return nil }
            guard let h = high else { high = v; continue }
            let k = h * 32 + v
            guard k < 729 else { return nil }
            if places { placements.append(Placement(cell: k / 9, digit: UInt8(k % 9 + 1))) } else { eliminations.append(CandidateRef(cell: k / 9, digit: UInt8(k % 9 + 1))) }
            high = nil; places = false
        }
        guard high == nil, !places, !placements.isEmpty || !eliminations.isEmpty else { return nil }
        self.init(tactic: tactic, placements: placements, eliminations: eliminations)
    }

    public var code: String {
        func two(_ cell: Int, _ digit: UInt8) -> String { let k = cell * 9 + Int(digit) - 1; return "\(Self.signs[k / 32])\(Self.signs[k % 32])" }
        return placements.map { "=" + two($0.cell, $0.digit) }.joined() + eliminations.map { two($0.cell, $0.digit) }.joined()
    }
}

extension PracticeMove {
    func apply(_ m: CampaignMove) -> CampaignMove {
        func to(_ c: Int) -> Int { source.firstIndex(of: c)! }
        return CampaignMove(tactic: m.tactic, placements: m.placements.map { Placement(cell: to($0.cell), digit: digits[Int($0.digit)]) },
                            eliminations: m.eliminations.map { CandidateRef(cell: to($0.cell), digit: digits[Int($0.digit)]) })
    }
}

extension PracticeExercise {
    /// Le même état avec les seuls chiffres posés : on oublie les candidats que d'autres coups avaient retirés.
    var onDigitsAlone: PracticeExercise {
        PracticeExercise(tactic: tactic, usage: usage, simpler: simpler, givens: givens, values: values, candidates: CoachSolver(values: values, givens: givens).candidates,
                         placements: placements, eliminations: eliminations)
    }
}

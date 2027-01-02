// Exercices par technique du Coach. Les grilles sont trouvées et vérifiées À L'AVANCE (`tools/coach/forge`), puis livrées dans
// un fichier texte commun à iOS et Android (`Resources/practice-bank.txt`). L'app ne fait que tirer une ligne, la
// transformer (chiffres, lignes, colonnes, transposition) et vérifier le résultat par UNE recherche du Coach.
//
// À part du générateur figé : rien ici n'appelle `Generator`, `LogicalSolver.nextStep`, `Grader` ni `Scoring`. Aucun code de grille partagé
// ne doit dépendre de ce tirage : pour partager un exercice, mettre la grille dans le code.

import Foundation

extension Tactic {
    /// Les techniques dans l'ordre où le moteur les essaie vraiment (`CoachBoard.stages`, puis les derniers recours). Ce n'est
    /// pas l'ordre du catalogue : `clueCover`, par exemple, est essayée avant `xWing`. Une technique essayée deux fois (petits
    /// ensembles, puis grands) compte à sa première place.
    public static let searchOrder: [Tactic] = {
        var out: [Tactic] = []
        let last: [Tactic] = [.forcingChain, .cellForcingNet, .regionForcingNet, .forcingNet]
        for t in CoachBoard.stages.flatMap(\.tactics) + last where !out.contains(t) { out.append(t) }
        return out
    }()

    private static let searchRanks: [Tactic: Int] = Dictionary(uniqueKeysWithValues: searchOrder.enumerated().map { ($1, $0) })
    public var searchRank: Int { Self.searchRanks[self]! }

    /// Le moteur ne les joue jamais de lui-même (`CoachBoard.stages`) : il faut les demander par `step(using:)`.
    public static let onDemand: [Tactic] = [.mutantJellyfish, .setEquivalence, .blossomLoop]

    /// La dernière étape du moteur (fleurs, poissons et motifs à chaînes, chaînes forcées) garde le coup le plus court de toutes ses
    /// techniques. À longueur égale, la place des cases décide : transformer la grille peut donc changer la gagnante.
    static let tiedTogether: [Tactic] = CoachBoard.stages.last!.tactics

    /// Les mouvements de lignes et de colonnes cassent une symétrie : ces techniques n'acceptent que ceux qui la gardent.
    var needsSymmetry: Bool { self == .gurthSymmetry || self == .antiGurth }
}

/// À quoi sert la technique dans un exercice.
public enum PracticeUsage: String, Sendable, CaseIterable {
    /// Depuis le départ, le Coach arrive à cet état avec les seules techniques qui la précèdent (et elle-même), et aucune de
    /// celles-là n'y trouve plus rien. Elle, si. (Exception : une chaîne de gardiens trop longue, que le Coach refuse de jouer.)
    case necessary = "n"
    /// Elle sort ici dans la résolution normale, mais une technique plus difficile a déjà servi avant. Rien de plus simple
    /// n'est disponible dans cet état.
    case used = "u"
    /// Le coup existe dans un état que la résolution normale atteint, mais le Coach peut en choisir un autre. L'exercice doit
    /// demander cette technique. Voir `PracticeExercise.simpler`.
    case present = "p"
}

/// Un exercice : une grille, l'état où la technique s'applique, et le coup attendu.
public struct PracticeExercise: Hashable, Sendable {
    public let tactic: Tactic
    public let usage: PracticeUsage
    /// Usage `present` seulement : la technique plus simple que le Coach jouerait dans cet état. `nil` : il n'y en a pas.
    public let simpler: Tactic?
    public let givens: Grid
    public let values: [UInt8]
    public let candidates: [UInt16]
    /// Le coup que le moteur trouve dans cet état. Un autre coup juste de la même technique peut exister.
    public let placements: [Placement]
    public let eliminations: [CandidateRef]

    public var solver: CoachSolver { CoachSolver(values: values, candidates: candidates, givens: givens) }

    /// Le coup et son explication, en une recherche. `nil` : l'exercice ne tient pas sa promesse.
    /// Usage `necessary` ou `used` : c'est le coup que le Coach joue de lui-même ici, donc rien de plus simple n'existe. Sinon,
    /// le coup de la technique demandée. `solution` ne sert qu'aux preuves par l'absurde (`forcingChain`, `forcingNet`).
    public func step(solution: Grid) -> CoachStep? {
        if usage == .present || Tactic.onDemand.contains(tactic) { return solver.step(using: tactic, solution: solution) }
        let proofs = tactic >= .forcingChain
        return solver.nextStep(upTo: proofs ? .forcingNet : .contradictionChain, solution: proofs ? solution : nil).flatMap { $0.tactic == tactic ? $0 : nil }
    }

    func with(_ step: CoachStep) -> PracticeExercise {
        PracticeExercise(tactic: tactic, usage: usage, simpler: simpler, givens: givens, values: values, candidates: candidates,
                         placements: step.placements, eliminations: step.eliminations)
    }

    // MARK: - Une ligne de la banque

    /// `usage;plus simple;origine;état;coup`. État : deux signes par case en base 32, soit les candidats (1…511), soit 512 + un chiffre
    /// de départ, soit 528 + un chiffre trouvé. Coup : `=` pour un chiffre placé, `-` pour un candidat retiré, puis ligne,
    /// colonne, chiffre (`-512` : retirer le 2 en L5C1).
    public init?(tactic: Tactic, line: some StringProtocol) {
        let parts = line.split(separator: ";", omittingEmptySubsequences: false)
        guard parts.count == 5, let usage = PracticeUsage(rawValue: String(parts[0])), parts[3].utf8.count == 162 else { return nil }
        let simpler = Tactic(rawValue: String(parts[1]))
        if simpler == nil, !parts[1].isEmpty { return nil }
        var codes: [Int] = []
        for b in parts[3].utf8 {
            switch b {
            case 48...57: codes.append(Int(b) - 48)
            case 97...118: codes.append(Int(b) - 87)
            default: return nil
            }
        }
        var given = Grid(), values = [UInt8](repeating: 0, count: 81), candidates = [UInt16](repeating: 0, count: 81)
        for c in 0..<81 {
            let code = codes[c * 2] * 32 + codes[c * 2 + 1]
            switch code {
            case 1...511: candidates[c] = UInt16(code)
            case 513...521: values[c] = UInt8(code - 512); given[c] = values[c]
            case 529...537: values[c] = UInt8(code - 528)
            default: return nil
            }
        }
        var placements: [Placement] = [], eliminations: [CandidateRef] = []
        for move in parts[4].split(separator: " ") {
            let m = move.utf8.map { Int($0) - 48 }
            guard m.count == 4, m[1...].allSatisfy({ (1...9).contains($0) }) else { return nil }
            let cell = (m[1] - 1) * 9 + m[2] - 1, digit = UInt8(m[3])
            switch move.first {
            case "=": placements.append(Placement(cell: cell, digit: digit))
            case "-": eliminations.append(CandidateRef(cell: cell, digit: digit))
            default: return nil
            }
        }
        guard !placements.isEmpty || !eliminations.isEmpty else { return nil }
        self.init(tactic: tactic, usage: usage, simpler: simpler, givens: given, values: values, candidates: candidates,
                  placements: placements, eliminations: eliminations)
    }

    public init(tactic: Tactic, usage: PracticeUsage, simpler: Tactic?, givens: Grid, values: [UInt8], candidates: [UInt16],
                placements: [Placement], eliminations: [CandidateRef]) {
        self.tactic = tactic
        self.usage = usage
        self.simpler = simpler
        self.givens = givens
        self.values = values
        self.candidates = candidates
        self.placements = placements
        self.eliminations = eliminations
    }

    /// La ligne à écrire dans la banque. `origin` : une lettre, pour savoir d'où vient la grille (voir l'en-tête du fichier).
    public func line(origin: String) -> String {
        let signs = Array("0123456789abcdefghijklmnopqrstuv")
        let state = (0..<81).map { c in
            let code = values[c] == 0 ? Int(candidates[c]) : (givens[c] != 0 ? 512 : 528) + Int(values[c])
            return "\(signs[code / 32])\(signs[code % 32])"
        }.joined()
        func place(_ cell: Int, _ digit: UInt8) -> String { "\(cell / 9 + 1)\(cell % 9 + 1)\(digit)" }
        let moves = placements.map { "=" + place($0.cell, $0.digit) } + eliminations.map { "-" + place($0.cell, $0.digit) }
        return "\(usage.rawValue);\(simpler?.rawValue ?? "");\(origin);\(state);\(moves.joined(separator: " "))"
    }
}

/// Ce que la banque peut promettre pour une technique.
public enum PracticeStatus: String, Sendable {
    /// Assez d'exercices, venant d'assez de solutions réellement différentes.
    case new = "NOUVELLES"
    /// Peu de solutions différentes : on varie surtout en transformant les mêmes.
    case variants = "VARIANTES"
    /// Une réserve à connaître, écrite dans `tools/coach/lots/Generateur.md`.
    case limited = "LIMITE"
}

/// Les exercices livrés. Lecture, tirage, variante : tout est déterministe.
public struct PracticeBank: Sendable {
    public struct Shelf: Sendable { public let status: PracticeStatus; public let exercises: [PracticeExercise] }
    /// La banque livrée, lue au premier usage. À appeler hors du thread principal.
    public static let shared: PracticeBank = {
        guard let url = Bundle.module.url(forResource: "practice-bank", withExtension: "txt"), let text = try? String(contentsOf: url, encoding: .utf8)
        else { fatalError("Ressource practice-bank.txt absente") }
        return PracticeBank(text: text)
    }()

    public let shelves: [Tactic: Shelf]
    /// Lignes refusées (technique inconnue de cette version, ligne abîmée) : l'app s'en passe, un test exige zéro.
    public let rejected: Int

    /// Texte de `practice-bank.txt` : `#` commentaire, `@technique statut`, puis un exercice par ligne.
    public init(text: String) {
        var exercises: [Tactic: [PracticeExercise]] = [:], status: [Tactic: PracticeStatus] = [:]
        var current: Tactic?, bad = 0
        for line in text.split(whereSeparator: \.isNewline) where !line.hasPrefix("#") {
            if line.hasPrefix("@") {
                let head = line.dropFirst().split(separator: " ")
                current = head.first.flatMap { Tactic(rawValue: String($0)) }
                if let t = current, head.count == 2, let s = PracticeStatus(rawValue: String(head[1])) { status[t] = s } else { current = nil; bad += 1 }
            } else if let t = current, let e = PracticeExercise(tactic: t, line: line) {
                exercises[t, default: []].append(e)
            } else { bad += 1 }
        }
        shelves = status.reduce(into: [:]) { $0[$1.key] = Shelf(status: $1.value, exercises: exercises[$1.key] ?? []) }
        rejected = bad
    }

    /// Un exercice prêt à jouer, avec sa solution et son coup expliqué.
    public struct Draw: Sendable {
        public let exercise: PracticeExercise
        public let solution: Grid
        public let step: CoachStep
        /// Rang de la grille d'origine dans la banque : pour ne pas redonner la même tout de suite.
        public let index: Int
        /// `false` : aucune variante essayée ne convenait, c'est la grille de la banque telle quelle.
        public let isVariant: Bool
    }

    /// Essais de variantes avant de rendre la grille d'origine.
    static let attempts = 6

    /// Tire un exercice. Même technique, même graine, même banque, même moteur : même résultat.
    ///
    /// Transformer une grille peut changer le coup que le moteur voit en premier : chaque variante est revérifiée par une recherche, et
    /// remplacée par la suivante si la technique n'y sort pas. À la fin, on rend la grille d'origine, revérifiée elle aussi. Si
    /// même elle échoue (moteur changé sans refaire la banque), on passe à l'exercice suivant. `nil` : rien à donner, jamais
    /// une grille sans la technique. À appeler hors de l'écran : les preuves par l'absurde prennent un instant.
    public func draw(_ tactic: Tactic, seed: UInt64) -> Draw? {
        guard let list = shelves[tactic]?.exercises, !list.isEmpty else { return nil }
        var rng = SeededRandom(seed: seed)
        let first = rng.next(below: list.count)
        for k in 0..<list.count {
            let index = (first + k) % list.count, base = list[index]
            guard let solution = Solver.solutions(base.givens, limit: 2).flatMap({ $0.count == 1 ? $0[0] : nil }) else { continue }
            if let p = Self.present(base, solution, rng: &rng) { return Draw(exercise: p.exercise, solution: p.solution, step: p.step, index: index, isVariant: p.move != nil) }
        }
        return nil
    }

    /// Cet exercice sous une autre présentation, revérifié, ou tel quel si aucune ne convient (`move` : `nil`).
    static func present(_ base: PracticeExercise, _ solution: Grid, rng: inout SeededRandom) -> (exercise: PracticeExercise, solution: Grid, step: CoachStep, move: PracticeMove?)? {
        for _ in 0..<attempts {
            let move = PracticeMove(for: base, rng: &rng)
            let one = move.apply(base), full = Grid(cells: move.apply(solution.cells))
            if let step = check(one, full) { return (one.with(step), full, step, move) }
        }
        return check(base, solution).map { (base.with($0), solution, $0, nil) }
    }

    /// Le coup de la technique dans cet état, s'il existe, s'il fait quelque chose et s'il est conforme à la solution.
    static func check(_ e: PracticeExercise, _ solution: Grid) -> CoachStep? {
        guard let s = e.step(solution: solution), s.tactic == e.tactic, !s.placements.isEmpty || !s.eliminations.isEmpty,
              s.placements.allSatisfy({ e.values[$0.cell] == 0 && solution[$0.cell] == $0.digit }),
              s.eliminations.allSatisfy({ e.candidates[$0.cell] & Sudoku.bit($0.digit) != 0 && solution[$0.cell] != $0.digit }) else { return nil }
        return s
    }
}

/// Une transformation qui garde toute la logique d'un ÉTAT : départs, chiffres trouvés, candidats, coup. `GridTransform` est du même
/// genre, mais ne connaît que les grilles et ne sait pas garder une symétrie.
public struct PracticeMove: Sendable {
    /// La case i reçoit le contenu de la case `source[i]`.
    let source: [Int]
    /// Nouveau chiffre de chaque chiffre (indice 0 : case vide).
    let digits: [UInt8]

    public init(for e: PracticeExercise, rng: inout SeededRandom) {
        self.init(keeping: e.tactic.needsSymmetry ? Self.closestSymmetry(e.givens) : nil, rng: &rng)
    }

    /// `symmetry` : mouvement à garder (mêmes règles que `SymmetricPuzzles.variant`).
    init(keeping symmetry: GridSymmetry?, rng: inout SeededRandom) {
        var d = Array(UInt8(1)...9)
        rng.shuffle(&d)
        digits = [0] + d
        /// Bandes et lignes au hasard.
        func anyOrder() -> [Int] {
            var bands = [0, 1, 2]
            rng.shuffle(&bands)
            return bands.flatMap { b in
                var inner = [0, 1, 2]
                rng.shuffle(&inner)
                return inner.map { b * 3 + $0 }
            }
        }
        /// Deux lignes opposées restent opposées, celle du milieu reste au milieu.
        func centredOrder() -> [Int] {
            var top = [0, 1, 2]
            rng.shuffle(&top)
            if rng.nextBool() { top = top.map { 8 - $0 } }
            let middle = rng.nextBool() ? 3 : 5
            return top + [middle, 4, 8 - middle] + top.reversed().map { 8 - $0 }
        }
        let rows = symmetry == .halfTurn || symmetry == .quarterTurn ? centredOrder() : anyOrder()
        let columns: [Int] = switch symmetry {
        case nil: anyOrder()
        case .halfTurn: centredOrder()
        case .diagonal, .quarterTurn: rows
        case .antidiagonal: (0..<9).map { 8 - rows[8 - $0] }
        }
        let transpose = symmetry == nil && rng.nextBool()
        source = (0..<81).map { i in transpose ? rows[i % 9] * 9 + columns[i / 9] : rows[i / 9] * 9 + columns[i % 9] }
    }

    /// La symétrie que les départs respectent le mieux : toutes, ou toutes sauf un indice.
    static func closestSymmetry(_ g: Grid) -> GridSymmetry {
        func misses(_ s: GridSymmetry) -> Int {
            let t = s.image
            return (0..<81).count { (g[$0] == 0) != (g[t[$0]] == 0) }
        }
        return GridSymmetry.allCases.min { misses($0) < misses($1) }!
    }

    func apply(_ cells: [UInt8]) -> [UInt8] { source.map { digits[Int(cells[$0])] } }

    func apply(_ mask: UInt16) -> UInt16 { Sudoku.digits(mask).reduce(0) { $0 | Sudoku.bit(digits[Int($1)]) } }

    public func apply(_ e: PracticeExercise) -> PracticeExercise {
        var place = [Int](repeating: 0, count: 81)
        for (to, from) in source.enumerated() { place[from] = to }
        // Rien de plus simple n'apparaît, mais une technique de la même étape peut passer devant : on ne promet plus que la présence.
        let usage = Tactic.tiedTogether.contains(e.tactic) ? .present : e.usage
        return PracticeExercise(tactic: e.tactic, usage: usage, simpler: e.simpler, givens: Grid(cells: apply(e.givens.cells)),
                                values: apply(e.values), candidates: source.map { apply(e.candidates[$0]) },
                                placements: e.placements.map { Placement(cell: place[$0.cell], digit: digits[Int($0.digit)]) },
                                eliminations: e.eliminations.map { CandidateRef(cell: place[$0.cell], digit: digits[Int($0.digit)]) })
    }
}

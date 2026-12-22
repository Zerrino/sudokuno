/// Score d'une partie, chiffre par chiffre (version 4).
///
/// Règle (depuis la version 3) : chaque goulot franchi est payé une fois, quel que soit l'ordre d'écriture.
/// - Le moteur garde ce que le joueur sait : ses chiffres justes, plus tout ce qu'il a fallu déduire pour les trouver.
/// - Pour juger un chiffre juste, il rejoue `LogicalSolver.nextStep` depuis cet état (singletons d'autres cases compris,
///   faits « de tête ») jusqu'à connaître la case. Trouvé : déduit ; sinon, ou après un essai faux dans la case : chance.
/// - Un goulot = les coups sans chiffre posé qui mènent au chiffre suivant (n'importe où). Il rapporte une fois les points
///   de sa technique la plus difficile, au coup qui le franchit ; un chiffre déjà connu vaut un singleton (10).
/// - Donc tout ordre d'écriture de chiffres déductibles donne les mêmes points de technique que l'ordre de l'explication :
///   remplir d'abord les cases dures ne rapporte ni plus ni moins. Seule la vitesse change (× 0,5 à 1,5 selon le temps
///   depuis le chiffre juste précédent et la technique la plus difficile du coup).
/// Version 4 : une case ne compte qu'une erreur tant qu'elle n'a pas reçu son chiffre juste (`MistakeCounter`, même règle
/// que `GameSession` dans l'app). −25 par erreur ainsi comptée.
/// Copie exacte : `Scoring.kt` (Android). Les deux doivent donner les mêmes points.

/// Un changement de chiffre pendant la partie (0 = case effacée).
public struct ScoredMove: Sendable, Hashable {
    public let cell: Int
    public let digit: UInt8
    /// Coup joué par un indice : il ne rapporte rien.
    public let hint: Bool
    /// Secondes écoulées depuis le début de la partie.
    public let time: Int

    public init(cell: Int, digit: UInt8, hint: Bool, time: Int = 0) {
        self.cell = cell
        self.digit = digit
        self.hint = hint
        self.time = time
    }
}

/// Le jugement d'un coup, pour le score et pour le commentaire du replay.
public enum MoveJudgement: Sendable, Hashable {
    /// Chiffre juste, et la logique permettait de le trouver : `technique` est la plus difficile qu'il fallait.
    case deduced(Technique)
    /// Chiffre juste, mais rien ne permettait encore de le connaître : un coup de chance.
    case guessed
    /// Chiffre juste trouvé après un essai faux dans la même case : compté comme un coup de chance.
    case corrected
    /// Chiffre juste, donné par un indice.
    case hinted
    /// Chiffre faux.
    case mistake
    /// Case effacée.
    case erased
    /// Chiffre juste déjà jugé : effacé puis reposé.
    case repeated
}

public struct MoveVerdict: Sendable, Hashable {
    public let judgement: MoveJudgement
    /// Pour un chiffre déduit : la technique qui donne les points de ce coup (la plus difficile des goulots qu'il franchit).
    /// Depuis la version 3 du score, toujours égale à celle du jugement `.deduced` ; gardée pour compatibilité.
    public var easiest: Technique? = nil
    /// Points rapportés par ce coup.
    public let points: Int
    /// Bonus de rapidité, en millièmes (1000 = temps de référence de la technique ; 500 à 1500). 0 si sans objet.
    public let speedPermille: Int
}

public struct GameScore: Sendable, Hashable, Codable {
    public let total: Int
    /// Chiffres justes que la logique permettait de trouver à ce moment-là.
    public let deduced: Int
    /// Chiffres justes posés sans pouvoir les connaître : des coups de chance.
    public let guessed: Int
    /// Chiffres donnés par un indice.
    public let hinted: Int
    /// Rapidité moyenne des chiffres déduits, en millièmes (1000 = temps de référence, 1500 = très rapide, 500 = très lent).
    public let timePermille: Int
    /// Version du calcul (absent = première version, à recalculer).
    public let version: Int?
    /// Technique la plus difficile qui a rapporté des points (`rawValue` de `Technique`).
    public let hardest: Int?

    public init(total: Int, deduced: Int, guessed: Int, hinted: Int, timePermille: Int, version: Int?, hardest: Int?) {
        self.total = total
        self.deduced = deduced
        self.guessed = guessed
        self.hinted = hinted
        self.timePermille = timePermille
        self.version = version
        self.hardest = hardest
    }

    public var hardestTechnique: Technique? { hardest.flatMap(Technique.init(rawValue:)) }
    public var isCurrent: Bool { version == Scoring.version }
}

public enum Scoring {
    public static let version = 4

    /// Points d'un chiffre trouvé avec cette technique, au temps de référence.
    public static func points(_ t: Technique) -> Int {
        switch t {
        case .nakedSingle: 10
        case .hiddenSingle: 10
        case .pointing: 30
        case .boxLineReduction: 30
        case .nakedPair: 40
        case .hiddenPair: 50
        case .nakedTriple: 60
        case .hiddenTriple: 70
        case .xWing: 80
        case .xyWing: 100
        case .swordfish: 120
        case .xyzWing: 120
        case .turbotFish: 150
        case .xChain: 170
        case .xyChain: 170
        case .aic: 200
        case .groupedChain: 230
        case .skLoop: 260
        case .forcingChain: 280
        case .forcingNet: 320
        }
    }

    /// Temps de référence pour trouver un chiffre avec cette technique, en secondes. Instantané : ×1,5 ; deux fois
    /// plus long : ×0,5.
    public static func referenceSeconds(_ t: Technique) -> Int {
        switch t.level {
        case .facile: 15
        case .moyen: 30
        case .difficile: 45
        case .expert: 60
        case .diabolique: 90
        case .legende: 150
        }
    }

    /// Un coup de chance rapporte toujours ça, quel que soit le temps.
    public static let guessPoints = 2
    /// Chaque erreur retire ça.
    public static let mistakePenalty = 25

    static func speed(seconds: Int, technique: Technique) -> Int {
        min(1500, max(500, 1500 - 500 * max(0, seconds) / referenceSeconds(technique)))
    }

    /// Score de la partie. `moves` : tous les changements de chiffres, dans l'ordre. `mistakes` : erreurs comptées par la
    /// partie (0 pour une grille gagnée en mode validation) ; voir `ScoreTracker.score(mistakes:)`.
    public static func score(givens: Grid, solution: Grid, level: Level, moves: [ScoredMove], mistakes: Int) -> GameScore {
        var tracker = ScoreTracker(givens: givens, solution: solution, level: level)
        for m in moves { tracker.record(m) }
        return tracker.score(mistakes: mistakes)
    }

    /// Erreurs comptées d'après le journal : une par case tant qu'elle n'a pas reçu son chiffre juste (`MistakeCounter`).
    /// Ne tient pas compte du mode validation (où les chiffres faux corrigés avant la validation ne comptent pas).
    public static func countedMistakes(solution: Grid, moves: [ScoredMove]) -> Int {
        var counter = MistakeCounter(solution: solution)
        for m in moves { counter.record(cell: m.cell, digit: m.digit) }
        return counter.count
    }

    /// Le jugement de chaque coup, dans l'ordre (pour le replay).
    public static func analyze(givens: Grid, solution: Grid, level: Level, moves: [ScoredMove]) -> [MoveVerdict] {
        var tracker = ScoreTracker(givens: givens, solution: solution, level: level)
        return moves.map { tracker.record($0) }
    }
}

/// Décompte des erreurs (depuis la version 4 du score) : une case ne compte qu'une erreur tant qu'elle n'a pas reçu son
/// chiffre juste. Taper quatre chiffres faux d'affilée dans la même case (effacée ou non entre deux) = une erreur ; une
/// fois le bon chiffre posé, la case est résolue (un chiffre faux posé plus tard par-dessus est une nouvelle erreur).
/// Même règle pour `ScoreTracker` (score, replay) et `GameSession` (compteur affiché, limite d'erreurs, historique).
public struct MistakeCounter: Sendable, Hashable {
    public let solution: Grid
    /// Erreurs comptées.
    public private(set) var count: Int
    /// Cases dont l'erreur est déjà comptée et qui n'ont pas encore reçu leur chiffre juste.
    public private(set) var pending: [Bool]

    public init(solution: Grid, count: Int = 0, pendingCells: [Int] = []) {
        self.solution = solution
        self.count = count
        pending = [Bool](repeating: false, count: 81)
        for c in pendingCells where (0..<81).contains(c) { pending[c] = true }
    }

    /// Cases en attente, dans l'ordre (pour la sauvegarde).
    public var pendingCells: [Int] { (0..<81).filter { pending[$0] } }

    /// Un chiffre posé (0 = case effacée : rien ne change). Rend `true` si c'est une nouvelle erreur.
    @discardableResult
    public mutating func record(cell: Int, digit: UInt8) -> Bool {
        guard digit != 0 else { return false }
        if digit == solution[cell] {
            pending[cell] = false
            return false
        }
        guard !pending[cell] else { return false }
        pending[cell] = true
        count += 1
        return true
    }

    /// Erreur constatée hors saisie (validation d'une grille fausse) : comptée une fois, sauf si la case l'est déjà.
    @discardableResult
    public mutating func markWrong(_ cell: Int) -> Bool {
        guard !pending[cell] else { return false }
        pending[cell] = true
        count += 1
        return true
    }
}

/// Suit une partie coup par coup : sert au score final, au score en direct et au replay. Règle : voir en tête du fichier.
///
/// `solver` accumule ce que le joueur sait. Pour juger un chiffre, on cherche sur une copie avec `nextStep` (de la
/// technique la plus simple à la plus difficile, chiffres d'autres cases compris) jusqu'à ce que la case n'ait plus
/// qu'un candidat ou que le chiffre n'ait plus qu'une place dans une unité. Trouvé : la copie devient le nouvel état
/// (le joueur a fait ce raisonnement, il ne sera plus payé). Pas trouvé : coup de chance, la copie est oubliée.
public struct ScoreTracker: Sendable {
    public let givens: Grid
    public let solution: Grid
    public let level: Level
    private var solver: LogicalSolver
    /// Cases connues « de tête » (posées dans `solver` avant d'être écrites) : la technique qui les a fait connaître.
    private var known = [Technique?](repeating: nil, count: 81)
    /// Chaque case juste n'est jugée qu'une fois.
    private var judged = [Bool](repeating: false, count: 81)
    /// Un chiffre faux a été essayé dans la case.
    private var tried = [Bool](repeating: false, count: 81)
    private var points = [Int](repeating: 0, count: 81)
    private var kind = [UInt8](repeating: 0, count: 81) // 1 déduit, 2 chance, 3 indice
    private var state: [UInt8]
    private var lastTime = 0
    private var speedSum = 0
    private var speedCount = 0
    private var hardest: Technique?
    private var mistakeCounter: MistakeCounter

    public init(givens: Grid, solution: Grid, level: Level) {
        self.givens = givens
        self.solution = solution
        self.level = level
        solver = LogicalSolver(givens)
        state = givens.cells
        mistakeCounter = MistakeCounter(solution: solution)
    }

    /// Erreurs comptées d'après les coups reçus (une par case tant qu'elle n'a pas reçu son chiffre juste).
    public var mistakes: Int { mistakeCounter.count }

    /// Points des chiffres justes actuellement sur la grille (sans les erreurs).
    public var earned: Int { (0..<81).reduce(0) { $0 + (state[$1] == solution[$1] ? points[$1] : 0) } }

    @discardableResult
    public mutating func record(_ m: ScoredMove) -> MoveVerdict {
        guard givens[m.cell] == 0 else { return MoveVerdict(judgement: .repeated, points: 0, speedPermille: 0) }
        state[m.cell] = m.digit
        mistakeCounter.record(cell: m.cell, digit: m.digit)
        if m.digit == 0 { return MoveVerdict(judgement: .erased, points: 0, speedPermille: 0) }
        if m.digit != solution[m.cell] {
            tried[m.cell] = true
            return MoveVerdict(judgement: .mistake, points: 0, speedPermille: 0)
        }
        if judged[m.cell] { return MoveVerdict(judgement: .repeated, points: 0, speedPermille: 0) }
        judged[m.cell] = true
        let elapsed = m.time - lastTime
        lastTime = max(lastTime, m.time)
        let verdict: MoveVerdict
        if m.hint {
            kind[m.cell] = 3
            verdict = MoveVerdict(judgement: .hinted, points: 0, speedPermille: 0)
        } else if !tried[m.cell], let found = deduction(cell: m.cell, digit: m.digit) {
            let t = found.technique
            let speed = Scoring.speed(seconds: elapsed, technique: t)
            let p = found.points * speed / 1000
            points[m.cell] = p
            kind[m.cell] = 1
            speedSum += speed
            speedCount += 1
            if hardest.map({ t > $0 }) ?? true { hardest = t }
            verdict = MoveVerdict(judgement: .deduced(t), easiest: t, points: p, speedPermille: speed)
        } else {
            points[m.cell] = Scoring.guessPoints
            kind[m.cell] = 2
            verdict = MoveVerdict(judgement: tried[m.cell] ? .corrected : .guessed, points: Scoring.guessPoints, speedPermille: 0)
        }
        solver.place(m.cell, m.digit)
        return verdict
    }

    /// `mistakes` : erreurs comptées par la partie. Le moteur n'en retient jamais plus que `self.mistakes` (une par case tant
    /// qu'elle n'a pas reçu son chiffre juste) : les parties d'avant la version 4, qui comptaient chaque chiffre faux, sont
    /// ainsi recalculées avec la règle actuelle ; une grille gagnée en mode validation passe 0.
    public func score(mistakes: Int) -> GameScore {
        var deduced = 0, guessed = 0, hinted = 0
        for c in 0..<81 where givens[c] == 0 && state[c] == solution[c] {
            switch kind[c] {
            case 1: deduced += 1
            case 2: guessed += 1
            case 3: hinted += 1
            default: break
            }
        }
        let total = max(0, earned - min(mistakes, self.mistakes) * Scoring.mistakePenalty)
        return GameScore(total: total, deduced: deduced, guessed: guessed, hinted: hinted,
                         timePermille: speedCount > 0 ? speedSum / speedCount : 1000,
                         version: Scoring.version, hardest: hardest?.rawValue)
    }

    /// Ce qu'il fallait pour connaître ce chiffre maintenant : la technique la plus difficile du raisonnement et ses points
    /// (au temps de référence), ou `nil` (coup de chance). Chaque goulot franchi rapporte les points de sa technique la plus
    /// difficile ; un goulot qui mène à une autre case lui laisse les points de son singleton, payés quand elle sera écrite.
    private mutating func deduction(cell: Int, digit: UInt8) -> (technique: Technique, points: Int)? {
        if solver.values[cell] == digit {
            let t = known[cell] ?? .nakedSingle
            return (t, Scoring.points(t))
        }
        var s = solver
        var learned: [Placement] = []
        var learnedBy: [Technique] = []
        var top: Technique?
        var bottleneck: Technique? // goulot en cours : depuis le dernier chiffre connu
        var total = 0
        let bit = Sudoku.bit(digit)
        while true {
            var single: Technique?
            if s.candidates[cell] == bit {
                single = .nakedSingle
            } else if Sudoku.unitsOfCell[cell].contains(where: { u in
                !Sudoku.units[u].contains { $0 != cell && s.candidates[$0] & bit != 0 }
            }) {
                single = .hiddenSingle
            }
            if let single {
                let t = max(bottleneck ?? single, single)
                top = max(top ?? t, t)
                total += Scoring.points(t)
                break
            }
            guard let step = s.nextStep()
                ?? (level == .legende ? s.expertStep() ?? s.forcingStep(solution: solution) : nil)
            else { return nil }
            let t = max(bottleneck ?? step.technique, step.technique)
            s.apply(step)
            if s.hasContradiction { return nil }
            if step.placements.isEmpty {
                bottleneck = t
                continue
            }
            // Un chiffre connu (de tête) : le goulot est franchi.
            top = max(top ?? t, t)
            bottleneck = nil
            if s.values[cell] == digit {
                total += Scoring.points(t)
                break
            }
            total += Scoring.points(t) - Scoring.points(step.technique)
            for p in step.placements {
                learned.append(p)
                learnedBy.append(step.technique)
            }
        }
        solver = s
        for (p, t) in zip(learned, learnedBy) where known[p.cell] == nil { known[p.cell] = t }
        return top.map { ($0, total) }
    }
}

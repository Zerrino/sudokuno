/// Un chiffre dans une case, ou dans un groupe de cases (« le chiffre est dans l'une d'elles »).
public struct InferenceNode: Hashable, Sendable {
    public let digit: UInt8
    public let cells: CellSet

    public init(_ digit: UInt8, _ cells: CellSet) { self.digit = digit; self.cells = cells }
    public init(_ digit: UInt8, cell: Int) { self.init(digit, CellSet([cell])) }

    public var isSingle: Bool { cells.count == 1 }
    public var candidates: [CandidateRef] { cells.cells.map { CandidateRef(cell: $0, digit: digit) } }
}

/// Pourquoi deux maillons sont liés.
public enum LinkReason: Hashable, Sendable {
    /// Même case.
    case cell(Int)
    /// Même unité (`Sudoku.units`). Lien fort : à eux deux, les maillons couvrent toutes les places du chiffre.
    case unit(Int)
    /// Les deux maillons se voient, sans partager une seule unité.
    case sight
    /// Ensemble presque verrouillé : N cases, N + 1 chiffres.
    case lockedSet(cells: CellSet, digits: [UInt8])
    /// Rectangle : sans l'un de ces chiffres en plus, la grille aurait deux solutions.
    case rectangle(cells: CellSet, digits: [UInt8])
}

/// Un lien du raisonnement. Fort : si `from` est faux, `to` est vrai. Faible : si `from` est vrai, `to` est faux.
public struct InferenceLink: Hashable, Sendable {
    public let from: InferenceNode
    public let to: InferenceNode
    public let isStrong: Bool
    public let reason: LinkReason
}

/// Une phrase à traduire : `key` est le texte français (clé de traduction), `args` ses valeurs, mises en forme par l'app.
public struct Say: Hashable, Sendable {
    public enum Arg: Hashable, Sendable {
        case digit(UInt8), digits([UInt8]), cell(Int), cells([Int]), unit(Int), units([Int]), number(Int), node(InferenceNode)
        /// Une des deux couleurs d'un coloriage : 0 = `Paint.on` (vert), 1 = `Paint.off` (bleu).
        case color(Int)
    }
    public let key: String
    public let args: [Arg]
    public init(_ key: String, _ args: Arg...) { self.key = key; self.args = args }
}

/// Ce que la grille montre pendant un temps de l'explication.
public struct Paint: Hashable, Sendable {
    public var units: [Int] = []
    public var cells: [Int] = []
    /// Cases d'un second groupe (ailes, second ensemble, nageoires).
    public var otherCells: [Int] = []
    /// Candidats du motif, ou « vrais » dans le raisonnement en cours (première couleur).
    public var on: [CandidateRef] = []
    /// Candidats opposés, ou « faux » dans le raisonnement en cours (seconde couleur).
    public var off: [CandidateRef] = []
    /// Liens à tracer.
    public var links: [InferenceLink] = []
    /// Montrer aussi ce que le coup retire ou place.
    public var showsResult = false
    /// Zones d'arrivée d'un poisson, ou seconde zone du motif (autre teinte que `units`).
    public var otherUnits: [Int] = []
    /// Candidats exclus DANS CE TEMPS (un cas, un essai) : pas forcément ce que le coup retire à la fin.
    public var excluded: [CandidateRef] = []
    /// Candidats mis de côté pendant ce temps (la nageoire vide, par exemple).
    public var faded: [CandidateRef] = []
    /// Cases à relier d'un trait, dans l'ordre. La première est répétée à la fin quand la ligne se referme.
    public var path: [Int] = []

    /// Rien à montrer.
    public static let empty = Paint()
}

/// Un temps de l'explication : une idée, et ce qu'il faut regarder pour la comprendre.
public struct Beat: Hashable, Sendable {
    public enum Role: String, Sendable { case look, why, conclude }
    public let role: Role
    public let lines: [Say]
    public let paint: Paint

    init(role: Role, lines: [Say], paint: Paint) { self.role = role; self.lines = lines; self.paint = paint }
    init(_ role: Role, _ lines: Say..., paint: Paint) { self.init(role: role, lines: lines, paint: paint) }
}

/// Un coup du Coach : ce qu'il change, et l'explication complète en plusieurs temps.
public struct CoachStep: Sendable {
    public let tactic: Tactic
    public internal(set) var placements: [Placement]
    public internal(set) var eliminations: [CandidateRef]
    public internal(set) var beats: [Beat]
    /// Chaîne refermée sur elle-même : chaque lien compte (XY-Ring, boucle X…).
    public internal(set) var isRing = false
    /// Maillons d'une chaîne, dans l'ordre (vide pour les autres techniques).
    public internal(set) var links: [InferenceLink] = []
    /// Branches d'une chaîne forcée : une par possibilité de départ.
    public internal(set) var branches: [[InferenceLink]] = []
    /// Preuve par l'absurde (`forcingChain`, `forcingNet`).
    public internal(set) var proof: ForcingProof?

    /// Couleurs du motif entier (vue d'ensemble, avant de dérouler les temps).
    public internal(set) var overview: Paint

    init(_ tactic: Tactic, placements: [Placement] = [], eliminations: [CandidateRef] = [],
         look: [Say], why: [Say], paint: Paint) {
        self.tactic = tactic
        self.placements = placements
        self.eliminations = eliminations
        overview = paint
        beats = [Beat(role: .look, lines: look, paint: paint)]
        if !why.isEmpty { beats.append(Beat(role: .why, lines: why, paint: paint)) }
        appendConclusion([])
    }

    /// Un temps par idée ou par cas, chacun avec son image. `conclusion` : phrases dites juste avant le résultat.
    init(_ tactic: Tactic, placements: [Placement] = [], eliminations: [CandidateRef] = [], beats: [Beat], overview: Paint, conclusion: [Say] = []) {
        self.tactic = tactic
        self.placements = placements
        self.eliminations = eliminations
        self.beats = beats
        self.overview = overview
        appendConclusion(conclusion)
    }

    /// Dernier temps, commun à toutes les techniques : ce qu'on retire ou ce qu'on place, chiffre par chiffre.
    private mutating func appendConclusion(_ before: [Say]) {
        var lines = before
        for p in placements { lines.append(Say("On place le %1$@ en %2$@.", .digit(p.digit), .cell(p.cell))) }
        for d in UInt8(1)...9 {
            let cells = eliminations.filter { $0.digit == d }.map(\.cell)
            if !cells.isEmpty { lines.append(Say("On retire le %1$@ de %2$@.", .digit(d), .cells(cells))) }
        }
        var paint = overview
        paint.showsResult = true
        overview.showsResult = true
        beats.append(Beat(role: .conclude, lines: lines, paint: paint))
    }
}

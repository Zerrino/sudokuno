/// Le moteur du Coach : trouve le coup logique le plus simple de tout le catalogue `Tactic`, et l'explique.
///
/// Séparé de `LogicalSolver`, qui est figé (classement des grilles, codes partagés, score). Ici on peut ajouter,
/// réordonner et améliorer librement : rien de ce que fait ce moteur n'influence une grille générée.
/// Copie Kotlin : `android/sudokukit/.../coach/`, à garder identique.
public struct CoachSolver: Sendable {
    public private(set) var values: [UInt8]
    public private(set) var candidates: [UInt16]
    /// Chiffres de départ, pour les techniques qui en dépendent (rectangles évitables, symétries, BUG inversés). `nil` : inconnus.
    public let givens: Grid?
    /// Autoriser les techniques qui supposent une solution unique. À n'activer que sur une grille vérifiée.
    public let uniqueness: Bool

    public init(_ grid: Grid, uniqueness: Bool = true) {
        self.init(values: grid.cells, givens: grid, uniqueness: uniqueness)
    }

    /// Depuis une partie en cours : `values` = chiffres posés (supposés justes).
    public init(values: [UInt8], givens: Grid?, uniqueness: Bool = true) {
        self.values = values
        self.givens = givens
        self.uniqueness = uniqueness
        candidates = LogicalSolver(Grid(cells: values)).candidates
    }

    /// Depuis un état précis (exercice, test).
    public init(values: [UInt8], candidates: [UInt16], givens: Grid?, uniqueness: Bool = true) {
        self.values = values
        self.candidates = candidates
        self.givens = givens
        self.uniqueness = uniqueness
    }

    public var isSolved: Bool { !values.contains(0) }

    /// Première case vide ayant le moins de candidats : celle qu'on révèle quand la logique est à court.
    public func mostConstrainedCell() -> Int {
        (0..<81).filter { values[$0] == 0 }.min { candidates[$0].nonzeroBitCount < candidates[$1].nonzeroBitCount }!
    }

    public mutating func apply(_ step: CoachStep) {
        for p in step.placements { place(p.cell, p.digit) }
        for e in step.eliminations { candidates[e.cell] &= ~Sudoku.bit(e.digit) }
    }

    public mutating func place(_ cell: Int, _ digit: UInt8) {
        values[cell] = digit
        candidates[cell] = 0
        for p in Sudoku.peers[cell] { candidates[p] &= ~Sudoku.bit(digit) }
    }

    /// Le coup le plus simple. `limit` : ne pas chercher au-delà de cette technique.
    /// `solution` sert seulement à ne pas essayer des hypothèses justes dans les preuves par l'absurde ; sans elle,
    /// ces preuves (les deux dernières techniques) ne sont pas cherchées.
    public func nextStep(upTo limit: Tactic = .forcingNet, solution: Grid? = nil) -> CoachStep? {
        let board = CoachBoard(self)
        if board.isBroken { return nil }
        for stage in CoachBoard.stages where stage.first <= limit {
            if let step = stage.find(board, nil), step.tactic <= limit { return step }
        }
        return board.lastResort(upTo: limit, solution: solution)
    }

    /// Un coup de cette technique précise, si la grille en contient un (exercices, campagne).
    public func step(using tactic: Tactic, solution: Grid? = nil) -> CoachStep? {
        let board = CoachBoard(self)
        if board.isBroken || (tactic.needsUniqueness && !uniqueness) { return nil }
        for stage in CoachBoard.stages where stage.tactics.contains(tactic) {
            if let step = stage.find(board, tactic), step.tactic == tactic { return step }
        }
        switch tactic {
        case .cellForcingNet, .regionForcingNet: return board.forcingNet(tactic)
        case .forcingChain, .forcingNet:
            guard let solution, let s = board.proofStep(solution: solution, nested: tactic == .forcingNet), s.tactic == tactic else { return nil }
            return s
        default: return nil
        }
    }
}

/// État d'une grille préparé pour la recherche : places de chaque chiffre, nombre de candidats…
struct CoachBoard {
    let values: [UInt8]
    let cand: [UInt16]
    let givens: Grid?
    let uniqueness: Bool
    /// `places[d]` : cases où le chiffre d (1…9) est encore possible.
    let places: [CellSet]
    let empty: CellSet
    let bivalue: [Int]

    init(_ s: CoachSolver) {
        values = s.values
        cand = s.candidates
        givens = s.givens
        uniqueness = s.uniqueness
        var p = [CellSet](repeating: CellSet(), count: 10)
        var e = CellSet()
        var two: [Int] = []
        for c in 0..<81 where s.values[c] == 0 {
            e.insert(c)
            for d in Sudoku.digits(s.candidates[c]) { p[Int(d)].insert(c) }
            if s.candidates[c].nonzeroBitCount == 2 { two.append(c) }
        }
        places = p
        empty = e
        bivalue = two
    }

    var isBroken: Bool { empty.cells.contains { cand[$0] == 0 } }

    /// Quand aucun motif ni aucune chaîne ne suffit, du plus lisible au plus long.
    func lastResort(upTo limit: Tactic, solution: Grid?) -> CoachStep? {
        if limit >= .forcingChain, let solution, let s = proofStep(solution: solution, nested: false) { return s }
        if limit >= .cellForcingNet, let s = forcingNet(nil), s.tactic <= limit { return s }
        if limit >= .forcingNet, let solution { return proofStep(solution: solution, nested: true) }
        return nil
    }

    /// Une étape de recherche : les techniques qu'elle peut trouver, de la plus simple à la plus difficile.
    /// Avec `only`, elle ne rend que cette technique-là.
    struct Stage: Sendable {
        let tactics: [Tactic]
        let find: @Sendable (CoachBoard, Tactic?) -> CoachStep?
        var first: Tactic { tactics[0] }
    }

    /// Longueur (en maillons) d'une chaîne qu'on suit encore sans se perdre.
    static let readable = 10

    /// L'ordre de recherche. Une technique plus simple passe toujours avant.
    static let stages: [Stage] = [
        Stage(tactics: [.fullHouse]) { b, _ in b.fullHouse() },
        Stage(tactics: [.hiddenSingleBox]) { b, _ in b.hiddenSingle(units: 18..<27, .hiddenSingleBox) },
        Stage(tactics: [.hiddenSingleLine]) { b, _ in b.hiddenSingle(units: 0..<18, .hiddenSingleLine) },
        Stage(tactics: [.nakedSingle]) { b, _ in b.nakedSingle() },
        Stage(tactics: [.pointing]) { b, _ in b.lockedCandidates(units: 18..<27, .pointing) },
        Stage(tactics: [.claiming]) { b, _ in b.lockedCandidates(units: 0..<18, .claiming) },
        Stage(tactics: [.lockedPair]) { b, _ in b.lockedSubset(2) },
        Stage(tactics: [.nakedPair]) { b, _ in b.nakedSubset(2, .nakedPair) },
        Stage(tactics: [.hiddenPair]) { b, _ in b.hiddenSubset(2, .hiddenPair) },
        Stage(tactics: [.lockedTriple]) { b, _ in b.lockedSubset(3) },
        Stage(tactics: [.nakedTriple]) { b, _ in b.nakedSubset(3, .nakedTriple) },
        Stage(tactics: [.hiddenTriple]) { b, _ in b.hiddenSubset(3, .hiddenTriple) },
        Stage(tactics: [.almostLockedPair]) { b, _ in b.almostLocked(2) },
        Stage(tactics: [.almostLockedTriple]) { b, _ in b.almostLocked(3) },
        // Elles se voient sur les chiffres de départ, avant toute recherche fine : on les regarde dès que les bases ne suffisent plus.
        Stage(tactics: [.clueCover]) { b, _ in b.clueCover() },
        Stage(tactics: [.gurthSymmetry]) { b, _ in b.gurthSymmetry() },
        Stage(tactics: [.antiGurth]) { b, _ in b.antiGurth() },
        Stage(tactics: [.xWing]) { b, _ in b.fish(2) },
        Stage(tactics: [.skyscraper, .twoStringKite, .crane]) { b, only in
            // Trois motifs cousins, trouvés par la même recherche : on garde le plus simple des trois.
            for t in only.map({ [$0] }) ?? [.skyscraper, .twoStringKite, .crane] {
                if let s = b.chain(.digit, maxNodes: 4, only: t) { return s }
            }
            return nil
        },
        Stage(tactics: [.emptyRectangle]) { b, _ in b.chain(.groupedDigit, maxNodes: 4, only: .emptyRectangle) },
        Stage(tactics: [.xyWing]) { b, _ in b.xyWing() },
        Stage(tactics: [.wWing]) { b, _ in b.wWing() },
        Stage(tactics: [.chuteRemotePair]) { b, _ in b.bridgedPair(crossed: false, .chuteRemotePair) },
        Stage(tactics: [.erip]) { b, _ in b.bridgedPair(crossed: true, .erip) },
        Stage(tactics: [.xyzWing]) { b, _ in b.xyzWing() },
        Stage(tactics: [.xyzRing]) { b, _ in b.xyzRing() },
        Stage(tactics: [.swordfish]) { b, _ in b.fish(3) },
        Stage(tactics: [.nakedQuad]) { b, _ in b.nakedSubset(4, .nakedQuad) },
        Stage(tactics: [.simpleColoring]) { b, _ in b.coloring(multiDigit: false) },
        Stage(tactics: [.remotePair]) { b, _ in b.remotePair() },
        Stage(tactics: [.uniqueRectangle1, .uniqueRectangle2, .uniqueRectangle4, .uniqueRectangle5, .uniqueRectangle6,
                        .uniqueRectangle3, .hiddenRectangle]) { b, only in b.uniqueRectangle(only) },
        Stage(tactics: [.avoidableRectangle]) { b, _ in b.avoidableRectangle() },
        Stage(tactics: [.bugPlusOne]) { b, _ in b.bugPlusOne() },
        Stage(tactics: [.extendedRectangle]) { b, _ in b.extendedRectangle() },
        Stage(tactics: [.incompleteRectangle]) { b, _ in b.incompleteRectangle() },
        Stage(tactics: [.avoidableRectangle2, .avoidableRectangle3]) { b, only in b.avoidableRectangleMore(only) },
        Stage(tactics: [.extendedRectangle4, .extendedRectangle3]) { b, only in b.extendedRectangleMore(only) },
        Stage(tactics: [.largeRectangle]) { b, _ in b.largeRectangle() },
        Stage(tactics: [.uniqueLoop]) { b, _ in b.uniqueLoop() },
        Stage(tactics: [.bugPlusN]) { b, _ in b.bugPlusN() },
        Stage(tactics: [.bugLite]) { b, _ in b.bugLite() },
        Stage(tactics: [.reverseBugLite]) { b, _ in b.reverseBugLite() },
        Stage(tactics: [.reverseBug]) { b, _ in b.reverseBug() },
        Stage(tactics: [.brokenWing]) { b, _ in b.brokenWing() },
        Stage(tactics: [.hiddenQuad]) { b, _ in b.hiddenSubset(4, .hiddenQuad) },
        Stage(tactics: [.finnedXWing]) { b, _ in b.finnedFish(2, sashimi: false) },
        Stage(tactics: [.sashimiXWing]) { b, _ in b.finnedFish(2, sashimi: true) },
        Stage(tactics: [.jellyfish]) { b, _ in b.fish(4) },
        Stage(tactics: [.finnedSwordfish]) { b, _ in b.finnedFish(3, sashimi: false) },
        Stage(tactics: [.sashimiSwordfish]) { b, _ in b.finnedFish(3, sashimi: true) },
        Stage(tactics: [.finnedJellyfish]) { b, _ in b.finnedFish(4, sashimi: false) },
        Stage(tactics: [.sashimiJellyfish]) { b, _ in b.finnedFish(4, sashimi: true) },
        Stage(tactics: [.wxyzWing]) { b, _ in b.alsXZ(totals: [4], .wxyzWing) },
        Stage(tactics: [.alsXZ]) { b, _ in b.alsXZ(totals: [3, 5], .alsXZ) },
        Stage(tactics: [.sueDeCoq]) { b, _ in b.sueDeCoq() },
        Stage(tactics: [.disjointSubset]) { b, _ in b.disjointSubset() },
        Stage(tactics: [.subsetCount]) { b, _ in b.subsetCount(size: 5) },
        Stage(tactics: [.fatRing]) { b, _ in b.fatRing(size: 5) },
        Stage(tactics: [.fireworkTriple]) { b, _ in b.fireworkTriple() },
        Stage(tactics: [.fireworkQuad]) { b, _ in b.fireworkQuad() },
        Stage(tactics: [.borescoper]) { b, _ in b.borescoper() },
        Stage(tactics: [.uniqueMatrix]) { b, _ in b.uniqueMatrix() },
        Stage(tactics: [.rotatingPattern]) { b, _ in b.rotatingPattern() },
        Stage(tactics: [.qiuPattern]) { b, _ in b.qiuPattern() },
        Stage(tactics: [.alignedPair]) { b, _ in b.alignedPairExclusion() },
        Stage(tactics: [.braidAnalysis]) { b, _ in b.braidAnalysis() },
        Stage(tactics: [.bivalueOddagon]) { b, _ in b.bivalueOddagon() },
        Stage(tactics: [.xChain]) { b, _ in b.chain(.digit, only: .xChain) },
        Stage(tactics: [.groupedXChain]) { b, _ in b.chain(.groupedDigit, only: .groupedXChain) },
        Stage(tactics: [.xyChain]) { b, _ in b.chain(.bivalue, only: .xyChain) },
        Stage(tactics: [.medusa]) { b, _ in b.coloring(multiDigit: true) },
        // Une aile est la plus courte des chaînes : la même recherche les trouve en premier, et leur donne leur nom.
        Stage(tactics: [.mWing, .sWing, .hWing, .lWing, .aic]) { b, only in
            // Demandée seule, une aile a toujours six maillons : inutile de chercher plus loin.
            b.chain(.basic, maxNodes: only == nil || only == .aic ? readable : 6, among: only.map { [$0] } ?? [.mWing, .sWing, .hWing, .lWing, .aic])
        },
        Stage(tactics: [.groupedAIC]) { b, _ in b.chain(.grouped, maxNodes: readable, only: .groupedAIC) },
        // Grands ensembles, puis chaînes longues : plus pénibles à suivre que ce qui précède.
        Stage(tactics: [.alsXZ]) { b, _ in b.alsXZ(totals: [6, 7, 8, 9, 10], .alsXZ) },
        Stage(tactics: [.subsetCount]) { b, _ in b.subsetCount(size: 7) },
        Stage(tactics: [.fatRing]) { b, _ in b.fatRing(size: 8) },
        Stage(tactics: [.alsXYWing]) { b, _ in b.chain(.lockedSets, maxNodes: 6, only: .alsXYWing) },
        Stage(tactics: [.alignedTriple]) { b, _ in b.alignedTriple() },
        Stage(tactics: [.aic]) { b, _ in b.chain(.basic, only: .aic) },
        Stage(tactics: [.groupedAIC]) { b, _ in b.chain(.grouped, only: .groupedAIC) },
        Stage(tactics: [.alsChain]) { b, _ in b.chain(.lockedSets, only: .alsChain) },
        Stage(tactics: [.alsWWing, .alsAIC]) { b, only in
            b.chain(.everything(rectangles: false), maxNodes: only == .alsWWing ? 6 : 24, among: only.map { [$0] } ?? [.alsWWing, .alsAIC])
        },
        Stage(tactics: [.rectangleAIC]) { b, _ in
            b.uniqueness ? b.chain(.everything(rectangles: true), only: .rectangleAIC) : nil
        },
        Stage(tactics: [.frankenSwordfish]) { b, _ in b.frankenFish() },
        Stage(tactics: [.mutantFish]) { b, _ in b.mutantFish() },
        // Le mutant se lit moins bien que les gabarits, qui suivent : il ne sort que si on le demande (fiche, exercices).
        Stage(tactics: [.frankenJellyfish, .mutantJellyfish]) { b, only in b.complexJellyfish(only ?? .frankenJellyfish) },
        Stage(tactics: [.digitTemplates]) { b, _ in b.digitTemplates() },
        Stage(tactics: [.tridagon]) { b, _ in b.tridagon() },
        Stage(tactics: [.threeDigitPattern]) { b, _ in b.impossiblePattern(3) },
        Stage(tactics: [.skLoop]) { b, _ in b.skLoopStep() },
        Stage(tactics: [.exocet, .alignedExocet, .singleTargetExocet, .seniorExocet, .doubleExocet]) { b, only in b.exocets(only) },
        Stage(tactics: [.multiSector]) { b, _ in b.multiSectorLockedSet() },
        // Un seul chiffre à la fois : un poisson ou un gabarit le retire déjà. Elle ne sort que si on la demande (fiche, exercices).
        Stage(tactics: [.setEquivalence]) { b, only in only == nil ? nil : b.setEquivalence() },
        Stage(tactics: [.fourDigitPattern]) { b, _ in b.impossiblePattern(4) },
        // Jamais la plus courte : elle ne sort que si on la demande (fiche, exercices). Voir tools/coach/lots/Fleur.md.
        Stage(tactics: [.blossomLoop]) { b, only in only == nil ? nil : b.blossomLoop(only) },
        Stage(tactics: [.deathBlossom, .krakenFish, .krakenJellyfish, .tridagonChain, .deadlyPatternChain, .impossiblePatternChain, .almostExocet, .cellForcingChain, .unitForcingChain, .contradictionChain]) { b, only in b.forcing(only) },
    ]
}

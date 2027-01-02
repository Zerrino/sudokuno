/// La campagne : apprendre les techniques une par une (`ios/docs/coach/campagne.md`). Ici, le plan seulement.
/// Rien dans la campagne n'appelle `Generator`, `Grader` ni `Scoring`, et rien n'y change le score, les classements, la série ou
/// les statistiques.
public enum Campaign {
    /// La valeur brute est un identifiant stable (sauvegardes, `campaign.txt`) : ne jamais la renommer.
    public enum Chapter: String, CaseIterable, Codable, Sendable {
        // Parcours principal, dans l'ordre
        case firstSteps, firstNotes, groups, oneDigit, wings, oneSolution, fishAndColors, lockedSets, chains
        // Maître : facultatifs, toujours ouverts
        case masterWings, masterOneDigit, masterFish, masterUniqueness, masterSymmetry, masterSets, masterExtreme, masterLastResort

        /// Titre en français : clé de traduction.
        public var title: String {
            switch self {
            case .firstSteps: "Premiers pas"
            case .firstNotes: "Les premières notes"
            case .groups: "Les groupes"
            case .oneDigit: "Suivre un seul chiffre"
            case .wings: "Les ailes"
            case .oneSolution: "Une seule solution"
            case .fishAndColors: "Poissons et couleurs"
            case .lockedSets: "Les ensembles"
            case .chains: "Les chaînes"
            case .masterWings: "Autres ailes et groupes"
            case .masterOneDigit: "Autres motifs à un chiffre"
            case .masterFish: "Autres poissons"
            case .masterUniqueness: "Unicité avancée"
            case .masterSymmetry: "Symétries et indices"
            case .masterSets: "Autres ensembles"
            case .masterExtreme: "Grilles extrêmes"
            case .masterLastResort: "Dernier recours"
            }
        }

        /// Les techniques, dans l'ordre où on les apprend.
        public var tactics: [Tactic] {
            switch self {
            case .firstSteps: [.fullHouse, .hiddenSingleBox, .hiddenSingleLine, .nakedSingle]
            case .firstNotes: [.pointing, .claiming, .nakedPair, .hiddenPair, .lockedPair]
            case .groups: [.nakedTriple, .hiddenTriple, .lockedTriple, .almostLockedPair, .almostLockedTriple]
            case .oneDigit: [.xWing, .skyscraper, .twoStringKite, .crane, .emptyRectangle]
            case .wings: [.xyWing, .wWing, .xyzWing, .xyzRing]
            case .oneSolution: [.uniqueRectangle1, .uniqueRectangle4, .hiddenRectangle, .bugPlusOne]
            case .fishAndColors: [.swordfish, .finnedXWing, .finnedSwordfish, .simpleColoring]
            case .lockedSets: [.wxyzWing, .alsXZ, .alsXYWing, .fatRing]
            case .chains: [.xChain, .xyChain, .medusa, .aic, .groupedAIC]
            case .masterWings: [.nakedQuad, .hiddenQuad, .chuteRemotePair, .erip, .remotePair, .mWing, .sWing, .hWing, .lWing]
            case .masterOneDigit: [.brokenWing, .groupedXChain, .digitTemplates]
            case .masterFish: [.sashimiXWing, .sashimiSwordfish, .jellyfish, .finnedJellyfish, .sashimiJellyfish, .frankenSwordfish,
                               .mutantFish, .frankenJellyfish, .mutantJellyfish, .krakenFish, .krakenJellyfish]
            case .masterUniqueness: [.uniqueRectangle2, .uniqueRectangle3, .uniqueRectangle5, .uniqueRectangle6, .avoidableRectangle,
                                     .avoidableRectangle2, .avoidableRectangle3, .extendedRectangle, .extendedRectangle3, .extendedRectangle4,
                                     .incompleteRectangle, .largeRectangle, .uniqueLoop, .bugPlusN, .bugLite, .reverseBug, .reverseBugLite,
                                     .borescoper, .uniqueMatrix, .rotatingPattern, .qiuPattern, .rectangleAIC, .deadlyPatternChain]
            case .masterSymmetry: [.clueCover, .gurthSymmetry, .antiGurth]
            case .masterSets: [.sueDeCoq, .disjointSubset, .subsetCount, .alignedPair, .alignedTriple, .alsWWing, .alsChain, .alsAIC,
                               .blossomLoop, .deathBlossom]
            case .masterExtreme: [.fireworkTriple, .fireworkQuad, .bivalueOddagon, .tridagon, .tridagonChain, .threeDigitPattern,
                                  .fourDigitPattern, .impossiblePatternChain, .exocet, .alignedExocet, .singleTargetExocet, .seniorExocet,
                                  .doubleExocet, .almostExocet, .skLoop, .multiSector, .braidAnalysis, .setEquivalence]
            case .masterLastResort: [.cellForcingChain, .unitForcingChain, .contradictionChain, .forcingChain, .cellForcingNet,
                                     .regionForcingNet, .forcingNet]
            }
        }

        public var isMaster: Bool { self >= .masterWings }

        /// Chapitre qui précède dans le parcours principal. `nil` : premier chapitre, ou Maître.
        public var previous: Chapter? { isMaster || self == .firstSteps ? nil : Campaign.main[Campaign.main.firstIndex(of: self)! - 1] }

        /// Ce que le joueur a vu à la fin de ce chapitre du parcours : chapitres 1 à n. Maître : ses propres techniques.
        public var learned: [Tactic] { isMaster ? tactics : Campaign.main.prefix { $0 <= self }.flatMap(\.tactics) }

        /// Chapitre 1 : l'exercice se voit sur les chiffres posés, aucun candidat n'est affiché. Ensuite, ils sont déjà remplis.
        public var showsCandidates: Bool { self != .firstSteps }

        /// Exercices guidés puis seul, à réussir par technique.
        public var guidedCount: Int { isMaster ? 0 : 2 }
        public var soloCount: Int { 3 }
        /// Exercices mélangés et grilles entières de fin de chapitre.
        public var mixedCount: Int { isMaster ? 0 : 5 }
        public var gridCount: Int { isMaster ? 0 : 1 }
    }

    public static let main = Chapter.allCases.filter { !$0.isMaster }
    public static let master = Chapter.allCases.filter(\.isMaster)

    private static let chapters: [Tactic: Chapter] = Chapter.allCases.reduce(into: [:]) { out, c in for t in c.tactics { out[t] = c } }
    /// `nil` : technique ajoutée au moteur sans être rangée dans la campagne (un test le signale).
    public static func chapter(of t: Tactic) -> Chapter? { chapters[t] }
}

extension Campaign.Chapter: Comparable {
    private static let ranks: [Self: Int] = Dictionary(uniqueKeysWithValues: allCases.enumerated().map { ($1, $0) })
    public static func < (a: Self, b: Self) -> Bool { ranks[a]! < ranks[b]! }
}

extension CoachSolver {
    /// Le coup le plus simple parmi ces techniques seulement, dans l'ordre du Coach : pour aider sur une grille de la campagne sans
    /// montrer une technique pas encore vue. Les preuves par l'absurde n'y sont jamais.
    public func nextStep(among allowed: [Tactic]) -> CoachStep? {
        let board = CoachBoard(self)
        if board.isBroken { return nil }
        for stage in CoachBoard.stages {
            for t in stage.tactics where allowed.contains(t) && (uniqueness || !t.needsUniqueness) {
                if let s = stage.find(board, t), s.tactic == t { return s }
            }
        }
        return nil
    }
}

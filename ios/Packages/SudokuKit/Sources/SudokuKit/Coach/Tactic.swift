/// Le catalogue complet du Coach, dans l'ordre où il essaie les techniques (de la plus simple à la plus difficile).
///
/// À ne pas confondre avec `Technique`, le catalogue FIGÉ qui classe les grilles et compte les points : `Tactic` ne sert
/// qu'à expliquer, aider et entraîner. On peut donc l'enrichir sans changer un seul code de grille.
/// La valeur brute est un identifiant stable (sauvegardes, progression) : ne jamais la renommer.
public enum Tactic: String, CaseIterable, Codable, Sendable, Comparable {
    // Placements
    case fullHouse, hiddenSingleBox, hiddenSingleLine, nakedSingle
    // Bases
    case pointing, claiming
    case lockedPair, nakedPair, hiddenPair, lockedTriple, nakedTriple, hiddenTriple
    case almostLockedPair, almostLockedTriple
    // Motifs à un chiffre, ailes, coloriage
    case xWing, skyscraper, twoStringKite, crane, emptyRectangle
    case xyWing, wWing, chuteRemotePair, erip, xyzWing, xyzRing, swordfish, nakedQuad, simpleColoring, remotePair
    // Unicité
    case uniqueRectangle1, uniqueRectangle2, uniqueRectangle4, uniqueRectangle5, uniqueRectangle6
    case uniqueRectangle3, hiddenRectangle, avoidableRectangle, bugPlusOne, extendedRectangle
    case incompleteRectangle, avoidableRectangle2, avoidableRectangle3, extendedRectangle4, extendedRectangle3, largeRectangle
    case uniqueLoop, bugPlusN, bugLite
    case clueCover, gurthSymmetry, antiGurth, reverseBugLite, reverseBug
    // Gardiens d'une boucle impaire
    case brokenWing
    // Poissons à nageoire, quadruplets
    case hiddenQuad, finnedXWing, sashimiXWing, jellyfish, finnedSwordfish, sashimiSwordfish
    case finnedJellyfish, sashimiJellyfish
    // Ensembles presque verrouillés et chaînes
    case wxyzWing, alsXZ, sueDeCoq, disjointSubset, subsetCount, fatRing, fireworkTriple, fireworkQuad, borescoper, uniqueMatrix, rotatingPattern, qiuPattern, alignedPair, braidAnalysis, bivalueOddagon
    case xChain, groupedXChain, xyChain, medusa, mWing, sWing, hWing, lWing, aic, groupedAIC
    case alsXYWing, alignedTriple, alsWWing, alsChain, alsAIC, rectangleAIC
    case frankenSwordfish, mutantFish, frankenJellyfish, mutantJellyfish, digitTemplates, tridagon, threeDigitPattern, skLoop, exocet
    case alignedExocet, singleTargetExocet, seniorExocet, doubleExocet, multiSector, setEquivalence, fourDigitPattern
    // Dernier recours
    case blossomLoop, deathBlossom, krakenFish, krakenJellyfish, tridagonChain, deadlyPatternChain, impossiblePatternChain, almostExocet, cellForcingChain, unitForcingChain, contradictionChain, forcingChain
    case cellForcingNet, regionForcingNet, forcingNet

    public enum Family: String, CaseIterable, Sendable {
        case singles, intersections, subsets, fish, singleDigit, wings, coloring, uniqueness, lockedSets, chains, exotic, lastResort
    }

    private static let order: [Tactic: Int] = Dictionary(uniqueKeysWithValues: allCases.enumerated().map { ($1, $0) })
    public var rank: Int { Self.order[self]! }
    public static func < (a: Tactic, b: Tactic) -> Bool { a.rank < b.rank }

    public var family: Family {
        switch self {
        case .fullHouse, .hiddenSingleBox, .hiddenSingleLine, .nakedSingle: .singles
        case .pointing, .claiming, .almostLockedPair, .almostLockedTriple: .intersections
        case .lockedPair, .nakedPair, .hiddenPair, .lockedTriple, .nakedTriple, .hiddenTriple, .nakedQuad, .hiddenQuad: .subsets
        case .xWing, .swordfish, .jellyfish, .finnedXWing, .sashimiXWing, .finnedSwordfish, .sashimiSwordfish,
             .finnedJellyfish, .sashimiJellyfish, .frankenSwordfish, .mutantFish, .frankenJellyfish, .mutantJellyfish, .krakenFish, .krakenJellyfish: .fish
        case .skyscraper, .twoStringKite, .crane, .emptyRectangle, .brokenWing, .digitTemplates: .singleDigit
        case .xyWing, .wWing, .chuteRemotePair, .erip, .xyzWing, .xyzRing, .wxyzWing, .mWing, .sWing, .hWing, .lWing: .wings
        case .simpleColoring, .medusa: .coloring
        case .uniqueRectangle1, .uniqueRectangle2, .uniqueRectangle3, .uniqueRectangle4, .uniqueRectangle5, .uniqueRectangle6,
             .hiddenRectangle, .avoidableRectangle, .bugPlusOne, .extendedRectangle,
             .incompleteRectangle, .avoidableRectangle2, .avoidableRectangle3, .extendedRectangle4, .extendedRectangle3, .largeRectangle,
             .uniqueLoop, .bugPlusN, .bugLite,
             .clueCover, .gurthSymmetry, .antiGurth, .reverseBugLite, .reverseBug,
             .borescoper, .uniqueMatrix, .rotatingPattern, .qiuPattern, .deadlyPatternChain: .uniqueness
        case .alsXZ, .sueDeCoq, .disjointSubset, .subsetCount, .fatRing, .alsXYWing, .alsWWing, .alsChain, .deathBlossom, .alignedPair, .alignedTriple: .lockedSets
        case .remotePair, .xChain, .groupedXChain, .xyChain, .aic, .groupedAIC, .alsAIC, .rectangleAIC, .blossomLoop: .chains
        case .braidAnalysis, .setEquivalence, .fireworkTriple, .fireworkQuad, .bivalueOddagon, .tridagon, .threeDigitPattern, .fourDigitPattern, .tridagonChain, .impossiblePatternChain, .almostExocet, .skLoop, .exocet,
             .alignedExocet, .singleTargetExocet, .seniorExocet, .doubleExocet, .multiSector: .exotic
        case .cellForcingChain, .unitForcingChain, .contradictionChain, .forcingChain, .cellForcingNet, .regionForcingNet, .forcingNet: .lastResort
        }
    }

    /// Repose sur l'hypothèse que la grille n'a qu'une solution (désactivable, voir `CoachSolver.uniqueness`).
    public var needsUniqueness: Bool { family == .uniqueness || self == .rectangleAIC }

    public var isPlacement: Bool { self <= .nakedSingle }

    /// Niveau auquel un joueur rencontre la technique (couleur, ordre de la campagne). N'influence jamais le classement d'une grille.
    public var level: Level {
        switch self {
        case ...(.nakedSingle): .facile
        case ...(.hiddenPair): .moyen
        case ...(.xWing): .difficile
        case ...(.brokenWing): .expert
        case ...(.groupedAIC): .diabolique
        default: .legende
        }
    }
}

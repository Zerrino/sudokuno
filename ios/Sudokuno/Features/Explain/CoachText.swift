import SudokuKit

/// Met en mots ce que dit le moteur du Coach. Les phrases elles-mêmes sont écrites dans le moteur (`Say`), pour que
/// l'explication reste à côté du raisonnement ; ici on les traduit et on met en forme cases, chiffres et unités.
/// Même logique que `CoachText.kt` côté Android.
enum CoachText {
    static func text(_ s: Say) -> String {
        // Tous les arguments sont du texte (%1$@…) : neuf au plus.
        let a = s.args.map(arg)
        let line: String = switch a.count {
        case 0: L(s.key)
        case 1: L(s.key, a[0])
        case 2: L(s.key, a[0], a[1])
        case 3: L(s.key, a[0], a[1], a[2])
        case 4: L(s.key, a[0], a[1], a[2], a[3])
        case 5: L(s.key, a[0], a[1], a[2], a[3], a[4])
        case 6: L(s.key, a[0], a[1], a[2], a[3], a[4], a[5])
        case 7: L(s.key, a[0], a[1], a[2], a[3], a[4], a[5], a[6])
        case 8: L(s.key, a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7])
        default: L(s.key, a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[8])
        }
        return line.prefix(1).uppercased() + line.dropFirst()
    }

    static func text(_ beat: Beat) -> String { beat.lines.map(text).joined(separator: " ") }

    private static func arg(_ a: Say.Arg) -> String {
        switch a {
        case .digit(let d): return "\(d)"
        case .digits(let d): return list(d.map { "\($0)" })
        case .cell(let c): return StepText.cell(c)
        case .cells(let c): return list(c.map(StepText.cell))
        case .unit(let u): return StepText.unit(u)
        case .units(let u): return units(u)
        case .number(let n): return "\(n)"
        case .node(let n): return L("le %1$@ en %2$@", "\(n.digit)", either(n.cells.cells.map(StepText.cell)))
        case .color(let k): return k == 0 ? L("verte") : L("bleue")
        }
    }

    /// « les lignes 2 et 5 », « les blocs 2 et 3 », « la ligne 2 et le bloc 4 ».
    static func units(_ u: [Int]) -> String {
        guard let first = u.first else { return "" }
        // VoiceOver nomme chaque bloc par sa place (`StepText.boxName`), pas par son numéro.
        if u.count > 1, u.allSatisfy({ $0 / 9 == first / 9 }), first < 18 || !StepText.speaking {
            let numbers = list(u.map { "\($0 % 9 + 1)" })
            return first < 9 ? L("les lignes %@", numbers) : first < 18 ? L("les colonnes %@", numbers) : L("les blocs %@", numbers)
        }
        return list(u.map(StepText.unit))
    }

    /// « 1, 3 et 4 ».
    static func list(_ items: [String]) -> String {
        guard items.count > 1 else { return items.first ?? "" }
        return L("%1$@ et %2$@", items.dropLast().joined(separator: L(", ")), items.last!)
    }

    /// « L3C1 ou L3C2 » : le chiffre est dans l'une de ces cases.
    static func either(_ items: [String]) -> String {
        guard items.count > 1 else { return items.first ?? "" }
        return L("%1$@ ou %2$@", items.dropLast().joined(separator: L(", ")), items.last!)
    }

    static func title(_ step: CoachStep) -> String { step.isRing ? L("%@ (boucle)", step.tactic.name) : step.tactic.name }

    static func role(_ r: Beat.Role) -> String {
        switch r {
        case .look: L("Regarde")
        case .why: L("Pourquoi")
        case .conclude: L("Donc")
        }
    }
}

extension Tactic.Family {
    var name: String {
        switch self {
        case .singles: L("Placements")
        case .intersections: L("Intersections")
        case .subsets: L("Groupes de cases")
        case .fish: L("Poissons")
        case .singleDigit: L("Motifs à un chiffre")
        case .wings: L("Ailes")
        case .coloring: L("Coloriage")
        case .uniqueness: L("Unicité")
        case .lockedSets: L("Ensembles presque verrouillés")
        case .chains: L("Chaînes")
        case .exotic: L("Grilles extrêmes")
        case .lastResort: L("Dernier recours")
        }
    }
}

extension Tactic {
    var name: String {
        switch self {
        case .fullHouse: L("Dernière case")
        case .hiddenSingleBox: L("Singleton caché (bloc)")
        case .hiddenSingleLine: L("Singleton caché (ligne ou colonne)")
        case .nakedSingle: L("Singleton nu")
        case .pointing: L("Pointage")
        case .claiming: L("Réduction bloc-ligne")
        case .lockedPair: L("Paire verrouillée")
        case .nakedPair: L("Paire nue")
        case .hiddenPair: L("Paire cachée")
        case .lockedTriple: L("Triplet verrouillé")
        case .nakedTriple: L("Triplet nu")
        case .hiddenTriple: L("Triplet caché")
        case .nakedQuad: L("Quadruplet nu")
        case .hiddenQuad: L("Quadruplet caché")
        case .xWing: "X-Wing"
        case .swordfish: "Swordfish"
        case .jellyfish: "Jellyfish"
        case .finnedXWing: L("%@ à nageoire", "X-Wing")
        case .sashimiXWing: L("%@ sashimi", "X-Wing")
        case .finnedSwordfish: L("%@ à nageoire", "Swordfish")
        case .sashimiSwordfish: L("%@ sashimi", "Swordfish")
        case .finnedJellyfish: L("%@ à nageoire", "Jellyfish")
        case .sashimiJellyfish: L("%@ sashimi", "Jellyfish")
        case .frankenSwordfish: L("Poisson Franken")
        case .skyscraper: L("Gratte-ciel")
        case .twoStringKite: L("Cerf-volant à deux cordes")
        case .crane: L("Grue")
        case .emptyRectangle: L("Rectangle vide")
        case .xyWing: "XY-Wing"
        case .wWing: "W-Wing"
        case .xyzWing: "XYZ-Wing"
        case .wxyzWing: "WXYZ-Wing"
        case .simpleColoring: L("Coloriage simple")
        case .medusa: L("Méduse 3D")
        case .remotePair: L("Paires à distance")
        case .uniqueRectangle1: L("Rectangle unique, type %@", "1")
        case .uniqueRectangle2: L("Rectangle unique, type %@", "2")
        case .uniqueRectangle3: L("Rectangle unique, type %@", "3")
        case .uniqueRectangle4: L("Rectangle unique, type %@", "4")
        case .uniqueRectangle5: L("Rectangle unique, type %@", "5")
        case .uniqueRectangle6: L("Rectangle unique, type %@", "6")
        case .hiddenRectangle: L("Rectangle caché")
        case .avoidableRectangle: L("Rectangle évitable")
        case .bugPlusOne: "BUG+1"
        case .extendedRectangle: L("Rectangle unique étendu")
        case .incompleteRectangle: L("Rectangle incomplet")
        case .avoidableRectangle2: L("Rectangle évitable, type %@", "2")
        case .avoidableRectangle3: L("Rectangle évitable, type %@", "3")
        case .extendedRectangle4: L("Rectangle unique étendu, type %@", "4")
        case .extendedRectangle3: L("Rectangle unique étendu, type %@", "3")
        case .largeRectangle: L("Grand rectangle étendu")
        case .fireworkTriple: L("Feu d'artifice triple")
        case .fireworkQuad: L("Feu d'artifice quadruple")
        case .alignedPair: L("Exclusion par paire")
        case .bivalueOddagon: L("Oddagone à deux chiffres")
        case .mutantFish: L("Poisson mutant")
        case .krakenFish: L("Poisson Kraken")
        case .tridagon: L("Tridagone")
        case .tridagonChain: L("Chaîne par tridagone")
        case .uniqueLoop: L("Boucle unique")
        case .bugPlusN: "BUG+n"
        case .bugLite: "BUG Lite"
        case .almostLockedPair: L("Paire presque verrouillée")
        case .almostLockedTriple: L("Triplet presque verrouillé")
        case .chuteRemotePair: L("Paires à distance dans une bande")
        case .erip: L("Paire et rectangle vide (ERIP)")
        case .mWing: "M-Wing"
        case .sWing: "S-Wing"
        case .hWing: "H-Wing"
        case .lWing: "L-Wing"
        case .alsWWing: "ALS-W-Wing"
        case .xyzRing: L("Anneau XYZ")
        case .disjointSubset: L("Ensemble réparti")
        case .subsetCount: L("Comptage de sous-ensemble")
        case .fatRing: L("Grand anneau (Fat Ring)")
        case .clueCover: L("Deux indices dans une bande")
        case .gurthSymmetry: L("Symétrie de Gurth")
        case .antiGurth: L("Symétrie impossible")
        case .reverseBugLite: L("BUG inversé léger")
        case .reverseBug: L("BUG inversé")
        case .brokenWing: L("Aile brisée")
        case .digitTemplates: L("Gabarits à un chiffre")
        case .frankenJellyfish: L("Jellyfish Franken")
        case .mutantJellyfish: L("Jellyfish mutant")
        case .krakenJellyfish: L("Jellyfish Kraken")
        case .threeDigitPattern: L("Motif impossible à trois chiffres")
        case .fourDigitPattern: L("Motif impossible à quatre chiffres")
        case .borescoper: L("Motif de Borescoper")
        case .uniqueMatrix: L("Matrice unique")
        case .rotatingPattern: L("Matrice moins une case")
        case .qiuPattern: L("Motif de Qiu")
        case .braidAnalysis: L("Analyse des tresses")
        case .alignedTriple: L("Exclusion par trois")
        case .setEquivalence: L("Égalité d'ensembles")
        case .blossomLoop: L("Boucle à fleur")
        case .deadlyPatternChain: L("Chaîne par motif d'unicité")
        case .impossiblePatternChain: L("Chaîne par motif impossible")
        case .almostExocet: L("Presque Exocet")
        case .exocet: "Exocet"
        case .alignedExocet: L("Exocet à cibles alignées")
        case .singleTargetExocet: L("Exocet à une cible")
        case .seniorExocet: L("Exocet Senior")
        case .doubleExocet: L("Double Exocet")
        case .multiSector: L("Ensemble multi-secteurs (MSLS)")
        case .cellForcingNet: L("Filet forcé par une case")
        case .regionForcingNet: L("Filet forcé par une zone")
        case .alsXZ: "ALS-XZ"
        case .alsXYWing: "ALS-XY-Wing"
        case .alsChain: L("Chaîne d'ALS")
        case .alsAIC: "ALS-AIC"
        case .sueDeCoq: "Sue de Coq"
        case .xChain: "X-Chain"
        case .groupedXChain: L("%@ groupée", "X-Chain")
        case .xyChain: "XY-Chain"
        case .aic: L("Chaîne d'inférences (AIC)")
        case .groupedAIC: L("Chaîne d'inférences groupée")
        case .rectangleAIC: L("Chaîne par rectangle unique")
        case .skLoop: "SK-Loop"
        case .deathBlossom: "Death Blossom"
        case .cellForcingChain: L("Chaîne forcée par une case")
        case .unitForcingChain: L("Chaîne forcée par une zone")
        case .contradictionChain: L("Chaîne de contradiction")
        case .forcingChain: L("Preuve par l'absurde")
        case .forcingNet: L("Réseau forcé")
        }
    }
}

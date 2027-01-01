import Foundation

/// La note d'une grille, calculée avec le Coach : la technique la plus dure donne le palier, le nombre de passages
/// difficiles et le peu de coups possibles à la fois donnent la place dans le palier.
///
/// Séparée de `Grader`, qui est figé : cette note ne sert ni aux codes `SKN1-F…Z`, ni aux grilles du jour déjà parues,
/// ni au score. Elle sert à préparer et à décrire les nouvelles grilles. Méthode et mesures : `docs/coach/niveaux.md`.
public struct PuzzleRating: Sendable, Equatable {
    /// Version du calcul. À augmenter si une constante, une technique ou l'ordre de recherche du Coach change une note.
    public static let version = 1

    /// De 1,0 à 6,9, en dixièmes (34 = « 3,4 »). Les dizaines sont le niveau.
    public let tenths: Int
    /// Technique la plus dure. `nil` : des singletons suffisent.
    public let hardest: Tactic?
    /// Passages où plus aucun chiffre n'est évident.
    public let passages: Int
    /// Dont ceux qui demandent une technique du palier de la grille.
    public let passagesAtLevel: Int
    /// Travail total, sans unité : ce qui place la grille dans son palier.
    public let effort: Double
    /// Une technique de la section « Dernier recours » de `Tactic` a servi (branches, preuves par l'absurde) : la note dit
    /// « au moins ça », pas plus. Une telle grille n'entre jamais dans la banque.
    public let usesLastResort: Bool

    public var level: Level { Level(rawValue: tenths / 10 - 1)! }

    /// `solution` doit être la seule solution de `puzzle`. `nil` : le Coach n'a pas tout déduit, la grille n'est pas notée.
    public init?(_ puzzle: Grid, solution: Grid) {
        self.init(PuzzleProfile(puzzle, solution: solution))
    }

    public init?(_ profile: PuzzleProfile) {
        guard profile.reveals == 0 else { return nil }
        hardest = profile.hardest
        passages = profile.passages.count
        usesLastResort = profile.passages.contains { $0.tactics.contains { $0 >= .blossomLoop } }

        var effort = 0.0
        for r in profile.rounds { effort += 1 + Self.search(r.kind) / Double(r.options) }
        for p in profile.passages { effort += Self.passageCost(Self.tier(p.hardest)) + 1.5 * Double(p.tactics.count - 1) }
        self.effort = effort

        // Palier : la technique la plus dure. Sans technique, un singleton nu ou un travail long font passer de Facile à Moyen.
        var tier = Self.tier(hardest)
        if tier == 1, effort >= Self.easyLimit || profile.rounds.contains(where: { $0.kind == .naked }) { tier = 2 }
        passagesAtLevel = profile.passages.filter { Self.tier($0.hardest) == tier }.count
        tenths = tier * 10 + Int(Self.position(effort, tier: tier) * 10)
    }

    // MARK: - Barème

    /// Niveau (1 à 6) d'une grille dont cette technique serait la plus dure. `nil` : singletons seulement.
    public static func levelNumber(_ t: Tactic?) -> Int { tier(t) }

    /// Palier d'une technique, de 1 à 6. Découpé sur l'ordre du catalogue, comme `Tactic.level`, mais par ce que le joueur
    /// doit noter : rien (1 et 2), les candidats d'une unité (3), d'un motif (4), d'une chaîne ou d'un ensemble (5), au-delà (6).
    static func tier(_ t: Tactic?) -> Int {
        guard let t else { return 1 }
        switch t {
        case ...(.nakedSingle): return 1
        case ...(.almostLockedTriple): return 3
        case ...(.brokenWing): return 4
        case ...(.groupedAIC): return 5
        default: return 6
        }
    }

    /// Ce que coûte la recherche quand un seul chiffre est trouvable ; deux fois moins s'il y en a deux, etc.
    /// Rapports (1 par tour ; 3,3 ; 11) tirés d'une régression sur 1 533 temps moyens de joueurs.
    static func search(_ k: PuzzleProfile.Round.Kind) -> Double {
        switch k {
        case .box: 0
        case .line: 3.3
        case .naked: 11
        }
    }

    /// 9 et 14 viennent de la même régression. 20 et 30 sont posés : trop peu de grilles de ce genre dans les données.
    static func passageCost(_ tier: Int) -> Double {
        switch tier {
        case ...3: 9
        case 4: 14
        case 5: 20
        default: 30
        }
    }

    /// Travail à partir duquel une grille en singletons n'est plus Facile.
    static let easyLimit = 15.0

    /// Place dans le palier, de 0 à 1 exclu, toujours croissante avec le travail.
    static func position(_ effort: Double, tier: Int) -> Double {
        let (start, width): (Double, Double)
        switch tier {
        case 1: return min(0.999, effort / easyLimit)
        case 2: (start, width) = (easyLimit, 15)
        case 3: (start, width) = (20, 35)
        case 4: (start, width) = (25, 50)
        case 5: (start, width) = (40, 90)
        default: (start, width) = (100, 200)
        }
        return min(0.999, 1 - exp(-max(0, effort - start) / width))
    }
}

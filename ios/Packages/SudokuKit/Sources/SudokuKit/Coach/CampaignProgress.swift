/// La progression dans la campagne. À enregistrer dans un champ facultatif de la sauvegarde.
///
/// On garde des ensembles d'identifiants, jamais des compteurs : fusionner deux sauvegardes est une simple réunion, et rien ne se perd
/// ni ne compte deux fois. Les clés sont des textes : une technique ou un chapitre inconnu de cette version reste dans le fichier.
public struct CampaignProgress: Codable, Hashable, Sendable {
    /// Leçons lues (`Tactic.rawValue`).
    public private(set) var lessons: Set<String> = []
    /// Exercices réussis sans aide : par technique, puis par chapitre pour les mélanges et les grilles.
    public private(set) var guided: [String: Set<String>] = [:]
    public private(set) var solo: [String: Set<String>] = [:]
    public private(set) var mixed: [String: Set<String>] = [:]
    public private(set) var grids: [String: Set<String>] = [:]
    /// Combien de fois chaque exercice ou grille a été montré.
    public private(set) var seen: [String: Int] = [:]

    public init() {}

    // MARK: - Ce que fait le joueur

    public mutating func readLesson(_ t: Tactic) { lessons.insert(t.rawValue) }

    /// Dès que l'exercice est à l'écran, même s'il est abandonné ensuite.
    public mutating func begin(_ e: CampaignExercise) { show(e.id) }
    public mutating func begin(_ g: CampaignGrid) { show(g.id) }
    private mutating func show(_ id: String) { seen[id] = min(seen[id] ?? 0, 999) + 1 }

    /// Exercice réussi (`CampaignJudgement.Verdict.succeeds`). Avec une aide, il ne compte pas : en donner un autre. Rend `true` s'il compte.
    @discardableResult public mutating func finish(_ e: CampaignExercise, aided: Bool) -> Bool {
        guard !aided else { return false }
        switch e.role {
        case .guided: guided[e.tactic.rawValue, default: []].insert(e.id)
        case .solo: solo[e.tactic.rawValue, default: []].insert(e.id)
        case .mixed: mixed[e.chapter.rawValue, default: []].insert(e.id)
        }
        return true
    }

    public mutating func finish(_ g: CampaignGrid) { grids[g.chapter.rawValue, default: []].insert(g.id) }

    // MARK: - Où il en est

    func solved(_ t: Tactic) -> Set<String> { (guided[t.rawValue] ?? []).union(solo[t.rawValue] ?? []) }

    public func guidedDone(_ t: Tactic) -> Int { min(guided[t.rawValue]?.count ?? 0, Campaign.chapter(of: t)?.guidedCount ?? 0) }
    public func soloDone(_ t: Tactic) -> Int { min(solo[t.rawValue]?.count ?? 0, Campaign.chapter(of: t)?.soloCount ?? 0) }
    public func mixedDone(_ c: Campaign.Chapter) -> Int { min(mixed[c.rawValue]?.count ?? 0, c.mixedCount) }
    public func gridsDone(_ c: Campaign.Chapter) -> Int { min(grids[c.rawValue]?.count ?? 0, c.gridCount) }

    /// Technique acquise : ses exercices guidés et seul sont réussis sans aide.
    public func isAcquired(_ t: Tactic) -> Bool {
        guard let c = Campaign.chapter(of: t) else { return false }
        return guidedDone(t) >= c.guidedCount && soloDone(t) >= c.soloCount
    }

    public enum Stage: Hashable, Sendable { case lesson, guided, solo, acquired }
    /// Ce qui vient ensuite pour cette technique.
    public func stage(_ t: Tactic) -> Stage {
        if isAcquired(t) { return .acquired }
        if !lessons.contains(t.rawValue), guidedDone(t) + soloDone(t) == 0 { return .lesson }
        return guidedDone(t) < Campaign.chapter(of: t)?.guidedCount ?? 0 ? .guided : .solo
    }

    public func isFinished(_ c: Campaign.Chapter) -> Bool {
        c.tactics.allSatisfy(isAcquired) && mixedDone(c) >= c.mixedCount && gridsDone(c) >= c.gridCount
    }

    /// Maître et le premier chapitre sont toujours ouverts. Les autres s'ouvrent quand le précédent est fini, ou dès que ses exercices
    /// mélangés sont réussis, sans être passé par ses leçons (« Je connais déjà »).
    public func isOpen(_ c: Campaign.Chapter) -> Bool {
        guard let previous = c.previous else { return true }
        return isFinished(previous) || isOpen(previous) && mixedDone(previous) >= previous.mixedCount
    }

    // MARK: - Sauvegarde

    /// Réunit deux sauvegardes. L'ordre ne compte pas, et fusionner deux fois ne change rien.
    public func merged(with o: CampaignProgress) -> CampaignProgress {
        var out = self
        out.lessons.formUnion(o.lessons)
        out.guided.merge(o.guided) { $0.union($1) }
        out.solo.merge(o.solo) { $0.union($1) }
        out.mixed.merge(o.mixed) { $0.union($1) }
        out.grids.merge(o.grids) { $0.union($1) }
        out.seen.merge(o.seen) { max($0, $1) }
        return out
    }

    enum CodingKeys: String, CodingKey { case lessons, guided, solo, mixed, grids, seen }

    /// Un champ absent, inconnu ou illisible n'empêche jamais de lire les autres.
    public init(from decoder: Decoder) throws {
        guard let c = try? decoder.container(keyedBy: CodingKeys.self) else { return }
        func sets(_ k: CodingKeys) -> [String: Set<String>] { ((try? c.decodeIfPresent([String: Set<String>].self, forKey: k)) ?? nil) ?? [:] }
        lessons = ((try? c.decodeIfPresent(Set<String>.self, forKey: .lessons)) ?? nil) ?? []
        guided = sets(.guided)
        solo = sets(.solo)
        mixed = sets(.mixed)
        grids = sets(.grids)
        seen = (((try? c.decodeIfPresent([String: Int].self, forKey: .seen)) ?? nil) ?? [:]).filter { $0.value > 0 }
    }

    /// Listes triées : la même progression donne toujours le même fichier, sur les deux plateformes.
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(lessons.sorted(), forKey: .lessons)
        for (k, v) in [(CodingKeys.guided, guided), (.solo, solo), (.mixed, mixed), (.grids, grids)] { try c.encode(v.mapValues { $0.sorted() }, forKey: k) }
        try c.encode(seen, forKey: .seen)
    }
}

/// Juger le coup du joueur dans un exercice de la campagne.
///
/// Règle : ne jamais dire « faux » à un joueur qui a raison. « Contraire à la solution » est la seule mauvaise réponse, et elle se
/// lit sur la solution, jamais sur la liste des coups connus. Cette liste (`campaign.txt`, cherchée à l'avance par
/// `tools/coach/campagne`) ne sert qu'à dire si c'est bien la technique demandée. Une liste incomplète donne donc, au pire, « juste,
/// mais pas le coup demandé ».

/// Un coup connu : ce qu'une technique place et retire dans cet état.
public struct CampaignMove: Hashable, Sendable {
    public let tactic: Tactic
    public let placements: [Placement]
    public let eliminations: [CandidateRef]

    public init(tactic: Tactic, placements: [Placement] = [], eliminations: [CandidateRef] = []) {
        self.tactic = tactic
        self.placements = placements.sorted { ($0.cell, $0.digit) < ($1.cell, $1.digit) }
        self.eliminations = eliminations.sorted { ($0.cell, $0.digit) < ($1.cell, $1.digit) }
    }

    public init(_ step: CoachStep) { self.init(tactic: step.tactic, placements: step.placements, eliminations: step.eliminations) }
}

public struct CampaignJudgement: Hashable, Sendable {
    public enum Verdict: String, CaseIterable, Sendable {
        /// Rien de posé ni de retiré.
        case nothing
        /// Le coup demandé, en entier.
        case asked
        /// Un autre coup juste, entier : même technique, ou technique déjà vue dans un exercice mélangé (`move.tactic`).
        case other
        /// Le coup est commencé : il reste des candidats à retirer (`missing`).
        case incomplete
        /// Juste, mais pas le coup demandé. À ne jamais appeler « faux ».
        case unrelated
        /// Contraire à la solution (`wrong`).
        case wrong
        /// L'exercice est réussi.
        public var succeeds: Bool { self == .asked || self == .other }
    }

    public let verdict: Verdict
    /// Le coup reconnu, entier ou commencé.
    public var move: CampaignMove?
    /// Ce qu'il reste à retirer. Ne montrer que leur nombre, sauf si le joueur demande de l'aide.
    public var missing: [CandidateRef] = []
    /// Justes aussi, mais d'aucun coup connu fait en entier.
    public var extra: [CandidateRef] = []
    /// Le chiffre posé ou retiré à tort, case par case.
    public var wrong: [CandidateRef] = []
}

public enum CampaignJudge {
    /// `placements` et `eliminations` : tout ce que le joueur a fait depuis le début de l'exercice. `moves` : le coup demandé d'abord.
    /// Un candidat déjà absent ne compte pas. Poser un chiffre, c'est aussi retirer les autres candidats de sa case : les deux
    /// façons de dire la même chose sont jugées pareil.
    public static func judge(placements: [Placement], eliminations: [CandidateRef], moves: [CampaignMove], candidates: [UInt16],
                             solution: Grid) -> CampaignJudgement {
        var wrong = placements.filter { solution[$0.cell] != $0.digit }.map { CandidateRef(cell: $0.cell, digit: $0.digit) }
        wrong += eliminations.filter { solution[$0.cell] == $0.digit }
        if !wrong.isEmpty { return CampaignJudgement(verdict: .wrong, wrong: sorted(wrong)) }

        func others(_ p: Placement) -> [CandidateRef] { Sudoku.digits(candidates[p.cell] & ~Sudoku.bit(p.digit)).map { CandidateRef(cell: p.cell, digit: $0) } }
        let placed = placements.filter { candidates[$0.cell] != 0 }
        let removed = eliminations.filter { candidates[$0.cell] & Sudoku.bit($0.digit) != 0 }
        if placed.isEmpty && removed.isEmpty { return CampaignJudgement(verdict: .nothing) }
        let implied = placed.flatMap(others), facts = Set(removed + implied)
        /// Le même chiffre, dans une case que voit un chiffre posé : simple conséquence, pas un retrait de plus.
        func isConsequence(_ r: CandidateRef) -> Bool { placed.contains { $0.digit == r.digit && Sudoku.sees($0.cell, r.cell) } }

        /// Ce que ce coup demande et que le joueur n'a pas fait.
        func missing(_ m: CampaignMove) -> [CandidateRef] {
            m.eliminations.filter { !facts.contains($0) } + m.placements.filter { !placed.contains($0) }.flatMap(others).filter { !facts.contains($0) }
        }
        func isDone(_ m: CampaignMove) -> Bool {
            // Un singleton n'a aucun autre candidat à retirer : il faut poser le chiffre.
            missing(m).isEmpty && m.placements.allSatisfy { placed.contains($0) || !others($0).isEmpty }
        }
        func atoms(_ m: CampaignMove) -> [CandidateRef] { m.eliminations + m.placements.flatMap(others) }

        if let k = moves.firstIndex(where: isDone) {
            // Ce que n'explique aucun des coups faits en entier : il peut y en avoir plusieurs, ou un grand qui en contient un petit.
            let m = moves[k], own = Set(moves.filter(isDone).flatMap(atoms))
            return CampaignJudgement(verdict: k == 0 ? .asked : .other, move: m, extra: sorted(facts.filter { !own.contains($0) && !isConsequence($0) }))
        }
        // Commencé : un candidat retiré à la main fait partie d'un coup connu, ou bien tout ce que dit le chiffre posé en vient.
        let known = Set(moves.flatMap(atoms))
        if removed.contains(where: { known.contains($0) && !isConsequence($0) }) || (!implied.isEmpty && known.isSuperset(of: implied)) {
            var best: (move: CampaignMove, shared: Int, missing: [CandidateRef])?
            for m in moves {
                let shared = Set(atoms(m)).intersection(facts).count, left = missing(m)
                if shared > 0, best == nil || shared > best!.shared || (shared == best!.shared && left.count < best!.missing.count && best!.move != moves[0]) { best = (m, shared, left) }
            }
            if let best { return CampaignJudgement(verdict: .incomplete, move: best.move, missing: sorted(Array(Set(best.missing)))) }
        }
        return CampaignJudgement(verdict: .unrelated)
    }

    private static func sorted(_ r: [CandidateRef]) -> [CandidateRef] { r.sorted { ($0.cell, $0.digit) < ($1.cell, $1.digit) } }
}

import SudokuKit

/// Les étapes à plusieurs techniques (mêmes listes que `CoachBoard.stages`) : dans une étape, le moteur garde parfois le coup le plus
/// court, pas la première technique. Sert à savoir si une technique de la même étape, placée avant, était possible.
enum Order {
    static let shared: [[Tactic]] = [
        [.skyscraper, .twoStringKite, .crane],
        [.uniqueRectangle1, .uniqueRectangle2, .uniqueRectangle4, .uniqueRectangle5, .uniqueRectangle6, .uniqueRectangle3, .hiddenRectangle],
        [.avoidableRectangle2, .avoidableRectangle3], [.extendedRectangle4, .extendedRectangle3],
        [.mWing, .sWing, .hWing, .lWing, .aic], [.alsWWing, .alsAIC], [.frankenJellyfish, .mutantJellyfish],
        [.exocet, .alignedExocet, .singleTargetExocet, .seniorExocet, .doubleExocet],
        [.deathBlossom, .krakenFish, .krakenJellyfish, .tridagonChain, .deadlyPatternChain, .impossiblePatternChain, .almostExocet, .cellForcingChain, .unitForcingChain, .contradictionChain],
        [.cellForcingNet, .regionForcingNet],
    ]
    /// Essayées une seconde fois plus loin, avec de plus grands ensembles ou de plus longues chaînes.
    static let twice: Set<Tactic> = [.alsXZ, .subsetCount, .fatRing, .aic, .groupedAIC]
    static func before(_ t: Tactic) -> [Tactic] { shared.first { $0.contains(t) }.map { Array($0.prefix { $0 != t }) } ?? [] }
    /// Cherche le coup le plus court parmi plusieurs techniques : les autres de la liste valent la peine d'être demandées.
    static func peers(_ t: Tactic) -> [Tactic] { t == .contradictionChain || shared[8].contains(t) ? shared[8].filter { $0 != t } : [] }
}

struct Hit { let exercise: PracticeExercise; let step: CoachStep }

struct Walker {
    /// Coups contraires à la solution, ou étiquettes impossibles : un défaut du moteur, à signaler.
    private(set) var defects: [String] = []

    /// Usage d'une technique dans cet état. `next` : le coup que le Coach joue. `highest` : la plus avancée de celles déjà jouées.
    static func usage(_ t: Tactic, next: Tactic?, highest: Int, _ s: CoachSolver, _ solution: Grid) -> (PracticeUsage, Tactic?) {
        let rank = t.searchRank
        if let next, next != t, next.searchRank < rank { return (.present, next) }
        if next != t, Order.twice.contains(t) { return (.present, next) }
        if highest <= rank || next != t {
            if let p = Order.before(t).first(where: { s.step(using: $0, solution: solution) != nil }) { return next == t ? (.used, nil) : (.present, p) }
            return highest <= rank ? (.necessary, nil) : (.present, nil)
        }
        return (.used, nil)
    }

    /// Déroule la résolution du Coach et rend, pour chaque technique voulue, les états où elle sert ou existe.
    /// `present` : techniques à demander aussi quand le Coach choisit autre chose. `goal` : s'arrêter dès qu'elle sert, ou quand
    /// le Coach l'a dépassée depuis `patience` coups.
    mutating func run(_ grid: Grid, _ solution: Grid, wanted: (Tactic, Int) -> Bool, present: [Tactic] = [], goal: Tactic? = nil, patience: Int = 4,
                      deep: Bool = true, seen: ((Tactic) -> Void)? = nil) -> [Tactic: [Hit]] {
        var s = CoachSolver(grid), highest = -1, past = 0, out: [Tactic: [Hit]] = [:]
        let proofs = deep || goal.map { $0 >= .forcingChain } ?? false
        func hit(_ step: CoachStep, _ u: (PracticeUsage, Tactic?)) -> Hit {
            Hit(exercise: PracticeExercise(tactic: step.tactic, usage: u.0, simpler: u.1, givens: grid, values: s.values, candidates: s.candidates,
                                           placements: step.placements, eliminations: step.eliminations), step: step)
        }
        while !s.isSolved {
            guard let next = s.nextStep(upTo: proofs ? .forcingNet : .contradictionChain, solution: proofs ? solution : nil) else { break }
            let t = next.tactic
            guard honest(next, s, solution, grid) else { break }
            seen?(t)
            if wanted(t, 0) { out[t, default: []].append(hit(next, Self.usage(t, next: t, highest: highest, s, solution))) }
            if !t.isPlacement {
                let asked = present + Tactic.onDemand.filter { $0.searchRank < t.searchRank } + Order.peers(t)
                for x in Set(asked).sorted() where x != t && wanted(x, x.searchRank < t.searchRank ? 0 : Found.flaw(2, t)) {
                    guard let step = s.step(using: x, solution: solution), honest(step, s, solution, grid) else { continue }
                    out[x, default: []].append(hit(step, Self.usage(x, next: t, highest: highest, s, solution)))
                }
            }
            highest = max(highest, t.searchRank)
            if let goal {
                if out[goal]?.contains(where: { $0.exercise.usage != .present }) == true { break }
                if t.searchRank > goal.searchRank { past += 1; if past > patience { break } }
            }
            s.apply(next)
        }
        return out
    }

    private mutating func honest(_ step: CoachStep, _ s: CoachSolver, _ solution: Grid, _ grid: Grid) -> Bool {
        let ok = step.placements.allSatisfy { solution[$0.cell] == $0.digit } && step.eliminations.allSatisfy { solution[$0.cell] != $0.digit }
            && !(step.placements.isEmpty && step.eliminations.isEmpty)
        if !ok { defects.append("\(step.tactic) \(grid.string)") }
        return ok
    }
}

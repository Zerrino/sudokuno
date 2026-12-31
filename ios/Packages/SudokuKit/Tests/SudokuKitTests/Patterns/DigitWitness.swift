import Testing
@testable import SudokuKit

/// Témoin écrit à part du moteur : les 46 656 façons de placer un chiffre dans une grille vide, puis un simple tri.
/// C'est le maximum démontrable sans regarder les autres chiffres. Tout retrait d'une technique à un chiffre (poisson, X-Chain,
/// coloriage, aile brisée…) doit donc tomber hors de `possible` : `check` sert à tous les lots qui en ajoutent une.
struct DigitWitness {
    var count = 0
    var possible = Set<Int>()
    var certain = Set<Int>()

    /// Chaque façon : la colonne du chiffre pour les lignes 1 à 9. Blocs vérifiés à la fin seulement, sans rien partager avec le moteur.
    static let all: [[Int]] = {
        var out: [[Int]] = []
        func go(_ p: [Int]) {
            if p.count % 3 == 0, !p.isEmpty, Set(p.suffix(3).map { $0 / 3 }).count < 3 { return }
            if p.count == 9 { out.append(p); return }
            for c in 0..<9 where !p.contains(c) { go(p + [c]) }
        }
        go([])
        return out
    }()

    private static func bit(_ c: Int) -> (UInt64, UInt64) { c < 64 ? (1 << UInt64(c), 0) : (0, 1 << UInt64(c - 64)) }
    private static let masks: [(UInt64, UInt64)] = all.map { p in
        (0..<9).reduce((UInt64(0), UInt64(0))) { m, r in let b = bit(r * 9 + p[r]); return (m.0 | b.0, m.1 | b.1) }
    }

    /// `alone` : tenir compte aussi des cases qui n'ont plus que ce candidat.
    init(_ d: UInt8, values: [UInt8], candidates: [UInt16], alone: Bool = false) {
        var allowed = (UInt64(0), UInt64(0)), fixed = (UInt64(0), UInt64(0))
        for c in 0..<81 {
            let must = values[c] == d || (alone && values[c] == 0 && candidates[c] == 1 << UInt16(d - 1)), bit = Self.bit(c)
            if must { fixed = (fixed.0 | bit.0, fixed.1 | bit.1) }
            if must || (values[c] == 0 && (candidates[c] >> UInt16(d - 1)) & 1 == 1) { allowed = (allowed.0 | bit.0, allowed.1 | bit.1) }
        }
        var either = (UInt64(0), UInt64(0)), both = (UInt64.max, UInt64.max)
        for m in Self.masks where m.0 & ~allowed.0 == 0 && m.1 & ~allowed.1 == 0 && fixed.0 & ~m.0 == 0 && fixed.1 & ~m.1 == 0 {
            either = (either.0 | m.0, either.1 | m.1)
            both = (both.0 & m.0, both.1 & m.1)
            count += 1
        }
        func cells(_ m: (UInt64, UInt64)) -> Set<Int> { Set((0..<81).filter { m.0 & Self.bit($0).0 | m.1 & Self.bit($0).1 != 0 }) }
        possible = cells(either)
        certain = count == 0 ? [] : cells(both)
        possible = possible.filter { values[$0] == 0 }
        certain = certain.filter { values[$0] == 0 }
    }

    /// Les techniques qui ne regardent qu'un chiffre. Toute nouvelle technique de ce genre s'ajoute ici.
    static let tactics: [Tactic] = [.hiddenSingleBox, .hiddenSingleLine, .pointing, .claiming, .xWing, .skyscraper, .twoStringKite, .crane, .emptyRectangle,
                                    .swordfish, .simpleColoring, .brokenWing, .finnedXWing, .sashimiXWing, .jellyfish, .finnedSwordfish, .sashimiSwordfish,
                                    .finnedJellyfish, .sashimiJellyfish, .xChain, .groupedXChain, .frankenSwordfish, .mutantFish, .frankenJellyfish, .mutantJellyfish,
                                    .digitTemplates, .setEquivalence]

    /// Le coup ne dépasse pas ce qu'un chiffre seul permet de démontrer dans cet état.
    static func check(_ step: CoachStep, _ s: CoachSolver) {
        let colored = step.overview.on + step.overview.off
        guard let d = step.placements.first?.digit ?? colored.first?.digit ?? step.eliminations.first?.digit else { return }
        #expect(colored.allSatisfy { $0.digit == d }, "\(step.tactic) regarde plusieurs chiffres")
        // Le coloriage écarte aussi une couleur qui viderait une case : il voit donc les cases qui n'ont plus que ce candidat.
        let w = DigitWitness(d, values: s.values, candidates: s.candidates, alone: step.tactic == .simpleColoring)
        #expect(step.eliminations.allSatisfy { $0.digit == d && !w.possible.contains($0.cell) }, "\(step.tactic) \(d) \(s.values) \(s.candidates)")
        #expect(w.certain.isSuperset(of: step.placements.map(\.cell)), "\(step.tactic) \(d) \(s.values)")
    }
}

@testable import SudokuKit

/// Première écriture du Junior Exocet, sans miroirs ni retraits hors du motif. Gardée comme témoin indépendant de
/// `exocets(.exocet)` : tout ce qu'elle retire doit l'être aussi par la nouvelle.
extension CoachBoard {
    private func has(_ c: Int, _ d: UInt8) -> Bool { cand[c] & Sudoku.bit(d) != 0 }

    /// Junior Exocet. Dans une bande : deux cases de base (même bloc, même ligne), 3 ou 4 chiffres en tout ; une cible dans
    /// chacun des deux autres blocs, sur les deux autres lignes ; leurs compagnes (même colonne, dernière ligne) sans aucun
    /// chiffre de base. Les trois colonnes de croisement passent par les cibles et la troisième case de la base.
    ///
    /// Preuve. Soit p un chiffre vrai de la base. Dans la bande, p n'est ni ailleurs sur la ligne de base, ni dans la
    /// troisième colonne (même bloc), ni dans une compagne : sur les colonnes de croisement, il n'y va que dans une cible.
    /// Or p occupe chacune des trois colonnes, et hors de la bande deux rangées couvrent toutes ses places (deux au plus).
    /// Il est donc dans une cible au moins. Les deux chiffres vrais de la base remplissent ainsi les deux cibles, un chacun.
    func juniorExocetWitness() -> CoachStep? {
        for turned in [false, true] {
            func at(_ l: Int, _ k: Int) -> Int { turned ? k * 9 + l : l * 9 + k }
            func line(_ l: Int) -> Int { turned ? 9 + l : l }
            func cross(_ k: Int) -> Int { turned ? k : 9 + k }
            for baseLine in 0..<9 { for stack in 0..<3 { for skip in 0..<3 {
                let ks = (0..<3).filter { $0 != skip }.map { stack * 3 + $0 }
                let base = ks.map { at(baseLine, $0) }
                guard base.allSatisfy({ values[$0] == 0 }) else { continue }
                let mask = union(base)
                guard (3...4).contains(mask.nonzeroBitCount) else { continue }
                let rest = (0..<3).map { baseLine / 3 * 3 + $0 }.filter { $0 != baseLine }
                let far = (0..<3).filter { $0 != stack }
                for (l1, l2) in [(rest[0], rest[1]), (rest[1], rest[0])] {
                    for i in 0..<9 {
                        let k1 = far[0] * 3 + i / 3, k2 = far[1] * 3 + i % 3
                        let targets = [at(l1, k1), at(l2, k2)], mates = [at(l2, k1), at(l1, k2)]
                        guard targets.allSatisfy({ values[$0] == 0 && cand[$0] & mask != 0 }),
                              mates.allSatisfy({ values[$0] != 0 ? mask & Sudoku.bit(values[$0]) == 0 : cand[$0] & mask == 0 }) else { continue }
                        let columns = [stack * 3 + skip, k1, k2]
                        let outside = (0..<9).filter { $0 / 3 != baseLine / 3 }
                        // Miroirs : le chiffre de la cible 1 est aussi dans l'autre bloc, à côté de la cible 2 (et inversement).
                        let mirrors = [(0..<3).map { at(l2, far[1] * 3 + $0) }.filter { $0 != targets[1] },
                                       (0..<3).map { at(l1, far[0] * 3 + $0) }.filter { $0 != targets[0] }]
                        // Pour chaque chiffre : dans quelles cibles il peut aller. `nil` : le motif n'est pas un Exocet.
                        var allowed: [UInt8: [Bool]] = [:]
                        var valid = true
                        // Chiffres exclus, cible par cible, avec leur raison (pour l'explication).
                        var alone: [UInt8] = [], crossed: [(digit: UInt8, target: Int)] = [], mirrored: [(digit: UInt8, target: Int)] = []
                        for d in Sudoku.digits(mask) {
                            let spots = outside.flatMap { l in columns.map { (l, $0) } }.filter { values[at($0.0, $0.1)] == d || has(at($0.0, $0.1), d) }
                            let ls = Array(Set(spots.map(\.0))).sorted(), cs = Array(Set(spots.map(\.1))).sorted()
                            var fits = targets.map { has($0, d) }
                            func covered(_ usedLines: [Int], _ usedColumns: [Int]) -> Bool { spots.allSatisfy { usedLines.contains($0.0) || usedColumns.contains($0.1) } }
                            // Deux couvertures au plus : deux rangées, ou une rangée et une colonne de croisement, ou deux colonnes.
                            let mixed = cs.filter { c in ls.contains { covered([$0], [c]) } || covered([], [c]) || cs.contains { covered([], [c, $0]) } }
                            guard ls.count <= 2 || !mixed.isEmpty else { valid = false; break }
                            // Une seule couverture suffit : il faudrait d dans les deux cibles, impossible.
                            if ls.count <= 1 || cs.count <= 1 { fits = [false, false]; alone.append(d) }
                            // Couvert par la colonne d'une cible : si d était dans cette cible, il manquerait une de ses trois places.
                            for (t, k) in [k1, k2].enumerated() where fits[t] && mixed.contains(k) { fits[t] = false; crossed.append((d, t)) }
                            for t in 0..<2 where fits[t] && !mirrors[t].contains(where: { values[$0] == d || has($0, d) }) { fits[t] = false; mirrored.append((d, t)) }
                            allowed[d] = fits
                        }
                        guard valid else { continue }
                        // Couples encore possibles : p en cible 1, q en cible 2, et les deux dans la base.
                        var inTarget: [UInt16] = [0, 0], inBase: [UInt16] = [0, 0]
                        for (p, fp) in allowed where fp[0] { for (q, fq) in allowed where fq[1] && p != q {
                            for (x, y) in [(p, q), (q, p)] where has(base[0], x) && has(base[1], y) {
                                inTarget[0] |= Sudoku.bit(p); inTarget[1] |= Sudoku.bit(q)
                                inBase[0] |= Sudoku.bit(x); inBase[1] |= Sudoku.bit(y)
                            }
                        } }
                        guard inBase[0] != 0 else { continue }
                        let elim = (0..<2).flatMap { refs([targets[$0]], mask: ~inTarget[$0]) } + (0..<2).flatMap { refs([base[$0]], mask: ~inBase[$0]) }
                        guard !elim.isEmpty else { continue }
                        let gone = Sudoku.digits(mask).filter { inBase[0] & Sudoku.bit($0) == 0 && inBase[1] & Sudoku.bit($0) == 0 }
                        let lines = columns.sorted().map(cross)
                        let paint = Paint(units: lines, cells: base, otherCells: targets, on: refs(base, mask: mask), off: refs(targets, mask: mask))
                        let beyond = outside.flatMap { l in columns.map { at(l, $0) } }.sorted()
                        var beats = [
                            Beat(.look, Say("D'abord la base, deux cases alignées d'un bloc : %1$@. Elles n'ont que ces candidats : %2$@. Deux d'entre eux sont les bons.", .cells(base), .digits(Sudoku.digits(mask))),
                                 paint: Paint(cells: base, on: refs(base, mask: mask))),
                            Beat(.look, Say("Puis les cibles, une dans chacun des deux blocs voisins : %1$@ et %2$@. À côté de chaque cible, une case ne doit avoir aucun chiffre de la base, sa compagne : %3$@.", .cell(targets[0]), .cell(targets[1]), .cells(mates)),
                                 paint: Paint(cells: targets, otherCells: mates, off: refs(targets, mask: mask))),
                            Beat(.why, Say("Prends un des deux bons chiffres de la base et suis %1$@. Dans les trois blocs alignés, ce chiffre n'y a de place que dans une cible : ailleurs, la base l'exclut ou la compagne ne l'a pas.", .units(lines)),
                                 paint: Paint(units: lines, cells: base, otherCells: targets, on: refs(base, mask: mask), off: refs(targets, mask: mask))),
                            Beat(.why, Say("Il doit y figurer trois fois, une par zone. Hors de ces blocs, ses places se rangent dans deux zones : il ne peut y être que deux fois au plus. Il occupe donc au moins une cible."),
                                 paint: Paint(units: lines, otherCells: targets, on: refs(beyond, mask: mask), off: refs(targets, mask: mask))),
                            Beat(.why, Say("Les deux bons chiffres de la base occupent chacun au moins une cible, et il y a deux cibles : une chacun. Tout autre candidat y est impossible."),
                                 paint: Paint(cells: base, otherCells: targets, on: refs(base, mask: mask), off: refs(targets, mask: mask), excluded: refs(targets, mask: ~mask))),
                        ]
                        for d in alone {
                            beats.append(Beat(.why, Say("Hors de ces blocs, ces trois zones ne peuvent recevoir le %1$@ qu'une fois au plus. S'il était dans la base, il lui faudrait les deux cibles, et l'autre chiffre de la base n'en aurait aucune : c'est impossible.", .digit(d)),
                                              paint: Paint(units: lines, cells: base, otherCells: targets, on: refs(beyond, mask: Sudoku.bit(d)), excluded: refs(base + targets, mask: Sudoku.bit(d)))))
                        }
                        for (d, t) in crossed {
                            beats.append(Beat(.why, Say("Si %2$@ prenait le %1$@, ce chiffre n'aurait plus assez de places hors de ces blocs pour les deux autres zones : %2$@ perd donc le %1$@.", .digit(d), .cell(targets[t])),
                                              paint: Paint(units: lines, cells: [targets[t]], on: refs(beyond, mask: Sudoku.bit(d)), excluded: [CandidateRef(cell: targets[t], digit: d)])))
                        }
                        for (d, t) in mirrored {
                            beats.append(Beat(.why, Say("Si %2$@ prenait le %1$@, le bloc de %3$@ devrait aussi le placer juste à côté de cette autre cible, en %4$@. Le %1$@ n'y est pas possible : %2$@ le perd donc.", .digit(d), .cell(targets[t]), .cell(targets[1 - t]), .cells(mirrors[t])),
                                              paint: Paint(cells: [targets[t]], otherCells: mirrors[t] + [targets[1 - t]], excluded: [CandidateRef(cell: targets[t], digit: d)])))
                        }
                        if !gone.isEmpty {
                            beats.append(Beat(.why, Say("Les deux bons chiffres de la base sont dans les cibles. Un chiffre qui n'a plus de cible possible n'est donc pas dans la base : %1$@.", .digits(gone)),
                                              paint: Paint(cells: base, otherCells: targets, excluded: gone.flatMap { refs(base, mask: Sudoku.bit($0)) })))
                        }
                        return CoachStep(.exocet, eliminations: elim, beats: beats, overview: paint)
                    }
                }
            } } }
        }
        return nil
    }
}

/// Ce qu'on tire d'un motif impossible quand ses cases ne contiennent que les chiffres `mask`.
/// Ses autres candidats sont les « gardiens » : au moins un est vrai (jamais « exactement un »).
/// Partagé par toutes les techniques de ce genre (boucles, BUG, rectangles, matrices, motifs à trois chiffres).
extension CoachBoard {
    struct GuardianResult {
        /// 1 : une seule case gardienne. 2 : exclusion commune. 3 : ensemble nu virtuel. 4 : chiffre enfermé.
        let type: Int
        let eliminations: [CandidateRef]
        let why: [Say]
        var units: [Int] = []
        var otherCells: [Int] = []
    }

    /// La première conclusion utile, dans l'ordre des types. `cells` : cases vides du motif.
    func guardianResult(_ cells: [Int], _ mask: UInt16, types: ClosedRange<Int> = 1...4) -> GuardianResult? {
        let roof = cells.filter { cand[$0] & ~mask != 0 }
        guard !roof.isEmpty else { return nil }
        for t in types {
            let r = switch t {
            case 1: singleGuardian(roof, mask)
            case 2: commonExclusion(roof, mask)
            case 3: virtualSubset(roof, mask)
            default: lockedDigit(roof, mask)
            }
            if let r { return r }
        }
        return nil
    }

    /// Une seule case porte des gardiens : elle en prend un, donc aucun chiffre du motif.
    private func singleGuardian(_ roof: [Int], _ mask: UInt16) -> GuardianResult? {
        guard roof.count == 1 else { return nil }
        let elim = refs(roof, mask: mask)
        return elim.isEmpty ? nil : GuardianResult(type: 1, eliminations: elim, why: [onlyWayOut(roof[0], mask)])
    }

    /// Une seule case gardienne : ce qu'elle prend, hors des chiffres `mask`.
    func onlyWayOut(_ c: Int, _ mask: UInt16) -> Say {
        let extra = Sudoku.digits(cand[c] & ~mask)
        return extra.count == 1
            ? Say("Seule %1$@ peut éviter cela : elle prend forcément le %2$@.", .cell(c), .digit(extra[0]))
            : Say("Seule %1$@ peut éviter cela : elle prend forcément un de ses autres candidats, %2$@.", .cell(c), .digits(extra))
    }

    /// Au moins un gardien est vrai : un candidat que chacun d'eux exclut est faux.
    private func commonExclusion(_ roof: [Int], _ mask: UInt16) -> GuardianResult? {
        let guards = refs(roof, mask: ~mask)
        let digits = Set(guards.map(\.digit))
        var elim: [CandidateRef] = []
        for c in empty.cells {
            for d in Sudoku.digits(cand[c]) where guards.allSatisfy({ g in
                g.cell == c ? g.digit != d : g.digit == d && Sudoku.sees(g.cell, c)
            }) { elim.append(CandidateRef(cell: c, digit: d)) }
        }
        guard !elim.isEmpty else { return nil }
        let why = digits.count == 1
            ? Say("Pour l'éviter, au moins une de ces cases contient le %1$@ : %2$@. Une case qui les voit toutes ne peut donc pas l'avoir.", .digit(guards[0].digit), .cells(roof))
            : Say("Pour l'éviter, au moins un des candidats en plus est vrai. Chacun d'eux, s'il est vrai, exclut les candidats retirés ici : ils sont donc faux.")
        return GuardianResult(type: 2, eliminations: elim, why: [why])
    }

    /// Les cases gardiennes, dans une même zone, comptent pour une case qui n'aurait que les gardiens. Avec k autres
    /// cases de la zone et k + 1 chiffres en tout, ces chiffres sont tous utilisés là.
    private func virtualSubset(_ roof: [Int], _ mask: UInt16) -> GuardianResult? {
        guard roof.count >= 2 else { return nil }
        let extra = union(roof) & ~mask
        for u in CellSet(roof).commonUnits {
            let free = (empty & CellSet.units[u] - CellSet(roof)).cells
            for k in 1...4 where k < free.count {
                for combo in combinations(free, k) {
                    let all = extra | union(combo)
                    guard all.nonzeroBitCount == k + 1 else { continue }
                    let elim = refs(free.filter { !combo.contains($0) }, mask: all)
                    guard !elim.isEmpty else { continue }
                    return GuardianResult(type: 3, eliminations: elim, why: [
                        Say("Au moins une des cases %1$@ prend donc un des candidats en plus : %2$@. Traite-les comme une seule case qui n'aurait que ceux-là.", .cells(roof), .digits(Sudoku.digits(extra))),
                        Say("Avec %1$@, cela fait %2$@ cases pour les %2$@ chiffres %3$@ dans %4$@ : ils y sont tous utilisés, et les autres cases de la zone les perdent.", .cells(combo), .number(k + 1), .digits(Sudoku.digits(all)), .unit(u))
                    ], units: [u], otherCells: combo)
                }
            }
        }
        return nil
    }

    /// Deux cases gardiennes, seules places d'un chiffre du motif dans leur zone : l'une l'a, l'autre ne peut donc prendre
    /// aucun chiffre du motif, sinon il serait complet.
    private func lockedDigit(_ roof: [Int], _ mask: UInt16) -> GuardianResult? {
        guard roof.count == 2 else { return nil }
        for u in CellSet(roof).commonUnits {
            for d in Sudoku.digits(mask) where inUnit(u, d) == CellSet(roof) {
                let elim = refs(roof, mask: mask & ~Sudoku.bit(d))
                guard !elim.isEmpty else { continue }
                return GuardianResult(type: 4, eliminations: elim, why: [
                    Say("Dans %1$@, le %2$@ n'a de place qu'en %3$@ : une des deux le contient.", .unit(u), .digit(d), .cells(roof)),
                    Say("L'autre ne peut pas prendre un autre chiffre du motif, sinon il serait complet. Aucune des deux ne garde donc ces chiffres : %1$@.", .digits(Sudoku.digits(mask & ~Sudoku.bit(d))))
                ], units: [u])
            }
        }
        return nil
    }
}

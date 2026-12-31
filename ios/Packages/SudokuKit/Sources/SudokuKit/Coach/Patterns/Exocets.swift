/// Les Exocets : cibles en diagonale (le Junior Exocet), cibles alignées, une seule cible, Senior, double.
///
/// DÉCOR. On tourne la grille si besoin : `line` et `column` ci-dessous sont des lignes et des colonnes, ou l'inverse.
/// - Bande : trois lignes voisines, donc trois blocs.
/// - Base : deux cases vides d'une même ligne L et d'un même bloc b. D : leurs candidats, trois ou quatre chiffres.
/// - Zones suivies : trois colonnes, une par bloc. k0 est celle de b qui n'a pas de case de base.
/// - S : les 18 cases de ces trois colonnes hors de la bande.
/// - Proches : les quatre cases de k1 et k2 dans la bande, hors de L. Celles qui ne peuvent avoir aucun chiffre de D, ni
///   posé ni candidat, sont les compagnes. TOUTES les autres sont des cibles (condition testée : `near` est repris en entier).
///
/// LEMME 1 (trois zones). Soit d un chiffre juste de la base. d va une fois dans chacune des trois colonnes. Dans la bande,
/// L et b lui sont fermés (la base les a déjà), donc k0 aussi, et les compagnes ne l'ont pas : il n'y va que dans une cible.
/// Ses trois places sont donc trois cases, une par colonne, sur trois lignes différentes, prises dans les cibles et S.
/// Une telle disposition existe si et seulement si `complete` est vrai (théorème de Hall sur trois ensembles). Deux cases
/// de colonnes suivies différentes sont dans des blocs différents : la ligne est leur seule zone commune possible.
///
/// CONDITION C pour un chiffre d de D : S sans les cibles ne contient pas de disposition complète de d. Alors d, s'il est
/// juste, est dans une cible au moins. Un tel chiffre est « limité », les autres sont « libres ».
///
/// DEUX CIBLES (alignées, Senior), C vraie pour tout D. Les deux chiffres justes, différents, occupent chacun au moins une
/// des deux cibles : une chacun. Les cibles contiennent exactement les deux chiffres de la base. La preuve ne dit rien de
/// la place des cibles : elle vaut pour les deux cibles sur la même ligne, dans la même colonne, ou dans S.
///
/// UNE CIBLE t, un seul chiffre libre w. Deux chiffres justes limités devraient être tous deux en t : impossible. La base
/// contient donc w et un chiffre limité, et celui-ci est en t. w n'est pas en t : ses trois places sont dans S.
///
/// DOUBLE. Deux Exocets à deux cibles dans la bande, mêmes trois colonnes, bases sur deux lignes et dans deux blocs, cibles
/// toutes différentes, quatre chiffres en tout, et chaque cible du premier voit les deux cases de la seconde base. Un chiffre
/// juste de la première base est dans une de ses cibles, donc pas dans la seconde base. Deux chiffres et deux autres parmi
/// quatre : les bases contiennent les quatre chiffres, chacun une fois. Chacun est « sûr ».
///
/// RETRAITS, dans l'ordre de `ExocetRule` ; chacun est démontré à côté de son code, dans `exocetHits`.
/// Pas de retrait dans les compagnes : elles n'ont, par définition, aucun chiffre de D.
///
/// Sources : David P Bird, « JExocet Compendium », http://forum.enjoysudoku.com/jexocet-compendium-t32370.html (pièces 02,
/// 12, 14) ; https://www.sudokuwiki.org/Double_Exocet. Aucune règle n'est reprise sans sa preuve.

/// Pourquoi un candidat tombe.
enum ExocetRule: Int, CaseIterable {
    case targetOutsider, targetWild, targetCrossing, targetMirror, targetPairing
    case baseGone, basePairing
    case mirrorTwin, mirrorLocked
    case outsideBase, outsideTargets, outsideLines
}

enum ExocetForm: Int, CaseIterable {
    /// Cibles en diagonale : le Junior Exocet.
    case diagonal
    /// Cibles sur la même ligne, puis cibles dans la même colonne (donc le même bloc).
    case aligned, stacked
    case single, senior, double
}

struct ExocetHit { let rule: ExocetRule; let refs: [CandidateRef]; let lines: [Say]; let paint: Paint }

/// Une base, ses trois colonnes, ses cibles.
struct Exocet {
    let turned: Bool
    let line: Int
    /// k0 (bloc de la base), k1, k2.
    let columns: [Int]
    let base: [Int]
    let mask: UInt16
    let targets: [Int]
    let mates: [Int]
    let form: ExocetForm
    /// Le chiffre libre de l'Exocet à une cible.
    let wild: UInt8?
    /// `rest[d]` : pour chacune des trois colonnes, les lignes de S, sans les cibles, où d est posé ou candidat.
    let rest: [[UInt16]]

    func at(_ l: Int, _ k: Int) -> Int { turned ? k * 9 + l : l * 9 + k }
    func line(of c: Int) -> Int { turned ? c % 9 : c / 9 }
    func column(of c: Int) -> Int { turned ? c / 9 : c % 9 }
    func lineUnit(_ l: Int) -> Int { turned ? 9 + l : l }
    func columnUnit(_ k: Int) -> Int { turned ? k : 9 + k }
    var columnUnits: [Int] { columns.sorted().map(columnUnit) }
    /// Les trois blocs alignés.
    var boxes: [Int] { (0..<3).map { 18 + Sudoku.box(at(line, $0 * 3)) } }
    func inBand(_ c: Int) -> Bool { line(of: c) / 3 == line / 3 }

    /// Une case de chaque colonne, sur trois lignes différentes : possible si et seulement si (Hall) k colonnes offrent
    /// toujours au moins k lignes.
    static func complete(_ m: [UInt16]) -> Bool {
        m[0] != 0 && m[1] != 0 && m[2] != 0 && (m[0] | m[1]).nonzeroBitCount >= 2 && (m[0] | m[2]).nonzeroBitCount >= 2
            && (m[1] | m[2]).nonzeroBitCount >= 2 && (m[0] | m[1] | m[2]).nonzeroBitCount >= 3
    }

    /// Les places de d s'il est dans la cible t : t dans sa colonne, S dans les deux autres. L'autre cible a un autre chiffre.
    func pattern(_ d: UInt8, in t: Int) -> [UInt16] {
        var m = rest[Int(d)]
        m[columns.firstIndex(of: column(of: t))!] = 1 << UInt16(line(of: t))
        return m
    }

    /// Le miroir d'une cible t de la bande, et la case suivie du même bloc que lui (compagne ou autre cible).
    /// Le chiffre de t est juste dans la base. Dans le bloc sans t ni base, il n'est ni sur L, ni sur la ligne de t, ni dans
    /// la case suivie de la troisième ligne : une compagne ne l'a pas, et l'autre cible a l'autre chiffre. Restent deux cases.
    func mirror(_ t: Int) -> (cells: [Int], followed: Int)? {
        guard inBand(t) else { return nil }
        let k = columns.first { $0 / 3 != column(of: base[0]) / 3 && $0 / 3 != column(of: t) / 3 }!
        let l = (0..<3).map { line / 3 * 3 + $0 }.first { $0 != line && $0 != self.line(of: t) }!
        return ((0..<3).map { at(l, k / 3 * 3 + $0) }.filter { $0 != at(l, k) }, at(l, k))
    }

    /// La disposition m de d peut-elle coexister avec d dans la case x ?
    func allows(_ x: Int, _ m: [UInt16]) -> Bool {
        let l = line(of: x), k = column(of: x)
        var m = m
        if let j = columns.firstIndex(of: k) {
            // x est alors LA place de d dans cette colonne.
            guard m[j] & 1 << UInt16(l) != 0 else { return false }
            m[j] = 1 << UInt16(l)
        } else {
            // x ferme sa ligne partout, et son bloc, qui ne touche que la colonne suivie du même groupe de trois.
            for j in 0..<3 {
                m[j] &= ~(1 << UInt16(l))
                if columns[j] / 3 == k / 3 { m[j] &= ~(7 << UInt16(l / 3 * 3)) }
            }
        }
        return Self.complete(m)
    }
}

/// Ce qui reste possible dans les cibles et la base, une fois tous les cas essayés.
struct ExocetReading {
    let form: ExocetForm
    let parts: [Exocet]
    let targets: [Int]
    var inTarget: [UInt16]
    let base: [Int]
    var inBase: [UInt16]
    /// Chiffres certainement justes dans une base.
    var sure: UInt16

    var mask: UInt16 { parts.reduce(0) { $0 | $1.mask } }
}

extension CoachBoard {
    /// Le premier Exocet utile, dans l'ordre : diagonale, cibles alignées, une cible, Senior, double.
    func exocets(_ only: Tactic?) -> CoachStep? {
        for t in only.map({ [$0] }) ?? [.exocet, .alignedExocet, .singleTargetExocet, .seniorExocet, .doubleExocet] {
            let forms: [ExocetForm] = switch t {
            case .exocet: [.diagonal]
            case .alignedExocet: [.aligned, .stacked]
            case .singleTargetExocet: [.single]
            case .seniorExocet: [.senior]
            case .doubleExocet: [.double]
            default: []
            }
            for r in exocetReadings(forms) {
                let hits = exocetHits(r)
                if !hits.isEmpty { return exocetStep(t, r, hits) }
            }
        }
        return nil
    }

    /// Tous les Exocets de ces formes, utiles ou non, dans un ordre fixe.
    func exocetReadings(_ forms: [ExocetForm]) -> [ExocetReading] {
        let double = forms.contains(.double)
        var out: [ExocetReading] = []
        for turned in [false, true] {
            for band in 0..<3 {
                let all = exocetsInBand(turned, band, double ? [.diagonal, .aligned, .stacked] : forms)
                if double { out += doubles(all) } else { out += all.compactMap(reading) }
            }
        }
        return out
    }

    // MARK: - Recherche

    private func exocetsInBand(_ turned: Bool, _ band: Int, _ forms: [ExocetForm]) -> [Exocet] {
        func at(_ l: Int, _ k: Int) -> Int { turned ? k * 9 + l : l * 9 + k }
        // Par chiffre et colonne : lignes où il est posé ou candidat.
        var spots = [[UInt16]](repeating: [UInt16](repeating: 0, count: 9), count: 10)
        for l in 0..<9 { for k in 0..<9 {
            let c = at(l, k)
            for d in Sudoku.digits(values[c] != 0 ? Sudoku.bit(values[c]) : cand[c]) { spots[Int(d)][k] |= 1 << UInt16(l) }
        } }
        let outside = UInt16(0b1_1111_1111) & ~(7 << UInt16(band * 3))
        var out: [Exocet] = []
        for line in band * 3..<band * 3 + 3 { for stack in 0..<3 { for skip in 0..<3 {
            let base = (0..<3).filter { $0 != skip }.map { at(line, stack * 3 + $0) }
            guard base.allSatisfy({ values[$0] == 0 }) else { continue }
            let mask = union(base)
            guard (3...4).contains(mask.nonzeroBitCount) else { continue }
            let digits = Sudoku.digits(mask)
            let far = (0..<3).filter { $0 != stack }
            for i in 0..<9 {
                let columns = [stack * 3 + skip, far[0] * 3 + i / 3, far[1] * 3 + i % 3]
                let around = (band * 3..<band * 3 + 3).filter { $0 != line }.flatMap { l in columns[1...].map { at(l, $0) } }
                let near = around.filter { mask & (values[$0] != 0 ? Sudoku.bit(values[$0]) : cand[$0]) != 0 }
                guard near.count <= 2, near.allSatisfy({ values[$0] == 0 }) else { continue }
                var rest = [[UInt16]](repeating: [0, 0, 0], count: 10)
                for d in digits { rest[Int(d)] = columns.map { spots[Int(d)][$0] & outside } }
                let free = digits.filter { Exocet.complete(rest[Int($0)]) }
                func add(_ form: ExocetForm, _ targets: [Int], _ rest: [[UInt16]], wild: UInt8? = nil) {
                    guard forms.contains(form) else { return }
                    out.append(Exocet(turned: turned, line: line, columns: columns, base: base, mask: mask, targets: targets,
                                      mates: around.filter { !near.contains($0) }.sorted(), form: form, wild: wild, rest: rest))
                }
                if near.count == 2 {
                    guard free.isEmpty else { continue }
                    let (a, b) = (near[0], near[1])
                    let sameLine = turned ? a % 9 == b % 9 : a / 9 == b / 9
                    add(sameLine ? .aligned : Sudoku.box(a) == Sudoku.box(b) ? .stacked : .diagonal, near, rest)
                    continue
                }
                if near.count == 1, free.count == 1 { add(.single, near, rest, wild: free[0]) }
                // Senior : les cibles qui manquent sont dans S. Avec un seul chiffre libre, l'Exocet à une cible dit déjà tout.
                guard forms.contains(.senior), free.count >= 2 else { continue }
                let must = free.reduce(UInt16(0)) { $0 | Sudoku.bit($1) }
                let inner = columns.flatMap { k in (0..<9).filter { $0 / 3 != band }.map { at($0, k) } }.sorted()
                    .filter { values[$0] == 0 && cand[$0] & mask != 0 }
                for extra in combinations(inner, 2 - near.count) where union(extra) & must == must {
                    var left = rest
                    for c in extra {
                        let l = turned ? c % 9 : c / 9, j = columns.firstIndex(of: turned ? c / 9 : c % 9)!
                        for d in digits { left[Int(d)][j] &= ~(1 << UInt16(l)) }
                    }
                    guard digits.allSatisfy({ !Exocet.complete(left[Int($0)]) }) else { continue }
                    add(.senior, near + extra, left)
                }
            }
        } } }
        return out
    }

    // MARK: - Les cas possibles

    /// d peut-il être le chiffre de la cible t ? Il lui faut une disposition complète, et une place dans le miroir.
    private func crosses(_ e: Exocet, _ d: UInt8, _ t: Int) -> Bool { cand[t] & Sudoku.bit(d) != 0 && Exocet.complete(e.pattern(d, in: t)) }

    private func mirrored(_ e: Exocet, _ d: UInt8, _ t: Int) -> Bool {
        guard let m = e.mirror(t) else { return true }
        return m.cells.contains { values[$0] == d || cand[$0] & Sudoku.bit(d) != 0 }
    }

    private struct Case { let targets: [UInt8]; let base: [UInt8]; var digits: UInt16 { base.reduce(0) { $0 | Sudoku.bit($1) } } }

    /// Tous les cas : un chiffre par cible, les deux chiffres dans la base, dans un sens ou dans l'autre.
    private func cases(_ e: Exocet) -> [Case] {
        let digits = Sudoku.digits(e.mask)
        let fits = e.targets.map { t in digits.filter { $0 != e.wild && crosses(e, $0, t) && mirrored(e, $0, t) } }
        var out: [Case] = []
        for p in fits[0] {
            for q in e.wild.map({ [$0] }) ?? fits[1] where p != q {
                for (x, y) in [(p, q), (q, p)] where cand[e.base[0]] & Sudoku.bit(x) != 0 && cand[e.base[1]] & Sudoku.bit(y) != 0 {
                    out.append(Case(targets: e.wild == nil ? [p, q] : [p], base: [x, y]))
                }
            }
        }
        return out
    }

    private func reading(_ e: Exocet) -> ExocetReading? {
        let all = cases(e)
        guard !all.isEmpty else { return nil }
        var r = ExocetReading(form: e.form, parts: [e], targets: e.targets, inTarget: e.targets.map { _ in 0 }, base: e.base, inBase: [0, 0], sure: e.mask)
        for c in all {
            for (i, d) in c.targets.enumerated() { r.inTarget[i] |= Sudoku.bit(d) }
            for (i, d) in c.base.enumerated() { r.inBase[i] |= Sudoku.bit(d) }
            r.sure &= c.digits
        }
        return r
    }

    private func doubles(_ all: [Exocet]) -> [ExocetReading] {
        var out: [ExocetReading] = []
        for (i, a) in all.enumerated() { for b in all[(i + 1)...] {
            guard a.line != b.line, Sudoku.box(a.base[0]) != Sudoku.box(b.base[0]), a.columnUnits == b.columnUnits,
                  (a.mask | b.mask).nonzeroBitCount == 4, !a.targets.contains(where: b.targets.contains),
                  a.targets.allSatisfy({ t in b.base.allSatisfy { Sudoku.sees(t, $0) } }) else { continue }
            var r = ExocetReading(form: .double, parts: [a, b], targets: a.targets + b.targets, inTarget: [0, 0, 0, 0],
                                  base: a.base + b.base, inBase: [0, 0, 0, 0], sure: a.mask | b.mask)
            var any = false
            let second = cases(b)
            for x in cases(a) { for y in second where x.digits & y.digits == 0 {
                any = true
                for (i, d) in (x.targets + y.targets).enumerated() { r.inTarget[i] |= Sudoku.bit(d) }
                for (i, d) in (x.base + y.base).enumerated() { r.inBase[i] |= Sudoku.bit(d) }
            } }
            guard any else { continue }
            // Un double qui ne dit rien de plus que ses deux moitiés n'en est pas un pour le joueur.
            let alone = Set([a, b].compactMap(reading).flatMap(exocetHits).flatMap(\.refs))
            if exocetHits(r).contains(where: { $0.refs.contains { !alone.contains($0) } }) { out.append(r) }
        } }
        return out
    }

    // MARK: - Retraits

    /// Les retraits d'un Exocet, règle par règle. Un candidat n'est compté qu'une fois, pour la première règle qui l'exclut.
    func exocetHits(_ r: ExocetReading) -> [ExocetHit] {
        var hits: [ExocetHit] = [], taken = Set<CandidateRef>()
        func hit(_ rule: ExocetRule, _ refs: [CandidateRef], _ lines: [Say], _ paint: Paint) {
            let new = refs.filter { taken.insert($0).inserted }
            guard !new.isEmpty else { return }
            var paint = paint
            paint.on.removeAll(where: new.contains)
            paint.off.removeAll(where: new.contains)
            paint.excluded = new
            hits.append(ExocetHit(rule: rule, refs: new, lines: lines, paint: paint))
        }
        let first = r.parts[0]
        let inside = Paint(units: first.columnUnits, cells: r.base, otherCells: r.targets, on: zip(r.base, r.inBase).flatMap { refs([$0], mask: $1) },
                           off: zip(r.targets, r.inTarget).flatMap { refs([$0], mask: $1) })
        var i = 0
        for e in r.parts { for t in e.targets {
            let allowed = r.inTarget[i]
            i += 1
            // Une cible prend un chiffre juste de sa base, donc de D.
            hit(.targetOutsider, refs([t], mask: ~e.mask), [], inside)
            // Une cible, chiffre libre w : la cible prend l'autre chiffre de la base.
            if let w = e.wild { hit(.targetWild, refs([t], mask: Sudoku.bit(w)), [], inside) }
            for d in Sudoku.digits(cand[t] & e.mask & ~allowed) {
                if !crosses(e, d, t) {
                    // Lemme 1 : d en t demande encore une place dans chacune des deux autres colonnes, hors de l'autre cible.
                    let rest = first.columns.flatMap { k in (0..<9).map { first.at($0, k) } }.sorted().filter { !first.inBand($0) && !e.targets.contains($0) }
                    hit(.targetCrossing, refs([t], mask: Sudoku.bit(d)),
                        [Say("Si %2$@ prenait le %1$@, ce chiffre n'aurait plus assez de places hors de ces blocs pour les deux autres zones : %2$@ perd donc le %1$@.", .digit(d), .cell(t))],
                        Paint(units: first.columnUnits, cells: [t], on: refs(rest, mask: Sudoku.bit(d))))
                } else if let m = e.mirror(t), !mirrored(e, d, t) {
                    hit(.targetMirror, refs([t], mask: Sudoku.bit(d)),
                        mirrorLines(e, t, m) + [Say("Le miroir ne peut pas avoir le %1$@ : %2$@ le perd donc aussi.", .digit(d), .cell(t))],
                        Paint(units: [18 + Sudoku.box(m.followed)], cells: [t], otherCells: m.cells + [m.followed]))
                } else {
                    // Aucun des cas essayés n'a d en t.
                    hit(.targetPairing, refs([t], mask: Sudoku.bit(d)), [pairingLine(r, d, t)], inside)
                }
            }
        } }
        // Base : elle contient les chiffres des cibles (et w). Ce qu'aucun cas n'y met est faux.
        for (n, e) in r.parts.enumerated() {
            let left = r.inBase[2 * n] | r.inBase[2 * n + 1]
            let gone = union(e.base) & ~left
            if gone != 0 {
                hit(.baseGone, refs(e.base, mask: gone), [
                    r.form == .double ? Say("Aucune répartition possible ne met ces chiffres dans la base %1$@ : %2$@.", .cells(e.base), .digits(Sudoku.digits(gone)))
                    : e.wild != nil ? Say("La base prend le %1$@ et le chiffre de la cible. Un chiffre qui ne peut plus aller dans la cible n'est donc pas dans la base : %2$@.", .digit(e.wild!), .digits(Sudoku.digits(gone)))
                    : Say("Les deux bons chiffres de la base sont dans les cibles. Un chiffre qui n'a plus de cible possible n'est donc pas dans la base : %1$@.", .digits(Sudoku.digits(gone)))], inside)
            }
            for (c, ok) in zip(e.base, r.inBase[(2 * n)...]) {
                for d in Sudoku.digits(cand[c] & left & ~ok) { hit(.basePairing, refs([c], mask: Sudoku.bit(d)), [pairingLine(r, d, c)], inside) }
            }
        }
        // Miroirs. Le chiffre de la cible, un de `allowed`, est dans une des deux cases du miroir.
        i = 0
        for e in r.parts { for t in e.targets {
            let allowed = r.inTarget[i]
            i += 1
            guard let m = e.mirror(t) else { continue }
            let can = m.cells.filter { (values[$0] != 0 ? Sudoku.bit(values[$0]) : cand[$0]) & allowed != 0 }
            let paint = Paint(units: [18 + Sudoku.box(m.followed)], cells: [t], otherCells: m.cells + [m.followed], on: refs([t], mask: allowed), off: refs(m.cells, mask: allowed))
            if can.count == 1, values[can[0]] == 0 {
                // Une seule des deux peut l'avoir : elle l'a, et n'a donc que les candidats de la cible.
                let other = m.cells.first { $0 != can[0] }!
                hit(.mirrorTwin, refs(can, mask: ~allowed), mirrorLines(e, t, m)
                    + [Say("%1$@ ne peut avoir aucun des chiffres possibles de %2$@. C'est donc %3$@ qui prend le même chiffre que %2$@ : elle ne garde que %4$@.", .cell(other), .cell(t), .cell(can[0]), .digits(Sudoku.digits(allowed)))], paint)
            } else if can.count == 2, m.cells.allSatisfy({ values[$0] == 0 }) {
                // z, hors de `allowed`, n'a que ces deux cases dans une zone : l'une a z, l'autre a le chiffre de la cible.
                for z in Sudoku.digits(union(m.cells) & ~allowed) {
                    guard let u = CellSet(m.cells).commonUnits.first(where: { let s = inUnit($0, z); return !s.isEmpty && s.isSubset(of: CellSet(m.cells)) }) else { continue }
                    hit(.mirrorLocked, refs(m.cells, mask: ~(allowed | Sudoku.bit(z))), mirrorLines(e, t, m)
                        + [Say("Dans %1$@, le %2$@ n'a de place que dans ce miroir. Une des deux cases a donc le %2$@, l'autre a le chiffre de %3$@ : tout autre candidat y est impossible.", .unit(u), .digit(z), .cell(t))], paint)
                    break
                }
            }
        } }
        // Hors du motif, seulement pour un chiffre certainement juste dans une base.
        var far: [(digit: UInt8, homes: [Int], goals: [Int], byBase: CellSet, byTargets: CellSet, byLines: CellSet)] = []
        for d in Sudoku.digits(r.sure) {
            let bit = Sudoku.bit(d)
            let homes = zip(r.base, r.inBase).filter { $1 & bit != 0 }.map(\.0)
            let goals = zip(r.targets, r.inTarget).filter { $1 & bit != 0 }.map(\.0)
            let others = places[Int(d)] - CellSet(r.base + r.targets)
            // d est dans une des cases `homes` : une case qui les voit toutes ne l'a pas.
            let a = others & CellSet(homes).seenByAll
            // d est dans une des cases `goals` : de même. Le chiffre libre w, lui, n'a pas de cible.
            let b = goals.isEmpty ? CellSet() : others & CellSet(goals).seenByAll - a
            // Lemme 1 : d suit une des dispositions `ways`. Une case qui n'en laisse aucune ne l'a pas.
            var ways: [(Exocet, [UInt16])] = first.wild == d ? [(first, first.rest[Int(d)])] : []
            var k = 0
            for e in r.parts { for t in e.targets { if r.inTarget[k] & bit != 0 { ways.append((e, e.pattern(d, in: t))) }; k += 1 } }
            let c = CellSet((others - a - b).cells.filter { x in !ways.contains { $0.0.allows(x, $0.1) } })
            far.append((d, homes, goals, a, b, c))
        }
        /// Ce qu'une règle plus haut n'a pas déjà retiré : une phrase ne cite que ce que son temps montre.
        func fresh(_ cells: CellSet, _ d: UInt8) -> [Int] { cells.cells.filter { !taken.contains(CandidateRef(cell: $0, digit: d)) } }
        /// Les places de d dans les trois zones, sans celles qu'on retire ni les cases de la bande qui ne sont pas ses cibles.
        func zonePlaces(_ d: UInt8, _ goals: [Int], _ lost: CellSet) -> [CandidateRef] {
            refs((places[Int(d)] & first.columnUnits.reduce(CellSet()) { $0 | CellSet.units[$1] } - lost).cells.filter { !first.inBand($0) || goals.contains($0) }, mask: Sudoku.bit(d))
        }
        if r.form == .double {
            // Même raison pour les quatre chiffres : un seul temps par règle.
            func each(_ rule: ExocetRule, _ line: Say, _ set: (Int) -> CellSet, _ paint: Paint) {
                let lost = far.indices.map { (digit: far[$0].digit, cells: fresh(set($0), far[$0].digit)) }.filter { !$0.cells.isEmpty }
                hit(rule, lost.flatMap { refs($0.cells, mask: Sudoku.bit($0.digit)) },
                    [line] + lost.map { Say("Pour le %1$@ : %2$@.", .digit($0.digit), .cells($0.cells)) }, paint)
            }
            each(.outsideBase, Say("Chacun des quatre chiffres est dans l'une des deux bases. Une case qui voit toutes les cases de base où un chiffre reste possible ne peut donc pas l'avoir."),
                 { far[$0].byBase }, Paint(cells: r.base, on: far.flatMap { refs($0.homes, mask: Sudoku.bit($0.digit)) }))
            each(.outsideTargets, Say("Chacun est aussi dans l'une des quatre cibles. Une case qui voit toutes les cibles où un chiffre reste possible ne peut pas l'avoir."),
                 { far[$0].byTargets }, Paint(cells: r.targets, on: far.flatMap { refs($0.goals, mask: Sudoku.bit($0.digit)) }))
            each(.outsideLines, Say("Enfin, chacun va une fois dans chacune des trois zones : une fois dans une cible, et deux fois ailleurs, hors des trois blocs. Une case qui lui fermerait une de ces places ne peut pas l'avoir."),
                 { far[$0].byLines }, Paint(units: first.columnUnits, otherCells: r.targets, on: far.flatMap { zonePlaces($0.digit, $0.goals, $0.byLines) }))
            return hits
        }
        for x in far {
            let d = Say.Arg.digit(x.digit), bit = Sudoku.bit(x.digit), isWild = first.wild == x.digit
            let known = isWild ? [] : [Say("Le %1$@ est dans tous les cas possibles : il est forcément dans la base.", d)]
            hit(.outsideBase, refs(x.byBase, x.digit), known + [x.homes.count == 1
                ? Say("Dans la base, le %1$@ ne peut aller qu'en %2$@ : les cases qui voient %2$@ le perdent.", d, .cell(x.homes[0]))
                : Say("Le %1$@ est dans l'une de ces cases : %2$@. Une case qui les voit toutes ne peut pas l'avoir.", d, .cells(x.homes))],
                Paint(cells: x.homes, on: refs(x.homes, mask: bit)))
            hit(.outsideTargets, refs(x.byTargets, x.digit), known + [x.goals.count == 1
                ? Say("La seule cible possible du %1$@ est %2$@ : il y va, et les cases qui voient %2$@ le perdent.", d, .cell(x.goals[0]))
                : Say("Le %1$@ est dans l'une de ces cibles : %2$@. Une case qui les voit toutes ne peut pas l'avoir.", d, .cells(x.goals))],
                Paint(cells: x.goals, on: refs(x.goals, mask: bit)))
            let lost = fresh(x.byLines, x.digit)
            guard !lost.isEmpty else { continue }
            hit(.outsideLines, refs(x.byLines, x.digit), known + [
                isWild ? Say("Le %1$@ va une fois dans chacune des trois zones, toujours hors des trois blocs.", d)
                    : first.targets.contains { !first.inBand($0) } ? Say("Le %1$@ va une fois dans chacune des trois zones : une fois dans une cible, et deux fois dans les autres cases hors des trois blocs.", d)
                    : Say("Le %1$@ va une fois dans chacune des trois zones : une fois dans une cible, et deux fois ailleurs, hors des trois blocs.", d),
                lost.count == 1
                    ? Say("Placé en %2$@, le %1$@ perdrait une de ces places : cette case ne peut pas l'avoir.", d, .cell(lost[0]))
                    : Say("Placé dans une de ces cases, le %1$@ perdrait une de ces places : %2$@. Elles ne peuvent pas l'avoir.", d, .cells(lost))],
                Paint(units: first.columnUnits, otherCells: x.goals, on: zonePlaces(x.digit, x.goals, x.byLines)))
        }
        return hits
    }

    private func pairingLine(_ r: ExocetReading, _ d: UInt8, _ c: Int) -> Say {
        switch r.form {
        case .double: Say("Les deux bases se partagent les quatre chiffres. Aucune répartition possible ne met le %1$@ en %2$@.", .digit(d), .cell(c))
        case .single: Say("Une case de la base prend le %1$@, l'autre prend le chiffre de la cible. Aucun cas possible ne met le %2$@ en %3$@.", .digit(r.parts[0].wild!), .digit(d), .cell(c))
        default: Say("Les deux cibles ont des chiffres différents, et la base doit pouvoir prendre les deux. Aucun couple possible ne met le %1$@ en %2$@.", .digit(d), .cell(c))
        }
    }

    private func mirrorLines(_ e: Exocet, _ t: Int, _ m: (cells: [Int], followed: Int)) -> [Say] {
        let box = Say.Arg.unit(18 + Sudoku.box(m.followed))
        return [e.targets.contains(m.followed)
            ? Say("Le chiffre de %1$@ doit aussi aller dans %2$@. La base et %1$@ lui ferment deux rangées de ce bloc, et %3$@ prend l'autre chiffre. Il ne lui reste que ces deux cases, le miroir de %1$@ : %4$@.", .cell(t), box, .cell(m.followed), .cells(m.cells))
            : Say("Le chiffre de %1$@ doit aussi aller dans %2$@. La base et %1$@ lui ferment deux rangées de ce bloc, et %3$@ ne peut pas l'avoir. Il ne lui reste que ces deux cases, le miroir de %1$@ : %4$@.", .cell(t), box, .cell(m.followed), .cells(m.cells))]
    }

    // MARK: - Explication

    /// Deux zones au plus qui contiennent toutes les places de d hors des cibles (Kőnig : elles existent quand la
    /// disposition complète n'existe pas). Lignes d'abord, puis mélange, puis colonnes suivies.
    private func cover(_ e: Exocet, _ d: UInt8) -> [Int] {
        let m = e.rest[Int(d)]
        let lines = (0..<9).filter { l in m.contains { $0 & 1 << UInt16(l) != 0 } }
        if lines.count <= 2 { return lines.map(e.lineUnit) }
        for j in 0..<3 {
            let left = (0..<3).filter { $0 != j }.reduce(UInt16(0)) { $0 | m[$1] }
            if left.nonzeroBitCount <= 1 { return (left == 0 ? [] : [e.lineUnit(left.trailingZeroBitCount)]) + [e.columnUnit(e.columns[j])] }
        }
        return (0..<3).filter { m[$0] != 0 }.map { e.columnUnit(e.columns[$0]) }
    }

    private func exocetStep(_ tactic: Tactic, _ r: ExocetReading, _ hits: [ExocetHit]) -> CoachStep {
        let e = r.parts[0], digits = Sudoku.digits(r.mask), zones = e.columnUnits
        let all = Paint(units: zones, cells: r.base, otherCells: r.targets, on: refs(r.base, mask: r.mask), off: refs(r.targets, mask: r.mask))
        var beats: [Beat] = []

        // 1. La base, puis les trois zones.
        beats.append(Beat(.look, r.form == .double
            ? Say("D'abord deux bases, chacune de deux cases alignées d'un bloc : %1$@, puis %2$@. Ces quatre cases n'ont que quatre candidats en tout : %3$@.", .cells(e.base), .cells(r.parts[1].base), .digits(digits))
            : Say("D'abord la base, deux cases alignées d'un bloc : %1$@. Elles n'ont que ces candidats : %2$@. Deux d'entre eux sont les bons.", .cells(e.base), .digits(digits)),
            paint: Paint(cells: r.base, on: refs(r.base, mask: r.mask))))
        beats.append(Beat(.look, Say("Suis maintenant trois zones : %1$@. Elles traversent chacune un de ces trois blocs alignés : %2$@.", .units(zones), .units(e.boxes)),
                          paint: Paint(units: zones, cells: r.base)))

        // 2. Les cibles et les compagnes.
        let mates = r.parts.flatMap(\.mates).uniqued().sorted()
        var look: [Say] = []
        switch r.form {
        case .double:
            let f = r.parts[1]
            look = [Say("Chaque base a deux cibles, les seules cases de ces zones qui restent à ses chiffres dans les trois blocs. Celles de %1$@ : %2$@. Celles de %3$@ : %4$@.", .cells(e.base), .cells(e.targets), .cells(f.base), .cells(f.targets)),
                    Say("Les compagnes des premières cibles, %1$@, n'ont aucun chiffre de la première base. Celles des secondes, %2$@, n'ont aucun chiffre de la seconde.", .cells(e.mates), .cells(f.mates))]
        case .single:
            look = [Say("Il n'y a qu'une cible : %1$@. Dans les deux blocs voisins, c'est la seule case de ces zones qui peut avoir un chiffre de la base, hors de la rangée de la base.", .cell(e.targets[0])),
                    Say("Les autres, les compagnes, n'en ont aucun : %1$@.", .cells(mates))]
        case .senior:
            look = [e.inBand(e.targets[0])
                        ? Say("Puis deux cibles. La première est dans un bloc voisin : %1$@. La seconde est plus loin, hors des trois blocs : %2$@.", .cell(e.targets[0]), .cell(e.targets[1]))
                        : Say("Puis deux cibles, hors des trois blocs : %1$@ et %2$@.", .cell(e.targets[0]), .cell(e.targets[1])),
                    Say("Dans les deux blocs voisins, les autres cases de ces zones, hors de la rangée de la base, sont les compagnes. Elles n'ont aucun chiffre de la base : %1$@.", .cells(mates))]
        case .stacked:
            look = [Say("Puis les cibles, deux cases d'un même bloc voisin, toutes deux dans %3$@ : %1$@ et %2$@.", .cell(e.targets[0]), .cell(e.targets[1]), .unit(e.columnUnit(e.column(of: e.targets[0])))),
                    Say("Dans l'autre bloc voisin, les cases qui leur font face, les compagnes, n'ont aucun chiffre de la base : %1$@.", .cells(mates))]
        case .diagonal:
            look = [Say("Puis les cibles, une dans chacun des deux blocs voisins : %1$@ et %2$@. À côté de chaque cible, une case ne doit avoir aucun chiffre de la base, sa compagne : %3$@.", .cell(e.targets[0]), .cell(e.targets[1]), .cells(mates))]
        case .aligned:
            look = [Say("Puis les cibles, une dans chacun des deux blocs voisins, toutes deux dans %3$@ : %1$@ et %2$@.", .cell(e.targets[0]), .cell(e.targets[1]), .unit(e.lineUnit(e.line(of: e.targets[0])))),
                    Say("À côté de chaque cible, une case ne doit avoir aucun chiffre de la base, sa compagne : %1$@.", .cells(mates))]
        }
        beats.append(Beat(role: .look, lines: look, paint: Paint(units: zones, cells: r.targets, otherCells: mates, on: refs(r.base, mask: r.mask), off: refs(r.targets, mask: r.mask))))

        // 3. Le compte hors des trois blocs.
        var covers: [Int] = []
        let apart = r.targets.filter { !e.inBand($0) }
        var count = [apart.isEmpty ? Say("Regarde enfin le reste de ces trois zones, hors des trois blocs.")
                                   : Say("Regarde enfin le reste de ces trois zones, hors des trois blocs et sans compter %1$@.", .cells(apart))]
        for d in digits {
            // Dans un double, le chiffre peut manquer à la première base : `rest` n'est rempli que pour ses propres chiffres.
            let owner = r.parts.first { $0.mask & Sudoku.bit(d) != 0 }!
            if e.wild == d { count.append(Say("Seul le %1$@ peut y aller trois fois.", .digit(d))); continue }
            let two = cover(owner, d)
            covers += two.filter { !zones.contains($0) && !covers.contains($0) }
            count.append(two.isEmpty ? Say("Le %1$@ n'y a aucune place.", .digit(d))
                : two.count == 1 ? Say("Le %1$@ n'y a de place que dans %2$@ : il y va une fois au plus.", .digit(d), .unit(two[0]))
                : Say("Le %1$@ n'y a de place que dans %2$@ et %3$@ : il y va deux fois au plus.", .digit(d), .unit(two[0]), .unit(two[1])))
        }
        let far = CellSet(e.columns.flatMap { k in (0..<9).map { e.at($0, k) } }.filter { !e.inBand($0) && !apart.contains($0) }) & empty
        beats.append(Beat(role: .look, lines: count, paint: Paint(units: zones, otherCells: r.targets, on: refs(far.cells, mask: r.mask), otherUnits: covers)))

        // 4. Pourquoi les cibles prennent les chiffres de la base.
        var why = [Say("Un bon chiffre de la base va une fois dans chacune des trois zones. Dans les trois blocs, il n'y a de place que dans une cible : ailleurs, la base l'exclut ou la compagne ne l'a pas.")]
        if let w = e.wild {
            why += [Say("Ailleurs, un chiffre autre que le %1$@ ne va que deux fois au plus : s'il est bon, il lui faut la cible. Or la cible n'a qu'un chiffre, et la base en a deux.", .digit(w)),
                    Say("Le second bon chiffre est donc forcément le %1$@. L'autre est dans la cible %2$@, qui ne garde que des chiffres de la base, sans le %1$@.", .digit(w), .cell(e.targets[0]))]
        } else {
            why.append(Say("Ailleurs, il ne va que deux fois au plus. Il occupe donc au moins une cible."))
            why.append(r.form == .double
                ? Say("Chaque base a deux bons chiffres et deux cibles : ses cibles les prennent, un chacune. Tout autre candidat y est impossible.")
                : Say("Les deux bons chiffres de la base occupent chacun au moins une cible, et il y a deux cibles : une chacun. Tout autre candidat y est impossible."))
        }
        beats.append(Beat(role: .why, lines: Array(why.prefix(2)), paint: all))
        // Ce que ce seul raisonnement exclut : les règles sans phrase propre.
        var direct = Paint(cells: r.base, otherCells: r.targets, on: refs(r.base, mask: r.mask), off: refs(r.targets, mask: r.mask))
        direct.excluded = hits.filter(\.lines.isEmpty).flatMap(\.refs)
        direct.off.removeAll(where: direct.excluded.contains)
        beats.append(Beat(role: .why, lines: Array(why.dropFirst(2)), paint: direct))
        if r.form == .double {
            beats.append(Beat(role: .why, lines: [
                Say("Les cibles %1$@ voient les deux cases de l'autre base, %2$@. Celle-ci ne peut donc pas avoir les mêmes chiffres.", .cells(e.targets), .cells(r.parts[1].base)),
                Say("Les deux bases se partagent ainsi les quatre chiffres : chacun est juste une fois dans une base, et une fois dans une cible.")
            ], paint: Paint(cells: e.targets, otherCells: r.parts[1].base, on: refs(e.targets, mask: r.mask), off: refs(r.parts[1].base, mask: r.mask))))
        }

        // 5. Un temps par règle. Une phrase déjà dite n'est pas répétée.
        var said = Set<Say>()
        for h in hits {
            let lines = h.lines.filter { said.insert($0).inserted }
            if !lines.isEmpty { beats.append(Beat(role: .why, lines: lines, paint: h.paint)) }
        }
        return CoachStep(tactic, eliminations: hits.flatMap(\.refs), beats: beats, overview: all)
    }
}

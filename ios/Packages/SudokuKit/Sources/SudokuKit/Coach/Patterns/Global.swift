/// Lot Global : analyse des tresses, égalité d'ensembles (anneau de Phistomefel), exclusion alignée par trois.
/// Aucune ne suppose que la grille n'a qu'une solution.
extension CoachBoard {

    // MARK: - Tresses

    /// Une bande : trois rangées voisines (lignes, ou colonnes si `turned`) et leurs trois blocs, tous numérotés 0, 1, 2.
    ///
    /// PARCOURS. Un chiffre va une fois dans chaque bloc et une fois sur chaque rangée : d'un bloc au suivant il change de rangée, et il les
    /// prend toutes les trois. Il « avance » (r, r + 1, r + 2, en revenant à la première après la dernière) ou il « recule »
    /// (r, r − 1, r − 2). Parcours 0, 1, 2 : avancer depuis la rangée 0, 1, 2 du premier bloc. Parcours 3, 4, 5 : reculer depuis elle.
    ///
    /// THÉORÈME. Le nombre de chiffres qui avancent est le même pour les trois rangées de départ.
    /// Preuve. x(r) chiffres avancent depuis la rangée r du premier bloc, donc 3 − x(r) reculent. Dans le deuxième bloc, la rangée r
    /// reçoit ceux qui avancent depuis r − 1 et ceux qui reculent depuis r + 1 : x(r − 1) + 3 − x(r + 1) = 3, ses trois cases.
    /// Donc x(r − 1) = x(r + 1), pour chaque r modulo 3 : les trois sont égaux. ∎
    /// Avec n pour ce nombre (0 à 3), chaque parcours qui avance prend n chiffres, et chaque parcours qui recule 3 − n.
    ///
    /// CE QU'ON EN TIRE. Pour chacun des quatre n, il faut répartir les neuf chiffres entre les six parcours sans dépasser ces nombres.
    /// Le total des places vaut 9. D'après le théorème de Hall, c'est possible si et seulement si aucun groupe de parcours n'a plus de
    /// chiffres obligés d'y aller que de places. Une place qui rend les quatre n impossibles est fausse. La recherche essaie les 63
    /// groupes de parcours : elle est complète pour ce que disent les rangées et les blocs d'UNE bande.
    /// Ce qu'elle ne voit pas : la case précise où va un chiffre, et les autres bandes.
    /// Source : http://sudopedia.enjoysudoku.com/Braid_Analysis.html
    struct Chute {
        let turned: Bool
        let band: Int
        /// La rangée r, comme numéro de zone.
        func line(_ r: Int) -> Int { (turned ? 9 : 0) + band * 3 + r }
        /// Les trois cases de la rangée r dans le bloc b.
        func cells(_ r: Int, _ b: Int) -> [Int] { (0..<3).map { k in turned ? (b * 3 + k) * 9 + band * 3 + r : (band * 3 + r) * 9 + b * 3 + k } }
        func box(_ b: Int) -> Int { 18 + (turned ? b * 3 + band : band * 3 + b) }
        /// La rangée où passe le parcours t dans le bloc b.
        static func row(_ t: Int, _ b: Int) -> Int { t < 3 ? (t + b) % 3 : (t - b) % 3 }
        /// Les deux parcours qui passent par la rangée r du bloc b, en masque.
        static func through(_ r: Int, _ b: Int) -> Int { 1 << ((r + 3 - b) % 3) | 1 << (3 + (r + b) % 3) }
        /// Places de ce groupe de parcours quand n chiffres avancent depuis chaque rangée.
        static func room(_ tracks: Int, _ n: Int) -> Int { (tracks & 7).nonzeroBitCount * n + (tracks >> 3).nonzeroBitCount * (3 - n) }
        static let all: [Chute] = [false, true].flatMap { t in (0..<3).map { Chute(turned: t, band: $0) } }
    }

    /// Pourquoi une répartition échoue. Trop de chiffres : ceux-ci n'ont que ces parcours, qui ont une place de moins. Ou l'inverse,
    /// trop de places (`isGap`) : ces parcours attendent `room` chiffres, et seuls ceux-ci peuvent les suivre.
    /// C'est le même fait, vu depuis les parcours ou depuis les autres : on garde la version qui cite le moins de chiffres.
    struct Crowd { let tracks: Int; let digits: [UInt8]; let isGap: Bool; let room: Int
        var cost: Int { isGap ? digits.count + 2 : digits.count }
    }

    /// Pour chaque chiffre, les parcours où il a encore une place dans chacun des trois blocs.
    func tracks(_ c: Chute) -> [Int] {
        (UInt8(1)...9).map { d in
            var out = 0
            for t in 0..<6 where (0..<3).allSatisfy({ b in c.cells(Chute.row(t, b), b).contains { values[$0] == d || places[Int(d)].contains($0) } }) { out |= 1 << t }
            return out
        }
    }

    /// La raison la plus courte de refuser ce nombre n, s'il y en a une.
    static func crowd(_ options: [Int], _ n: Int) -> Crowd? {
        var best: (tracks: Int, cost: Int, isGap: Bool)?
        for t in 1..<63 {
            let room = Chute.room(t, n), forced = options.reduce(0) { $1 & ~t == 0 ? $0 + 1 : $0 }
            guard forced > room else { continue }
            // Trouver un manque demande de vérifier que les autres chiffres n'y vont pas : deux de plus.
            let gap = 9 - forced + 2, cost = min(room + 1, gap)
            if cost < best?.cost ?? .max { best = (t, cost, gap < room + 1) }
        }
        guard let best else { return nil }
        // Les chiffres qui ont le moins de parcours d'abord : ce sont les plus faciles à vérifier.
        let sorted = options.indices.sorted { (options[$0].nonzeroBitCount, $0) < (options[$1].nonzeroBitCount, $1) }
        let forced = sorted.filter { options[$0] & ~best.tracks == 0 }.map { UInt8($0 + 1) }, room = Chute.room(best.tracks, n)
        return best.isGap ? Crowd(tracks: 63 & ~best.tracks, digits: sorted.filter { options[$0] & ~best.tracks != 0 }.map { UInt8($0 + 1) }.sorted(), isGap: true, room: 9 - room)
                          : Crowd(tracks: best.tracks, digits: forced.prefix(room + 1).sorted(), isGap: false, room: room)
    }

    func braidAnalysis() -> CoachStep? {
        var best: (cost: Int, chute: Chute, digit: UInt8, assumed: Int, cells: [Int], base: [Crowd?], then: [Crowd?])?
        for c in Chute.all {
            let options = tracks(c)
            guard !options.contains(0) else { continue }
            let base = (0...3).map { Self.crowd(options, $0) }
            for d in UInt8(1)...9 where options[Int(d) - 1].nonzeroBitCount > 1 {
                let mine = options[Int(d) - 1]
                var tried: [Int] = []
                for b in 0..<3 { for r in 0..<3 {
                    let a = Chute.through(r, b) & mine
                    // Aucun parcours : ce sont des candidats verrouillés, pas une tresse.
                    guard a != 0, a != mine, !tried.contains(a) else { continue }
                    tried.append(a)
                    var options = options
                    options[Int(d) - 1] = a
                    let then = (0...3).map { base[$0] == nil ? Self.crowd(options, $0) : nil }
                    guard (0...3).allSatisfy({ base[$0] != nil || then[$0] != nil }) else { continue }
                    let cost = (0...3).reduce(0) { $0 + (base[$1] ?? then[$1]!).cost }
                    guard cost < best?.cost ?? .max else { continue }
                    // Toutes les places de d qui n'ont que ces parcours-là.
                    var cells: [Int] = []
                    for b in 0..<3 { for r in 0..<3 where Chute.through(r, b) & mine != 0 && Chute.through(r, b) & mine & ~a == 0 { cells += c.cells(r, b).filter(places[Int(d)].contains) } }
                    guard !cells.isEmpty else { continue }
                    best = (cost, c, d, a, cells.sorted(), base, then)
                } }
            }
        }
        guard let best else { return nil }
        let c = best.chute, d = best.digit, all = tracks(c), out = best.cells.map { CandidateRef(cell: $0, digit: d) }
        func lines(_ m: Int) -> [Int] { (0..<3).filter { m & (1 << $0) != 0 }.map(c.line) }
        func way(_ t: Int) -> [Int] { (0..<3).flatMap { c.cells(Chute.row(t, $0), $0) } }

        // L'exemple du premier temps : les deux parcours qui partent de la première rangée.
        let start = c.cells(0, 0), forward = way(0), back = way(3).filter { !start.contains($0) }
        var beats = [
            Beat(.look, Say("Prends %1$@, puis %2$@ : ces trois rangées traversent les trois mêmes blocs.", .units((0..<3).map(c.line)), .units((0..<3).map(c.box))),
                 paint: Paint(units: (0..<3).map(c.line))),
            Beat(.look, Say("Un chiffre va une fois dans chaque bloc et une fois sur chaque rangée. Depuis %1$@, il a donc deux parcours. Soit il avance : %2$@, puis %3$@. Soit il recule (en bleu) : %3$@, puis %2$@.", .unit(c.line(0)), .unit(c.line(1)), .unit(c.line(2))),
                 paint: Paint(cells: forward, otherCells: back)),
            Beat(.look, Say("C'est pareil depuis les deux autres rangées ; après la dernière, on revient à la première. Dans ce premier bloc, compte les chiffres qui avancent depuis chaque rangée."),
                 paint: Paint(cells: (0..<3).flatMap { c.cells($0, 0) })),
            Beat(.why, Say("Regarde maintenant ces trois cases du bloc suivant : %1$@. Leurs chiffres avancent depuis %2$@, ou reculent (en bleu) depuis %3$@. Il en faut trois.", .cells(c.cells(1, 1)), .unit(c.line(0)), .unit(c.line(2))),
                 paint: Paint(cells: c.cells(1, 1) + c.cells(0, 0), otherCells: c.cells(2, 0))),
            Beat(.why, Say("S'il en avance 1 depuis %1$@, il en recule 2 depuis %2$@, dont le troisième chiffre avance. Les deux rangées font donc avancer autant de chiffres. Avec 0, 2 ou 3, et pour l'autre rangée, c'est pareil : un seul nombre pour les trois.", .unit(c.line(0)), .unit(c.line(2))),
                 paint: Paint(cells: c.cells(0, 0), otherCells: c.cells(2, 0))),
        ]
        func tell(_ n: Int, _ w: Crowd, assumed: Bool) -> Beat {
            // Les places de ces chiffres dans la bande ; celles du chiffre supposé, seulement dans les cases visées.
            var on: [CandidateRef] = [], cells: [Int] = []
            for e in w.digits {
                let may = assumed && e == d ? best.assumed : all[Int(e) - 1]
                for b in 0..<3 { for r in 0..<3 where Chute.through(r, b) & may != 0 { for x in c.cells(r, b) {
                    if values[x] == e { cells.append(x) } else if places[Int(e)].contains(x), !(assumed && e == d && !best.cells.contains(x)) { on.append(CandidateRef(cell: x, digit: e)) }
                } } }
            }
            let go = lines(w.tracks & 7), turn = lines(w.tracks >> 3)
            var paint = Paint(units: (go + turn).uniqued().sorted(), cells: (cells + on.map(\.cell)).uniqued().sorted(), on: on)
            // Un seul parcours à remplir : on montre ses neuf cases.
            if w.isGap, w.tracks.nonzeroBitCount == 1 { paint.otherCells = way(w.tracks.trailingZeroBitCount).filter { !paint.cells.contains($0) } }
            if n == 0, turn.isEmpty, !w.isGap { return Beat(.why, Say("Et si ce nombre était 0 ? Aucun chiffre n'avancerait. Or le %1$@ ne peut qu'avancer : impossible.", .digit(w.digits[0])), paint: paint) }
            if n == 3, go.isEmpty, !w.isGap { return Beat(.why, Say("Et si ce nombre était 3 ? Tous les chiffres avanceraient. Or le %1$@ ne peut que reculer : impossible.", .digit(w.digits[0])), paint: paint) }
            let count = Say.Arg.number(w.digits.count), room = Say.Arg.number(w.room)
            if w.isGap, w.digits.isEmpty {
                return Beat(.why, turn.isEmpty ? Say("Et si ce nombre était %1$@ ? Il faudrait en faire avancer %2$@ depuis %3$@. Or aucun chiffre ne le peut.", .number(n), room, .units(go))
                    : go.isEmpty ? Say("Et si ce nombre était %1$@ ? Il faudrait en faire reculer %2$@ depuis %3$@. Or aucun chiffre ne le peut.", .number(n), room, .units(turn))
                    : Say("Et si ce nombre était %1$@ ? Il faudrait %2$@ chiffres pour avancer depuis %3$@ ou reculer depuis %4$@. Or aucun chiffre ne le peut.", .number(n), room, .units(go), .units(turn)), paint: paint)
            }
            if w.isGap {
                return Beat(.why, turn.isEmpty ? Say("Et si ce nombre était %1$@ ? Il faudrait en faire avancer %2$@ depuis %3$@. Or, parmi les chiffres, seuls ceux-ci le peuvent encore : %4$@. Il en manque.", .number(n), room, .units(go), .digits(w.digits))
                    : go.isEmpty ? Say("Et si ce nombre était %1$@ ? Il faudrait en faire reculer %2$@ depuis %3$@. Or, parmi les chiffres, seuls ceux-ci le peuvent encore : %4$@. Il en manque.", .number(n), room, .units(turn), .digits(w.digits))
                    : Say("Et si ce nombre était %1$@ ? Il faudrait %2$@ chiffres pour avancer depuis %3$@ ou reculer depuis %4$@. Or, parmi les chiffres, seuls ceux-ci le peuvent encore : %5$@. Il en manque.", .number(n), room, .units(go), .units(turn), .digits(w.digits)), paint: paint)
            }
            return Beat(.why, turn.isEmpty ? Say("Et si ce nombre était %1$@ ? Il n'en avancerait que %5$@ depuis %2$@. Or ces chiffres n'ont pas d'autre parcours : %3$@. Cela en fait %4$@ : un de trop.", .number(n), .units(go), .digits(w.digits), count, room)
                : go.isEmpty ? Say("Et si ce nombre était %1$@ ? Il n'en reculerait que %5$@ depuis %2$@. Or ces chiffres n'ont pas d'autre parcours : %3$@. Cela en fait %4$@ : un de trop.", .number(n), .units(turn), .digits(w.digits), count, room)
                : Say("Et si ce nombre était %1$@ ? Pour avancer depuis %2$@ ou reculer depuis %3$@, il y aurait %6$@ places. Or ces chiffres n'ont pas d'autre parcours : %4$@. Cela en fait %5$@ : un de trop.", .number(n), .units(go), .units(turn), .digits(w.digits), count, room), paint: paint)
        }
        for n in 0...3 { if let w = best.base[n] { beats.append(tell(n, w, assumed: false)) } }
        let go = lines(best.assumed & 7), turn = lines(best.assumed >> 3), paint = Paint(units: (go + turn).uniqued().sorted(), cells: best.cells, on: out)
        beats.append(Beat(.why, turn.isEmpty ? Say("Suppose maintenant que le %1$@ soit ici : %2$@. Il avance alors forcément depuis %3$@.", .digit(d), .cells(best.cells), .units(go))
            : go.isEmpty ? Say("Suppose maintenant que le %1$@ soit ici : %2$@. Il recule alors forcément depuis %3$@.", .digit(d), .cells(best.cells), .units(turn))
            : go == turn ? Say("Suppose maintenant que le %1$@ soit ici : %2$@. Il avance ou recule alors depuis %3$@.", .digit(d), .cells(best.cells), .units(go))
            : Say("Suppose maintenant que le %1$@ soit ici : %2$@. Il avance alors depuis %3$@, ou recule depuis %4$@.", .digit(d), .cells(best.cells), .units(go), .units(turn)), paint: paint))
        for n in 0...3 { if let w = best.then[n] { beats.append(tell(n, w, assumed: true)) } }
        return CoachStep(.braidAnalysis, eliminations: out, beats: beats, overview: Paint(units: (0..<3).map(c.line), cells: best.cells),
                         conclusion: [Say("Aucun des quatre nombres ne convient : la supposition était fausse.")])
    }

    // MARK: - Égalité d'ensembles

    /// ÉGALITÉ D'ENSEMBLES. n zones d'un côté, n zones de l'autre. Chaque zone contient chaque chiffre une fois : en comptant une case autant
    /// de fois qu'elle est couverte, chaque côté contient n fois chaque chiffre. On efface ce qui est commun. Les cases qui restent d'un
    /// côté et celles qui restent de l'autre contiennent donc les mêmes chiffres, autant de fois chacun. ∎
    ///
    /// Une seule famille est cherchée : deux lignes de deux bandes, deux colonnes de deux bandes verticales, contre les quatre blocs où
    /// elles se croisent. Il y en a (3 × 9) × (3 × 9) = 729. L3, L7, C3, C7 donnent l'anneau de Phistomefel. Il reste toujours seize cases de
    /// chaque côté : quatre croisements (comptés deux fois, retirés une fois) et douze cases hors des blocs, contre quatre cases par bloc.
    ///
    /// Pour UN chiffre, l'égalité vaut dans chacun de ses gabarits : elle ne peut rien donner que `digitTemplates` ne donne déjà. C'est aussi
    /// le lemme des poissons (`Poissons.swift`), avec les lignes et colonnes au départ et les blocs à l'arrivée, ou l'inverse. Un retrait
    /// garde donc son nom de poisson : cette technique ne sort que si on la demande (fiche, exercices). Voir tools/coach/lots/Global.md.
    /// Source : http://forum.enjoysudoku.com/list-of-acronyms-t37137.html (nom et idée).
    struct Ring {
        let lines: [Int], columns: [Int], boxes: [Int]
        /// Cases des lignes et des colonnes, puis cases des blocs, une fois la partie commune effacée.
        let ring: CellSet, corners: CellSet
        /// L'anneau connu d'abord, puis ceux qui entourent le bloc central, puis les autres.
        let rank: Int

        /// Combien de fois chaque case est comptée, les zones de `plus` ajoutées et celles de `minus` retirées.
        static func balance(_ plus: [Int], _ minus: [Int]) -> [Int] {
            var w = [Int](repeating: 0, count: 81)
            for u in plus { for x in Sudoku.units[u] { w[x] += 1 } }
            for u in minus { for x in Sudoku.units[u] { w[x] -= 1 } }
            return w
        }

        static let all: [Ring] = {
            var out: [Ring] = []
            for r1 in 0..<6 { for r2 in (r1 / 3 * 3 + 3)..<9 { for c1 in 0..<6 { for c2 in (c1 / 3 * 3 + 3)..<9 {
                let boxes = [r1, r2].flatMap { r in [c1, c2].map { 18 + r / 3 * 3 + $0 / 3 } }
                let w = balance([r1, r2, 9 + c1, 9 + c2], boxes), known = [r1, r2, c1, c2] == [2, 6, 2, 6]
                let around = r1 < 3 && r2 > 5 && c1 < 3 && c2 > 5
                out.append(Ring(lines: [r1, r2], columns: [9 + c1, 9 + c2], boxes: boxes, ring: CellSet((0..<81).filter { w[$0] > 0 }),
                                corners: CellSet((0..<81).filter { w[$0] < 0 }), rank: known ? 0 : around ? 1 : 2))
            } } } }
            return out
        }()
    }

    /// Un chiffre dont le nombre est connu d'un côté : il y est posé k fois et n'y a plus d'autre place. L'autre côté en a k aussi.
    /// S'il les a déjà, ses autres places sont fausses.
    /// Démontré mais non codé : s'il lui en manque autant qu'il a de places, elles sont toutes vraies (sorti 2 fois en 780 essais).
    func setEquivalence() -> CoachStep? {
        let placed = (0...9).map { d in CellSet((0..<81).filter { d > 0 && Int(values[$0]) == d }) }
        var best: (cost: [Int], ring: Ring, digit: UInt8, fromRing: Bool, count: Int, targets: CellSet)?
        for r in Ring.all { for d in 1...9 where !places[d].isEmpty {
            for (side, other, fromRing) in [(r.ring, r.corners, true), (r.corners, r.ring, false)] {
                let left = places[d] & other
                guard (places[d] & side).isEmpty, !left.isEmpty else { continue }
                let k = (placed[d] & side).count
                guard (placed[d] & other).count == k else { continue }
                let cost = [r.rank, k, -left.count]
                if best == nil || cost.lexicographicallyPrecedes(best!.cost) { best = (cost, r, UInt8(d), fromRing, k, left) }
            }
        } }
        guard let best else { return nil }
        let r = best.ring, d = best.digit, plus = r.lines + r.columns
        func cells(_ p: [Int], _ m: [Int], _ keep: (Int) -> Bool) -> [Int] { let w = Ring.balance(p, m); return (0..<81).filter { keep(w[$0]) } }
        var beats: [Beat] = []
        // Une zone par temps : quatre qu'on ajoute, quatre qu'on retire.
        for i in 0..<4 {
            let now = Array(plus[...i]), twice = cells(now, []) { $0 > 1 }, paint = Paint(units: now, cells: cells(now, []) { $0 > 0 })
            beats.append(Beat(.look, i == 0 ? Say("On va compter des zones entières. Commence par %1$@ : chaque chiffre y est une fois.", .unit(plus[0]))
                : i == 1 ? Say("Ajoute %1$@. En tout, chaque chiffre est compté deux fois.", .unit(plus[1]))
                : i == 2 ? Say("Ajoute %1$@ : trois fois chaque chiffre. Les croisements sont dans deux zones, ils comptent double : %2$@.", .unit(plus[2]), .cells(twice))
                : Say("Ajoute %1$@ : quatre fois chaque chiffre. Les croisements qui comptent double sont maintenant : %2$@.", .unit(plus[3]), .cells(twice)), paint: paint))
        }
        for i in 0..<4 {
            let gone = Array(r.boxes[...i]), blue = cells(plus, gone) { $0 < 0 }, new = blue.filter(CellSet.units[r.boxes[i]].contains)
            let cross = (CellSet.units[r.boxes[i]] & r.ring).first
            let paint = Paint(cells: cells(plus, gone) { $0 > 0 }, otherCells: blue, otherUnits: [r.boxes[i]])
            if i == 0 {
                beats.append(Beat(.look, Say("Retire maintenant %1$@. Ses cases déjà comptées s'annulent, sauf %2$@, qui comptait double.", .unit(r.boxes[0]), .cell(cross)), paint: Paint(cells: paint.cells, otherUnits: [r.boxes[0]])))
                beats.append(Beat(.look, Say("Ses autres cases sont retirées sans avoir été comptées. Note-les en bleu : %1$@.", .cells(new)), paint: paint))
            } else {
                beats.append(Beat(.look, Say("Retire de même %1$@. Il reste %2$@, et ces cases passent en bleu : %3$@.", .unit(r.boxes[i]), .cell(cross), .cells(new)), paint: paint))
            }
        }
        let whole = Paint(cells: r.ring.cells, otherCells: r.corners.cells)
        beats.append(Beat(.why, Say("Quatre zones ajoutées, quatre zones retirées : le total est de zéro pour chaque chiffre. Les 16 cases qui restent et les 16 cases en bleu contiennent donc les mêmes chiffres, autant de fois chacun."), paint: whole))
        if r.rank == 0 { beats.append(Beat(.look, Say("C'est l'anneau de Phistomefel : le tour du bloc central d'un côté, les quatre coins de la grille de l'autre."), paint: whole)) }

        let side = best.fromRing ? r.ring : r.corners, other = best.fromRing ? r.corners : r.ring
        let here = (placed[Int(d)] & side).cells, there = (placed[Int(d)] & other).cells
        func groups(_ a: [Int], _ b: [Int]) -> Paint { best.fromRing ? Paint(cells: a, otherCells: b) : Paint(cells: b, otherCells: a) }
        if best.count == 0 {
            beats.append(Beat(.look, best.fromRing ? Say("Cherche le %1$@ dans les 16 premières cases : il n'y est pas posé, et il n'y est plus possible. Il y est donc zéro fois.", .digit(d))
                : Say("Cherche le %1$@ dans les 16 cases en bleu : il n'y est pas posé, et il n'y est plus possible. Il y est donc zéro fois.", .digit(d)), paint: groups(side.cells, [])))
        } else {
            beats.append(Beat(.look, best.fromRing ? Say("Cherche le %1$@ dans les 16 premières cases : il est posé en %2$@, et il n'est plus possible ailleurs. Nombre de %1$@ : %3$@.", .digit(d), .cells(here), .number(best.count))
                : Say("Cherche le %1$@ dans les 16 cases en bleu : il est posé en %2$@, et il n'est plus possible ailleurs. Nombre de %1$@ : %3$@.", .digit(d), .cells(here), .number(best.count)), paint: groups(here, [])))
        }
        let targets = refs(best.targets, d), left = best.targets.cells
        var paint = groups(here, there + left)
        paint.excluded = targets
        beats.append(Beat(.why, there.isEmpty
            ? Say("L'autre groupe n'en a donc aucun non plus : le %1$@ est impossible en %2$@.", .digit(d), .cells(left))
            : Say("L'autre groupe en a autant, et ils y sont déjà : %1$@. Le %2$@ est donc impossible en %3$@.", .cells(there), .digit(d), .cells(left)), paint: paint))
        return CoachStep(.setEquivalence, eliminations: targets, beats: beats, overview: whole)
    }

    // MARK: - Exclusion par trois

    /// EXCLUSION ALIGNÉE PAR TROIS. Trois cases d'une même bande (de lignes ou de colonnes). On met a dans la première et on essaie tous les
    /// couples de chiffres des deux autres. Un essai est impossible si deux cases qui se voient ont le même chiffre ; si un groupe de
    /// N cases d'une zone, à N + 1 chiffres, en perd deux ; ou si un tel groupe à N + 2 chiffres en perd trois. Un groupe ne contient
    /// aucune des trois cases, et perd un chiffre quand la case qui l'a pris voit toutes ses places dans le groupe : il lui reste
    /// N − 1 chiffres pour N cases. Si tous les couples sont impossibles, a est faux.
    /// Preuve : la solution donne un chiffre à chacune des trois cases, et ce trio-là n'est pas impossible. ∎
    ///
    /// On ne liste pas les couples un par un : un chiffre que a interdit déjà tout seul se barre une fois pour toutes. Une raison par
    /// chiffre barré, puis une par couple restant. Au-delà de `reasons` raisons, l'explication ne se suit plus : on renonce.
    /// Si deux cases suffisent, c'est `alignedPairExclusion`.
    /// Sources : http://sudopedia.enjoysudoku.com/Aligned_Triple_Exclusion.html, http://sudopedia.enjoysudoku.com/Subset_Exclusion.html
    static let reasons = 6

    /// Groupe de N cases à N + `spare` chiffres, et pour chacun de ses chiffres les cases qui voient toutes ses places.
    struct Pack { let cells: CellSet; let mask: UInt16; let digits: [UInt8]; let seen: [CellSet]
        func loses(_ d: UInt8, to c: Int) -> Bool { digits.firstIndex(of: d).map { seen[$0].contains(c) } ?? false }
    }

    func packs(_ sets: [LockedSet]) -> [Pack] {
        sets.map { s in let ds = Sudoku.digits(s.mask); return Pack(cells: s.cells, mask: s.mask, digits: ds, seen: ds.map { ((places[Int($0)] & s.cells).seenByAll & empty) - s.cells }) }
    }

    /// Groupes de 1 à `size` cases d'une zone, avec deux chiffres de plus que de cases.
    func wideSets(upTo size: Int) -> [LockedSet] {
        var out: [LockedSet] = [], known = Set<CellSet>()
        for n in 1...size { for u in 0..<27 {
            let free = (empty & CellSet.units[u]).cells.filter { cand[$0].nonzeroBitCount <= n + 2 }
            guard free.count >= n else { continue }
            for combo in combinations(free, n) {
                let mask = union(combo), cells = CellSet(combo)
                if mask.nonzeroBitCount == n + 2, known.insert(cells).inserted { out.append(LockedSet(cells: cells, mask: mask)) }
            }
        } }
        return out
    }

    /// `at` limite la recherche à un seul candidat (tests).
    func alignedTriple(at only: CandidateRef? = nil) -> CoachStep? {
        let narrow = packs(lockedSets(upTo: 4)), wide = packs(wideSets(upTo: 3))
        // Filtre rapide ; les raisons exactes, sans aucune des trois cases dans un groupe, viennent de `tripleReasons`.
        // `out[p * 9 + a − 1][q]` : les chiffres de q que a en p interdit à lui seul.
        var out = [[UInt16]](repeating: [], count: 729)
        for p in empty.cells { for a in Sudoku.digits(cand[p]) {
            var row = [UInt16](repeating: 0, count: 81)
            for q in (CellSet.peers[p] & empty).cells { row[q] = Sudoku.bit(a) & cand[q] }
            out[p * 9 + Int(a) - 1] = row
        } }
        for s in narrow { for (i, a) in s.digits.enumerated() {
            let from = (s.seen[i] & places[Int(a)]).cells
            guard !from.isEmpty else { continue }
            for (j, b) in s.digits.enumerated() where j != i { for q in (s.seen[j] & places[Int(b)]).cells { for p in from where p != q { out[p * 9 + Int(a) - 1][q] |= Sudoku.bit(b) } } }
        } }
        var best: (why: [Refusal], p: Int, a: UInt8, q: Int, r: Int)?
        for p in empty.cells where only == nil || only?.cell == p {
            let zones = [(empty & Self.band(p, columns: false)) - CellSet([p]), (empty & Self.band(p, columns: true)) - CellSet([p])].map(\.cells)
            for a in Sudoku.digits(cand[p]) where only == nil || only?.digit == a {
                let gone = out[p * 9 + Int(a) - 1]
                // Une seconde case suffit : c'est une exclusion par paire.
                guard !zones.contains(where: { $0.contains { cand[$0] & ~gone[$0] == 0 } }) else { continue }
                let threes = wide.filter { $0.loses(a, to: p) }
                for zone in zones { for (i, q) in zone.enumerated() where cand[q].nonzeroBitCount < best?.why.count ?? (Self.reasons + 1) {
                    let left = Sudoku.digits(cand[q] & ~gone[q])
                    for r in zone[(i + 1)...] {
                        let other = cand[r] & ~gone[r], barred = (cand[q] & gone[q]).nonzeroBitCount + (cand[r] & gone[r]).nonzeroBitCount
                        let count = barred + left.count * other.nonzeroBitCount
                        guard count < best?.why.count ?? (Self.reasons + 1) else { continue }
                        let dead = left.allSatisfy { b in Sudoku.digits(other & ~out[q * 9 + Int(b) - 1][r]).allSatisfy { c in
                            a != b && a != c && b != c && threes.contains { $0.loses(b, to: q) && $0.loses(c, to: r) && !$0.cells.contains(q) && !$0.cells.contains(r) }
                        } }
                        guard dead, let why = tripleReasons(p, a, q, r, narrow, wide), why.count < best?.why.count ?? .max else { continue }
                        best = (why, p, a, q, r)
                    }
                } }
            }
        }
        return best.map { tripleStep($0.p, $0.a, $0.q, $0.r, $0.why) }
    }

    /// Les trois lignes (ou colonnes) voisines qui contiennent la case.
    static func band(_ c: Int, columns: Bool) -> CellSet {
        let first = columns ? 9 + Sudoku.col(c) / 3 * 3 : Sudoku.row(c) / 3 * 3
        return CellSet.units[first] | CellSet.units[first + 1] | CellSet.units[first + 2]
    }

    /// Pourquoi un essai échoue : les chiffres essayés en q et en r (`nil` : la case n'est pas en cause), et le groupe vidé (`nil` : deux cases se voient).
    struct Refusal { let b: UInt8?, c: UInt8?; let pack: Pack? }

    func tripleReasons(_ p: Int, _ a: UInt8, _ q: Int, _ r: Int, _ narrow: [Pack], _ wide: [Pack]) -> [Refusal]? {
        let mine = CellSet([p, q, r])
        func pair(_ x: Int, _ d: UInt8, _ y: Int, _ e: UInt8) -> Pack?? {
            if d == e { return Sudoku.sees(x, y) ? .some(nil) : nil }
            return narrow.first { $0.loses(d, to: x) && $0.loses(e, to: y) && ($0.cells & mine).isEmpty }.map { .some($0) }
        }
        var out: [Refusal] = []
        for b in Sudoku.digits(cand[q]) { if let w = pair(p, a, q, b) { out.append(Refusal(b: b, c: nil, pack: w)) } }
        for c in Sudoku.digits(cand[r]) { if let w = pair(p, a, r, c) { out.append(Refusal(b: nil, c: c, pack: w)) } }
        let bs = Sudoku.digits(cand[q]).filter { b in !out.contains { $0.b == b } }, cs = Sudoku.digits(cand[r]).filter { c in !out.contains { $0.c == c } }
        for b in bs { for c in cs {
            if let w = pair(q, b, r, c) { out.append(Refusal(b: b, c: c, pack: w)); continue }
            guard a != b, a != c, b != c, let w = wide.first(where: { $0.loses(a, to: p) && $0.loses(b, to: q) && $0.loses(c, to: r) && ($0.cells & mine).isEmpty }) else { return nil }
            out.append(Refusal(b: b, c: c, pack: w))
        } }
        return out.count <= Self.reasons ? out : nil
    }

    func tripleStep(_ p: Int, _ a: UInt8, _ q: Int, _ r: Int, _ why: [Refusal]) -> CoachStep {
        let tried = CandidateRef(cell: p, digit: a), shape = Paint(cells: [p, q, r], on: [tried], off: refs([q, r], mask: cand[q] | cand[r]))
        var beats = [Beat(.look, Set([p, q, r].map { Sudoku.row($0) / 3 }).count == 1
            ? Say("Prends trois cases dans trois lignes voisines : %1$@. Mets le %2$@ en %3$@ pour voir, puis essaie les candidats des deux autres.", .cells([p, q, r]), .digit(a), .cell(p))
            : Say("Prends trois cases dans trois colonnes voisines : %1$@. Mets le %2$@ en %3$@ pour voir, puis essaie les candidats des deux autres.", .cells([p, q, r]), .digit(a), .cell(p)), paint: shape)]
        // D'abord ce que le chiffre essayé interdit à lui seul.
        for w in why where w.b == nil || w.c == nil {
            let o = w.b == nil ? r : q, b = w.b ?? w.c!, other = CandidateRef(cell: o, digit: b)
            guard let s = w.pack else {
                beats.append(Beat(.why, Say("Le %1$@ aussi en %2$@ ? Impossible : les deux cases se voient.", .digit(b), .cell(o)), paint: Paint(cells: [p, o], on: [tried], excluded: [other])))
                continue
            }
            beats.append(Beat(.why, s.cells.count == 1
                ? Say("Avec le %1$@ en %2$@, la case %3$@ voit les deux chiffres essayés et perd ses deux candidats : impossible.", .digit(b), .cell(o), .cell(s.cells.first))
                : Say("Avec le %1$@ en %2$@, les %3$@ cases %4$@ perdent les deux chiffres essayés. Il ne leur reste pas assez de chiffres (%5$@ pour %3$@ cases) : impossible.", .digit(b), .cell(o), .number(s.cells.count), .cells(s.cells.cells), .number(s.cells.count - 1)),
                paint: Paint(cells: [p, o], otherCells: s.cells.cells, on: [tried, other], excluded: refs(s.cells.cells, mask: Sudoku.bit(a) | Sudoku.bit(b)))))
        }
        let pairs = why.filter { $0.b != nil && $0.c != nil }, bs = pairs.map { $0.b! }.uniqued(), cs = pairs.map { $0.c! }.uniqued()
        let left = refs([q], mask: bs.reduce(0) { $0 | Sudoku.bit($1) }) + refs([r], mask: cs.reduce(0) { $0 | Sudoku.bit($1) })
        if pairs.count < why.count {
            let barred = why.filter { $0.b == nil || $0.c == nil }.map { CandidateRef(cell: $0.b == nil ? r : q, digit: $0.b ?? $0.c!) }
            beats.append(Beat(.look, Say("Avec le %1$@ en %2$@, il ne reste donc que %3$@ en %4$@, et %5$@ en %6$@.", .digit(a), .cell(p), .digits(bs), .cell(q), .digits(cs), .cell(r)),
                              paint: Paint(cells: [p, q, r], on: [tried], off: left, excluded: barred)))
        }
        // Puis les couples qui restent.
        for w in pairs {
            let b = w.b!, c = w.c!, two = [CandidateRef(cell: q, digit: b), CandidateRef(cell: r, digit: c)]
            guard let s = w.pack else {
                beats.append(Beat(.why, Say("Le %1$@ en %2$@ et en %3$@ ? Impossible : ces deux cases se voient.", .digit(b), .cell(q), .cell(r)), paint: Paint(cells: [q, r], on: [tried], excluded: two)))
                continue
            }
            let all = s.digits.count == s.cells.count + 2, lost = Sudoku.bit(b) | Sudoku.bit(c) | (all ? Sudoku.bit(a) : 0), n = s.cells.count
            let paint = Paint(cells: all ? [p, q, r] : [q, r], otherCells: s.cells.cells, on: [tried] + two, excluded: refs(s.cells.cells, mask: lost))
            let say = all
                ? n == 1 ? Say("Mets le %1$@ en %2$@ et le %3$@ en %4$@. Avec le %5$@ de départ, la case %6$@ perd ses trois candidats : impossible.", .digit(b), .cell(q), .digit(c), .cell(r), .digit(a), .cell(s.cells.first))
                         : Say("Mets le %1$@ en %2$@ et le %3$@ en %4$@. Avec le %5$@ de départ, les %6$@ cases %7$@ perdent trois chiffres. Il ne leur en reste pas assez (%8$@ pour %6$@ cases) : impossible.", .digit(b), .cell(q), .digit(c), .cell(r), .digit(a), .number(n), .cells(s.cells.cells), .number(n - 1))
                : n == 1 ? Say("Mets le %1$@ en %2$@ et le %3$@ en %4$@. La case %5$@ perd ses deux candidats : impossible.", .digit(b), .cell(q), .digit(c), .cell(r), .cell(s.cells.first))
                         : Say("Mets le %1$@ en %2$@ et le %3$@ en %4$@. Les %5$@ cases %6$@ perdent ces deux chiffres. Il ne leur en reste pas assez (%7$@ pour %5$@ cases) : impossible.", .digit(b), .cell(q), .digit(c), .cell(r), .number(n), .cells(s.cells.cells), .number(n - 1))
            beats.append(Beat(.why, say, paint: paint))
        }
        let used = why.compactMap(\.pack).reduce(CellSet()) { $0 | $1.cells }
        return CoachStep(.alignedTriple, eliminations: [tried], beats: beats, overview: Paint(cells: [p, q, r], otherCells: used.cells, on: [tried], off: shape.off),
                         conclusion: [Say("Aucun essai ne marche : le %1$@ ne peut donc pas être en %2$@.", .digit(a), .cell(p))])
    }
}

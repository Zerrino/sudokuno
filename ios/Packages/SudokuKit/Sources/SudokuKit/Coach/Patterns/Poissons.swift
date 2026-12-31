/// Lot Poissons : Jellyfish Franken et Jellyfish mutant (quatre zones de départ, lignes, colonnes et blocs mêlés).
/// Aucun ne suppose que la grille n'a qu'une solution.
///
/// LEMME DU POISSON. Un chiffre d, n zones de départ et n zones d'arrivée, sans zone commune. Pour une place p de d, b(p) et c(p)
/// comptent les zones de départ et d'arrivée qui la contiennent. Nageoire : place où b > c. Alors toute place x où c > b et qui voit
/// toutes les nageoires est fausse.
///
/// Preuve. Chaque zone de départ contient un d et un seul : la somme des b sur les places vraies vaut n. Chaque zone d'arrivée en contient au
/// plus un (exactement un) : la somme des c vaut au plus n. La somme des c − b sur les places vraies est donc au plus 0. Si x était
/// vraie, aucune nageoire ne le serait, puisque x les voit toutes : chaque terme serait au moins 0, et celui de x au moins 1. Contradiction. ∎
/// Sont donc admis d'un coup : la place couverte deux fois, le retrait dans une zone de départ (« cannibale », b(x) = 1 et c(x) = 2),
/// et la place commune à deux zones de départ. Une case n'a que trois zones, donc b + c ≤ 3 : si b = 2, alors c ≤ 1. Une place commune
/// est donc TOUJOURS une nageoire (« interne » si c = 1). La compter comme une place ordinaire est l'erreur classique.
///
/// LE CANNIBALISME N'APPORTE RIEN. Si b(x) = j > 0, enlever les j zones de départ de x et j de ses zones d'arrivée. Une place que x ne
/// voit pas n'est dans aucune zone de x : ses b et c ne changent pas, et toutes les nageoires voient toujours x. Il reste
/// c(x) − j > 0 = b(x) : un poisson plus petit retire x lui aussi. On ne cherche donc que b(x) = 0.
///
/// CE QUE LE CODE TESTE. x supposée vraie fait disparaître toutes les places qu'elle voit, nageoires comprises, et occupe ses zones
/// d'arrivée. Avec b(x) = 0, le lemme équivaut à ceci : m zones de départ sans x, et m − 1 zones d'arrivée sans x, telles que
/// toute place RESTANTE vérifie b ≤ c, c'est-à-dire : elle est dans une zone d'arrivée au moins si elle est dans une zone de départ, et
/// jamais dans deux zones de départ. La dernière zone d'arrivée est une zone de x. (Une seconde zone d'arrivée contenant x ne servirait
/// à aucune place restante : une zone de départ serait en trop.) La recherche ne pose aucune autre borne : elle est complète jusqu'à la taille 4.
///
/// Sources : HoDoKu, reglib-1.3.txt, codes 0332, 0342, 0362 ; « The Ultimate FISH Guide », forum.enjoysudoku.com (non lu).
extension CoachBoard {

    /// Un poisson qui retire d de `target`.
    struct FishAgainst {
        let digit: UInt8
        let target: Int
        let bases: [Int]
        /// Zones d'arrivée sans `target`, puis celle que `target` occupe.
        let covers: [Int]
        /// Places communes à deux zones de départ : toutes dans la nageoire.
        let shared: CellSet
        let fins: CellSet
        /// Du plus lisible au moins lisible : genre (0 lignes contre colonnes, 1 Franken, 2 mutant), places communes, nageoires, places.
        let cost: [Int]

        var tactic: Tactic? { bases.count != 4 || cost[0] == 0 ? nil : cost[0] == 1 ? .frankenJellyfish : .mutantJellyfish }
    }

    /// 0 : des lignes contre des colonnes. 1 : Franken, les mêmes avec des blocs. 2 : mutant, lignes et colonnes du même côté.
    static func fishKind(_ bases: [Int], _ covers: [Int]) -> Int {
        func has(_ units: [Int], _ r: Range<Int>) -> Bool { units.contains(where: r.contains) }
        let rows = 0..<9, columns = 9..<18, boxes = 18..<27
        let crossed = (has(bases, rows) || has(covers, columns)) && (has(bases, columns) || has(covers, rows))
        return crossed ? 2 : has(bases + covers, boxes) ? 1 : 0
    }

    /// Le plus petit poisson, de taille 1 à `size`, qui retire d de x ; à taille égale, le plus lisible. Recherche complète, voir l'en-tête.
    /// `gone` : places fausses si x est vraie. Elles sont vues par x, ou exclues par une chaîne partie de x.
    func fishAgainst(_ d: UInt8, _ x: Int, gone: CellSet, upTo size: Int) -> FishAgainst? {
        let all = places[Int(d)], alive = all - gone - CellSet([x])
        // Une zone où d n'a aucune place l'a déjà : rien à y demander.
        let zones = (0..<27).filter { !inUnit($0, d).isEmpty && !CellSet.units[$0].contains(x) }
        let left = zones.map { alive & CellSet.units[$0] }
        for m in 1...size {
            var best: FishAgainst?
            func pick(_ from: Int, _ got: [Int], _ used: CellSet, _ inside: [Int], _ covers: [Int]) {
                if got.count == m {
                    let bases = got.map { zones[$0] }
                    for last in Sudoku.unitsOfCell[x] {
                        let f = fish(d, x, bases, covers.map { zones[$0] } + [last])
                        if best == nil || f.cost.lexicographicallyPrecedes(best!.cost) { best = f }
                    }
                    return
                }
                guard inside.count - from >= m - got.count else { return }
                for i in from..<inside.count where (used & left[inside[i]]).isEmpty {
                    pick(i + 1, got + [inside[i]], used | left[inside[i]], inside, covers)
                }
            }
            for covers in combinations(Array(zones.indices), m - 1) {
                let covered = covers.reduce(CellSet()) { $0 | CellSet.units[zones[$1]] }
                let inside = zones.indices.filter { left[$0].isSubset(of: covered) && !covers.contains($0) }
                if inside.count >= m { pick(0, [], CellSet(), inside, covers) }
            }
            if let best { return best }
        }
        return nil
    }

    private func fish(_ d: UInt8, _ x: Int, _ bases: [Int], _ covers: [Int]) -> FishAgainst {
        /// Places dans au moins une, au moins deux de ces zones.
        func count(_ units: [Int]) -> (once: CellSet, twice: CellSet, thrice: CellSet) {
            units.reduce((CellSet(), CellSet(), CellSet())) { let u = inUnit($1, d); return ($0.0 | u, $0.1 | ($0.0 & u), $0.2 | ($0.1 & u)) }
        }
        let b = count(bases), c = count(covers), fins = (b.once - c.once) | (b.twice - c.twice) | (b.thrice - c.thrice)
        return FishAgainst(digit: d, target: x, bases: bases.sorted(), covers: covers, shared: b.twice, fins: fins,
                           cost: [Self.fishKind(bases, covers), b.twice.count, fins.count, b.once.count])
    }

    /// Jellyfish Franken ou mutant. On n'essaie que les places hors de tout gabarit : une place qui est dans un gabarit ne peut être
    /// retirée par aucun poisson, donc rien n'est perdu. Une case que retire un poisson plus petit n'est pas annoncée ici.
    func complexJellyfish(_ only: Tactic?) -> CoachStep? {
        var best: FishAgainst?
        for d in UInt8(1)...9 where !places[Int(d)].isEmpty {
            let patterns = digitPatterns(d)
            guard patterns.count > 0 else { return nil }
            for x in (places[Int(d)] - patterns.possible).cells {
                guard let f = fishAgainst(d, x, gone: CellSet.peers[x], upTo: 4), let t = f.tactic, only == nil || only == t,
                      best == nil || f.cost.lexicographicallyPrecedes(best!.cost) else { continue }
                best = f
            }
        }
        return best.map(jellyfishStep)
    }

    /// Jellyfish Kraken : quatre lignes contre quatre colonnes, ou l'inverse, et une nageoire que x ne voit pas toute entière. Chaque
    /// place de la nageoire exclut x, directement ou par une chaîne : x vraie rend donc fausse toute la nageoire, et le lemme s'applique.
    /// Refusé si trois zones de départ suffisent avec la même nageoire. La recherche est celle de `krakenFish`, dans `forcing`.
    func isKrakenJellyfish(_ d: UInt8, _ x: Int, _ fins: CellSet) -> Bool {
        !fins.isSubset(of: CellSet.peers[x]) && fishAgainst(d, x, gone: CellSet.peers[x] | fins, upTo: 3) == nil
    }

    /// On suppose d dans la case visée, puis on compte les zones de départ une par une : il y en a une de trop pour les zones d'arrivée.
    private func jellyfishStep(_ f: FishAgainst) -> CoachStep {
        let d = f.digit, x = f.target, here = CellSet([x]), all = places[Int(d)]
        let cells = f.bases.reduce(CellSet()) { $0 | inUnit($1, d) }, covered = f.covers.reduce(CellSet()) { $0 | inUnit($1, d) }
        let shape = cells - f.fins, inner = f.fins & covered
        // Les autres retraits : mêmes conditions que x, donc le même compte.
        let others = (covered - cells - here) & (f.fins.isEmpty ? .all : f.fins.seenByAll)
        let whole = fishPaint(d, f.bases, f.covers, shape, f.fins)

        var first = [Say("Ne regarde que le %1$@. Prends quatre zones de départ : %2$@. Chacune doit recevoir un %1$@.", .digit(d), .units(f.bases))]
        if !f.shared.isEmpty { first.append(Say("Deux zones de départ peuvent se croiser. Ici, le %1$@ y a une place commune : %2$@.", .digit(d), .cells(f.shared.cells))) }
        var second = [Say("Prends maintenant quatre zones d'arrivée : %1$@. Chacune n'accepte qu'un %2$@.", .units(f.covers), .digit(d))]
        if !f.fins.isEmpty { second.append(Say("Presque toutes les places de départ y tombent. Le reste, c'est la nageoire (en bleu) : %1$@.", .cells(f.fins.cells))) }
        if !inner.isEmpty { second.append(Say("Une place commune à deux zones de départ compte dans la nageoire, même si une zone d'arrivée la contient : %1$@.", .cells(inner.cells))) }
        var beats = [
            Beat(role: .look, lines: first, paint: Paint(units: f.bases, cells: f.shared.cells, on: refs(cells, d))),
            Beat(role: .look, lines: second, paint: whole),
        ]

        let seen = all & CellSet.peers[x], alive = all - seen - here, rest = Array(f.covers.dropLast()), last = f.covers[3]
        beats.append(Beat(.why, f.fins.isEmpty
            ? Say("Suppose que le %1$@ soit en %2$@. Il disparaît de toutes les cases que %2$@ voit.", .digit(d), .cell(x))
            : Say("Suppose que le %1$@ soit en %2$@. Il disparaît de toutes les cases que %2$@ voit, donc de toute la nageoire.", .digit(d), .cell(x)),
            Say("Il occupe aussi une zone d'arrivée : %1$@. Il en reste trois : %2$@.", .unit(last), .units(rest)),
            paint: Paint(units: [last], cells: [x], on: refs(here, d), off: refs(alive, d), otherUnits: rest, excluded: refs(seen, d))))
        for (i, u) in f.bases.enumerated() {
            let now = alive & CellSet.units[u], into = now.cells.map { c in rest.first { CellSet.units[$0].contains(c) }! }.uniqued().sorted()
            let line = now.count == 1
                ? Say("Zone de départ %1$@ sur 4 : dans %2$@, le %3$@ n'a plus qu'une place, %4$@. Elle est dans une zone d'arrivée restante : %5$@.", .number(i + 1), .unit(u), .digit(d), .cells(now.cells), .units(into))
                : Say("Zone de départ %1$@ sur 4 : dans %2$@, le %3$@ n'a plus que ces places : %4$@. Elles sont toutes dans les zones d'arrivée restantes : %5$@.", .number(i + 1), .unit(u), .digit(d), .cells(now.cells), .units(into))
            beats.append(Beat(.why, line, paint: Paint(units: [u], cells: now.cells, on: refs(here, d), off: refs(now, d), otherUnits: into,
                                                      excluded: refs(seen & CellSet.units[u], d), faded: refs(all - here - now - (seen & CellSet.units[u]), d))))
        }
        let counted = alive & cells
        beats.append(Beat(.why, Say("Compte : quatre zones de départ attendent chacune un %1$@, et aucune des places qui restent ne sert à deux d'entre elles. Il faut donc quatre %1$@ dans trois zones d'arrivée, qui n'en acceptent qu'un chacune. C'est impossible : %2$@ a pris une place de trop.", .digit(d), .cell(x)),
                          paint: Paint(units: f.bases, cells: [x], on: refs(here, d), off: refs(counted, d), otherUnits: rest, faded: refs(all - here - counted, d))))
        if !others.isEmpty {
            let say = f.fins.isEmpty
                ? Say("Le même compte se refait pour : %1$@. Ces cases sont elles aussi dans une zone d'arrivée, et hors des zones de départ.", .cells(others.cells))
                : Say("Le même compte se refait pour : %1$@. Ces cases sont elles aussi dans une zone d'arrivée, hors des zones de départ, et voient toute la nageoire.", .cells(others.cells))
            beats.append(Beat(.why, say, paint: Paint(units: f.bases, cells: others.cells, otherCells: f.fins.cells, on: refs(shape, d), off: refs(f.fins, d),
                                                      otherUnits: f.covers, excluded: refs(others, d))))
        }
        return CoachStep(f.tactic!, eliminations: refs(here | others, d), beats: beats, overview: whole)
    }
}

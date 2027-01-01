/// Lot Symetrie : symétrie de Gurth, symétrie impossible, BUG inversé, BUG inversé léger, deux indices dans une bande.
///
/// Ces techniques raisonnent sur les chiffres de DÉPART. `givens` à `nil` : elles ne concluent rien. Un chiffre posé pendant la
/// partie n'est jamais compté comme un départ. Toutes supposent une solution unique.

/// Un mouvement de la grille qui envoie chaque ligne, colonne et bloc sur une ligne, une colonne ou un bloc.
///
/// Ces quatre-là seulement : le joueur les voit d'un coup d'œil. Le quart de tour vers la gauche est l'inverse de celui vers la
/// droite : les mêmes départs conviennent aux deux. Le miroir gauche-droite (ou haut-bas) ne sert à rien : dans une ligne, deux
/// cases qui se répondent portent deux chiffres différents, donc un chiffre qui va avec lui-même ne peut être que dans la
/// colonne du milieu ; or cette colonne ne bouge pas et contient les neuf chiffres : aucun chiffre ne changerait, et deux
/// cases d'une ligne porteraient le même. Aucune grille remplie n'a donc cette symétrie.
public enum GridSymmetry: Int, CaseIterable, Sendable {
    case halfTurn, diagonal, antidiagonal, quarterTurn

    private static let tables: [[Int]] = allCases.map { s in
        (0..<81).map { i in
            let r = i / 9, c = i % 9
            return switch s {
            case .halfTurn: 80 - i
            case .diagonal: c * 9 + r
            case .antidiagonal: (8 - c) * 9 + 8 - r
            case .quarterTurn: c * 9 + 8 - r
            }
        }
    }

    /// `image[c]` : la case où arrive le contenu de la case c.
    public var image: [Int] { Self.tables[rawValue] }
    /// Les cases qui ne bougent pas : le centre, ou les neuf cases d'une diagonale.
    public var fixed: [Int] { let t = image; return (0..<81).filter { t[$0] == $0 } }
    /// Combien de chiffres vont avec eux-mêmes dans une solution symétrique (preuve : `CoachBoard.gurthSymmetry`).
    public var selfPaired: Int { self == .halfTurn || self == .quarterTurn ? 1 : 3 }

    /// Le chiffre qui va avec chaque chiffre (indice 0 inutilisé), si ces indices sont symétriques : une case et son image sont
    /// toutes deux remplies ou toutes deux vides, et un même chiffre va toujours avec le même chiffre. Deux chiffres différents
    /// vont alors avec deux chiffres différents : en répétant le mouvement (deux ou quatre fois), on revient au départ, donc on
    /// retrouve chaque chiffre à partir de son partenaire. Un seul chiffre peut manquer aux indices : les partenaires des huit
    /// autres sont ces huit autres (ce sont les mêmes cases), il va donc avec lui-même. Deux chiffres absents : `nil`, on ne
    /// sait rien.
    public func partners(_ clues: [UInt8]) -> [UInt8]? {
        let t = image
        var to = [UInt8](repeating: 0, count: 10)
        for c in 0..<81 where clues[c] != 0 {
            let v = Int(clues[c]), w = clues[t[c]]
            guard w != 0, to[v] == 0 || to[v] == w else { return nil }
            to[v] = w
        }
        let absent = (1...9).filter { to[$0] == 0 }
        guard absent.count <= 1 else { return nil }
        for d in absent { to[d] = UInt8(d) }
        return to
    }
}

extension CoachBoard {

    // MARK: - Symétrie de Gurth

    /// Les départs sont symétriques : un mouvement s de la grille et un échange p des chiffres (chacun a un seul partenaire)
    /// laissent l'ensemble des départs exactement le même : départ(s(c)) = p(départ(c)) pour toute case c.
    ///
    /// Preuve. Prends la solution S. Déplace chaque chiffre par s, et remplace-le par son partenaire. Comme s envoie chaque zone
    /// sur une zone et que p est une bijection, chaque zone a encore les neuf chiffres. Les départs sont restés les mêmes : le
    /// résultat est une solution, donc c'est S. Ainsi S(s(c)) = p(S(c)) pour toute case. On en tire :
    /// 1. case fixe, s(c) = c : S(c) = p(S(c)). Elle ne prend qu'un chiffre qui va avec lui-même ;
    /// 2. d posé en c : p(d) en s(c) ;
    /// 3. d impossible en c : p(d) impossible en s(c).
    ///
    /// Combien de chiffres vont avec eux-mêmes (vérifié, et utile à `antiGurth`) :
    /// - demi-tour, quart de tour : un seul. Un tel chiffre a neuf places, que le mouvement range par deux (demi-tour) ou par
    ///   quatre (quart de tour), sauf au centre. Neuf est impair : il est au centre. Il y en a donc au plus un ; et comme les
    ///   autres chiffres vont par deux ou par quatre, neuf chiffres en laissent au moins un ;
    /// - diagonale : trois. Dans un bloc qu'elle traverse, un tel chiffre placé hors d'elle aurait son image dans le même bloc :
    ///   il y serait deux fois. Il est donc sur l'une des trois cases de la diagonale, qui ne prennent que de tels chiffres.
    /// Sur la diagonale, les six autres cases de ces blocs perdent donc ces trois chiffres : le triplet verrouillé le dit déjà.
    ///
    /// Si les départs sont symétriques, tout ce qu'on déduit d'eux sans choisir l'est aussi : le premier gain vient des cases fixes.
    /// Source : https://www.sudokuwiki.org/Gurths_Theorem ; preuve : http://forum.enjoysudoku.com/the-riddle-of-sho-t4392-15.html
    func gurthSymmetry() -> CoachStep? {
        guard uniqueness, let givens else { return nil }
        for s in GridSymmetry.allCases {
            guard let p = s.partners(givens.cells) else { continue }
            let own = (UInt8(1)...9).filter { p[Int($0)] == $0 }
            guard own.count == s.selfPaired else { continue }
            if let step = fixedCells(s, p, own) ?? mirroredDigit(s, p) ?? mirroredElimination(s, p) { return step }
        }
        return nil
    }

    private func fixedCells(_ s: GridSymmetry, _ p: [UInt8], _ own: [UInt8]) -> CoachStep? {
        let mask = own.reduce(UInt16(0)) { $0 | Sudoku.bit($1) }, open = s.fixed.filter { values[$0] == 0 }
        guard let first = open.first else { return nil }
        let elim = refs(open, mask: ~mask)
        if s.selfPaired == 1 {
            // Au centre, il ne reste qu'un chiffre : on le pose.
            guard cand[first] & mask != 0 else { return nil }
            return CoachStep(.gurthSymmetry, placements: [Placement(cell: first, digit: own[0])], beats: symmetryBeats(s, p, own) + [
                Beat(.why, Say("La case du centre, %1$@, ne bouge pas. Son chiffre va donc avec lui-même : c'est le %2$@.", .cell(first), .digit(own[0])),
                     paint: Paint(cells: [first], on: refs([first], mask: mask), excluded: elim)),
            ], overview: symmetryPaint(s))
        }
        guard !elim.isEmpty else { return nil }
        return CoachStep(.gurthSymmetry, eliminations: elim, beats: symmetryBeats(s, p, own) + [
            Beat(.why, Say("Les cases de cette diagonale ne bougent pas : %1$@. Le chiffre de chacune va donc avec lui-même : c'est %2$@, %3$@ ou %4$@.", .cells(s.fixed), .digit(own[0]), .digit(own[1]), .digit(own[2])),
                 paint: Paint(cells: s.fixed, on: refs(open, mask: mask), excluded: elim)),
        ], overview: symmetryPaint(s))
    }

    /// Un chiffre trouvé d'un côté : son partenaire dans la case qui lui répond.
    private func mirroredDigit(_ s: GridSymmetry, _ p: [UInt8]) -> CoachStep? {
        let t = s.image
        for c in 0..<81 where values[c] != 0 && values[t[c]] == 0 {
            let d = p[Int(values[c])], x = t[c]
            guard cand[x] & Sudoku.bit(d) != 0 else { return nil }
            return CoachStep(.gurthSymmetry, placements: [Placement(cell: x, digit: d)], beats: symmetryBeats(s, p, []) + [
                Beat(.why, Say("%1$@ contient le %2$@. La case qui lui répond est %3$@ : elle contient donc le partenaire du %2$@, le %4$@.", .cell(c), .digit(values[c]), .cell(x), .digit(d)),
                     paint: Paint(cells: [c], otherCells: [x], on: refs([x], mask: Sudoku.bit(d)), path: [c, x])),
            ], overview: symmetryPaint(s))
        }
        return nil
    }

    /// Un chiffre impossible d'un côté : son partenaire l'est dans la case qui lui répond. Un chiffre à la fois.
    private func mirroredElimination(_ s: GridSymmetry, _ p: [UInt8]) -> CoachStep? {
        let t = s.image
        for d in UInt8(1)...9 {
            let e = p[Int(d)]
            let from = empty.cells.filter { cand[$0] & Sudoku.bit(d) == 0 && t[$0] != $0 && cand[t[$0]] & Sudoku.bit(e) != 0 }
            guard let first = from.first else { continue }
            let to: [Int] = from.map { t[$0] }, elim = refs(to, mask: Sudoku.bit(e))
            let why = from.count == 1
                ? Say("Le %1$@ est impossible en %2$@. La case qui lui répond est %3$@ : le partenaire du %1$@, le %4$@, y est donc impossible aussi.", .digit(d), .cell(first), .cell(to[0]), .digit(e))
                : Say("Le %1$@ est impossible en %2$@. Les cases qui leur répondent sont, dans le même ordre, %3$@ : le partenaire du %1$@, le %4$@, y est donc impossible aussi.", .digit(d), .cells(from), .cells(to), .digit(e))
            return CoachStep(.gurthSymmetry, eliminations: elim, beats: symmetryBeats(s, p, []) + [
                Beat(.why, why, paint: Paint(cells: from, otherCells: to.filter { !from.contains($0) }, excluded: elim, path: from.count == 1 ? [first, to[0]] : [])),
            ], overview: symmetryPaint(s))
        }
        return nil
    }

    /// Les départs d'un côté dans une couleur, ceux qui leur répondent dans l'autre. `x` : une case ajoutée aux départs.
    private func symmetryPaint(_ s: GridSymmetry, adding x: Int? = nil) -> Paint {
        let t = s.image, clues: [Int] = (0..<81).filter { c in givens![c] != 0 || c == x }
        let one = clues.filter { s == .quarterTurn ? $0 < t[t[$0]] : $0 <= t[$0] }
        return Paint(cells: one, otherCells: clues.filter { !one.contains($0) })
    }

    /// Le mouvement, les partenaires, puis la raison pour laquelle la solution suit la même règle. `own` : les chiffres qui
    /// vont avec eux-mêmes, quand la conclusion s'en sert.
    private func symmetryBeats(_ s: GridSymmetry, _ p: [UInt8], _ own: [UInt8]) -> [Beat] {
        let g = givens!.cells, t = s.image
        // L'exemple montré : le premier départ qui change de case et de chiffre. Il existe : trois paires de chiffres au moins.
        let c = (0..<81).first(where: { g[$0] != 0 && t[$0] != $0 && g[t[$0]] != g[$0] })!
        return [
            Beat(.look, moveLine(s, c), paint: movePaint(s, c)),
            partnerBeat(s, p, own, c),
            Beat(.why,
                 Say("Imagine la grille entièrement remplie. Fais-lui faire ce mouvement, puis remplace chaque chiffre par son partenaire : elle reste juste, et ses chiffres de départ sont les mêmes."),
                 Say("Ce serait donc une solution. Comme il n'y en a qu'une, c'est la même grille : la règle des partenaires vaut pour toutes les cases, pas seulement pour celles de départ."),
                 paint: symmetryPaint(s)),
        ]
    }

    /// Les départs, et le trajet d'une case.
    private func movePaint(_ s: GridSymmetry, _ c: Int) -> Paint {
        let t = s.image
        var paint = symmetryPaint(s)
        paint.path = s == .quarterTurn ? [c, t[c], t[t[c]], t[t[t[c]]], c] : [c, t[c]]
        return paint
    }

    private func moveLine(_ s: GridSymmetry, _ c: Int) -> Say {
        let x = s.image[c]
        return switch s {
        case .halfTurn: Say("Regarde seulement les chiffres de départ. Imagine que la grille fait un demi-tour autour de son centre : les cases de départ arrivent toutes sur des cases de départ. Par exemple, %1$@ arrive en %2$@.", .cell(c), .cell(x))
        case .diagonal: Say("Regarde seulement les chiffres de départ. Imagine que la grille se plie le long de la diagonale qui va du coin en haut à gauche au coin en bas à droite : les cases de départ arrivent toutes sur des cases de départ. Par exemple, %1$@ arrive en %2$@.", .cell(c), .cell(x))
        case .antidiagonal: Say("Regarde seulement les chiffres de départ. Imagine que la grille se plie le long de la diagonale qui va du coin en haut à droite au coin en bas à gauche : les cases de départ arrivent toutes sur des cases de départ. Par exemple, %1$@ arrive en %2$@.", .cell(c), .cell(x))
        case .quarterTurn: Say("Regarde seulement les chiffres de départ. Imagine que la grille fait un quart de tour vers la droite : les cases de départ arrivent toutes sur des cases de départ. Par exemple, %1$@ arrive en %2$@.", .cell(c), .cell(x))
        }
    }

    /// Quel chiffre va avec quel chiffre. L'image montre un chiffre de départ et son partenaire.
    private func partnerBeat(_ s: GridSymmetry, _ p: [UInt8], _ own: [UInt8], _ example: Int) -> Beat {
        let g = givens!.cells, a = g[example], b = p[Int(a)]
        var lines = [Say("Un même chiffre arrive toujours sur le même chiffre, son partenaire. Par exemple, chaque %1$@ arrive sur un %2$@.", .digit(a), .digit(b))]
        if s == .quarterTurn {
            var seen = UInt16(0)
            for d in UInt8(1)...9 where p[Int(d)] != d && seen & Sudoku.bit(d) == 0 {
                let e = p[Int(d)], f = p[Int(e)], h = p[Int(f)]
                seen |= Sudoku.bit(d) | Sudoku.bit(e) | Sudoku.bit(f) | Sudoku.bit(h)
                lines.append(Say("Le %1$@ devient %2$@, le %2$@ devient %3$@, le %3$@ devient %4$@, et le %4$@ redevient %1$@.", .digit(d), .digit(e), .digit(f), .digit(h)))
            }
        } else {
            let q = (UInt8(1)...9).filter { p[Int($0)] > $0 }.map { (Say.Arg.digit($0), Say.Arg.digit(p[Int($0)])) }
            if q.count == 3 {
                lines.append(Say("Vont ensemble : le %1$@ et le %2$@, le %3$@ et le %4$@, le %5$@ et le %6$@.", q[0].0, q[0].1, q[1].0, q[1].1, q[2].0, q[2].1))
            } else {
                lines.append(Say("Vont ensemble : le %1$@ et le %2$@, le %3$@ et le %4$@.", q[0].0, q[0].1, q[1].0, q[1].1))
                lines.append(Say("De même, le %1$@ et le %2$@, le %3$@ et le %4$@.", q[2].0, q[2].1, q[3].0, q[3].1))
            }
        }
        if !own.isEmpty {
            lines.append(own.count == 1
                ? Say("Le %1$@ va avec lui-même.", .digit(own[0]))
                : Say("Chacun de ces chiffres va avec lui-même : %1$@.", .digits(own)))
            if let d = own.first(where: { !g.contains($0) }) {
                lines.append(Say("Le %1$@ n'est pas donné au départ, mais les huit autres chiffres ont déjà leur partenaire : il ne reste que lui-même.", .digit(d)))
            }
        }
        return Beat(role: .look, lines: lines, paint: Paint(cells: (0..<81).filter { g[$0] == a }, otherCells: (0..<81).filter { g[$0] == b }))
    }

    // MARK: - Symétrie impossible

    /// Une seule case x empêche les départs d'être symétriques : elle n'est pas un départ, alors qu'une case qui lui répond en est
    /// un. Avec d en x, les départs et d seraient symétriques (même sens que ci-dessus).
    ///
    /// Preuve. Suppose d vrai en x. La grille « départs plus d » a la même solution unique S. Elle est symétrique, donc, par la
    /// preuve de `gurthSymmetry`, S(s(c)) = p(S(c)) pour toute case. C'est impossible, donc d est faux, dans chacun de ces cas :
    /// 1. le nombre de chiffres qui vont avec eux-mêmes n'est pas celui qu'exige toute solution symétrique (1 ou 3, voir plus haut) ;
    /// 2. il y a une case c dont aucun chiffre encore possible n'a son partenaire encore possible en s(c). Ces deux cases seules
    ///    montrent que S n'est pas symétrique. Une case fixe est le cas c = s(c). Une case remplie compte pour son chiffre :
    ///    qu'elle soit un départ ou non n'importe pas ici, puisqu'on compare S à elle-même.
    /// Aucune autre raison n'est admise : une symétrie presque complète ne dit rien par elle-même.
    /// Source : https://github.com/kyoyama-kazusa/Sudoku (« anti Gurth's symmetrical placement ») ; le cas 2 est plus général ici.
    func antiGurth() -> CoachStep? {
        guard uniqueness, let givens else { return nil }
        for s in GridSymmetry.allCases {
            let t = s.image
            // Les cases à compléter : pas un départ, mais sur le trajet d'un départ.
            let missing = (0..<81).filter { c in
                givens[c] == 0 && (givens[t[c]] != 0 || givens[t[t[c]]] != 0 || givens[t[t[t[c]]]] != 0)
            }
            guard missing.count == 1, let x = missing.first, values[x] == 0 else { continue }
            let c = t[t[t[x]]] // la case qui arrive en x
            for d in Sudoku.digits(cand[x]) {
                var clues = givens.cells
                clues[x] = d
                guard let p = s.partners(clues), let reason = impossibleSymmetry(s, p, x, d) else { continue }
                let elim = [CandidateRef(cell: x, digit: d)]
                var start = movePaint(s, c), whole = symmetryPaint(s, adding: x)
                start.otherCells.append(x)
                let overview = whole
                whole.on = elim
                let beats = [
                    Beat(.look, almostLine(s, c, x), paint: start),
                    partnersWith(p, clues, x, d),
                    Beat(.why, Say("Si le %1$@ était juste en %2$@, la solution suivrait cette règle partout. Sinon, faire ce mouvement puis remplacer chaque chiffre par son partenaire donnerait une autre solution. Or il n'y en a qu'une.", .digit(d), .cell(x)), paint: whole),
                    reason,
                ]
                return CoachStep(.antiGurth, eliminations: elim, beats: beats, overview: overview)
            }
        }
        return nil
    }

    private func almostLine(_ s: GridSymmetry, _ c: Int, _ x: Int) -> Say {
        switch s {
        case .halfTurn: Say("Regarde seulement les chiffres de départ. Imagine que la grille fait un demi-tour autour de son centre : les cases de départ arrivent sur des cases de départ, sauf une. %1$@ arrive en %2$@, qui n'est pas donnée.", .cell(c), .cell(x))
        case .diagonal: Say("Regarde seulement les chiffres de départ. Imagine que la grille se plie le long de la diagonale qui va du coin en haut à gauche au coin en bas à droite : les cases de départ arrivent sur des cases de départ, sauf une. %1$@ arrive en %2$@, qui n'est pas donnée.", .cell(c), .cell(x))
        case .antidiagonal: Say("Regarde seulement les chiffres de départ. Imagine que la grille se plie le long de la diagonale qui va du coin en haut à droite au coin en bas à gauche : les cases de départ arrivent sur des cases de départ, sauf une. %1$@ arrive en %2$@, qui n'est pas donnée.", .cell(c), .cell(x))
        case .quarterTurn: Say("Regarde seulement les chiffres de départ. Imagine que la grille fait un quart de tour vers la droite : les cases de départ arrivent sur des cases de départ, sauf une. %1$@ arrive en %2$@, qui n'est pas donnée.", .cell(c), .cell(x))
        }
    }

    /// La règle des partenaires, si d était en x.
    private func partnersWith(_ p: [UInt8], _ clues: [UInt8], _ x: Int, _ d: UInt8) -> Beat {
        let other = (UInt8(1)...9).first { p[Int($0)] == d }!
        let cells = (0..<81).filter { clues[$0] == d }, others = other == d ? [] : (0..<81).filter { clues[$0] == other }
        return Beat(.look,
            Say("Essaie le %1$@ en %2$@. Un même chiffre arriverait alors toujours sur le même chiffre, son partenaire.", .digit(d), .cell(x)),
            other == d ? Say("Par exemple, chaque %1$@ arriverait sur un %1$@.", .digit(d)) : Say("Par exemple, chaque %1$@ arriverait sur un %2$@.", .digit(other), .digit(d)),
            paint: Paint(cells: cells, otherCells: others, on: [CandidateRef(cell: x, digit: d)]))
    }

    /// Pourquoi la solution ne peut pas être symétrique, ou `nil` si rien ne le montre encore.
    private func impossibleSymmetry(_ s: GridSymmetry, _ p: [UInt8], _ x: Int, _ d: UInt8) -> Beat? {
        let own = (UInt8(1)...9).filter { p[Int($0)] == $0 }, t = s.image
        let supposed = [CandidateRef(cell: x, digit: d)]
        if own.count != s.selfPaired {
            let paint = Paint(cells: s.fixed, otherCells: [x], excluded: supposed)
            if s.selfPaired == 1 {
                // Les autres chiffres vont par deux ou par quatre, et neuf est impair : `own` n'est jamais vide, il y en a donc trop.
                return Beat(.why,
                    Say("Ces chiffres iraient tous avec eux-mêmes : %1$@. Un tel chiffre occupe neuf cases, et chacune arrive sur une case qui contient le même chiffre.", .digits(own)),
                    Say("Ces cases vont donc par groupes de deux ou de quatre, sauf celle du centre. Neuf est impair : chacun de ces chiffres devrait être au centre, en %1$@. Il n'y a de place que pour un.", .cell(s.fixed[0])), paint: paint)
            }
            return Beat(.why, own.count == 1
                ? Say("Un seul chiffre irait avec lui-même, le %1$@. Or les cases de la diagonale ne bougent pas : chacune devrait contenir un tel chiffre. Il en faudrait trois différents dans chaque bloc que la diagonale traverse.", .digit(own[0]))
                : Say("Ces %1$@ chiffres iraient avec eux-mêmes : %2$@. Dans un bloc que la diagonale traverse, un tel chiffre placé hors d'elle y serait deux fois. Ils devraient donc tenir tous sur les trois cases de la diagonale, dans ce bloc : c'est trop.", .number(own.count), .digits(own)), paint: paint)
        }
        /// Les chiffres encore possibles dans une case ; les partenaires d'un ensemble de chiffres.
        func open(_ c: Int) -> UInt16 { values[c] != 0 ? Sudoku.bit(values[c]) : cand[c] }
        func partners(_ m: UInt16) -> UInt16 { Sudoku.digits(m).reduce(0) { $0 | Sudoku.bit(p[Int($1)]) } }
        // D'abord les cases fixes, puis une case remplie, puis deux cases vides : du plus simple au plus long à lire.
        let bad = (0..<81).filter { partners(open($0)) & open(t[$0]) == 0 }
        guard let c = bad.first(where: { t[$0] == $0 }) ?? bad.first(where: { values[$0] != 0 }) ?? bad.first else { return nil }
        let y = t[c], needed = Sudoku.digits(partners(open(c)))
        // Ni c ni y n'est x : c'est là que les départs et d se répondent.
        let paint = Paint(cells: [c], otherCells: c == y ? [x] : [y, x], off: refs(c == y ? [c] : [c, y], mask: Sudoku.allDigits), excluded: supposed, path: c == y ? [] : [c, y])
        let line = if c == y {
            values[c] != 0
                ? Say("Mais %1$@ ne bouge pas : son chiffre devrait aller avec lui-même. Elle contient le %2$@, qui irait avec le %3$@.", .cell(c), .digit(values[c]), .digit(needed[0]))
                : Say("Mais %1$@ ne bouge pas : son chiffre devrait aller avec lui-même. Aucun de ses candidats n'est dans ce cas : %2$@.", .cell(c), .digits(Sudoku.digits(cand[c])))
        } else if values[c] != 0 {
            Say("Mais %1$@ contient le %2$@, et arrive en %3$@. Cette case devrait donc contenir son partenaire, le %4$@ : il n'y est pas possible.", .cell(c), .digit(values[c]), .cell(y), .digit(needed[0]))
        } else {
            Say("Mais %1$@, dont les candidats sont %2$@, arrive en %3$@. Cette case devrait donc contenir le partenaire de l'un d'eux. Aucun n'y est possible : %4$@.", .cell(c), .digits(Sudoku.digits(cand[c])), .cell(y), .digits(needed))
        }
        return Beat(.why, line, paint: paint)
    }

    // MARK: - BUG inversé

    /// Deux chiffres a et b. C = un ensemble de places pour a et b, FERMÉ : chaque ligne, colonne et bloc contient dans C un a et
    /// un b, ou aucun des deux. C contient tous les a et b de départ. Certaines places sont déjà remplies ; les autres, une à
    /// trois cases vides avec chacune son chiffre, sont M. C a 14 cases au plus (il en faut 18 en tout).
    /// Conclusion : les cases de M ne prennent pas toutes leur chiffre. Leurs autres candidats sont des gardiens.
    ///
    /// Preuve. Sinon C serait juste. Dans la solution, chaque zone a un a et un b. Le reste, hors de C, a donc lui aussi un a et
    /// un b par zone, ou aucun. Échanger a et b dans ce reste laisse les mêmes chiffres dans chaque zone et ne touche aucun
    /// départ : ce serait une seconde solution.
    /// Un a ou un b trouvé pendant la partie, mais hors de C, ne gêne pas : il n'est pas un départ. On part donc des départs, et
    /// l'on n'ajoute que ce que la règle demande : une place déjà remplie si elle existe, sinon une case vide.
    /// Source : http://forum.enjoysudoku.com/the-reverse-bug-t4431.html
    func reverseBug() -> CoachStep? {
        guard uniqueness, let givens else { return nil }
        for limit in 1...3 { // le moins de cases vides d'abord
            for pair in combinations(Array(UInt8(1)...9), 2) {
                let a = pair[0], b = pair[1]
                let start = (0..<81).filter { givens[$0] == a || givens[$0] == b }
                guard !start.isEmpty, start.count + limit <= 14 else { continue }
                /// `at[u * 2]` : la zone u a déjà son a dans C ; `at[u * 2 + 1]` : son b.
                var at = [Bool](repeating: false, count: 54), chosen: [Int] = [], mine: [CandidateRef] = []
                func add(_ x: Int, _ d: UInt8) { chosen.append(x); for u in Sudoku.unitsOfCell[x] { at[u * 2 + (d == a ? 0 : 1)] = true } }
                func fits(_ x: Int, _ d: UInt8) -> Bool { !chosen.contains(x) && Sudoku.unitsOfCell[x].allSatisfy { !at[$0 * 2 + (d == a ? 0 : 1)] } }
                for x in start { add(x, givens[x]) }
                func close() -> CoachStep? {
                    let kept = (at, chosen)
                    defer { (at, chosen) = kept }
                    var u = 0
                    while u < 27 {
                        guard at[u * 2] != at[u * 2 + 1] else { u += 1; continue }
                        guard chosen.count < 14 else { return nil }
                        let d = at[u * 2] ? b : a
                        if let x = Sudoku.units[u].first(where: { values[$0] == d }) {
                            guard fits(x, d) else { return nil }
                            add(x, d)
                            u = 0
                            continue
                        }
                        guard mine.count < limit else { return nil }
                        for x in inUnit(u, d).cells where fits(x, d) {
                            let before = (at, chosen)
                            add(x, d)
                            mine.append(CandidateRef(cell: x, digit: d))
                            if let step = close() { return step }
                            mine.removeLast()
                            (at, chosen) = before
                        }
                        return nil
                    }
                    return mine.count == limit ? reverseBugStep(a, b, chosen, mine) : nil
                }
                if let step = close() { return step }
            }
        }
        return nil
    }

    private func reverseBugStep(_ a: UInt8, _ b: UInt8, _ chosen: [Int], _ mine: [CandidateRef]) -> CoachStep? {
        guard let (g, more) = reverseResult(mine) else { return nil }
        let holes = mine.map(\.cell), filled = chosen.filter { !holes.contains($0) }.sorted()
        // Le reste : les cases dont aucune zone n'a déjà a et b dans le groupe.
        var rest = CellSet.all
        for x in chosen { for u in Sudoku.unitsOfCell[x] { rest = rest - CellSet.units[u] } }
        let found = rest.cells.filter { values[$0] == a || values[$0] == b }
        let add = switch mine.count {
        case 1: Say("Ajoute en pensée le %1$@ en %2$@.", .digit(mine[0].digit), .cell(holes[0]))
        case 2: Say("Ajoute en pensée le %1$@ en %2$@ et le %3$@ en %4$@.", .digit(mine[0].digit), .cell(holes[0]), .digit(mine[1].digit), .cell(holes[1]))
        default: Say("Ajoute en pensée le %1$@ en %2$@, le %3$@ en %4$@ et le %5$@ en %6$@.", .digit(mine[0].digit), .cell(holes[0]), .digit(mine[1].digit), .cell(holes[1]), .digit(mine[2].digit), .cell(holes[2]))
        }
        let base = Paint(cells: filled, otherCells: holes, on: mine)
        var why = [Say("Si c'était juste, les autres %1$@ et %2$@ de la solution suivraient la même règle : un de chaque par ligne, colonne ou bloc, ou aucun.", .digit(a), .digit(b)),
                   Say("On pourrait donc échanger tous ces autres %1$@ et %2$@ : chaque ligne, colonne et bloc garderait les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible.", .digit(a), .digit(b))]
        if !found.isEmpty { why.append(Say("Dans ces autres cases, tu as déjà rempli %1$@. Ce ne sont pas des chiffres de départ : rien n'empêche de les échanger aussi.", .cells(found))) }
        let beats = [
            Beat(.look, Say("Regarde seulement les %1$@ et les %2$@ de ces cases : %3$@. Tous ceux de départ y sont.", .digit(a), .digit(b), .cells(filled)), add, paint: base),
            Beat(.look, Say("Compte : chaque ligne, chaque colonne et chaque bloc contient alors un %1$@ et un %2$@ de ce groupe, ou aucun des deux.", .digit(a), .digit(b)), paint: base),
            Beat(role: .why, lines: why, paint: Paint(cells: filled + holes, otherCells: found, on: refs(rest & places[Int(a)], a), off: refs(rest & places[Int(b)], b), faded: mine)),
        ]
        return CoachStep(.reverseBug, eliminations: g.eliminations, beats: beats + more, overview: Paint(units: g.units, cells: filled, otherCells: holes + g.otherCells, off: guards(mine)))
    }

    private func guards(_ mine: [CandidateRef]) -> [CandidateRef] { mine.flatMap { refs([$0.cell], mask: ~Sudoku.bit($0.digit)) } }

    /// Ces candidats ne sont pas tous vrais. Une seule case : son chiffre est faux. Sinon, règles des gardiens, avec un seul
    /// chiffre gardé par case (`guardianResult(_:keep:)`) : exclusion commune, puis ensemble nu. Le chiffre enfermé (type 4) ne
    /// peut pas sortir : deux cases d'une même zone n'ont jamais ici le même chiffre gardé.
    /// Enfin une paire à distance : tous les gardiens sont p ou q, et une case y, qui n'a que p et q, voit toutes les cases
    /// gardiennes. Une case z les voit toutes, et y aussi. Un gardien au moins est vrai : si c'est p, z le voit, et y vaut q, que
    /// z voit aussi ; de même si c'est q. z ne vaut donc ni p ni q. (Le retrait publié de RW, post31938, est de cette forme.)
    private func reverseResult(_ mine: [CandidateRef]) -> (GuardianResult, [Beat])? {
        let cells = mine.map(\.cell), extra = guards(mine)
        if mine.count == 1 {
            let g = GuardianResult(type: 1, eliminations: mine, why: [])
            return (g, [Beat(.why, Say("Le %1$@ en %2$@ est donc faux.", .digit(mine[0].digit), .cell(cells[0])), paint: Paint(otherCells: cells, excluded: mine))])
        }
        guard let g = guardianResult(cells, keep: { x in mine.first { $0.cell == x }.map { Sudoku.bit($0.digit) } ?? 0 }) ?? distantPair(extra) else { return nil }
        return (g, g.why.enumerated().map { i, line in
            var p = Paint(units: g.units, cells: g.otherCells, otherCells: cells, off: extra)
            if g.type == 2, g.why.count > 1 { p.excluded = [g.eliminations[i]] } else if i == g.why.count - 1 { p.excluded = g.eliminations }
            p.off.removeAll { p.excluded.contains($0) }
            return Beat(.why, line, paint: p)
        })
    }

    private func distantPair(_ extra: [CandidateRef]) -> GuardianResult? {
        let mask = extra.reduce(UInt16(0)) { $0 | Sudoku.bit($1.digit) }, roof = CellSet(extra.map(\.cell)), digits = Sudoku.digits(mask)
        guard digits.count == 2 else { return nil }
        for y in bivalue where cand[y] == mask && roof.isSubset(of: CellSet.peers[y]) {
            let elim = refs((empty & roof.seenByAll & CellSet.peers[y]).cells, mask: mask)
            guard !elim.isEmpty else { continue }
            return GuardianResult(type: 3, eliminations: elim, why: [
                Say("Au moins une des cases %1$@ prend donc un candidat en plus, le %2$@ ou le %3$@.", .cells(roof.cells), .digit(digits[0]), .digit(digits[1])),
                Say("%1$@ n'a que ces deux chiffres et voit toutes ces cases : elle prend l'autre. Une case qui voit %1$@ et toutes ces cases ne peut donc avoir ni le %2$@ ni le %3$@.", .cell(y), .digit(digits[0]), .digit(digits[1])),
            ], otherCells: [y])
        }
        return nil
    }

    // MARK: - BUG inversé léger

    /// Deux lignes (ou deux colonnes) d'une même bande. C = des places dans ces deux rangées, avec leur chiffre : tous leurs
    /// départs, d'autres cases déjà remplies, et une ou deux cases vides M avec chacune un candidat. Règle : une colonne a ses
    /// deux cases dans C ou aucune, et les deux rangées ont dans C les mêmes chiffres. Il reste au moins deux colonnes libres.
    /// Conclusion : les cases de M ne prennent pas toutes leur chiffre.
    ///
    /// Preuve. Sinon, dans les colonnes libres, les deux rangées ont exactement les mêmes chiffres à placer. Échanger les deux
    /// cases de chacune de ces colonnes garde les chiffres de chaque rangée ; ceux de la colonne et du bloc aussi, puisque les
    /// deux cases sont dans la même colonne et le même bloc. Aucun départ ne bouge : seconde solution.
    /// Source : http://sudopedia.enjoysudoku.com/Reverse_BUG_Lite.html
    func reverseBugLite() -> CoachStep? {
        guard uniqueness, let givens else { return nil }
        for limit in 1...2 {
            for start in [0, 9] { // lignes, puis colonnes
                for band in 0..<3 {
                    for pair in [[0, 1], [0, 2], [1, 2]] {
                        if let step = reverseBugLite(pair.map { start + band * 3 + $0 }, limit, givens) { return step }
                    }
                }
            }
        }
        return nil
    }

    private func reverseBugLite(_ units: [Int], _ limit: Int, _ givens: Grid) -> CoachStep? {
        let lines = units.map { Sudoku.units[$0] }
        /// Le chiffre de C à chaque place : `at[rangée][colonne]`, 0 si la place est libre.
        var at = lines.map { $0.map { givens[$0] } }, mine: [CandidateRef] = []
        func close() -> CoachStep? {
            let kept = at
            defer { at = kept }
            search: while true {
                let sets = at.map { $0.reduce(UInt16(0)) { $1 == 0 ? $0 : $0 | Sudoku.bit($1) } }
                for k in 0..<2 {
                    // Une colonne à moitié prise.
                    for i in 0..<9 where at[k][i] != 0 && at[1 - k][i] == 0 {
                        let x = lines[1 - k][i]
                        if values[x] == 0 { return branch(Sudoku.digits(cand[x] & ~sets[1 - k]).map { (1 - k, i, $0) }) }
                        at[1 - k][i] = values[x]
                        continue search
                    }
                }
                for k in 0..<2 {
                    // Un chiffre pris dans une seule rangée.
                    guard let d = Sudoku.digits(sets[k] & ~sets[1 - k]).first else { continue }
                    if let i = (0..<9).first(where: { values[lines[1 - k][$0]] == d }) {
                        guard at[1 - k][i] == 0 else { return nil }
                        at[1 - k][i] = d
                        continue search
                    }
                    return branch((0..<9).filter { at[1 - k][$0] == 0 && cand[lines[1 - k][$0]] & Sudoku.bit(d) != 0 }.map { (1 - k, $0, d) })
                }
                break
            }
            guard mine.count == limit, at[0].filter({ $0 == 0 }).count >= 2 else { return nil }
            return reverseBugLiteStep(units, lines, at, mine)
        }
        func branch(_ options: [(Int, Int, UInt8)]) -> CoachStep? {
            guard mine.count < limit else { return nil }
            for (k, i, d) in options {
                let x = lines[k][i]
                // Deux cases qui se voient n'ont jamais le même chiffre : ce cas est déjà impossible, sans parler d'échange.
                guard mine.allSatisfy({ $0.digit != d || !Sudoku.sees($0.cell, x) }) else { continue }
                at[k][i] = d
                mine.append(CandidateRef(cell: x, digit: d))
                if let step = close() { return step }
                mine.removeLast()
                at[k][i] = 0
            }
            return nil
        }
        return close()
    }

    private func reverseBugLiteStep(_ units: [Int], _ lines: [[Int]], _ at: [[UInt8]], _ mine: [CandidateRef]) -> CoachStep? {
        guard let (g, more) = reverseResult(mine) else { return nil }
        let holes = mine.map(\.cell), used = (0..<9).filter { at[0][$0] != 0 }, free = (0..<9).filter { at[0][$0] == 0 }
        let filled = lines.flatMap { l in used.map { l[$0] } }.filter { !holes.contains($0) }
        let digits = at[0].filter { $0 != 0 }.sorted(), top = free.map { lines[0][$0] }, bottom = free.map { lines[1][$0] }
        let found = (top + bottom).filter { values[$0] != 0 }
        let base = Paint(units: units, cells: filled, otherCells: holes, on: mine)
        let add = mine.count == 1
            ? Say("Ajoute en pensée le %1$@ en %2$@.", .digit(mine[0].digit), .cell(holes[0]))
            : Say("Ajoute en pensée le %1$@ en %2$@ et le %3$@ en %4$@.", .digit(mine[0].digit), .cell(holes[0]), .digit(mine[1].digit), .cell(holes[1]))
        let same = digits.count == 1
            ? Say("Les deux cases sont alors l'une en face de l'autre, avec le même chiffre, le %1$@.", .digit(digits[0]))
            : Say("Ces cases vont alors deux par deux, l'une en face de l'autre. Et, dans ces cases, %1$@ ont les mêmes chiffres : %2$@.", .units(units), .digits(digits))
        var why = [Say("Si c'était juste, il resterait les mêmes chiffres à placer de chaque côté : dans %1$@, et en face dans %2$@.", .cells(top), .cells(bottom)),
                   Say("On pourrait donc échanger chaque case avec celle d'en face, qui est dans le même bloc : chaque ligne, colonne et bloc garderait les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible.")]
        if !found.isEmpty { why.append(Say("Dans ces autres cases, tu as déjà rempli %1$@. Ce ne sont pas des chiffres de départ : rien n'empêche de les échanger aussi.", .cells(found))) }
        let beats = [
            Beat(.look, Say("Compare %1$@, qui traversent les mêmes blocs. Regarde ces cases déjà remplies : %2$@. Tous les chiffres de départ de ces deux alignements y sont.", .units(units), .cells(filled)), add, paint: base),
            Beat(.look, same, paint: base),
            Beat(role: .why, lines: why, paint: Paint(cells: top, otherCells: bottom, on: refs(top, mask: Sudoku.allDigits), off: refs(bottom, mask: Sudoku.allDigits), faded: mine)),
        ]
        return CoachStep(.reverseBugLite, eliminations: g.eliminations, beats: beats + more, overview: Paint(units: units, cells: filled, otherCells: holes + g.otherCells, off: guards(mine)))
    }

    // MARK: - Deux indices dans une bande

    /// Une bande (trois lignes ou trois colonnes) n'a que deux départs, x et y, différents, dans deux rangées et deux blocs. Dans la
    /// troisième rangée, la case en face de x vaut y, et la case en face de y vaut x.
    ///
    /// Preuve, par énumération complète (`SymetrieTests.everyBandWithTwoClues`). Le reste de la grille ne voit de la bande que ce
    /// que contiennent ses colonnes. Changer l'ordre des trois chiffres dans une colonne garde la colonne et le bloc. Si les
    /// trois rangées gardent aussi les neuf chiffres, sans bouger x ni y, c'est une seconde solution. On essaie toutes les
    /// bandes remplies : 2 177 280 pour x et y donnés, à l'échange des sept autres noms près. 24 seulement n'admettent aucun
    /// autre rangement, et toutes ont y et x aux deux cases dites. Par échange de rangées, de blocs, de colonnes d'un bloc et de
    /// chiffres, une seule place de x et y suffit au calcul.
    /// Source : http://sudopedia.enjoysudoku.com/Uniqueness_Clue_Cover.html (les cas à trois indices ne sont pas codés).
    func clueCover() -> CoachStep? {
        guard uniqueness, let givens else { return nil }
        for start in stride(from: 0, to: 18, by: 3) {
            let units = [start, start + 1, start + 2], lines = units.map { Sudoku.units[$0] }
            let clues = (0..<27).filter { givens[lines[$0 / 9][$0 % 9]] != 0 }
            guard clues.count == 2 else { continue }
            let i = clues[0], j = clues[1], one = lines[i / 9][i % 9], two = lines[j / 9][j % 9], x = givens[one], y = givens[two]
            guard x != y, i / 9 != j / 9, i % 9 / 3 != j % 9 / 3 else { continue }
            let third = 3 - i / 9 - j / 9
            let goal = [Placement(cell: lines[third][i % 9], digit: y), Placement(cell: lines[third][j % 9], digit: x)]
            let todo = goal.filter { values[$0.cell] == 0 }
            guard !todo.isEmpty, goal.allSatisfy({ values[$0.cell] == $0.digit || cand[$0.cell] & Sudoku.bit($0.digit) != 0 }) else { continue }
            let own = units[third], column = lines.map { $0[i % 9] } // trois cases en travers, celle du premier indice comprise
            func opposite(_ from: Int, _ clue: UInt8, _ to: Placement) -> Beat {
                Beat(.why, Say("La case en face du %1$@ de %2$@ est %3$@ : elle contient toujours le %4$@.", .digit(clue), .cell(from), .cell(to.cell), .digit(to.digit)),
                     paint: Paint(units: [own], cells: [from], otherCells: [to.cell], on: refs([to.cell], mask: Sudoku.bit(to.digit)), path: [from, to.cell]))
            }
            let beats = [
                Beat(.look, Say("Dans %1$@, il n'y a que deux chiffres de départ : le %2$@ en %3$@ et le %4$@ en %5$@. Ils n'ont ni la même ligne, ni la même colonne, ni le même bloc.", .units(units), .digit(x), .cell(one), .digit(y), .cell(two)),
                     paint: Paint(units: units, cells: [one, two])),
                Beat(.why, Say("Prends les trois cases %1$@. Elles sont alignées, dans le même bloc. Si tu changes leur ordre, le reste de la grille ne voit aucune différence.", .cells(column)),
                     paint: Paint(units: units, cells: column)),
                Beat(.why, Say("Si on pouvait changer l'ordre dans plusieurs groupes de ce genre, sans bouger les deux chiffres de départ et sans répéter un chiffre dans %1$@, la grille aurait deux solutions. Or elle n'en a qu'une.", .units(units)),
                     paint: Paint(units: units, cells: [one, two])),
                Beat(.why, Say("Un ordinateur a essayé toutes les façons de remplir ces 27 cases. Presque toutes peuvent être réordonnées ainsi. Celles qui ne le peuvent pas ont deux points communs, dans %1$@, où aucun chiffre n'est donné. Les voici.", .unit(own)),
                     paint: Paint(units: [own], cells: [one, two])),
                opposite(one, x, goal[0]), opposite(two, y, goal[1]),
            ]
            return CoachStep(.clueCover, placements: todo, beats: beats, overview: Paint(units: units, cells: [one, two], otherCells: goal.map(\.cell)))
        }
        return nil
    }
}

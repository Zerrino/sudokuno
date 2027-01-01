package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.CandidateRef
import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.Placement
import com.alexafer.sudokuno.kit.Sudoku
import com.alexafer.sudokuno.kit.coach.Beat.Role.LOOK
import com.alexafer.sudokuno.kit.coach.Beat.Role.WHY
import com.alexafer.sudokuno.kit.coach.Say.Arg.Cell
import com.alexafer.sudokuno.kit.coach.Say.Arg.Cells
import com.alexafer.sudokuno.kit.coach.Say.Arg.Count
import com.alexafer.sudokuno.kit.coach.Say.Arg.Digit
import com.alexafer.sudokuno.kit.coach.Say.Arg.Digits
import com.alexafer.sudokuno.kit.coach.Say.Arg.Zone
import com.alexafer.sudokuno.kit.coach.Say.Arg.Zones

/*
 * Lot Symetrie, traduction de Coach/Patterns/Symetrie.swift : symétrie de Gurth, symétrie impossible, BUG inversé, BUG inversé
 * léger, deux indices dans une bande.
 *
 * Ces techniques raisonnent sur les chiffres de DÉPART. `givens` à `null` : elles ne concluent rien. Un chiffre posé pendant la
 * partie n'est jamais compté comme un départ. Toutes supposent une solution unique.
 */

/**
 * Un mouvement de la grille qui envoie chaque ligne, colonne et bloc sur une ligne, une colonne ou un bloc.
 *
 * Ces quatre-là seulement : le joueur les voit d'un coup d'œil. Le quart de tour vers la gauche est l'inverse de celui vers la
 * droite : les mêmes départs conviennent aux deux. Le miroir gauche-droite (ou haut-bas) ne sert à rien : dans une ligne, deux
 * cases qui se répondent portent deux chiffres différents, donc un chiffre qui va avec lui-même ne peut être que dans la
 * colonne du milieu ; or cette colonne ne bouge pas et contient les neuf chiffres : aucun chiffre ne changerait, et deux
 * cases d'une ligne porteraient le même. Aucune grille remplie n'a donc cette symétrie.
 */
internal enum class GridSymmetry(
    /** Combien de chiffres vont avec eux-mêmes dans une solution symétrique (preuve : `gurthSymmetry`). */
    val selfPaired: Int,
    move: (r: Int, c: Int) -> Int,
) {
    HALF_TURN(1, { r, c -> (8 - r) * 9 + 8 - c }),
    DIAGONAL(3, { r, c -> c * 9 + r }),
    ANTIDIAGONAL(3, { r, c -> (8 - c) * 9 + 8 - r }),
    QUARTER_TURN(1, { r, c -> c * 9 + 8 - r });

    /** `image[c]` : la case où arrive le contenu de la case c. */
    val image: IntArray = IntArray(81) { move(it / 9, it % 9) }

    /** Les cases qui ne bougent pas : le centre, ou les neuf cases d'une diagonale. */
    val fixed: List<Int> = (0 until 81).filter { image[it] == it }

    /**
     * Le chiffre qui va avec chaque chiffre (indice 0 inutilisé), si ces indices sont symétriques : une case et son image sont
     * toutes deux remplies ou toutes deux vides, et un même chiffre va toujours avec le même chiffre. Deux chiffres différents
     * vont alors avec deux chiffres différents : en répétant le mouvement (deux ou quatre fois), on revient au départ, donc on
     * retrouve chaque chiffre à partir de son partenaire. Un seul chiffre peut manquer aux indices : les partenaires des huit
     * autres sont ces huit autres (ce sont les mêmes cases), il va donc avec lui-même. Deux chiffres absents : `null`, on ne
     * sait rien.
     */
    fun partners(clues: IntArray): IntArray? {
        val to = IntArray(10)
        for (c in 0 until 81) {
            val v = clues[c]
            if (v == 0) continue
            val w = clues[image[c]]
            if (w == 0 || (to[v] != 0 && to[v] != w)) return null
            to[v] = w
        }
        val absent = (1..9).filter { to[it] == 0 }
        if (absent.size > 1) return null
        for (d in absent) to[d] = d
        return to
    }
}

// --- Symétrie de Gurth ---

/**
 * Les départs sont symétriques : un mouvement s de la grille et un échange p des chiffres (chacun a un seul partenaire)
 * laissent l'ensemble des départs exactement le même : départ(s(c)) = p(départ(c)) pour toute case c.
 *
 * Preuve. Prends la solution S. Déplace chaque chiffre par s, et remplace-le par son partenaire. Comme s envoie chaque zone
 * sur une zone et que p est une bijection, chaque zone a encore les neuf chiffres. Les départs sont restés les mêmes : le
 * résultat est une solution, donc c'est S. Ainsi S(s(c)) = p(S(c)) pour toute case. On en tire :
 * 1. case fixe, s(c) = c : S(c) = p(S(c)). Elle ne prend qu'un chiffre qui va avec lui-même ;
 * 2. d posé en c : p(d) en s(c) ;
 * 3. d impossible en c : p(d) impossible en s(c).
 *
 * Combien de chiffres vont avec eux-mêmes (vérifié, et utile à `antiGurth`) :
 * - demi-tour, quart de tour : un seul. Un tel chiffre a neuf places, que le mouvement range par deux (demi-tour) ou par
 *   quatre (quart de tour), sauf au centre. Neuf est impair : il est au centre. Il y en a donc au plus un ; et comme les
 *   autres chiffres vont par deux ou par quatre, neuf chiffres en laissent au moins un ;
 * - diagonale : trois. Dans un bloc qu'elle traverse, un tel chiffre placé hors d'elle aurait son image dans le même bloc :
 *   il y serait deux fois. Il est donc sur l'une des trois cases de la diagonale, qui ne prennent que de tels chiffres.
 * Sur la diagonale, les six autres cases de ces blocs perdent donc ces trois chiffres : le triplet verrouillé le dit déjà.
 *
 * Si les départs sont symétriques, tout ce qu'on déduit d'eux sans choisir l'est aussi : le premier gain vient des cases fixes.
 * Source : https://www.sudokuwiki.org/Gurths_Theorem ; preuve : http://forum.enjoysudoku.com/the-riddle-of-sho-t4392-15.html
 */
internal fun CoachBoard.gurthSymmetry(): CoachStep? {
    if (!uniqueness || givens == null) return null
    for (s in GridSymmetry.entries) {
        val p = s.partners(givens.cells) ?: continue
        val own = (1..9).filter { p[it] == it }
        if (own.size != s.selfPaired) continue
        val step = fixedCells(s, p, own) ?: mirroredDigit(s, p) ?: mirroredElimination(s, p)
        if (step != null) return step
    }
    return null
}

private fun CoachBoard.fixedCells(s: GridSymmetry, p: IntArray, own: List<Int>): CoachStep? {
    val mask = own.fold(0) { acc, d -> acc or Sudoku.bit(d) }
    val open = s.fixed.filter { values[it] == 0 }
    val first = open.firstOrNull() ?: return null
    val elim = refs(open, mask.inv())
    if (s.selfPaired == 1) {
        // Au centre, il ne reste qu'un chiffre : on le pose.
        if (cand[first] and mask == 0) return null
        return CoachStep(Tactic.GURTH_SYMMETRY, placements = listOf(Placement(first, own[0])), beats = symmetryBeats(s, p, own) +
            Beat(WHY, Say("La case du centre, %1\$@, ne bouge pas. Son chiffre va donc avec lui-même : c'est le %2\$@.", Cell(first), Digit(own[0])),
                paint = Paint(cells = listOf(first), on = refs(listOf(first), mask), excluded = elim)),
            overview = symmetryPaint(s))
    }
    if (elim.isEmpty()) return null
    return CoachStep(Tactic.GURTH_SYMMETRY, eliminations = elim, beats = symmetryBeats(s, p, own) +
        Beat(WHY, Say("Les cases de cette diagonale ne bougent pas : %1\$@. Le chiffre de chacune va donc avec lui-même : c'est %2\$@, %3\$@ ou %4\$@.", Cells(s.fixed), Digit(own[0]), Digit(own[1]), Digit(own[2])),
            paint = Paint(cells = s.fixed, on = refs(open, mask), excluded = elim)),
        overview = symmetryPaint(s))
}

/** Un chiffre trouvé d'un côté : son partenaire dans la case qui lui répond. */
private fun CoachBoard.mirroredDigit(s: GridSymmetry, p: IntArray): CoachStep? {
    val t = s.image
    for (c in 0 until 81) {
        if (values[c] == 0 || values[t[c]] != 0) continue
        val d = p[values[c]]
        val x = t[c]
        if (cand[x] and Sudoku.bit(d) == 0) return null
        return CoachStep(Tactic.GURTH_SYMMETRY, placements = listOf(Placement(x, d)), beats = symmetryBeats(s, p, emptyList()) +
            Beat(WHY, Say("%1\$@ contient le %2\$@. La case qui lui répond est %3\$@ : elle contient donc le partenaire du %2\$@, le %4\$@.", Cell(c), Digit(values[c]), Cell(x), Digit(d)),
                paint = Paint(cells = listOf(c), otherCells = listOf(x), on = refs(listOf(x), Sudoku.bit(d)), path = listOf(c, x))),
            overview = symmetryPaint(s))
    }
    return null
}

/** Un chiffre impossible d'un côté : son partenaire l'est dans la case qui lui répond. Un chiffre à la fois. */
private fun CoachBoard.mirroredElimination(s: GridSymmetry, p: IntArray): CoachStep? {
    val t = s.image
    for (d in 1..9) {
        val e = p[d]
        val from = empty.cells.filter { cand[it] and Sudoku.bit(d) == 0 && t[it] != it && cand[t[it]] and Sudoku.bit(e) != 0 }
        val first = from.firstOrNull() ?: continue
        val to = from.map { t[it] }
        val elim = refs(to, Sudoku.bit(e))
        val why = if (from.size == 1) {
            Say("Le %1\$@ est impossible en %2\$@. La case qui lui répond est %3\$@ : le partenaire du %1\$@, le %4\$@, y est donc impossible aussi.", Digit(d), Cell(first), Cell(to[0]), Digit(e))
        } else {
            Say("Le %1\$@ est impossible en %2\$@. Les cases qui leur répondent sont, dans le même ordre, %3\$@ : le partenaire du %1\$@, le %4\$@, y est donc impossible aussi.", Digit(d), Cells(from), Cells(to), Digit(e))
        }
        return CoachStep(Tactic.GURTH_SYMMETRY, eliminations = elim, beats = symmetryBeats(s, p, emptyList()) +
            Beat(WHY, why, paint = Paint(cells = from, otherCells = to.filter { it !in from }, excluded = elim, path = if (from.size == 1) listOf(first, to[0]) else emptyList())),
            overview = symmetryPaint(s))
    }
    return null
}

/** Les départs d'un côté dans une couleur, ceux qui leur répondent dans l'autre. `adding` : une case ajoutée aux départs. */
private fun CoachBoard.symmetryPaint(s: GridSymmetry, adding: Int = -1): Paint {
    val t = s.image
    val clues = (0 until 81).filter { givens!![it] != 0 || it == adding }
    val (one, other) = clues.partition { if (s == GridSymmetry.QUARTER_TURN) it < t[t[it]] else it <= t[it] }
    return Paint(cells = one, otherCells = other)
}

/**
 * Le mouvement, les partenaires, puis la raison pour laquelle la solution suit la même règle. `own` : les chiffres qui
 * vont avec eux-mêmes, quand la conclusion s'en sert.
 */
private fun CoachBoard.symmetryBeats(s: GridSymmetry, p: IntArray, own: List<Int>): List<Beat> {
    val g = givens!!
    val t = s.image
    // L'exemple montré : le premier départ qui change de case et de chiffre. Il existe : trois paires de chiffres au moins.
    val c = (0 until 81).first { g[it] != 0 && t[it] != it && g[t[it]] != g[it] }
    return listOf(
        Beat(LOOK, moveLine(s, c), paint = movePaint(s, c)),
        partnerBeat(s, p, own, c),
        Beat(WHY,
            Say("Imagine la grille entièrement remplie. Fais-lui faire ce mouvement, puis remplace chaque chiffre par son partenaire : elle reste juste, et ses chiffres de départ sont les mêmes."),
            Say("Ce serait donc une solution. Comme il n'y en a qu'une, c'est la même grille : la règle des partenaires vaut pour toutes les cases, pas seulement pour celles de départ."),
            paint = symmetryPaint(s)),
    )
}

/** Les départs, et le trajet d'une case. */
private fun CoachBoard.movePaint(s: GridSymmetry, c: Int): Paint {
    val t = s.image
    return symmetryPaint(s).copy(path = if (s == GridSymmetry.QUARTER_TURN) listOf(c, t[c], t[t[c]], t[t[t[c]]], c) else listOf(c, t[c]))
}

private fun moveLine(s: GridSymmetry, c: Int): Say {
    val x = s.image[c]
    return when (s) {
        GridSymmetry.HALF_TURN -> Say("Regarde seulement les chiffres de départ. Imagine que la grille fait un demi-tour autour de son centre : les cases de départ arrivent toutes sur des cases de départ. Par exemple, %1\$@ arrive en %2\$@.", Cell(c), Cell(x))
        GridSymmetry.DIAGONAL -> Say("Regarde seulement les chiffres de départ. Imagine que la grille se plie le long de la diagonale qui va du coin en haut à gauche au coin en bas à droite : les cases de départ arrivent toutes sur des cases de départ. Par exemple, %1\$@ arrive en %2\$@.", Cell(c), Cell(x))
        GridSymmetry.ANTIDIAGONAL -> Say("Regarde seulement les chiffres de départ. Imagine que la grille se plie le long de la diagonale qui va du coin en haut à droite au coin en bas à gauche : les cases de départ arrivent toutes sur des cases de départ. Par exemple, %1\$@ arrive en %2\$@.", Cell(c), Cell(x))
        GridSymmetry.QUARTER_TURN -> Say("Regarde seulement les chiffres de départ. Imagine que la grille fait un quart de tour vers la droite : les cases de départ arrivent toutes sur des cases de départ. Par exemple, %1\$@ arrive en %2\$@.", Cell(c), Cell(x))
    }
}

/** Quel chiffre va avec quel chiffre. L'image montre un chiffre de départ et son partenaire. */
private fun CoachBoard.partnerBeat(s: GridSymmetry, p: IntArray, own: List<Int>, example: Int): Beat {
    val g = givens!!.cells
    val a = g[example]
    val b = p[a]
    val lines = arrayListOf(Say("Un même chiffre arrive toujours sur le même chiffre, son partenaire. Par exemple, chaque %1\$@ arrive sur un %2\$@.", Digit(a), Digit(b)))
    if (s == GridSymmetry.QUARTER_TURN) {
        var seen = 0
        for (d in 1..9) {
            if (p[d] == d || seen and Sudoku.bit(d) != 0) continue
            val e = p[d]
            val f = p[e]
            val h = p[f]
            seen = seen or Sudoku.bit(d) or Sudoku.bit(e) or Sudoku.bit(f) or Sudoku.bit(h)
            lines.add(Say("Le %1\$@ devient %2\$@, le %2\$@ devient %3\$@, le %3\$@ devient %4\$@, et le %4\$@ redevient %1\$@.", Digit(d), Digit(e), Digit(f), Digit(h)))
        }
    } else {
        // Les paires, à la suite l'une de l'autre.
        val q = (1..9).filter { p[it] > it }.flatMap { listOf(Digit(it), Digit(p[it])) }
        if (q.size == 6) {
            lines.add(Say("Vont ensemble : le %1\$@ et le %2\$@, le %3\$@ et le %4\$@, le %5\$@ et le %6\$@.", q))
        } else {
            lines.add(Say("Vont ensemble : le %1\$@ et le %2\$@, le %3\$@ et le %4\$@.", q.subList(0, 4)))
            lines.add(Say("De même, le %1\$@ et le %2\$@, le %3\$@ et le %4\$@.", q.subList(4, 8)))
        }
    }
    if (own.isNotEmpty()) {
        lines.add(
            if (own.size == 1) Say("Le %1\$@ va avec lui-même.", Digit(own[0]))
            else Say("Chacun de ces chiffres va avec lui-même : %1\$@.", Digits(own)))
        val missing = own.firstOrNull { it !in g }
        if (missing != null) {
            lines.add(Say("Le %1\$@ n'est pas donné au départ, mais les huit autres chiffres ont déjà leur partenaire : il ne reste que lui-même.", Digit(missing)))
        }
    }
    return Beat(LOOK, lines, Paint(cells = (0 until 81).filter { g[it] == a }, otherCells = (0 until 81).filter { g[it] == b }))
}

// --- Symétrie impossible ---

/**
 * Une seule case x empêche les départs d'être symétriques : elle n'est pas un départ, alors qu'une case qui lui répond en est
 * un. Avec d en x, les départs et d seraient symétriques (même sens que ci-dessus).
 *
 * Preuve. Suppose d vrai en x. La grille « départs plus d » a la même solution unique S. Elle est symétrique, donc, par la
 * preuve de `gurthSymmetry`, S(s(c)) = p(S(c)) pour toute case. C'est impossible, donc d est faux, dans chacun de ces cas :
 * 1. le nombre de chiffres qui vont avec eux-mêmes n'est pas celui qu'exige toute solution symétrique (1 ou 3, voir plus haut) ;
 * 2. il y a une case c dont aucun chiffre encore possible n'a son partenaire encore possible en s(c). Ces deux cases seules
 *    montrent que S n'est pas symétrique. Une case fixe est le cas c = s(c). Une case remplie compte pour son chiffre :
 *    qu'elle soit un départ ou non n'importe pas ici, puisqu'on compare S à elle-même.
 * Aucune autre raison n'est admise : une symétrie presque complète ne dit rien par elle-même.
 * Source : https://github.com/kyoyama-kazusa/Sudoku (« anti Gurth's symmetrical placement ») ; le cas 2 est plus général ici.
 */
internal fun CoachBoard.antiGurth(): CoachStep? {
    if (!uniqueness || givens == null) return null
    for (s in GridSymmetry.entries) {
        val t = s.image
        // Les cases à compléter : pas un départ, mais sur le trajet d'un départ.
        val x = (0 until 81).filter { c ->
            givens[c] == 0 && (givens[t[c]] != 0 || givens[t[t[c]]] != 0 || givens[t[t[t[c]]]] != 0)
        }.singleOrNull() ?: continue
        if (values[x] != 0) continue
        val c = t[t[t[x]]] // la case qui arrive en x
        for (d in Sudoku.digits(cand[x])) {
            val clues = givens.cells.copyOf()
            clues[x] = d
            val p = s.partners(clues) ?: continue
            val reason = impossibleSymmetry(s, p, x, d) ?: continue
            val elim = listOf(CandidateRef(x, d))
            val start = movePaint(s, c)
            val overview = symmetryPaint(s, adding = x)
            val beats = listOf(
                Beat(LOOK, almostLine(s, c, x), paint = start.copy(otherCells = start.otherCells + x)),
                partnersWith(p, clues, x, d),
                Beat(WHY, Say("Si le %1\$@ était juste en %2\$@, la solution suivrait cette règle partout. Sinon, faire ce mouvement puis remplacer chaque chiffre par son partenaire donnerait une autre solution. Or il n'y en a qu'une.", Digit(d), Cell(x)), paint = overview.copy(on = elim)),
                reason,
            )
            return CoachStep(Tactic.ANTI_GURTH, eliminations = elim, beats = beats, overview = overview)
        }
    }
    return null
}

private fun almostLine(s: GridSymmetry, c: Int, x: Int): Say = when (s) {
    GridSymmetry.HALF_TURN -> Say("Regarde seulement les chiffres de départ. Imagine que la grille fait un demi-tour autour de son centre : les cases de départ arrivent sur des cases de départ, sauf une. %1\$@ arrive en %2\$@, qui n'est pas donnée.", Cell(c), Cell(x))
    GridSymmetry.DIAGONAL -> Say("Regarde seulement les chiffres de départ. Imagine que la grille se plie le long de la diagonale qui va du coin en haut à gauche au coin en bas à droite : les cases de départ arrivent sur des cases de départ, sauf une. %1\$@ arrive en %2\$@, qui n'est pas donnée.", Cell(c), Cell(x))
    GridSymmetry.ANTIDIAGONAL -> Say("Regarde seulement les chiffres de départ. Imagine que la grille se plie le long de la diagonale qui va du coin en haut à droite au coin en bas à gauche : les cases de départ arrivent sur des cases de départ, sauf une. %1\$@ arrive en %2\$@, qui n'est pas donnée.", Cell(c), Cell(x))
    GridSymmetry.QUARTER_TURN -> Say("Regarde seulement les chiffres de départ. Imagine que la grille fait un quart de tour vers la droite : les cases de départ arrivent sur des cases de départ, sauf une. %1\$@ arrive en %2\$@, qui n'est pas donnée.", Cell(c), Cell(x))
}

/** La règle des partenaires, si d était en x. */
private fun partnersWith(p: IntArray, clues: IntArray, x: Int, d: Int): Beat {
    val other = (1..9).first { p[it] == d }
    return Beat(LOOK,
        Say("Essaie le %1\$@ en %2\$@. Un même chiffre arriverait alors toujours sur le même chiffre, son partenaire.", Digit(d), Cell(x)),
        if (other == d) Say("Par exemple, chaque %1\$@ arriverait sur un %1\$@.", Digit(d)) else Say("Par exemple, chaque %1\$@ arriverait sur un %2\$@.", Digit(other), Digit(d)),
        paint = Paint(
            cells = (0 until 81).filter { clues[it] == d },
            otherCells = if (other == d) emptyList() else (0 until 81).filter { clues[it] == other },
            on = listOf(CandidateRef(x, d))))
}

/** Pourquoi la solution ne peut pas être symétrique, ou `null` si rien ne le montre encore. */
private fun CoachBoard.impossibleSymmetry(s: GridSymmetry, p: IntArray, x: Int, d: Int): Beat? {
    val own = (1..9).filter { p[it] == it }
    val t = s.image
    val supposed = listOf(CandidateRef(x, d))
    if (own.size != s.selfPaired) {
        val paint = Paint(cells = s.fixed, otherCells = listOf(x), excluded = supposed)
        if (s.selfPaired == 1) {
            // Les autres chiffres vont par deux ou par quatre, et neuf est impair : `own` n'est jamais vide, il y en a donc trop.
            return Beat(WHY,
                Say("Ces chiffres iraient tous avec eux-mêmes : %1\$@. Un tel chiffre occupe neuf cases, et chacune arrive sur une case qui contient le même chiffre.", Digits(own)),
                Say("Ces cases vont donc par groupes de deux ou de quatre, sauf celle du centre. Neuf est impair : chacun de ces chiffres devrait être au centre, en %1\$@. Il n'y a de place que pour un.", Cell(s.fixed[0])), paint = paint)
        }
        return Beat(WHY,
            if (own.size == 1) Say("Un seul chiffre irait avec lui-même, le %1\$@. Or les cases de la diagonale ne bougent pas : chacune devrait contenir un tel chiffre. Il en faudrait trois différents dans chaque bloc que la diagonale traverse.", Digit(own[0]))
            else Say("Ces %1\$@ chiffres iraient avec eux-mêmes : %2\$@. Dans un bloc que la diagonale traverse, un tel chiffre placé hors d'elle y serait deux fois. Ils devraient donc tenir tous sur les trois cases de la diagonale, dans ce bloc : c'est trop.", Count(own.size), Digits(own)),
            paint = paint)
    }
    /** Les chiffres encore possibles dans une case ; les partenaires d'un ensemble de chiffres. */
    fun open(c: Int): Int = if (values[c] != 0) Sudoku.bit(values[c]) else cand[c]
    fun partners(m: Int): Int = Sudoku.digits(m).fold(0) { acc, e -> acc or Sudoku.bit(p[e]) }
    // D'abord les cases fixes, puis une case remplie, puis deux cases vides : du plus simple au plus long à lire.
    val bad = (0 until 81).filter { partners(open(it)) and open(t[it]) == 0 }
    val c = bad.firstOrNull { t[it] == it } ?: bad.firstOrNull { values[it] != 0 } ?: bad.firstOrNull() ?: return null
    val y = t[c]
    val needed = digitList(partners(open(c)))
    // Ni c ni y n'est x : c'est là que les départs et d se répondent.
    val paint = Paint(
        cells = listOf(c), otherCells = if (c == y) listOf(x) else listOf(y, x),
        off = refs(if (c == y) listOf(c) else listOf(c, y), Sudoku.ALL_DIGITS), excluded = supposed, path = if (c == y) emptyList() else listOf(c, y))
    val line = if (c == y) {
        if (values[c] != 0) Say("Mais %1\$@ ne bouge pas : son chiffre devrait aller avec lui-même. Elle contient le %2\$@, qui irait avec le %3\$@.", Cell(c), Digit(values[c]), Digit(needed[0]))
        else Say("Mais %1\$@ ne bouge pas : son chiffre devrait aller avec lui-même. Aucun de ses candidats n'est dans ce cas : %2\$@.", Cell(c), Digits(digitList(cand[c])))
    } else if (values[c] != 0) {
        Say("Mais %1\$@ contient le %2\$@, et arrive en %3\$@. Cette case devrait donc contenir son partenaire, le %4\$@ : il n'y est pas possible.", Cell(c), Digit(values[c]), Cell(y), Digit(needed[0]))
    } else {
        Say("Mais %1\$@, dont les candidats sont %2\$@, arrive en %3\$@. Cette case devrait donc contenir le partenaire de l'un d'eux. Aucun n'y est possible : %4\$@.", Cell(c), Digits(digitList(cand[c])), Cell(y), Digits(needed))
    }
    return Beat(WHY, line, paint = paint)
}

// --- BUG inversé ---

/**
 * Deux chiffres a et b. C = un ensemble de places pour a et b, FERMÉ : chaque ligne, colonne et bloc contient dans C un a et
 * un b, ou aucun des deux. C contient tous les a et b de départ. Certaines places sont déjà remplies ; les autres, une à
 * trois cases vides avec chacune son chiffre, sont M. C a 14 cases au plus (il en faut 18 en tout).
 * Conclusion : les cases de M ne prennent pas toutes leur chiffre. Leurs autres candidats sont des gardiens.
 *
 * Preuve. Sinon C serait juste. Dans la solution, chaque zone a un a et un b. Le reste, hors de C, a donc lui aussi un a et
 * un b par zone, ou aucun. Échanger a et b dans ce reste laisse les mêmes chiffres dans chaque zone et ne touche aucun
 * départ : ce serait une seconde solution.
 * Un a ou un b trouvé pendant la partie, mais hors de C, ne gêne pas : il n'est pas un départ. On part donc des départs, et
 * l'on n'ajoute que ce que la règle demande : une place déjà remplie si elle existe, sinon une case vide.
 * Source : http://forum.enjoysudoku.com/the-reverse-bug-t4431.html
 */
internal fun CoachBoard.reverseBug(): CoachStep? {
    if (!uniqueness || givens == null) return null
    for (limit in 1..3) { // le moins de cases vides d'abord
        for (a in 1..8) for (b in a + 1..9) {
            val start = (0 until 81).filter { givens[it] == a || givens[it] == b }
            if (start.isEmpty() || start.size + limit > LARGEST_REVERSE_BUG) continue
            val search = ReverseBugSearch(this, a, b, limit)
            for (x in start) search.add(x, givens[x])
            search.close()?.let { return it }
        }
    }
    return null
}

private const val LARGEST_REVERSE_BUG = 14

/** Un bit par zone de la case. */
private val unitBits = IntArray(81) { c -> Sudoku.unitsOfCell[c].fold(0) { acc, u -> acc or (1 shl u) } }

private class ReverseBugSearch(private val board: CoachBoard, private val a: Int, private val b: Int, private val limit: Int) {
    /** Les zones qui ont déjà leur a dans C ; leur b. */
    private var withA = 0
    private var withB = 0
    private val chosen = IntArray(LARGEST_REVERSE_BUG)
    private var size = 0
    private val mine = ArrayList<CandidateRef>()

    fun add(x: Int, d: Int) {
        chosen[size++] = x
        if (d == a) withA = withA or unitBits[x] else withB = withB or unitBits[x]
    }

    private fun fits(x: Int, d: Int): Boolean {
        for (i in 0 until size) if (chosen[i] == x) return false
        return unitBits[x] and (if (d == a) withA else withB) == 0
    }

    /** Ferme le groupe, puis remet tout en l'état. */
    fun close(): CoachStep? {
        val keptA = withA
        val keptB = withB
        val keptSize = size
        val step = extend()
        withA = keptA
        withB = keptB
        size = keptSize
        return step
    }

    private fun extend(): CoachStep? {
        while (withA != withB) {
            // La première zone qui n'a que l'un des deux chiffres.
            val u = Integer.numberOfTrailingZeros(withA xor withB)
            if (size >= LARGEST_REVERSE_BUG) return null
            val d = if (withA shr u and 1 != 0) b else a
            val x = Sudoku.units[u].firstOrNull { board.values[it] == d }
            if (x != null) {
                if (!fits(x, d)) return null
                add(x, d)
                continue
            }
            if (mine.size >= limit) return null
            board.inUnit(u, d).forEachCell { y ->
                if (fits(y, d)) {
                    val keptA = withA
                    val keptB = withB
                    add(y, d)
                    mine.add(CandidateRef(y, d))
                    close()?.let { return it }
                    mine.removeAt(mine.size - 1)
                    withA = keptA
                    withB = keptB
                    size--
                }
            }
            return null
        }
        return if (mine.size == limit) board.reverseBugStep(a, b, chosen.copyOf(size).asList(), mine.toList()) else null
    }
}

private fun CoachBoard.reverseBugStep(a: Int, b: Int, chosen: List<Int>, mine: List<CandidateRef>): CoachStep? {
    val (g, more) = reverseResult(mine) ?: return null
    val holes = mine.map { it.cell }
    val filled = chosen.filter { it !in holes }.sorted()
    // Le reste : les cases dont aucune zone n'a déjà a et b dans le groupe.
    var rest = CellSet.ALL
    for (x in chosen) for (u in Sudoku.unitsOfCell[x]) rest -= CellSet.units[u]
    val found = rest.cells.filter { values[it] == a || values[it] == b }
    val added = mine.flatMap { listOf(Digit(it.digit), Cell(it.cell)) }
    val add = when (mine.size) {
        1 -> Say("Ajoute en pensée le %1\$@ en %2\$@.", added)
        2 -> Say("Ajoute en pensée le %1\$@ en %2\$@ et le %3\$@ en %4\$@.", added)
        else -> Say("Ajoute en pensée le %1\$@ en %2\$@, le %3\$@ en %4\$@ et le %5\$@ en %6\$@.", added)
    }
    val base = Paint(cells = filled, otherCells = holes, on = mine)
    val why = arrayListOf(
        Say("Si c'était juste, les autres %1\$@ et %2\$@ de la solution suivraient la même règle : un de chaque par ligne, colonne ou bloc, ou aucun.", Digit(a), Digit(b)),
        Say("On pourrait donc échanger tous ces autres %1\$@ et %2\$@ : chaque ligne, colonne et bloc garderait les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible.", Digit(a), Digit(b)),
    )
    if (found.isNotEmpty()) why.add(alreadyFilled(found))
    val beats = listOf(
        Beat(LOOK, Say("Regarde seulement les %1\$@ et les %2\$@ de ces cases : %3\$@. Tous ceux de départ y sont.", Digit(a), Digit(b), Cells(filled)), add, paint = base),
        Beat(LOOK, Say("Compte : chaque ligne, chaque colonne et chaque bloc contient alors un %1\$@ et un %2\$@ de ce groupe, ou aucun des deux.", Digit(a), Digit(b)), paint = base),
        Beat(WHY, why, Paint(cells = filled + holes, otherCells = found, on = refs(rest and places[a], a), off = refs(rest and places[b], b), faded = mine)),
    )
    return CoachStep(Tactic.REVERSE_BUG, eliminations = g.eliminations, beats = beats + more,
        overview = Paint(units = g.units, cells = filled, otherCells = holes + g.otherCells, off = guards(mine)))
}

private fun alreadyFilled(found: List<Int>): Say =
    Say("Dans ces autres cases, tu as déjà rempli %1\$@. Ce ne sont pas des chiffres de départ : rien n'empêche de les échanger aussi.", Cells(found))

private fun CoachBoard.guards(mine: List<CandidateRef>): List<CandidateRef> = mine.flatMap { refs(listOf(it.cell), Sudoku.bit(it.digit).inv()) }

/**
 * Ces candidats ne sont pas tous vrais. Une seule case : son chiffre est faux. Sinon, règles des gardiens, avec un seul
 * chiffre gardé par case (`guardianResult(cells, keep)`) : exclusion commune, puis ensemble nu. Le chiffre enfermé (type 4) ne
 * peut pas sortir : deux cases d'une même zone n'ont jamais ici le même chiffre gardé.
 * Enfin une paire à distance : tous les gardiens sont p ou q, et une case y, qui n'a que p et q, voit toutes les cases
 * gardiennes. Une case z les voit toutes, et y aussi. Un gardien au moins est vrai : si c'est p, z le voit, et y vaut q, que
 * z voit aussi ; de même si c'est q. z ne vaut donc ni p ni q. (Le retrait publié de RW, post31938, est de cette forme.)
 */
private fun CoachBoard.reverseResult(mine: List<CandidateRef>): Pair<GuardianResult, List<Beat>>? {
    val cells = mine.map { it.cell }
    val extra = guards(mine)
    if (mine.size == 1) {
        val g = GuardianResult(1, mine, emptyList())
        return g to listOf(Beat(WHY, Say("Le %1\$@ en %2\$@ est donc faux.", Digit(mine[0].digit), Cell(cells[0])), paint = Paint(otherCells = cells, excluded = mine)))
    }
    val g = guardianResult(cells) { x -> mine.firstOrNull { it.cell == x }?.let { Sudoku.bit(it.digit) } ?: 0 } ?: distantPair(extra) ?: return null
    return g to g.why.mapIndexed { i, line ->
        val excluded = if (g.type == 2 && g.why.size > 1) listOf(g.eliminations[i]) else if (i == g.why.size - 1) g.eliminations else emptyList()
        Beat(WHY, line, paint = Paint(units = g.units, cells = g.otherCells, otherCells = cells, off = extra.filter { it !in excluded }, excluded = excluded))
    }
}

private fun CoachBoard.distantPair(extra: List<CandidateRef>): GuardianResult? {
    val mask = extra.fold(0) { acc, r -> acc or Sudoku.bit(r.digit) }
    val roof = CellSet.of(extra.map { it.cell })
    val digits = Sudoku.digits(mask)
    if (digits.size != 2) return null
    for (y in bivalue) {
        if (cand[y] != mask || !roof.isSubsetOf(CellSet.peers[y])) continue
        val elim = refs((empty and roof.seenByAll and CellSet.peers[y]).cells, mask)
        if (elim.isEmpty()) continue
        return GuardianResult(3, elim, listOf(
            Say("Au moins une des cases %1\$@ prend donc un candidat en plus, le %2\$@ ou le %3\$@.", Cells(roof.cells), Digit(digits[0]), Digit(digits[1])),
            Say("%1\$@ n'a que ces deux chiffres et voit toutes ces cases : elle prend l'autre. Une case qui voit %1\$@ et toutes ces cases ne peut donc avoir ni le %2\$@ ni le %3\$@.", Cell(y), Digit(digits[0]), Digit(digits[1])),
        ), otherCells = listOf(y))
    }
    return null
}

// --- BUG inversé léger ---

/**
 * Deux lignes (ou deux colonnes) d'une même bande. C = des places dans ces deux rangées, avec leur chiffre : tous leurs
 * départs, d'autres cases déjà remplies, et une ou deux cases vides M avec chacune un candidat. Règle : une colonne a ses
 * deux cases dans C ou aucune, et les deux rangées ont dans C les mêmes chiffres. Il reste au moins deux colonnes libres.
 * Conclusion : les cases de M ne prennent pas toutes leur chiffre.
 *
 * Preuve. Sinon, dans les colonnes libres, les deux rangées ont exactement les mêmes chiffres à placer. Échanger les deux
 * cases de chacune de ces colonnes garde les chiffres de chaque rangée ; ceux de la colonne et du bloc aussi, puisque les
 * deux cases sont dans la même colonne et le même bloc. Aucun départ ne bouge : seconde solution.
 * Source : http://sudopedia.enjoysudoku.com/Reverse_BUG_Lite.html
 */
internal fun CoachBoard.reverseBugLite(): CoachStep? {
    if (!uniqueness || givens == null) return null
    for (limit in 1..2) {
        for (start in intArrayOf(0, 9)) { // lignes, puis colonnes
            for (band in 0 until 3) for (i in 0 until 2) for (j in i + 1 until 3) {
                ReverseBugLiteSearch(this, listOf(start + band * 3 + i, start + band * 3 + j), limit, givens).close()?.let { return it }
            }
        }
    }
    return null
}

private class ReverseBugLiteSearch(private val board: CoachBoard, private val units: List<Int>, private val limit: Int, givens: Grid) {
    private val lines = units.map { Sudoku.units[it] }
    /** Le chiffre de C à chaque place : `at[rangée][colonne]`, 0 si la place est libre. */
    private val at = Array(2) { k -> IntArray(9) { givens[lines[k][it]] } }
    private val mine = ArrayList<CandidateRef>()

    private class Option(val k: Int, val i: Int, val d: Int)

    /** Ferme le groupe, puis remet tout en l'état. */
    fun close(): CoachStep? {
        val first = at[0].copyOf()
        val second = at[1].copyOf()
        val step = extend()
        first.copyInto(at[0])
        second.copyInto(at[1])
        return step
    }

    private fun extend(): CoachStep? {
        val values = board.values
        val cand = board.cand
        search@ while (true) {
            val sets = IntArray(2) { k -> at[k].fold(0) { acc, d -> if (d == 0) acc else acc or Sudoku.bit(d) } }
            for (k in 0 until 2) for (i in 0 until 9) {
                // Une colonne à moitié prise.
                if (at[k][i] == 0 || at[1 - k][i] != 0) continue
                val x = lines[1 - k][i]
                if (values[x] == 0) return branch(Sudoku.digits(cand[x] and sets[1 - k].inv()).map { Option(1 - k, i, it) })
                at[1 - k][i] = values[x]
                continue@search
            }
            for (k in 0 until 2) {
                // Un chiffre pris dans une seule rangée.
                val alone = sets[k] and sets[1 - k].inv()
                if (alone == 0) continue
                val d = lowestDigit(alone)
                val i = lines[1 - k].indexOfFirst { values[it] == d }
                if (i >= 0) {
                    if (at[1 - k][i] != 0) return null
                    at[1 - k][i] = d
                    continue@search
                }
                return branch((0 until 9).filter { at[1 - k][it] == 0 && cand[lines[1 - k][it]] and Sudoku.bit(d) != 0 }.map { Option(1 - k, it, d) })
            }
            break
        }
        if (mine.size != limit || at[0].count { it == 0 } < 2) return null
        return board.reverseBugLiteStep(units, lines, at[0], mine.toList())
    }

    private fun branch(options: List<Option>): CoachStep? {
        if (mine.size >= limit) return null
        for (o in options) {
            val x = lines[o.k][o.i]
            // Deux cases qui se voient n'ont jamais le même chiffre : ce cas est déjà impossible, sans parler d'échange.
            if (mine.any { it.digit == o.d && Sudoku.sees(it.cell, x) }) continue
            at[o.k][o.i] = o.d
            mine.add(CandidateRef(x, o.d))
            close()?.let { return it }
            mine.removeAt(mine.size - 1)
            at[o.k][o.i] = 0
        }
        return null
    }
}

/** `at` : les chiffres de C dans la première rangée, 0 dans une colonne libre. */
private fun CoachBoard.reverseBugLiteStep(units: List<Int>, lines: List<IntArray>, at: IntArray, mine: List<CandidateRef>): CoachStep? {
    val (g, more) = reverseResult(mine) ?: return null
    val holes = mine.map { it.cell }
    val (free, used) = (0 until 9).partition { at[it] == 0 }
    val filled = lines.flatMap { l -> used.map { l[it] } }.filter { it !in holes }
    val digits = at.filter { it != 0 }.sorted()
    val top = free.map { lines[0][it] }
    val bottom = free.map { lines[1][it] }
    val found = (top + bottom).filter { values[it] != 0 }
    val base = Paint(units = units, cells = filled, otherCells = holes, on = mine)
    val add = if (mine.size == 1) Say("Ajoute en pensée le %1\$@ en %2\$@.", Digit(mine[0].digit), Cell(holes[0]))
    else Say("Ajoute en pensée le %1\$@ en %2\$@ et le %3\$@ en %4\$@.", Digit(mine[0].digit), Cell(holes[0]), Digit(mine[1].digit), Cell(holes[1]))
    val same = if (digits.size == 1) Say("Les deux cases sont alors l'une en face de l'autre, avec le même chiffre, le %1\$@.", Digit(digits[0]))
    else Say("Ces cases vont alors deux par deux, l'une en face de l'autre. Et, dans ces cases, %1\$@ ont les mêmes chiffres : %2\$@.", Zones(units), Digits(digits))
    val why = arrayListOf(
        Say("Si c'était juste, il resterait les mêmes chiffres à placer de chaque côté : dans %1\$@, et en face dans %2\$@.", Cells(top), Cells(bottom)),
        Say("On pourrait donc échanger chaque case avec celle d'en face, qui est dans le même bloc : chaque ligne, colonne et bloc garderait les mêmes chiffres. La grille aurait deux solutions. Or elle n'en a qu'une : ce cas est impossible."),
    )
    if (found.isNotEmpty()) why.add(alreadyFilled(found))
    val beats = listOf(
        Beat(LOOK, Say("Compare %1\$@, qui traversent les mêmes blocs. Regarde ces cases déjà remplies : %2\$@. Tous les chiffres de départ de ces deux alignements y sont.", Zones(units), Cells(filled)), add, paint = base),
        Beat(LOOK, same, paint = base),
        Beat(WHY, why, Paint(cells = top, otherCells = bottom, on = refs(top, Sudoku.ALL_DIGITS), off = refs(bottom, Sudoku.ALL_DIGITS), faded = mine)),
    )
    return CoachStep(Tactic.REVERSE_BUG_LITE, eliminations = g.eliminations, beats = beats + more,
        overview = Paint(units = units, cells = filled, otherCells = holes + g.otherCells, off = guards(mine)))
}

// --- Deux indices dans une bande ---

/**
 * Une bande (trois lignes ou trois colonnes) n'a que deux départs, x et y, différents, dans deux rangées et deux blocs. Dans la
 * troisième rangée, la case en face de x vaut y, et la case en face de y vaut x.
 *
 * Preuve, par énumération complète (`SymetrieTests.everyBandWithTwoClues`, en Swift). Le reste de la grille ne voit de la bande
 * que ce que contiennent ses colonnes. Changer l'ordre des trois chiffres dans une colonne garde la colonne et le bloc. Si les
 * trois rangées gardent aussi les neuf chiffres, sans bouger x ni y, c'est une seconde solution. On essaie toutes les
 * bandes remplies : 2 177 280 pour x et y donnés, à l'échange des sept autres noms près. 24 seulement n'admettent aucun
 * autre rangement, et toutes ont y et x aux deux cases dites. Par échange de rangées, de blocs, de colonnes d'un bloc et de
 * chiffres, une seule place de x et y suffit au calcul.
 * Source : http://sudopedia.enjoysudoku.com/Uniqueness_Clue_Cover.html (les cas à trois indices ne sont pas codés).
 */
internal fun CoachBoard.clueCover(): CoachStep? {
    if (!uniqueness || givens == null) return null
    for (start in 0 until 18 step 3) {
        val units = listOf(start, start + 1, start + 2)
        val lines = units.map { Sudoku.units[it] }
        val clues = (0 until 27).filter { givens[lines[it / 9][it % 9]] != 0 }
        if (clues.size != 2) continue
        val (i, j) = clues
        val one = lines[i / 9][i % 9]
        val two = lines[j / 9][j % 9]
        val x = givens[one]
        val y = givens[two]
        if (x == y || i / 9 == j / 9 || i % 9 / 3 == j % 9 / 3) continue
        val third = 3 - i / 9 - j / 9
        val goal = listOf(Placement(lines[third][i % 9], y), Placement(lines[third][j % 9], x))
        val todo = goal.filter { values[it.cell] == 0 }
        if (todo.isEmpty() || !goal.all { values[it.cell] == it.digit || cand[it.cell] and Sudoku.bit(it.digit) != 0 }) continue
        val own = units[third]
        val column = lines.map { it[i % 9] } // trois cases en travers, celle du premier indice comprise
        fun opposite(from: Int, clue: Int, to: Placement) =
            Beat(WHY, Say("La case en face du %1\$@ de %2\$@ est %3\$@ : elle contient toujours le %4\$@.", Digit(clue), Cell(from), Cell(to.cell), Digit(to.digit)),
                paint = Paint(units = listOf(own), cells = listOf(from), otherCells = listOf(to.cell), on = refs(listOf(to.cell), Sudoku.bit(to.digit)), path = listOf(from, to.cell)))
        val beats = listOf(
            Beat(LOOK, Say("Dans %1\$@, il n'y a que deux chiffres de départ : le %2\$@ en %3\$@ et le %4\$@ en %5\$@. Ils n'ont ni la même ligne, ni la même colonne, ni le même bloc.", Zones(units), Digit(x), Cell(one), Digit(y), Cell(two)),
                paint = Paint(units = units, cells = listOf(one, two))),
            Beat(WHY, Say("Prends les trois cases %1\$@. Elles sont alignées, dans le même bloc. Si tu changes leur ordre, le reste de la grille ne voit aucune différence.", Cells(column)),
                paint = Paint(units = units, cells = column)),
            Beat(WHY, Say("Si on pouvait changer l'ordre dans plusieurs groupes de ce genre, sans bouger les deux chiffres de départ et sans répéter un chiffre dans %1\$@, la grille aurait deux solutions. Or elle n'en a qu'une.", Zones(units)),
                paint = Paint(units = units, cells = listOf(one, two))),
            Beat(WHY, Say("Un ordinateur a essayé toutes les façons de remplir ces 27 cases. Presque toutes peuvent être réordonnées ainsi. Celles qui ne le peuvent pas ont deux points communs, dans %1\$@, où aucun chiffre n'est donné. Les voici.", Zone(own)),
                paint = Paint(units = listOf(own), cells = listOf(one, two))),
            opposite(one, x, goal[0]), opposite(two, y, goal[1]),
        )
        return CoachStep(Tactic.CLUE_COVER, placements = todo, beats = beats, overview = Paint(units = units, cells = listOf(one, two), otherCells = goal.map { it.cell }))
    }
    return null
}

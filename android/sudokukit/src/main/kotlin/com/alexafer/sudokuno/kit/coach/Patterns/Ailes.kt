package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.coach.Beat.Role.LOOK
import com.alexafer.sudokuno.kit.coach.Say.Arg.Cell
import com.alexafer.sudokuno.kit.coach.Say.Arg.Cells
import com.alexafer.sudokuno.kit.coach.Say.Arg.Count
import com.alexafer.sudokuno.kit.coach.Say.Arg.Digit
import com.alexafer.sudokuno.kit.coach.Say.Arg.Digits
import com.alexafer.sudokuno.kit.coach.Say.Arg.Zone

/*
 * Lot Ailes, traduction de Coach/Patterns/Ailes.swift. À PORTER : tant qu'une recherche rend `null`, le Coach saute cette
 * technique. Les fonctions ci-dessous sont appelées par les fichiers communs : garder leur signature.
 * Les noms des ailes (`wing`, `fromItsCell`, `wingIntro`) sont déjà portés : toutes les chaînes en dépendent.
 */

/** Paire (n = 2) ou triplet (n = 3) presque verrouillé. */
internal fun CoachBoard.almostLocked(n: Int): CoachStep? = null

/** Paires à distance dans une bande, ou ERIP (`crossed`). */
internal fun CoachBoard.bridgedPair(crossed: Boolean, tactic: Tactic, single: Boolean = true): CoachStep? = null

// --- Noms des ailes ---

/**
 * Le nom d'une chaîne ouverte de trois liens forts et deux liens faibles. Un lien fort est une CASE à deux candidats, ou une
 * ZONE où un chiffre n'a que deux places. Les cinq noms ne se recouvrent pas et couvrent toutes les suites possibles :
 *
 * | Liens forts                | Nom    | Forme |
 * |----------------------------|--------|-------|
 * | case, zone, case           | W-Wing | (a=b) - b=b - (b=a) |
 * | zone, case, zone           | S-Wing | a=a - (a=b) - b=b |
 * | zone, zone, zone           | L-Wing | a=(a-b)=b - b=b ; a=(a-b)=(b-a)=a ; a=(a-b)=(b-c)=c |
 * | case, zone, zone, retour à a en passant par une case | M-Wing | (a=b) - b=(b-a)=a |
 * | case à un bout, zone à l'autre, tout le reste        | H-Wing | (a=b) - b=(b-c)=c ; (a=b) - (b=c) - c=c ou a=a ; (a=b) - b=b - b=b |
 *
 * `null` : pas une aile (autre longueur, départ et arrivée identiques). L'appelant écarte les boucles et les chaînes
 * groupées. Sources et choix des noms : Patterns/Ailes.swift.
 */
internal fun wing(links: List<InferenceLink>): Tactic? {
    if (links.size != 5 || links[0].from == links[4].to) return null
    var sets = 0
    val cell = List(3) { i ->
        when (links[2 * i].reason) {
            is LinkReason.LockedSet -> { sets++; true }
            is LinkReason.Cell -> true
            else -> false
        }
    }
    val (first, middle, last) = cell
    val sameEnds = links[0].from.digit == links[4].to.digit
    if (sets > 0) {
        // ALS-W : W-Wing où au moins une des deux cases jumelles est un groupe.
        val digits = sameEnds && links[1].from.digit == links[1].to.digit && links[3].from.digit == links[3].to.digit
        return if (first && !middle && last && digits) Tactic.ALS_W_WING else null
    }
    return when {
        first && middle && last -> null
        first && !middle && last -> Tactic.W_WING
        !first && middle && !last -> Tactic.S_WING
        !first && !middle && !last -> Tactic.L_WING
        else -> {
            // Le lien faible entre les deux zones passe-t-il par une case ?
            val turn = if (first) links[3] else links[1]
            if (!middle && turn.from.digit != turn.to.digit && sameEnds) Tactic.M_WING else Tactic.H_WING
        }
    }
}

/** Un M-Wing ou un H-Wing se lit toujours depuis sa case à deux candidats : au besoin, la chaîne est retournée. */
internal fun fromItsCell(links: List<InferenceLink>, tactic: Tactic): List<InferenceLink> {
    if ((tactic != Tactic.M_WING && tactic != Tactic.H_WING) || links[0].reason is LinkReason.Cell) return links
    return links.reversed().map { InferenceLink(it.to, it.from, it.isStrong, it.reason) }
}

/** La forme de l'aile, puis ses trois appuis, un par image. */
internal fun wingIntro(t: Tactic, links: List<InferenceLink>, whole: Paint): List<Beat> {
    val shape = when (t) {
        Tactic.M_WING -> Say("Un M-Wing a trois appuis : une case à deux candidats, puis deux zones où un chiffre n'a que deux places. Ses deux bouts portent le même chiffre, le %1\$@.", Digit(links[0].from.digit))
        Tactic.S_WING -> Say("Un S-Wing a trois appuis. Au milieu, une case à deux candidats. De chaque côté, une zone où l'un de ces deux chiffres n'a que deux places.")
        Tactic.H_WING -> Say("Un H-Wing a trois appuis. Il part d'une case à deux candidats et finit par une zone où un chiffre n'a que deux places.")
        Tactic.L_WING -> Say("Un L-Wing a trois appuis, tous du même genre : une zone où un chiffre n'a que deux places.")
        else -> Say("Un ALS-W-Wing est un W-Wing où une des deux cases jumelles, ou les deux, est remplacée par un groupe « presque verrouillé » : juste un chiffre de plus que de cases. Une zone fait le pont entre les deux.")
    }
    return listOf(Beat(LOOK, shape, paint = whole)) + links.filter { it.isStrong }.mapIndexed { i, l ->
        val ends = l.from.cells or l.to.cells
        val paint = Paint(cells = ends.cells, on = (l.from.candidates + l.to.candidates).distinct())
        when (val r = l.reason) {
            is LinkReason.Cell -> Beat(LOOK, Say("Appui %1\$@ : la case %2\$@ n'a que deux candidats, %3\$@.", Count(i + 1), Cell(r.cell), Digits(listOf(l.from.digit, l.to.digit).sorted())), paint = paint)
            is LinkReason.Zone -> Beat(LOOK,
                if (ends.count == 2) Say("Appui %1\$@ : dans %2\$@, le %3\$@ n'a que deux places, %4\$@.", Count(i + 1), Zone(r.unit), Digit(l.from.digit), Cells(ends.cells))
                else Say("Appui %1\$@ : dans %2\$@, le %3\$@ n'a que ces places, en deux paquets : %4\$@.", Count(i + 1), Zone(r.unit), Digit(l.from.digit), Cells(ends.cells)),
                paint = paint.copy(units = listOf(r.unit)))
            is LinkReason.LockedSet -> Beat(LOOK, Say("Appui %1\$@ : le groupe %2\$@ n'a que ces chiffres, %3\$@. S'il en perd un, il utilise tous les autres.", Count(i + 1), Cells(r.cells.cells), Digits(r.digits)),
                paint = paint.copy(cells = r.cells.cells))
            else -> Beat(LOOK, shape, paint = whole)
        }
    }
}

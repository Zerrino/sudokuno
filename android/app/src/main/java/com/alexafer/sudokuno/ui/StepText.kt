package com.alexafer.sudokuno.ui

import com.alexafer.sudokuno.i18n.L
import com.alexafer.sudokuno.kit.ForcingProof
import com.alexafer.sudokuno.kit.Placement
import com.alexafer.sudokuno.kit.Sudoku

/**
 * Noms des cases et des unités, et rédaction des preuves par l'absurde. Les autres explications : `CoachText`.
 * Même logique et mêmes textes que `StepText.swift` côté iOS.
 */
object StepText {
    /** « L3C7 » : ligne 3, colonne 7 (notation habituelle des solveurs). Pour TalkBack (`spoken`) : « ligne 3, colonne 7 ». */
    fun cell(i: Int): String =
        if (speaking) L("ligne %1\$@, colonne %2\$@", "${Sudoku.row(i) + 1}", "${Sudoku.col(i) + 1}")
        else L("L%1\$@C%2\$@", "${Sudoku.row(i) + 1}", "${Sudoku.col(i) + 1}")

    // --- TalkBack (le texte affiché ne change pas) ---

    /** Vrai pendant `spoken { … }` : les cases et les blocs sont rédigés en clair pour TalkBack (fil principal seulement). */
    var speaking = false
        private set

    /**
     * Le même texte, mais « ligne 2, colonne 5 » au lieu de « L2C5 » et « le bloc en haut à gauche » au lieu de
     * « le bloc 1 » : à passer en `contentDescription`. L'écran garde la notation courte.
     */
    fun <T> spoken(make: () -> T): T {
        val was = speaking
        speaking = true
        try { return make() } finally { speaking = was }
    }

    /** Bloc `b` (0-8) nommé par sa place dans la grille. */
    fun boxName(b: Int): String = when (b) {
        0 -> L("le bloc en haut à gauche")
        1 -> L("le bloc en haut au milieu")
        2 -> L("le bloc en haut à droite")
        3 -> L("le bloc au milieu à gauche")
        4 -> L("le bloc du centre")
        5 -> L("le bloc au milieu à droite")
        6 -> L("le bloc en bas à gauche")
        7 -> L("le bloc en bas au milieu")
        else -> L("le bloc en bas à droite")
    }

    /** « la ligne 3 », « la colonne 7 », « le bloc 5 ». */
    fun unit(u: Int): String = when (val k = Sudoku.unitName(u)) {
        is Sudoku.UnitKind.Row -> L("la ligne %@", "${k.index + 1}")
        is Sudoku.UnitKind.Column -> L("la colonne %@", "${k.index + 1}")
        is Sudoku.UnitKind.Box -> if (speaking) boxName(k.index) else L("le bloc %@", "${k.index + 1}")
    }

    /** Repli quand aucune technique ne s'applique : on pose un chiffre de la solution. */
    fun reveal(p: Placement): String =
        L("Aucune des techniques de Sudokuno ne permet d'avancer ici : cette grille demande des méthodes encore plus avancées. On pose le %1\$@ en %2\$@, tiré de la solution, pour continuer.", "${p.digit}", cell(p.cell))

    /** Une ligne d'une preuve par l'absurde ; `indent` > 0 pour une supposition imbriquée. */
    class ProofLine(
        val indent: Int, val text: String, val isConclusion: Boolean,
        /**
         * Nombre de conséquences principales appliquées quand on en est à cette ligne (pour montrer la grille à ce
         * moment de la supposition). `null` : ligne d'une preuve imbriquée.
         */
        val reached: Int?,
    )

    /** La preuve, ligne par ligne. `detailed` : dérouler aussi les suppositions imbriquées. */
    fun proofLines(proof: ForcingProof, detailed: Boolean): List<ProofLine> {
        val lines = ArrayList<ProofLine>()
        var reached = 0
        fun add(indent: Int, text: String, conclusion: Boolean = false) {
            lines.add(ProofLine(indent, text, conclusion, if (indent == 0) reached else null))
        }
        fun walk(p: ForcingProof, indent: Int) {
            for (link in p.links) {
              if (indent == 0) reached++
              when (link) {
                is ForcingProof.Link.Place -> {
                    val pl = link.placement
                    add(indent, when (val r = link.reason) {
                        ForcingProof.Reason.NakedSingle -> L("%1\$@ = %2\$@ : c'est son seul candidat restant.", cell(pl.cell), "${pl.digit}")
                        is ForcingProof.Reason.HiddenSingle -> L("%1\$@ = %2\$@ : c'est la seule place du %2\$@ dans %3\$@.", cell(pl.cell), "${pl.digit}", unit(r.unit))
                    })
                }
                is ForcingProof.Link.Exclusion -> {
                    val a = link.proof.assumption
                    if (detailed) {
                        add(indent, L("%1\$@ ne peut pas contenir le %2\$@. En effet, si c'était le cas :", cell(a.cell), "${a.digit}"))
                        walk(link.proof, indent + 1)
                    } else {
                        add(indent, L("%1\$@ ne peut pas contenir le %2\$@ : cela mènerait aussi à une contradiction (preuve imbriquée, %3\$@ coups).", cell(a.cell), "${a.digit}", "${link.proof.size}"))
                    }
                }
              }
            }
            add(indent, when (val k = p.contradiction) {
                is ForcingProof.Contradiction.EmptyCell -> L("Contradiction : %@ n'a plus aucun candidat.", cell(k.cell))
                is ForcingProof.Contradiction.NoPlace -> L("Contradiction : le %1\$@ n'a plus aucune place dans %2\$@.", "${k.digit}", unit(k.unit))
            }, true)
        }
        walk(proof, 0)
        add(0, L("La supposition est donc fausse : %1\$@ ne contient pas le %2\$@.", cell(proof.assumption.cell), "${proof.assumption.digit}"), true)
        return lines
    }
}

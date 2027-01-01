package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.CandidateRef
import com.alexafer.sudokuno.kit.ForcingProof
import com.alexafer.sudokuno.kit.Placement

/** Un chiffre dans une case, ou dans un groupe de cases (« le chiffre est dans l'une d'elles »). Voir CoachStep.swift. */
data class InferenceNode(val digit: Int, val cells: CellSet) {
    constructor(digit: Int, cell: Int) : this(digit, CellSet.single(cell))

    val isSingle: Boolean get() = cells.count == 1
    val candidates: List<CandidateRef> get() = cells.cells.map { CandidateRef(it, digit) }
}

/** Pourquoi deux maillons sont liés. */
sealed interface LinkReason {
    /** Même case. */
    data class Cell(val cell: Int) : LinkReason
    /** Même unité (`Sudoku.units`). Lien fort : à eux deux, les maillons couvrent toutes les places du chiffre. */
    data class Zone(val unit: Int) : LinkReason
    /** Les deux maillons se voient, sans partager une seule unité. */
    data object Sight : LinkReason
    /** Ensemble presque verrouillé : N cases, N + 1 chiffres. */
    data class LockedSet(val cells: CellSet, val digits: List<Int>) : LinkReason
    /** Rectangle : sans l'un de ces chiffres en plus, la grille aurait deux solutions. */
    data class Rectangle(val cells: CellSet, val digits: List<Int>) : LinkReason
}

/** Un lien du raisonnement. Fort : si `from` est faux, `to` est vrai. Faible : si `from` est vrai, `to` est faux. */
data class InferenceLink(val from: InferenceNode, val to: InferenceNode, val isStrong: Boolean, val reason: LinkReason)

/** Une phrase à traduire : `key` est le texte français (clé de traduction), `args` ses valeurs, mises en forme par l'app. */
data class Say(val key: String, val args: List<Arg>) {
    constructor(key: String, vararg args: Arg) : this(key, args.asList())

    /** `Zone` / `Zones` : unités (`unit` / `units` en Swift, `Unit` étant déjà pris en Kotlin). */
    sealed interface Arg {
        data class Digit(val digit: Int) : Arg
        data class Digits(val digits: List<Int>) : Arg
        data class Cell(val cell: Int) : Arg
        data class Cells(val cells: List<Int>) : Arg
        data class Zone(val unit: Int) : Arg
        data class Zones(val units: List<Int>) : Arg
        data class Count(val number: Int) : Arg
        data class Node(val node: InferenceNode) : Arg
        /** Une des deux couleurs d'un coloriage : 0 = `Paint.on` (vert), 1 = `Paint.off` (bleu). */
        data class Color(val side: Int) : Arg
    }
}

/** Ce que la grille montre pendant un temps de l'explication. */
data class Paint(
    val units: List<Int> = emptyList(),
    val cells: List<Int> = emptyList(),
    /** Cases d'un second groupe (ailes, second ensemble, nageoires). */
    val otherCells: List<Int> = emptyList(),
    /** Candidats du motif, ou « vrais » dans le raisonnement en cours (première couleur). */
    val on: List<CandidateRef> = emptyList(),
    /** Candidats opposés, ou « faux » dans le raisonnement en cours (seconde couleur). */
    val off: List<CandidateRef> = emptyList(),
    /** Liens à tracer. */
    val links: List<InferenceLink> = emptyList(),
    /** Montrer aussi ce que le coup retire ou place. */
    val showsResult: Boolean = false,
    /** Zones d'arrivée d'un poisson, ou seconde zone du motif (autre teinte que `units`). */
    val otherUnits: List<Int> = emptyList(),
    /** Candidats exclus DANS CE TEMPS (un cas, un essai) : pas forcément ce que le coup retire à la fin. */
    val excluded: List<CandidateRef> = emptyList(),
    /** Candidats mis de côté pendant ce temps (la nageoire vide, par exemple). */
    val faded: List<CandidateRef> = emptyList(),
    /** Cases à relier d'un trait, dans l'ordre. La première est répétée à la fin quand la ligne se referme. */
    val path: List<Int> = emptyList(),
)

/** Un temps de l'explication : une idée, et ce qu'il faut regarder pour la comprendre. */
data class Beat(val role: Role, val lines: List<Say>, val paint: Paint) {
    enum class Role(val id: String) { LOOK("look"), WHY("why"), CONCLUDE("conclude") }

    internal constructor(role: Role, vararg lines: Say, paint: Paint) : this(role, lines.asList(), paint)
}

/** Un coup du Coach : ce qu'il change, et l'explication complète en plusieurs temps. */
class CoachStep internal constructor(
    val tactic: Tactic,
    val placements: List<Placement> = emptyList(),
    val eliminations: List<CandidateRef> = emptyList(),
    /** Un temps par idée ou par cas, chacun avec son image. */
    beats: List<Beat>,
    overview: Paint,
    /** Phrases dites juste avant le résultat. */
    conclusion: List<Say> = emptyList(),
) {
    /** Couleurs du motif entier (vue d'ensemble, avant de dérouler les temps). */
    val overview: Paint = overview.copy(showsResult = true)

    /** Les temps de l'explication. Le dernier est commun à toutes les techniques : ce qu'on retire ou place, chiffre par chiffre. */
    val beats: List<Beat> = beats + Beat(Beat.Role.CONCLUDE, conclusion + result(placements, eliminations), this.overview)

    /** Chaîne refermée sur elle-même : chaque lien compte (XY-Ring, boucle X…). */
    var isRing: Boolean = false
        internal set
    /** Maillons d'une chaîne, dans l'ordre (vide pour les autres techniques). */
    var links: List<InferenceLink> = emptyList()
        internal set
    /** Branches d'une chaîne forcée : une par possibilité de départ. */
    var branches: List<List<InferenceLink>> = emptyList()
        internal set
    /** Preuve par l'absurde (FORCING_CHAIN, FORCING_NET). */
    var proof: ForcingProof? = null
        internal set

    internal constructor(
        tactic: Tactic, placements: List<Placement> = emptyList(), eliminations: List<CandidateRef> = emptyList(),
        look: List<Say>, why: List<Say>, paint: Paint,
    ) : this(
        tactic, placements, eliminations,
        listOf(Beat(Beat.Role.LOOK, look, paint)) + if (why.isEmpty()) emptyList() else listOf(Beat(Beat.Role.WHY, why, paint)),
        paint,
    )

    private companion object {
        fun result(placements: List<Placement>, eliminations: List<CandidateRef>): List<Say> {
            val lines = ArrayList<Say>()
            for (p in placements) lines.add(Say("On place le %1\$@ en %2\$@.", Say.Arg.Digit(p.digit), Say.Arg.Cell(p.cell)))
            for (d in 1..9) {
                val cells = eliminations.filter { it.digit == d }.map { it.cell }
                if (cells.isNotEmpty()) lines.add(Say("On retire le %1\$@ de %2\$@.", Say.Arg.Digit(d), Say.Arg.Cells(cells)))
            }
            return lines
        }
    }
}

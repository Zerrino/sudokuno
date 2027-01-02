package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.CandidateRef
import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.Placement
import com.alexafer.sudokuno.kit.Sudoku

// Juger le coup du joueur dans un exercice de la campagne. Traduction de CampaignJudge.swift, à garder identique.
//
// Règle : ne jamais dire « faux » à un joueur qui a raison. « Contraire à la solution » est la seule mauvaise réponse, et elle se
// lit sur la solution, jamais sur la liste des coups connus. Cette liste (`campaign.txt`, cherchée à l'avance par
// `tools/coach/campagne`) ne sert qu'à dire si c'est bien la technique demandée. Une liste incomplète donne donc, au pire, « juste,
// mais pas le coup demandé ».

private val placementOrder = compareBy<Placement>({ it.cell }, { it.digit })
private val candidateOrder = compareBy<CandidateRef>({ it.cell }, { it.digit })

/** Un coup connu : ce qu'une technique place et retire dans cet état. Les deux listes sont triées par case, puis par chiffre. */
class CampaignMove(val tactic: Tactic, placements: List<Placement> = emptyList(), eliminations: List<CandidateRef> = emptyList()) {
    val placements: List<Placement> = placements.sortedWith(placementOrder)
    val eliminations: List<CandidateRef> = eliminations.sortedWith(candidateOrder)

    constructor(step: CoachStep) : this(step.tactic, step.placements, step.eliminations)

    /** Le coup tel qu'il est écrit dans `campaign.txt` (format : `CampaignBank`), sans sa technique. */
    val code: String
        get() = buildString {
            fun two(cell: Int, digit: Int) {
                val k = cell * 9 + digit - 1
                append(SIGNS[k / 32]).append(SIGNS[k % 32])
            }
            for (p in placements) { append('='); two(p.cell, p.digit) }
            for (e in eliminations) two(e.cell, e.digit)
        }

    override fun equals(other: Any?): Boolean =
        other is CampaignMove && tactic == other.tactic && placements == other.placements && eliminations == other.eliminations

    override fun hashCode(): Int = 31 * (31 * tactic.ordinal + placements.hashCode()) + eliminations.hashCode()

    override fun toString(): String = "${tactic.id}:$code"

    companion object {
        private const val SIGNS = "0123456789abcdefghijklmnopqrstuv"

        /** `null` : code abîmé, ou vide. */
        internal fun parse(tactic: Tactic, code: String): CampaignMove? {
            val placements = ArrayList<Placement>()
            val eliminations = ArrayList<CandidateRef>()
            var high = -1
            var places = false
            for (ch in code) {
                if (ch == '=' && high < 0 && !places) { places = true; continue }
                val v = SIGNS.indexOf(ch)
                if (v < 0) return null
                if (high < 0) { high = v; continue }
                val k = high * 32 + v
                if (k >= 729) return null
                if (places) placements.add(Placement(k / 9, k % 9 + 1)) else eliminations.add(CandidateRef(k / 9, k % 9 + 1))
                high = -1
                places = false
            }
            if (high >= 0 || places || (placements.isEmpty() && eliminations.isEmpty())) return null
            return CampaignMove(tactic, placements, eliminations)
        }
    }
}

data class CampaignJudgement(
    val verdict: Verdict,
    /** Le coup reconnu, entier ou commencé. */
    val move: CampaignMove? = null,
    /** Ce qu'il reste à retirer. Ne montrer que leur nombre, sauf si le joueur demande de l'aide. */
    val missing: List<CandidateRef> = emptyList(),
    /** Justes aussi, mais d'aucun coup connu fait en entier. */
    val extra: List<CandidateRef> = emptyList(),
    /** Le chiffre posé ou retiré à tort, case par case. */
    val wrong: List<CandidateRef> = emptyList(),
) {
    /** `id` : le nom commun avec iOS (`rawValue` en Swift). */
    enum class Verdict(val id: String) {
        /** Rien de posé ni de retiré. */
        NOTHING("nothing"),

        /** Le coup demandé, en entier. */
        ASKED("asked"),

        /** Un autre coup juste, entier : même technique, ou technique déjà vue dans un exercice mélangé (`move.tactic`). */
        OTHER("other"),

        /** Le coup est commencé : il reste des candidats à retirer (`missing`). */
        INCOMPLETE("incomplete"),

        /** Juste, mais pas le coup demandé. À ne jamais appeler « faux ». */
        UNRELATED("unrelated"),

        /** Contraire à la solution (`wrong`). */
        WRONG("wrong");

        /** L'exercice est réussi. */
        val succeeds: Boolean get() = this == ASKED || this == OTHER
    }
}

object CampaignJudge {
    /**
     * `placements` et `eliminations` : tout ce que le joueur a fait depuis le début de l'exercice. `moves` : le coup demandé d'abord.
     * Un candidat déjà absent ne compte pas. Poser un chiffre, c'est aussi retirer les autres candidats de sa case : les deux
     * façons de dire la même chose sont jugées pareil.
     */
    fun judge(
        placements: List<Placement>, eliminations: List<CandidateRef>, moves: List<CampaignMove>, candidates: IntArray, solution: Grid,
    ): CampaignJudgement {
        val wrong = placements.filter { solution[it.cell] != it.digit }.map { CandidateRef(it.cell, it.digit) } +
            eliminations.filter { solution[it.cell] == it.digit }
        if (wrong.isNotEmpty()) return CampaignJudgement(CampaignJudgement.Verdict.WRONG, wrong = sorted(wrong))

        fun others(p: Placement): List<CandidateRef> =
            Sudoku.digits(candidates[p.cell] and Sudoku.bit(p.digit).inv()).map { CandidateRef(p.cell, it) }
        val placed = placements.filter { candidates[it.cell] != 0 }
        val removed = eliminations.filter { candidates[it.cell] and Sudoku.bit(it.digit) != 0 }
        if (placed.isEmpty() && removed.isEmpty()) return CampaignJudgement(CampaignJudgement.Verdict.NOTHING)
        val implied = placed.flatMap(::others)
        val facts = (removed + implied).toSet()

        /** Le même chiffre, dans une case que voit un chiffre posé : simple conséquence, pas un retrait de plus. */
        fun isConsequence(r: CandidateRef): Boolean = placed.any { it.digit == r.digit && Sudoku.sees(it.cell, r.cell) }

        /** Ce que ce coup demande et que le joueur n'a pas fait. */
        fun missing(m: CampaignMove): List<CandidateRef> =
            m.eliminations.filter { it !in facts } + m.placements.filter { it !in placed }.flatMap(::others).filter { it !in facts }

        // Un singleton n'a aucun autre candidat à retirer : il faut poser le chiffre.
        fun isDone(m: CampaignMove): Boolean = missing(m).isEmpty() && m.placements.all { it in placed || others(it).isNotEmpty() }
        fun atoms(m: CampaignMove): List<CandidateRef> = m.eliminations + m.placements.flatMap(::others)

        val k = moves.indexOfFirst(::isDone)
        if (k >= 0) {
            // Ce que n'explique aucun des coups faits en entier : il peut y en avoir plusieurs, ou un grand qui en contient un petit.
            val own = moves.filter(::isDone).flatMap(::atoms).toSet()
            return CampaignJudgement(
                if (k == 0) CampaignJudgement.Verdict.ASKED else CampaignJudgement.Verdict.OTHER, moves[k],
                extra = sorted(facts.filter { it !in own && !isConsequence(it) }),
            )
        }
        // Commencé : un candidat retiré à la main fait partie d'un coup connu, ou bien tout ce que dit le chiffre posé en vient.
        val known = moves.flatMap(::atoms).toSet()
        if (removed.any { it in known && !isConsequence(it) } || (implied.isNotEmpty() && known.containsAll(implied))) {
            var best: CampaignMove? = null
            var bestShared = 0
            var bestMissing = emptyList<CandidateRef>()
            for (m in moves) {
                val shared = atoms(m).toSet().count { it in facts }
                if (shared == 0) continue
                val left = missing(m)
                // À égalité, le coup demandé reste devant ; sinon, celui auquel il manque le moins.
                if (best == null || shared > bestShared || (shared == bestShared && left.size < bestMissing.size && best != moves[0])) {
                    best = m
                    bestShared = shared
                    bestMissing = left
                }
            }
            if (best != null) return CampaignJudgement(CampaignJudgement.Verdict.INCOMPLETE, best, missing = sorted(bestMissing.distinct()))
        }
        return CampaignJudgement(CampaignJudgement.Verdict.UNRELATED)
    }

    private fun sorted(r: List<CandidateRef>): List<CandidateRef> = r.sortedWith(candidateOrder)
}

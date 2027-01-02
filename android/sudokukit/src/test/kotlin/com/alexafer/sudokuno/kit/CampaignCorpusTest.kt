package com.alexafer.sudokuno.kit

import com.alexafer.sudokuno.kit.coach.Campaign
import com.alexafer.sudokuno.kit.coach.CampaignBank
import com.alexafer.sudokuno.kit.coach.CampaignExercise
import com.alexafer.sudokuno.kit.coach.CampaignExercise.Role
import com.alexafer.sudokuno.kit.coach.CampaignJudgement.Verdict
import com.alexafer.sudokuno.kit.coach.CampaignMove
import com.alexafer.sudokuno.kit.coach.CampaignProgress
import com.alexafer.sudokuno.kit.coach.CoachSolver
import com.alexafer.sudokuno.kit.coach.Tactic
import com.alexafer.sudokuno.kit.coach.nextStep
import kotlinx.serialization.json.Json
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * Le corpus `tools/campagne-corpus.txt`, traduction de CampaignCorpusTests.swift (le format y est décrit). Il est calculé par le
 * moteur Swift (`CAMPAGNE_RECORD=1`) : ne jamais le modifier d'ici, corriger le Kotlin. Gradle ne suit pas ce fichier : `--rerun`.
 */
class CampaignCorpusTest {
    private val bank get() = CampaignBank.shared

    private fun draw(kind: String, name: String, seed: ULong, p: CampaignProgress = CampaignProgress(), role: Role = Role.SOLO): CampaignExercise =
        if (kind == "melange") bank.mixed(Campaign.Chapter.fromId(name)!!, p, seed)!! else bank.exercise(Tactic.fromId(name)!!, role, p, seed)!!

    private fun dash(s: String) = s.ifEmpty { "-" }
    private fun code(r: List<CandidateRef>) = if (r.isEmpty()) "-" else CampaignMove(Tactic.X_WING, eliminations = r).code

    private fun text(x: CampaignExercise): String {
        val moves = buildString {
            var last: Tactic? = null
            for (m in x.moves) {
                append(if (m.tactic == last) "," else "${if (last == null) "" else "/"}${m.tactic.id}:").append(m.code)
                last = m.tactic
            }
        }
        val help = x.help(CampaignExercise.Aid.PATTERN)
        return "${x.id} ${x.practice.line("").replace(" ", ",")} $moves ${x.zone.joinToString(",")} ${help.digit ?: 0} ${help.beats.size}"
    }

    private fun answer(input: List<String>): String {
        val name = input.getOrElse(1) { "" }
        when (input[0]) {
            "lecon", "melange" -> return text(draw(input[0], name, input[2].toULong()))
            "grille" -> {
                val g = bank.grid(Campaign.Chapter.fromId(name)!!, CampaignProgress(), input[2].toULong())!!
                return "${g.id} ${g.givens.string} ${g.tactics.joinToString(",") { it.id }}"
            }
            "suite" -> {
                val p = CampaignProgress()
                val ids = ArrayList<String>()
                for (k in 0 until input[4].toInt()) {
                    val seed = input[3].toULong() + k.toULong()
                    if (name == "grille") {
                        val g = bank.grid(Campaign.Chapter.fromId(input[2])!!, p, seed)!!
                        ids.add(g.id)
                        p.begin(g)
                        if (k % 3 != 2) p.finish(g)
                    } else {
                        val guided = Tactic.fromId(input[2])?.let { Campaign.chapter(of = it) }?.guidedCount ?: 0
                        val x = draw(name, input[2], seed, p, if (k < guided) Role.GUIDED else Role.SOLO)
                        ids.add(x.id)
                        p.begin(x)
                        p.finish(x, aided = k % 3 == 2)
                    }
                }
                return ids.joinToString(",")
            }
            "juge" -> {
                val x = draw(name, input[2], input[3].toULong())
                val m = if (input[4] == "-") CampaignMove(x.tactic) else CampaignMove.parse(x.tactic, input[4])!!
                val v = x.practice.values.copyOf()
                val c = x.practice.candidates.copyOf()
                for (a in m.placements) v[a.cell] = a.digit
                for (r in m.eliminations) c[r.cell] = c[r.cell] and Sudoku.bit(r.digit).inv()
                val j = x.judge(v, if (x.showsCandidates) c else null)
                return "${j.verdict.id} ${j.move ?: "-"} ${code(j.missing)} ${code(j.extra)} ${code(j.wrong)}"
            }
            "fusion" -> {
                val p = Json.decodeFromString<CampaignProgress>(input[1]).merged(with = Json.decodeFromString(input[2]))
                val all = Campaign.Chapter.entries
                return "${Json.encodeToString(p)} ${all.filter(p::isOpen).joinToString(",") { it.id }} " +
                    "${dash(all.filter(p::isFinished).joinToString(",") { it.id })} ${dash(Tactic.entries.filter(p::isAcquired).joinToString(",") { it.id })}"
            }
            "suivant" -> {
                val s = CoachSolver(Grid.parse(name)!!)
                val allowed = Campaign.Chapter.fromId(input[2])!!.learned
                val out = ArrayList<String>()
                while (true) {
                    val step = s.nextStep(among = allowed) ?: break
                    out.add(step.tactic.id)
                    s.apply(step)
                }
                return (if (s.isSolved) out else out + "bloqué").joinToString(",")
            }
            else -> error(input[0])
        }
    }

    @Test fun corpusMatches() {
        val file = generateSequence(File("").absoluteFile) { it.parentFile }.map { File(it, "tools/campagne-corpus.txt") }.first { it.isFile }
        val lines = file.readLines().filter { it.isNotEmpty() && !it.startsWith("#") }
        // Le corpus couvre tout : chaque technique, chaque chapitre, chaque verdict. Coupé, il ne doit pas passer.
        assertTrue(lines.size > 1900)
        for (t in Tactic.entries) assertTrue(t.id, lines.any { it.startsWith("lecon ${t.id} ") })
        for (c in Campaign.main) for (kind in listOf("melange", "grille")) assertTrue("$kind ${c.id}", lines.any { it.startsWith("$kind ${c.id} ") })
        for (v in Verdict.entries) assertTrue(v.id, lines.any { it.startsWith("juge ") && " > ${v.id} " in it })
        val wrong = ArrayList<String>()
        for (line in lines) {
            val (input, expected) = line.split(" > ")
            val now = runCatching { answer(input.split(" ")) }.getOrElse { it.toString() }
            if (now != expected) wrong.add("$input\nattendu $expected\nobtenu  $now")
        }
        assertTrue("${wrong.size} ligne(s) différente(s) de Swift :\n" + wrong.take(5).joinToString("\n"), wrong.isEmpty())
    }
}

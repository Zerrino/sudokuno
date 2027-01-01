package com.alexafer.sudokuno.kit

import com.alexafer.sudokuno.kit.coach.GridSymmetry
import com.alexafer.sudokuno.kit.coach.PracticeBank
import com.alexafer.sudokuno.kit.coach.PracticeExercise
import com.alexafer.sudokuno.kit.coach.PracticeMove
import com.alexafer.sudokuno.kit.coach.PracticeStatus
import com.alexafer.sudokuno.kit.coach.PracticeUsage
import com.alexafer.sudokuno.kit.coach.Tactic
import com.alexafer.sudokuno.kit.coach.needsSymmetry
import com.alexafer.sudokuno.kit.coach.onDemand
import com.alexafer.sudokuno.kit.coach.searchOrder
import com.alexafer.sudokuno.kit.coach.searchRank
import com.alexafer.sudokuno.kit.coach.tiedTogether
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * Les exercices par technique, traduction de PracticeBankTests.swift et PracticeCorpusTests.swift. La banque
 * `tools/coach/banque/practice-bank.txt` est commune à iOS et Android. Le corpus `tools/exercices-corpus.txt` est calculé par le
 * moteur Swift (format : PracticeCorpusTests.swift) : ne jamais le modifier d'ici, corriger le Kotlin.
 * Le rejeu de chaque exercice depuis ses départs (usages, techniques plus simples) reste côté Swift.
 */
class PracticeBankTest {
    private companion object {
        fun tool(path: String): File = generateSequence(File("").absoluteFile) { it.parentFile }.map { File(it, "tools/$path") }.first { it.isFile }
        val bank by lazy { PracticeBank(tool("coach/banque/practice-bank.txt").readText()) }
    }

    private fun shelf(t: Tactic) = bank.shelves.getValue(t).exercises

    private fun solution(e: PracticeExercise): Grid = Solver.solutions(e.givens, limit = 2)!!.single()

    // --- Corpus commun ---

    private fun drawLine(t: Tactic, seed: ULong): String {
        val d = bank.draw(t, seed) ?: return "${t.id} $seed -"
        return "${t.id} $seed ${d.index} ${if (d.isVariant) 1 else 0} ${d.exercise.line("")}"
    }

    private fun moveLine(name: String, seed: ULong): String {
        val symmetry = when (name) {
            "aucune" -> null
            "halfTurn" -> GridSymmetry.HALF_TURN
            "diagonal" -> GridSymmetry.DIAGONAL
            "antidiagonal" -> GridSymmetry.ANTIDIAGONAL
            "quarterTurn" -> GridSymmetry.QUARTER_TURN
            else -> error(name)
        }
        val rng = SeededRandom(seed)
        val m = PracticeMove(symmetry, rng)
        return "mouvement $name $seed ${m.digits.drop(1).joinToString("")} ${m.source.joinToString(",")} ${rng.nextBelow(1_000_000)}"
    }

    @Test fun corpusMatches() {
        val lines = tool("exercices-corpus.txt").readLines().filter { it.isNotEmpty() && !it.startsWith("#") }
        val seeds = HashMap<String, HashSet<String>>()
        val wrong = ArrayList<String>()
        var plain = 0
        for (line in lines) {
            val p = line.split(" ")
            val isMove = p[0] == "mouvement"
            val now = if (isMove) moveLine(p[1], p[2].toULong()) else drawLine(Tactic.fromId(p[0])!!, p[1].toULong())
            if (now != line) wrong.add("attendu $line\nobtenu  $now")
            seeds.getOrPut(if (isMove) p[1] else p[0]) { HashSet() }.add(if (isMove) p[2] else p[1])
            if (!isMove && p[3] == "0") plain++
        }
        assertTrue("${wrong.size} ligne(s) différente(s) de Swift :\n" + wrong.take(5).joinToString("\n"), wrong.isEmpty())
        for (name in Tactic.entries.map { it.id } + listOf("aucune", "halfTurn", "diagonal", "antidiagonal", "quarterTurn")) {
            assertTrue(name, (seeds[name]?.size ?: 0) >= 3)
        }
        assertTrue(plain > 0)
    }

    // --- La banque livrée ---

    @Test fun everyTacticHasExercises() {
        assertEquals(0, bank.rejected)
        for (t in Tactic.entries) {
            val shelf = bank.shelves.getValue(t)
            assertTrue(t.id, shelf.exercises.size >= if (shelf.status == PracticeStatus.LIMITED) 15 else 30)
            assertEquals(t.id, shelf.exercises.size, shelf.exercises.toSet().size)
            assertTrue(t.id, shelf.exercises.all { it.tactic == t })
        }
    }

    /** Chaque exercice, sans exception : la ligne se relit et se réécrit à l'identique, et le moteur Kotlin retrouve le coup écrit. */
    @Test fun everyMoveIsFoundAgain() {
        val written = tool("coach/banque/practice-bank.txt").readLines().filter { it.isNotEmpty() && it[0] != '#' && it[0] != '@' }
        val all = Tactic.entries.flatMap { t -> shelf(t) }
        assertEquals(written.size, all.size)
        // L'origine n'est pas gardée à la lecture : on compare sans elle.
        fun withoutOrigin(line: String) = line.split(";").filterIndexed { i, _ -> i != 2 }
        val lines = written.associateBy(::withoutOrigin)
        val wrong = ArrayList<String>()
        for (e in all) {
            val line = lines[withoutOrigin(e.line(""))]
            if (line == null || PracticeExercise.parse(e.tactic, line) != e) wrong.add("réécriture : $e")
            val solution = solution(e)
            // Dernière étape : à longueur égale, une autre technique peut passer devant. On demande alors celle de l'exercice.
            val s = e.step(solution) ?: e.solver.step(e.tactic, solution).takeIf { e.tactic in Tactic.tiedTogether }
            if (s == null || s.tactic != e.tactic || s.placements != e.placements || s.eliminations != e.eliminations) wrong.add("coup : $e")
        }
        assertTrue("${wrong.size} exercice(s)\n" + wrong.take(5).joinToString("\n"), wrong.isEmpty())
    }

    // --- Tirage ---

    @Test fun drawsAlwaysHoldTheTactic() {
        for (t in Tactic.entries) {
            val puzzles = HashSet<Grid>()
            for (seed in 100uL until 104uL) {
                val name = "${t.id} $seed"
                val d = bank.draw(t, seed)!!
                val e = d.exercise
                assertEquals(name, t, d.step.tactic)
                assertEquals(name, solution(e), d.solution)
                assertTrue(name, d.step.placements == e.placements && d.step.eliminations == e.eliminations)
                assertTrue(name, e.placements.isNotEmpty() || e.eliminations.isNotEmpty())
                for (p in e.placements) assertTrue(name, e.values[p.cell] == 0 && d.solution[p.cell] == p.digit)
                for (x in e.eliminations) assertTrue(name, e.candidates[x.cell] and Sudoku.bit(x.digit) != 0 && d.solution[x.cell] != x.digit)
                // Ce que l'usage promet encore après transformation.
                if (e.usage != PracticeUsage.PRESENT && t !in Tactic.onDemand) assertEquals(name, t, e.solver.nextStep(solution = d.solution)?.tactic)
                // Même graine, même exercice.
                val again = bank.draw(t, seed)!!
                assertTrue(name, again.exercise == e && again.index == d.index && again.isVariant == d.isVariant)
                puzzles.add(e.givens)
            }
            assertTrue(t.id, puzzles.size > 2)
        }
    }

    /** Une transformation garde la grille valide, son unicité et la validité des candidats, et garde la symétrie quand il le faut. */
    @Test fun movesKeepTheLogic() {
        for (t in listOf(Tactic.NAKED_PAIR, Tactic.X_WING, Tactic.UNIQUE_RECTANGLE_1, Tactic.GURTH_SYMMETRY, Tactic.ANTI_GURTH)) {
            for ((i, e) in shelf(t).take(6).withIndex()) {
                val move = PracticeMove(e, SeededRandom(i.toULong()))
                val new = move.apply(e)
                val solution = Grid(move.apply(solution(e).cells))
                assertTrue(move.source.toSet().size == 81 && solution.isConsistent && solution.isFilled)
                assertEquals(solution, solution(new))
                assertEquals(e.givens.clueCount, new.givens.clueCount)
                for (c in 0 until 81) assertTrue(if (new.values[c] != 0) new.values[c] == solution[c] else new.candidates[c] and Sudoku.bit(solution[c]) != 0)
                for ((a, b) in e.eliminations.zip(new.eliminations)) {
                    assertTrue(move.source[b.cell] == a.cell && move.digits[a.digit] == b.digit && new.candidates[b.cell] and Sudoku.bit(b.digit) != 0)
                }
                if (t.needsSymmetry) assertEquals(PracticeMove.closestSymmetry(e.givens), PracticeMove.closestSymmetry(new.givens))
                assertNotNull(t.id, new.solver.step(t, solution))
            }
        }
    }

    /** Dernière étape du moteur : une variante ne promet que la présence. */
    @Test fun lastStageVariantsPromiseLess() {
        for (t in listOf(Tactic.KRAKEN_FISH, Tactic.UNIT_FORCING_CHAIN)) {
            val e = shelf(t).first { it.usage != PracticeUsage.PRESENT }
            assertEquals(t.id, PracticeUsage.PRESENT, PracticeMove(e, SeededRandom(5uL)).apply(e).usage)
        }
        val fish = shelf(Tactic.X_WING).first { it.usage != PracticeUsage.PRESENT }
        assertEquals(fish.usage, PracticeMove(fish, SeededRandom(5uL)).apply(fish).usage)
    }

    // --- Banque abîmée ---

    /** Jamais une grille sans la technique : un coup impossible est sauté, et s'il n'y a rien d'autre, le tirage rend `null`. */
    @Test fun neverAGridWithoutTheTactic() {
        val good = shelf(Tactic.X_WING).first()
        val other = shelf(Tactic.FULL_HOUSE).first()
        assertNull(other.solver.step(Tactic.X_WING))
        fun of(vararg l: PracticeExercise) = PracticeBank("@xWing NOUVELLES\n" + l.joinToString("") { it.line("h") + "\n" })
        assertNull(of(other).draw(Tactic.X_WING, 1uL))
        for (seed in 0uL until 20uL) {
            val d = of(other, good, other).draw(Tactic.X_WING, seed)!!
            assertTrue(d.index == 1 && d.step.tactic == Tactic.X_WING)
        }
        assertNull(PracticeBank("").draw(Tactic.X_WING, 1uL))
    }

    /** Un coup contraire à la solution n'est jamais rendu, même si le moteur le propose : ici, l'état a perdu un candidat juste. */
    @Test fun aWrongMoveIsRefused() {
        val e = shelf(Tactic.NAKED_SINGLE).first()
        val solution = solution(e)
        assertNotNull(PracticeBank.check(e, solution))
        val p = e.placements.single()
        val wrong = Grid(IntArray(81) { if (it == p.cell) p.digit % 9 + 1 else solution[it] })
        assertNull(PracticeBank.check(e, wrong))
        val x = shelf(Tactic.X_WING).first()
        val gone = x.eliminations.first()
        val other = Grid(IntArray(81) { if (it == gone.cell) gone.digit else solution(x)[it] })
        assertNotNull(PracticeBank.check(x, solution(x)))
        assertNull(PracticeBank.check(x, other))
    }

    @Test fun damagedLinesAreRefused() {
        val line = shelf(Tactic.X_WING).first().line("h")
        assertNotNull(PracticeExercise.parse(Tactic.X_WING, line))
        val parts = line.split(";")
        val faults = listOf(
            0 to "z", 1 to "inconnue", 3 to parts[3].dropLast(1), 3 to "zz" + parts[3].drop(2), 3 to "00" + parts[3].drop(2),
            3 to "g0" + parts[3].drop(2), 3 to "gg" + parts[3].drop(2), 3 to "hq" + parts[3].drop(2), 4 to "", 4 to "-019", 4 to "+111", 4 to "-11",
        )
        for ((i, bad) in faults) assertNull("$i $bad", PracticeExercise.parse(Tactic.X_WING, parts.toMutableList().also { it[i] = bad }.joinToString(";")))
        assertNull(PracticeExercise.parse(Tactic.X_WING, "$line;"))
        val bank = PracticeBank("# x\n@inconnue NOUVELLES\n$line\n@xWing NOUVELLES\r\n$line\r\nabîmée\n")
        assertEquals(3, bank.rejected)
        assertEquals(setOf(Tactic.X_WING), bank.shelves.keys)
        assertEquals(1, bank.shelves.getValue(Tactic.X_WING).exercises.size)
    }

    // --- Ordre du moteur ---

    @Test fun searchOrderIsComplete() {
        assertEquals(Tactic.entries.size, Tactic.searchOrder.size)
        assertEquals(Tactic.entries.toSet(), Tactic.searchOrder.toSet())
        for ((i, t) in Tactic.searchOrder.withIndex()) assertEquals(i, t.searchRank)
        assertTrue(Tactic.CLUE_COVER.searchRank < Tactic.X_WING.searchRank && Tactic.CLUE_COVER > Tactic.X_WING)
        assertTrue(Tactic.KRAKEN_FISH in Tactic.tiedTogether && Tactic.CONTRADICTION_CHAIN in Tactic.tiedTogether)
        for (t in Tactic.onDemand) for (e in shelf(t).take(5)) assertFalse(t.id, e.solver.nextStep()?.tactic == t)
    }
}

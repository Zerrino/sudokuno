package com.alexafer.sudokuno.kit

import com.alexafer.sudokuno.kit.coach.Beat
import com.alexafer.sudokuno.kit.coach.Coach
import com.alexafer.sudokuno.kit.coach.CoachSolver
import com.alexafer.sudokuno.kit.coach.CoachStep
import com.alexafer.sudokuno.kit.coach.InferenceLink
import com.alexafer.sudokuno.kit.coach.LinkReason
import com.alexafer.sudokuno.kit.coach.Say
import com.alexafer.sudokuno.kit.coach.Tactic
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * Le moteur du Coach, traduction de CoachTests.swift. Le corpus `tools/coach-corpus.txt` est commun à iOS et Android :
 * une grille par ligne, suivie de deux empreintes (résolution complète, puis chaque technique essayée isolément), textes
 * d'explication compris. Il est calculé par le moteur Swift : ne jamais le modifier d'ici, corriger le Kotlin.
 */
class CoachTest {
    // --- Empreinte ---

    private fun text(a: Say.Arg): String = when (a) {
        is Say.Arg.Digit -> "d${a.digit}"
        is Say.Arg.Digits -> "D" + a.digits.joinToString(".")
        is Say.Arg.Cell -> "c${a.cell}"
        is Say.Arg.Cells -> "C" + a.cells.joinToString(".")
        is Say.Arg.Zone -> "u${a.unit}"
        is Say.Arg.Zones -> "U" + a.units.joinToString(".")
        is Say.Arg.Count -> "n${a.number}"
        is Say.Arg.Node -> "N${a.node.digit}@" + a.node.cells.cells.joinToString(".")
        is Say.Arg.Color -> "k${a.side}"
    }

    private fun refs(r: List<CandidateRef>) = r.joinToString(",") { "${it.cell}-${it.digit}" }

    /** Un tableau d'entiers comme Swift l'écrit, sans les espaces. */
    private fun ints(v: List<Int>) = v.joinToString(",", "[", "]")

    private fun text(s: CoachStep): String = buildString {
        append("${s.tactic.id}|${if (s.isRing) 1 else 0}|")
        append(s.placements.joinToString(",") { "${it.cell}=${it.digit}" }).append("|").append(refs(s.eliminations))
        for (b in s.beats) {
            append("|${b.role.id}:")
            append(b.lines.joinToString("/") { l -> l.key + "{" + l.args.joinToString(";") { text(it) } + "}" })
            val p = b.paint
            append("#${ints(p.units)}#${ints(p.cells)}#${ints(p.otherCells)}#${refs(p.on)}#${refs(p.off)}#${p.links.size}")
        }
    }

    /** FNV-1a, 64 bits, sur l'UTF-8. */
    private class Fnv {
        private var h = 0xcbf29ce484222325uL
        fun add(s: String) { for (b in s.toByteArray(Charsets.UTF_8)) h = (h xor b.toUByte().toULong()) * 0x100000001b3uL }
        val hex: String get() = h.toString(16).padStart(16, '0')
    }

    private fun solution(grid: Grid): Grid = Solver.solutions(grid, limit = 2)!!.first()

    /** Durées de recherche, en nanosecondes, avec la technique trouvée. */
    private val times = ArrayList<Pair<Long, String>>()

    /** Techniques rencontrées dans le corpus. */
    private val seen = HashSet<Tactic>()

    private fun solveSignature(grid: Grid): String {
        val f = Fnv()
        var last = System.nanoTime()
        val e = Coach.explain(grid, solution(grid)) {
            times.add(System.nanoTime() - last to "${it.tactic?.id}")
            val step = it.step!!
            f.add(text(step))
            seen.add(step.tactic)
            last = System.nanoTime()
            true
        }!!
        assertEquals(0, e.reveals)
        assertEquals(e.steps.size, e.tactics.sumOf { it.second })
        return "${e.steps.size}-${f.hex}"
    }

    /** Chaque technique, une par une, sur les deux premiers états où les singletons ne suffisent plus. */
    private fun toolboxSignature(grid: Grid): String {
        val solution = solution(grid)
        val solver = CoachSolver(grid)
        val f = Fnv()
        var states = 0
        var found = 0
        while (states < 2 && !solver.isSolved) {
            val step = solver.nextStep(solution = solution) ?: break
            if (step.placements.isEmpty()) {
                states++
                for (t in Tactic.entries) {
                    if (t == Tactic.FORCING_CHAIN || t == Tactic.FORCING_NET) continue
                    val s = solver.step(t) ?: continue
                    seen.add(t)
                    found++
                    f.add(text(s))
                    check(s, solver, solution)
                }
            }
            solver.apply(step)
        }
        return "$found-${f.hex}"
    }

    // --- Vérification indépendante ---

    /** Le coup est juste, utile, et chaque lien se vérifie avec des listes ordinaires (aucune fonction du Coach). */
    private fun check(s: CoachStep, solver: CoachSolver, solution: Grid) {
        val c = solver.candidates
        val name = s.tactic.id
        assertTrue(name, s.placements.isNotEmpty() || s.eliminations.isNotEmpty())
        assertEquals(name, s.eliminations.size, s.eliminations.toSet().size)
        for (p in s.placements) assertTrue(name, solution[p.cell] == p.digit && solver.values[p.cell] == 0)
        for (e in s.eliminations) assertTrue(name, solution[e.cell] != e.digit && c[e.cell] and Sudoku.bit(e.digit) != 0)
        assertTrue(name, s.beats.first().role == Beat.Role.LOOK && s.beats.last().role == Beat.Role.CONCLUDE)
        for (chain in listOf(s.links) + s.branches) {
            for ((a, b) in chain.zipWithNext()) assertTrue(name, a.to == b.from && a.isStrong != b.isStrong)
            for (l in chain) assertTrue("$name $l", isValid(l, c))
        }
        for (b in s.beats) for (l in b.lines) for (i in 0 until 9) {
            assertEquals(l.key, i < l.args.size, l.key.contains("%${i + 1}\$@"))
        }
    }

    private fun isValid(l: InferenceLink, c: IntArray): Boolean {
        val a = l.from.cells.cells.toSet()
        val b = l.to.cells.cells.toSet()
        val da = l.from.digit
        val db = l.to.digit
        fun has(x: Int, d: Int) = c[x] and Sudoku.bit(d) != 0
        fun kinds(cells: List<Int>, of: (Int) -> Int) = cells.map(of).toSet().size
        if (!a.all { has(it, da) } || !b.all { has(it, db) }) return false
        if (!l.isStrong) {
            return if (da == db) a.all { x -> b.all { it in Sudoku.peers[x] } } else a == b && a.size == 1
        }
        return when (val r = l.reason) {
            is LinkReason.Cell -> a == setOf(r.cell) && b == setOf(r.cell) && da != db && c[r.cell] == (Sudoku.bit(da) or Sudoku.bit(db))
            is LinkReason.Zone -> da == db && Sudoku.units[r.unit].filter { has(it, da) }.toSet() == a + b
            is LinkReason.LockedSet -> {
                val cells = r.cells.cells
                val mask = cells.fold(0) { m, x -> m or c[x] }
                Sudoku.units.any { u -> cells.all { it in u } } && r.digits.size == cells.size + 1 && Sudoku.digits(mask).toList() == r.digits &&
                    da != db && cells.filter { has(it, da) }.toSet() == a && cells.filter { has(it, db) }.toSet() == b
            }
            is LinkReason.Rectangle -> {
                val cells = r.cells.cells
                val ab = Sudoku.bit(r.digits[0]) or Sudoku.bit(r.digits[1])
                cells.size == 4 && kinds(cells, Sudoku::row) == 2 && kinds(cells, Sudoku::col) == 2 && kinds(cells, Sudoku::box) == 2 &&
                    cells.all { c[it] and ab == ab } && cells.fold(0) { m, x -> m or c[x] } and ab.inv() == (Sudoku.bit(da) or Sudoku.bit(db)) &&
                    cells.filter { has(it, da) }.toSet() == a && cells.filter { has(it, db) }.toSet() == b
            }
            LinkReason.Sight -> false
        }
    }

    // --- Tests ---

    /** Le corpus, cherché en remontant depuis le dossier du module. */
    private fun corpus(): List<String> {
        val file = generateSequence(File("").absoluteFile) { it.parentFile }.map { File(it, "tools/coach-corpus.txt") }.first { it.isFile }
        return file.readLines(Charsets.UTF_8).filter { it.isNotEmpty() && !it.startsWith("#") }
    }

    @Test fun corpusMatches() {
        val lines = corpus()
        assertTrue(lines.size >= 30)
        val wrong = ArrayList<String>()
        var solving = 0L
        var toolbox = 0L
        for (line in lines) {
            val parts = line.split(" ")
            val grid = Grid.parse(parts[0])!!
            val t0 = System.nanoTime()
            val solve = solveSignature(grid)
            val t1 = System.nanoTime()
            val tools = toolboxSignature(grid)
            solving += t1 - t0
            toolbox += System.nanoTime() - t1
            if (parts.drop(1) != listOf(solve, tools)) wrong.add("${parts[0]} attendu ${parts.drop(1)} obtenu [$solve, $tools]")
        }
        val slowest = times.sortedByDescending { it.first }.take(5).joinToString { "${it.second} ${it.first / 1_000_000} ms" }
        println("Coach : ${lines.size} grilles, ${times.size} coups ; résolutions ${solving / 1_000_000} ms, techniques isolées ${toolbox / 1_000_000} ms ; plus lents : $slowest")
        assertTrue("${wrong.size} grille(s) différente(s) de Swift :\n" + wrong.joinToString("\n"), wrong.isEmpty())
        assertEquals("chaque technique doit apparaître dans le corpus", emptyList<Tactic>(), Tactic.entries - seen)
    }

    /** Grilles générées : résolues, chaque coup vérifié, et sans jamais recourir à l'absurde. */
    private fun generatedPuzzlesNeedNoContradiction(level: Level) {
        for (seed in 1..3) {
            val (puzzle, solution) = Generator.generate(level, SeededRandom((seed * 104_729).toULong()))!!
            val solver = CoachSolver(puzzle)
            while (!solver.isSolved) {
                val s = solver.nextStep(limit = Tactic.RECTANGLE_AIC) ?: break
                check(s, solver, solution)
                solver.apply(s)
            }
            assertEquals(solution, Grid(solver.values))
        }
    }

    @Test fun generatedFacile() = generatedPuzzlesNeedNoContradiction(Level.FACILE)
    @Test fun generatedMoyen() = generatedPuzzlesNeedNoContradiction(Level.MOYEN)
    @Test fun generatedDifficile() = generatedPuzzlesNeedNoContradiction(Level.DIFFICILE)
    @Test fun generatedExpert() = generatedPuzzlesNeedNoContradiction(Level.EXPERT)
    @Test fun generatedDiabolique() = generatedPuzzlesNeedNoContradiction(Level.DIABOLIQUE)

    /** Sans l'hypothèse de solution unique, aucune technique d'unicité n'apparaît. */
    @Test fun uniquenessCanBeTurnedOff() {
        val (puzzle, solution) = Generator.generate(Level.DIABOLIQUE, SeededRandom(11uL))!!
        val e = Coach.explain(puzzle, solution, uniqueness = false)!!
        assertTrue(e.tactics.none { it.first.needsUniqueness })
        assertEquals(0, e.reveals)
    }

    @Test fun easterMonsterHasItsLoop() {
        val step = CoachSolver(Legends.find("easter-monster")!!.givens).step(Tactic.SK_LOOP)
        assertNotNull(step)
        assertEquals(13, step!!.eliminations.size)
    }

    @Test fun wrongGridIsRefused() {
        val (puzzle, solution) = Generator.generate(Level.FACILE, SeededRandom(3uL))!!
        val wrong = puzzle.copy()
        val c = (0 until 81).first { wrong[it] != 0 }
        wrong[c] = wrong[c] % 9 + 1
        assertNull(Coach.explain(wrong, solution))
    }
}

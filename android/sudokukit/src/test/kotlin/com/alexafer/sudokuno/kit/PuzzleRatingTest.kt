package com.alexafer.sudokuno.kit

import com.alexafer.sudokuno.kit.coach.PuzzleCanon
import com.alexafer.sudokuno.kit.coach.PuzzleProfile
import com.alexafer.sudokuno.kit.coach.PuzzleProfile.Round
import com.alexafer.sudokuno.kit.coach.PuzzleRating
import com.alexafer.sudokuno.kit.coach.PuzzleVariant
import com.alexafer.sudokuno.kit.coach.Tactic
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * La note des grilles (`PuzzleRating`), traduction de PuzzleRatingTests.swift et PuzzleCorpusTests.swift.
 * Le corpus `tools/niveaux-corpus.txt` est calculé par le moteur Swift (format : PuzzleCorpusTests.swift) : ne jamais le
 * modifier d'ici, corriger le Kotlin.
 */
class PuzzleRatingTest {
    /** Les douze grilles et notes de `PuzzleRatingTests.pinned`. */
    private val pinned = listOf(
        Triple("7...6...414.5.978.5.6....29.15...938.982.146.467...21.85....6.3.726.5.416...4...2", 16, null),
        Triple(".5..7.8..237.......6423..1742138..6557..2..4898..6517234..5678.......631..8.9..5.", 12, null),
        Triple("7...6....1..5.978.5.6....2.......938..82.14..467.......5....6.3.726.5..1....4...2", 23, null),
        Triple(".915......56.42...8.......26.21.....3.......7.....94.34.......5...43.67......512.", 28, null),
        Triple("..71..89.4..8......59.6....175......3...1...9......165....4.57......2..3.42..36..", 38, Tactic.LOCKED_PAIR),
        Triple("6.48.1........3.18.31......36..1......2...8......5..43......76.27.1........3.64.9", 33, Tactic.POINTING),
        Triple("78.3.91.2..56...3..3...1..........19.18...42.67..........2...9..9...52..3.28.4.61", 47, Tactic.XY_WING),
        Triple("...5.....1.48...6..72.3...5.6.3.4..7..8...1..5..6.9.4.3...6.28..4...86.1.....3...", 48, Tactic.W_WING),
        Triple("78.3.9..2..56...3..3...1..........19.18...42.67..........2...9..9...52..3..8.4.61", 54, Tactic.ALIGNED_PAIR),
        Triple("....7..49....928..3.8....7.13....5....9...2....6....37.6....4.3..261....95..4....", 54, Tactic.AIC),
        Triple(".51...42.4....5.1..7..3...5....49..1..8...3..1..67....2...9..4..1.2....9.94...57.", 62, Tactic.ALIGNED_TRIPLE),
        Triple("....3.6..94....5....31..8....7.83..4...7.1...8..49.7....1..62....9....56..8.1....", 61, Tactic.ALIGNED_TRIPLE),
    )

    private fun line(grid: Grid, seed: ULong): String {
        val solution = Solver.solve(grid)!!
        val canon = PuzzleCanon.canonical(grid, solution)
        val profile = PuzzleProfile.of(grid, solution)
        val rating = PuzzleRating.of(profile)
        val rounds = profile.rounds.joinToString(",") { "${it.kind.name.lowercase()}${it.placed}/${it.options}/${it.empty}" }
        val passages = profile.passages.joinToString(",") { p -> p.tactics.joinToString("+") { it.id } + ":${p.beats}/${p.empty}" }
        val rng = SeededRandom(seed)
        val variants = List(2) { PuzzleVariant(rng).apply(grid).string }
        return (listOf(grid.string, seed.toString(), canon.puzzle.string, canon.solution.string, rounds.ifEmpty { "-" }, passages.ifEmpty { "-" },
            rating?.effort?.toString() ?: "-", rating?.let { "${it.tenths}/${it.passagesAtLevel}/${if (it.usesLastResort) 1 else 0}" } ?: "-",
            rating?.hardest?.id ?: "-") + variants).joinToString(" ")
    }

    @Test fun corpusMatches() {
        val file = generateSequence(File("").absoluteFile) { it.parentFile }.map { File(it, "tools/niveaux-corpus.txt") }.first { it.isFile }
        val lines = file.readLines(Charsets.UTF_8).filter { it.isNotEmpty() && !it.startsWith("#") }
        assertTrue(lines.size >= 300)
        val wrong = ArrayList<String>()
        for (line in lines) {
            val expected = line.split(" ")
            val now = line(Grid.parse(expected[0])!!, expected[1].toULong()).split(" ")
            // L'effort est comparé comme nombre, au bit près : Java et Swift peuvent l'écrire autrement.
            val same = expected.size == now.size && expected.indices.all { i ->
                expected[i] == now[i] || i == 6 && "-" !in listOf(expected[i], now[i]) && expected[i].toDouble() == now[i].toDouble()
            }
            if (!same) wrong.add("attendu $line\nobtenu  ${now.joinToString(" ")}")
        }
        assertTrue("${wrong.size} grille(s) différente(s) de Swift :\n" + wrong.take(5).joinToString("\n"), wrong.isEmpty())
        val notes = lines.map { it.split(" ")[7] }
        assertEquals(('1'..'6').toSet(), notes.filter { it != "-" }.map { it[0] }.toSet())
        assertTrue("-" in notes)
        for (l in Legends.all) assertTrue(l.id, lines.any { it.startsWith(l.givens.string) })
    }

    @Test fun pinnedRatings() {
        for ((s, tenths, hardest) in pinned) {
            val g = Grid.parse(s)!!
            val r = PuzzleRating.of(g, Solver.solve(g)!!)!!
            assertEquals(s, tenths, r.tenths)
            assertEquals(s, hardest, r.hardest)
            assertEquals(s, tenths / 10 - 1, r.level.ordinal)
            assertFalse(s, r.usesLastResort)
        }
    }

    @Test fun sameRatingForEveryPresentation() {
        val rng = SeededRandom(11uL)
        for ((s, _, _) in pinned) {
            val g = Grid.parse(s)!!
            val sol = Solver.solve(g)!!
            val base = PuzzleRating.of(g, sol)
            val canon = PuzzleCanon.canonical(g, sol)
            repeat(6) {
                val t = GridTransform(rng)
                val c = PuzzleCanon.canonical(t.apply(g), t.apply(sol))
                assertEquals(canon.puzzle, c.puzzle)
                assertEquals(canon.solution, c.solution)
                assertEquals(base, PuzzleRating.of(t.apply(g), t.apply(sol)))
            }
        }
    }

    /** Une solution qui se superpose à elle-même a plusieurs présentations minimales : la grille départage. */
    @Test fun canonicalFormOfASymmetricSolution() {
        // Lignes décalées de 3 puis de 1 : cette solution a beaucoup de symétries.
        val sol = Grid(IntArray(81) { val r = it / 9; (r * 3 + r / 3 + it % 9) % 9 + 1 })
        assertTrue(sol.isConsistent)
        val g = sol.copy()
        for (i in listOf(0, 4, 13, 22, 40, 41, 57, 63, 70, 80)) g[i] = 0
        val canon = PuzzleCanon.canonical(g, sol)
        val rng = SeededRandom(3uL)
        repeat(40) {
            val t = GridTransform(rng)
            assertEquals(canon.puzzle, PuzzleCanon.canonical(t.apply(g), t.apply(sol)).puzzle)
        }
    }

    @Test fun variantKeepsSymmetryAndRating() {
        val rng = SeededRandom(5uL)
        for ((s, tenths, _) in pinned) {
            val g = Grid.parse(s)!!
            val sol = Solver.solve(g)!!
            assertTrue(PuzzleAnalysis.isSymmetric(g))
            val seen = HashSet<Grid>()
            repeat(5) {
                val v = PuzzleVariant(rng)
                val p = v.apply(g)
                val q = v.apply(sol)
                seen.add(p)
                assertTrue(PuzzleAnalysis.isSymmetric(p))
                assertTrue(q.isConsistent)
                assertEquals(listOf(q), Solver.solutions(p))
                assertEquals(tenths, PuzzleRating.of(p, q)!!.tenths)
            }
            assertEquals(5, seen.size)
        }
    }

    /** Les deux premiers niveaux : jamais un coup qui demande de noter des candidats. Facile : pas même un singleton nu. */
    @Test fun firstTwoLevelsNeedNoNotes() {
        val rng = SeededRandom(8uL)
        val seen = IntArray(3)
        repeat(150) {
            val (g, sol) = Generator.minimalPuzzle(rng)
            val p = PuzzleProfile.of(g, sol)
            val r = PuzzleRating.of(p)!!
            assertEquals(r.tenths < 30, p.passages.isEmpty())
            if (r.tenths < 20) assertTrue(p.rounds.none { it.kind == Round.Kind.NAKED })
            seen[minOf(r.tenths / 10, 3) - 1]++
        }
        assertTrue(seen.all { it > 5 })
    }

    /** Ni technique d'unicité, ni technique réservée aux fiches ; le dernier recours est signalé. */
    @Test fun neverNeedsUniquenessNorGuideOnlyTactics() {
        val reserved = setOf(Tactic.MUTANT_JELLYFISH, Tactic.SET_EQUIVALENCE, Tactic.BLOSSOM_LOOP)
        var lastResort = 0
        for (l in Legends.all.take(3)) {
            val p = PuzzleProfile.of(l.givens, Solver.solve(l.givens)!!)
            val used = p.passages.flatMap { it.tactics }
            assertTrue(used.none { it.needsUniqueness || it in reserved })
            val r = PuzzleRating.of(p)!!
            assertEquals(Level.LEGENDE, r.level)
            assertEquals(used.any { it > Tactic.FOUR_DIGIT_PATTERN }, r.usesLastResort)
            if (r.usesLastResort) lastResort++
        }
        assertTrue(lastResort > 0)
    }

    @Test fun scaleIsMonotone() {
        val levels = Tactic.entries.map { PuzzleRating.levelNumber(it) }
        assertEquals(levels.sorted(), levels)
        assertEquals(setOf(1, 3, 4, 5, 6), levels.toSet())
        for (tier in 1..6) {
            val p = (0..400 step 5).map { PuzzleRating.position(it.toDouble(), tier) }
            assertEquals(p.sorted(), p)
            assertTrue(p.all { it >= 0 && it < 1 })
        }
    }

    /** Les frontières exactes : les déplacer change les niveaux de toute la banque. */
    @Test fun tierBoundaries() {
        val edges = listOf(Tactic.NAKED_SINGLE to 1, Tactic.POINTING to 3, Tactic.ALMOST_LOCKED_TRIPLE to 3, Tactic.X_WING to 4, Tactic.BROKEN_WING to 4,
            Tactic.HIDDEN_QUAD to 5, Tactic.GROUPED_AIC to 5, Tactic.ALS_XY_WING to 6, Tactic.FORCING_NET to 6)
        for ((t, n) in edges) assertEquals(t.id, n, PuzzleRating.levelNumber(t))
    }

    /** Même courte, une grille qui demande un singleton nu n'est pas Facile ; ni une grille longue sans singleton nu. */
    @Test fun easyMeansNoNakedSingleAndLittleWork() {
        fun rate(kind: Round.Kind, rounds: Int, options: Int): Int =
            PuzzleRating.of(PuzzleProfile(41, List(rounds) { Round(kind, placed = 1, options = options, empty = 40) }, emptyList(), 0))!!.tenths
        assertTrue(rate(Round.Kind.BOX, rounds = 4, options = 9) < 20)
        assertTrue(rate(Round.Kind.LINE, rounds = 4, options = 9) < 20)
        assertTrue(rate(Round.Kind.NAKED, rounds = 1, options = 9) in 20 until 30)
        assertTrue(rate(Round.Kind.BOX, rounds = 16, options = 9) in 20 until 30)
        // Moins de chiffres trouvables à la fois : note plus haute.
        assertTrue(rate(Round.Kind.LINE, rounds = 10, options = 1) > rate(Round.Kind.LINE, rounds = 10, options = 6))
    }

    /** Une grille dont le Coach doit révéler un chiffre n'est pas notée. */
    @Test fun incompleteSolutionHasNoRating() {
        assertNull(PuzzleRating.of(PuzzleProfile(30, emptyList(), emptyList(), 1)))
    }

    /** « Dernier recours » commence exactement à BLOSSOM_LOOP : aucune grille du corpus n'a la première de ces techniques seule. */
    @Test fun lastResortBoundary() {
        for (t in Tactic.entries.filter { !it.isPlacement }) {
            val passage = PuzzleProfile.Passage(listOf(Tactic.POINTING, t), beats = 3, empty = 40)
            val r = PuzzleRating.of(PuzzleProfile(30, emptyList(), listOf(passage), 0))!!
            assertEquals(t.id, t.ordinal >= Tactic.BLOSSOM_LOOP.ordinal, r.usesLastResort)
        }
    }
}

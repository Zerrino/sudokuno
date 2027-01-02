package com.alexafer.sudokuno.kit

import com.alexafer.sudokuno.kit.coach.PuzzleRating
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * La banque des parties, la grille du jour de la liste et le code `SKN1-B-…`. Traduction de PuzzleBankTests.swift.
 * Le corpus `tools/puzzle-bank-corpus.txt` est calculé par le moteur Swift (`BANK_RECORD=1`) : ne jamais le modifier d'ici,
 * corriger le Kotlin.
 */
class PuzzleBankTest {
    private companion object {
        val bank get() = PuzzleBank.shared
        val daily get() = DailyList.file
        val levels = Level.generated

        /** Date d'essai, un mercredi. Ce n'est pas la date de bascule : elle n'est pas choisie. */
        val trial = DayStamp.of(2030, 1, 2)!!

        // Mêmes valeurs que Golden.swift.
        const val GOLDEN_FACILE = ".1.9..5..6.3.58...89.41..36.59.214..1..3.58...82.497..56..8...4...56...1.37..2.5."
        const val GOLDEN_DIFFICILE = "3..41.5.7.....84..5..7...2....92..4.9.......1.1..86....7...5..4..36.....1.4.97..2"
        const val GOLDEN_DIABOLIQUE = ".1..7......9.6...776.1..9...9.6....4.4.781.9.5....3.1...6..8.499...4.7......5..6."
        const val GOLDEN_DAILY = "561...7.3.9.7..65.38.....9....57...2...4.6...15..83.7..7.....49.15..2.6.9.6...5.."
        const val GOLDEN_DIABOLIQUE_V2 = ".146..2....72.5...5.....8.64....9....9.1.3.7....4....11.2.....4...8.29....8..476."
    }

    private fun grid(s: String): Grid = Grid.parse(s)!!

    private fun grids(f: PuzzleFile, section: PuzzleFile.Section): List<RatedGrid> = section.starts.map(f::puzzle)

    private fun check(g: Grid, tenths: Int, level: Level) {
        val solution = Solver.solutions(g, limit = 2)!!.single()
        val r = PuzzleRating.of(g, solution)!!
        assertEquals(g.string, tenths, r.tenths)
        assertEquals(g.string, level, r.level)
        assertFalse(g.string, r.usesLastResort)
        assertTrue(g.string, PuzzleAnalysis.isSymmetric(g))
    }

    private val codes: List<PuzzleCode.Bank> by lazy { levels.map { bank.draw(it, emptySet(), 21uL)!!.puzzle.code as PuzzleCode.Bank } }

    // --- Corpus commun ---

    /** La ligne que le moteur Kotlin écrirait à la place de celle-ci. */
    private fun recompute(line: String): String {
        val p = line.split(";")
        when (p[0]) {
            "fichier" -> {
                val f = mapOf("puzzle-bank" to bank.file, "daily-puzzles" to daily).getValue(p[1])
                return "fichier;${p[1]};${f.bytes.size};${PuzzleFile.checksum(f.bytes).toUInt()}"
            }
            "tirage" -> {
                val level = Level.entries[p[1].toInt()]
                val (from, to) = p[3].split("-").map { it.toInt() }
                val d = bank.draw(level, (from until to).map { bank.id(level, it) }.toSet(), p[2].toULong())!!
                assertEquals(level, d.puzzle.level)
                assertEquals(d.puzzle.givens, d.puzzle.code.grid)
                return "tirage;${p[1]};${p[2]};${p[3]};${d.id};${if (d.restarted) 1 else 0};${d.puzzle.rating};${d.puzzle.code.string};${d.puzzle.solution.string}"
            }
            "code" -> {
                val read = PuzzleCode.parse(p[1])
                return "code;${p[1]};${read?.string ?: ""};${if (read != null && PuzzleFactory.isConfirmed(read)) 1 else 0}"
            }
            "jour" -> {
                val r = DailyList.puzzle(DayStamp(p[2].toInt()), DayStamp(p[1].toInt()))
                return "jour;${p[1]};${p[2]};${r?.tenths ?: ""};${r?.givens?.string ?: ""}"
            }
            else -> error("Ligne inconnue : $line")
        }
    }

    @Test fun corpusMatches() {
        val file = generateSequence(File("").absoluteFile) { it.parentFile }.map { File(it, "tools/puzzle-bank-corpus.txt") }.first { it.isFile }
        val lines = file.readLines(Charsets.UTF_8).filter { it.isNotEmpty() && !it.startsWith("#") }
        // Un corpus coupé ne doit pas passer.
        assertEquals(mapOf("fichier" to 2, "tirage" to 20, "code" to 25, "jour" to 22), lines.groupingBy { it.substringBefore(";") }.eachCount())
        val wrong = lines.mapNotNull { l -> recompute(l).takeIf { it != l }?.let { "attendu $l\nobtenu  $it" } }
        assertTrue("${wrong.size} ligne(s) différente(s) de Swift :\n" + wrong.take(5).joinToString("\n"), wrong.isEmpty())
    }

    // --- Fichiers livrés ---

    @Test fun bankHasTwoThousandPuzzlesPerLevel() {
        assertEquals(PuzzleRating.VERSION, bank.file.ratingVersion)
        assertEquals(PuzzleRating.VERSION, daily.ratingVersion)
        assertEquals(listOf(1, 2, 3, 4, 5), bank.file.sections.map { it.level })
        for (l in levels) {
            assertEquals(2_000, bank.count(l))
            val notes = grids(bank.file, bank.file.sections[l.ordinal]).map { it.tenths }
            assertTrue(notes.all { it / 10 == l.ordinal + 1 })
            // Aucune note ne fait plus du quart d'un niveau.
            assertTrue(notes.groupingBy { it }.eachCount().values.all { it <= 500 })
        }
        assertEquals(0, bank.count(Level.LEGENDE))
    }

    @Test fun sampleKeepsItsPromise() {
        for (s in bank.file.sections) for (k in 7 until 2_000 step 401) {
            val p = bank.file.puzzle(s.starts[k])
            check(p.givens, p.tenths, Level.entries[s.level - 1])
        }
    }

    @Test fun noPuzzleIsGivenTwice() {
        val all = listOf(bank.file, daily).flatMap { f -> f.sections.flatMap { s -> grids(f, s).map { it.givens } } }
        assertEquals(11_512, all.size)
        assertEquals(all.size, all.toSet().size)
    }

    // --- Format ---

    @Test fun fileRoundTripAndDamage() {
        val full = Grid()
        full[0] = 9; full[80] = 1; full[7] = 8
        val wanted = listOf(
            1 to listOf(RatedGrid(full, 12), RatedGrid(grid(GOLDEN_FACILE), 17)), 5 to emptyList(), 0 to listOf(RatedGrid(grid(GOLDEN_DIABOLIQUE), 58)),
        )
        val bytes = PuzzleFile.encode(3, wanted)
        val f = PuzzleFile.parse(bytes)!!
        assertEquals(3, f.edition)
        assertEquals(wanted, f.sections.map { it.level to grids(f, it) })
        for (i in bytes.indices) {
            val b = bytes.copyOf()
            b[i] = (b[i].toInt() xor (1 shl (i % 8))).toByte()
            assertNull("octet $i", PuzzleFile.parse(b))
            assertNull("coupé à $i", PuzzleFile.parse(bytes.copyOf(i)))
        }
        assertNull(PuzzleFile.parse(bytes + 0))
        // Somme juste, mais contenu qui déborde : refusé sans planter.
        fun sealed(vararg b: Int) = PuzzleFile.parse(PuzzleFile.sealed("SKNB".toByteArray() + ByteArray(b.size) { b[it].toByte() }))
        assertNotNull(sealed(1, 1, 1, 0))
        assertNull(sealed(1, 1, 1, 9))
        assertNull(sealed(1, 1, 1, 1, 1, 0, 2))
        assertNull(sealed(2, 1, 1, 0))
        assertNull(sealed(1, 1, 1, 0, 7))
    }

    /** La relecture et l'écriture redonnent les fichiers livrés, à l'octet près. */
    @Test fun shippedFilesAreRewrittenIdentically() {
        for (f in listOf(bank.file, daily)) assertTrue(PuzzleFile.encode(f.edition, f.sections.map { it.level to grids(f, it) }).contentEquals(f.bytes))
    }

    // --- Tirage ---

    @Test fun drawIsDeterministicAndReadyToPlay() {
        for (l in levels) {
            val a = bank.draw(l, emptySet(), 5uL)!!
            val b = bank.draw(l, emptySet(), 5uL)!!
            assertEquals(a.id, b.id)
            assertEquals(a.puzzle, b.puzzle)
            assertFalse(a.restarted)
            assertNotEquals(a.puzzle, bank.draw(l, emptySet(), 6uL)!!.puzzle)
            assertEquals(l, a.puzzle.level)
            assertEquals(l, PuzzleBank.level(a.id))
            check(a.puzzle.givens, a.puzzle.rating!!, l)
            assertEquals(listOf(a.puzzle.solution), Solver.solutions(a.puzzle.givens))
            // Le code partagé rend la même grille, avec son niveau et sa note.
            assertEquals(a.puzzle, PuzzleFactory.make(PuzzleCode.parse(a.puzzle.code.string)!!))
        }
        assertNull(bank.draw(Level.LEGENDE, emptySet(), 1uL))
    }

    @Test fun neverRepeatsUntilTheLevelIsExhausted() {
        // Une petite banque : 40 grilles de deux niveaux.
        val f = bank.file
        val small = PuzzleFile.encode(2, listOf(0, 2).map { k -> f.sections[k].level to grids(f, f.sections[k]).take(40) })
        val bank = PuzzleBank(PuzzleFile.parse(small)!!)
        val given = mutableSetOf(-4, 7, 110_000, 230_999)
        val seen = HashSet<Int>()
        for (seed in 0 until 40) {
            val d = bank.draw(Level.DIFFICILE, given, seed.toULong())!!
            assertFalse(d.restarted)
            assertTrue(seen.add(d.id))
            assertEquals(Level.DIFFICILE, PuzzleBank.level(d.id))
            given.add(d.id)
        }
        // Édition 2, niveau 3, rangs 0 à 39 : une nouvelle édition ne réutilise jamais les identifiants de la précédente.
        assertEquals((230_000 until 230_040).toSet(), seen)
        val again = bank.draw(Level.DIFFICILE, given, 99uL)!!
        assertTrue(again.restarted)
        assertTrue(again.id in seen)
        // Ce que l'app doit faire alors : oublier ce niveau, garder le reste. La partie suivante ne redonne pas la même.
        given.removeAll { PuzzleBank.level(it) == Level.DIFFICILE }
        assertEquals(setOf(-4, 7, 110_000), given)
        given.add(again.id)
        for (seed in 0 until 39) {
            val d = bank.draw(Level.DIFFICILE, given, seed.toULong())!!
            assertFalse(d.restarted)
            assertTrue(given.add(d.id))
        }
        // L'autre niveau n'a rien perdu, et un niveau absent du fichier ne donne rien.
        assertFalse(bank.draw(Level.FACILE, given, 1uL)!!.restarted)
        assertNull(bank.draw(Level.EXPERT, emptySet(), 1uL))
        assertNull(PuzzleBank.level(-4))
        assertNull(PuzzleBank.level(7))
        assertNull(PuzzleBank.level(-130_000))
    }

    /** Toutes les grilles libres peuvent sortir, la première et la dernière comprises. */
    @Test fun lastFreePuzzleIsFound() {
        for (rank in listOf(0, 1_999)) {
            val wanted = bank.id(Level.FACILE, rank)
            val given = (0 until 2_000).map { bank.id(Level.FACILE, it) }.toSet() - wanted
            assertEquals(wanted, bank.draw(Level.FACILE, given, 3uL)!!.id)
        }
    }

    // --- Code B ---

    @Test fun bankCodeRoundTrip() {
        for (code in codes) {
            val s = code.string
            assertTrue(s.startsWith("SKN1-B-"))
            assertEquals(code, PuzzleCode.parse(s))
            assertEquals(code, PuzzleCode.parse(s.lowercase().replace("-", " ")))
            assertEquals(code, PuzzleCode.parse("SKN1" + s.drop(4).replace("0", "o").replace("1", "l")))
            assertEquals(code, PuzzleCode.parse("SKN1" + s.drop(4).replace("1", "i")))
            assertEquals(code, PuzzleCode.find("Essaie : $s !"))
            assertEquals(code, PuzzleCode.find("Essaie : ${s.replace("-", " ")} bonne chance"))
            assertEquals(code, PuzzleCode.find("https://sudokuno.app/p/?c=$s&t=402&h=1"))
            assertTrue(PuzzleAnalysis.isPlayable(code))
            assertTrue(PuzzleFactory.isConfirmed(code))
            assertEquals(code.grid, PuzzleCode.Custom(code.grid).grid)
            assertNull(PuzzleCode.LevelSeed(Level.FACILE, 1uL).grid)
            assertEquals(code.tenths / 10 - 1, code.level!!.ordinal)
            assertEquals(code.tenths, PuzzleFactory.make(code).rating)
        }
    }

    /** Chaque symbole, lettre du code comprise, remplacé par chacun des autres ; puis deux symboles échangés, un oublié, un de trop. */
    @Test fun everyTypoIsRefused() {
        for (code in codes) {
            val s = code.string
            val places = s.indices.filter { s[it] != '-' }
            for (k in places) {
                for (ch in PuzzleCode.ALPHABET) if (ch != s[k]) assertNull("$s : $k $ch", PuzzleCode.parse(s.replaceRange(k, k + 1, ch.toString())))
                assertNull("$s : $k oublié", PuzzleCode.parse(s.removeRange(k, k + 1)))
                assertNull("$s : $k doublé", PuzzleCode.parse(s.substring(0, k) + s[k] + s.substring(k)))
            }
            for (i in places) if (i >= 7) for (j in places) if (j > i && s[i] != s[j]) {
                val t = s.toCharArray()
                t[i] = s[j]
                t[j] = s[i]
                assertNull("$s : $i-$j", PuzzleCode.parse(String(t)))
            }
        }
    }

    /** La lettre d'un code créé changée en `B` : refusée aussi. */
    @Test fun createdCodeIsNeverReadAsABankCode() {
        for (s in listOf(GOLDEN_FACILE, GOLDEN_DIFFICILE, GOLDEN_DIABOLIQUE_V2, GOLDEN_DAILY)) {
            assertNull(PuzzleCode.parse(PuzzleCode.Custom(grid(s)).string.replace("-C-", "-B-")))
        }
    }

    /** Code bien formé, note fausse : même grille, jouée comme une grille créée. */
    @Test fun falseRatingIsNotTrusted() {
        for (code in codes) {
            val (g, t) = code
            for (lie in 1..5) if (lie != t / 10) {
                val fake = PuzzleCode.Bank(g, lie * 10 + 5)
                val read = PuzzleCode.parse(fake.string)!!
                assertEquals(fake, read)
                assertFalse(PuzzleFactory.isConfirmed(read))
                val p = PuzzleFactory.make(read)
                assertEquals(PuzzleFactory.make(PuzzleCode.Custom(g)), p)
                assertEquals(PuzzleCode.Custom(g), p.code)
                assertNull(p.rating)
            }
            // Même niveau, autre dixième : accepté.
            assertTrue(PuzzleFactory.isConfirmed(PuzzleCode.Bank(g, t / 10 * 10 + (t + 1) % 10)))
        }
        // Note hors des niveaux de la banque : pas un code.
        val g = grid(GOLDEN_FACILE)
        for (t in listOf(0, 9, 60, 69, 255)) assertNull("$t", PuzzleCode.parse(PuzzleCode.Bank(g, t).string))
        // Deux solutions, aucune solution : ni confirmé, ni jouable.
        val open = g.copy()
        for (c in 0 until 40) open[c] = 0
        val dead = Grid()
        for (c in 0 until 8) dead[c] = c + 1
        dead[17] = 9
        for (bad in listOf(open, dead)) {
            val code = PuzzleCode.parse(PuzzleCode.Bank(bad, 15).string)!!
            assertFalse(PuzzleAnalysis.isPlayable(code))
            assertFalse(PuzzleFactory.isConfirmed(code))
        }
        for (code in listOf(PuzzleCode.Custom(g), PuzzleCode.LevelSeed(Level.FACILE, 1uL), PuzzleCode.Daily(trial))) assertFalse(PuzzleFactory.isConfirmed(code))
    }

    /** Les anciens codes s'écrivent et se lisent comme avant ; aucune ancienne grille n'a de note. */
    @Test fun oldCodesAreUnchanged() {
        val old = listOf(
            PuzzleCode.LevelSeed(Level.FACILE, 1uL) to "SKN1-F-0000-0000-0000-1N", PuzzleCode.LevelSeed(Level.EXPERT, 987_654_321uL) to "SKN1-E-0000-000X-DWT5-H9",
            PuzzleCode.DiaboliqueV1(3uL) to "SKN1-X-0000-0000-0000-3F", PuzzleCode.Daily(DayStamp.of(2026, 11, 10)!!) to "SKN1-J-20261110",
            PuzzleCode.Custom(grid(GOLDEN_FACILE)) to "SKN1-C-A9B3-CVE9-CDSJ-4CB5-0GH9-4EY1-G4N4-10C1-4EW9-RCHB-K8M1-62GE",
        )
        for ((code, s) in old) {
            assertEquals(s, code.string)
            assertEquals(code, PuzzleCode.parse(s))
            assertNull(s, PuzzleFactory.make(code).rating)
        }
    }

    // --- Grille du jour ---

    /** Tant qu'aucune date n'est choisie, rien ne change : ancien chemin, pour toutes les dates. */
    @Test fun withoutADateTheOldPathIsUsed() {
        assertNull("date choisie : remplacer ce test par les grilles de la veille et du jour de bascule", DailyList.firstDay)
        for (n in listOf(0, 20_767, 22_000, 60_000)) {
            val day = DayStamp(n)
            assertNull(DailyList.puzzle(day))
            val p = PuzzleFactory.make(PuzzleCode.Daily(day))
            val old = PuzzleFactory.makeLevel(DailySchedule.level(day), DailySchedule.seed(day))
            assertEquals(old, p.givens to p.solution)
            assertEquals(DailySchedule.level(day), p.level)
            assertNull(p.rating)
        }
    }

    @Test fun listStartsOnTheChosenDay() {
        for (n in listOf(1, 2, 7, 1_512, 10_000)) assertNull(DailyList.puzzle(trial.adding(-n), trial))
        for (n in listOf(0, 1, 2, 3, 4, 5, 6, 700, 1_499)) {
            val day = trial.adding(n)
            val p = DailyList.puzzle(day, trial)!!
            check(p.givens, p.tenths, DailySchedule.level(day))
            val puzzle = PuzzleFactory.dailyPuzzle(day, p)
            assertEquals(PuzzleCode.Daily(day), puzzle.code)
            assertEquals(DailySchedule.level(day), puzzle.level)
            assertTrue(puzzle.solution.isFilled)
        }
    }

    /**
     * Quel que soit le jour de la semaine choisi : au moins 1 506 jours sans répétition, au niveau du jour ; puis les mêmes
     * grilles présentées autrement, sans fin.
     */
    @Test fun listLastsAndThenTurns() {
        val starts = daily.sections.single().starts
        assertEquals(216 * 7, starts.size)
        for (w in 0 until 7) {
            val first = trial.adding(w)
            val seen = HashSet<Grid>()
            for (n in 0 until 1_506) {
                val p = DailyList.puzzle(first.adding(n), first)!!
                assertEquals(DailySchedule.level(first.adding(n)).ordinal, p.tenths / 10 - 1)
                seen.add(p.givens)
            }
            assertEquals(1_506, seen.size)
        }
        for (n in listOf(1_510, 1_600, 3_100)) {
            val day = trial.adding(n)
            val p = DailyList.puzzle(day, trial)!!
            // La date d'essai est un mercredi : deux jours après le début de la liste.
            val base = daily.puzzle(starts[(n + 2) % 1_512])
            assertNotEquals(base.givens, p.givens)
            assertEquals(base.tenths, p.tenths)
            assertEquals(base.givens.clueCount, p.givens.clueCount)
            check(p.givens, p.tenths, DailySchedule.level(day))
        }
    }
}

package com.alexafer.sudokuno.kit

import com.alexafer.sudokuno.kit.coach.Beat
import com.alexafer.sudokuno.kit.coach.Campaign
import com.alexafer.sudokuno.kit.coach.Campaign.Chapter
import com.alexafer.sudokuno.kit.coach.CampaignBank
import com.alexafer.sudokuno.kit.coach.CampaignExercise
import com.alexafer.sudokuno.kit.coach.CampaignExercise.Aid
import com.alexafer.sudokuno.kit.coach.CampaignExercise.Role
import com.alexafer.sudokuno.kit.coach.CampaignJudge
import com.alexafer.sudokuno.kit.coach.CampaignJudgement
import com.alexafer.sudokuno.kit.coach.CampaignJudgement.Verdict
import com.alexafer.sudokuno.kit.coach.CampaignMove
import com.alexafer.sudokuno.kit.coach.CampaignProgress
import com.alexafer.sudokuno.kit.coach.CampaignProgress.Stage
import com.alexafer.sudokuno.kit.coach.CoachSolver
import com.alexafer.sudokuno.kit.coach.PracticeBank
import com.alexafer.sudokuno.kit.coach.PracticeExercise
import com.alexafer.sudokuno.kit.coach.PracticeMove
import com.alexafer.sudokuno.kit.coach.PracticeUsage
import com.alexafer.sudokuno.kit.coach.PuzzleVariant
import com.alexafer.sudokuno.kit.coach.Tactic
import com.alexafer.sudokuno.kit.coach.apply
import com.alexafer.sudokuno.kit.coach.nextStep
import com.alexafer.sudokuno.kit.coach.searchRank
import kotlinx.serialization.Serializable
import kotlinx.serialization.SerializationException
import kotlinx.serialization.json.Json
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * La campagne : plan, jugement, tirages, mélanges, grilles, progression. Traduction de CampaignTests.swift.
 * Restent côté Swift les contrôles du seul fichier `campaign.txt`, commun aux deux plateformes : ordre des exercices, parenté des
 * grilles. Les plus longs ne prennent ici qu'un échantillon : en entier, ils sont aussi côté Swift.
 */
class CampaignTest {
    private companion object {
        val bank get() = CampaignBank.shared
        val taught = Campaign.main.flatMap { it.tactics }

        /** Techniques dont la liste de coups vient d'une énumération (`tools/coach/campagne`), et pas seulement d'un sondage. */
        val listed = taught + listOf(
            Tactic.NAKED_QUAD, Tactic.HIDDEN_QUAD, Tactic.M_WING, Tactic.S_WING, Tactic.H_WING, Tactic.L_WING, Tactic.GROUPED_X_CHAIN,
            Tactic.SASHIMI_X_WING, Tactic.SASHIMI_SWORDFISH, Tactic.JELLYFISH, Tactic.FINNED_JELLYFISH, Tactic.SASHIMI_JELLYFISH,
            Tactic.UNIQUE_RECTANGLE_2, Tactic.UNIQUE_RECTANGLE_3, Tactic.UNIQUE_RECTANGLE_5, Tactic.UNIQUE_RECTANGLE_6,
            Tactic.ALS_W_WING, Tactic.ALS_CHAIN, Tactic.ALS_AIC, Tactic.RECTANGLE_AIC,
        )
    }

    private fun lessons(t: Tactic) = bank.lessons.getValue(t)
    private fun mixes(c: Chapter) = bank.mixes.getValue(c)
    private fun solution(e: PracticeExercise): Grid = Solver.solutions(e.givens, limit = 2)!!.single()

    /** L'exercice tel qu'il est rangé, sans transformation. */
    private fun raw(e: CampaignBank.Entry): PracticeExercise = checkNotNull(bank.state(e)) { "${e.tactic.id} ${e.id} : état introuvable, refaire campaign.txt" }

    private fun draw(t: Tactic, role: Role, p: CampaignProgress, seed: Int): CampaignExercise = bank.exercise(t, role, p, seed.toULong())!!

    // --- Plan ---

    @Test fun everyTacticIsInThePlanOnce() {
        val all = Chapter.entries.flatMap { it.tactics }
        assertEquals(124, all.size)
        assertEquals(Tactic.entries.toSet(), all.toSet())
        assertTrue(Campaign.main.size == 9 && taught.size == 40)
        assertTrue(Campaign.master.size == 8 && Campaign.master.sumOf { it.tactics.size } == 84)
        for (c in Chapter.entries) for (t in c.tactics) assertEquals(c, Campaign.chapter(of = t))
        assertEquals(200, Campaign.main.sumOf { it.tactics.size * (it.guidedCount + it.soloCount) })
        assertTrue(Campaign.main.sumOf { it.mixedCount } == 45 && Campaign.main.sumOf { it.gridCount } == 9)
        assertTrue(Campaign.master.all { it.guidedCount == 0 && it.soloCount == 3 && it.mixedCount == 0 && it.gridCount == 0 })
        // Ce qu'on a vu à chaque chapitre, et le chapitre d'avant.
        for ((i, c) in Campaign.main.withIndex()) {
            assertEquals(Campaign.main.getOrNull(i - 1), c.previous)
            assertEquals(c.previous?.learned.orEmpty() + c.tactics, c.learned)
        }
        for (c in Campaign.master) assertTrue(c.previous == null && c.learned == c.tactics)
        assertEquals(listOf(Chapter.FIRST_STEPS), Chapter.entries.filter { !it.showsCandidates })
    }

    /** Titres, ordre et effectifs, relus dans le plan validé. */
    @Test fun chaptersFollowTheDocument() {
        val file = generateSequence(File("").absoluteFile) { it.parentFile }.map { File(it, "ios/docs/coach/campagne.md") }.first { it.isFile }
        val rows = file.readLines().filter { it.startsWith("|") }.map { l -> l.trim('|').split("|").map { it.trim() } }
        for ((i, c) in Campaign.main.withIndex()) {
            assertEquals(c.id, c.tactics.joinToString(", ") { "`${it.id}`" }, rows.first { it[0] == "${i + 1}. ${c.title}" }[1])
        }
        for (c in Campaign.master) {
            val row = rows.first { it[0] == c.title }
            assertEquals(c.id, "${c.tactics.size}", row[1])
            for (t in row[2].split("`").mapNotNull(Tactic::fromId)) assertTrue("${c.id} ${t.id}", t in c.tactics)
        }
    }

    /** Ces noms sont dans les sauvegardes, communes aux deux plateformes : en changer un ferait perdre sa progression au joueur. */
    @Test fun identifiersNeverChange() {
        assertEquals(
            listOf(
                "firstSteps", "firstNotes", "groups", "oneDigit", "wings", "oneSolution", "fishAndColors", "lockedSets", "chains", "masterWings",
                "masterOneDigit", "masterFish", "masterUniqueness", "masterSymmetry", "masterSets", "masterExtreme", "masterLastResort",
            ),
            Chapter.entries.map { it.id },
        )
        assertEquals("811c9dc5", CampaignBank.hash(intArrayOf()))
        assertEquals("e40c292c", CampaignBank.hash(intArrayOf('a'.code)))
    }

    // --- Jugement, cas par cas ---

    private fun refs(vararg r: Pair<Int, Int>) = r.map { CandidateRef(it.first, it.second) }
    private fun cut(vararg r: Pair<Int, Int>) = CampaignMove(Tactic.NAKED_PAIR, eliminations = refs(*r))
    private fun put(t: Tactic, cell: Int, digit: Int) = CampaignMove(t, listOf(Placement(cell, digit)))

    /** Une petite position inventée : solution connue, candidats choisis à la main. */
    private class Board(vararg open: Pair<Int, List<Int>>) {
        private val solution = Grid.parse("534678912672195348198342567859761423426853791713924856961537284287419635345286179")!!
        private val candidates = IntArray(81).also { for ((c, ds) in open) it[c] = ds.sumOf(Sudoku::bit) }

        fun judge(place: List<CandidateRef>, out: List<CandidateRef>, vararg moves: CampaignMove) =
            CampaignJudge.judge(place.map { Placement(it.cell, it.digit) }, out, moves.asList(), candidates, solution)
    }

    @Test fun verdicts() {
        // Cases 0 (solution 5), 1 (3), 2 (4), 40 (5).
        val b = Board(0 to listOf(5, 1, 2), 1 to listOf(3, 1, 2), 2 to listOf(4, 1, 2, 8), 40 to listOf(5, 7, 9))
        val asked = cut(0 to 1, 1 to 1)
        val other = cut(2 to 8)
        fun judge(vararg out: Pair<Int, Int>) = b.judge(emptyList(), refs(*out), asked, other)
        assertEquals(CampaignJudgement(Verdict.NOTHING), judge())
        assertEquals(CampaignJudgement(Verdict.ASKED, asked), judge(0 to 1, 1 to 1))
        assertEquals(CampaignJudgement(Verdict.INCOMPLETE, asked, missing = refs(0 to 1)), judge(1 to 1))
        assertEquals(CampaignJudgement(Verdict.OTHER, other), judge(2 to 8))
        assertEquals(CampaignJudgement(Verdict.UNRELATED), judge(40 to 7))
        assertEquals(CampaignJudgement(Verdict.WRONG, wrong = refs(40 to 5)), judge(40 to 5))
        // Le coup est là : le reste, juste, ne l'annule pas. Mais un seul retrait faux suffit.
        assertEquals(CampaignJudgement(Verdict.ASKED, asked, extra = refs(40 to 7)), judge(0 to 1, 1 to 1, 40 to 7))
        assertEquals(CampaignJudgement(Verdict.WRONG, wrong = refs(40 to 5)), judge(0 to 1, 1 to 1, 40 to 5))
        // Un candidat déjà absent ne compte ni pour ni contre.
        assertEquals(Verdict.NOTHING, judge(0 to 9).verdict)
        // Ni un chiffre reposé dans une case déjà remplie.
        assertEquals(Verdict.NOTHING, b.judge(refs(80 to 9), refs(), asked, other).verdict)
        assertEquals(listOf(Verdict.ASKED, Verdict.OTHER), Verdict.entries.filter { it.succeeds })
    }

    @Test fun placingIsRemovingTheRest() {
        val b = Board(0 to listOf(5, 1), 1 to listOf(3, 1, 2), 2 to listOf(4), 10 to listOf(5, 7))
        // Le retrait demandé laisse un seul candidat : poser ce chiffre, c'est faire le coup.
        val cut = cut(0 to 1)
        assertEquals(Verdict.ASKED, b.judge(refs(0 to 5), refs(), cut).verdict)
        // Ce chiffre ferme aussi des places ailleurs : une conséquence, pas un retrait en plus.
        assertEquals(CampaignJudgement(Verdict.ASKED, cut), b.judge(refs(0 to 5), refs(10 to 5), cut))
        // Le coup demandé pose un chiffre : retirer tous les autres candidats revient au même, en retirer une partie le commence.
        val place = put(Tactic.BUG_PLUS_ONE, 1, 3)
        assertEquals(Verdict.ASKED, b.judge(refs(1 to 3), refs(), place).verdict)
        assertEquals(Verdict.ASKED, b.judge(refs(), refs(1 to 1, 1 to 2), place).verdict)
        assertEquals(CampaignJudgement(Verdict.INCOMPLETE, place, missing = refs(1 to 2)), b.judge(refs(), refs(1 to 1), place))
        // Un singleton n'a rien à retirer : il faut le poser.
        val single = put(Tactic.NAKED_SINGLE, 2, 4)
        assertEquals(Verdict.UNRELATED, b.judge(refs(), refs(1 to 1), single).verdict)
        assertEquals(Verdict.ASKED, b.judge(refs(2 to 4), refs(), single).verdict)
        assertEquals(Verdict.UNRELATED, b.judge(refs(0 to 5), refs(), single).verdict)
        assertEquals(CampaignJudgement(Verdict.WRONG, wrong = refs(2 to 8)), b.judge(refs(2 to 8), refs(), single))
        // Poser un chiffre juste trouvé autrement n'est pas « commencer » un coup qui touche la même case.
        assertEquals(Verdict.UNRELATED, b.judge(refs(1 to 3), refs(), cut(1 to 1, 10 to 7)).verdict)
    }

    @Test fun consequencesAreNotExtra() {
        // 5 en case 0 : les 5 des cases qu'elle voit tombent tout seuls.
        val b = Board(0 to listOf(5, 1), 3 to listOf(6, 5), 40 to listOf(5, 7))
        val place = put(Tactic.BUG_PLUS_ONE, 0, 5)
        assertEquals(CampaignJudgement(Verdict.ASKED, place), b.judge(refs(0 to 5), refs(3 to 5), place))
        // La conséquence d'un chiffre sans rapport ne commence pas un coup.
        assertEquals(Verdict.UNRELATED, b.judge(refs(0 to 5), refs(3 to 5), cut(3 to 5, 40 to 7)).verdict)
    }

    @Test fun halfOfTwoMovesIsIncomplete() {
        val b = Board(0 to listOf(5, 1, 2), 1 to listOf(3, 1, 2), 2 to listOf(4, 1, 2, 8))
        val asked = cut(0 to 1, 1 to 1)
        val other = cut(1 to 2, 2 to 2, 2 to 8)
        assertEquals(asked, b.judge(refs(), refs(0 to 1, 2 to 8), asked, other).move)
        assertEquals(CampaignJudgement(Verdict.INCOMPLETE, other, missing = refs(1 to 2)), b.judge(refs(), refs(0 to 1, 2 to 8, 2 to 2), asked, other))
        // À égalité, le coup demandé reste devant, même s'il lui manque plus ; entre deux autres coups, celui auquel il manque le moins.
        val long = cut(0 to 1, 1 to 1, 1 to 2)
        val short = cut(0 to 1, 2 to 1)
        assertEquals(long, b.judge(refs(), refs(0 to 1), long, short).move)
        assertEquals(short, b.judge(refs(), refs(0 to 1), cut(2 to 8), long, short).move)
        // Autant de manquants : le premier de la liste.
        assertEquals(asked, b.judge(refs(), refs(0 to 1), cut(2 to 8), asked, short).move)
        // Un coup qui pose un chiffre et retire dans la même case : ce qui manque n'est dit qu'une fois.
        val both = CampaignMove(Tactic.BUG_PLUS_ONE, listOf(Placement(1, 3)), refs(1 to 1))
        assertEquals(CampaignJudgement(Verdict.INCOMPLETE, both, missing = refs(1 to 1)), b.judge(refs(), refs(1 to 2), both))
    }

    // --- Jugement, sur toute la banque ---

    /** Chaque coup connu est accepté ; ses morceaux ne sont jamais « sans rapport » ni faux ; « faux » veut toujours dire contraire à la solution. */
    private fun checkJudge(x: CampaignExercise, seed: Int) {
        val p = x.practice
        val name = "${x.tactic.id} ${x.id}"

        /** La grille du joueur après ces gestes, comme l'écran la donne. */
        fun judge(place: List<Placement>, out: List<CandidateRef>): CampaignJudgement {
            val v = p.values.copyOf()
            val c = p.candidates.copyOf()
            for (a in place) { v[a.cell] = a.digit; c[a.cell] = 0 }
            for (r in out) c[r.cell] = c[r.cell] and Sudoku.bit(r.digit).inv()
            return x.judge(v, if (x.showsCandidates) c else null)
        }
        assertEquals(name, Verdict.NOTHING, judge(emptyList(), emptyList()).verdict)
        assertEquals(name, CampaignMove(x.step), x.moves[0])
        assertEquals(name, Verdict.ASKED, judge(x.step.placements, x.step.eliminations).verdict)
        for (m in x.moves) {
            assertTrue("$name $m : coup contraire à la solution", m.placements.all { x.solution[it.cell] == it.digit } &&
                m.eliminations.all { x.solution[it.cell] != it.digit && p.candidates[it.cell] and Sudoku.bit(it.digit) != 0 })
            val whole = judge(m.placements, m.eliminations)
            assertTrue("$name $m", whole.verdict.succeeds && whole.extra.isEmpty())
            if (m.eliminations.size > 1) for (skip in m.eliminations) {
                val j = judge(emptyList(), m.eliminations - skip)
                assertTrue("$name $m", j.verdict == Verdict.INCOMPLETE || j.verdict.succeeds)
                if (j.verdict == Verdict.INCOMPLETE) assertTrue("$name $m", j.missing.isNotEmpty() && j.missing.all { x.solution[it.cell] != it.digit })
            }
        }
        // Gestes au hasard : « faux » si et seulement si la solution dit le contraire.
        val rng = SeededRandom(seed.toULong())
        val empty = (0 until 81).filter { p.values[it] == 0 }
        repeat(40) {
            val c = empty[rng.nextBelow(empty.size)]
            val ds = Sudoku.digits(p.candidates[c])
            val d = ds[rng.nextBelow(ds.size)]
            val place = !x.showsCandidates || rng.nextBool()
            val right = (x.solution[c] == d) == place
            val j = if (place) judge(listOf(Placement(c, d)), emptyList()) else judge(emptyList(), refs(c to d))
            assertEquals("$name $c $d $place", !right, j.verdict == Verdict.WRONG)
            if (!right) assertEquals(refs(c to d), j.wrong)
        }
    }

    @Test fun knownMovesAreJudgedFairly() {
        for (t in Tactic.entries) {
            val rng = SeededRandom(3uL)
            for ((k, e) in lessons(t).withIndex()) checkJudge(CampaignBank.exercise(raw(e), e, Campaign.chapter(of = t)!!, Role.SOLO, rng)!!, k)
        }
    }

    @Test fun mixedMovesAreJudgedFairly() {
        for (c in Campaign.main) {
            val rng = SeededRandom(4uL)
            for ((k, e) in mixes(c).withIndex()) checkJudge(CampaignBank.exercise(raw(e), e, c, Role.MIXED, rng)!!, k)
        }
    }

    /** Le Coach, devant d'autres présentations du même état : pour les techniques énumérées, tous ses coups sont connus. */
    @Test fun coachMovesAreKnown() {
        for (t in listed) for ((i, e) in lessons(t).withIndex()) {
            val state = raw(e)
            val solution = solution(state)
            val rng = SeededRandom(0xF2E5uL + i.toULong())
            repeat(12) {
                val move = PracticeMove(state, rng)
                val v = move.apply(state)
                val full = Grid(move.apply(solution.cells))
                val s = v.solver.step(t, full) ?: return@repeat
                val j = CampaignJudge.judge(s.placements, s.eliminations, e.moves.map { move.apply(it) }, v.candidates, full)
                assertTrue("${t.id} ${e.id}", j.verdict.succeeds && j.extra.isEmpty())
            }
        }
    }

    // --- Banque ---

    @Test fun theBankIsComplete() {
        assertEquals(0, bank.rejected)
        val ids = Tactic.entries.flatMap { t -> PracticeBank.shared.shelves.getValue(t).exercises.map { CampaignBank.id(it) } }
        assertEquals("deux exercices de même identifiant", ids.size, ids.toSet().size)
        for (c in Chapter.entries) {
            val mixed = bank.mixes[c].orEmpty()
            assertEquals(mixed.size, mixed.map { it.id }.toSet().size)
            assertTrue(c.id, mixed.all { it.tactic in c.tactics })
            for (t in c.tactics) {
                val l = lessons(t)
                assertTrue(t.id, l.size >= if (c.isMaster) 17 else 20)
                assertEquals(t.id, l.size, l.map { it.id }.toSet().size)
                assertTrue(t.id, l.all { e -> e.tactic == t && mixed.none { it.id == e.id } && bank.state(e) != null })
                if (!c.isMaster) assertEquals(t.id, 10, mixed.count { it.tactic == t })
            }
            assertEquals(c.id, if (c.isMaster) 0 else 20, bank.grids[c]?.size ?: 0)
        }
        // Chaque coup se réécrit comme il est dans le fichier.
        for (e in lessons(Tactic.NAKED_SINGLE) + lessons(Tactic.XY_CHAIN)) for (m in e.moves) assertEquals(m, CampaignMove.parse(m.tactic, m.code))
    }

    /** Chapitre 1 : rien d'affiché, donc tout se lit sur les chiffres posés. Vérifié sans aucune fonction du Coach. */
    @Test fun firstChapterIsVisibleOnDigitsAlone() {
        for (e in Chapter.FIRST_STEPS.tactics.flatMap(::lessons) + mixes(Chapter.FIRST_STEPS)) {
            val s = raw(e)
            val p = e.moves[0].placements.first()
            val v = s.values
            fun blocked(c: Int, d: Int) = v[c] != 0 || (0 until 81).any { v[it] == d && Sudoku.sees(it, c) }
            fun only(units: IntRange) = units.any { u -> p.cell in Sudoku.units[u] && Sudoku.units[u].all { it == p.cell || blocked(it, p.digit) } }
            assertTrue(e.id, v[p.cell] == 0 && !blocked(p.cell, p.digit))
            assertTrue(e.id, when (e.tactic) {
                Tactic.FULL_HOUSE -> Sudoku.units.any { u -> p.cell in u && u.count { v[it] == 0 } == 1 }
                Tactic.HIDDEN_SINGLE_BOX -> only(18..26)
                Tactic.HIDDEN_SINGLE_LINE -> only(0..17) && !only(18..26)
                else -> (1..9).all { it == p.digit || blocked(p.cell, it) } && !only(0..26)
            })
            for (c in 0 until 81) if (v[c] == 0) for (d in 1..9) assertEquals(e.id, !blocked(c, d), s.candidates[c] and Sudoku.bit(d) != 0)
        }
    }

    // --- Mélanges ---

    /** Le coup le plus simple est d'une technique du chapitre, et tous les coups acceptés sont de techniques déjà vues. */
    @Test fun mixesNeedOnlyWhatWasSeen() {
        for (c in Campaign.main) for ((i, e) in mixes(c).withIndex()) {
            val name = "${c.id} ${e.id}"
            val state = raw(e)
            assertTrue(name, state.usage != PracticeUsage.PRESENT)
            val x = CampaignBank.exercise(state, e, c, Role.MIXED, SeededRandom(i.toULong()))!!
            val next = x.practice.solver.nextStep(solution = x.solution)!!
            assertTrue(name, next.tactic == e.tactic && next.tactic in c.tactics && x.step.tactic == next.tactic)
            assertTrue(name, x.moves.all { it.tactic in c.learned })
            for (t in c.learned) { // toute technique vue que le Coach trouve ici est acceptée
                val s = x.practice.solver.step(t) ?: continue
                assertTrue("$name ${t.id}", CampaignJudge.judge(s.placements, s.eliminations, x.moves, x.practice.candidates, x.solution).verdict.succeeds)
                // Essayées deux fois par le Coach : les grands ensembles et les longues chaînes viennent après leur première place.
                if (t !in listOf(Tactic.ALS_XZ, Tactic.FAT_RING, Tactic.AIC, Tactic.GROUPED_AIC)) assertTrue("$name ${t.id}", t.searchRank >= next.tactic.searchRank)
            }
        }
    }

    @Test fun mixedSetsCoverTheChapter() {
        for (c in Campaign.main) {
            val p = CampaignProgress()
            val tactics = List(c.mixedCount) { k ->
                val x = bank.mixed(c, p, k.toULong())!!
                assertTrue(x.role == Role.MIXED && !x.isNamed && x.chapter == c)
                p.begin(x)
                p.finish(x, aided = false)
                x.tactic
            }
            assertEquals(c.id, c.tactics.toSet(), tactics.toSet())
            assertEquals(5, p.mixedDone(c))
        }
    }

    // --- Grilles ---

    private fun solves(g: Grid, allowed: List<Tactic>): Boolean {
        val s = CoachSolver(g)
        while (true) s.apply(s.nextStep(among = allowed) ?: return s.isSolved)
    }

    @Test fun gridsNeedTheirChapter() {
        for (c in Campaign.main) {
            for ((i, e) in bank.grids.getValue(c).take(5).withIndex()) {
                val g = PuzzleVariant(SeededRandom(900uL + i.toULong())).apply(e.givens)
                for (givens in listOf(e.givens, g)) assertTrue("${c.id} ${e.id}", solves(givens, c.learned) && !solves(givens, c.previous?.learned.orEmpty()))
            }
            val d = bank.grid(c, CampaignProgress(), 5uL)!!
            assertEquals(listOf(d.solution), Solver.solutions(d.givens, limit = 2))
            assertNotNull(d.nextStep(CoachSolver(d.givens)))
        }
    }

    /** `nextStep(among)` avec tout le catalogue rend le même coup que le Coach, tant qu'aucune étape à égalité n'entre en jeu. */
    @Test fun restrictedSearchKeepsTheOrder() {
        for (c in Campaign.main) for (e in bank.grids.getValue(c).take(3)) {
            val s = CoachSolver(e.givens)
            while (!s.isSolved) {
                val next = s.nextStep(Tactic.GROUPED_AIC)!!
                val same = s.nextStep(among = Tactic.entries.filter { it <= Tactic.GROUPED_AIC })!!
                assertTrue(e.id, next.tactic == same.tactic && next.placements == same.placements && next.eliminations == same.eliminations && next.beats == same.beats)
                s.apply(next)
            }
        }
        // Sans l'hypothèse d'une solution unique, aucune technique d'unicité.
        for (t in Tactic.entries.filter { it.needsUniqueness }) {
            val x = draw(t, Role.SOLO, CampaignProgress(), 1).practice
            assertEquals(t, x.solver.nextStep(among = listOf(t))?.tactic)
            assertNull(t.id, CoachSolver(x.values, x.candidates, x.givens, uniqueness = false).nextStep(among = listOf(t)))
        }
    }

    // --- Tirage ---

    @Test fun drawsNeverRepeatTooEarly() {
        for (t in listOf(Tactic.NAKED_SINGLE, Tactic.X_WING, Tactic.ALS_XZ, Tactic.FORCING_NET)) {
            val n = lessons(t).size
            val p = CampaignProgress()
            val ids = List(n + 3) { k ->
                val x = draw(t, Role.SOLO, p, k)
                val again = draw(t, Role.SOLO, p, k)
                assertTrue(again.practice == x.practice && again.moves == x.moves && again.id == x.id)
                p.begin(x)
                assertFalse(p.finish(x, aided = true))
                x.id
            }
            assertEquals("${t.id} : redonné trop tôt", n, ids.take(n).toSet().size)
            assertEquals(3, ids.takeLast(3).toSet().size)
            // Des plus lisibles aux plus chargés : jamais plus loin que la fenêtre.
            for ((k, id) in ids.take(5).withIndex()) assertTrue(lessons(t).indexOfFirst { it.id == id } < k + 3)
            assertEquals(0, p.soloDone(t))
        }
    }

    /** Un exercice réussi ne revient pas tant qu'il en reste un autre, même quand tous ont été montrés. */
    @Test fun solvedExercisesStayAway() {
        val p = CampaignProgress()
        val solved = HashSet<String>()
        for (k in 0 until 60) {
            val x = draw(Tactic.X_WING, if (k < 2) Role.GUIDED else Role.SOLO, p, k)
            assertFalse(x.id in solved)
            p.begin(x)
            if (k < 5) { p.finish(x, aided = false); solved.add(x.id) }
        }
        assertTrue(p.isAcquired(Tactic.X_WING))
    }

    /** La zone aide sans donner la case. */
    @Test fun zonesDoNotGiveTheAnswer() {
        for (t in taught) for (e in lessons(t)) {
            val s = raw(e)
            val step = PracticeBank.check(s, solution(s))!!
            val zone = CampaignExercise.zone(step, s.values)
            val cells = zone.flatMap { Sudoku.units[it].asList() }.toSet()
            val targets = (step.placements.map { it.cell } + step.eliminations.map { it.cell }).toSet()
            assertTrue(t.id, zone.isNotEmpty() && zone.toSet().size == zone.size && (step.overview.cells + step.overview.otherCells + targets).any { it in cells })
            // Deux zones ne se croisent jamais sur une case du coup : ce croisement la montrerait.
            assertTrue("${t.id} ${e.id}", (targets + step.overview.cells).none { c -> zone.count { c in Sudoku.units[it] } > 1 })
            assertTrue("${t.id} ${e.id}", cells.count { s.values[it] == 0 && it !in targets } >= 2 || s.values.count { it == 0 } < 12)
        }
    }

    @Test fun helpComesInThreeSteps() {
        for (t in taught + Tactic.SK_LOOP) {
            val x = draw(t, Role.GUIDED, CampaignProgress(), 1)
            val b = x.help(Aid.PATTERN)
            assertEquals(CampaignExercise.Help(x.zone), x.help(Aid.ZONE))
            assertEquals(CampaignExercise.Help(x.zone, beats = x.step.beats, paint = x.step.overview), x.help(Aid.EXPLANATION))
            if (t.isPlacement) {
                val paint = b.paint!!
                assertTrue(b.beats.isEmpty() && !paint.showsResult && paint.on.isEmpty())
                assertEquals(t in listOf(Tactic.FULL_HOUSE, Tactic.NAKED_SINGLE), b.digit == null)
                if (b.digit != null) assertTrue(x.step.placements[0].cell !in paint.cells && b.digit == x.step.placements[0].digit)
            } else {
                assertTrue(b.beats.isNotEmpty() && b.beats.all { it.role == Beat.Role.LOOK && !it.paint.showsResult })
            }
        }
    }

    // --- Progression ---

    private fun play(p: CampaignProgress, c: Chapter, lessons: Boolean = true, mixed: Boolean = true, grid: Boolean = true) {
        fun done(x: CampaignExercise) { p.begin(x); assertTrue(p.finish(x, aided = false)) }
        if (lessons) for (t in c.tactics) for (k in 0 until c.guidedCount + c.soloCount) done(draw(t, if (k < c.guidedCount) Role.GUIDED else Role.SOLO, p, k))
        if (mixed) for (k in 0 until c.mixedCount) done(bank.mixed(c, p, k.toULong())!!)
        if (grid && c.gridCount > 0) bank.grid(c, p, 1uL)!!.let { p.begin(it); p.finish(it) }
    }

    @Test fun chaptersOpenInOrder() {
        val p = CampaignProgress()
        fun open() = Campaign.main.filter(p::isOpen)
        assertEquals(listOf(Chapter.FIRST_STEPS), open())
        assertTrue(Campaign.master.all(p::isOpen))
        play(p, Chapter.FIRST_STEPS, mixed = false)
        assertEquals(listOf(Chapter.FIRST_STEPS), open())
        assertTrue(!p.isFinished(Chapter.FIRST_STEPS) && p.isAcquired(Tactic.NAKED_SINGLE) && p.gridsDone(Chapter.FIRST_STEPS) == 1)
        play(p, Chapter.FIRST_STEPS, lessons = false, grid = false)
        assertEquals(listOf(Chapter.FIRST_STEPS, Chapter.FIRST_NOTES), open())
        assertTrue(p.isFinished(Chapter.FIRST_STEPS))
        // « Je connais déjà » : les mélanges seuls ouvrent la suite, sans rien marquer d'acquis.
        play(p, Chapter.FIRST_NOTES, lessons = false, grid = false)
        assertEquals(listOf(Chapter.FIRST_STEPS, Chapter.FIRST_NOTES, Chapter.GROUPS), open())
        assertTrue(!p.isFinished(Chapter.FIRST_NOTES) && !p.isAcquired(Tactic.POINTING))
        // Avec des aides, rien ne compte, et l'exercice suivant est un autre.
        val x = bank.mixed(Chapter.GROUPS, p, 1uL)!!
        p.begin(x)
        assertTrue(!p.finish(x, aided = true) && p.mixedDone(Chapter.GROUPS) == 0)
        assertNotEquals(x.id, bank.mixed(Chapter.GROUPS, p, 1uL)!!.id)
        // Des mélanges réussis plus loin n'ouvrent rien tant que le chemin n'est pas continu.
        val far = CampaignProgress()
        play(far, Chapter.WINGS, lessons = false, grid = false)
        assertEquals(listOf(Chapter.FIRST_STEPS), Campaign.main.filter(far::isOpen))
        play(p, Chapter.MASTER_SYMMETRY)
        assertTrue(p.isFinished(Chapter.MASTER_SYMMETRY) && p.isAcquired(Tactic.CLUE_COVER))
    }

    @Test fun stagesFollowTheLesson() {
        val p = CampaignProgress()
        val stages = arrayListOf(p.stage(Tactic.X_WING))
        p.readLesson(Tactic.X_WING)
        for (k in 0 until 5) {
            stages.add(p.stage(Tactic.X_WING))
            val x = draw(Tactic.X_WING, if (stages.last() == Stage.GUIDED) Role.GUIDED else Role.SOLO, p, k)
            p.begin(x)
            p.finish(x, aided = false)
        }
        stages.add(p.stage(Tactic.X_WING))
        assertEquals(listOf(Stage.LESSON, Stage.GUIDED, Stage.GUIDED, Stage.SOLO, Stage.SOLO, Stage.SOLO, Stage.ACQUIRED), stages)
        p.readLesson(Tactic.SK_LOOP)
        assertEquals(Stage.SOLO, p.stage(Tactic.SK_LOOP))
        // Un exercice réussi sans avoir lu la leçon : on ne la redemande pas.
        val q = CampaignProgress()
        q.finish(draw(Tactic.XY_WING, Role.GUIDED, q, 1), aided = false)
        assertEquals(Stage.GUIDED, q.stage(Tactic.XY_WING))
    }

    @Test fun mergingLosesNothing() {
        val common = CampaignProgress()
        play(common, Chapter.FIRST_STEPS)
        val a = common.copy()
        val b = common.copy()
        val c = CampaignProgress()
        play(a, Chapter.FIRST_NOTES, lessons = false)
        val x = draw(Tactic.XY_WING, Role.SOLO, b, 1)
        val y = draw(Tactic.XY_WING, Role.SOLO, b, 2)
        assertNotEquals(x.id, y.id)
        b.readLesson(Tactic.XY_WING)
        b.begin(x)
        b.finish(x, aided = false)
        c.begin(y)
        c.finish(y, aided = false)
        // Une copie ne suit pas l'original, ni l'inverse.
        assertTrue(common.soloDone(Tactic.XY_WING) == 0 && common.mixedDone(Chapter.FIRST_NOTES) == 0 && common.lessons.isEmpty())
        val before = listOf(a.copy(), b.copy(), c.copy())
        val m = a.merged(b).merged(c)
        assertEquals(before, listOf(a, b, c))
        assertEquals(m, c.merged(b).merged(a))
        assertEquals(m, a.merged(b.merged(c)))
        assertEquals(m, m.merged(m))
        assertEquals(m, m.merged(a))
        assertEquals(m.hashCode(), c.merged(b).merged(a).hashCode())
        assertTrue(m.soloDone(Tactic.XY_WING) == 2 && m.isFinished(Chapter.FIRST_STEPS) && m.isOpen(Chapter.GROUPS))
        assertEquals(setOf("xyWing"), m.lessons)
        for (id in a.seen.keys + b.seen.keys + c.seen.keys) assertEquals(listOf(a, b, c).maxOf { it.seen[id] ?: 0 }, m.seen[id])
    }

    // --- Sauvegarde ---

    private fun read(s: String): CampaignProgress = Json.decodeFromString(s)

    @Test fun savesAreTolerant() {
        for (s in listOf("{}", "[]", "3", "\"x\"", "null")) assertEquals(s, CampaignProgress(), read(s))
        // Une technique d'une version future reste ; un champ inconnu ou illisible n'emporte pas les autres.
        val p = read("""{"solo":{"xWing":["a","b"],"future":["c"]},"guided":7,"seen":{"a":2,"b":-1},"neuf":{"x":[1]},"lessons":null}""")
        assertTrue(p.soloDone(Tactic.X_WING) == 2 && p.solo["future"] == setOf("c") && p.seen == mapOf("a" to 2L) && p.guided.isEmpty() && p.lessons.isEmpty())
        // Un compteur abîmé ne fait pas planter le tirage suivant.
        val huge = read("{\"seen\":{${lessons(Tactic.X_WING).joinToString(",") { "\"${it.id}\":9223372036854775807" }}}}")
        val x = draw(Tactic.X_WING, Role.SOLO, huge, 1)
        huge.begin(x)
        assertEquals(1000L, huge.seen[x.id])
        assertThrows(SerializationException::class.java) { read("{") }
    }

    /** Ce que Swift écrit après avoir lu chacun de ces fichiers (valeurs calculées par CampaignProgress.swift : ne pas les modifier). */
    @Test fun savesAreReadLikeSwift() {
        fun file(lessons: String = "", seen: String = "", solo: String = "") =
            "{\"grids\":{},\"guided\":{},\"lessons\":[$lessons],\"mixed\":{},\"seen\":{$seen},\"solo\":{$solo}}"
        val cases = listOf(
            """{"solo":{"xWing":["b","a","a"],"alsXZ":[],"alsXYWing":["c"],"x10":["d"],"x9":["e"]}}""" to
                file(solo = """"alsXYWing":["c"],"alsXZ":[],"x10":["d"],"x9":["e"],"xWing":["a","b"]"""),
            """{"lessons":["xWing","medusa","mWing","B"]}""" to file(lessons = """"B","mWing","medusa","xWing""""),
            // Une seule valeur illisible vide son champ, et lui seul.
            """{"solo":{"xWing":["a",null],"xyWing":["b"]},"lessons":["c"]}""" to file(lessons = "\"c\""),
            """{"solo":{"xWing":["a",3]},"lessons":["c",4]}""" to file(),
            """{"solo":{"xWing":"a"},"seen":{"a":1}}""" to file(seen = "\"a\":1"),
            """{"seen":{"a":3,"b":"4"},"solo":{"xWing":["k"]}}""" to file(solo = """"xWing":["k"]"""),
            // Entiers : 64 bits, écrits aussi avec des décimales ou un exposant.
            """{"seen":{"a":3.0,"b":3e2,"c":2147483648,"d":0,"e":9007199254740993.0}}""" to file(seen = """"a":3,"b":300,"c":2147483648,"e":9007199254740993"""),
            """{"seen":{"a":3.5}}""" to file(), """{"seen":{"a":true}}""" to file(), """{"seen":{"a":1e19}}""" to file(), """{"seen":{"a":1e400}}""" to file(),
            """{"seen":{"a":9223372036854775808}}""" to file(), """{"seen":{"a":03}}""" to file(),
            """{"seen":{"a":9223372036854775807}}""" to file(seen = "\"a\":9223372036854775807"),
        )
        for ((text, expected) in cases) assertEquals(text, expected, Json.encodeToString(read(text)))
    }

    @Serializable private data class State(val name: String = "", val campaign: CampaignProgress? = null, val after: Int = 0)

    /** Dans l'état de l'app : un champ facultatif, qui ne gêne jamais ses voisins. */
    @Test fun savesFitInTheAppState() {
        val json = Json { ignoreUnknownKeys = true; encodeDefaults = true; allowStructuredMapKeys = true }
        val p = CampaignProgress()
        play(p, Chapter.FIRST_STEPS)
        p.readLesson(Tactic.POINTING)
        val state = State("x", p, 2)
        assertEquals(state, json.decodeFromString<State>(json.encodeToString(state)))
        // La même progression, relue ou fusionnée, donne le même texte.
        assertEquals(Json.encodeToString(p), Json.encodeToString(read(Json.encodeToString(p))))
        assertEquals(Json.encodeToString(p), Json.encodeToString(CampaignProgress().merged(p)))
        assertEquals(State("x", null, 2), json.decodeFromString<State>("""{"name":"x","after":2}"""))
        assertEquals(State("x", null, 2), json.decodeFromString<State>("""{"name":"x","campaign":null,"after":2}"""))
        assertEquals(State("x", CampaignProgress(), 2), json.decodeFromString<State>("""{"name":"x","campaign":[{"solo":1}],"after":2}"""))
    }

    // --- Fichier abîmé ---

    @Test fun damagedLinesAreRefused() {
        val e = lessons(Tactic.X_WING)[0]
        val good = "${e.id} ${e.moves.joinToString(" ") { it.code }}"
        fun bank(body: String, head: String = "campaign 1") = CampaignBank("$head\n$body\n", PracticeBank.shared)
        fun draw(b: CampaignBank) = b.exercise(Tactic.X_WING, Role.SOLO, CampaignProgress(), 1uL)
        val one = bank("# x\r\n@exercices  xWing \r\n$good\r\n")
        assertTrue(one.lessons == mapOf(Tactic.X_WING to listOf(e)) && one.rejected == 0)
        for (bad in listOf(e.id, "${e.id} 0", "${e.id} zz", "${e.id} =", "${e.id} ==00", "${e.id} ms", "${e.id} mp", "${e.id} inconnue: 00", "${e.id} xWing:", "court 00", "${e.id} 0=0", " ")) {
            val b = bank("@exercices xWing\n$bad")
            assertTrue(bad, b.rejected == 1 && b.lessons.isEmpty() && draw(b) == null)
        }
        assertEquals(listOf(CandidateRef(80, 9)), CampaignMove.parse(Tactic.X_WING, "mo")!!.eliminations)
        assertEquals(2, bank("@exercices inconnue\n$good").rejected)
        assertEquals(2, bank("@autre xWing\n$good").rejected)
        assertEquals(1, bank("@melange wings\n${e.id} 00").rejected)
        for (bad in listOf("0".repeat(80) + " xyWing", "0".repeat(81) + " rien", "0".repeat(81), "0".repeat(81) + " ,", "x".repeat(81) + " xyWing")) {
            assertEquals(bad, 1, bank("@grilles wings\n$bad").rejected)
        }
        assertEquals(listOf(Tactic.XY_WING, Tactic.W_WING), bank("@grilles wings\n${"0".repeat(81)} xyWing,wWing").grids.getValue(Chapter.WINGS).single().tactics)
        assertTrue(bank("@exercices xWing\n$good", head = "campaign 2").lessons.isEmpty())
        // Un identifiant sans exercice est sauté ; s'il n'y a rien d'autre, rien n'est donné.
        assertEquals(e.id, draw(bank("@exercices xWing\n00000000 00\n$good"))?.id)
        assertNull(draw(bank("@exercices xWing\n00000000 00")))
        assertNull(CampaignTest.bank.exercise(Tactic.X_WING, Role.MIXED, CampaignProgress(), 1uL))
        assertNull(CampaignTest.bank.mixed(Chapter.MASTER_FISH, CampaignProgress(), 1uL))
        assertNull(CampaignTest.bank.grid(Chapter.MASTER_FISH, CampaignProgress(), 1uL))
    }
}

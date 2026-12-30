package com.alexafer.sudokuno.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.relocation.BringIntoViewRequester
import androidx.compose.foundation.relocation.bringIntoViewRequester
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowLeft
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowRight
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.alexafer.sudokuno.i18n.L
import com.alexafer.sudokuno.kit.ForcingProof
import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.Level
import com.alexafer.sudokuno.kit.Placement
import com.alexafer.sudokuno.kit.Solver
import com.alexafer.sudokuno.kit.Sudoku
import com.alexafer.sudokuno.kit.coach.Beat
import com.alexafer.sudokuno.kit.coach.Coach
import com.alexafer.sudokuno.kit.coach.CoachStep
import com.alexafer.sudokuno.kit.coach.CoachedSolution
import com.alexafer.sudokuno.kit.coach.CoachedStep
import com.alexafer.sudokuno.kit.coach.InferenceLink
import com.alexafer.sudokuno.kit.coach.InferenceNode
import com.alexafer.sudokuno.kit.coach.Paint
import com.alexafer.sudokuno.model.Settings
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.sin
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.isActive
import kotlinx.coroutines.withContext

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
         * moment de l'hypothèse). `null` : ligne d'une preuve imbriquée.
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
        add(0, L("L'hypothèse est donc fausse : %1\$@ ne contient pas le %2\$@.", cell(proof.assumption.cell), "${proof.assumption.digit}"), true)
        return lines
    }
}

/**
 * Couleurs d'une étape (ou d'un seul temps de son explication), calculées une fois.
 * Vert : le motif, ou ce qui est vrai dans le raisonnement ; bleu : l'autre couleur, ou ce qui est faux ; rouge : retiré.
 */
private class Marks(s: CoachedStep, beat: Int?, private val p: Palette) {
    private val region = HashSet<Int>()
    private val focus = HashSet<Int>()
    private val other = HashSet<Int>()
    private val target = HashSet<Int>()
    private val removedCells = HashSet<Int>()
    val links: List<InferenceLink>
    /** Clé = case * 9 + chiffre - 1. */
    private val colors = HashMap<Int, Color>()

    init {
        val paint = s.step?.let { step -> if (beat != null) step.beats[beat].paint else step.overview } ?: Paint()
        links = paint.links
        for (u in paint.units) region.addAll(Sudoku.units[u].toList())
        focus.addAll(paint.cells)
        other.addAll(paint.otherCells)
        for (r in paint.off) colors[r.cell * 9 + r.digit - 1] = p.freeze
        for (r in paint.on) colors[r.cell * 9 + r.digit - 1] = p.success
        if (paint.showsResult || s.step == null) {
            for (e in s.eliminations) { removedCells.add(e.cell); colors[e.cell * 9 + e.digit - 1] = p.error }
            for (pl in s.placements) { target.add(pl.cell); colors[pl.cell * 9 + pl.digit - 1] = p.success }
        }
    }

    fun color(cell: Int, digit: Int): Color? = colors[cell * 9 + digit - 1]

    fun background(i: Int): Color = when (i) {
        in target -> p.hintCell
        in focus -> p.hintCell.copy(alpha = 0.45f)
        in other -> p.freeze.copy(alpha = 0.16f)
        in removedCells -> p.errorFill
        in region -> p.hintRegion
        else -> Color.Transparent
    }
}

/**
 * Résolution expliquée pas à pas : à chaque étape, la grille avec ses candidats, le motif repéré,
 * la technique utilisée et pourquoi elle marche (ExplainView.swift).
 */
@Composable
fun ExplainScreen(givens: Grid, router: Router) {
    val p = LocalPalette.current
    // Étapes déjà calculées : elles arrivent une à une, la suite se calcule pendant qu'on lit le début.
    val steps = remember { mutableStateListOf<CoachedStep>() }
    // Résolution complète, une fois le calcul terminé.
    var explanation by remember { mutableStateOf<CoachedSolution?>(null) }
    var solution by remember { mutableStateOf<Grid?>(null) }
    var failed by remember { mutableStateOf(false) }
    // Étape affichée ; steps.size = la grille résolue.
    var index by remember { mutableIntStateOf(0) }
    // Dérouler les suppositions imbriquées des preuves par l'absurde.
    var detailed by remember { mutableStateOf(false) }
    // Preuve par l'absurde déroulée sur la grille : nombre de conséquences déjà appliquées. null = vue d'ensemble.
    var walked by remember { mutableStateOf<Int?>(null) }
    // Temps de l'explication montré seul sur la grille. null = vue d'ensemble de l'étape.
    var beat by remember { mutableStateOf<Int?>(null) }
    // Tout change ensemble : le temps ou la conséquence d'une étape n'existe pas forcément dans une autre.
    fun go(i: Int) { walked = null; beat = null; index = i }
    // Nouvelle étape, ou début du raisonnement suivi : on relit depuis le haut.
    val top = remember { BringIntoViewRequester() }
    LaunchedEffect(index, beat == null) { if (steps.isNotEmpty()) top.bringIntoView(Rect(0f, 0f, 1f, 1f)) }
    val context = LocalContext.current
    LaunchedEffect(givens) {
        // Le calcul envoie chaque étape dès qu'elle est trouvée ; il s'arrête si on quitte l'écran.
        val uniqueness = Settings(context).uniqueness
        withContext(Dispatchers.Default) {
            val sols = Solver.solutions(givens, 2)
            if (sols == null || sols.size != 1) { failed = true; return@withContext }
            solution = sols[0]
            explanation = Coach.explain(givens, sols[0], uniqueness) { steps.add(it); isActive }
        }
    }

    val sol = solution
    val ready = sol != null && steps.isNotEmpty()
    val e = explanation
    val complete = e != null
    val step = steps.getOrNull(index)
    val marks = remember(step, beat, p) { step?.let { Marks(it, beat, p) } }
    val w = walked
    val b = beat

    // La grille reste fixée en haut : on lit le raisonnement dessous sans la perdre de vue.
    SubScreen(L("Explication pas à pas"), router, pinned = if (!ready) null else ({
        // Petits écrans : la grille ne prend pas plus de la moitié de la hauteur.
        BoxWithConstraints(Modifier.fillMaxWidth().heightIn(max = (LocalConfiguration.current.screenHeightDp * 0.46f).dp), contentAlignment = Alignment.Center) {
            Box(Modifier.size(minOf(maxWidth, maxHeight))) { ExplainBoard(givens, sol, step, marks, w) }
        }
    })) {
        if (!ready) {
            if (failed) Text(L("Cette grille n'a pas de solution unique : impossible de l'expliquer."), color = p.secondaryText)
            else Box(Modifier.fillMaxWidth().padding(top = 80.dp), contentAlignment = Alignment.Center) { CircularProgressIndicator(color = p.accent) }
            return@SubScreen
        }

        // L'étape : technique, raisonnement, effet.
        Column(Modifier.fillMaxWidth().bringIntoViewRequester(top).card(p).padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(if (step == null) L("Grille résolue") else L("Étape %1\$@ sur %2\$@", "${index + 1}", if (complete) "${steps.size}" else "…"),
                    Modifier.weight(1f).testTag("explainProgress"), color = p.secondaryText, fontWeight = FontWeight.SemiBold,
                    style = MaterialTheme.typography.bodyMedium)
                step?.tactic?.let { LevelPill(it.level) }
            }
            if (step != null) {
                Text(step.step?.let { CoachText.title(it) } ?: L("Au-delà des techniques classiques"), fontWeight = FontWeight.Bold,
                    style = MaterialTheme.typography.titleMedium, modifier = Modifier.testTag("explainTechnique"))
                val coach = step.step
                val proof = coach?.proof
                if (coach == null) Text(StepText.reveal(step.placements[0]), modifier = Modifier.testTag("explainReason"))
                else if (b == null) BeatList(coach) { walked = null; beat = it }
                // Preuve par l'absurde : une ligne par conséquence, les suppositions imbriquées en retrait.
                // Chaque ligne qui fait avancer l'hypothèse est un bouton (flèche visible) : il montre la grille à ce
                // moment, comme on la suivrait au crayon. « Dérouler l'hypothèse » fait la même chose depuis le début.
                if (proof != null && b == null) {
                    val lines = StepText.proofLines(proof, detailed)
                    // Mêmes lignes rédigées pour TalkBack (« ligne 2, colonne 5 »), même ordre.
                    val spokenLines = StepText.spoken { StepText.proofLines(proof, detailed) }
                    Column(Modifier.testTag("explainProof"), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                        lines.forEachIndexed { k, line ->
                            val reached = line.reached
                            val dimmed = w != null && reached != null && reached > w
                            val spoken = spokenLines.getOrNull(k)?.text ?: line.text
                            Row(Modifier.fillMaxWidth().padding(start = (line.indent * 16).dp).alpha(if (dimmed) 0.35f else 1f)
                                .let { m ->
                                    if (reached != null) m.heightIn(min = 48.dp)
                                        .clickable(role = Role.Button, onClickLabel = L("Montre la grille à ce moment de l'hypothèse")) {
                                            walked = minOf(reached, proof.links.size)
                                        }
                                        .testTag("explainProofLine")
                                    else m.padding(vertical = 3.dp)
                                }
                                // Lu d'un bloc, en clair ; le texte affiché reste dans l'arbre (recherche, tests).
                                .semantics(mergeDescendants = true) { contentDescription = spoken },
                                verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                                Text(if (line.isConclusion) "⇒" else "•", color = if (line.isConclusion) p.error else p.secondaryText,
                                    style = MaterialTheme.typography.bodyMedium)
                                Text(line.text, Modifier.weight(1f), fontWeight = if (line.isConclusion || (w != null && reached == w)) FontWeight.SemiBold else FontWeight.Normal,
                                    style = MaterialTheme.typography.bodyMedium)
                                if (reached != null) Icon(Icons.AutoMirrored.Rounded.KeyboardArrowRight, null, tint = p.accent)
                            }
                        }
                    }
                    if (w == null) {
                        FilledTonalButton(onClick = { walked = 0 }, modifier = Modifier.heightIn(min = 48.dp).testTag("explainWalk")) {
                            Text(L("Dérouler l'hypothèse sur la grille"))
                        }
                    } else Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        FilledTonalButton(onClick = { walked = w - 1 }, enabled = w > 0, modifier = Modifier.size(56.dp, 48.dp).testTag("explainWalkBack"),
                            contentPadding = PaddingValues(0.dp)) {
                            Icon(Icons.AutoMirrored.Rounded.KeyboardArrowLeft, L("Coup précédent de l'hypothèse"))
                        }
                        FilledTonalButton(onClick = { walked = w + 1 }, enabled = w < proof.links.size, modifier = Modifier.size(56.dp, 48.dp).testTag("explainWalkForward"),
                            contentPadding = PaddingValues(0.dp)) {
                            Icon(Icons.AutoMirrored.Rounded.KeyboardArrowRight, L("Coup suivant de l'hypothèse"))
                        }
                        TextButton(onClick = { walked = null }, modifier = Modifier.testTag("explainWalkStop")) { Text(L("Revenir à la vue d'ensemble"), color = p.accent) }
                    }
                    if (proof.isNested) TextButton(onClick = { detailed = !detailed }, modifier = Modifier.testTag("explainProofDetail")) {
                        Text(if (detailed) L("Masquer les preuves imbriquées") else L("Détailler les preuves imbriquées"), color = p.accent)
                    }
                } else if (coach != null) BeatControls(coach, b) { beat = it }
                step.tactic?.let { TipBox(CoachText.tip(it)) }
            } else {
                Text(L("Tu as vu toute la résolution, en %@ étapes.", "${steps.size}"), color = p.success, fontWeight = FontWeight.SemiBold,
                    modifier = Modifier.testTag("explainDone"))
            }
        }

        // Grilles très dures : la suite se calcule pendant qu'on lit.
        if (!complete) Row(Modifier.testTag("explainComputing"), verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            CircularProgressIndicator(Modifier.size(18.dp), color = p.accent, strokeWidth = 2.dp)
            Text(L("Calcul de la suite…"), color = p.secondaryText, style = MaterialTheme.typography.bodyMedium)
        }
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            FilledTonalButton(onClick = { go(index - 1) }, enabled = index > 0, modifier = Modifier.weight(1f).height(48.dp).testTag("explainPrevious")) {
                Text(L("Précédent"))
            }
            Button(onClick = { go(index + 1) }, enabled = index < (if (complete) steps.size else steps.size - 1), colors = ButtonDefaults.buttonColors(containerColor = p.accentStrong),
                modifier = Modifier.weight(1f).height(48.dp).testTag("explainNext")) { Text(L("Suivant"), fontWeight = FontWeight.SemiBold) }
        }
        // Saute les singletons pour aller au prochain coup qui fait la difficulté de la grille.
        val nextKey = steps.indices.firstOrNull { it > index && steps[it].isKey }
        if (nextKey != null) FilledTonalButton(onClick = { go(nextKey) }, modifier = Modifier.fillMaxWidth().testTag("explainNextKey")) {
            Text(L("Étape clé suivante"))
        }
        if (index > 0) TextButton(onClick = { go(0) }, modifier = Modifier.align(Alignment.CenterHorizontally)) { Text(L("Revenir au début"), color = p.accent) }

        // Techniques utilisées : toucher une ligne mène à sa première utilisation.
        if (e != null) Column(Modifier.fillMaxWidth().card(p).padding(16.dp), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            Text(L("Techniques utilisées"), fontWeight = FontWeight.SemiBold, modifier = Modifier.padding(bottom = 4.dp))
            for ((tactic, count) in e.tactics) TechniqueRow(tactic.displayName, tactic.level, count) {
                go(steps.indexOfFirst { it.tactic == tactic })
            }
            if (e.reveals > 0) TechniqueRow(L("Au-delà des techniques classiques"), Level.LEGENDE, e.reveals, null)
        }
    }
}

/** L'explication, temps par temps. Toucher un temps ne montre que lui sur la grille. */
@Composable
private fun BeatList(step: CoachStep, onSelect: (Int) -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(2.dp)) {
        step.beats.forEachIndexed { i, b ->
            // Le titre du temps n'est répété que quand il change : une longue chaîne reste une seule suite de « pourquoi ».
            val titled = i == 0 || step.beats[i - 1].role != b.role
            Box(Modifier.fillMaxWidth().heightIn(min = 48.dp)
                .clickable(role = Role.Button, onClickLabel = L("Montre ce moment du raisonnement sur la grille")) { onSelect(i) }
                .testTag(if (i == 0) "explainReason" else "explainBeat-$i")
                // Lu d'un bloc, en clair ; le texte affiché reste dans l'arbre (recherche, tests).
                .semantics(mergeDescendants = true) { contentDescription = CoachText.spoken(b) }
                .padding(vertical = 4.dp), contentAlignment = Alignment.CenterStart) { BeatText(b, titled) }
        }
    }
}

@Composable
private fun BeatText(b: Beat, titled: Boolean) {
    val p = LocalPalette.current
    val conclude = b.role == Beat.Role.CONCLUDE
    Column(Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(2.dp)) {
        if (titled) Text(CoachText.role(b.role), color = if (conclude) p.success else p.accent, fontWeight = FontWeight.Bold,
            style = MaterialTheme.typography.labelMedium)
        for (line in b.lines) Text(CoachText.text(line), fontWeight = if (conclude) FontWeight.SemiBold else FontWeight.Normal)
    }
}

/** Avancer d'un temps à l'autre : seule la phrase en cours reste affichée, juste sous la grille qui la montre. */
@Composable
private fun BeatControls(step: CoachStep, beat: Int?, onChange: (Int?) -> Unit) {
    val p = LocalPalette.current
    if (beat != null) {
        val b = step.beats[beat]
        Box(Modifier.fillMaxWidth().testTag("explainCurrentBeat").semantics(mergeDescendants = true) { contentDescription = CoachText.spoken(b) }
            .background(p.accent.copy(alpha = 0.08f), RoundedCornerShape(12.dp)).padding(10.dp)) { BeatText(b, titled = true) }
        Text("${beat + 1} / ${step.beats.size}", color = p.secondaryText, style = MaterialTheme.typography.bodySmall)
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            FilledTonalButton(onClick = { onChange(beat - 1) }, enabled = beat > 0, modifier = Modifier.size(56.dp, 48.dp).testTag("explainBeatBack"),
                contentPadding = PaddingValues(0.dp)) {
                Icon(Icons.AutoMirrored.Rounded.KeyboardArrowLeft, L("Moment précédent"))
            }
            FilledTonalButton(onClick = { onChange(beat + 1) }, enabled = beat < step.beats.size - 1,
                modifier = Modifier.size(56.dp, 48.dp).testTag("explainBeatForward"), contentPadding = PaddingValues(0.dp)) {
                Icon(Icons.AutoMirrored.Rounded.KeyboardArrowRight, L("Moment suivant"))
            }
            TextButton(onClick = { onChange(null) }, modifier = Modifier.testTag("explainBeatStop")) { Text(L("Revenir à la vue d'ensemble"), color = p.accent) }
        }
    } else FilledTonalButton(onClick = { onChange(0) }, modifier = Modifier.heightIn(min = 48.dp).testTag("explainBeats")) {
        Text(L("Suivre le raisonnement sur la grille"))
    }
    if (step.links.isNotEmpty() || step.branches.isNotEmpty())
        Text(L("Vert : vrai. Bleu : faux. Rouge : retiré. Trait plein : si l'un est faux, l'autre est vrai. Pointillé : si l'un est vrai, l'autre est faux."),
            Modifier.testTag("explainLegend"), color = p.secondaryText, style = MaterialTheme.typography.bodySmall)
}

@Composable
private fun TipBox(tip: String) {
    val p = LocalPalette.current
    Column(Modifier.fillMaxWidth().background(p.accent.copy(alpha = 0.08f), RoundedCornerShape(12.dp)).padding(10.dp).testTag("explainTip"),
        verticalArrangement = Arrangement.spacedBy(3.dp)) {
        Text(L("Comment le repérer"), color = p.accent, fontWeight = FontWeight.SemiBold, style = MaterialTheme.typography.bodyMedium)
        Text(tip, color = p.secondaryText, style = MaterialTheme.typography.bodyMedium)
    }
}

/** La grille d'une étape, ou la grille pendant une hypothèse déroulée (`w` conséquences appliquées). */
@Composable
private fun ExplainBoard(givens: Grid, sol: Grid, step: CoachedStep?, marks: Marks?, w: Int?) {
    val p = LocalPalette.current
    val walkProof = step?.step?.proof
    if (step != null && walkProof != null && w != null) {
        // La grille pendant l'hypothèse : les chiffres posés « pour voir » en bleu, le dernier en surbrillance,
        // et à la fin l'endroit où tout casse en rouge.
        val state = remember(step, w) { walkProof.state(w, step.values, step.candidates) }
        val broken: Set<Int> = if (w < walkProof.links.size) emptySet() else when (val k = walkProof.contradiction) {
            is ForcingProof.Contradiction.EmptyCell -> setOf(k.cell)
            is ForcingProof.Contradiction.NoPlace -> Sudoku.units[k.unit].toSet()
        }
        // Candidat qu'une preuve imbriquée vient d'exclure, s'il y en a un à cette étape.
        val excluded = if (w > 0) (walkProof.links[w - 1] as? ForcingProof.Link.Exclusion)?.proof?.assumption else null
        val last = if (excluded == null) state.hypothetical.lastOrNull() else null
        BoardFrame(Modifier.testTag("explainHypothesis")) { i, size ->
            val value = state.values[i]
            val supposed = i in state.hypothetical
            val given = givens[i] != 0
            val fontSize = with(LocalDensity.current) { (size * 0.58f).toSp() }
            val background = when {
                i in broken -> p.errorFill
                i == last || i == excluded?.cell -> p.hintCell
                supposed -> p.freeze.copy(alpha = 0.14f)
                else -> Color.Transparent
            }
            Box(Modifier.size(size).background(background), contentAlignment = Alignment.Center) {
                if (value != 0) Text("$value", fontSize = fontSize, fontWeight = if (given) FontWeight.SemiBold else FontWeight.Medium,
                    color = if (supposed) p.freeze else if (given) p.given else p.entry)
                else NotesGrid(state.candidates[i] or (if (i == excluded?.cell) Sudoku.bit(excluded.digit) else 0), size) { d ->
                    if (i == excluded?.cell && d == excluded.digit) p.error else null
                }
            }
        }
    } else {
        BoardFrame(Modifier.testTag("explainBoard")) { i, size ->
            val value = step?.values?.get(i) ?: sol[i]
            val given = givens[i] != 0
            val fontSize = with(LocalDensity.current) { (size * 0.58f).toSp() }
            Box(Modifier.size(size).background(marks?.background(i) ?: Color.Transparent), contentAlignment = Alignment.Center) {
                if (value != 0) Text("$value", fontSize = fontSize, fontWeight = if (given) FontWeight.SemiBold else FontWeight.Medium,
                    color = if (given) p.given else p.entry)
                else if (step != null && marks != null) NotesGrid(step.candidates[i], size) { d -> marks.color(i, d) }
            }
        }
        if (marks != null && marks.links.isNotEmpty()) LinksLayer(marks.links, Modifier.fillMaxSize())
    }
}

/** Les liens d'une chaîne, tracés de candidat à candidat : trait plein = lien fort, pointillé = lien faible. */
@Composable
private fun LinksLayer(links: List<InferenceLink>, modifier: Modifier) {
    val ink = LocalPalette.current.accent
    Canvas(modifier) {
        val board = LinkGeometry(size.width, (size.width.toDp() / 9).roundToPx(), (size.width.toDp() / 9 * 0.05f).roundToPx())
        for (l in links) {
            val c = board.curve(board.center(l.from), board.center(l.to)) ?: continue
            val color = ink.copy(alpha = if (l.isStrong) 0.9f else 0.6f)
            val dash = board.cell * 0.09f
            drawPath(Path().apply { moveTo(c.start.x, c.start.y); quadraticTo(c.control.x, c.control.y, c.end.x, c.end.y) }, color,
                style = Stroke(maxOf(1.2.dp.toPx(), board.cell * 0.04f), cap = StrokeCap.Round,
                    pathEffect = if (l.isStrong) null else PathEffect.dashPathEffect(floatArrayOf(dash, dash))))
            // Pointe : dans quel sens se lit le raisonnement.
            val (left, right) = board.head(c)
            drawPath(Path().apply { moveTo(c.end.x, c.end.y); lineTo(left.x, left.y); lineTo(right.x, right.y); close() }, color)
        }
    }
}

/**
 * Où passent les liens, en pixels, sur une grille de `side` de large. Les cases et la marge des notes (`BoardFrame`,
 * `NotesGrid`) sont arrondies au pixel : sans en tenir compte, l'écart atteint plusieurs pixels au bord droit.
 */
internal class LinkGeometry(private val side: Float, private val pitch: Int, private val margin: Int) {
    val cell = side / 9
    class Curve(val start: Offset, val control: Offset, val end: Offset)

    /** Milieu du petit chiffre ; pour un groupe de cases, milieu de ses petits chiffres. */
    fun center(n: InferenceNode): Offset {
        val cells = n.cells.cells
        val d = n.digit - 1
        return Offset(cells.map { along(Sudoku.col(it), d % 3) }.average().toFloat(), cells.map { along(Sudoku.row(it), d / 3) }.average().toFloat())
    }

    /** Milieu de la zone `third` (0 à 2) dans la ligne ou la colonne `k` ; la dernière reçoit ce qui reste. */
    private fun along(k: Int, third: Int): Float {
        val start = k * pitch
        val extent = minOf(pitch.toFloat(), side - start)
        return start + margin + (extent - 2 * margin) * (third + 0.5f) / 3
    }

    /** `null` si les deux bouts se touchent presque. */
    fun curve(a: Offset, b: Offset): Curve? {
        val length = (b - a).getDistance()
        val gap = cell * 0.17f
        if (length <= gap * 2) return null
        val u = (b - a) / length
        val mid = (a + b) / 2f
        // Légère courbe : un lien ne passe pas sur les candidats alignés entre ses deux bouts.
        // Elle se courbe vers le centre, pour ne jamais sortir de la grille.
        val toCenter = Offset(side / 2, side / 2) - mid
        val bend = (if (-u.y * toCenter.x + u.x * toCenter.y >= 0) 1 else -1) * minOf(length * 0.14f, cell * 0.6f)
        return Curve(a + u * gap, mid + Offset(-u.y, u.x) * bend, b - u * gap)
    }

    /** Les deux coins arrière de la pointe. */
    fun head(c: Curve): Pair<Offset, Offset> {
        val angle = atan2(c.end.y - c.control.y, c.end.x - c.control.x)
        val arrow = cell * 0.14f
        fun corner(da: Float) = Offset(c.end.x - arrow * cos(angle + da), c.end.y - arrow * sin(angle + da))
        return corner(-0.45f) to corner(0.45f)
    }
}

@Composable
private fun TechniqueRow(name: String, level: Level, count: Int, onClick: (() -> Unit)?) {
    val p = LocalPalette.current
    Row(Modifier.fillMaxWidth().let { if (onClick != null) it.clickable(onClick = onClick) else it }.padding(vertical = 8.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        Box(Modifier.size(8.dp).background(level.tint(p.isDark), CircleShape))
        Text(name, Modifier.weight(1f))
        Text("× $count", color = p.secondaryText)
    }
}

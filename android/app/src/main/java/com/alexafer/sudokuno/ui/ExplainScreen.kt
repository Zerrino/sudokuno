package com.alexafer.sudokuno.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.relocation.BringIntoViewRequester
import androidx.compose.foundation.relocation.bringIntoViewRequester
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.MenuBook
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
import androidx.compose.runtime.snapshotFlow
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.alexafer.sudokuno.i18n.L
import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.Level
import com.alexafer.sudokuno.kit.Solver
import com.alexafer.sudokuno.kit.coach.Coach
import com.alexafer.sudokuno.kit.coach.CoachedSolution
import com.alexafer.sudokuno.kit.coach.CoachedStep
import com.alexafer.sudokuno.kit.coach.Tactic
import com.alexafer.sudokuno.model.gridLevel
import com.alexafer.sudokuno.kit.coach.TacticGuide
import com.alexafer.sudokuno.kit.coach.guide
import com.alexafer.sudokuno.model.Settings
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.flow.drop
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch

/**
 * La résolution expliquée d'une grille : les étapes déjà calculées et où en est la lecture. Gardée par `Router` : la rotation
 * ne perd ni le calcul ni la place. `scope` : celui du `Router`.
 */
internal class ExplainState(val givens: Grid, private val scope: CoroutineScope) {
    /** Étapes déjà calculées : elles arrivent une à une, la suite se calcule pendant qu'on lit le début. */
    val steps = mutableStateListOf<CoachedStep>()
    /** Résolution complète, une fois le calcul terminé. */
    var explanation by mutableStateOf<CoachedSolution?>(null)
        private set
    var solution by mutableStateOf<Grid?>(null)
        private set
    var failed by mutableStateOf(false)
        private set
    /** Étape affichée ; `steps.size` = la grille résolue. */
    var index by mutableIntStateOf(0)
        private set
    val reading = StepReading()
    private var job: Job? = null

    /** Tout change ensemble : le temps ou la conséquence d'une étape n'existe pas forcément dans une autre. */
    fun go(i: Int) { reading.show(null); index = i }

    /** Lance le calcul, une seule fois. */
    fun start(uniqueness: Boolean) {
        if (job != null) return
        job = scope.launch(Dispatchers.Default) {
            val sols = Solver.solutions(givens, 2)
            if (sols == null || sols.size != 1) { failed = true; return@launch }
            solution = sols[0]
            explanation = Coach.explain(givens, sols[0], uniqueness) { steps.add(it); isActive }
        }
    }

    /** L'écran est quitté : le calcul s'arrête à l'étape en cours. */
    fun stop() { job?.cancel() }
}

/**
 * Résolution expliquée pas à pas : à chaque étape, la grille avec ses candidats, le motif repéré,
 * la technique utilisée et pourquoi elle marche (ExplainView.swift).
 */
@Composable
internal fun ExplainScreen(state: ExplainState, router: Router) {
    val p = LocalPalette.current
    val context = LocalContext.current
    LaunchedEffect(state) { state.start(Settings(context).uniqueness) }
    val steps = state.steps
    val index = state.index
    // Nouvelle étape, ou début du raisonnement suivi : on relit depuis le haut (pas après une rotation).
    val top = remember { BringIntoViewRequester() }
    LaunchedEffect(state) {
        snapshotFlow { state.index to (state.reading.beat == null) }.drop(1).collect { top.bringIntoView(Rect(0f, 0f, 1f, 1f)) }
    }

    val sol = state.solution
    val ready = sol != null && steps.isNotEmpty()
    val e = state.explanation
    val complete = e != null
    val step = steps.getOrNull(index)

    // La grille reste fixée en haut : on lit le raisonnement dessous sans la perdre de vue.
    SubScreen(L("Explication pas à pas"), router, pinned = if (!ready) null else ({
        // Petits écrans : la grille ne prend pas plus de la moitié de la hauteur.
        BoxWithConstraints(Modifier.fillMaxWidth().heightIn(max = (LocalConfiguration.current.screenHeightDp * 0.46f).dp), contentAlignment = Alignment.Center) {
            Box(Modifier.size(minOf(maxWidth, maxHeight))) { ExplainBoard(state.givens, sol, step, state.reading, L("Explication pas à pas")) }
        }
    })) {
        if (!ready) {
            if (state.failed) Text(L("Cette grille n'a pas de solution unique : impossible de l'expliquer."), color = p.secondaryText)
            else Box(Modifier.fillMaxWidth().padding(top = 80.dp), contentAlignment = Alignment.Center) { CircularProgressIndicator(color = p.accent) }
            return@SubScreen
        }

        // L'étape : technique, raisonnement, effet.
        Column(Modifier.fillMaxWidth().bringIntoViewRequester(top).card(p).padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(if (step == null) L("Grille résolue") else L("Étape %1\$@ sur %2\$@", "${index + 1}", if (complete) "${steps.size}" else "…"),
                    Modifier.weight(1f).testTag("explainProgress"), color = p.secondaryText, fontWeight = FontWeight.SemiBold,
                    style = MaterialTheme.typography.bodyMedium)
                step?.tactic?.let { LevelPill(it.gridLevel) }
            }
            val coach = step?.step
            if (step == null) {
                Text(L("Tu as vu toute la résolution, en %@ étapes.", "${steps.size}"), color = p.success, fontWeight = FontWeight.SemiBold,
                    modifier = Modifier.testTag("explainDone"))
            } else if (coach == null) {
                Text(L("Au-delà des techniques classiques"), fontWeight = FontWeight.Bold, style = MaterialTheme.typography.titleMedium,
                    modifier = Modifier.testTag("explainTechnique"))
                Text(StepText.reveal(step.placements[0]), modifier = Modifier.testTag("explainReason"))
            } else {
                // Le nom mène à la fiche : l'explication reste ouverte dessous, à la même étape.
                TechniqueName(CoachText.title(coach), "explainTechnique", MaterialTheme.typography.titleMedium) { router.openTechnique(coach.tactic) }
                StepExplanation(coach, state.reading)
                coach.tactic.guide?.let { TipBox(coach.tactic, it, router) }
            }
        }

        // Grilles très dures : la suite se calcule pendant qu'on lit.
        if (!complete) Row(Modifier.testTag("explainComputing"), verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            CircularProgressIndicator(Modifier.size(18.dp), color = p.accent, strokeWidth = 2.dp)
            Text(L("Calcul de la suite…"), color = p.secondaryText, style = MaterialTheme.typography.bodyMedium)
        }
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            FilledTonalButton(onClick = { state.go(index - 1) }, enabled = index > 0, modifier = Modifier.weight(1f).heightIn(min = 48.dp).testTag("explainPrevious")) {
                Text(L("Précédent"))
            }
            Button(onClick = { state.go(index + 1) }, enabled = index < (if (complete) steps.size else steps.size - 1), colors = ButtonDefaults.buttonColors(containerColor = p.accentStrong),
                modifier = Modifier.weight(1f).heightIn(min = 48.dp).testTag("explainNext")) { Text(L("Suivant"), fontWeight = FontWeight.SemiBold) }
        }
        // Saute les singletons pour aller au prochain coup qui fait la difficulté de la grille.
        val nextKey = steps.indices.firstOrNull { it > index && steps[it].isKey }
        if (nextKey != null) FilledTonalButton(onClick = { state.go(nextKey) }, modifier = Modifier.fillMaxWidth().heightIn(min = 48.dp).testTag("explainNextKey")) {
            Text(L("Étape clé suivante"))
        }
        if (index > 0) TextButton(onClick = { state.go(0) }, modifier = Modifier.align(Alignment.CenterHorizontally).heightIn(min = 48.dp)) { Text(L("Revenir au début"), color = p.accent) }

        // Techniques utilisées : toucher une ligne mène à sa première utilisation.
        if (e != null) Column(Modifier.fillMaxWidth().card(p).padding(16.dp)) {
            Text(L("Techniques utilisées"), fontWeight = FontWeight.SemiBold, modifier = Modifier.padding(bottom = 4.dp))
            for ((tactic, count) in e.tactics) TechniqueRow(tactic.displayName, tactic.gridLevel, count) {
                state.go(steps.indexOfFirst { it.tactic == tactic })
            }
            if (e.reveals > 0) TechniqueRow(L("Au-delà des techniques classiques"), Level.LEGENDE, e.reveals, null)
        }
    }
}

/** Le repérage propre à cette technique, et le chemin vers sa fiche. */
@Composable
private fun TipBox(tactic: Tactic, guide: TacticGuide, router: Router) {
    val p = LocalPalette.current
    Column(Modifier.fillMaxWidth().background(p.accent.copy(alpha = 0.08f), RoundedCornerShape(12.dp)).padding(start = 12.dp, end = 12.dp, top = 12.dp, bottom = 4.dp)) {
        Column(Modifier.testTag("explainTip"), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Text(L("Comment le repérer"), color = p.accent, fontWeight = FontWeight.SemiBold, style = MaterialTheme.typography.bodyMedium)
            SpottingSteps(guide.spotting, p.secondaryText)
        }
        TextButton(onClick = { router.openTechnique(tactic) }, modifier = Modifier.heightIn(min = 48.dp).testTag("explainGuide"),
            contentPadding = ButtonDefaults.TextButtonWithIconContentPadding) {
            Icon(Icons.AutoMirrored.Rounded.MenuBook, null, Modifier.size(18.dp), tint = p.accent)
            Text(L("Voir la fiche et un exemple"), Modifier.padding(start = 8.dp), color = p.accent, fontWeight = FontWeight.SemiBold)
        }
    }
}

@Composable
private fun TechniqueRow(name: String, level: Level, count: Int, onClick: (() -> Unit)?) {
    val p = LocalPalette.current
    Row(Modifier.fillMaxWidth().let { if (onClick != null) it.clickable(role = Role.Button, onClick = onClick) else it }
        .heightIn(min = 48.dp).padding(vertical = 6.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        Box(Modifier.size(8.dp).background(level.tint(p.isDark), CircleShape))
        Text(name, Modifier.weight(1f))
        Text("× $count", color = p.secondaryText)
    }
}

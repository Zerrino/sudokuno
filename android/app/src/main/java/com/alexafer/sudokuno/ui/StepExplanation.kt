package com.alexafer.sudokuno.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.FormatListBulleted
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowLeft
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowRight
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.alexafer.sudokuno.i18n.L
import com.alexafer.sudokuno.kit.ForcingProof
import com.alexafer.sudokuno.kit.coach.Beat
import com.alexafer.sudokuno.kit.coach.CoachStep
import com.alexafer.sudokuno.kit.coach.Say
import com.alexafer.sudokuno.kit.coach.Tactic

/**
 * Où en est la lecture d'un coup. `beat` : temps montré seul sur la grille ; `walked` : preuve par l'absurde déroulée,
 * nombre de conséquences déjà appliquées. Les deux à `null` = vue d'ensemble. Jamais les deux à la fois : ils changent ensemble.
 */
internal class StepReading(beat: Int? = null) {
    var beat by mutableStateOf(beat)
        private set
    var walked by mutableStateOf<Int?>(null)
        private set

    fun show(beat: Int?) { walked = null; this.beat = beat }
    fun walk(count: Int?) { beat = null; walked = count }
}

/**
 * L'explication d'un coup, à lire d'un bloc ou à suivre temps par temps sur la grille (`ExplainBoard`, qui reçoit la même
 * `reading`). Partagée par l'explication d'une grille et par les fiches de techniques (`StepExplanation.swift`).
 * L'écran qui change de coup remet `reading` à zéro dans le même changement : un autre coup peut avoir moins de temps.
 */
@Composable
internal fun StepExplanation(step: CoachStep, reading: StepReading) {
    // Jamais hors limites, même pendant le changement de coup.
    val current = reading.beat?.takeIf { it in step.beats.indices }
    val proof = step.proof
    Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
        if (current == null) BeatList(step) { reading.show(it) }
        if (proof != null && current == null) ProofList(proof, reading) else BeatControls(step, current, reading)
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

/** Avancer d'un temps à l'autre. Les boutons restent juste sous la grille, à la même place : seule la phrase change. */
@Composable
private fun BeatControls(step: CoachStep, beat: Int?, reading: StepReading) {
    val p = LocalPalette.current
    if (beat != null) {
        val b = step.beats[beat]
        Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            StepButton(Icons.AutoMirrored.Rounded.KeyboardArrowLeft, L("Moment précédent"), "explainBeatBack", beat > 0) { reading.show(beat - 1) }
            val spokenCount = L("Moment %1\$@ sur %2\$@", "${beat + 1}", "${step.beats.size}")
            Text("${beat + 1} / ${step.beats.size}", Modifier.testTag("explainBeatCount").semantics { contentDescription = spokenCount },
                color = p.secondaryText, style = MaterialTheme.typography.bodyMedium, maxLines = 1)
            StepButton(Icons.AutoMirrored.Rounded.KeyboardArrowRight, L("Moment suivant"), "explainBeatForward", beat < step.beats.size - 1) { reading.show(beat + 1) }
            Box(Modifier.weight(1f), contentAlignment = Alignment.CenterEnd) {
                StepButton(Icons.AutoMirrored.Rounded.FormatListBulleted, L("Revenir à la vue d'ensemble"), "explainBeatStop") { reading.show(null) }
            }
        }
        Box(Modifier.fillMaxWidth().testTag("explainCurrentBeat").semantics(mergeDescendants = true) { contentDescription = CoachText.spoken(b) }
            .background(p.accent.copy(alpha = 0.08f), RoundedCornerShape(12.dp)).padding(12.dp)) { BeatText(b, titled = true) }
    } else FilledTonalButton(onClick = { reading.show(0) }, modifier = Modifier.heightIn(min = 48.dp).testTag("explainBeats")) {
        Text(L("Suivre le raisonnement sur la grille"))
    }
    Legend(step)
}

@Composable
private fun StepButton(icon: ImageVector, label: String, tag: String, enabled: Boolean = true, onClick: () -> Unit) {
    FilledTonalButton(onClick = onClick, enabled = enabled, modifier = Modifier.size(56.dp, 48.dp).testTag(tag), contentPadding = PaddingValues(0.dp)) {
        Icon(icon, label)
    }
}

/** Le sens des couleurs, seulement celles que ce coup utilise. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun Legend(step: CoachStep) {
    val p = LocalPalette.current
    if (step.tactic.family == Tactic.Family.FISH) FlowRow(Modifier.testTag("explainLegendFish"),
        horizontalArrangement = Arrangement.spacedBy(16.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
        Swatch(p.hintRegion, L("Zones de départ"))
        Swatch(p.coverRegion, L("Zones d'arrivée"))
    }
    when (legendKind(step)) {
        LegendKind.LINKS -> LegendText(L("Vert : vrai. Bleu : faux. Rouge : retiré. Trait plein : si l'un est faux, l'autre est vrai. Pointillé : si l'un est vrai, l'autre est faux."), "explainLegend")
        LegendKind.EXCLUDED -> LegendText(L("Rouge barré : exclu. Gris : mis de côté pour l'instant."), "explainLegendExcluded")
        null -> {}
    }
}

internal enum class LegendKind { LINKS, EXCLUDED }

/** La phrase de légende d'un coup : les liens d'une chaîne, ou les candidats exclus en chemin ; `null` = aucune. */
internal fun legendKind(step: CoachStep): LegendKind? = when {
    step.links.isNotEmpty() || step.branches.isNotEmpty() -> LegendKind.LINKS
    step.beats.any { it.paint.excluded.isNotEmpty() } -> LegendKind.EXCLUDED
    else -> null
}

@Composable
private fun LegendText(text: String, tag: String) =
    Text(text, Modifier.testTag(tag), color = LocalPalette.current.secondaryText, style = MaterialTheme.typography.bodySmall)

@Composable
private fun Swatch(color: Color, title: String) {
    val p = LocalPalette.current
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        Box(Modifier.size(18.dp).background(color, RoundedCornerShape(4.dp)).border(1.dp, p.gridLine, RoundedCornerShape(4.dp)))
        Text(title, color = p.secondaryText, style = MaterialTheme.typography.bodySmall)
    }
}

/**
 * Preuve par l'absurde : une ligne par conséquence, les suppositions imbriquées en retrait. Chaque ligne qui fait avancer la
 * supposition est un bouton (flèche visible) : il montre la grille à ce moment, comme on la suivrait au crayon.
 * « Dérouler la supposition » fait la même chose depuis le début.
 */
@Composable
private fun ProofList(proof: ForcingProof, reading: StepReading) {
    val p = LocalPalette.current
    val w = reading.walked
    // Dérouler aussi les suppositions imbriquées.
    var detailed by rememberSaveable { mutableStateOf(false) }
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
                        .clickable(role = Role.Button, onClickLabel = L("Montre la grille à ce moment de la supposition")) {
                            reading.walk(minOf(reached, proof.links.size))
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
        FilledTonalButton(onClick = { reading.walk(0) }, modifier = Modifier.heightIn(min = 48.dp).testTag("explainWalk")) {
            Text(L("Dérouler la supposition sur la grille"))
        }
    } else Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        StepButton(Icons.AutoMirrored.Rounded.KeyboardArrowLeft, L("Coup précédent de la supposition"), "explainWalkBack", w > 0) { reading.walk(w - 1) }
        StepButton(Icons.AutoMirrored.Rounded.KeyboardArrowRight, L("Coup suivant de la supposition"), "explainWalkForward", w < proof.links.size) { reading.walk(w + 1) }
        TextButton(onClick = { reading.walk(null) }, modifier = Modifier.heightIn(min = 48.dp).testTag("explainWalkStop")) { Text(L("Revenir à la vue d'ensemble"), color = p.accent) }
    }
    if (proof.isNested) TextButton(onClick = { detailed = !detailed }, modifier = Modifier.heightIn(min = 48.dp).testTag("explainProofDetail")) {
        Text(if (detailed) L("Masquer les preuves imbriquées") else L("Détailler les preuves imbriquées"), color = p.accent)
    }
}

/** Les gestes d'une technique, numérotés : ils se font dans l'ordre. */
@Composable
internal fun SpottingSteps(steps: List<Say>, color: Color = Color.Unspecified) {
    Column(Modifier.fillMaxWidth(), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        steps.forEachIndexed { i, step ->
            Row(Modifier.semantics(mergeDescendants = true) {}, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("${i + 1}.", color = color, fontWeight = FontWeight.SemiBold)
                Text(CoachText.text(step), Modifier.weight(1f), color = color)
            }
        }
    }
}

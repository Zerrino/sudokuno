package com.alexafer.sudokuno.ui

import androidx.compose.foundation.ScrollState
import androidx.compose.foundation.clickable
import androidx.compose.foundation.focusable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowLeft
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowRight
import androidx.compose.material.icons.outlined.LooksOne
import androidx.compose.material.icons.outlined.Verified
import androidx.compose.material.icons.rounded.Visibility
import androidx.compose.material.icons.rounded.WarningAmber
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshotFlow
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.onPlaced
import androidx.compose.ui.layout.positionInParent
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.paneTitle
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.alexafer.sudokuno.i18n.L
import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.coach.CoachedStep
import com.alexafer.sudokuno.kit.coach.Tactic
import com.alexafer.sudokuno.model.gridLevel
import com.alexafer.sudokuno.kit.coach.TacticGuide
import com.alexafer.sudokuno.kit.coach.guide
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.collectLatest
import kotlinx.coroutines.flow.drop
import kotlinx.coroutines.withContext

/** La fiche ouverte et où en est la lecture de son exemple. Gardée par `Router` : la rotation ne perd rien. */
internal class TechniqueState(tactic: Tactic) {
    class Example(val givens: Grid, val step: CoachedStep, val solution: Grid)

    var tactic by mutableStateOf(tactic)
        private set
    var example by mutableStateOf<Example?>(null)
        private set
    /** La recherche du coup est finie. Sans `example` : le moteur n'a pas trouvé le coup, la fiche se lit sans exemple. */
    var searched by mutableStateOf(false)
        private set
    val reading = StepReading(0)

    /** Tout repart à zéro DANS LE MÊME changement : le nouvel exemple peut avoir moins de temps. */
    fun show(t: Tactic) {
        example = null
        searched = false
        reading.show(0)
        tactic = t
    }

    suspend fun load() {
        if (searched) return
        val t = tactic
        val source = t.guide?.example
        // Les motifs extrêmes demandent un instant de recherche : hors du fil de l'écran.
        val found = withContext(Dispatchers.Default) { source?.step(t) }
        if (t != tactic) return
        if (source != null && found?.first?.step != null) {
            // Une preuve par l'absurde s'ouvre sur sa vue d'ensemble, où se trouve la supposition à dérouler.
            reading.show(if (found.first.step?.proof == null) 0 else null)
            example = Example(source.givens, found.first, found.second)
        }
        searched = true
    }
}

/**
 * La fiche d'une technique : l'idée, un exemple qu'on déroule sur une vraie grille, comment la repérer, pourquoi elle marche
 * et l'erreur à éviter (TechniqueView.swift). Elle s'ouvre par-dessus l'écran en cours (liste, explication, partie), qui garde
 * sa place. L'exemple est un état de grille : le moteur y refait le coup et son explication.
 */
@Composable
internal fun TechniqueScreen(state: TechniqueState, fromList: Boolean, onClose: () -> Unit) {
    val tactic = state.tactic
    // Le clavier (et TalkBack) quittent l'écran du dessous.
    val focus = remember { FocusRequester() }
    LaunchedEffect(Unit) { runCatching { focus.requestFocus() } }
    LaunchedEffect(tactic) { state.load() }
    Box(Modifier.fillMaxSize().focusRequester(focus).focusable().semantics { paneTitle = tactic.displayName }) {
        key(tactic) { TechniquePage(state, tactic, fromList, onClose) } // une autre technique se lit depuis le haut
    }
}

@Composable
private fun TechniquePage(state: TechniqueState, tactic: Tactic, fromList: Boolean, onClose: () -> Unit) {
    val scroll = rememberScrollState()
    val guide = tactic.guide
    var nameBottom by remember { mutableIntStateOf(Int.MAX_VALUE) }
    // Le nom est en tête de page ; la barre le reprend quand il a défilé.
    val nameHidden by remember { derivedStateOf { scroll.value >= nameBottom } }
    SubScaffold(if (nameHidden) tactic.displayName else "", onBack = onClose, closes = !fromList) {
        Column(Modifier.weight(1f).fillMaxWidth().verticalScroll(scroll), horizontalAlignment = Alignment.CenterHorizontally) {
            Column(Modifier.widthIn(max = 640.dp).fillMaxWidth().padding(horizontal = 16.dp).padding(bottom = 24.dp), verticalArrangement = Arrangement.spacedBy(20.dp)) {
                Header(tactic, guide, Modifier.onPlaced { nameBottom = (it.positionInParent().y + it.size.height).toInt() })
                if (guide != null) {
                    ExampleSection(state, guide, scroll)
                    Lessons(guide)
                }
                Neighbors(tactic) { state.show(it) }
            }
        }
    }
}

// --- L'idée ---

/** `name` : posé sur le nom. */
@Composable
private fun Header(tactic: Tactic, guide: TacticGuide?, name: Modifier) {
    val p = LocalPalette.current
    Column(Modifier.padding(horizontal = 4.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Text(tactic.displayName, name.semantics { heading() }.testTag("techniqueName"), style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold)
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            LevelPill(tactic.gridLevel)
            Text(tactic.family.displayName, color = p.secondaryText, style = MaterialTheme.typography.bodyMedium)
        }
        if (guide != null) Text(CoachText.text(guide.idea))
        if (tactic.needsUniqueness) Row(Modifier.testTag("techniqueUniqueness"), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Icon(Icons.Outlined.LooksOne, null, Modifier.size(20.dp), tint = p.secondaryText)
            Text(L("Suppose que la grille n'a qu'une solution. C'est le cas de toutes les grilles de Sudokuno."), color = p.secondaryText,
                style = MaterialTheme.typography.bodyMedium)
        }
    }
}

// --- L'exemple ---

@Composable
private fun ExampleSection(state: TechniqueState, guide: TacticGuide, scroll: ScrollState) {
    val p = LocalPalette.current
    val example = state.example
    // Pas d'exemple, ou coup introuvable : la fiche se lit sans cette partie.
    if (guide.example == null || (state.searched && example == null)) return
    var sectionTop by remember { mutableIntStateOf(0) }
    var boardTop by remember { mutableIntStateOf(0) }
    val reduced = Motion.reduced()
    // Dès qu'on suit l'exemple, la grille se cale en haut : elle et la phrase restent visibles ensemble.
    LaunchedEffect(example) {
        if (example != null) snapshotFlow { state.reading.beat to state.reading.walked }.drop(1).collectLatest {
            if (it == null to null) return@collectLatest
            val y = sectionTop + boardTop
            if (reduced) scroll.scrollTo(y) else scroll.animateScrollTo(y)
        }
    }
    Column(Modifier.onPlaced { sectionTop = it.positionInParent().y.toInt() }, verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text(L("Un exemple sur une vraie grille"), Modifier.padding(horizontal = 4.dp).semantics { heading() },
            style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
        // Écran large et bas : la grille laisse la place de lire la phrase dessous.
        BoxWithConstraints(Modifier.fillMaxWidth().heightIn(max = (LocalConfiguration.current.screenHeightDp * 0.6f).dp)
            .onPlaced { boardTop = it.positionInParent().y.toInt() }, contentAlignment = Alignment.Center) {
            Box(Modifier.size(minOf(maxWidth, maxHeight)).aspectRatio(1f), contentAlignment = Alignment.Center) {
                if (example == null) CircularProgressIndicator(color = p.accent)
                else ExplainBoard(example.givens, example.solution, example.step, state.reading, L("Grille d'exemple"))
            }
        }
        example?.step?.step?.let { step ->
            Column(Modifier.fillMaxWidth().card(p).padding(16.dp)) { StepExplanation(step, state.reading) }
        }
    }
}

// --- Repérer, comprendre, éviter l'erreur ---

@Composable
private fun Lessons(guide: TacticGuide) {
    val p = LocalPalette.current
    Column(Modifier.fillMaxWidth().card(p).padding(16.dp), verticalArrangement = Arrangement.spacedBy(16.dp)) {
        Lesson(L("Comment le repérer"), Icons.Rounded.Visibility, p.accent, "techniqueSpotting") {
            Text(CoachText.text(guide.whenToLook), color = p.secondaryText)
            SpottingSteps(guide.spotting)
        }
        HorizontalDivider(color = p.gridLine)
        Lesson(L("Pourquoi ça marche"), Icons.Outlined.Verified, p.success, "techniqueWhy") { Text(CoachText.text(guide.why)) }
        HorizontalDivider(color = p.gridLine)
        Lesson(L("Le piège"), Icons.Rounded.WarningAmber, p.error, "techniqueTrap") { Text(CoachText.text(guide.trap)) }
    }
}

@Composable
private fun Lesson(title: String, icon: ImageVector, tint: Color, tag: String, content: @Composable ColumnScope.() -> Unit) {
    Column(Modifier.testTag(tag), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Icon(icon, null, tint = tint)
            Text(title, Modifier.semantics { heading() }, fontWeight = FontWeight.SemiBold)
        }
        content()
    }
}

// --- Technique suivante ---

@Composable
private fun Neighbors(tactic: Tactic, onShow: (Tactic) -> Unit) {
    val order = TechniqueList.order
    val i = order.indexOf(tactic)
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        order.getOrNull(i + 1)?.let { Neighbor(it, L("Technique suivante"), next = true, "techniqueNext", onShow) }
        order.getOrNull(i - 1)?.let { Neighbor(it, L("Technique précédente"), next = false, "techniquePrevious", onShow) }
    }
}

@Composable
private fun Neighbor(t: Tactic, title: String, next: Boolean, tag: String, onShow: (Tactic) -> Unit) {
    val p = LocalPalette.current
    Row(Modifier.fillMaxWidth().card(p).clickable(role = Role.Button) { onShow(t) }.padding(16.dp).testTag(tag),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        if (!next) Icon(Icons.AutoMirrored.Rounded.KeyboardArrowLeft, null, tint = p.accent)
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            Text(title, color = p.secondaryText, style = MaterialTheme.typography.bodySmall)
            Text(t.displayName, fontWeight = FontWeight.SemiBold)
        }
        if (next) Icon(Icons.AutoMirrored.Rounded.KeyboardArrowRight, null, tint = p.accent)
    }
}

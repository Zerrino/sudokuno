package com.alexafer.sudokuno.ui

import android.view.HapticFeedbackConstants
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.focusable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.Undo
import androidx.compose.material.icons.rounded.Backspace
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.Replay
import androidx.compose.material.icons.rounded.ContentCopy
import androidx.compose.material.icons.rounded.Edit
import androidx.compose.material.icons.rounded.EditNote
import androidx.compose.material.icons.rounded.EmojiEvents
import androidx.compose.material.icons.rounded.Flag
import androidx.compose.material.icons.rounded.HighlightOff
import androidx.compose.material.icons.rounded.Lightbulb
import androidx.compose.material.icons.rounded.Flag
import androidx.compose.material.icons.rounded.MoreHoriz
import androidx.compose.material.icons.rounded.Share
import androidx.compose.material.icons.rounded.SportsScore
import androidx.compose.material.icons.rounded.Star
import androidx.compose.material.icons.rounded.Timer
import androidx.compose.material.icons.rounded.Warning
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Badge
import androidx.compose.material3.BadgedBox
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.input.key.Key
import androidx.compose.ui.input.key.KeyEventType
import androidx.compose.ui.input.key.isCtrlPressed
import androidx.compose.ui.input.key.isMetaPressed
import androidx.compose.ui.input.key.key
import androidx.compose.ui.input.key.onPreviewKeyEvent
import androidx.compose.ui.input.key.type
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.platform.testTag
import androidx.compose.foundation.layout.offset
import androidx.compose.material.icons.rounded.Celebration
import androidx.compose.ui.layout.Layout
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.unit.Constraints
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.repeatOnLifecycle
import com.alexafer.sudokuno.i18n.L
import com.alexafer.sudokuno.kit.Hint
import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.Sudoku
import com.alexafer.sudokuno.kit.Technique
import com.alexafer.sudokuno.kit.coach.Tactic
import com.alexafer.sudokuno.model.AppModel
import com.alexafer.sudokuno.model.CompletionSummary
import com.alexafer.sudokuno.model.GameMode
import com.alexafer.sudokuno.model.GameSession
import com.alexafer.sudokuno.model.ScoreRecord
import com.alexafer.sudokuno.model.label
import kotlinx.coroutines.delay

@Composable
fun GameScreen(model: AppModel, router: Router, session: GameSession) {
    val p = LocalPalette.current
    val settings = model.settings
    val view = LocalView.current
    var summary by remember(session.id) { mutableStateOf<CompletionSummary?>(null) }
    // Grille ratée : l'écran d'échec est affiché (on peut le fermer pour regarder ses erreurs).
    var showFailure by remember(session.id) { mutableStateOf(false) }
    val big = settings.bigScreen
    val focus = remember { FocusRequester() }
    val lifecycle = LocalLifecycleOwner.current

    fun haptic(type: Int) {
        if (!settings.haptics) return
        // CONFIRM / REJECT existent depuis Android 11 ; avant, un simple « tap ».
        view.performHapticFeedback(if (android.os.Build.VERSION.SDK_INT >= 30) type else HapticFeedbackConstants.VIRTUAL_KEY)
    }

    // Chrono : tourne seulement quand l'app est au premier plan
    LaunchedEffect(session.id) {
        lifecycle.repeatOnLifecycle(Lifecycle.State.RESUMED) {
            var ticks = 0
            while (!session.isOver) {
                delay(1000)
                session.tick()
                if (++ticks % 10 == 0) model.save(session)
            }
        }
    }
    LaunchedEffect(session.lastEvent) {
        when (val e = session.lastEvent) {
            is GameSession.Event.Placed -> haptic(
                if (!e.correct) HapticFeedbackConstants.REJECT
                else if (e.completedUnits > 0) HapticFeedbackConstants.CONFIRM else HapticFeedbackConstants.KEYBOARD_TAP
            )
            GameSession.Event.Completed -> if (summary == null) {
                haptic(HapticFeedbackConstants.CONFIRM)
                summary = model.complete(session)
            }
            GameSession.Event.Failed -> if (!showFailure) {
                haptic(HapticFeedbackConstants.REJECT)
                model.fail(session)
                showFailure = true
            }
            null -> {}
        }
    }
    // À l'ouverture, et quand une fiche de technique se referme : le clavier revient à la partie.
    val covering = router.technique != null
    LaunchedEffect(covering) { if (!covering) runCatching { focus.requestFocus() } }

    BoxWithConstraints(
        Modifier.fillMaxSize().background(p.background).safeDrawingPadding()
            .focusRequester(focus).focusable()
            .onPreviewKeyEvent { ev ->
                if (ev.type != KeyEventType.KeyDown) return@onPreviewKeyEvent false
                handleKey(session, ev.key, ev.isCtrlPressed || ev.isMetaPressed)
            },
    ) {
        val mw = maxWidth
        val wide = maxWidth > maxHeight && maxWidth > 700.dp
        // Écran de fin affiché : TalkBack ne doit plus atteindre la grille ni les touches en dessous (fenêtre modale).
        val covered = summary != null || showFailure
        val hidden = if (covered) Modifier.clearAndSetSemantics {} else Modifier
        if (wide) {
            Row(Modifier.fillMaxSize().padding(if (big) 10.dp else 24.dp).then(hidden), horizontalArrangement = Arrangement.spacedBy(28.dp)) {
                Box(Modifier.weight(1f).fillMaxSize(), contentAlignment = Alignment.Center) { Board(model, session) }
                Column(Modifier.width(minOf(400.dp, mw * 0.38f)).fillMaxSize(), verticalArrangement = Arrangement.spacedBy(16.dp)) {
                    Header(model, router, session)
                    InfoRow(session, settings.showMistakes)
                    HintArea(session, router)
                    Spacer(Modifier.weight(1f))
                    ValidateArea(session, showFailure) { showFailure = true }
                    Controls(session, big)
                    NumberPad(session, grid = true, big = big)
                }
            }
        } else {
            Column(
                // Grand écran : la grille va d'un bord à l'autre, sans largeur maximale.
                Modifier.fillMaxSize().padding(horizontal = if (big) 4.dp else 16.dp, vertical = if (big) 4.dp else 8.dp)
                    .let { if (big) it else it.widthIn(max = if (mw > 700.dp) 820.dp else 640.dp) }
                    .align(Alignment.TopCenter).then(hidden),
                verticalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                Header(model, router, session)
                InfoRow(session, settings.showMistakes)
                // Le bandeau d'indice s'affiche sous la grille sans la faire bouger (avant, elle remontait à chaque indice).
                BoardWithHint(Modifier.weight(1f).fillMaxWidth().padding(top = 4.dp), 12.dp,
                    board = { Board(model, session) }, banner = { HintArea(session, router, resize = false) })
                ValidateArea(session, showFailure) { showFailure = true }
                Controls(session, big)
                NumberPad(session, grid = false, big = big)
            }
        }
        summary?.let { CompletionOverlay(model, router, it, session.puzzle.givens) }
        if (showFailure) FailureOverlay(model, router, session) { showFailure = false }
    }
}

/**
 * La grille en haut de la zone, le bandeau d'indice dessous (`BoardWithHint` en Swift) : la grille ne bouge pas quand le
 * bandeau s'ouvre ; elle ne rétrécit (carrée et centrée) que s'il n'y a pas la place pour les deux. Elle garde au moins
 * `MIN_BOARD` : c'est alors le texte du bandeau qui défile.
 */
@Composable
private fun BoardWithHint(modifier: Modifier, spacing: Dp, board: @Composable () -> Unit, banner: @Composable () -> Unit) {
    Layout(contents = listOf(board, banner), modifier = modifier) { (boardParts, bannerParts), c ->
        val width = c.maxWidth
        val bannerMax = if (c.hasBoundedHeight) maxOf(0, c.maxHeight - spacing.roundToPx() - minOf(width, MIN_BOARD.roundToPx())) else Constraints.Infinity
        val bannerPlaced = bannerParts.map { it.measure(Constraints(maxWidth = width, maxHeight = bannerMax)) }
        val bannerHeight = bannerPlaced.maxOfOrNull { it.height } ?: 0
        val gap = if (bannerHeight > 0) spacing.roundToPx() else 0
        val room = if (c.hasBoundedHeight) c.maxHeight - bannerHeight - gap else width
        val side = maxOf(0, minOf(width, room))
        val boardPlaced = boardParts.map { it.measure(Constraints.fixed(side, side)) }
        val height = if (c.hasBoundedHeight) c.maxHeight else side + gap + bannerHeight
        layout(width, height) {
            boardPlaced.forEach { it.place((width - side) / 2, 0) }
            bannerPlaced.forEach { it.place(0, side + gap) }
        }
    }
}

/** Côté minimal de la grille quand le bandeau d'indice prend de la place : cases de près de 22 dp. */
private val MIN_BOARD = 195.dp

private fun handleKey(session: GameSession, key: Key, command: Boolean): Boolean {
    val digits = mapOf(Key.One to 1, Key.Two to 2, Key.Three to 3, Key.Four to 4, Key.Five to 5, Key.Six to 6,
        Key.Seven to 7, Key.Eight to 8, Key.Nine to 9, Key.NumPad1 to 1, Key.NumPad2 to 2, Key.NumPad3 to 3,
        Key.NumPad4 to 4, Key.NumPad5 to 5, Key.NumPad6 to 6, Key.NumPad7 to 7, Key.NumPad8 to 8, Key.NumPad9 to 9)
    digits[key]?.let { session.input(it); return true }
    when (key) {
        Key.DirectionUp -> session.moveSelection(-1, 0)
        Key.DirectionDown -> session.moveSelection(1, 0)
        Key.DirectionLeft -> session.moveSelection(0, -1)
        Key.DirectionRight -> session.moveSelection(0, 1)
        Key.Backspace, Key.Delete, Key.Zero -> session.erase()
        Key.N -> session.notesMode = !session.notesMode
        Key.H -> session.advanceHint()
        else -> return false
    }
    return true
}

// --- En-tête ---

@Composable
private fun Header(model: AppModel, router: Router, session: GameSession) {
    val p = LocalPalette.current
    val context = LocalContext.current
    val clipboard = LocalClipboardManager.current
    var menu by remember { mutableStateOf(false) }
    var confirmAbandon by remember { mutableStateOf(false) }
    var copied by remember { mutableStateOf(false) }

    Row(verticalAlignment = Alignment.CenterVertically) {
        RoundIcon(Icons.Rounded.Close, L("Fermer"), "closeGame") { model.save(session); router.activeGame = null }
        Column(Modifier.weight(1f), horizontalAlignment = Alignment.CenterHorizontally) {
            Text(GameMode.title(session.mode, session.puzzle.code, session.puzzle.level, session.rating), fontWeight = FontWeight.SemiBold,
                textAlign = TextAlign.Center)
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                if (model.settings.showTimer) Text(clock(session.elapsed), color = p.secondaryText, style = MaterialTheme.typography.bodyMedium)
                val live = session.liveScore
                if (model.settings.showScore && !session.strict && live != null) LiveScoreLabel(live, session.lastGain)
            }
        }
        Box {
            RoundIcon(Icons.Rounded.MoreHoriz, L("Plus d'options"), "gameMenu") { menu = true }
            DropdownMenu(expanded = menu, onDismissRequest = { menu = false }) {
                // Un code qui contient la grille (60 caractères) remplirait le menu : il s'affiche en entier une fois copié.
                DropdownMenuItem(text = { Text(if (session.puzzle.code.grid == null) L("Copier le code %@", session.puzzle.code.string) else L("Copier le code")) },
                    leadingIcon = { Icon(Icons.Rounded.ContentCopy, null) },
                    onClick = { clipboard.setText(AnnotatedString(session.puzzle.code.string)); copied = true; menu = false })
                DropdownMenuItem(text = { Text(L("Partager cette grille")) },
                    leadingIcon = { Icon(Icons.Rounded.Share, null) },
                    onClick = { menu = false; ShareContent.share(context, ShareContent.inviteMessage(session.puzzle.code, session.puzzle.level.label(session.rating))) })
                if (!session.isOver) {
                    HorizontalDivider()
                    DropdownMenuItem(text = { Text(L("Abandonner la partie"), color = p.error) },
                        leadingIcon = { Icon(Icons.Rounded.Flag, null, tint = p.error) },
                        onClick = { menu = false; confirmAbandon = true }, modifier = Modifier.testTag("abandonItem"))
                }
            }
        }
    }
    if (confirmAbandon) AlertDialog(
        onDismissRequest = { confirmAbandon = false },
        title = { Text(L("Abandonner cette partie ?")) },
        text = { Text(L("Elle sera rangée dans l'historique avec les parties terminées. Tu pourras la reprendre à tout moment.")) },
        confirmButton = {
            TextButton(onClick = { confirmAbandon = false; model.abandon(session); router.activeGame = null },
                modifier = Modifier.testTag("confirmAbandon")) { Text(L("Abandonner"), color = p.error) }
        },
        dismissButton = { TextButton(onClick = { confirmAbandon = false }) { Text(L("Annuler")) } },
    )
    if (copied) AlertDialog(
        onDismissRequest = { copied = false }, title = { Text(L("Code copié")) }, text = { Text(session.puzzle.code.string) },
        confirmButton = { TextButton(onClick = { copied = false }) { Text(L("OK")) } },
    )
}

@Composable
fun RoundIcon(icon: androidx.compose.ui.graphics.vector.ImageVector, description: String, tag: String, onClick: () -> Unit) {
    val p = LocalPalette.current
    IconButton(onClick = onClick, modifier = Modifier.size(48.dp).clip(CircleShape).background(p.card).testTag(tag)) {
        Icon(icon, description, tint = p.accent)
    }
}

@Composable
private fun InfoRow(session: GameSession, showMistakes: Boolean) {
    val p = LocalPalette.current
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(14.dp)) {
        val limit = session.mistakeLimit
        if (session.practice) Text(L("Entraînement"), color = p.secondaryText, fontWeight = FontWeight.SemiBold,
            style = MaterialTheme.typography.bodyMedium, modifier = Modifier.testTag("practiceMode"))
        if (session.strict && !session.isFailed) {
            // Mode validation : aucun compteur, rien n'est signalé avant la fin.
            Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.testTag("strictMode")) {
                Icon(Icons.Rounded.CheckCircle, null, Modifier.size(18.dp), tint = p.secondaryText)
                Text(" " + L("Validation à la fin"), color = p.secondaryText, fontWeight = FontWeight.SemiBold)
            }
        } else if (showMistakes || limit != null || session.isFailed) Row(verticalAlignment = Alignment.CenterVertically,
            // TalkBack : « Erreurs : 1 sur 3 » (le maximum aussi, comme « 1/3 » à l'écran).
            modifier = Modifier.testTag("mistakes").clearAndSetSemantics {
                contentDescription = limit?.let { L("Erreurs : %1\$lld sur %2\$lld", session.mistakes, it) } ?: L("%lld erreurs", session.mistakes)
            }) {
            // Erreurs commises, et le maximum toléré à ce niveau.
            Icon(Icons.Rounded.HighlightOff, null, Modifier.size(18.dp), tint = if (session.mistakes > 0) p.error else p.secondaryText)
            Text(" ${session.mistakes}" + (limit?.let { "/$it" } ?: ""), color = if (session.mistakes > 0) p.error else p.secondaryText,
                fontWeight = FontWeight.SemiBold)
        }
        // Légende : ni indice ni compteur d'indices (`GameSession.hintsAvailable`).
        Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.testTag("hintsInfo")) {
            Icon(Icons.Rounded.Lightbulb, null, Modifier.size(18.dp), tint = p.secondaryText)
            Text(if (session.hintsAvailable) " ${session.hintsUsed}/${GameSession.MAX_HINTS}" else " " + L("Sans aide"),
                color = p.secondaryText, fontWeight = FontWeight.SemiBold)
        }
        Spacer(Modifier.weight(1f))
        session.challenge?.let { c ->
            // Pas d'émoji dans l'app : icônes Material (les émojis restent dans les messages partagés).
            val tint = if (session.elapsed < c.seconds) p.accent else p.error
            Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.testTag("challengeLabel").semantics(mergeDescendants = true) {
                contentDescription = L("Battre %@", clock(c.seconds)) + ", " + ShareContent.hintsPlain(c.hints, true)
            }) {
                Icon(Icons.Rounded.SportsScore, null, Modifier.size(18.dp), tint = tint)
                Text(" " + L("Battre %@", clock(c.seconds)), color = tint, fontWeight = FontWeight.SemiBold)
                Icon(Icons.Rounded.Lightbulb, null, Modifier.padding(start = 6.dp).size(16.dp), tint = tint)
                Text("${c.hints}", color = tint, fontWeight = FontWeight.SemiBold)
            }
        }
    }
}

// --- Grille ---

@Composable
fun Board(model: AppModel, session: GameSession) {
    val s = model.settings
    BoardFrame { i, cell ->
        val error = isError(session, s.showMistakes, s.highlightConflicts, i)
        val fill = fill(session, s.highlightSameDigits, s.highlightRelated, error, i)
        CellView(session.values[i], session.notes[i], session.isGiven(i), error,
            { p -> fill.color(p) }, cell,
            Modifier.clickable { session.select(i) }.testTag("cell-$i").semantics {
                contentDescription = cellLabel(session, i, error)
                selected = session.selected == i
            }, bigNotes = s.bigScreen, ring = { p -> CellFill.ring(error, session.selected == i, p) })
    }
}

/** Cadre commun à toutes les grilles (jeu, créateur, explication) : 81 cases carrées, traits et coins arrondis. */
@Composable
fun BoardFrame(modifier: Modifier = Modifier, cell: @Composable (index: Int, size: Dp) -> Unit) {
    val p = LocalPalette.current
    BoxWithConstraints(modifier.fillMaxWidth().aspectRatio(1f)) {
        val side = minOf(maxWidth, maxHeight)
        Box(Modifier.size(side).align(Alignment.Center).clip(RoundedCornerShape(14.dp)).background(p.board)
            .border(2.5.dp, p.gridBold, RoundedCornerShape(14.dp))) {
            Column {
                for (r in 0 until 9) Row {
                    for (c in 0 until 9) cell(r * 9 + c, side / 9)
                }
            }
            GridLines(p)
        }
    }
}

private fun isError(session: GameSession, showMistakes: Boolean, conflicts: Boolean, i: Int): Boolean {
    if (session.isGiven(i) || session.values[i] == 0) return false
    // Grille ratée : les chiffres faux sont toujours montrés. Mode validation : jamais avant.
    if (session.isFailed) return session.isWrong(i)
    return (showMistakes && session.revealsMistakes && session.isWrong(i)) || (conflicts && session.hasConflict(i))
}

/** Fond d'une case : une erreur montrée garde toujours son fond rouge pâle (`CellFill.resolve`). */
private fun fill(session: GameSession, same: Boolean, related: Boolean, error: Boolean, i: Int): CellFill {
    val hint = session.activeHint
    val hintFill = when {
        hint == null -> null
        session.hintStage >= 2 && hint.cell == i -> CellFill.HINT_CELL
        session.hintStage >= 2 && i in hint.focus -> CellFill.HINT_FOCUS
        i in hint.region -> CellFill.HINT_REGION
        else -> null
    }
    val sel = session.selected
    val v = sel?.let { session.values[it] } ?: 0
    return CellFill.resolve(
        isError = error, hint = hintFill, isSelected = sel == i,
        sameDigit = same && v != 0 && session.values[i] == v,
        related = related && sel != null && (Sudoku.row(i) == Sudoku.row(sel) || Sudoku.col(i) == Sudoku.col(sel) || Sudoku.box(i) == Sudoku.box(sel)),
    )
}

private fun cellLabel(session: GameSession, i: Int, error: Boolean): String {
    val parts = mutableListOf(L("Ligne %1\$lld, colonne %2\$lld", Sudoku.row(i) + 1, Sudoku.col(i) + 1))
    val v = session.values[i]
    if (v != 0) {
        parts.add(if (session.isGiven(i)) L("%lld, donné", v) else "$v")
        if (error) parts.add(L("erreur"))
    } else {
        parts.add(L("vide"))
        val n = Sudoku.digits(session.notes[i])
        if (n.isNotEmpty()) parts.add(L("notes %@", n.joinToString(" ")))
    }
    return parts.joinToString(", ")
}

/**
 * Une case. Erreur montrée : chiffre rouge ET cadre rouge dans la case (le cadre ne dépend pas de la couleur : un joueur
 * daltonien voit l'erreur). `ring` : contour de la case sélectionnée quand son fond est pris par l'erreur.
 */
@Composable
fun CellView(value: Int, notes: Int, isGiven: Boolean, isError: Boolean, background: (Palette) -> Color, size: Dp, modifier: Modifier,
             bigNotes: Boolean = false, noteColor: ((Int) -> Color?)? = null, ghostNotes: Int = 0, ring: (Palette) -> Color? = { null }) {
    val p = LocalPalette.current
    val fontSize = with(LocalDensity.current) { (size * 0.58f).toSp() }
    Box(modifier.size(size).background(background(p)), contentAlignment = Alignment.Center) {
        ring(p)?.let { Box(Modifier.matchParentSize().border(maxOf(2.dp, size * 0.06f), it, RoundedCornerShape(size * 0.06f))) }
        if (value != 0 && isError) Box(Modifier.matchParentSize().padding(size * 0.07f)
            .border(maxOf(1.5.dp, size * 0.05f), p.error, RoundedCornerShape(size * 0.16f)))
        if (value != 0) {
            Text("$value", fontSize = fontSize, lineHeight = fontSize, fontWeight = if (isGiven) FontWeight.SemiBold else FontWeight.Medium,
                color = if (isError) p.error else if (isGiven) p.given else p.entry)
        } else if (notes != 0 || ghostNotes != 0) {
            NotesGrid(notes, size, big = bigNotes, highlight = noteColor, ghost = ghostNotes)
        }
    }
}

/** Notes : grille 3 × 3 de zones égales, chaque chiffre centré dans la sienne (1 en haut à gauche, 9 en bas à droite). */
@Composable
fun NotesGrid(notes: Int, size: Dp, big: Boolean = false, ghost: Int = 0, highlight: ((Int) -> Color?)? = null) {
    val p = LocalPalette.current
    // Mode grand écran : chiffres plus gros et plus gras.
    val noteSize = with(LocalDensity.current) { (size * (if (big) 0.32f else 0.27f)).toSp() }
    val style = androidx.compose.ui.text.TextStyle(
        fontSize = noteSize, lineHeight = noteSize, fontWeight = if (big) FontWeight.SemiBold else FontWeight.Medium, color = p.note, textAlign = TextAlign.Center,
        platformStyle = androidx.compose.ui.text.PlatformTextStyle(includeFontPadding = false),
        lineHeightStyle = androidx.compose.ui.text.style.LineHeightStyle(
            androidx.compose.ui.text.style.LineHeightStyle.Alignment.Center,
            androidx.compose.ui.text.style.LineHeightStyle.Trim.Both,
        ),
    )
    Column(Modifier.size(size).padding(size * 0.05f)) {
        for (r in 0 until 3) Row(Modifier.weight(1f).fillMaxWidth()) {
            for (c in 0 until 3) {
                val d = r * 3 + c + 1
                Box(Modifier.weight(1f).fillMaxSize(), contentAlignment = Alignment.Center) {
                    if (notes and Sudoku.bit(d) != 0) {
                        // Explication : un candidat mis en avant prend sa couleur et s'épaissit.
                        val tint = highlight?.invoke(d)
                        Text("$d", style = if (tint == null) style else style.copy(color = tint, fontWeight = FontWeight.Black), maxLines = 1, softWrap = false)
                    } else if (ghost and Sudoku.bit(d) != 0) {
                        // Replay : candidat possible que le joueur n'avait pas noté, en pâle.
                        Text("$d", style = style.copy(color = p.note.copy(alpha = 0.35f)), maxLines = 1, softWrap = false)
                    }
                }
            }
        }
    }
}

@Composable
fun GridLines(p: Palette) {
    Canvas(Modifier.fillMaxSize()) {
        val step = size.width / 9
        for (k in 1 until 9) {
            val bold = k % 3 == 0
            val w = if (bold) 2.dp.toPx() else 0.75.dp.toPx()
            val color = if (bold) p.gridBold else p.gridLine
            drawLine(color, Offset(k * step, 0f), Offset(k * step, size.height), w)
            drawLine(color, Offset(0f, k * step), Offset(size.width, k * step), w)
        }
    }
}

// --- Contrôles ---

/** Mode validation : quand la grille est pleine, c'est au joueur de la faire vérifier. */
@Composable
private fun ValidateArea(session: GameSession, failureShown: Boolean, reopen: () -> Unit) {
    val p = LocalPalette.current
    if (session.canValidate) {
        Button(onClick = { session.validate() }, colors = ButtonDefaults.buttonColors(containerColor = p.accentStrong),
            modifier = Modifier.fillMaxWidth().height(48.dp).testTag("validateButton")) {
            Icon(Icons.Rounded.CheckCircle, null); Spacer(Modifier.width(8.dp)); Text(L("Valider la grille"), fontWeight = FontWeight.SemiBold)
        }
    } else if (session.isFailed && !failureShown) {
        OutlinedButton(onClick = reopen, modifier = Modifier.fillMaxWidth().height(48.dp).testTag("failureReopen")) {
            Text(L("Grille ratée"), color = p.error, fontWeight = FontWeight.SemiBold)
        }
    }
}

@Composable
private fun Controls(session: GameSession, big: Boolean) {
    Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
        Control(L("Effacer"), Icons.Rounded.Backspace, "eraseButton", !session.isOver, Modifier.weight(1f), big) { session.erase() }
        Control(if (session.notesMode) L("Notes : oui") else L("Notes"), if (session.notesMode) Icons.Rounded.EditNote else Icons.Rounded.Edit,
            "notesButton", !session.isOver, Modifier.weight(1f), big, active = session.notesMode) { session.notesMode = !session.notesMode }
        if (session.hintsAvailable) {
            // Plus d'indice, mais une erreur en rouge : l'indice gratuit reste proposé, avec « ! » à la place de « 0 ».
            val free = session.freeHintAvailable
            val spoken = L("Il y a une erreur")
            Control(L("Indice"), Icons.Rounded.Lightbulb, "hintButton",
                (session.hintsRemaining > 0 || free || session.activeHint != null) && !session.isOver,
                Modifier.weight(1f).semantics { if (free) stateDescription = spoken }, big,
                badge = if (free) "!" else "${session.hintsRemaining}", badgeActive = free || session.hintsRemaining > 0) {
                session.advanceHint()
            }
        }
    }
}

@Composable
private fun Control(title: String, icon: androidx.compose.ui.graphics.vector.ImageVector, tag: String, enabled: Boolean, modifier: Modifier,
                    big: Boolean = false, active: Boolean = false, badge: String? = null, badgeActive: Boolean = true, onClick: () -> Unit) {
    val p = LocalPalette.current
    Column(
        modifier.heightIn(min = if (big) 70.dp else 56.dp).clip(RoundedCornerShape(28.dp)).background(p.card)
            .clickable(enabled = enabled, role = Role.Button, onClick = onClick).padding(vertical = 8.dp).alpha(if (enabled) 1f else 0.4f).testTag(tag),
        horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center,
    ) {
        // Pastille : chiffre blanc sur l'accent foncé (≥ 4,5:1 en clair et en sombre), gris foncé quand il n'en reste plus.
        BadgedBox(badge = { if (badge != null) Badge(containerColor = if (badgeActive) p.accentStrong else p.badgeEmpty,
            contentColor = Color.White) { Text(badge, fontWeight = FontWeight.Bold) } }) {
            Icon(icon, null, tint = if (active) p.accent else MaterialTheme.colorScheme.onSurface)
        }
        Text(title, style = if (big) MaterialTheme.typography.labelLarge else MaterialTheme.typography.labelSmall,
            color = if (active) p.accent else MaterialTheme.colorScheme.onSurface, maxLines = 1)
    }
}

@Composable
private fun NumberPad(session: GameSession, grid: Boolean, big: Boolean) {
    // Mode grand écran : touches plus grandes.
    val extra = if (big) 14 else 0
    if (grid) {
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            for (r in 0 until 3) Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                for (c in 1..3) Key(session, r * 3 + c, Modifier.weight(1f).height((72 + extra).dp), 34 + extra / 2)
            }
        }
    } else {
        Row(horizontalArrangement = Arrangement.spacedBy(if (big) 4.dp else 6.dp)) {
            for (d in 1..9) Key(session, d, Modifier.weight(1f).height((60 + extra).dp), 26 + extra / 2)
        }
    }
}

@Composable
private fun Key(session: GameSession, d: Int, modifier: Modifier, size: Int) {
    val p = LocalPalette.current
    val placed = session.placedCount(d)
    val done = placed >= 9
    Column(
        modifier.clip(RoundedCornerShape(12.dp)).background(p.card).clickable(enabled = !done && !session.isOver) { session.input(d) }
            .alpha(if (done) 0.3f else 1f).testTag("key-$d")
            .semantics { contentDescription = if (session.notesMode) L("Note %lld", d) else "$d" },
        horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.Center,
    ) {
        Text("$d", fontSize = size.sp, fontWeight = if (session.notesMode) FontWeight.Normal else FontWeight.SemiBold,
            color = if (session.notesMode) p.note else p.entry)
        if (!done) Text("${9 - placed}", fontSize = 11.sp, color = p.secondaryText)
    }
}

// --- Indice ---

/** `resize` : le bandeau s'ouvre en glissant (colonne de côté) ; sinon fondu seul, il ne pousse rien (sous la grille). */
@Composable
private fun HintArea(session: GameSession, router: Router, resize: Boolean = true) {
    val hint = session.activeHint
    val reduced = Motion.reduced()
    AnimatedVisibility(hint != null,
        enter = if (resize) Motion.enter(reduced) else Motion.fadeAppear(reduced),
        exit = if (resize) Motion.exit(reduced) else Motion.fadeAway(reduced)) {
        if (hint != null) HintBanner(hint, session.hintStage, onNext = { session.advanceHint() }, onClose = { session.clearHint() },
            onTechnique = { router.openTechnique(it) })
    }
}

@Composable
private fun HintBanner(hint: Hint, stage: Int, onNext: () -> Unit, onClose: () -> Unit, onTechnique: (Tactic) -> Unit) {
    val p = LocalPalette.current
    val region = regionName(hint)
    val title = when (hint.kind) {
        Hint.Kind.MISTAKE -> L("Il y a une erreur")
        Hint.Kind.NOTE_MISTAKE -> L("Une de tes notes est fausse")
        Hint.Kind.REVELATION -> L("Coup difficile")
        Hint.Kind.PLACEMENT -> hint.technique?.displayName ?: L("Indice")
    }
    val message = when (hint.kind) {
        Hint.Kind.MISTAKE -> if (stage >= 2) L("Ce chiffre ne correspond pas à la solution.") else L("Un des chiffres de ce bloc est faux.")
        // Note fausse : la zone, puis la case (même parcours qu'une erreur).
        Hint.Kind.NOTE_MISTAKE -> if (stage >= 2) L("Le bon chiffre manque dans les notes de cette case.")
            else L("Dans ce bloc, une case a perdu le bon chiffre de ses notes.")
        Hint.Kind.REVELATION -> if (stage >= 2) L("Cette case est la plus contrainte de la grille.") else L("Aucune technique classique ne s'applique ici. Regarde ce bloc.")
        Hint.Kind.PLACEMENT -> if (stage >= 2) when (hint.technique) {
            Tactic.NAKED_SINGLE, Tactic.FULL_HOUSE -> L("Dans cette case, un seul chiffre est encore possible. Lequel ?")
            Tactic.HIDDEN_SINGLE_BOX, Tactic.HIDDEN_SINGLE_LINE -> L("Dans %@, un des chiffres manquants ne peut aller que dans cette case. Lequel ?", region)
            else -> L("Cette case n'a plus qu'une possibilité.")
        } else L("Regarde %@.", region) + (hint.supportingTechnique?.let { " " + L("Pense d'abord à éliminer des candidats (%@).", it.displayName) } ?: "")
    }
    // TalkBack : « le bloc en haut à gauche » plutôt que « le bloc 1 » (texte affiché inchangé).
    val spokenMessage = message.replace(region, StepText.spoken { regionName(hint) })
    // Le nom de la technique mène à sa fiche, sans quitter la partie.
    val named = hint.technique.takeIf { hint.kind == Hint.Kind.PLACEMENT }
    // Un nom à toucher fait déjà 48 dp de haut : pas de marge en plus, l'ampoule et la croix s'alignent sur lui.
    Row(Modifier.fillMaxWidth().card(p).padding(start = 14.dp, top = if (named != null) 0.dp else 6.dp), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        val warning = hint.kind == Hint.Kind.MISTAKE || hint.kind == Hint.Kind.NOTE_MISTAKE
        Icon(if (warning) Icons.Rounded.Warning else Icons.Rounded.Lightbulb, null, Modifier.padding(top = if (named != null) 12.dp else 0.dp),
            tint = if (warning) p.error else p.flameEnd)
        Column(Modifier.weight(1f)) {
            // Le texte défile si la place manque (petit écran avec une grande police) ; le bouton reste toujours visible.
            Column(Modifier.weight(1f, fill = false).verticalScroll(rememberScrollState())) {
                Box(Modifier.testTag("hintTitle")) {
                    // La zone de toucher déborde sur le message, sans agrandir le bandeau.
                    if (named != null) TechniqueName(title, "hintTechnique", overlap = 12.dp) { onTechnique(named) }
                    else Text(title, fontWeight = FontWeight.Bold, lineHeight = 20.sp)
                }
                Text(message, color = p.secondaryText, style = MaterialTheme.typography.bodyMedium,
                    modifier = Modifier.semantics { contentDescription = spokenMessage })
                val support = hint.supportingTechnique.takeIf { hint.kind == Hint.Kind.PLACEMENT && stage < 2 }
                if (support != null) TechniqueName(support.displayName, "hintSupport") { onTechnique(support) }
            }
            // Vrai bouton de 48 dp de haut (avant : un texte touchable de la hauteur d'une ligne).
            TextButton(onClick = onNext, modifier = Modifier.heightIn(min = 48.dp).testTag("hintNext"),
                contentPadding = androidx.compose.foundation.layout.PaddingValues(horizontal = 0.dp)) {
                Text(
                    if (stage >= 2) when (hint.kind) {
                        Hint.Kind.MISTAKE -> L("Effacer l'erreur")
                        Hint.Kind.NOTE_MISTAKE -> L("Corriger la note")
                        else -> L("Révéler le chiffre")
                    } else L("Montrer la case"),
                    color = p.accent, fontWeight = FontWeight.SemiBold,
                )
            }
        }
        // La croix reste dans le coin ; sa zone de toucher fait 48 dp (avant : 18 dp).
        IconButton(onClick = onClose, modifier = Modifier.offset(y = if (named != null) 0.dp else (-6).dp).size(48.dp).testTag("hintClose")) {
            Icon(Icons.Rounded.Close, L("Fermer l'indice"), Modifier.size(18.dp), tint = p.secondaryText)
        }
    }
}

private fun regionName(hint: Hint): String {
    val cells = hint.region.toSet()
    for (u in 0 until 27) if (Sudoku.units[u].toSet() == cells) {
        return when (val k = Sudoku.unitName(u)) {
            is Sudoku.UnitKind.Row -> L("la ligne %lld", k.index + 1)
            is Sudoku.UnitKind.Column -> L("la colonne %lld", k.index + 1)
            is Sudoku.UnitKind.Box -> if (StepText.speaking) StepText.boxName(k.index) else L("le bloc %lld", k.index + 1)
        }
    }
    return L("cette zone")
}

// --- Fin de partie ---

@Composable
private fun CompletionOverlay(model: AppModel, router: Router, summary: CompletionSummary, givens: Grid) {
    val p = LocalPalette.current
    val context = LocalContext.current
    val streak = model.state.streak.current
    Box(Modifier.fillMaxSize().background(Color.Black.copy(alpha = 0.3f)).clickable(enabled = false) {}, contentAlignment = Alignment.Center) {
        Column(
            Modifier.padding(20.dp).widthIn(max = 520.dp).verticalScroll(rememberScrollState())
                .background(p.card, RoundedCornerShape(28.dp)).padding(24.dp),
            horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            Icon(if (summary.isPerfect) Icons.Rounded.Star else Icons.Rounded.CheckCircle, null, Modifier.size(64.dp),
                tint = if (summary.isPerfect) p.flameStart else p.success)
            Text(if (summary.isPerfect) L("Parfait !") else L("Bravo !"), fontSize = 32.sp, fontWeight = FontWeight.ExtraBold,
                modifier = Modifier.testTag("completionTitle"))
            Text(when (summary.mode) {
                GameMode.Daily -> if (summary.countsForDaily) L("Sudoku du jour réussi") else L("Grille d'un jour passé réussie")
                GameMode.LevelGame -> L("Grille %@ terminée", summary.level.displayName)
                is GameMode.Shared -> L("Grille partagée terminée")
            }, color = p.secondaryText, fontWeight = FontWeight.SemiBold, textAlign = TextAlign.Center)
            if (summary.rating != null) RatingPill(summary.level, summary.rating)
            Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                Stat(clock(summary.seconds), L("Temps"), Icons.Rounded.Timer, Modifier.weight(1f))
                Stat("${summary.mistakes}", L("Erreurs"), Icons.Rounded.HighlightOff, Modifier.weight(1f))
                Stat(if (summary.hintsEnabled) "${summary.hints}" else "–", L("Indices"), Icons.Rounded.Lightbulb, Modifier.weight(1f),
                    spokenValue = if (summary.hintsEnabled) null else L("Désactivés"))
            }
            // Le score arrive un instant après la victoire (il faut rejouer la logique de chaque coup) : l'historique le reçoit.
            val score = summary.entryId?.let { id -> model.state.history.firstOrNull { it.id == id }?.score }
            score?.let { sc ->
                Column(Modifier.fillMaxWidth().background(p.accent.copy(alpha = 0.08f), RoundedCornerShape(14.dp)).padding(12.dp),
                    horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(4.dp)) {
                    Text(L("Score"), color = p.secondaryText, fontWeight = FontWeight.SemiBold, style = MaterialTheme.typography.labelMedium)
                    Text(ScoreText.points(sc.total), fontSize = 38.sp, fontWeight = FontWeight.ExtraBold, color = p.accent,
                        modifier = Modifier.testTag("completionScore"))
                    Text(ScoreText.breakdown(sc), color = p.secondaryText, style = MaterialTheme.typography.bodySmall, textAlign = TextAlign.Center)
                }
            }
            if (score == null && summary.entryId != null) Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                CircularProgressIndicator(Modifier.size(18.dp), color = p.accent, strokeWidth = 2.dp)
                Text(L("Calcul du score…"), color = p.secondaryText, style = MaterialTheme.typography.bodyMedium)
            }
            val prev = summary.previousBest
            if (summary.practice) Banner(L("Entraînement : grille déjà jouée, cette partie ne compte pas."), Icons.Rounded.Replay, p.secondaryText)
            if (summary.isNewRecord && prev != null) Banner(L("Nouveau record ! (avant : %@)", clock(prev)), Icons.Rounded.EmojiEvents, p.flameEnd)
            summary.challenge?.let { c ->
                val won = summary.seconds < c.seconds
                val diff = clock(kotlin.math.abs(c.seconds - summary.seconds))
                Banner(if (won) L("Défi réussi : %@ plus rapide !", diff) else L("Défi raté de %@. Retente ta chance !", diff),
                    Icons.Rounded.SportsScore, if (won) p.success else p.error)
            }
            val s = summary.streak
            if (summary.countsForDaily && s != null) Row(
                Modifier.fillMaxWidth().background(p.flameEnd.copy(alpha = 0.14f), RoundedCornerShape(16.dp)).padding(14.dp),
                verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                FlameBadge(s, false, 48)
                Column {
                    Text(L("%lld jours de série", s), fontWeight = FontWeight.SemiBold)
                    val milestone = summary.milestone
                    if (milestone != null) Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
                        Icon(Icons.Rounded.Celebration, null, Modifier.size(16.dp), tint = p.flameStart)
                        Text(L("Jalon atteint : %lld jours", milestone), color = p.secondaryText, style = MaterialTheme.typography.bodyMedium)
                    } else Text(L("Reviens demain pour la prolonger."), color = p.secondaryText, style = MaterialTheme.typography.bodyMedium)
                }
            }
            summary.levelMilestone?.let { Banner(L("Palier %@ atteint !", it.displayName), Icons.Rounded.Flag, it.tint(p.isDark)) }
            Button(onClick = { ShareContent.share(context, ShareContent.resultMessage(summary, streak)) },
                colors = ButtonDefaults.buttonColors(containerColor = p.accentStrong), modifier = Modifier.fillMaxWidth().height(48.dp)) {
                Icon(Icons.Rounded.Share, null); Spacer(Modifier.width(8.dp)); Text(L("Partager mon temps"), fontWeight = FontWeight.SemiBold)
            }
            if (summary.mode == GameMode.LevelGame) FilledTonalButton(onClick = { router.play { model.newLevelGame(summary.level) } },
                modifier = Modifier.fillMaxWidth().height(48.dp)) { Text(L("Nouvelle grille %@", summary.level.displayName)) }
            FilledTonalButton(onClick = { router.activeGame = null; router.explain(givens) },
                modifier = Modifier.fillMaxWidth().height(48.dp).testTag("completionExplain")) { Text(L("Voir la résolution expliquée")) }
            OutlinedButton(onClick = { router.activeGame = null }, modifier = Modifier.fillMaxWidth().height(48.dp).testTag("completionHome")) {
                Text(L("Accueil"), fontWeight = FontWeight.SemiBold)
            }
        }
    }
}

/** Tuile de l'écran de fin, lue d'un bloc par TalkBack : « Erreurs, 0 » (l'icône est décorative). */
@Composable
private fun Stat(value: String, label: String, icon: androidx.compose.ui.graphics.vector.ImageVector, modifier: Modifier, spokenValue: String? = null) {
    val p = LocalPalette.current
    Column(modifier.background(p.background, RoundedCornerShape(14.dp)).padding(vertical = 12.dp)
        .clearAndSetSemantics { contentDescription = "$label, ${spokenValue ?: value}" },
        horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(4.dp)) {
        Icon(icon, null, tint = p.accent)
        Text(value, fontSize = 22.sp, fontWeight = FontWeight.Bold, fontFamily = FontFamily.Default)
        Text(label, color = p.secondaryText, style = MaterialTheme.typography.labelMedium)
    }
}

@Composable
private fun Banner(text: String, icon: androidx.compose.ui.graphics.vector.ImageVector, color: Color) {
    Row(Modifier.fillMaxWidth().background(color.copy(alpha = 0.12f), RoundedCornerShape(14.dp)).padding(12.dp),
        verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        Icon(icon, null, tint = color)
        Text(text, color = color, fontWeight = FontWeight.SemiBold, style = MaterialTheme.typography.bodyMedium)
    }
}

/** Texte du détail d'un score : ce qui a rapporté des points et ce qui en a coûté (ScoreText en Swift). */
object ScoreText {
    fun points(total: Int): String = java.text.NumberFormat.getIntegerInstance(com.alexafer.sudokuno.i18n.L10n.locale).format(total)

    fun breakdown(s: ScoreRecord): String {
        val parts = arrayListOf(L("%@ chiffres trouvés par la logique", "${s.deduced}"))
        s.hardestTechnique?.takeIf { it > Technique.HIDDEN_SINGLE }?.let { parts.add(L("la plus difficile : %@", it.displayName)) }
        if (s.guessed > 0) parts.add(L("%@ coups de chance (2 points chacun)", "${s.guessed}"))
        if (s.hinted > 0) parts.add(L("%@ donnés par un indice (0 point)", "${s.hinted}"))
        val percent = (s.timePermille - 1000) / 10
        parts.add(L("rapidité : %@", (if (percent >= 0) "+" else "−") + "${kotlin.math.abs(percent)} %"))
        return parts.joinToString(" · ")
    }
}

/** Grille ratée : trop d'erreurs pour ce niveau, ou grille fausse au moment de la validation. */
@Composable
private fun FailureOverlay(model: AppModel, router: Router, session: GameSession, onClose: () -> Unit) {
    val p = LocalPalette.current
    // Pluriel selon le nombre (« 1 chiffre faux », « 2 chiffres faux ») : le nombre est passé comme entier.
    val reason = if (session.strict) L("Ta grille contenait %lld chiffres faux au moment de la validation.", session.mistakes)
        else L("Trop d'erreurs : %1\$@, pour un maximum de %2\$@ en %3\$@.", "${session.mistakes}", "${session.mistakeLimit ?: 0}", session.puzzle.level.displayName)
    Box(Modifier.fillMaxSize().background(Color.Black.copy(alpha = 0.3f)).clickable(enabled = false) {}, contentAlignment = Alignment.Center) {
        Column(
            Modifier.padding(20.dp).widthIn(max = 520.dp).verticalScroll(rememberScrollState())
                .background(p.card, RoundedCornerShape(28.dp)).padding(24.dp),
            horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            Icon(Icons.Rounded.HighlightOff, null, Modifier.size(60.dp), tint = p.error)
            Text(L("Grille ratée"), fontSize = 30.sp, fontWeight = FontWeight.ExtraBold, modifier = Modifier.testTag("failureTitle"))
            Text(reason, color = p.secondaryText, fontWeight = FontWeight.SemiBold, textAlign = TextAlign.Center, modifier = Modifier.testTag("failureReason"))
            Button(onClick = { model.continueAfterFailure(session); onClose() },
                colors = ButtonDefaults.buttonColors(containerColor = p.accentStrong), modifier = Modifier.fillMaxWidth().height(48.dp).testTag("failureContinue")) {
                Text(L("Continuer sans compter"), fontWeight = FontWeight.SemiBold)
            }
            FilledTonalButton(onClick = { router.activeGame = null; router.play { model.retry(session) } },
                modifier = Modifier.fillMaxWidth().height(48.dp).testTag("failureRetry")) {
                Text(L("Réessayer cette grille"))
            }
            FilledTonalButton(onClick = onClose, modifier = Modifier.fillMaxWidth().height(48.dp).testTag("failureShow")) { Text(L("Voir mes erreurs")) }
            FilledTonalButton(onClick = { router.activeGame = null; router.explain(session.puzzle.givens) },
                modifier = Modifier.fillMaxWidth().height(48.dp)) { Text(L("Voir la résolution expliquée")) }
            OutlinedButton(onClick = { router.activeGame = null }, modifier = Modifier.fillMaxWidth().height(48.dp).testTag("failureHome")) {
                Text(L("Accueil"), fontWeight = FontWeight.SemiBold)
            }
            Text(L("La grille reste ratée. Continuer ou la recommencer ne compte plus : ni score, ni classement, ni statistiques."),
                color = p.secondaryText, style = MaterialTheme.typography.bodySmall, textAlign = TextAlign.Center)
        }
    }
}

/** Score en direct, avec les points du dernier chiffre (« +30 ») qui apparaissent un instant (LiveScoreLabel en Swift). */
@Composable
private fun LiveScoreLabel(score: Int, gain: GameSession.Gain?) {
    val p = LocalPalette.current
    var shown by remember { mutableStateOf<GameSession.Gain?>(null) }
    LaunchedEffect(gain?.nonce) {
        if (gain == null) return@LaunchedEffect
        shown = gain
        kotlinx.coroutines.delay(1200)
        shown = null
    }
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(4.dp)) {
        Text(L("%@ pts", ScoreText.points(score)), color = p.accent, fontWeight = FontWeight.SemiBold,
            style = MaterialTheme.typography.bodyMedium, modifier = Modifier.testTag("liveScore"))
        val reduced = Motion.reduced()
        AnimatedVisibility(visible = shown != null,
            enter = if (reduced) Motion.fadeAppear(true) else androidx.compose.animation.fadeIn() + androidx.compose.animation.expandHorizontally(),
            exit = if (reduced) Motion.fadeAway(true) else androidx.compose.animation.fadeOut() + androidx.compose.animation.shrinkHorizontally()) {
            val g = shown ?: return@AnimatedVisibility
            Text(if (g.lucky) L("+%@ (chance)", "${g.points}") else "+${g.points}",
                color = if (g.lucky) p.secondaryText else p.success, fontWeight = FontWeight.Bold,
                style = MaterialTheme.typography.labelMedium)
        }
    }
}

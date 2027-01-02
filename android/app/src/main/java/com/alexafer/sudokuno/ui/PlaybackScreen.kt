package com.alexafer.sudokuno.ui

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowLeft
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowRight
import androidx.compose.material.icons.rounded.Pause
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Slider
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.rounded.Timer
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.stateDescription
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.alexafer.sudokuno.i18n.L
import androidx.compose.ui.platform.LocalContext
import com.alexafer.sudokuno.model.AppModel
import com.alexafer.sudokuno.model.GameMode
import com.alexafer.sudokuno.model.HistoryEntry
import com.alexafer.sudokuno.model.Move
import com.alexafer.sudokuno.model.Playback
import com.alexafer.sudokuno.model.RatedLevel
import com.alexafer.sudokuno.model.label
import com.alexafer.sudokuno.model.searchLevel
import com.alexafer.sudokuno.kit.Level
import com.alexafer.sudokuno.kit.MoveJudgement
import com.alexafer.sudokuno.kit.MoveVerdict
import com.alexafer.sudokuno.kit.Scoring
import com.alexafer.sudokuno.kit.Technique
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.withContext

/**
 * Revoir une partie de l'historique : chaque chiffre posé, effacé ou annulé, dans l'ordre et avec son instant
 * (PlaybackView.swift).
 */
@Composable
fun PlaybackScreen(model: AppModel, entry: HistoryEntry, router: Router) {
    val p = LocalPalette.current
    val context = LocalContext.current
    val playback = remember(entry) { entry.review ?: Playback(".".repeat(81), ".".repeat(81), emptyList()) }
    val moves = remember(playback) { playback.decoded }
    val states = remember(playback) { playback.states() }
    val givens = remember(playback) { playback.givensGrid }
    val solution = remember(playback) { playback.solutionGrid }
    // Notes du joueur à chaque étape (null : partie sans notes enregistrées).
    val notesStates = remember(playback) { playback.notesStates() }
    val prefs = remember { context.getSharedPreferences("playback", android.content.Context.MODE_PRIVATE) }
    // Comparer les notes du joueur avec les vraies possibilités à ce moment de la partie.
    var compareNotes by remember { mutableStateOf(prefs.getBoolean("compareNotes", false)) }
    // Nombre de coups déjà joués à l'écran (0 = grille de départ). On ouvre sur la grille telle qu'elle a été laissée.
    var index by remember { mutableIntStateOf(moves.size) }
    var playing by remember { mutableStateOf(false) }
    val current = if (index > 0) moves[index - 1] else null
    // Erreurs de la partie (celles comptées en jeu ; en mode validation, les chiffres faux à la fin), et au moins celles
    // du journal selon la règle de la version 4 : une seule erreur par case tant qu'elle n'a pas reçu son chiffre juste.
    val mistakes = remember(playback) { maxOf(entry.mistakes, Scoring.countedMistakes(solution, moves.map { it.scored })) }

    // Le jugement de chaque coup (technique, chance…), calculé en arrière-plan à l'ouverture.
    var verdicts by remember(playback) { mutableStateOf<List<MoveVerdict>?>(null) }
    LaunchedEffect(playback) {
        if (moves.isEmpty()) return@LaunchedEffect
        verdicts = withContext(Dispatchers.Default) {
            Scoring.analyze(givens, solution, Scoring.searchLevel(entry.puzzleCode, entry.levelValue, givens), moves.map { it.scored })
        }
    }

    // Ancienne partie : où sa grille se placerait aujourd'hui. Calculé à l'ouverture, affiché ici, jamais enregistré.
    var today by remember(playback) { mutableStateOf<RatedLevel?>(null) }
    LaunchedEffect(playback) {
        // Légende : trop long, et elle garde son niveau.
        if (entry.rating == null && entry.levelValue != Level.LEGENDE && entry.review != null) today = RatedLevel.of(givens)
    }

    /** Le commentaire du coup : la technique qu'il fallait, ou un coup de chance (comment() en Swift). */
    fun comment(k: Int): Pair<String, Color>? {
        val v = verdicts?.getOrNull(k) ?: return null
        val points = L("%@ pts", "${v.points}")
        return when (val j = v.judgement) {
            // Score v3 : la technique du jugement est toujours la plus simple qui donne ce chiffre (`easiest` = `technique`),
            // la remarque « Plus simple ailleurs » n'a donc plus lieu d'être.
            is MoveJudgement.Deduced ->
                if (j.technique <= Technique.HIDDEN_SINGLE) L("%1\$@ (+%2\$@).", j.technique.displayName, points) to p.secondaryText
                else L("Bien vu ! Technique : %1\$@ (+%2\$@).", j.technique.displayName, points) to p.success
            MoveJudgement.Guessed -> L("Coup de chance : rien ne permettait encore de connaître ce chiffre (+%@).", points) to p.flameStart
            MoveJudgement.Corrected -> L("Trouvé après un essai faux dans cette case : compté comme un coup de chance (+%@).", points) to p.flameStart
            MoveJudgement.Hinted -> L("Donné par un indice : pas de point.") to p.secondaryText
            MoveJudgement.Repeated -> L("Déjà compté : ce chiffre avait été trouvé plus tôt.") to p.secondaryText
            MoveJudgement.Mistake, MoveJudgement.Erased -> null
        }
    }

    // Lecture automatique : un coup toutes les 0,6 s (l'effet ne tourne que pendant la lecture).
    LaunchedEffect(playing) {
        while (playing) {
            delay(600)
            if (index < moves.size) index++
            if (index >= moves.size) playing = false
        }
    }

    fun describe(m: Move): String {
        val cell = StepText.cell(m.cell)
        return when (m.kind) {
            Move.Kind.PLAYER -> when {
                m.digit == 0 -> L("Tu effaces la case %@.", cell)
                playback.isMistake(m, solution) -> L("Tu places le %1\$@ en %2\$@ : ce n'est pas le bon chiffre.", "${m.digit}", cell)
                else -> L("Tu places le %1\$@ en %2\$@.", "${m.digit}", cell)
            }
            Move.Kind.HINT -> if (m.digit == 0) L("Indice : la case %@ est effacée.", cell) else L("Indice : le %1\$@ en %2\$@.", "${m.digit}", cell)
            Move.Kind.UNDO -> if (m.digit == 0) L("Annulation : la case %@ redevient vide.", cell)
                else L("Annulation : la case %1\$@ revient au %2\$@.", cell, "${m.digit}")
            Move.Kind.NOTE_ON, Move.Kind.NOTE_OFF -> "" // jamais : le replay ne parcourt que les chiffres (`Playback.decoded`)
        }
    }

    SubScreen(L("Revoir la partie"), router) {
        val values = states[index]
        val notes = notesStates?.get(index) ?: IntArray(81)
        // Les vraies possibilités : un chiffre n'est plus possible s'il est déjà, juste, dans la ligne, la colonne ou le bloc.
        val possible = IntArray(81) { i ->
            if (values[i] != 0) 0 else {
                var used = 0
                for (q in com.alexafer.sudokuno.kit.Sudoku.peers[i]) if (values[q] != 0 && values[q] == solution[q]) used = used or com.alexafer.sudokuno.kit.Sudoku.bit(values[q])
                used.inv() and com.alexafer.sudokuno.kit.Sudoku.ALL_DIGITS
            }
        }
        BoardFrame(Modifier.testTag("playbackBoard")) { i, size ->
            val wrong = values[i] != 0 && values[i] != solution[i]
            val compare = compareNotes && notes[i] != 0
            val isCurrent = current?.cell == i
            val fill = CellFill.resolve(isError = wrong, hint = null, isSelected = isCurrent, sameDigit = false, related = false)
            CellView(values[i], notes[i], givens[i] != 0, wrong, { pal -> fill.color(pal) }, size, Modifier,
                ring = { pal -> CellFill.ring(wrong, isCurrent, pal) },
                noteColor = if (compare) { d -> if (possible[i] and com.alexafer.sudokuno.kit.Sudoku.bit(d) != 0) p.success else p.error } else null,
                ghostNotes = if (compare) possible[i] and notes[i].inv() else 0)
        }

        Column(Modifier.fillMaxWidth().card(p).padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(L("Coup %1\$@ sur %2\$@", "$index", "${moves.size}"), Modifier.weight(1f).testTag("playbackProgress"),
                    color = p.secondaryText, fontWeight = FontWeight.SemiBold, style = MaterialTheme.typography.bodyMedium)
                current?.let {
                    Icon(Icons.Rounded.Timer, null, Modifier.size(16.dp), tint = p.secondaryText)
                    Text(" " + clock(it.time), color = p.secondaryText, fontWeight = FontWeight.SemiBold, style = MaterialTheme.typography.bodyMedium)
                }
            }
            // TalkBack : « ligne 2, colonne 5 » plutôt que « L2C5 » (texte affiché inchangé).
            val spokenMove = StepText.spoken { current?.let { describe(it) } ?: L("Début de la partie") }
            Text(current?.let { describe(it) } ?: L("Début de la partie"), fontWeight = FontWeight.SemiBold,
                color = if (current != null && playback.isMistake(current, solution)) p.error else p.given,
                modifier = Modifier.testTag("playbackMove").semantics { contentDescription = spokenMove })
            if (index > 0) comment(index - 1)?.let { (text, color) ->
                Text(text, color = color, style = MaterialTheme.typography.bodyMedium, modifier = Modifier.testTag("playbackComment"))
            }
            Text(L("%lld erreurs", mistakes), color = if (mistakes == 0) p.success else p.error,
                style = MaterialTheme.typography.bodyMedium, modifier = Modifier.testTag("playbackMistakes"))
            if (notesStates != null) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Text(L("Comparer avec les vraies notes"), Modifier.weight(1f), style = MaterialTheme.typography.bodyMedium)
                    androidx.compose.material3.Switch(checked = compareNotes, onCheckedChange = {
                        compareNotes = it
                        prefs.edit().putBoolean("compareNotes", it).apply()
                    }, modifier = Modifier.testTag("playbackCompareNotes"))
                }
                if (compareNotes) Text(L("Vert : encore possible. Rouge : déjà exclu, le chiffre est dans la ligne, la colonne ou le bloc. Pâle : possible mais pas noté."),
                    color = p.secondaryText, style = MaterialTheme.typography.labelMedium)
            } else if (moves.isNotEmpty()) Text(L("Notes non enregistrées pour cette partie."), color = p.secondaryText,
                style = MaterialTheme.typography.labelMedium)
            // TalkBack : « Coup, 12 sur 40 » (avant : un nombre seul).
            if (moves.size > 1) Slider(value = index.toFloat(), onValueChange = { index = Math.round(it); playing = false },
                valueRange = 0f..moves.size.toFloat(), modifier = Modifier.testTag("playbackSlider").semantics {
                    contentDescription = L("Coup")
                    stateDescription = L("%1\$lld sur %2\$lld", index, moves.size)
                })
        }

        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            FilledTonalButton(onClick = { playing = false; index-- }, enabled = index > 0,
                modifier = Modifier.weight(1f).height(48.dp).testTag("playbackPrevious")) {
                Icon(Icons.AutoMirrored.Rounded.KeyboardArrowLeft, L("Précédent"))
            }
            Button(onClick = { if (index >= moves.size) index = 0; playing = !playing }, enabled = moves.isNotEmpty(),
                colors = ButtonDefaults.buttonColors(containerColor = p.accentStrong),
                modifier = Modifier.weight(2f).height(48.dp).testTag("playbackPlay")) {
                Icon(if (playing) Icons.Rounded.Pause else Icons.Rounded.PlayArrow, null)
                Text(if (playing) L("Pause") else L("Lecture"), fontWeight = FontWeight.SemiBold, modifier = Modifier.padding(start = 6.dp))
            }
            FilledTonalButton(onClick = { playing = false; index++ }, enabled = index < moves.size,
                modifier = Modifier.weight(1f).height(48.dp).testTag("playbackNext")) {
                Icon(Icons.AutoMirrored.Rounded.KeyboardArrowRight, L("Suivant"))
            }
        }
        // Depuis la fin de la partie, on repart de la première erreur.
        val nextMistake = moves.indices.firstOrNull { it >= index && playback.isMistake(moves[it], solution) }
            ?: moves.indices.firstOrNull { playback.isMistake(moves[it], solution) }
        if (nextMistake != null) FilledTonalButton(onClick = { playing = false; index = nextMistake + 1 },
            modifier = Modifier.fillMaxWidth().testTag("playbackNextMistake")) { Text(L("Erreur suivante")) }

        // Résultat de la partie, puis ce qu'on peut faire de cette grille.
        Column(Modifier.fillMaxWidth().card(p).padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            // La note est juste dessous. Sans émoji dans l'app (ils restent dans les messages partagés).
            val parts = arrayListOf(GameMode.title(entry.mode, entry.puzzleCode, entry.levelValue, rating = null), clock(entry.seconds),
                L("%lld erreurs", mistakes), ShareContent.hintsPlain(entry.hints, entry.hintsEnabled))
            if (entry.failed) parts.add(1, L("Ratée"))
            if (entry.practice) parts.add(1, L("Entraînement"))
            if (entry.isAbandoned) parts.add(1, L("Abandonnée"))
            entry.score?.let { parts.add(L("%@ pts", ScoreText.points(it.total))) }
            Text(parts.joinToString(" · "), color = if (entry.failed) p.error else p.secondaryText, fontWeight = FontWeight.SemiBold,
                style = MaterialTheme.typography.bodyMedium, modifier = Modifier.testTag("playbackSummary"))
            val now = today
            val tenths = now?.tenths
            if (entry.rating != null) RatingPill(entry.levelValue, entry.rating)
            else if (now != null && tenths != null) Text(L("Avec les nouveaux niveaux : %@", now.level.label(tenths)),
                color = p.secondaryText, style = MaterialTheme.typography.bodyMedium, modifier = Modifier.testTag("playbackNewLevel"))
            if (!entry.isAbandoned) FilledTonalButton(onClick = { router.play { model.replay(entry) } }, modifier = Modifier.fillMaxWidth()) {
                Text(L("Rejouer cette grille"))
            }
            FilledTonalButton(onClick = {
                // Le bac à sable s'ouvre sur les chiffres de départ de cette grille, pour l'analyser.
                context.getSharedPreferences("creator", android.content.Context.MODE_PRIVATE).edit().putString("draft", playback.givens).apply()
                router.push(Route.CREATOR)
            }, modifier = Modifier.fillMaxWidth().testTag("playbackSandbox")) { Text(L("Ouvrir dans le bac à sable")) }
        }
    }
}
package com.alexafer.sudokuno.ui

import android.Manifest
import android.content.Intent
import android.net.Uri
import android.os.Build
import androidx.activity.compose.LocalActivity
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowLeft
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowRight
import androidx.compose.material.icons.rounded.AcUnit
import androidx.compose.material3.SegmentedButton
import androidx.compose.material.icons.rounded.CalendarMonth
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.ContentPaste
import androidx.compose.material.icons.rounded.Delete
import androidx.compose.material.icons.rounded.EmojiEvents
import androidx.compose.material.icons.rounded.Flag
import androidx.compose.material.icons.rounded.LocalFireDepartment
import androidx.compose.material.icons.rounded.PlayArrow
import androidx.compose.material.icons.rounded.Error
import androidx.compose.material.icons.rounded.Refresh
import androidx.compose.material.icons.rounded.Share
import androidx.compose.material.icons.rounded.BakeryDining
import androidx.compose.material.icons.rounded.Coffee
import androidx.compose.material.icons.rounded.Favorite
import androidx.compose.material.icons.rounded.LocalCafe
import androidx.compose.material.icons.rounded.Timer
import androidx.compose.material.icons.rounded.Warning
import androidx.compose.foundation.layout.heightIn
import androidx.compose.ui.semantics.Role
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.FilledTonalButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
import androidx.compose.material3.Text
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.setValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import kotlinx.coroutines.launch
import androidx.compose.ui.graphics.Color
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.ui.platform.LocalClipboardManager
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import com.alexafer.sudokuno.model.LinkProblem
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.alexafer.sudokuno.i18n.AppLanguage
import com.alexafer.sudokuno.i18n.L
import com.alexafer.sudokuno.i18n.L10n
import com.alexafer.sudokuno.kit.DayStamp
import com.alexafer.sudokuno.kit.Legends
import com.alexafer.sudokuno.kit.Level
import com.alexafer.sudokuno.kit.PuzzleCode
import com.alexafer.sudokuno.kit.StreakState
import com.alexafer.sudokuno.kit.Sudoku
import com.alexafer.sudokuno.model.AppModel
import com.alexafer.sudokuno.model.AppTheme
import com.alexafer.sudokuno.model.GameMode
import com.alexafer.sudokuno.model.HistoryEntry
import com.alexafer.sudokuno.model.LevelStats
import com.alexafer.sudokuno.model.RatedPuzzle
import com.alexafer.sudokuno.model.label
import com.alexafer.sudokuno.model.SavedGame
import com.alexafer.sudokuno.services.Reminder
import com.alexafer.sudokuno.services.TipJar
import java.time.YearMonth
import java.time.format.DateTimeFormatter
import java.time.format.FormatStyle
import java.time.format.TextStyle

// --- Série ---

@Composable
fun StreakScreen(model: AppModel, router: Router) {
    val p = LocalPalette.current
    val streak = model.state.streak
    SubScreen(L("Série"), router) {
        Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(6.dp)) {
            FlameBadge(streak.current, streak.current == 0, 110)
            Text("${streak.current}", fontSize = 56.sp, fontWeight = FontWeight.ExtraBold)
            Text(L("Série en cours"), color = p.secondaryText, fontWeight = FontWeight.SemiBold)
        }
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Tile("${streak.longest}", L("Record"), Icons.Rounded.EmojiEvents, p.flameEnd, Modifier.weight(1f))
            Tile("${streak.freezes}/${StreakState.MAX_FREEZES}", L("Gels"), Icons.Rounded.AcUnit, p.freeze, Modifier.weight(1f))
            Tile("${streak.completedDays.size}", L("Grilles du jour"), Icons.Rounded.CalendarMonth, p.accent, Modifier.weight(1f))
        }
        Text(L("Tu gagnes un gel tous les %1\$lld jours de série (%2\$lld au maximum). Un gel protège ta série si tu oublies un jour.",
            StreakState.DAYS_PER_FREEZE, StreakState.MAX_FREEZES), color = p.secondaryText, style = MaterialTheme.typography.bodySmall)
        Text(L("Jalons"), fontWeight = FontWeight.SemiBold)
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            for (m in StreakState.MILESTONES.take(5)) {
                val reached = streak.longest >= m
                Column(Modifier.weight(1f).background(p.card, RoundedCornerShape(14.dp)).padding(vertical = 10.dp),
                    horizontalAlignment = Alignment.CenterHorizontally) {
                    Icon(Icons.Rounded.LocalFireDepartment, null, tint = if (reached) p.flameStart else Color.Gray)
                    Text(L("%lld j", m), fontWeight = FontWeight.Bold, style = MaterialTheme.typography.labelMedium)
                }
            }
        }
        Calendar(model, router)
    }
}

@Composable
private fun Tile(value: String, label: String, icon: androidx.compose.ui.graphics.vector.ImageVector, color: Color, modifier: Modifier) {
    val p = LocalPalette.current
    Column(modifier.card(p).padding(vertical = 14.dp), horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(4.dp)) {
        Icon(icon, null, tint = color)
        Text(value, fontWeight = FontWeight.Bold, fontSize = 20.sp)
        Text(label, color = p.secondaryText, style = MaterialTheme.typography.labelSmall)
    }
}

private val FIRST_DAY = DayStamp.of(2026, 11, 1)!!

@Composable
private fun Calendar(model: AppModel, router: Router) {
    val p = LocalPalette.current
    val today = model.today
    var offset by remember { mutableIntStateOf(0) }
    val ym = YearMonth.from(today.date).plusMonths(offset.toLong())
    val first = DayStamp(ym.atDay(1).toEpochDay().toInt())
    val streak = model.state.streak
    Column(Modifier.fillMaxWidth().card(p).padding(14.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            IconButton(onClick = { offset-- }, enabled = first > FIRST_DAY) { Icon(Icons.AutoMirrored.Rounded.KeyboardArrowLeft, null) }
            Text(ym.month.getDisplayName(TextStyle.FULL_STANDALONE, L10n.locale).capitalizedFirst() + " " + ym.year,
                Modifier.weight(1f), fontWeight = FontWeight.SemiBold, textAlign = androidx.compose.ui.text.style.TextAlign.Center)
            IconButton(onClick = { offset++ }, enabled = offset < 0) { Icon(Icons.AutoMirrored.Rounded.KeyboardArrowRight, null) }
        }
        val days = (1..7).map { java.time.DayOfWeek.of(it).getDisplayName(TextStyle.NARROW_STANDALONE, L10n.locale) }
        val cells: List<Int?> = List(first.weekday) { null } + (1..ym.lengthOfMonth()).toList()
        Row { days.forEach { Text(it, Modifier.weight(1f), color = p.secondaryText, fontWeight = FontWeight.Bold,
            textAlign = androidx.compose.ui.text.style.TextAlign.Center, style = MaterialTheme.typography.labelMedium) } }
        cells.chunked(7).forEach { week ->
            Row {
                for (k in 0 until 7) {
                    val d = week.getOrNull(k)
                    Box(Modifier.weight(1f).aspectRatio(1f).padding(3.dp), contentAlignment = Alignment.Center) {
                        if (d != null) {
                            val day = DayStamp(ym.atDay(d).toEpochDay().toInt())
                            val done = streak.isCompleted(day)
                            val frozen = day in streak.frozenDays
                            val playable = day >= FIRST_DAY && day <= today
                            val label = when { done -> L("%lld, réussi", d); frozen -> L("%lld, gelé", d); else -> L("%lld, non joué", d) }
                            Box(Modifier.fillMaxWidth().aspectRatio(1f).clip(CircleShape)
                                .then(if (done) Modifier.background(p.flame) else if (frozen) Modifier.background(p.freeze.copy(alpha = 0.25f)) else Modifier)
                                .then(if (day == today && !done) Modifier.border(2.dp, p.accent, CircleShape) else Modifier)
                                .clickable(enabled = playable) { router.play { model.dailyGame(day) } }
                                .semantics { contentDescription = label },
                                contentAlignment = Alignment.Center) {
                                if (frozen && !done) Icon(Icons.Rounded.AcUnit, null, Modifier.size(14.dp), tint = p.freeze)
                                else Text("$d", color = if (done) Color.White else if (playable) MaterialTheme.colorScheme.onSurface else Color.Gray,
                                    fontWeight = if (done) FontWeight.Bold else FontWeight.Normal, style = MaterialTheme.typography.bodyMedium)
                            }
                        }
                    }
                }
            }
        }
        Text(L("Touche un jour passé pour rejouer sa grille (sans effet sur la série)."), color = p.secondaryText, style = MaterialTheme.typography.labelSmall)
    }
}

// --- Statistiques ---

@Composable
fun StatsScreen(model: AppModel, router: Router) {
    val state = model.state
    SubScreen(L("Statistiques"), router) {
        val results = state.dailyResults.values.filter { it.onTime }
        SectionCard(L("Sudoku du jour")) {
            LabeledRow(L("Grilles réussies"), "${results.size}")
            LabeledRow(L("Série actuelle"), "${state.streak.current}")
            LabeledRow(L("Plus longue série"), "${state.streak.longest}")
            results.minOfOrNull { it.seconds }?.let { LabeledRow(L("Meilleur temps"), clock(it)) }
            LabeledRow(L("Défis gagnés"), "${state.challengesWon}")
        }
        for (level in Level.entries) {
            val s = state.stats[level.ordinal] ?: LevelStats()
            SectionCard(level.displayName) {
                LabeledRow(L("Parties commencées"), "${s.started}")
                LabeledRow(L("Victoires"), "${s.won}")
                s.winRate?.let { LabeledRow(L("Taux de réussite"), "${(it * 100).toInt()} %") }
                LabeledRow(L("Meilleur temps"), s.bestSeconds?.let(::clock) ?: "–")
                LabeledRow(L("Temps moyen"), s.averageSeconds?.let(::clock) ?: "–")
                LabeledRow(L("Parfaites (0 indice, 0 erreur)"), "${s.perfect}")
                val goal = state.progress.unlockProgress(level)
                val previous = Level.fromOrdinal(level.ordinal - 1)
                if (goal != null && previous != null) Text(
                    L("Objectif · %1\$lld/%2\$lld victoires en %3\$@", goal.first, goal.second, previous.displayName),
                    Modifier.padding(vertical = 6.dp))
            }
        }
    }
}

// --- Réglages ---

@Composable
fun SettingsScreen(model: AppModel, router: Router) {
    val p = LocalPalette.current
    val s = model.settings
    val context = LocalContext.current
    var confirmReset by remember { mutableStateOf(false) }
    var languageMenu by remember { mutableStateOf(false) }
    fun open(url: String) = context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
    fun reschedule() = Reminder.reschedule(context, s.reminderEnabled, s.reminderMinutes,
        model.state.streak.current, model.state.streak.isCompleted(model.today))
    val notifPermission = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (!granted) s.reminderEnabled = false
        reschedule()
    }

    SubScreen(L("Réglages"), router) {
        SectionCard(L("Apparence")) {
            // Un seul sélecteur clair / sombre, avec un titre visible au-dessus (audit 04, C6).
            Text(L("Mode clair ou sombre"), Modifier.padding(top = 8.dp))
            SingleChoiceSegmentedButtonRow(Modifier.fillMaxWidth().padding(vertical = 8.dp)) {
                AppTheme.entries.forEachIndexed { i, t ->
                    SegmentedButton(selected = s.theme == t, onClick = { s.updateTheme(t) },
                        shape = SegmentedButtonDefaults.itemShape(i, AppTheme.entries.size)) {
                        Text(when (t) { AppTheme.SYSTEM -> L("Système"); AppTheme.LIGHT -> L("Clair"); AppTheme.DARK -> L("Sombre") })
                    }
                }
            }
        }
        SectionCard(L("Langue"), L("Change la langue de Sudokuno sans modifier celle de ton téléphone.")) {
            Box {
                Row(Modifier.fillMaxWidth().clickable { languageMenu = true }.padding(vertical = 12.dp).testTag("languagePicker")) {
                    Text(L("Langue"), Modifier.weight(1f))
                    Text(s.language.nativeName, color = p.accent)
                }
                DropdownMenu(expanded = languageMenu, onDismissRequest = { languageMenu = false }) {
                    AppLanguage.entries.forEach { lang ->
                        DropdownMenuItem(text = { Text(lang.nativeName) }, onClick = { languageMenu = false; s.updateLanguage(lang) })
                    }
                }
            }
        }
        SectionCard(L("Indices"), L("Le nombre d'indices utilisés apparaît à la fin de la partie et dans les messages partagés. Tu peux changer ce réglage en cours de partie, tant qu'aucun indice n'y a été utilisé.")
            + " " + L("Les indices ne sont pas proposés au niveau Légende.")) {
            ToggleRow(L("Indices (3 par grille)"), s.hintsEnabled) { s.hintsEnabled = it }
        }
        SectionCard(L("Erreurs"), L("Erreurs tolérées avant qu'une grille soit ratée : 5 en Facile, 3 en Moyen, 1 en Difficile et Expert. En mode difficile, comme toujours en Diabolique et en Légende, aucune erreur n'est signalée : tu valides ta grille une fois remplie, et elle est juste ou ratée. S'applique aux nouvelles parties.")) {
            Box(Modifier.testTag("hardModeToggle")) { ToggleRow(L("Mode difficile"), s.hardMode) { s.hardMode = it } }
        }
        SectionCard(L("Aides")) {
            ToggleRow(L("Afficher les erreurs"), s.showMistakes) { s.showMistakes = it }
            ToggleRow(L("Surligner les conflits"), s.highlightConflicts) { s.highlightConflicts = it }
            ToggleRow(L("Surligner les chiffres identiques"), s.highlightSameDigits) { s.highlightSameDigits = it }
            ToggleRow(L("Surligner ligne, colonne et bloc"), s.highlightRelated) { s.highlightRelated = it }
            ToggleRow(L("Effacer les notes automatiquement"), s.autoRemoveNotes) { s.autoRemoveNotes = it }
        }
        SectionCard(L("Jeu"), L("Le score n'apparaît jamais en mode validation : il trahirait les erreurs.")) {
            Box(Modifier.testTag("bigScreenToggle")) { ToggleRow(L("Grand écran"), s.bigScreen) { s.bigScreen = it } }
            ToggleRow(L("Afficher le chrono"), s.showTimer) { s.showTimer = it }
            Box(Modifier.testTag("showScoreToggle")) { ToggleRow(L("Afficher le score en jouant"), s.showScore) { s.showScore = it } }
            ToggleRow(L("Vibrations"), s.haptics) { s.haptics = it }
        }
        SectionCard(L("Explications"), L("Les rectangles uniques et le BUG+1 s'appuient sur le fait qu'une grille n'a qu'une solution. Certains joueurs préfèrent s'en passer : l'explication prend alors un autre chemin.")) {
            Box(Modifier.testTag("uniquenessToggle")) { ToggleRow(L("Techniques de solution unique"), s.uniqueness) { s.uniqueness = it } }
        }
        SectionCard(L("Notifications"), L("Une notification locale si le Sudoku du jour n'est pas encore fait. Rien n'est envoyé sur Internet.")) {
            ToggleRow(L("Rappel de série"), s.reminderEnabled) { on ->
                s.reminderEnabled = on
                if (on && Build.VERSION.SDK_INT >= 33) notifPermission.launch(Manifest.permission.POST_NOTIFICATIONS) else reschedule()
            }
            if (s.reminderEnabled) Row(Modifier.fillMaxWidth().padding(vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                Text(L("Heure"), Modifier.weight(1f))
                IconButton(onClick = { s.updateReminderMinutes((s.reminderMinutes - 30 + 1440) % 1440); reschedule() }) { Text("–") }
                Text("%02d:%02d".format(s.reminderMinutes / 60, s.reminderMinutes % 60), fontWeight = FontWeight.SemiBold)
                IconButton(onClick = { s.updateReminderMinutes((s.reminderMinutes + 30) % 1440); reschedule() }) { Text("+") }
            }
        }
        val gs = model.gameServices
        SectionCard(L("Google Play Jeux")) {
            if (gs.isAuthenticated) {
                LabeledRow(L("Connecté"), gs.playerName ?: "")
                LinkRow(L("Classements")) { gs.showAllLeaderboards() }
                LinkRow(L("Succès")) { gs.showAchievements() }
            } else if (gs.isConfigured) {
                LinkRow(L("Google Play Jeux")) { gs.signIn() }
                if (gs.signInFailed) Text(L("Connexion à Google Play Jeux impossible pour le moment. Réessaie plus tard."),
                    color = p.error, style = MaterialTheme.typography.labelMedium, modifier = Modifier.padding(bottom = 10.dp))
            } else {
                Text(L("Classement indisponible pour le moment."), color = p.secondaryText, modifier = Modifier.padding(vertical = 10.dp))
            }
        }
        TipJarSection(model.tipJar)
        SectionCard(L("À propos")) {
            LabeledRow(L("Version"), com.alexafer.sudokuno.BuildConfig.VERSION_NAME)
            LinkRow(L("Aide et contact")) { open(SITE_URL) }
            LinkRow(L("Politique de confidentialité")) { open(PRIVACY_URL) }
            LinkRow(L("Mentions légales"), "legalLink") { open(LEGAL_URL) }
            Text(L("Sudokuno est gratuit, sans publicité et sans suivi. Les seuls achats sont des dons facultatifs. Tes données restent sur ton appareil."),
                color = p.secondaryText, style = MaterialTheme.typography.bodySmall, modifier = Modifier.padding(vertical = 8.dp))
        }
        // Section à part, tout en bas : le libellé dit exactement ce qui est effacé (audit 04, I8).
        SectionCard(footer = L("Efface de cet appareil les statistiques, la série, les objectifs, les scores, l'historique, les parties en cours et Mes grilles. Les réglages et l'apparence sont gardés.")) {
            TextButton(onClick = { confirmReset = true }, modifier = Modifier.fillMaxWidth().heightIn(min = 48.dp).testTag("eraseAll"),
                contentPadding = androidx.compose.foundation.layout.PaddingValues(0.dp)) {
                Text(L("Effacer statistiques, série et parties"), color = p.error, modifier = Modifier.fillMaxWidth())
            }
        }
    }
    if (confirmReset) AlertDialog(
        onDismissRequest = { confirmReset = false },
        title = { Text(L("Effacer statistiques, série et parties ?")) },
        text = { Text(L("Statistiques, série, objectifs, scores, historique, parties en cours et Mes grilles seront effacés. C'est définitif.")) },
        confirmButton = { TextButton(onClick = { confirmReset = false; model.resetStatistics() }, modifier = Modifier.testTag("confirmEraseAll")) {
            Text(L("Tout effacer"), color = p.error) } },
        dismissButton = { TextButton(onClick = { confirmReset = false }) { Text(L("Annuler")) } },
    )
}

@Composable
private fun TipJarSection(jar: TipJar) {
    val p = LocalPalette.current
    val activity = LocalActivity.current
    androidx.compose.runtime.LaunchedEffect(Unit) { jar.load() }
    SectionCard(L("Soutenir Sudokuno"), L("Sudokuno est gratuit et sans publicité. Un don facultatif aide à financer son développement, il ne débloque rien. Merci !")) {
        if (jar.waiting) {
            Text("…", Modifier.padding(vertical = 10.dp))
        } else if (jar.products.isEmpty()) {
            Text(L("Dons indisponibles pour le moment."), color = p.secondaryText, modifier = Modifier.padding(vertical = 10.dp).testTag("tipsUnavailable"))
            TextButton(onClick = { jar.load() }, modifier = Modifier.heightIn(min = 48.dp).testTag("tipsRetry"),
                contentPadding = androidx.compose.foundation.layout.PaddingValues(0.dp)) { Text(L("Réessayer"), color = p.accent) }
        } else {
            for (product in jar.products) {
                val tip = TipJar.Tip.of(product.productId)
                Row(Modifier.fillMaxWidth().padding(vertical = 6.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                    // Icônes Material de largeur fixe (les émojis ☕️🥐 décalaient le texte quand il y en avait deux).
                    Icon(when (tip) {
                        TipJar.Tip.SMALL -> Icons.Rounded.LocalCafe
                        TipJar.Tip.MEDIUM -> Icons.Rounded.Coffee
                        TipJar.Tip.LARGE -> Icons.Rounded.BakeryDining
                        null -> Icons.Rounded.Favorite
                    }, null, Modifier.size(26.dp), tint = p.accent)
                    Text(tip?.displayName ?: product.name, Modifier.weight(1f))
                    Button(onClick = { activity?.let { jar.buy(it, product) } }, enabled = jar.status != TipJar.Status.PURCHASING,
                        colors = ButtonDefaults.buttonColors(containerColor = p.accentStrong)) { Text(TipJar.formattedPrice(product)) }
                }
            }
            Text(L("Montant libre"), fontWeight = FontWeight.SemiBold, modifier = Modifier.padding(top = 8.dp))
            Text(L("Choisis combien de cafés offrir, jusqu'à %lld en une fois.", 10), color = p.secondaryText, style = MaterialTheme.typography.labelMedium)
            jar.products.firstOrNull { it.productId == TipJar.Tip.SMALL.id }?.let { coffee ->
                FilledTonalButton(onClick = { activity?.let { jar.buy(it, coffee) } }, modifier = Modifier.fillMaxWidth().padding(vertical = 6.dp)) {
                    Text(L("Offrir") + " "); Icon(Icons.Rounded.LocalCafe, null, Modifier.size(18.dp)); Text(" × …")
                }
            }
        }
        if (jar.tipCount > 0) Row(Modifier.padding(vertical = 8.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            Icon(Icons.Rounded.Favorite, null, Modifier.size(18.dp), tint = p.accent)
            Text(L("Tu as fait %lld dons. Merci !", jar.tipCount), color = p.accent)
        }
    }
    val st = jar.status
    if (st == TipJar.Status.THANKED || st == TipJar.Status.PENDING || st == TipJar.Status.FAILED) AlertDialog(
        onDismissRequest = { jar.status = TipJar.Status.IDLE },
        icon = { if (st == TipJar.Status.THANKED) Icon(Icons.Rounded.Favorite, null, tint = p.accent) },
        title = { Text(when (st) { TipJar.Status.THANKED -> L("Merci !"); TipJar.Status.PENDING -> L("Paiement en attente"); else -> L("Don non effectué") }) },
        text = { Text(when (st) {
            TipJar.Status.THANKED -> L("Ton soutien compte beaucoup pour Sudokuno.")
            TipJar.Status.PENDING -> L("Le paiement doit encore être validé. Merci de ta patience !")
            else -> L("L'achat n'a pas pu aboutir. Aucun montant n'a été débité.")
        }) },
        confirmButton = { TextButton(onClick = { jar.status = TipJar.Status.IDLE }) { Text(L("OK")) } },
    )
}

// --- Saisie d'un code ---

@Composable
fun EnterCodeScreen(model: AppModel, router: Router) {
    val p = LocalPalette.current
    val clipboard = LocalClipboardManager.current
    val focusManager = LocalFocusManager.current
    var text by remember { mutableStateOf("") }
    // Touche Entrée ou collage : la saisie est finie, un code incomplet peut être signalé (pas pendant la frappe).
    var submitted by remember { mutableStateOf(false) }
    val link = remember(text) { ShareContent.parse(text) }
    // Grille écrite dans le code (`C` ou `B`) : solution unique et note vérifiées hors du fil de l'écran. Rien n'est annoncé avant.
    var checked by remember(link?.code) { mutableStateOf<CheckedGrid?>(null) }
    LaunchedEffect(link?.code) { link?.code?.takeIf { it.grid != null }?.let { checked = CheckedGrid(model.check(it)) } }
    val playable = link != null && (link.code.grid == null || checked?.puzzle != null)
    val future = (link?.code as? PuzzleCode.Daily)?.let { it.day > model.today } ?: false
    fun play() {
        submitted = true
        // Le clavier se ferme dans tous les cas ; la partie ne s'ouvre que si la grille est jouable.
        focusManager.clearFocus()
        val l = link ?: return
        if (future) return
        if (playable) router.play { model.sharedGame(l.code, l.challenge, ready = checked?.puzzle) }
        // Touche Entrée avant la fin de la vérification : `Router` la refait et prévient si la grille n'est pas jouable.
        else if (checked == null) router.openLink(l, model)
    }
    SubScreen(L("Entrer un code"), router) {
        // Une seule ligne : la touche Entrée valide (« Jouer » ou « Relever le défi ») au lieu d'ajouter une ligne.
        OutlinedTextField(value = text, onValueChange = { text = it; submitted = false }, label = { Text(L("Code de la grille")) },
            placeholder = { Text("SKN1-D-XXXX-XXXX-XXXX-XX") }, modifier = Modifier.fillMaxWidth().testTag("codeField"),
            singleLine = true,
            keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Characters, autoCorrectEnabled = false, imeAction = ImeAction.Go),
            keyboardActions = KeyboardActions(onGo = { play() }),
            textStyle = MaterialTheme.typography.bodyLarge.copy(fontFamily = FontFamily.Monospace))
        // Après un collage, le clavier se ferme : il cachait le bouton « Relever le défi ».
        // Un texte collé est complet : s'il ne contient pas de code valable, on le dit tout de suite.
        FilledTonalButton(onClick = { clipboard.getText()?.text?.let { text = it; submitted = true }; focusManager.clearFocus() },
            modifier = Modifier.testTag("pasteCode")) {
            Icon(Icons.Rounded.ContentPaste, null); Spacer(Modifier.width(6.dp)); Text(L("Coller"))
        }
        Text(L("Colle le message reçu ou tape le code. On retrouve exactement la même grille, et le défi s'il y en a un."),
            color = p.secondaryText, style = MaterialTheme.typography.bodySmall)
        if (link != null) {
            SectionCard(L("Grille trouvée")) {
                // Un code qui contient la grille est trop long pour tenir à côté de son nom.
                if (link.code.grid == null) LabeledRow(L("Code"), link.code.string)
                else Column(Modifier.fillMaxWidth().padding(vertical = 10.dp), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                    Text(L("Code"))
                    Text(link.code.string, color = p.secondaryText, fontWeight = FontWeight.Medium)
                }
                when (val c = link.code) {
                    is PuzzleCode.Custom, is PuzzleCode.Bank -> {
                        val legend = c.grid?.let { Legends.find(it) }
                        val result = checked
                        val found = result?.puzzle
                        if (legend != null) LabeledRow(L("Légende"), legend.name)
                        else if (result == null) CircularProgressIndicator(Modifier.padding(vertical = 10.dp).size(20.dp).testTag("codeChecking"),
                            color = p.accent, strokeWidth = 2.dp)
                        // Une note `B` non confirmée : `RatedPuzzle` en a fait une grille créée.
                        else if (found != null) LabeledRow(if (found.puzzle.code is PuzzleCode.Bank) L("Niveau") else L("Grille créée par un joueur"),
                            found.puzzle.level.label(found.rating))
                        else Text(L("Cette grille n'a pas de solution unique."), color = p.error, modifier = Modifier.padding(vertical = 10.dp))
                    }
                    is PuzzleCode.LevelSeed -> LabeledRow(L("Niveau"), c.level.displayName)
                    is PuzzleCode.DiaboliqueV1 -> LabeledRow(L("Niveau"), c.level.displayName)
                    is PuzzleCode.Daily -> LabeledRow(L("Sudoku du jour"), c.day.date.format(DateTimeFormatter.ofLocalizedDate(FormatStyle.LONG).withLocale(L10n.locale)))
                }
                link.challenge?.let { LabeledRow(L("Défi"), "${clock(it.seconds)} · ${ShareContent.hintsPlain(it.hints, true)}") }
                // Grille du jour à venir : on dit quand elle sera disponible.
                (link.code as? PuzzleCode.Daily)?.takeIf { future }?.let { d ->
                    Text(LinkProblem.FutureDaily(d.day).message, color = p.error, modifier = Modifier.padding(vertical = 10.dp).testTag("futureDaily"))
                }
                Button(onClick = { play() }, enabled = playable && !future,
                    colors = ButtonDefaults.buttonColors(containerColor = p.accentStrong), modifier = Modifier.padding(vertical = 8.dp).testTag("playCode")) {
                    Icon(Icons.Rounded.PlayArrow, null); Text(if (link.challenge == null) L("Jouer") else L("Relever le défi"))
                }
            }
        } else CodeCheck.problem(text, submitted)?.let { problem ->
            Row(Modifier.fillMaxWidth().card(p).padding(16.dp).semantics(mergeDescendants = true) {}.testTag("codeProblem"),
                verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                Icon(Icons.Rounded.Warning, null, tint = p.error)
                Text(problem.message, color = p.error)
            }
        }
    }
}

/** Résultat de la vérification d'un code : `puzzle` est `null` si la grille n'a pas de solution unique. */
private class CheckedGrid(val puzzle: RatedPuzzle?)

/**
 * Ce qui ne va pas dans le texte saisi (`EnterCodeView.CodeCheck` en Swift). Pendant la frappe, on ne signale que ce qui
 * est déjà sûrement faux (début différent de SKN1, type de grille inconnu, code complet mais mal recopié) ; un code
 * encore incomplet n'est signalé qu'après la touche Entrée ou un collage (`submitted`).
 */
enum class CodeCheck {
    WRONG_START, UNKNOWN_KIND, INCOMPLETE, MISTYPED;

    val message: String
        get() = when (this) {
            WRONG_START -> L("Code invalide : un code Sudokuno commence par SKN1.")
            UNKNOWN_KIND -> L("Code invalide : la lettre après SKN1 ne correspond à aucun type de grille.")
            INCOMPLETE -> L("Code incomplet : il manque des caractères.")
            MISTYPED -> L("Code mal recopié : un caractère est faux. Vérifie-le caractère par caractère.")
        }

    companion object {
        /** Longueur (sans tirets) d'un code complet par lettre : graine (F, M, D, E, Z, X), jour (J). Les codes qui contiennent la grille (C, B) n'ont pas de longueur fixe. */
        private val lengths = mapOf('F' to 19, 'M' to 19, 'D' to 19, 'E' to 19, 'Z' to 19, 'X' to 19, 'J' to 13)

        fun problem(text: String, submitted: Boolean): CodeCheck? {
            if (text.isBlank() || ShareContent.parse(text) != null) return null
            val upper = text.uppercase()
            // Un message collé : le code commence à « SKN1 », où qu'il soit.
            val start = upper.indexOf("SKN1").coerceAtLeast(0)
            val cleaned = upper.substring(start).takeWhile { it.isLetterOrDigit() || it == '-' || it == ' ' }.filter { it != '-' && it != ' ' }
            if (!cleaned.startsWith("SKN1")) {
                // Début encore compatible (« SK ») : on attend la suite.
                return if ("SKN1".startsWith(cleaned) && !submitted) null else WRONG_START
            }
            val kind = cleaned.getOrNull(4) ?: return if (submitted) INCOMPLETE else null
            if (kind == 'C' || kind == 'B') return if (submitted) MISTYPED else null
            val length = lengths[kind] ?: return UNKNOWN_KIND
            if (cleaned.length < length) return if (submitted) INCOMPLETE else null
            return MISTYPED
        }
    }
}

// --- Historique ---

@Composable
fun HistoryScreen(model: AppModel, router: Router) {
    val p = LocalPalette.current
    val context = LocalContext.current
    val inProgress = model.inProgress
    val history = model.state.history
    // Mode « Modifier » : bouton visible pour supprimer une partie en cours (le glissé n'est qu'un raccourci, règle 5.6).
    var editRequested by remember { mutableStateOf(false) }
    val editing = editRequested && inProgress.isNotEmpty()
    var conflict by remember { mutableStateOf<HistoryEntry?>(null) }
    conflict?.let { ResumeConflictDialog(model, router, it) { conflict = null } }
    SubScreen(L("Historique"), router, actions = { if (inProgress.isNotEmpty()) EditToggle(editing) { editRequested = !editing } }) {
        SectionCard(L("En cours"), if (inProgress.isNotEmpty()) L("Touche Modifier pour supprimer une partie en cours (ou glisse-la vers la gauche).") else null) {
            if (inProgress.isEmpty()) Text(L("Aucune partie en cours."), color = p.secondaryText, modifier = Modifier.padding(vertical = 10.dp))
            inProgress.forEachIndexed { k, saved ->
                if (k > 0) HorizontalDivider()
                androidx.compose.runtime.key(saved.code) {
                    SwipeToDelete(enabled = !editing, onDelete = { model.deleteSaved(saved) }) {
                        HistoryRow(saved.title, saved.levelValue, L("%lld/81 cases · %@", saved.filledCount, clock(saved.elapsed)),
                            saved.updatedAt, Icons.Rounded.PlayArrow, null, statusLabel = L("En cours"),
                            onClick = { router.activeGame = model.resume(saved) },
                            leading = { if (editing) DeleteButton { model.deleteSaved(saved) } })
                    }
                }
            }
        }
        SectionCard(L("Terminées"), if (history.any { it.isAbandoned }) L("Touche une partie abandonnée pour la reprendre où tu l'avais laissée.")
            else if (history.isNotEmpty()) L("Touche une partie pour revoir ta grille et tes coups.") else null) {
            if (history.isEmpty()) Text(L("Les grilles que tu termines apparaîtront ici."), color = p.secondaryText, modifier = Modifier.padding(vertical = 10.dp))
            history.forEachIndexed { k, entry ->
                if (k > 0) HorizontalDivider()
                val title = GameMode.title(entry.mode, entry.puzzleCode, entry.levelValue, entry.rating)
                val saved = entry.abandoned
                if (saved != null) {
                    HistoryRow(title, entry.levelValue, L("Abandonnée") + " · " + L("%lld/81 cases · %@", saved.filledCount, clock(saved.elapsed)),
                        entry.completedAt, Icons.Rounded.Flag, Color.Gray, statusLabel = L("Abandonnée"),
                        onClick = {
                            // La même grille est déjà en cours : au joueur de choisir, rien n'est écrasé sans son accord.
                            if (model.gameInProgress(entry) != null) conflict = entry else router.activeGame = model.resumeAbandoned(entry)
                        },
                        trailing = {
                            if (entry.review != null) IconButton(onClick = { router.review(entry) }, modifier = Modifier.testTag("reviewGame")) {
                                Icon(Icons.Rounded.PlayArrow, L("Revoir la partie"), tint = p.accent)
                            }
                        })
                } else {
                    // Toucher une partie finie montre la grille telle qu'elle a été jouée ; les boutons visibles à côté
                    // la rejouent ou la partagent.
                    val parts = arrayListOf(clock(entry.seconds), ShareContent.hintsPlain(entry.hints, entry.hintsEnabled), L("%lld erreurs", entry.mistakes))
                    if (entry.failed) parts.add(0, L("Ratée"))
                    if (entry.practice) parts.add(0, L("Entraînement"))
                    entry.score?.let { parts.add(L("%@ pts", ScoreText.points(it.total))) }
                    HistoryRow(title, entry.levelValue, parts.joinToString(" · "), entry.completedAt,
                        if (entry.failed) Icons.Rounded.Error else Icons.Rounded.CheckCircle, if (entry.failed) p.error else null,
                        statusLabel = if (entry.failed) L("Ratée") else L("Réussie"), detailIcon = Icons.Rounded.Timer,
                        onClick = { if (entry.review != null) router.review(entry) else router.play { model.replay(entry) } },
                        trailing = {
                            IconButton(onClick = { router.play { model.replay(entry) } }, modifier = Modifier.testTag("replayGrid")) {
                                Icon(Icons.Rounded.Refresh, L("Rejouer"), tint = p.accent)
                            }
                            ShareGridButton { ShareContent.share(context, ShareContent.inviteMessage(entry.puzzleCode, entry.levelValue.label(entry.rating))) }
                        })
                }
            }
        }
    }
}

/** Reprendre une partie abandonnée alors que la même grille est en cours : ouvrir celle-ci, ou la remplacer. */
@Composable
private fun ResumeConflictDialog(model: AppModel, router: Router, entry: HistoryEntry, onClose: () -> Unit) {
    val p = LocalPalette.current
    val current = model.gameInProgress(entry)
    val abandoned = entry.abandoned
    if (current == null || abandoned == null) return
    fun progress(g: SavedGame) = L("%lld/81 cases · %@", g.filledCount, clock(g.elapsed))
    AlertDialog(
        onDismissRequest = onClose,
        title = { Text(L("Cette grille est déjà en cours")) },
        text = {
            Text(L("Partie en cours : %1\$@. Partie abandonnée : %2\$@. Si tu remplaces la partie en cours, elle est perdue.",
                progress(current), progress(abandoned)), Modifier.testTag("resumeConflict"))
        },
        confirmButton = {
            Column(horizontalAlignment = Alignment.End) {
                TextButton(onClick = { onClose(); router.activeGame = model.resume(current) }, Modifier.testTag("conflictOpen")) {
                    Text(L("Ouvrir la partie en cours"))
                }
                TextButton(onClick = { onClose(); router.activeGame = model.resumeAbandoned(entry, replacing = true) }, Modifier.testTag("conflictReplace")) {
                    Text(L("Remplacer par la partie abandonnée"), color = p.error)
                }
                TextButton(onClick = onClose, Modifier.testTag("conflictCancel")) { Text(L("Annuler")) }
            }
        },
    )
}

/**
 * Ligne d'historique ou de « Mes grilles ». La partie touchable (icône d'état, textes) est un bouton ; les boutons
 * d'action (`leading`, `trailing`, 48 dp) sont à côté, jamais à l'intérieur (TalkBack les lit séparément).
 * `statusLabel` : ce que dit l'icône d'état (« Réussie », « Ratée »…) ; `detailIcon` : petite icône devant le détail.
 */
@Composable
internal fun HistoryRow(title: String, level: Level, detail: String, date: Long, icon: androidx.compose.ui.graphics.vector.ImageVector,
                       tint: Color?, onClick: () -> Unit, statusLabel: String? = null,
                       detailIcon: androidx.compose.ui.graphics.vector.ImageVector? = null,
                       leading: @Composable () -> Unit = {}, trailing: @Composable () -> Unit = {}) {
    val p = LocalPalette.current
    Row(Modifier.fillMaxWidth().heightIn(min = 56.dp), verticalAlignment = Alignment.CenterVertically) {
        leading()
        Row(Modifier.weight(1f).clickable(role = Role.Button, onClick = onClick).padding(vertical = 10.dp)
            .semantics(mergeDescendants = true) {}.testTag("historyRow"),
            verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Icon(icon, statusLabel, tint = tint ?: level.tint(p.isDark))
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                Text(title, fontWeight = FontWeight.SemiBold)
                Row(verticalAlignment = Alignment.Top) {
                    detailIcon?.let { Icon(it, null, Modifier.padding(top = 2.dp, end = 4.dp).size(16.dp), tint = p.secondaryText) }
                    Text(detail, color = p.secondaryText, style = MaterialTheme.typography.bodyMedium)
                }
                Text(RelativeDate.text(date), color = p.secondaryText,
                    style = MaterialTheme.typography.labelSmall)
            }
        }
        trailing()
    }
}

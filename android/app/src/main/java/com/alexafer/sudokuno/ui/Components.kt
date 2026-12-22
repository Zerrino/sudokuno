package com.alexafer.sudokuno.ui

import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.rounded.KeyboardArrowRight
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.heightIn
import androidx.compose.material.icons.rounded.Delete
import androidx.compose.material.icons.rounded.RemoveCircle
import androidx.compose.material.icons.rounded.Share
import androidx.compose.material3.IconButton
import androidx.compose.material3.SwipeToDismissBox
import androidx.compose.material3.SwipeToDismissBoxValue
import androidx.compose.material3.TextButton
import androidx.compose.material3.rememberSwipeToDismissBoxState
import com.alexafer.sudokuno.i18n.L

// --- Éléments communs aux écrans ---

const val SITE_URL = "https://sudokuno.app/"
const val PRIVACY_URL = "https://sudokuno.app/privacy.html"
const val LEGAL_URL = "https://sudokuno.app/legal.html"

@Composable
internal fun SectionCard(title: String? = null, footer: String? = null, content: @Composable ColumnScope.() -> Unit) {
    val p = LocalPalette.current
    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
        title?.let { Text(it, color = p.secondaryText, style = MaterialTheme.typography.labelLarge, modifier = Modifier.padding(start = 8.dp)) }
        Column(Modifier.fillMaxWidth().card(p).padding(horizontal = 16.dp, vertical = 6.dp), content = content)
        footer?.let { Text(it, color = p.secondaryText, style = MaterialTheme.typography.labelMedium, modifier = Modifier.padding(horizontal = 8.dp)) }
    }
}

@Composable
internal fun LabeledRow(label: String, value: String) {
    Row(Modifier.fillMaxWidth().padding(vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
        Text(label, Modifier.weight(1f))
        Text(value, color = LocalPalette.current.secondaryText, fontWeight = FontWeight.Medium)
    }
}

@Composable
internal fun ToggleRow(label: String, checked: Boolean, onChange: (Boolean) -> Unit) {
    Row(Modifier.fillMaxWidth().padding(vertical = 4.dp), verticalAlignment = Alignment.CenterVertically) {
        Text(label, Modifier.weight(1f))
        Switch(checked = checked, onCheckedChange = onChange)
    }
}

@Composable
internal fun LinkRow(label: String, tag: String? = null, onClick: () -> Unit) {
    Text(label, color = LocalPalette.current.accent, modifier = Modifier.fillMaxWidth().clickable(onClick = onClick).padding(vertical = 12.dp)
        .let { if (tag != null) it.testTag(tag) else it })
}

@Composable
internal fun StatusLine(text: String, icon: androidx.compose.ui.graphics.vector.ImageVector, color: Color) {
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
        Icon(icon, null, tint = color, modifier = Modifier.size(18.dp))
        Text(text, color = color, fontWeight = FontWeight.SemiBold, style = MaterialTheme.typography.bodyMedium)
    }
}

/** Bouton « Modifier / OK » de la barre du haut (`EditToggle` en Swift) : affiche les boutons de suppression d'une liste. */
@Composable
internal fun EditToggle(editing: Boolean, onToggle: () -> Unit) {
    TextButton(onClick = onToggle, modifier = Modifier.heightIn(min = 48.dp).testTag("editToggle")) {
        Text(if (editing) L("OK") else L("Modifier"), fontWeight = FontWeight.SemiBold, color = LocalPalette.current.accent)
    }
}

/** Bouton de suppression d'une ligne en mode « Modifier » (48 dp, rouge, avec son nom pour TalkBack). */
@Composable
internal fun DeleteButton(onClick: () -> Unit) {
    IconButton(onClick = onClick, modifier = Modifier.size(48.dp).testTag("deleteRow")) {
        Icon(Icons.Rounded.RemoveCircle, L("Supprimer"), tint = LocalPalette.current.error)
    }
}

/** Bouton visible « Partager cette grille » d'une ligne (`ShareGridButton` en Swift). */
@Composable
internal fun ShareGridButton(onClick: () -> Unit) {
    IconButton(onClick = onClick, modifier = Modifier.size(48.dp).testTag("shareGrid")) {
        Icon(Icons.Rounded.Share, L("Partager cette grille"), tint = LocalPalette.current.accent)
    }
}

/**
 * Glisser une ligne vers la gauche pour la supprimer : seulement un raccourci du bouton visible de « Modifier »
 * (règle 5.6 : rien ne se fait que par un geste caché).
 */
@Composable
internal fun SwipeToDelete(enabled: Boolean, onDelete: () -> Unit, content: @Composable () -> Unit) {
    if (!enabled) { content(); return }
    val p = LocalPalette.current
    val state = rememberSwipeToDismissBoxState()
    SwipeToDismissBox(
        state = state,
        backgroundContent = {
            Row(Modifier.fillMaxSize().background(p.error).padding(horizontal = 20.dp), verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.End) {
                Icon(Icons.Rounded.Delete, null, tint = Color.White)
            }
        },
        enableDismissFromStartToEnd = false,
        onDismiss = { if (it == SwipeToDismissBoxValue.EndToStart) onDelete() },
    ) {
        Box(Modifier.background(p.card)) { content() }
    }
}

@Composable
internal fun ChevronRow(label: String, onClick: () -> Unit) {
    val p = LocalPalette.current
    Row(Modifier.fillMaxWidth().clickable(onClick = onClick).padding(vertical = 12.dp), verticalAlignment = Alignment.CenterVertically) {
        Text(label, Modifier.weight(1f), fontWeight = FontWeight.Medium)
        Icon(Icons.AutoMirrored.Rounded.KeyboardArrowRight, null, tint = p.secondaryText)
    }
}

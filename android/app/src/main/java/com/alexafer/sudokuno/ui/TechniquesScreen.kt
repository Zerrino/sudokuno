package com.alexafer.sudokuno.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.Search
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalFocusManager
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.alexafer.sudokuno.i18n.L
import com.alexafer.sudokuno.kit.coach.Tactic
import com.alexafer.sudokuno.model.gridLevel
import com.alexafer.sudokuno.kit.coach.guide
import java.text.Normalizer
import java.util.Locale

/** La liste des techniques : la même que `TechniquesView` en Swift. Elle vient de `Tactic`. */
internal object TechniqueList {
    class Section(val family: Tactic.Family, val tactics: List<Tactic>)

    /** Familles dans l'ordre d'apprentissage. Un nom de famille la montre entière ; les accents et la casse ne comptent pas. */
    fun sections(search: String): List<Section> {
        val query = plain(search)
        return Tactic.Family.entries.mapNotNull { family ->
            val whole = query in plain(family.displayName)
            val found = Tactic.entries.filter { it.family == family && (whole || query in plain(it.displayName)) }
            if (found.isEmpty()) null else Section(family, found)
        }
    }

    /** Le même ordre, à plat : c'est celui des boutons « suivante » et « précédente » des fiches. */
    val order: List<Tactic> = Tactic.Family.entries.flatMap { f -> Tactic.entries.filter { it.family == f } }

    private val accents = Regex("\\p{Mn}+")
    private fun plain(s: String): String = Normalizer.normalize(s.trim(), Normalizer.Form.NFKD).replace(accents, "").lowercase(Locale.ROOT)
}

/** Toutes les techniques du Coach, par famille et de la plus simple à la plus difficile, avec une recherche par nom. */
@Composable
fun TechniquesScreen(router: Router) {
    val p = LocalPalette.current
    val focus = LocalFocusManager.current
    var search by rememberSaveable { mutableStateOf("") }
    val sections = remember(search) { TechniqueList.sections(search) }
    val list = rememberLazyListState()
    // Une autre recherche se lit depuis son premier résultat (la liste suivrait sinon la ligne qui était en haut).
    fun find(text: String) { search = text; list.requestScrollToItem(0) }
    SubScaffold(L("Techniques"), onBack = { router.pop() }) {
        Column(Modifier.fillMaxSize().imePadding().padding(horizontal = 16.dp).widthIn(max = 640.dp).align(Alignment.CenterHorizontally)) {
            OutlinedTextField(
                value = search, onValueChange = { find(it) }, singleLine = true, shape = RoundedCornerShape(28.dp),
                modifier = Modifier.fillMaxWidth().testTag("techniqueSearch"),
                placeholder = { Text(L("Chercher une technique"), color = p.secondaryText) },
                leadingIcon = { Icon(Icons.Rounded.Search, null, tint = p.secondaryText) },
                trailingIcon = if (search.isEmpty()) null else ({
                    IconButton(onClick = { find("") }, Modifier.testTag("techniqueSearchClear")) { Icon(Icons.Rounded.Close, L("Effacer"), tint = p.secondaryText) }
                }),
                keyboardOptions = KeyboardOptions(autoCorrectEnabled = false, imeAction = ImeAction.Search),
                keyboardActions = KeyboardActions(onSearch = { focus.clearFocus() }),
            )
            if (sections.isEmpty()) Column(Modifier.fillMaxWidth().padding(top = 48.dp), horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Text(L("Aucune technique trouvée"), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold, textAlign = TextAlign.Center)
                Text(L("Essaie une partie de son nom, ou le nom d'une famille."), color = p.secondaryText, textAlign = TextAlign.Center)
            } else LazyColumn(Modifier.fillMaxWidth().testTag("techniqueList"), list, contentPadding = PaddingValues(bottom = 24.dp)) {
                for (section in sections) {
                    item(section.family.id) {
                        Text(section.family.displayName, Modifier.padding(start = 4.dp, top = 20.dp, bottom = 8.dp).semantics { heading() },
                            style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
                    }
                    itemsIndexed(section.tactics, key = { _, t -> "technique-${t.id}" }) { i, t ->
                        TechniqueItem(t, first = i == 0, last = i == section.tactics.lastIndex) { router.openTechnique(t) }
                    }
                }
            }
        }
    }
}

@Composable
private fun TechniqueItem(t: Tactic, first: Boolean, last: Boolean, onClick: () -> Unit) {
    val p = LocalPalette.current
    val top = if (first) 22.dp else 0.dp
    val bottom = if (last) 22.dp else 0.dp
    // Très grande police : le niveau passe sous le nom, qui garde toute la largeur, et l'idée n'est plus coupée.
    val large = LocalDensity.current.fontScale >= 1.5f
    val texts = @Composable {
        Text(t.displayName, fontWeight = FontWeight.SemiBold)
        t.guide?.let {
            Text(CoachText.text(it.idea), color = p.secondaryText, style = MaterialTheme.typography.bodySmall,
                maxLines = if (large) Int.MAX_VALUE else 2, overflow = TextOverflow.Ellipsis)
        }
    }
    Column(Modifier.fillMaxWidth().clip(RoundedCornerShape(top, top, bottom, bottom)).background(p.card)
        .clickable(role = Role.Button, onClick = onClick).testTag("technique-${t.id}")) {
        if (large) Column(Modifier.padding(16.dp, 10.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) { texts(); LevelPill(t.gridLevel) }
        else Row(Modifier.heightIn(min = 56.dp).padding(16.dp, 10.dp), verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(3.dp)) { texts() }
            LevelPill(t.gridLevel)
        }
        if (!last) HorizontalDivider(Modifier.padding(start = 16.dp), color = p.gridLine)
    }
}

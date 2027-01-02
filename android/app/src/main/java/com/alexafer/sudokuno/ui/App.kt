package com.alexafer.sudokuno.ui

import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.ui.platform.testTag
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.ExperimentalComposeUiApi
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.testTagsAsResourceId
import androidx.compose.ui.unit.dp
import com.alexafer.sudokuno.i18n.L
import com.alexafer.sudokuno.kit.PuzzleCode
import com.alexafer.sudokuno.kit.coach.Tactic
import com.alexafer.sudokuno.model.AppModel
import com.alexafer.sudokuno.model.Challenge
import com.alexafer.sudokuno.model.CompletionSummary
import com.alexafer.sudokuno.model.GameSession
import com.alexafer.sudokuno.model.LinkProblem
import com.alexafer.sudokuno.model.StorageNotice
import com.alexafer.sudokuno.model.label
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.net.URI
import java.net.URLDecoder

enum class Route { HOME, STREAK, STATS, SETTINGS, LEADERBOARD, ENTER_CODE, CREATOR, HISTORY, LEGENDS, MY_GRIDS, EXPLAIN, PLAYBACK, TECHNIQUES }

/**
 * Navigation et lancement des parties (équivalent du Router iOS). `scope` : celui d'`AppViewModel`, pour qu'une partie en
 * préparation survive à la rotation (le scope d'une composition est annulé avec elle).
 */
class Router(private val scope: CoroutineScope) {
    val stack = mutableStateListOf(Route.HOME)
    var activeGame by mutableStateOf<GameSession?>(null)
    var loadingMessage by mutableStateOf<String?>(null)
    /** Lien reçu qui ne peut pas être ouvert : message montré au joueur (au lieu de rester muet). */
    var linkProblem by mutableStateOf<LinkProblem?>(null)
    private var loading: Job? = null

    val current: Route get() = stack.last()
    fun push(r: Route) { stack.add(r) }
    /** Grille dont on montre la résolution expliquée : le calcul et la place survivent à la rotation. */
    internal var explained by mutableStateOf<ExplainState?>(null)
        private set
    fun explain(givens: com.alexafer.sudokuno.kit.Grid) { explained?.stop(); explained = ExplainState(givens, scope); push(Route.EXPLAIN) }
    /** Fiche de technique ouverte par-dessus l'écran en cours (liste, explication, partie), qui garde sa place. */
    internal var technique by mutableStateOf<TechniqueState?>(null)
        private set
    fun openTechnique(t: Tactic) { technique = TechniqueState(t) }
    fun closeTechnique() { technique = null }
    /** Partie de l'historique qu'on revoit coup par coup. */
    var reviewed by mutableStateOf<com.alexafer.sudokuno.model.HistoryEntry?>(null)
        private set
    fun review(entry: com.alexafer.sudokuno.model.HistoryEntry) { reviewed = entry; push(Route.PLAYBACK) }
    fun pop() { if (stack.size > 1 && stack.removeAt(stack.lastIndex) == Route.EXPLAIN) explained?.stop() }

    fun play(message: String? = null, make: suspend () -> GameSession) {
        if (loadingMessage != null) return
        loadingMessage = message ?: L("Préparation de la grille…")
        loading = scope.launch {
            try {
                activeGame = make()
                closeTechnique() // la partie qui s'ouvre (lien reçu) ne reste pas cachée sous une fiche
            } finally { loadingMessage = null }
        }
    }

    /** Attend la fin de la préparation en cours, s'il y en a une. */
    suspend fun awaitLoading() { loading?.join() }

    /**
     * Ouvre un lien reçu. Un lien arrivé pendant la préparation d'une autre grille attend qu'elle soit prête, au lieu
     * d'être perdu ; cette autre partie est enregistrée, puis la grille du lien s'ouvre.
     */
    suspend fun open(url: String, model: AppModel) = open(ShareContent.parseUrl(url), model)

    /** Code tapé et validé avant la fin de sa vérification : elle est refaite ici, et le joueur est prévenu si besoin. */
    fun openLink(link: ShareContent.Link, model: AppModel) { scope.launch { open(link, model) } }

    private suspend fun open(link: ShareContent.Link?, model: AppModel) {
        // Lien illisible, grille du jour à venir, grille sans solution unique : on le dit (la partie en cours reste ouverte).
        val problem = withContext(Dispatchers.Default) { model.problem(link) }
        awaitLoading()
        if (problem != null || link == null) { linkProblem = problem; return }
        // La partie en cours est enregistrée (chrono compris) : un lien vers la même grille la reprend.
        activeGame?.let { model.save(it) }
        activeGame = null
        play { model.sharedGame(link.code, link.challenge) }
        awaitLoading()
    }
}

@OptIn(ExperimentalComposeUiApi::class)
@Composable
fun SudokunoApp(model: AppModel, router: Router) {
    val p = LocalPalette.current
    LaunchedEffect(Unit) { model.prepareLevels() }

    Box(Modifier.fillMaxSize().background(p.background).semantics { testTagsAsResourceId = true }) {
        val game = router.activeGame
        val technique = router.technique
        // Fiche ouverte : TalkBack n'atteint plus l'écran du dessous.
        Box(if (technique != null) Modifier.clearAndSetSemantics {} else Modifier) { if (game != null) {
            BackHandler { model.save(game); router.activeGame = null }
            GameScreen(model, router, game)
        } else {
            BackHandler(enabled = router.stack.size > 1) { router.pop() }
            when (router.current) {
                Route.HOME -> HomeScreen(model, router)
                Route.STREAK -> StreakScreen(model, router)
                Route.STATS -> StatsScreen(model, router)
                Route.SETTINGS -> SettingsScreen(model, router)
                Route.LEADERBOARD -> LeaderboardScreen(model, router)
                Route.ENTER_CODE -> EnterCodeScreen(model, router)
                Route.CREATOR -> CreatorScreen(model, router)
                Route.HISTORY -> HistoryScreen(model, router)
                Route.LEGENDS -> LegendsScreen(model, router)
                Route.MY_GRIDS -> MyGridsScreen(model, router)
                Route.EXPLAIN -> router.explained?.let { ExplainScreen(it, router) }
                Route.PLAYBACK -> router.reviewed?.let { PlaybackScreen(model, it, router) }
                Route.TECHNIQUES -> TechniquesScreen(router)
            }
        } }
        if (technique != null) {
            BackHandler { router.closeTechnique() }
            TechniqueScreen(technique, fromList = game == null && router.current == Route.TECHNIQUES) { router.closeTechnique() }
        }
        // Lien impossible à ouvrir : dit au joueur, la partie en cours reste ouverte.
        router.linkProblem?.let { problem ->
            AlertDialog(
                onDismissRequest = { router.linkProblem = null },
                title = { Text(L("Lien impossible à ouvrir")) },
                text = { Text(problem.message, Modifier.testTag("linkProblem")) },
                confirmButton = { TextButton(onClick = { router.linkProblem = null }, Modifier.testTag("linkProblemOk")) { Text(L("OK")) } },
            )
        }
        // Fichier d'état illisible au lancement : prévenu une seule fois, sur l'accueil.
        val notice = model.storageNotice
        if (notice != null && router.activeGame == null && router.linkProblem == null) {
            AlertDialog(
                onDismissRequest = { model.storageNotice = null },
                title = { Text(if (notice == StorageNotice.RestoredFromBackup) L("Sauvegarde restaurée") else L("Sauvegarde illisible")) },
                text = {
                    Text(when (notice) {
                        StorageNotice.RestoredFromBackup -> L("Le fichier de sauvegarde n'a pas pu être lu : Sudokuno a repris sa copie de secours. Les toutes dernières actions avant la fermeture peuvent manquer.")
                        is StorageNotice.Unreadable -> L("Le fichier de sauvegarde n'a pas pu être lu et aucune copie de secours n'était lisible : Sudokuno repart de zéro. L'ancien fichier n'a pas été effacé, il est gardé sur l'appareil sous le nom %@.", notice.keptAs)
                        StorageNotice.Unavailable -> L("Ta sauvegarde existe, mais elle ne peut pas être lue pour l'instant. Elle n'est pas effacée et rien n'est enregistré en attendant. Sudokuno réessaiera quand tu reviendras dans l'app ; si tu la fermes avant, ce que tu joues maintenant sera perdu.")
                    }, Modifier.testTag("storageNotice"))
                },
                confirmButton = { TextButton(onClick = { model.storageNotice = null }, Modifier.testTag("storageNoticeOk")) { Text(L("OK")) } },
            )
        }
        router.loadingMessage?.let { msg ->
            Box(Modifier.fillMaxSize().background(Color.Black.copy(alpha = 0.25f)), contentAlignment = Alignment.Center) {
                Column(
                    Modifier.background(p.card, RoundedCornerShape(24.dp)).padding(28.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.spacedBy(14.dp),
                ) {
                    CircularProgressIndicator()
                    Text(msg)
                }
            }
        }
    }
}

/** Messages et liens de partage (équivalent de ShareContent.swift). */
object ShareContent {
    data class Link(val code: PuzzleCode, val challenge: Challenge?)

    /**
     * Page du site qui ouvre la grille : cliquable dans toutes les messageries, et utile sans l'app (code à coller).
     * La page propose le lien `sudokuno://` sur un bouton.
     */
    const val WEB_HOST = "sudokuno.app"
    const val WEB_PATH = "/p/"

    /** Ancienne adresse prévue pour la page (elle répond 404) : aucune version publiée ne l'a partagée ; lue par prudence, jamais produite. */
    private const val LEGACY_WEB_HOST = "zerrino.github.io"
    private const val LEGACY_WEB_PATH = "/sudokuno/p/"

    /** Hôtes et chemin (avec `/` final) acceptés pour la forme https. */
    private val webPages = mapOf(
        WEB_HOST to WEB_PATH,
        "www.$WEB_HOST" to WEB_PATH,
        LEGACY_WEB_HOST to LEGACY_WEB_PATH,
    )

    /** https://sudokuno.app/p/?c=SKN1-D-XXXX-XXXX-XXXX-XX&t=402&h=1 (`t` et `h` seulement avec un défi) */
    fun url(code: PuzzleCode, challenge: Challenge?): String {
        val base = "https://$WEB_HOST$WEB_PATH?c=${code.string}"
        return if (challenge == null) base else "$base&t=${challenge.seconds}&h=${challenge.hints}"
    }

    /** Lien reçu par l'app (intent) : voir `parseUrl`. */
    fun parse(uri: Uri): Link? = parseUrl(uri.toString())

    /**
     * Lit un lien (`parse(url:)` en Swift) : l'ancienne forme `sudokuno://p/<code>?t&h` (messages envoyés par la 1.0.16)
     * et la forme https (ou http, tapée ou recopiée à la main) du site (`https://sudokuno.app/p/?c=<code>&t&h`, aussi `www.` et `/p` sans slash), reçue par les
     * App Links du manifeste (`autoVerify`, `assetlinks.json` du site). L'adresse `https://zerrino.github.io/sudokuno/p/`
     * est lue aussi, si elle est collée : la page répond 404 et la 1.0.16 ne partageait que `sudokuno://p/`.
     */
    fun parseUrl(url: String): Link? {
        val uri = runCatching { URI(url) }.getOrNull()
        val scheme = (uri?.scheme ?: url.substringBefore(':', "")).lowercase()
        if (uri == null) {
            // Lien illisible tel quel (caractère interdit) : on le relit comme un texte.
            return if (scheme == "sudokuno") parse(decoded(url)) else null
        }
        val host = uri.host?.lowercase()
        val items = (uri.rawQuery ?: "").split('&').filter { it.isNotEmpty() }.map {
            decoded(it.substringBefore('=')) to decoded(it.substringAfter('=', ""))
        }
        fun value(name: String) = items.firstOrNull { it.first == name }?.second
        if (scheme == "sudokuno" && host == "p") {
            val last = (uri.path ?: "").trimEnd('/').substringAfterLast('/')
            PuzzleCode.parse(last)?.let { return Link(it, challenge(value("t"), value("h"))) }
            // Lien entièrement encodé (`%3F` à la place de `?`…) : on le relit comme un texte.
            return parse(decoded(url))
        }
        val path = uri.path ?: ""
        val page = webPages[host]
        // `http` (adresse tapée à la main) seulement pour sudokuno.app, comme sur iOS.
        if ((scheme == "https" || (scheme == "http" && host != LEGACY_WEB_HOST)) && page != null && (path == page || "$path/" == page)) {
            val code = value("c")?.let { PuzzleCode.parse(it) } ?: return null
            return Link(code, challenge(value("t"), value("h")))
        }
        return null
    }

    private fun decoded(s: String): String = runCatching { URLDecoder.decode(s.replace("+", "%2B"), "UTF-8") }.getOrDefault(s)

    /** Défi lu dans un lien : `t` en secondes (obligatoire), `h` indices (0 s'il manque). Valeurs absurdes ignorées. */
    fun challenge(t: String?, h: String?): Challenge? {
        val seconds = t?.toIntOrNull()?.takeIf { it in 1..359_999 } ?: return null
        val hints = h?.toIntOrNull()?.takeIf { it in 0..GameSession.MAX_HINTS } ?: 0
        return Challenge(seconds, hints)
    }

    /**
     * Lit un message partagé collé : le code, et le défi s'il y en a un (`t` et `h` dans n'importe quel ordre,
     * `&` éventuellement écrit `&amp;` par un passage en HTML).
     */
    fun parse(text: String): Link? {
        val code = PuzzleCode.find(text) ?: return null
        val plain = text.replace("&amp;", "&")
        val t = Regex("[?&]t=(\\d+)").find(plain)?.groupValues?.get(1)
        val h = Regex("[?&]h=(\\d+)").find(plain)?.groupValues?.get(1)
        return Link(code, challenge(t, h))
    }

    /** Dans l'app : sans émoji (icônes Material à côté si besoin). */
    fun hintsPlain(hints: Int, enabled: Boolean): String = when {
        !enabled -> L("sans aide")
        hints == 0 -> L("sans indice")
        else -> L("%lld indices", hints)
    }

    /** Messages partagés : l'émoji reste (texte envoyé hors de l'app). */
    fun hintsText(hints: Int, enabled: Boolean): String = when {
        !enabled -> L("🚫 sans aide")
        hints == 0 -> L("💡 sans indice")
        else -> L("💡 %lld indices", hints)
    }

    fun resultMessage(s: CompletionSummary, streak: Int): String {
        val level = s.level.label(s.rating)
        val label = if (s.code.isDaily) L("Sudoku du jour · %@", level) else level
        val flame = if (s.countsForDaily && streak > 0) " 🔥$streak" else ""
        return "Sudokuno · $label$flame\n⏱ ${clock(s.seconds)} · ${hintsText(s.hints, s.hintsEnabled)}\n" +
            L("À toi de battre mon temps ! Code : %@", s.code.string) + "\n" + url(s.code, Challenge(s.seconds, s.hints))
    }

    /** Invitation à jouer une grille. `levelName` : niveau et note (`Level.label`). */
    fun inviteMessage(code: PuzzleCode, levelName: String): String =
        L("Essaie cette grille Sudokuno (%@) !", levelName) + "\n" + L("Code : %@", code.string) + "\n" + url(code, null)

    fun share(context: Context, text: String) {
        val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text)
        context.startActivity(Intent.createChooser(send, null))
    }
}

package com.alexafer.sudokuno

import android.content.Intent
import android.content.pm.ActivityInfo
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.runtime.key
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewmodel.initializer
import androidx.lifecycle.viewmodel.viewModelFactory
import com.alexafer.sudokuno.i18n.AppLanguage
import com.alexafer.sudokuno.i18n.L10n
import com.alexafer.sudokuno.model.AppTheme
import com.alexafer.sudokuno.model.DebugOptions
import com.alexafer.sudokuno.model.Settings
import com.alexafer.sudokuno.services.Reminder
import com.alexafer.sudokuno.ui.SudokunoApp
import com.alexafer.sudokuno.ui.SudokunoTheme

class MainActivity : ComponentActivity() {
    private lateinit var app: AppViewModel
    private val model get() = app.model
    private val router get() = app.router

    override fun onCreate(savedInstanceState: Bundle?) {
        enableEdgeToEdge()
        super.onCreate(savedInstanceState)
        requestedOrientation = orientationFor(resources.configuration.smallestScreenWidthDp)
        L10n.load(this)
        val restored = savedInstanceState != null
        // Première création (ou processus tué) : nouveau modèle. À la rotation, le ViewModel rend celui qui existe déjà.
        var created = false
        app = ViewModelProvider(this, viewModelFactory {
            initializer {
                created = true
                val settings = Settings(applicationContext)
                AppViewModel(applicationContext, settings, debugOptions(intent, settings, restored))
            }
        })[AppViewModel::class.java]
        val settings = model.settings
        L10n.apply(settings.language)
        if (created) {
            model.gameServices.enabled = !model.debug.noGameServices
            if (BuildConfig.DEBUG && intent.getBooleanExtra("debugLeaderboard", false)) model.gameServices.demo = true
            model.gameServices.initialize(this)
            model.tipJar.load()
        } else {
            model.gameServices.attach(this)
        }
        Reminder.ensureChannel(this)
        val fromHistory = intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        val intentLink = (if (BuildConfig.DEBUG) intent.getStringExtra("debugOpenURL") else null) ?: linkFrom(intent.dataString)
        // Rotation : le lien en attente est toujours dans `app.links`, qui continue de l'ouvrir.
        if (created) LinkInbox.linkAtStart(intentLink, restored, fromHistory, savedInstanceState?.getString(PENDING_LINK))
            ?.let { app.links.receive(it) }
        // Debug : ouvre directement la résolution expliquée d'une grille (81 caractères).
        if (BuildConfig.DEBUG && !restored) intent.getStringExtra("debugExplain")?.let { com.alexafer.sudokuno.kit.Grid.parse(it) }?.let { router.explain(it) }

        setContent {
            // Changer de langue reconstruit toute l'interface
            key(settings.language) {
                L10n.apply(settings.language)
                SudokunoTheme(settings.theme) { SudokunoApp(model, router) }
            }
        }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        app.links.pending?.let { outState.putString(PENDING_LINK, it) }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        linkFrom(intent.dataString)?.let { app.links.receive(it) }
    }

    override fun onResume() {
        super.onResume()
        router.activeGame = model.retryStorage(router.activeGame)
        model.refreshStreak()
    }

    override fun onPause() {
        super.onPause()
        router.activeGame?.let { model.save(it) }
        Reminder.reschedule(this, model.settings.reminderEnabled, model.settings.reminderMinutes,
            model.state.streak.current, model.state.streak.isCompleted(model.today))
    }

    companion object {
        /** Lien encore en attente, dans l'état sauvegardé de l'Activity. */
        private const val PENDING_LINK = "pendingLink"

        /**
         * Téléphone : portrait seulement, comme sur iPhone (couchée, la grille et le pavé ne tiennent pas en hauteur).
         * Tablette et pliable ouvert (600 dp et plus) : toutes les orientations. Relu à chaque recréation de l'Activity.
         */
        fun orientationFor(smallestWidthDp: Int): Int =
            if (smallestWidthDp < 600) ActivityInfo.SCREEN_ORIENTATION_PORTRAIT else ActivityInfo.SCREEN_ORIENTATION_UNSPECIFIED

        /** Le texte du lien porté par un intent reçu (`Intent.dataString`), tel quel ; null s'il n'y en a pas. */
        fun linkFrom(dataString: String?): String? = dataString?.takeIf { it.isNotBlank() }
    }

    /** En debug, les tests passent des « extras » équivalents aux arguments de lancement iOS. */
    private fun debugOptions(intent: Intent, settings: Settings, restored: Boolean): DebugOptions {
        if (!BuildConfig.DEBUG) return DebugOptions()
        intent.getStringExtra("appLanguage")?.let { settings.override(language = AppLanguage.fromCode(it)) }
        intent.getStringExtra("theme")?.let { settings.override(theme = AppTheme.from(it)) }
        // Les tests repartent de réglages connus : mode difficile et grand écran seulement s'ils les demandent.
        if (!restored && intent.hasExtra("debugReset")) {
            settings.hardMode = intent.getBooleanExtra("debugHardMode", false)
            settings.bigScreen = intent.getBooleanExtra("debugBigScreen", false)
            settings.hintsEnabled = true
        }
        return DebugOptions(
            // Activity recréée après la mort du processus : l'état enregistré est gardé.
            reset = !restored && intent.getBooleanExtra("debugReset", false),
            demo = !restored && intent.getBooleanExtra("debugDemo", false),
            prefillAllBut = intent.getIntExtra("debugPrefillAllBut", 0),
            startElapsed = intent.getIntExtra("debugElapsed", 0),
            noGameServices = intent.getBooleanExtra("debugNoGameServices", false),
            fillNotes = intent.getBooleanExtra("debugFillNotes", false),
            fillWithError = intent.getBooleanExtra("debugFillWithError", false),
        )
    }
}

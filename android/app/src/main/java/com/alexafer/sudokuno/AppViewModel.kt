package com.alexafer.sudokuno

import android.content.Context
import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.alexafer.sudokuno.model.AppModel
import com.alexafer.sudokuno.model.DebugOptions
import com.alexafer.sudokuno.model.Settings
import com.alexafer.sudokuno.ui.Router
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Job
import kotlinx.coroutines.launch

/**
 * Ce qui survit à la rotation : le modèle (un seul écrit la sauvegarde), la navigation avec la partie à l'écran, et le lien
 * en attente. Ne garde jamais l'Activity : `context` est celui de l'application, et `GameServices` n'en a qu'une référence
 * faible, renouvelée par `MainActivity.onCreate`.
 */
class AppViewModel(context: Context, settings: Settings, debug: DebugOptions) : ViewModel() {
    val model = AppModel(context.applicationContext, settings, debug)
    val router = Router(viewModelScope)
    val links = LinkInbox(viewModelScope) { router.open(it, model) }

    override fun onCleared() = model.close()
}

/**
 * Le dernier lien reçu, gardé jusqu'à ce que sa grille soit ouverte (ou son problème montré). `pending` va dans l'état
 * sauvegardé de l'Activity : un lien en cours d'ouverture n'est pas perdu si le processus est tué.
 */
class LinkInbox(private val scope: CoroutineScope, private val open: suspend (String) -> Unit) {
    var pending: String? = null
        private set
    private var job: Job? = null

    fun receive(url: String) {
        // Copie propre à chaque réception : le même lien reçu deux fois est bien traité deux fois.
        pending = String(url.toCharArray())
        if (job?.isActive == true) return // la boucle le prendra après le lien en cours
        job = scope.launch {
            while (true) {
                val next = pending ?: break
                open(next)
                if (pending === next) pending = null
            }
        }
    }

    companion object {
        /**
         * Lien à ouvrir au démarrage de l'Activity. Recréée (rotation, retour après la mort du processus) ou rouverte depuis
         * les apps récentes, elle retrouve l'ancien intent, déjà traité : seul compte alors un lien resté en attente.
         */
        fun linkAtStart(intentLink: String?, restored: Boolean, fromHistory: Boolean, savedPending: String?): String? =
            if (restored) savedPending else intentLink.takeIf { !fromHistory }
    }
}

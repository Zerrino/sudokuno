package com.alexafer.sudokuno.model

import java.io.File
import java.io.FileOutputStream
import java.io.IOException
import java.nio.file.Files
import java.nio.file.StandardCopyOption
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/** Ce qu'il faut dire une fois au joueur après un chargement difficile du fichier d'état (StorageNotice en Swift). */
sealed interface StorageNotice {
    /** Le fichier principal était illisible : la copie de secours a été reprise. */
    data object RestoredFromBackup : StorageNotice
    /** Rien n'était lisible : l'app repart de zéro, l'ancien fichier est gardé sous ce nom. */
    data class Unreadable(val keptAs: String) : StorageNotice
    /** Un fichier existe mais ne peut pas être lu pour l'instant : rien n'est touché ni écrit, nouvel essai au retour dans l'app. */
    data object Unavailable : StorageNotice
}

/**
 * Fichier d'état sur l'appareil, avec copie de secours (même mécanisme qu'AppModel.swift) :
 * écriture dans `sudokuno-state.json.new`, puis rotation (l'état précédent devient `sudokuno-state.backup.json`).
 * Un fichier illisible n'est jamais écrasé ni supprimé : il est renommé `sudokuno-state.damaged-<date>.json`.
 */
class StateStore(private val directory: File) {
    companion object {
        const val STATE_FILE = "sudokuno-state.json"
        const val BACKUP_FILE = "sudokuno-state.backup.json"
    }

    private val file get() = File(directory, STATE_FILE)
    private val backup get() = File(directory, BACKUP_FILE)

    /**
     * `Missing` : le fichier n'existe pas. `Unreadable` : lu, mais son contenu est abîmé. `Unavailable` : il existe et ne peut
     * pas être lu pour l'instant (erreur d'entrée-sortie, droits…) ; le traiter comme absent ferait écraser la sauvegarde.
     */
    private sealed interface Loaded {
        data object Missing : Loaded
        data object Unavailable : Loaded
        data object Unreadable : Loaded
        data class Ok(val state: PersistedState) : Loaded
    }

    private fun read(f: File, decode: (String) -> PersistedState): Loaded {
        // `notExists` et pas `!exists()` : si le dossier ne peut pas être consulté, on ne sait pas, donc pas « absent ».
        if (Files.notExists(f.toPath())) return Loaded.Missing
        val text = try { f.readText() } catch (_: IOException) { return Loaded.Unavailable } catch (_: SecurityException) { return Loaded.Unavailable }
        return runCatching { decode(text) }.getOrNull()?.let { Loaded.Ok(it) } ?: Loaded.Unreadable
    }

    /** Met de côté un fichier illisible sous un nom libre (`sudokuno-state.damaged-AAAAMMJJ-HHMMSS.json`). Renvoie ce nom. */
    private fun setAside(f: File): String {
        val stamp = SimpleDateFormat("yyyyMMdd-HHmmss", Locale.US).apply { timeZone = TimeZone.getTimeZone("UTC") }.format(Date())
        for (n in 1..50) {
            val name = "sudokuno-state.damaged-$stamp" + (if (n == 1) "" else "-$n") + ".json"
            val target = File(directory, name)
            if (target.exists()) continue
            if (runCatching { Files.move(f.toPath(), target.toPath()) }.isSuccess) return name
        }
        return f.name
    }

    /** Chargement : le fichier principal, sinon la copie de secours. Rien n'est perdu sans prévenir le joueur. */
    fun load(decode: (String) -> PersistedState): Pair<PersistedState?, StorageNotice?> =
        when (val main = read(file, decode)) {
            is Loaded.Ok -> main.state to null
            Loaded.Unavailable -> null to StorageNotice.Unavailable
            // Arrêt entre les deux renommages de `write` : la copie de secours est le dernier état.
            Loaded.Missing -> when (val b = read(backup, decode)) {
                is Loaded.Ok -> b.state to null
                Loaded.Unavailable -> null to StorageNotice.Unavailable
                Loaded.Unreadable -> null to StorageNotice.Unreadable(setAside(backup))
                Loaded.Missing -> null to null // premier lancement
            }
            // La copie de secours est lue avant de déplacer quoi que ce soit.
            Loaded.Unreadable -> when (val b = read(backup, decode)) {
                Loaded.Unavailable -> null to StorageNotice.Unavailable
                is Loaded.Ok -> { setAside(file); b.state to StorageNotice.RestoredFromBackup }
                Loaded.Unreadable -> { val kept = setAside(file); setAside(backup); null to StorageNotice.Unreadable(kept) }
                Loaded.Missing -> null to StorageNotice.Unreadable(setAside(file))
            }
        }

    /**
     * Écriture complète dans un fichier temporaire, puis rotation : l'état précédent (lisible, puisqu'il a été chargé
     * ou écrit par l'app) devient la copie de secours, et le nouveau prend sa place.
     */
    fun write(text: String) {
        val fresh = File(directory, "$STATE_FILE.new")
        val written = runCatching {
            FileOutputStream(fresh).use { out ->
                out.write(text.toByteArray(Charsets.UTF_8))
                out.fd.sync()
            }
        }.isSuccess
        if (!written) return
        if (file.exists()) move(file, backup)
        move(fresh, file)
    }

    private fun move(from: File, to: File) {
        runCatching { Files.move(from.toPath(), to.toPath(), StandardCopyOption.ATOMIC_MOVE) }
            .recoverCatching { Files.move(from.toPath(), to.toPath(), StandardCopyOption.REPLACE_EXISTING) }
    }
}

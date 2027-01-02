package com.alexafer.sudokuno

import com.alexafer.sudokuno.kit.Level
import com.alexafer.sudokuno.kit.PuzzleCode
import com.alexafer.sudokuno.model.Challenge
import com.alexafer.sudokuno.model.PersistedState
import com.alexafer.sudokuno.model.StateStore
import com.alexafer.sudokuno.model.StorageNotice
import kotlinx.coroutines.runBlocking
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.put
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * Point 5 : un fichier d'état illisible n'est jamais écrasé en silence (PersistenceTests.swift).
 * `state-1.0.16-android.json` : fichier réel écrit par la 1.0.16 Android (APK debug construit depuis HEAD, sur émulateur) :
 * série de 12 jours, statistiques, une grille partagée Moyen en cours avec défi, notes et journal de coups.
 */
class PersistenceTest {
    private val dir = TestSupport.tempDir("persistence")
    private val main = File(dir, StateStore.STATE_FILE)
    private val backup = File(dir, StateStore.BACKUP_FILE)
    private val real = TestSupport.resource("state-1.0.16-android.json")
    private val savedCode = "SKN1-M-0000-0003-NQK8-NE"
    private val json = Json { ignoreUnknownKeys = true; encodeDefaults = true; allowStructuredMapKeys = true }

    private fun files() = dir.list()!!.sorted()

    @Test fun realStateFrom1016Loads() = runBlocking {
        main.writeText(real)
        val model = TestSupport.model(dir)
        assertNull(model.storageNotice)
        assertEquals(12, model.state.streak.longest)
        assertEquals(12, model.state.stats[Level.MOYEN.ordinal]?.started)
        val saved = model.state.saved[savedCode]!!
        assertNull(saved.challenge)
        assertNull("partie d'avant la règle : déjà comptée", saved.startPending)
        // Reprise de la partie par un lien sans défi : rien ne change, ni compté une seconde fois.
        val s = model.sharedGame(PuzzleCode.parse(savedCode)!!, null)
        assertEquals(Challenge(300, 1), s.challenge)
        assertEquals(45, s.elapsed)
        assertEquals(65, s.notes[0])
        assertEquals(saved.values, s.values.toList())
        model.save(s)
        assertEquals(12, model.state.stats[Level.MOYEN.ordinal]?.started)
    }

    /** L'état écrit par cette version ne contient que les clés connues de la 1.0.16, plus des champs facultatifs. */
    @Test fun newFileStaysReadableBy1016() = runBlocking {
        main.writeText(real)
        val model = TestSupport.model(dir)
        model.sharedGame(PuzzleCode.Daily(model.today.adding(-model.today.weekday)), Challenge(402, 1)).also { model.save(it) }
        val written = Json.parseToJsonElement(main.readText()).jsonObject
        val old = Json.parseToJsonElement(real).jsonObject
        assertEquals(old.keys + "unrankedCodes" + "givenPuzzles", written.keys)
        val oldGame = old["saved"]!!.jsonObject[savedCode]!!.jsonObject.keys
        for ((_, game) in written["saved"]!!.jsonObject) {
            val extra = game.jsonObject.keys - oldGame
            assertTrue("$extra", extra.all { it == "challenge" || it == "startPending" || it == "mistakeCells" || it == "rating" })
        }
        // La 1.0.16 lit avec ignoreUnknownKeys = true (AppModel.kt de la 1.0.16) : la lecture d'un état complet passe.
        assertEquals(model.state.saved.keys, json.decodeFromString(PersistedState.serializer(), main.readText()).saved.keys)
    }

    /** Champs inconnus (version plus récente) et champs facultatifs absents (version plus ancienne) : rien ne casse. */
    @Test fun unknownAndMissingFieldsDecode() {
        val root = Json.parseToJsonElement(real).jsonObject
        val game = root["saved"]!!.jsonObject[savedCode]!!.jsonObject
        val newGame = JsonObject(game - "moves" - "strict" + ("autreChampFutur" to kotlinx.serialization.json.JsonPrimitive(true))
            + ("challenge" to buildJsonObject { put("seconds", 402); put("hints", 1) }))
        val newRoot = JsonObject(root - "scoredCodes" - "receivedGrids" + ("champFutur" to buildJsonObject { put("a", 1) })
            + ("saved" to JsonObject(mapOf(savedCode to newGame))))
        main.writeText(newRoot.toString())
        val model = TestSupport.model(dir)
        assertNull(model.storageNotice)
        val g = model.state.saved[savedCode]!!
        assertNull(g.moves)
        assertEquals(Challenge(402, 1), g.challenge)
        assertEquals(12, model.state.stats[Level.MOYEN.ordinal]?.started)
    }

    /** Reproduction de l'audit : fichier tronqué à 300 octets, sans copie de secours. */
    @Test fun truncatedFileIsKeptAndPlayerIsTold() {
        val truncated = real.toByteArray().copyOf(300)
        main.writeBytes(truncated)
        val model = TestSupport.model(dir)
        val notice = model.storageNotice as StorageNotice.Unreadable
        assertTrue(notice.keptAs, notice.keptAs.startsWith("sudokuno-state.damaged-") && notice.keptAs.endsWith(".json"))
        assertArrayEquals("fichier abîmé gardé tel quel", truncated, File(dir, notice.keptAs).readBytes())
        assertTrue(model.state.saved.isEmpty())

        // L'app continue : plusieurs sauvegardes n'écrasent jamais le fichier mis de côté.
        model.recordCreated(PuzzleCode.parse("SKN1-D-0000-0003-NQK8-NN")!!)
        model.persist()
        model.persist()
        assertArrayEquals(truncated, File(dir, notice.keptAs).readBytes())
        assertTrue(files().contains(StateStore.STATE_FILE))
        assertTrue(files().contains(StateStore.BACKUP_FILE))

        // Relance : plus de message (prévenu une seule fois).
        assertNull(TestSupport.model(dir).storageNotice)
    }

    /** Fichier principal illisible, copie de secours lisible : on reprend la copie et on le dit. */
    @Test fun backupIsUsedWhenMainIsUnreadable() {
        backup.writeText(real)
        main.writeBytes(real.toByteArray().copyOf(300))
        val model = TestSupport.model(dir)
        assertEquals(StorageNotice.RestoredFromBackup, model.storageNotice)
        assertEquals(1, model.state.saved.size)
        assertTrue(files().any { it.startsWith("sudokuno-state.damaged-") })
    }

    /** Les deux fichiers illisibles : aucun n'est supprimé, les deux sont mis de côté sous des noms différents. */
    @Test fun bothUnreadableAreKept() {
        backup.writeText("{")
        main.writeBytes(real.toByteArray().copyOf(300))
        val model = TestSupport.model(dir)
        assertTrue(model.storageNotice is StorageNotice.Unreadable)
        assertEquals(2, files().count { it.startsWith("sudokuno-state.damaged-") })
    }

    /** Rotation : après une sauvegarde, la copie de secours est l'état précédent, lisible. */
    @Test fun persistRotatesTheBackup() {
        main.writeText(real)
        val model = TestSupport.model(dir)
        model.recordCreated(PuzzleCode.parse("SKN1-D-0000-0003-NQK8-NN")!!)
        val previous = json.decodeFromString(PersistedState.serializer(), backup.readText())
        assertTrue("la copie est l'état d'avant", previous.created.isEmpty())
        val current = json.decodeFromString(PersistedState.serializer(), main.readText())
        assertEquals(1, current.created.size)
        assertFalse(files().any { it.endsWith(".new") })

        // Arrêt entre les deux renommages : seul le fichier de secours existe, il est repris sans message.
        main.delete()
        val restarted = TestSupport.model(dir)
        assertNull(restarted.storageNotice)
        assertEquals(1, restarted.state.saved.size)
    }
}

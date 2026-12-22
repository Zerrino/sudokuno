package com.alexafer.sudokuno

import android.content.Context
import android.content.ContextWrapper
import android.content.SharedPreferences
import com.alexafer.sudokuno.i18n.AppLanguage
import com.alexafer.sudokuno.i18n.L10n
import com.alexafer.sudokuno.model.AppModel
import com.alexafer.sudokuno.model.DebugOptions
import com.alexafer.sudokuno.model.Settings
import kotlinx.coroutines.CoroutineDispatcher
import kotlinx.coroutines.Dispatchers
import java.io.File
import java.nio.file.Files

/** Préférences en mémoire (les tests JVM n'ont pas de SharedPreferences Android). */
class FakePrefs : SharedPreferences {
    val map = HashMap<String, Any?>()
    @Suppress("UNCHECKED_CAST")
    override fun getAll(): MutableMap<String, *> = map
    override fun getString(key: String, defValue: String?) = map[key] as? String ?: defValue
    @Suppress("UNCHECKED_CAST")
    override fun getStringSet(key: String, defValues: MutableSet<String>?) = map[key] as? MutableSet<String> ?: defValues
    override fun getInt(key: String, defValue: Int) = map[key] as? Int ?: defValue
    override fun getLong(key: String, defValue: Long) = map[key] as? Long ?: defValue
    override fun getFloat(key: String, defValue: Float) = map[key] as? Float ?: defValue
    override fun getBoolean(key: String, defValue: Boolean) = map[key] as? Boolean ?: defValue
    override fun contains(key: String) = map.containsKey(key)
    override fun registerOnSharedPreferenceChangeListener(l: SharedPreferences.OnSharedPreferenceChangeListener?) {}
    override fun unregisterOnSharedPreferenceChangeListener(l: SharedPreferences.OnSharedPreferenceChangeListener?) {}
    override fun edit(): SharedPreferences.Editor = object : SharedPreferences.Editor {
        override fun putString(key: String, value: String?) = apply { map[key] = value }
        override fun putStringSet(key: String, values: MutableSet<String>?) = apply { map[key] = values }
        override fun putInt(key: String, value: Int) = apply { map[key] = value }
        override fun putLong(key: String, value: Long) = apply { map[key] = value }
        override fun putFloat(key: String, value: Float) = apply { map[key] = value }
        override fun putBoolean(key: String, value: Boolean) = apply { map[key] = value }
        override fun remove(key: String) = apply { map.remove(key) }
        override fun clear() = apply { map.clear() }
        override fun commit() = true
        override fun apply() {}
    }
}

/** Contexte minimal : un dossier de fichiers et des préférences en mémoire. */
class TestContext(private val dir: File) : ContextWrapper(null) {
    private val prefs = HashMap<String, FakePrefs>()
    override fun getFilesDir(): File = dir
    override fun getApplicationContext(): Context = this
    override fun getPackageName(): String = "com.alexafer.sudokuno"
    override fun getSharedPreferences(name: String, mode: Int): SharedPreferences = prefs.getOrPut(name) { FakePrefs() }
}

object TestSupport {
    fun tempDir(prefix: String): File = Files.createTempDirectory(prefix).toFile()

    fun settings(context: Context) = Settings(context).apply { hardMode = false; hintsEnabled = true }

    fun model(dir: File, settings: Settings = settings(TestContext(dir)), dispatcher: CoroutineDispatcher = Dispatchers.Main): AppModel =
        AppModel(TestContext(dir), settings, DebugOptions(noGameServices = true), dispatcher).also { it.gameServices.enabled = false }

    /** Traductions de l'app (fichier i18n.json, voir build.gradle.kts). */
    fun loadTranslations(language: AppLanguage = AppLanguage.FR) {
        L10n.loadJson(File(System.getProperty("i18nJson") ?: "src/main/assets/i18n.json").readText())
        L10n.apply(language)
    }

    /** Ressource de test (src/test/resources). */
    fun resource(name: String): String = TestSupport::class.java.classLoader!!.getResource(name)!!.readText()
}

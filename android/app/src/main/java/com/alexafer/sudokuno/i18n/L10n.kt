package com.alexafer.sudokuno.i18n

import android.content.Context
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.jsonObject
import java.util.Locale

/** Langues proposées dans les réglages (mêmes que sur iOS). */
enum class AppLanguage(val code: String) {
    SYSTEM("system"), FR("fr"), EN("en"), NL("nl"), PT("pt-PT"), ZH("zh-Hans");

    val nativeName: String
        get() = when (this) {
            SYSTEM -> L("Langue de l'appareil")
            FR -> "Français"
            EN -> "English"
            NL -> "Nederlands"
            PT -> "Português"
            ZH -> "简体中文"
        }

    companion object {
        fun fromCode(code: String?) = entries.firstOrNull { it.code == code } ?: SYSTEM
    }
}

/**
 * Traductions partagées avec iOS : la clé est le texte français (comme la fonction L en Swift),
 * les valeurs viennent de assets/i18n.json, généré par tools/translations.py.
 */
object L10n {
    private var tables: Map<String, JsonObject> = emptyMap()
    /** Langue utilisée avant [apply] et en repli d'un texte absent de la langue choisie. */
    const val DEFAULT_CODE = "en"

    var code: String = DEFAULT_CODE
        private set
    var locale: Locale = Locale.forLanguageTag(DEFAULT_CODE)
        private set

    fun load(context: Context) {
        if (tables.isNotEmpty()) return
        loadJson(context.assets.open("i18n.json").bufferedReader().use { it.readText() })
    }

    /** Lit les tables de traduction (contenu de i18n.json) ; utilisé aussi par les tests JVM. */
    fun loadJson(text: String) {
        tables = Json.parseToJsonElement(text).jsonObject.mapValues { it.value.jsonObject }
    }

    fun apply(language: AppLanguage) {
        code = if (language == AppLanguage.SYSTEM) resolveSystem(systemLanguages()) else language.code
        locale = Locale.forLanguageTag(code)
    }

    private fun systemLanguages(): List<String> {
        val list = android.os.LocaleList.getDefault()
        return (0 until list.size()).map { list[it].language }
    }

    /** Première langue gérée parmi les langues préférées du téléphone ; sinon l'anglais. */
    fun resolveSystem(languages: List<String>): String =
        languages.firstNotNullOfOrNull { supported(it) } ?: DEFAULT_CODE

    fun supported(language: String): String? = when (language) {
        "fr" -> "fr"
        "en" -> "en"
        "nl" -> "nl"
        "pt" -> "pt-PT"
        "zh" -> "zh-Hans"
        else -> null
    }

    /** Règle de pluriel de [lang] : français 0 et 1 au singulier ; anglais, néerlandais, portugais 1 ; chinois aucun. */
    private fun pluralCategory(lang: String, n: Long): String = when (lang) {
        "fr" -> if (n == 0L || n == 1L) "one" else "other"
        "zh-Hans" -> "other"
        else -> if (n == 1L) "one" else "other"
    }

    private val formatRegex = Regex("%(\\d+\\$)?(0?\\d*)lld")
    private val objectRegex = Regex("%(\\d+\\$)?@")

    /** Formats Apple → Java, comme dans tools/translations.py. */
    fun toJava(key: String): String = key
        .replace(formatRegex) { "%" + it.groupValues[1] + it.groupValues[2] + "d" }
        .replace(objectRegex) { "%" + it.groupValues[1] + "s" }

    fun lookup(key: String, count: Long?): String {
        val jkey = toJava(key)
        // Langue choisie, puis anglais, puis la clé française ; le pluriel suit la langue du texte trouvé.
        // En français, pas de repli anglais : la clé est déjà le texte (la table « fr » ne contient que les pluriels).
        val order = if (code == "fr") listOf("fr") else listOf(code, DEFAULT_CODE, "fr")
        val (lang, entry) = order.firstNotNullOfOrNull { lang ->
            tables[lang]?.get(jkey)?.let { lang to it }
        } ?: (code to null)
        return when (entry) {
            is JsonPrimitive -> entry.content
            is JsonObject -> {
                val cat = if (count != null) pluralCategory(lang, count) else "other"
                ((entry[cat] ?: entry["other"]) as? JsonPrimitive)?.content ?: jkey
            }
            else -> jkey
        }
    }
}

/** Texte traduit. */
fun L(key: String): String = L10n.lookup(key, null)

/** Texte traduit avec paramètres ; le premier entier choisit la forme du pluriel. */
fun L(key: String, vararg args: Any): String {
    val count = args.firstOrNull { it is Int || it is Long }?.let { (it as Number).toLong() }
    return String.format(L10n.locale, L10n.lookup(key, count), *args)
}

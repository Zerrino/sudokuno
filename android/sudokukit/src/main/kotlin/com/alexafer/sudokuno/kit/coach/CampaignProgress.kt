package com.alexafer.sudokuno.kit.coach

import kotlinx.serialization.KSerializer
import kotlinx.serialization.Serializable
import kotlinx.serialization.SerializationException
import kotlinx.serialization.descriptors.SerialDescriptor
import kotlinx.serialization.encoding.Decoder
import kotlinx.serialization.encoding.Encoder
import kotlinx.serialization.json.JsonArray
import kotlinx.serialization.json.JsonDecoder
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import java.math.BigDecimal

/**
 * La progression dans la campagne. À enregistrer dans un champ facultatif de la sauvegarde.
 *
 * On garde des ensembles d'identifiants, jamais des compteurs : fusionner deux sauvegardes est une simple réunion, et rien ne se perd
 * ni ne compte deux fois. Les clés sont des textes : une technique ou un chapitre inconnu de cette version reste dans le fichier.
 *
 * Traduction de CampaignProgress.swift, qui est une valeur : ici, chaque changement remplace les collections sans jamais les modifier.
 * Donner une `copy()` au tirage fait hors du fil de l'écran. Ce n'est pas un état observé par Compose.
 */
@Serializable(with = CampaignProgressSerializer::class)
class CampaignProgress internal constructor(
    lessons: Set<String>, guided: Map<String, Set<String>>, solo: Map<String, Set<String>>, mixed: Map<String, Set<String>>,
    grids: Map<String, Set<String>>, seen: Map<String, Long>,
) {
    constructor() : this(emptySet(), emptyMap(), emptyMap(), emptyMap(), emptyMap(), emptyMap())

    /** Leçons lues (`Tactic.id`). */
    var lessons: Set<String> = lessons
        private set

    /** Exercices réussis sans aide : par technique, puis par chapitre pour les mélanges et les grilles. */
    var guided: Map<String, Set<String>> = guided
        private set
    var solo: Map<String, Set<String>> = solo
        private set
    var mixed: Map<String, Set<String>> = mixed
        private set
    var grids: Map<String, Set<String>> = grids
        private set

    /** Combien de fois chaque exercice ou grille a été montré. 64 bits, comme en Swift : un fichier abîmé se relit pareil. */
    var seen: Map<String, Long> = seen
        private set

    fun copy(): CampaignProgress = CampaignProgress(lessons, guided, solo, mixed, grids, seen)

    override fun equals(other: Any?): Boolean =
        other is CampaignProgress && lessons == other.lessons && guided == other.guided && solo == other.solo && mixed == other.mixed &&
            grids == other.grids && seen == other.seen

    override fun hashCode(): Int = listOf(lessons, guided, solo, mixed, grids, seen).hashCode()

    // --- Ce que fait le joueur ---

    fun readLesson(t: Tactic) { lessons = lessons + t.id }

    /** Dès que l'exercice est à l'écran, même s'il est abandonné ensuite. */
    fun begin(e: CampaignExercise) = show(e.id)
    fun begin(g: CampaignGrid) = show(g.id)
    private fun show(id: String) { seen = seen + (id to minOf(seen[id] ?: 0L, 999L) + 1) }

    /** Exercice réussi (`CampaignJudgement.Verdict.succeeds`). Avec une aide, il ne compte pas : en donner un autre. Rend `true` s'il compte. */
    fun finish(e: CampaignExercise, aided: Boolean): Boolean {
        if (aided) return false
        when (e.role) {
            CampaignExercise.Role.GUIDED -> guided = guided.adding(e.tactic.id, e.id)
            CampaignExercise.Role.SOLO -> solo = solo.adding(e.tactic.id, e.id)
            CampaignExercise.Role.MIXED -> mixed = mixed.adding(e.chapter.id, e.id)
        }
        return true
    }

    fun finish(g: CampaignGrid) { grids = grids.adding(g.chapter.id, g.id) }

    private fun Map<String, Set<String>>.adding(key: String, id: String) = this + (key to this[key].orEmpty() + id)

    // --- Où il en est ---

    internal fun solved(t: Tactic): Set<String> = guided[t.id].orEmpty() + solo[t.id].orEmpty()

    fun guidedDone(t: Tactic): Int = minOf(guided[t.id]?.size ?: 0, Campaign.chapter(of = t)?.guidedCount ?: 0)
    fun soloDone(t: Tactic): Int = minOf(solo[t.id]?.size ?: 0, Campaign.chapter(of = t)?.soloCount ?: 0)
    fun mixedDone(c: Campaign.Chapter): Int = minOf(mixed[c.id]?.size ?: 0, c.mixedCount)
    fun gridsDone(c: Campaign.Chapter): Int = minOf(grids[c.id]?.size ?: 0, c.gridCount)

    /** Technique acquise : ses exercices guidés et seul sont réussis sans aide. */
    fun isAcquired(t: Tactic): Boolean {
        val c = Campaign.chapter(of = t) ?: return false
        return guidedDone(t) >= c.guidedCount && soloDone(t) >= c.soloCount
    }

    enum class Stage { LESSON, GUIDED, SOLO, ACQUIRED }

    /** Ce qui vient ensuite pour cette technique. */
    fun stage(t: Tactic): Stage = when {
        isAcquired(t) -> Stage.ACQUIRED
        t.id !in lessons && guidedDone(t) + soloDone(t) == 0 -> Stage.LESSON
        guidedDone(t) < (Campaign.chapter(of = t)?.guidedCount ?: 0) -> Stage.GUIDED
        else -> Stage.SOLO
    }

    fun isFinished(c: Campaign.Chapter): Boolean = c.tactics.all(::isAcquired) && mixedDone(c) >= c.mixedCount && gridsDone(c) >= c.gridCount

    /**
     * Maître et le premier chapitre sont toujours ouverts. Les autres s'ouvrent quand le précédent est fini, ou dès que ses exercices
     * mélangés sont réussis, sans être passé par ses leçons (« Je connais déjà »).
     */
    fun isOpen(c: Campaign.Chapter): Boolean {
        val previous = c.previous ?: return true
        return isFinished(previous) || (isOpen(previous) && mixedDone(previous) >= previous.mixedCount)
    }

    // --- Sauvegarde ---

    /** Réunit deux sauvegardes. L'ordre ne compte pas, et fusionner deux fois ne change rien. */
    fun merged(with: CampaignProgress): CampaignProgress = CampaignProgress(
        lessons + with.lessons,
        merge(guided, with.guided) { a, b -> a + b },
        merge(solo, with.solo) { a, b -> a + b },
        merge(mixed, with.mixed) { a, b -> a + b },
        merge(grids, with.grids) { a, b -> a + b },
        merge(seen, with.seen, ::maxOf),
    )

    private fun <V : Any> merge(a: Map<String, V>, b: Map<String, V>, both: (V, V) -> V): Map<String, V> =
        a + b.mapValues { (k, v) -> a[k]?.let { both(it, v) } ?: v }
}

/**
 * Même JSON qu'en Swift, clés et listes triées : la même progression donne toujours le même fichier, sur les deux plateformes.
 * Un champ absent, inconnu ou illisible n'empêche jamais de lire les autres.
 */
internal object CampaignProgressSerializer : KSerializer<CampaignProgress> {
    override val descriptor: SerialDescriptor = SerialDescriptor("com.alexafer.sudokuno.kit.coach.CampaignProgress", JsonObject.serializer().descriptor)

    override fun deserialize(decoder: Decoder): CampaignProgress {
        val json = decoder as? JsonDecoder ?: throw SerializationException("La progression ne se lit qu'en JSON")
        val fields = json.decodeJsonElement() as? JsonObject ?: return CampaignProgress()
        fun sets(name: String): Map<String, Set<String>> = map(fields[name], ::texts)
        return CampaignProgress(
            texts(fields["lessons"]) ?: emptySet(), sets("guided"), sets("solo"), sets("mixed"), sets("grids"),
            map(fields["seen"], ::integer).filterValues { it > 0 },
        )
    }

    override fun serialize(encoder: Encoder, value: CampaignProgress) {
        fun list(ids: Set<String>) = JsonArray(ids.sorted().map { JsonPrimitive(it) })
        fun sets(m: Map<String, Set<String>>) = JsonObject(m.toSortedMap().mapValues { list(it.value) })
        val fields = linkedMapOf(
            "grids" to sets(value.grids), "guided" to sets(value.guided), "lessons" to list(value.lessons), "mixed" to sets(value.mixed),
            "seen" to JsonObject(value.seen.toSortedMap().mapValues { JsonPrimitive(it.value) }), "solo" to sets(value.solo),
        )
        encoder.encodeSerializableValue(JsonObject.serializer(), JsonObject(fields))
    }

    /** Une seule valeur illisible, et tout le champ est vide : comme `try? decodeIfPresent` en Swift. */
    private fun <V : Any> map(e: JsonElement?, read: (JsonElement) -> V?): Map<String, V> {
        val out = LinkedHashMap<String, V>()
        for ((k, v) in e as? JsonObject ?: return out) out[k] = read(v) ?: return emptyMap()
        return out
    }

    private fun texts(e: JsonElement?): Set<String>? {
        val out = LinkedHashSet<String>()
        for (v in e as? JsonArray ?: return null) out.add((v as? JsonPrimitive)?.takeIf { it.isString }?.content ?: return null)
        return out
    }

    private val number = Regex("-?(0|[1-9][0-9]*)(\\.[0-9]+)?([eE][+-]?[0-9]+)?")

    /** Un entier de 64 bits, comme le lit Swift : `3`, mais aussi `3.0` ou `3e2`. */
    private fun integer(e: JsonElement): Long? {
        val text = (e as? JsonPrimitive)?.takeIf { !it.isString }?.content ?: return null
        if (!number.matches(text)) return null
        text.toLongOrNull()?.let { return it }
        val d = text.toDouble()
        if (d % 1.0 != 0.0 || d < -TWO_63 || d >= TWO_63) return null
        // Au-delà de 2^53, un `Double` n'est plus exact.
        return if (d > -TWO_53 && d < TWO_53) d.toLong() else runCatching { BigDecimal(text).longValueExact() }.getOrNull()
    }

    private const val TWO_53 = 9007199254740992.0
    private const val TWO_63 = 9223372036854775808.0
}

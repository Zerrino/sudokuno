package com.alexafer.sudokuno.kit

import com.alexafer.sudokuno.kit.coach.PuzzleRating
import com.alexafer.sudokuno.kit.coach.PuzzleVariant
import java.io.ByteArrayOutputStream

/** Une grille préparée et sa note en dixièmes (34 = « 3,4 »). */
data class RatedGrid(val givens: Grid, val tenths: Int)

/**
 * Un fichier de grilles préparées à l'avance (`tools/coach/niveaux`), le même pour iOS et Android.
 * Traduction de `PuzzleFile` (PuzzleBank.swift), à garder identique.
 *
 * Format 1, entiers en gros-boutiste :
 * - 4 octets `SKNB`, puis 1 octet chacun : format, édition, `PuzzleRating.VERSION` de la fabrication, nombre de sections ;
 * - par section : 1 octet de niveau (1 à 6 ; 0 = niveaux mélangés), 2 octets de nombre de grilles ;
 * - toutes les grilles, section après section : 1 octet de note (en dixièmes), puis les mêmes bits qu'un code `SKN1-C-…`
 *   (81 bits de présence, 4 bits par chiffre donné), complétés par des zéros jusqu'à l'octet ;
 * - 4 octets : somme FNV-1a 32 bits de tout ce qui précède.
 *
 * La solution n'y est pas : elle se recalcule. Les grilles ne sont décodées qu'à la demande.
 */
class PuzzleFile private constructor(internal val bytes: ByteArray, val sections: List<Section>) {
    /** `starts` : place de chaque grille dans `bytes`. Ne pas modifier. */
    class Section(val level: Int, val starts: IntArray)

    val edition: Int get() = bytes.u8(5)
    val ratingVersion: Int get() = bytes.u8(6)

    fun puzzle(start: Int): RatedGrid {
        fun bit(k: Int): Int = (bytes.u8(start + 1 + k / 8) shr (7 - k % 8)) and 1
        val grid = Grid()
        var pos = 81
        for (c in 0 until 81) if (bit(c) == 1) {
            grid[c] = ((bit(pos) shl 3) or (bit(pos + 1) shl 2) or (bit(pos + 2) shl 1) or bit(pos + 3)) + 1
            pos += 4
        }
        return RatedGrid(grid, bytes.u8(start))
    }

    companion object {
        private val MAGIC = "SKNB".toByteArray(Charsets.US_ASCII)
        private const val FORMAT = 1

        private fun ByteArray.u8(i: Int): Int = this[i].toInt() and 0xFF

        /** `null` : fichier abîmé, ou d'un format inconnu. */
        fun parse(bytes: ByteArray): PuzzleFile? {
            if (bytes.size < 12 || MAGIC.indices.any { bytes[it] != MAGIC[it] } || bytes.u8(4) != FORMAT) return null
            val end = bytes.size - 4
            val sum = (end until bytes.size).fold(0) { s, i -> (s shl 8) or bytes.u8(i) }
            if (checksum(bytes, end) != sum) return null
            val count = bytes.u8(7)
            var pos = 8 + 3 * count
            if (pos > end) return null
            val sections = ArrayList<Section>()
            for (k in 0 until count) {
                val h = 8 + 3 * k
                val starts = IntArray((bytes.u8(h + 1) shl 8) or bytes.u8(h + 2))
                for (i in starts.indices) {
                    if (pos + 12 > end) return null
                    starts[i] = pos
                    // Les 81 premiers bits disent combien de chiffres suivent.
                    val clues = (pos + 1 until pos + 11).sumOf { popcount(bytes.u8(it)) } + (bytes.u8(pos + 11) shr 7)
                    pos += 1 + (81 + 4 * clues + 7) / 8
                }
                sections.add(Section(bytes.u8(h), starts))
            }
            return if (pos == end) PuzzleFile(bytes, sections) else null
        }

        /** Écriture, pour les tests : les fichiers livrés viennent de l'outil Swift. `sections` : niveau, grilles. */
        internal fun encode(edition: Int, sections: List<Pair<Int, List<RatedGrid>>>): ByteArray {
            val out = ByteArrayOutputStream()
            out.write(MAGIC)
            for (v in listOf(FORMAT, edition, PuzzleRating.VERSION, sections.size)) out.write(v)
            for ((level, puzzles) in sections) for (v in listOf(level, puzzles.size shr 8, puzzles.size and 255)) out.write(v)
            for (p in sections.flatMap { it.second }) {
                out.write(p.tenths)
                for (byte in PuzzleCode.bits(p.givens).chunked(8)) {
                    out.write((0 until 8).fold(0) { v, k -> (v shl 1) or (if (byte.getOrElse(k) { false }) 1 else 0) })
                }
            }
            return sealed(out.toByteArray())
        }

        /** `body`, puis sa somme de contrôle. */
        internal fun sealed(body: ByteArray): ByteArray {
            val sum = checksum(body)
            return body + ByteArray(4) { (sum ushr (24 - 8 * it)).toByte() }
        }

        /** FNV-1a 32 bits des `end` premiers octets. */
        internal fun checksum(bytes: ByteArray, end: Int = bytes.size): Int {
            var h = 0x811C9DC5.toInt()
            for (i in 0 until end) h = (h xor bytes.u8(i)) * 0x01000193
            return h
        }

        /** Un fichier livré dans le moteur. Son absence est une erreur de fabrication de l'app, pas un cas à gérer. */
        internal fun bundled(name: String): PuzzleFile =
            PuzzleFile::class.java.getResourceAsStream("/$name.bin")?.use { parse(it.readBytes()) }
                ?: error("Ressource $name.bin absente ou abîmée")
    }
}

/**
 * Les grilles des niveaux 1 à 5, préparées et vérifiées à l'avance. Légende n'y est pas : voir `Legends`.
 * Rien ici n'appelle le générateur figé. Mêmes tirages qu'en Swift, vérifiés par `tools/puzzle-bank-corpus.txt`.
 */
class PuzzleBank internal constructor(internal val file: PuzzleFile) {

    /** Une nouvelle partie. */
    class Draw(
        /** À ajouter aux identifiants déjà donnés, dès que la partie commence. */
        val id: Int,
        val puzzle: Puzzle,
        /**
         * Toutes les grilles du niveau avaient été données : on recommence. Retirer d'abord les identifiants de ce niveau
         * (`PuzzleBank.level`), puis ajouter `id`.
         */
        val restarted: Boolean,
    )

    fun count(level: Level): Int = section(level)?.starts?.size ?: 0

    /**
     * Tire une grille du niveau parmi celles qui ne sont pas dans `given`, et la présente autrement (`PuzzleVariant`).
     * Même graine et même ensemble : même grille, sur iOS comme sur Android. `null` : Légende.
     */
    fun draw(level: Level, given: Set<Int>, seed: ULong): Draw? {
        val starts = section(level)?.starts ?: return null
        if (starts.isEmpty()) return null
        val free = starts.indices.filter { id(level, it) !in given }
        val rng = SeededRandom(seed)
        val rank = if (free.isEmpty()) rng.nextBelow(starts.size) else free[rng.nextBelow(free.size)]
        val base = file.puzzle(starts[rank])
        val givens = PuzzleVariant(rng).apply(base.givens)
        val puzzle = Puzzle(PuzzleCode.Bank(givens, base.tenths), level, givens, Solver.solve(givens)!!)
        return Draw(id(level, rank), puzzle, restarted = free.isEmpty())
    }

    /** Édition, niveau, rang. Une grille garde son identifiant tant que l'édition du fichier ne change pas. */
    internal fun id(level: Level, rank: Int): Int = file.edition * 100_000 + (level.ordinal + 1) * 10_000 + rank

    private fun section(level: Level): PuzzleFile.Section? = file.sections.firstOrNull { it.level == level.ordinal + 1 }

    companion object {
        /** Lue au premier usage. À appeler hors du thread principal. */
        val shared: PuzzleBank by lazy { PuzzleBank(PuzzleFile.bundled("puzzle-bank")) }

        /** Le niveau d'un identifiant, toutes éditions confondues. `null` : identifiant inconnu. */
        fun level(id: Int): Level? = if (id < 0) null else Level.fromOrdinal(id / 10_000 % 10 - 1)
    }
}

/**
 * La grille du jour, à partir d'une date de bascule : une liste FIGÉE de 216 semaines, du lundi au dimanche, aux niveaux de
 * `DailySchedule`, dont aucune grille n'est dans `PuzzleBank`. Ne jamais modifier `daily-puzzles.bin` une fois la date passée.
 */
object DailyList {
    /**
     * Premier jour de la liste. `null` : pas encore décidé, tout passe par le chemin d'origine (`DailySchedule.seed`).
     * Même valeur sur iOS et Android. Une fois publiée, ne plus jamais la changer.
     */
    val firstDay: DayStamp? = null

    internal val file: PuzzleFile by lazy { PuzzleFile.bundled("daily-puzzles") }

    /**
     * La grille de ce jour, ou `null` avant la bascule.
     *
     * La liste commence au lundi de la semaine de bascule : au moins 1 506 jours sans répétition, quel que soit le jour choisi.
     * Ensuite, elle recommence au début, chaque grille présentée autrement selon le jour (`PuzzleVariant`) : même note, même
     * niveau pour ce jour de la semaine, et la règle ne s'arrête jamais.
     */
    internal fun puzzle(day: DayStamp, firstDay: DayStamp? = DailyList.firstDay): RatedGrid? {
        if (firstDay == null || day < firstDay) return null
        val starts = file.sections[0].starts
        val offset = day.dayNumber - (firstDay.dayNumber - firstDay.weekday)
        val base = file.puzzle(starts[offset % starts.size])
        if (offset < starts.size) return base
        return RatedGrid(PuzzleVariant(SeededRandom(DailySchedule.seed(day))).apply(base.givens), base.tenths)
    }
}

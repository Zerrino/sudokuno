package com.alexafer.sudokuno.kit

import com.alexafer.sudokuno.kit.coach.PuzzleRating
import java.time.LocalDate
import java.time.format.DateTimeFormatter

/** Un jour calendaire UTC (jours depuis le 1er janvier 1970). */
@kotlinx.serialization.Serializable
@JvmInline
value class DayStamp(val dayNumber: Int) : Comparable<DayStamp> {
    override fun compareTo(other: DayStamp) = dayNumber.compareTo(other.dayNumber)
    fun adding(days: Int) = DayStamp(dayNumber + days)

    val date: LocalDate get() = LocalDate.ofEpochDay(dayNumber.toLong())
    /** « 20261110 » */
    val key: String get() = date.format(DateTimeFormatter.BASIC_ISO_DATE)
    /** 0 = lundi … 6 = dimanche. */
    val weekday: Int get() = ((dayNumber + 3) % 7 + 7) % 7
    /** Début du jour suivant (minuit UTC), en millisecondes. */
    val nextStartMillis: Long get() = (dayNumber + 1).toLong() * 86_400_000L

    companion object {
        fun fromMillis(epochMillis: Long) = DayStamp(Math.floorDiv(epochMillis, 86_400_000L).toInt())
        fun today() = fromMillis(System.currentTimeMillis())
        fun of(year: Int, month: Int, day: Int): DayStamp? =
            runCatching { DayStamp(LocalDate.of(year, month, day).toEpochDay().toInt()) }.getOrNull()
    }
}

/** Le code d'une grille : le même code recrée la même grille, sur iOS comme sur Android. */
sealed interface PuzzleCode {
    data class LevelSeed(override val level: Level, val seed: ULong) : PuzzleCode
    data class Daily(val day: DayStamp) : PuzzleCode
    /** Grille créée par un joueur : le code contient la grille. */
    data class Custom(override val grid: Grid) : PuzzleCode
    /** Ancien code Diabolique (`SKN1-X-…`, générateur v1, sans chaînes), toujours rejoué à l'identique. */
    data class DiaboliqueV1(val seed: ULong) : PuzzleCode {
        override val level: Level get() = Level.DIABOLIQUE
    }
    /**
     * Grille de la banque (`SKN1-B-…`) : le code contient la grille et sa note, en dixièmes (10 à 59). La note d'un code reçu
     * n'est qu'une affirmation : `PuzzleFactory.make` la vérifie.
     */
    data class Bank(override val grid: Grid, val tenths: Int) : PuzzleCode {
        override val level: Level? get() = Level.fromOrdinal(tenths / 10 - 1)
    }

    val string: String
        get() = when (this) {
            is Daily -> "$PREFIX-J-${day.key}"
            is LevelSeed -> seedString(level.codeLetter, level, seed)
            is DiaboliqueV1 -> seedString('X', Level.DIABOLIQUE, seed)
            is Custom -> "$PREFIX-C-" + grouped(encodeCustom(grid))
            is Bank -> "$PREFIX-B-" + grouped(encodeBank(grid, tenths))
        }

    val level: Level? get() = null
    /**
     * La grille écrite dans le code (`C` ou `B`). Deux codes différents peuvent porter la même : pour savoir si une grille a
     * déjà été jouée, comparer les grilles, pas les codes.
     */
    val grid: Grid? get() = null
    val isDaily: Boolean get() = this is Daily

    companion object {
        const val GENERATOR_VERSION = 1
        const val PREFIX = "SKN1"
        val ALPHABET = "0123456789ABCDEFGHJKMNPQRSTVWXYZ".toList() // base 32 de Crockford

        private fun grouped(symbols: List<Char>): String = symbols.chunked(4).joinToString("-") { String(it.toCharArray()) }

        private fun seedString(letter: Char, level: Level, seed: ULong): String {
            val chars = CharArray(13)
            var v = seed
            for (k in 0 until 13) {
                chars[k] = ALPHABET[(v and 31uL).toInt()]
                v = v shr 5
            }
            chars.reverse()
            val symbols = chars.toList() + ALPHABET[checksum(level, chars.toList())]
            val s = String(symbols.toCharArray())
            return "$PREFIX-$letter-" + listOf(s.substring(0, 4), s.substring(4, 8), s.substring(8, 12), s.substring(12)).joinToString("-")
        }

        private fun fixAmbiguous(c: Char) = when (c) { 'O' -> '0'; 'I', 'L' -> '1'; else -> c }

        fun parse(raw: String): PuzzleCode? {
            val cleaned = raw.uppercase().filter { !it.isWhitespace() && it != '-' }
            if (!cleaned.startsWith(PREFIX)) return null
            var rest = cleaned.substring(PREFIX.length)
            val kind = rest.firstOrNull() ?: return null
            rest = rest.substring(1)

            if (kind == 'C') {
                return decodeCustom(rest.map(::fixAmbiguous))?.let { Custom(it) }
            }
            if (kind == 'B') {
                return decodeBank(rest.map(::fixAmbiguous))
            }
            if (kind == 'J') {
                if (rest.length != 8 || !rest.all(Char::isDigit)) return null
                val day = DayStamp.of(rest.substring(0, 4).toInt(), rest.substring(4, 6).toInt(), rest.substring(6, 8).toInt()) ?: return null
                // Pas de grille du jour avant 1970 : la graine est calculée sur un numéro de jour positif.
                if (day.dayNumber < 0) return null
                return Daily(day)
            }
            val legacy = kind == 'X'
            val level = if (legacy) Level.DIABOLIQUE else Level.fromCodeLetter(kind) ?: return null
            val symbols = rest.map(::fixAmbiguous)
            if (symbols.size != 14) return null
            var seed = 0uL
            for ((k, ch) in symbols.take(13).withIndex()) {
                val v = ALPHABET.indexOf(ch)
                if (v < 0) return null
                if (k == 0 && v > 15) return null
                seed = (seed shl 5) or v.toULong()
            }
            if (ALPHABET[checksum(level, symbols.take(13))] != symbols[13]) return null
            return if (legacy) DiaboliqueV1(seed) else LevelSeed(level, seed)
        }

        internal fun checksum(level: Level, symbols: List<Char>): Int {
            var sum = (level.ordinal + 1) * 7
            for ((k, ch) in symbols.withIndex()) sum += (k + 2) * maxOf(ALPHABET.indexOf(ch), 0)
            return sum % 31
        }

        // Format C : 81 bits de présence, puis 4 bits par chiffre (chiffre - 1), complétés jusqu'à un multiple de 5.
        internal fun encodeCustom(grid: Grid): List<Char> {
            val symbols = gridSymbols(grid)
            return symbols + ALPHABET[customChecksum(symbols)]
        }

        /** 81 bits de présence, puis 4 bits par chiffre donné : les bits d'une grille, dans les codes `C` et `B` et dans `PuzzleFile`. */
        internal fun bits(grid: Grid): MutableList<Boolean> {
            val bits = ArrayList<Boolean>()
            for (v in grid.cells) bits.add(v != 0)
            for (v in grid.cells) if (v != 0) {
                val x = v - 1
                for (k in 3 downTo 0) bits.add((x shr k) and 1 == 1)
            }
            return bits
        }

        private fun gridSymbols(grid: Grid): List<Char> {
            val bits = bits(grid)
            while (bits.size % 5 != 0) bits.add(false)
            val symbols = ArrayList<Char>()
            for (i in bits.indices step 5) {
                var v = 0
                for (k in 0 until 5) v = (v shl 1) or (if (bits[i + k]) 1 else 0)
                symbols.add(ALPHABET[v])
            }
            return symbols
        }

        internal fun decodeCustom(raw: List<Char>): Grid? {
            if (raw.size < 18) return null
            val check = raw.last()
            val symbols = raw.dropLast(1)
            if (ALPHABET[customChecksum(symbols)] != check) return null
            return gridFrom(symbols)
        }

        private fun gridFrom(symbols: List<Char>): Grid? {
            val bits = ArrayList<Boolean>()
            for (ch in symbols) {
                val v = ALPHABET.indexOf(ch)
                if (v < 0) return null
                for (k in 4 downTo 0) bits.add((v shr k) and 1 == 1)
            }
            if (bits.size < 81) return null
            val present = bits.subList(0, 81)
            val n = present.count { it }
            val needed = 81 + 4 * n
            if (bits.size < needed || bits.size - needed >= 5 || bits.subList(needed, bits.size).any { it }) return null
            val cells = IntArray(81)
            var pos = 81
            for (i in 0 until 81) if (present[i]) {
                var x = 0
                for (k in 0 until 4) x = (x shl 1) or (if (bits[pos + k]) 1 else 0)
                pos += 4
                if (x > 8) return null
                cells[i] = x + 1
            }
            val grid = Grid(cells)
            return if (grid.isConsistent) grid else null
        }

        // Format B : les symboles de la grille, comme dans un code `C`, puis deux symboles pour la note et deux de contrôle. La note est
        // après la grille : lu comme un `C` (lettre mal tapée), un code `B` a toujours trop de symboles pour ses chiffres, et l'inverse.
        internal fun encodeBank(grid: Grid, tenths: Int): List<Char> {
            val symbols = gridSymbols(grid) + ALPHABET[tenths / 32] + ALPHABET[tenths % 32]
            val check = bankChecksum(symbols)
            return symbols + ALPHABET[check / 32] + ALPHABET[check % 32]
        }

        internal fun decodeBank(raw: List<Char>): Bank? {
            if (raw.size < 21) return null
            val values = raw.map { ALPHABET.indexOf(it) }
            if (values.any { it < 0 }) return null
            val n = raw.size
            if (values[n - 2] * 32 + values[n - 1] != bankChecksum(raw.subList(0, n - 2))) return null
            val tenths = values[n - 4] * 32 + values[n - 3]
            if (tenths !in 10..59) return null
            return gridFrom(raw.subList(0, n - 4))?.let { Bank(it, tenths) }
        }

        /**
         * Somme pondérée modulo 1021, un nombre premier plus grand que tous les écarts et tous les poids : un symbole changé, ou deux
         * symboles échangés, se voient toujours. (Le contrôle modulo 31 des codes `C` confond « 0 » et « Z ».)
         */
        internal fun bankChecksum(symbols: List<Char>): Int {
            var sum = 11
            for ((k, ch) in symbols.withIndex()) sum += (k + 1) * maxOf(ALPHABET.indexOf(ch), 0)
            return sum % 1021
        }

        internal fun customChecksum(symbols: List<Char>): Int {
            var sum = 11
            for ((k, ch) in symbols.withIndex()) sum += (k % 30 + 1) * maxOf(ALPHABET.indexOf(ch), 0)
            return sum % 31
        }

        /** Séparateurs tolérés entre les groupes d'un code tapé à la main, en plus du tiret (jamais un retour à la ligne). */
        private val SPACES = setOf(' ', '\t', '\u00A0', '\u202F')

        /**
         * Cherche un code dans un texte libre (message partagé collé, code tapé avec des espaces).
         * D'abord le code écrit d'un seul tenant (lettres, chiffres, tirets) ; sinon, s'il a été tapé avec des espaces,
         * le plus long morceau de la même ligne qui se lit comme un code, coupé entre deux groupes.
         */
        fun find(text: String): PuzzleCode? {
            val upper = text.uppercase()
            var from = 0
            while (true) {
                val idx = upper.indexOf(PREFIX, from)
                if (idx < 0) return null
                val tail = upper.substring(idx).takeWhile { it.isLetterOrDigit() || it == '-' }
                parse(tail)?.let { return it }
                val line = upper.substring(idx).take(160).takeWhile { it.isLetterOrDigit() || it == '-' || it in SPACES }
                val groups = line.split(*SPACES.toCharArray()).filter { it.isNotEmpty() }
                if (groups.size > 1) {
                    for (n in groups.size downTo 2) parse(groups.subList(0, n).joinToString(""))?.let { return it }
                }
                from = idx + PREFIX.length
            }
        }
    }
}

data class Puzzle(val code: PuzzleCode, val level: Level, val givens: Grid, val solution: Grid) {
    /**
     * Note de la grille en dixièmes (34 = « 3,4 »), quand elle est connue : grille de la banque, grille du jour de la liste.
     * `null` pour les anciens codes et les grilles créées : `PuzzleRating` peut la calculer à part.
     */
    val rating: Int?
        get() = when (code) {
            is PuzzleCode.Bank -> code.tenths
            is PuzzleCode.Daily -> DailyList.puzzle(code.day)?.tenths
            else -> null
        }
}

object DailySchedule {
    /** lundi → dimanche */
    val levels = listOf(Level.FACILE, Level.MOYEN, Level.MOYEN, Level.DIFFICILE, Level.DIFFICILE, Level.EXPERT, Level.EXPERT)
    fun level(day: DayStamp) = levels[day.weekday]
    fun seed(day: DayStamp): ULong = SplitMix64(0x5355444F4B554E4FuL xor day.dayNumber.toLong().toULong()).next()
}

object PuzzleFactory {
    /** Recrée la grille d'un code. Déterministe ; à appeler hors du thread principal. */
    fun make(code: PuzzleCode): Puzzle = when (code) {
        is PuzzleCode.Daily -> DailyList.puzzle(code.day)?.let { dailyPuzzle(code.day, it) } ?: run {
            val level = DailySchedule.level(code.day)
            val (p, s) = makeLevel(level, DailySchedule.seed(code.day))
            Puzzle(code, level, p, s)
        }
        is PuzzleCode.LevelSeed -> {
            val (p, s) = makeLevel(code.level, code.seed)
            Puzzle(code, code.level, p, s)
        }
        is PuzzleCode.DiaboliqueV1 -> {
            val (p, s) = Generator.generate(Level.DIABOLIQUE, SeededRandom(code.seed), version = 1)!!
            Puzzle(code, Level.DIABOLIQUE, p, s)
        }
        // Vérifier avant avec `PuzzleAnalysis.isPlayable` : une grille créée doit avoir une solution unique.
        is PuzzleCode.Custom -> Puzzle(code, Grader.grade(code.grid), code.grid, Solver.solve(code.grid)!!)
        is PuzzleCode.Bank -> {
            // Note fausse ou truquée : la grille se joue comme une grille créée, avec son code `C`. Vérifier avant avec
            // `PuzzleAnalysis.isPlayable`, comme pour une grille créée.
            val level = code.level
            if (level == null || !isConfirmed(code)) make(PuzzleCode.Custom(code.grid))
            else Puzzle(code, level, code.grid, Solver.solve(code.grid)!!)
        }
    }

    /**
     * La note écrite dans un code `B` est-elle du même niveau que celle que calcule `PuzzleRating` ? Toujours faux pour une grille
     * sans solution unique, et pour un autre genre de code. Le dixième peut différer : une version future peut le déplacer.
     * À appeler hors du thread principal.
     */
    fun isConfirmed(code: PuzzleCode): Boolean {
        if (code !is PuzzleCode.Bank) return false
        val solution = Solver.solutions(code.grid, limit = 2)?.singleOrNull() ?: return false
        val rating = PuzzleRating.of(code.grid, solution) ?: return false
        return rating.level == code.level
    }

    internal fun dailyPuzzle(day: DayStamp, p: RatedGrid): Puzzle =
        Puzzle(PuzzleCode.Daily(day), Level.fromOrdinal(p.tenths / 10 - 1)!!, p.givens, Solver.solve(p.givens)!!)

    fun randomSeed(): ULong = java.security.SecureRandom().nextLong().toULong()

    internal fun makeLevel(level: Level, seed: ULong): Pair<Grid, Grid> = Generator.generate(level, SeededRandom(seed))!!
}

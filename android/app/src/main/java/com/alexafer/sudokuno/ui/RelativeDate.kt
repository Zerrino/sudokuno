package com.alexafer.sudokuno.ui

import android.icu.text.RelativeDateTimeFormatter
import android.icu.text.RelativeDateTimeFormatter.AbsoluteUnit
import android.icu.text.RelativeDateTimeFormatter.Direction
import android.icu.text.RelativeDateTimeFormatter.RelativeUnit
import com.alexafer.sudokuno.i18n.L10n
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.time.format.FormatStyle
import java.time.temporal.ChronoUnit
import java.util.Locale

/**
 * « maintenant », « il y a 5 minutes », « hier »…, dans la langue choisie dans l'app. `DateUtils.getRelativeTimeSpanString`
 * suit celle du téléphone et affichait « 0 minutes ago » dans l'app en français.
 */
object RelativeDate {
    sealed interface Span {
        data object Now : Span
        data class Minutes(val n: Int) : Span
        data class Hours(val n: Int) : Span
        data class Days(val n: Int) : Span
        /** Une semaine ou plus : la date elle-même. */
        data object Date : Span
    }

    /** Une date à venir (horloge du téléphone reculée) est traitée comme maintenant. */
    fun span(date: Long, now: Long, zone: ZoneId): Span {
        val minutes = (now - date) / 60_000
        if (minutes < 1) return Span.Now
        if (minutes < 60) return Span.Minutes(minutes.toInt())
        if (minutes < 24 * 60) return Span.Hours((minutes / 60).toInt())
        fun day(millis: Long) = Instant.ofEpochMilli(millis).atZone(zone).toLocalDate()
        val days = ChronoUnit.DAYS.between(day(date), day(now)).toInt()
        return if (days < 7) Span.Days(maxOf(1, days)) else Span.Date
    }

    fun text(date: Long, now: Long = System.currentTimeMillis(), locale: Locale = L10n.locale, zone: ZoneId = ZoneId.systemDefault()): String {
        val f = RelativeDateTimeFormatter.getInstance(locale)
        return when (val s = span(date, now, zone)) {
            Span.Now -> f.format(Direction.PLAIN, AbsoluteUnit.NOW)
            is Span.Minutes -> f.format(s.n.toDouble(), Direction.LAST, RelativeUnit.MINUTES)
            is Span.Hours -> f.format(s.n.toDouble(), Direction.LAST, RelativeUnit.HOURS)
            is Span.Days -> if (s.n == 1) f.format(Direction.LAST, AbsoluteUnit.DAY) else f.format(s.n.toDouble(), Direction.LAST, RelativeUnit.DAYS)
            Span.Date -> DateTimeFormatter.ofLocalizedDate(FormatStyle.MEDIUM).withLocale(locale).format(Instant.ofEpochMilli(date).atZone(zone))
        }
    }
}

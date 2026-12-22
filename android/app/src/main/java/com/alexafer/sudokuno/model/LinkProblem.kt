package com.alexafer.sudokuno.model

import com.alexafer.sudokuno.i18n.L
import com.alexafer.sudokuno.i18n.L10n
import com.alexafer.sudokuno.kit.DayStamp
import java.time.format.DateTimeFormatter
import java.time.format.FormatStyle

/** Pourquoi un lien reçu (ou un code importé) ne s'ouvre pas : message montré au joueur (LinkProblem en Swift). */
sealed interface LinkProblem {
    /** Pas de code lisible (lien coupé, somme de contrôle fausse…). */
    data object Invalid : LinkProblem
    /** Grille du jour pas encore disponible. */
    data class FutureDaily(val day: DayStamp) : LinkProblem
    /** Grille créée sans solution unique. */
    data object NotPlayable : LinkProblem

    val message: String get() = when (this) {
        Invalid -> L("Ce lien ne contient pas de code de grille valide. Il a peut-être été coupé : colle le message entier dans Accueil › Grille partagée.")
        is FutureDaily -> L("Cette grille du jour n'est pas encore disponible. Reviens le %@.",
            day.date.format(DateTimeFormatter.ofLocalizedDate(FormatStyle.LONG).withLocale(L10n.locale)))
        NotPlayable -> L("Cette grille n'a pas de solution unique.")
    }
}

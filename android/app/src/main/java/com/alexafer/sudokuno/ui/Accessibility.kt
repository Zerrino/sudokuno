package com.alexafer.sudokuno.ui

import android.content.Context
import android.provider.Settings
import androidx.compose.animation.EnterTransition
import androidx.compose.animation.ExitTransition
import androidx.compose.animation.core.tween
import androidx.compose.animation.expandVertically
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.shrinkVertically
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext

/**
 * Fond d'une case du jeu (`CellFill` en Swift). Une erreur montrée garde TOUJOURS son fond rouge pâle, même sélectionnée,
 * même du chiffre sélectionné ou sous un indice : sur la couleur de sélection, le chiffre rouge descendait à 2,8:1.
 * La case sélectionnée est alors marquée par un contour (`CellView(ring = …)`). Contrastes : `AccessibilityRulesTest`.
 */
enum class CellFill {
    CLEAR, SELECTION, SAME_DIGIT, RELATED, ERROR_FILL, HINT_CELL, HINT_FOCUS, HINT_REGION;

    fun color(p: Palette): Color = when (this) {
        CLEAR -> Color.Transparent
        SELECTION -> p.selection
        SAME_DIGIT -> p.sameDigit
        RELATED -> p.related
        ERROR_FILL -> p.errorFill
        HINT_CELL -> p.hintCell
        HINT_FOCUS -> p.hintCell.copy(alpha = 0.45f)
        HINT_REGION -> p.hintRegion
    }

    companion object {
        /** `hint` : `HINT_CELL`, `HINT_FOCUS` ou `HINT_REGION` si un indice met la case en avant. */
        fun resolve(isError: Boolean, hint: CellFill?, isSelected: Boolean, sameDigit: Boolean, related: Boolean): CellFill = when {
            isError -> ERROR_FILL
            hint != null -> hint
            isSelected -> SELECTION
            sameDigit -> SAME_DIGIT
            related -> RELATED
            else -> CLEAR
        }

        /** Contour de la case sélectionnée quand son fond est pris par l'erreur (sinon la sélection ne se verrait plus). */
        fun ring(isError: Boolean, isSelected: Boolean, p: Palette): Color? = if (isError && isSelected) p.accent else null
    }
}

/**
 * Animations (`Motion` en Swift) : avec « Supprimer les animations » (échelle d'animation du système à 0), un fondu
 * court remplace les déplacements et changements de taille.
 */
object Motion {
    /** Échelle d'animation du système (Réglages › Accessibilité › Supprimer les animations = 0). */
    fun isReduced(animatorDurationScale: Float): Boolean = animatorDurationScale == 0f

    fun isReduced(context: Context): Boolean =
        isReduced(runCatching { Settings.Global.getFloat(context.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) }.getOrDefault(1f))

    @Composable
    fun reduced(): Boolean {
        val context = LocalContext.current
        return remember(context) { isReduced(context) }
    }

    /** Apparition d'un bloc (bandeau…) : glisse et s'ouvre, ou fondu court. */
    fun enter(reduced: Boolean): EnterTransition = if (reduced) fadeIn(tween(120)) else fadeIn() + expandVertically()
    fun exit(reduced: Boolean): ExitTransition = if (reduced) fadeOut(tween(120)) else fadeOut() + shrinkVertically()

    /** Apparition sans changement de taille (le bandeau d'indice ne doit pas déplacer la grille). */
    fun fadeAppear(reduced: Boolean): EnterTransition = fadeIn(tween(if (reduced) 120 else 220))
    fun fadeAway(reduced: Boolean): ExitTransition = fadeOut(tween(if (reduced) 120 else 180))
}

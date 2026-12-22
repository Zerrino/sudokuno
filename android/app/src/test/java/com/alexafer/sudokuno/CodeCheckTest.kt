package com.alexafer.sudokuno

import com.alexafer.sudokuno.i18n.AppLanguage
import com.alexafer.sudokuno.ui.CodeCheck
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/**
 * Grille partagée (audit 04, I9) : un message précis selon le cas, et « code incomplet » seulement après la touche
 * Entrée ou un collage (`submitted`). Mêmes cas que `EnterCodeView.CodeCheck` (iOS).
 */
class CodeCheckTest {
    private val valid = "SKN1-D-0000-0003-NQK8-NN"

    @Test fun nothingWhileTypingAPlausibleCode() {
        for (typed in listOf("S", "SK", "skn", "SKN1", "SKN1-", "SKN1-D", "SKN1-D-1234", "SKN1-J-2026", "SKN1-C-ABC")) {
            assertNull(typed, CodeCheck.problem(typed, submitted = false))
        }
        assertNull(CodeCheck.problem("", submitted = true))
        assertNull(CodeCheck.problem("   ", submitted = true))
    }

    @Test fun validCodeOrMessageHasNoProblem() {
        assertNull(CodeCheck.problem(valid, submitted = true))
        assertNull(CodeCheck.problem("Essaie cette grille Sudokuno (Difficile) !\nCode : $valid\nhttps://sudokuno.app/p/?c=$valid", submitted = true))
    }

    @Test fun incompleteOnlyAfterSubmit() {
        assertEquals(CodeCheck.INCOMPLETE, CodeCheck.problem("SKN1-D-1234", submitted = true))
        assertEquals(CodeCheck.INCOMPLETE, CodeCheck.problem("SKN1", submitted = true))
        assertEquals(CodeCheck.INCOMPLETE, CodeCheck.problem("SKN1-J-2026", submitted = true))
    }

    @Test fun wrongStartAndUnknownKindAtOnce() {
        assertEquals(CodeCheck.WRONG_START, CodeCheck.problem("ABCD-D-1234", submitted = false))
        assertEquals(CodeCheck.WRONG_START, CodeCheck.problem("SK", submitted = true))
        assertEquals(CodeCheck.UNKNOWN_KIND, CodeCheck.problem("SKN1-Q-0000", submitted = false))
    }

    @Test fun mistypedWhenCompleteButWrong() {
        // Dernier caractère changé : longueur complète, somme de contrôle fausse.
        assertEquals(CodeCheck.MISTYPED, CodeCheck.problem(valid.dropLast(1) + "P", submitted = false))
        assertEquals(CodeCheck.MISTYPED, CodeCheck.problem("SKN1-C-ABC", submitted = true))
    }

    @Test fun messagesInFrenchAndEnglish() {
        TestSupport.loadTranslations(AppLanguage.FR)
        assertEquals("Code incomplet : il manque des caractères.", CodeCheck.INCOMPLETE.message)
        TestSupport.loadTranslations(AppLanguage.EN)
        assertEquals("Incomplete code: some characters are missing.", CodeCheck.INCOMPLETE.message)
        assertEquals("Invalid code: a Sudokuno code starts with SKN1.", CodeCheck.WRONG_START.message)
    }
}

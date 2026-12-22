package com.alexafer.sudokuno

import com.alexafer.sudokuno.kit.DayStamp
import com.alexafer.sudokuno.kit.PuzzleCode
import com.alexafer.sudokuno.model.LinkProblem
import com.alexafer.sudokuno.ui.SandboxImport
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test

/** Point 7 : le bac à sable refuse un code de grille du jour à venir, comme les liens. */
class SandboxImportTest {
    private val today = DayStamp.today()

    @Test fun futureDailyIsRefused() {
        val tomorrow = PuzzleCode.Daily(today.adding(1)).string
        assertEquals(LinkProblem.FutureDaily(today.adding(1)), SandboxImport.problem(tomorrow, today))
        assertEquals(LinkProblem.FutureDaily(today.adding(1)), SandboxImport.problem("Code : $tomorrow\nhttps://sudokuno.app/p/?c=$tomorrow", today))
        assertEquals(LinkProblem.FutureDaily(today.adding(1)), SandboxImport.problem("Code : $tomorrow\nhttps://zerrino.github.io/sudokuno/p/?c=$tomorrow", today))
    }

    @Test fun otherCodesAndGridsAreAccepted() {
        assertNull(SandboxImport.problem(PuzzleCode.Daily(today).string, today))
        assertNull(SandboxImport.problem(PuzzleCode.Daily(today.adding(-3)).string, today))
        assertNull(SandboxImport.problem("SKN1-D-0000-0003-NQK8-NN", today))
        val grid = "530070000600195000098000060800060003400803001700020006060000280000419005000080079"
        assertNotNull(SandboxImport.grid81(grid))
        assertNull(SandboxImport.code(grid))
        assertNull(SandboxImport.problem(grid, today))
    }
}

package com.alexafer.sudokuno.ui

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.size
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.testTag
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.alexafer.sudokuno.kit.CandidateRef
import com.alexafer.sudokuno.kit.ForcingProof
import com.alexafer.sudokuno.kit.Grid
import com.alexafer.sudokuno.kit.Placement
import com.alexafer.sudokuno.kit.Sudoku
import com.alexafer.sudokuno.kit.coach.CoachedStep
import com.alexafer.sudokuno.kit.coach.InferenceLink
import com.alexafer.sudokuno.kit.coach.InferenceNode
import com.alexafer.sudokuno.kit.coach.Paint
import com.alexafer.sudokuno.kit.coach.Tactic
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.sin

/**
 * La grille d'une étape : chiffres posés, candidats restants, motif et effets du coup mis en couleur ; ou la grille pendant
 * une supposition déroulée (`reading.walked` conséquences appliquées). Partagée par l'explication et les fiches de techniques.
 * `step` : `null` = grille résolue. `label` : ce que TalkBack dit de la grille (le raisonnement est lu dans le texte).
 */
@Composable
internal fun ExplainBoard(givens: Grid, sol: Grid, step: CoachedStep?, reading: StepReading, label: String) {
    val p = LocalPalette.current
    val w = reading.walked
    val marks = remember(step, reading.beat, p) { step?.let { Marks(it, reading.beat, p) } }
    fun board(tag: String) = Modifier.clearAndSetSemantics { contentDescription = label; testTag = tag }
    val walkProof = step?.step?.proof
    if (step != null && walkProof != null && w != null) {
        // La grille pendant la supposition : les chiffres posés « pour voir » en bleu, le dernier en surbrillance,
        // et à la fin l'endroit où tout casse en rouge.
        val state = remember(step, w) { walkProof.state(w, step.values, step.candidates) }
        val broken: Set<Int> = if (w < walkProof.links.size) emptySet() else when (val k = walkProof.contradiction) {
            is ForcingProof.Contradiction.EmptyCell -> setOf(k.cell)
            is ForcingProof.Contradiction.NoPlace -> Sudoku.units[k.unit].toSet()
        }
        // Candidat qu'une preuve imbriquée vient d'exclure, s'il y en a un à cette étape.
        val excluded = if (w > 0) (walkProof.links[w - 1] as? ForcingProof.Link.Exclusion)?.proof?.assumption else null
        val last = if (excluded == null) state.hypothetical.lastOrNull() else null
        BoardFrame(board("explainHypothesis")) { i, size ->
            val value = state.values[i]
            val supposed = i in state.hypothetical
            val given = givens[i] != 0
            val fontSize = with(LocalDensity.current) { (size * 0.58f).toSp() }
            val background = when {
                i in broken -> p.errorFill
                i == last || i == excluded?.cell -> p.hintCell
                supposed -> p.freeze.copy(alpha = 0.14f)
                else -> Color.Transparent
            }
            Box(Modifier.size(size).background(background), contentAlignment = Alignment.Center) {
                if (value != 0) Text("$value", fontSize = fontSize, fontWeight = if (given) FontWeight.SemiBold else FontWeight.Medium,
                    color = if (supposed) p.freeze else if (given) p.given else p.entry)
                else NotesGrid(state.candidates[i] or (if (i == excluded?.cell) Sudoku.bit(excluded.digit) else 0), size) { d ->
                    if (i == excluded?.cell && d == excluded.digit) p.error else null
                }
            }
        }
    } else {
        Box {
            BoardFrame(board("explainBoard")) { i, size ->
                val value = step?.values?.get(i) ?: sol[i]
                val given = givens[i] != 0
                val fontSize = with(LocalDensity.current) { (size * 0.58f).toSp() }
                Box(Modifier.size(size).background(marks?.background(i) ?: Color.Transparent), contentAlignment = Alignment.Center) {
                    if (value != 0) Text("$value", fontSize = fontSize, fontWeight = if (given) FontWeight.SemiBold else FontWeight.Medium,
                        color = if (given) p.given else p.entry)
                    else if (step != null && marks != null) NotesGrid(step.candidates[i], size) { d -> marks.color(i, d) }
                }
            }
            if (marks != null && marks.hasDrawing) DrawingLayer(marks, Modifier.matchParentSize())
        }
    }
}

/**
 * Couleurs d'une étape (ou d'un seul temps de son explication), calculées une fois (`ExplainBoard.Marks` en Swift).
 * Vert : le motif, ou ce qui est vrai dans le raisonnement ; bleu : l'autre couleur, ou ce qui est faux ;
 * rouge barré : exclu ou retiré ; gris : mis de côté dans ce cas.
 */
internal class Marks(
    paint: Paint, eliminations: List<CandidateRef>, placements: List<Placement>, coloring: Boolean, private val p: Palette,
) {
    /** `beat` : `null` (ou un temps que ce coup n'a pas) = vue d'ensemble. */
    constructor(s: CoachedStep, beat: Int?, p: Palette) : this(
        s.step?.let { step -> beat?.let { step.beats.getOrNull(it) }?.paint ?: step.overview } ?: Paint(showsResult = true),
        s.eliminations, s.placements, s.tactic?.family == Tactic.Family.COLORING, p,
    )

    private val region = paint.units.flatMapTo(HashSet()) { Sudoku.units[it].asList() }
    private val cover = paint.otherUnits.flatMapTo(HashSet()) { Sudoku.units[it].asList() }
    private val focus = paint.cells.toSet()
    private val other = paint.otherCells.toSet()
    private val target = if (paint.showsResult) placements.map { it.cell }.toSet() else emptySet()
    private val removedCells = if (paint.showsResult) eliminations.map { it.cell }.toSet() else emptySet()
    val links: List<InferenceLink> = paint.links
    val path: List<Int> = paint.path
    /** Candidats exclus : barrés, pour ne pas dépendre de la seule couleur. */
    val struck: List<CandidateRef> = if (paint.showsResult) eliminations else paint.excluded
    /** Coloriage : un rond pour une couleur, un carré pour l'autre. */
    val circles: List<CandidateRef> = if (coloring) paint.on else emptyList()
    val squares: List<CandidateRef> = if (coloring) paint.off else emptyList()
    /** Clé = case * 9 + chiffre - 1. Le dernier écrit gagne. */
    private val colors = HashMap<Int, Color>()

    init {
        fun ink(refs: List<CandidateRef>, color: Color) { for (r in refs) colors[r.cell * 9 + r.digit - 1] = color }
        ink(paint.faded, p.note.copy(alpha = 0.35f))
        ink(paint.off, p.freeze)
        ink(paint.on, p.success)
        ink(paint.excluded, p.error)
        if (paint.showsResult) {
            ink(eliminations, p.error)
            for (pl in placements) colors[pl.cell * 9 + pl.digit - 1] = p.success
        }
    }

    /** Le contour quand il relie les quatre coins d'un rectangle : lignes et colonnes couvertes. */
    val rectangle: Pair<IntRange, IntRange>?
        get() {
            val rows = path.map { Sudoku.row(it) }.toSortedSet()
            val columns = path.map { Sudoku.col(it) }.toSortedSet()
            if (path.size != 5 || path[0] != path[4] || rows.size != 2 || columns.size != 2) return null
            return rows.first()..rows.last() to columns.first()..columns.last()
        }

    val hasDrawing: Boolean get() = links.isNotEmpty() || path.isNotEmpty() || struck.isNotEmpty() || circles.isNotEmpty() || squares.isNotEmpty()

    fun color(cell: Int, digit: Int): Color? = colors[cell * 9 + digit - 1]

    fun background(i: Int): Color = when {
        i in target -> p.hintCell
        i in focus -> p.hintCell.copy(alpha = 0.45f)
        i in other -> p.freeze.copy(alpha = 0.16f)
        i in removedCells -> p.errorFill
        i in region && i in cover -> lerp(p.hintRegion, p.coverRegion, 0.5f)
        i in region -> p.hintRegion
        i in cover -> p.coverRegion
        else -> Color.Transparent
    }
}

/**
 * Ce qui se trace par-dessus la grille : les liens d'une chaîne de candidat à candidat (trait plein = lien fort,
 * pointillé = lien faible), le contour d'un motif, les candidats barrés et les formes du coloriage.
 */
@Composable
private fun DrawingLayer(marks: Marks, modifier: Modifier) {
    val p = LocalPalette.current
    Canvas(modifier) {
        val board = LinkGeometry(size.width, (size.width.toDp() / 9).roundToPx(), (size.width.toDp() / 9 * 0.05f).roundToPx())
        val cell = board.cell
        val rectangle = marks.rectangle
        if (rectangle != null) {
            // Rectangle : un cadre au ras des cases, qui ne barre aucun chiffre.
            val box = board.frame(rectangle.first, rectangle.second)
            drawRoundRect(p.accent.copy(alpha = 0.75f), box.topLeft, box.size, CornerRadius(cell * 0.16f), Stroke(maxOf(1.5.dp.toPx(), cell * 0.05f)))
        } else {
            // Suite ou boucle : un trait large et pâle, qui laisse lire les chiffres qu'il traverse.
            for ((from, to) in marks.path.zipWithNext()) {
                val (a, b) = board.segment(from, to)
                drawLine(p.accent.copy(alpha = 0.32f), a, b, maxOf(3.dp.toPx(), cell * 0.12f), StrokeCap.Round)
            }
        }
        val half = cell * 0.15f
        val thin = Stroke(maxOf(1.dp.toPx(), cell * 0.03f))
        for (r in marks.circles) drawCircle(p.success, half, board.center(r), style = thin)
        for (r in marks.squares) drawRect(p.freeze, board.center(r) - Offset(half, half), Size(half * 2, half * 2), style = thin)
        val slash = Offset(half * 0.8f, -half * 0.8f)
        for (r in marks.struck) drawLine(p.error, board.center(r) - slash, board.center(r) + slash, maxOf(1.2.dp.toPx(), cell * 0.035f), StrokeCap.Round)
        for (l in marks.links) {
            val c = board.curve(board.center(l.from), board.center(l.to)) ?: continue
            val color = p.accent.copy(alpha = if (l.isStrong) 0.9f else 0.6f)
            val dash = cell * 0.09f
            drawPath(Path().apply { moveTo(c.start.x, c.start.y); quadraticTo(c.control.x, c.control.y, c.end.x, c.end.y) }, color,
                style = Stroke(maxOf(1.2.dp.toPx(), cell * 0.04f), cap = StrokeCap.Round,
                    pathEffect = if (l.isStrong) null else PathEffect.dashPathEffect(floatArrayOf(dash, dash))))
            // Pointe : dans quel sens se lit le raisonnement.
            val (left, right) = board.head(c)
            drawPath(Path().apply { moveTo(c.end.x, c.end.y); lineTo(left.x, left.y); lineTo(right.x, right.y); close() }, color)
        }
    }
}

/**
 * Où passent les liens, en pixels, sur une grille de `side` de large. Les cases et la marge des notes (`BoardFrame`,
 * `NotesGrid`) sont arrondies au pixel : sans en tenir compte, l'écart atteint plusieurs pixels au bord droit.
 */
internal class LinkGeometry(private val side: Float, private val pitch: Int, private val margin: Int) {
    val cell = side / 9
    class Curve(val start: Offset, val control: Offset, val end: Offset)

    /** Milieu du petit chiffre ; pour un groupe de cases, milieu de ses petits chiffres. */
    fun center(n: InferenceNode): Offset {
        val cells = n.cells.cells
        val d = n.digit - 1
        return Offset(cells.map { along(Sudoku.col(it), d % 3) }.average().toFloat(), cells.map { along(Sudoku.row(it), d / 3) }.average().toFloat())
    }

    fun center(r: CandidateRef): Offset = center(InferenceNode(r.digit, r.cell))

    /** Milieu de la case `i`. */
    fun center(i: Int): Offset = Offset(along(Sudoku.col(i), 1), along(Sudoku.row(i), 1))

    /** Milieu de la zone `third` (0 à 2) dans la ligne ou la colonne `k`. */
    private fun along(k: Int, third: Int): Float = k * pitch + margin + (extent(k) - 2 * margin) * (third + 0.5f) / 3

    /** Largeur de la ligne ou de la colonne `k` : la dernière reçoit ce qui reste. */
    private fun extent(k: Int): Float = minOf(pitch.toFloat(), side - k * pitch)

    /** Cadre au ras des cases, qui ne barre aucun chiffre. */
    fun frame(rows: IntRange, columns: IntRange): Rect =
        Rect(columns.first * pitch.toFloat(), rows.first * pitch.toFloat(), columns.last * pitch + extent(columns.last), rows.last * pitch + extent(rows.last))
            .deflate(cell * 0.04f)

    /** Le trait d'une case à l'autre d'un contour, raccourci aux deux bouts. */
    fun segment(from: Int, to: Int): Pair<Offset, Offset> {
        val a = center(from)
        val b = center(to)
        val length = maxOf((b - a).getDistance(), 1f)
        val gap = (b - a) / length * minOf(0.4f * cell, length * 0.4f)
        return a + gap to b - gap
    }

    /** `null` si les deux bouts se touchent presque. */
    fun curve(a: Offset, b: Offset): Curve? {
        val length = (b - a).getDistance()
        val gap = cell * 0.17f
        if (length <= gap * 2) return null
        val u = (b - a) / length
        val mid = (a + b) / 2f
        // Légère courbe : un lien ne passe pas sur les candidats alignés entre ses deux bouts.
        // Elle se courbe vers le centre, pour ne jamais sortir de la grille.
        val toCenter = Offset(side / 2, side / 2) - mid
        val bend = (if (-u.y * toCenter.x + u.x * toCenter.y >= 0) 1 else -1) * minOf(length * 0.14f, cell * 0.6f)
        return Curve(a + u * gap, mid + Offset(-u.y, u.x) * bend, b - u * gap)
    }

    /** Les deux coins arrière de la pointe. */
    fun head(c: Curve): Pair<Offset, Offset> {
        val angle = atan2(c.end.y - c.control.y, c.end.x - c.control.x)
        val arrow = cell * 0.14f
        fun corner(da: Float) = Offset(c.end.x - arrow * cos(angle + da), c.end.y - arrow * sin(angle + da))
        return corner(-0.45f) to corner(0.45f)
    }
}

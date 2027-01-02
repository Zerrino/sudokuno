import SwiftUI
import SudokuKit

/// Un coup à montrer sur une grille : l'état avant le coup, et le coup. Vient d'une explication (`CoachedStep`) ou de la campagne.
nonisolated struct BoardStep: Sendable {
    let values: [UInt8]
    let candidates: [UInt16]
    /// `nil` : aucune technique, on pose un chiffre de la solution.
    let step: CoachStep?
    let placements: [Placement]
    let eliminations: [CandidateRef]

    init(_ s: CoachedStep) {
        (values, candidates, step, placements, eliminations) = (s.values, s.candidates, s.step, s.placements, s.eliminations)
    }

    init(values: [UInt8], candidates: [UInt16], step: CoachStep) {
        (self.values, self.candidates, self.step) = (values, candidates, step)
        (placements, eliminations) = (step.placements, step.eliminations)
    }
}

/// La grille d'une étape : chiffres posés, candidats restants, motif et effets du coup mis en couleur.
struct ExplainBoard: View {
    let givens: SudokuKit.Grid
    /// `nil` : grille résolue.
    let step: BoardStep?
    let solution: SudokuKit.Grid
    /// Preuve par l'absurde déroulée : nombre de conséquences appliquées (`nil` = vue d'ensemble).
    var walked: Int?
    /// Temps de l'explication montré seul (`nil` = vue d'ensemble).
    var beat: Int?
    /// Ce que VoiceOver dit de la grille (le raisonnement est lu dans le texte).
    var label = L("Explication pas à pas")

    var body: some View {
        if let step, let proof = step.step?.proof, let walked {
            hypothesis(step, proof, walked)
        } else {
            overview
        }
    }

    private var overview: some View {
        let marks = step.map { Marks($0, beat: beat) }
        return BoardFrame { i, size in
            let value = step?.values[i] ?? solution[i]
            ZStack {
                marks?.background(i) ?? .clear
                if value != 0 {
                    GridGlyph(digit: value, given: givens[i] != 0, color: givens[i] != 0 ? Palette.given : Palette.entry, size: size)
                } else if let step, let marks {
                    NotesView(notes: step.candidates[i], size: size) { marks.color(i, $0) }
                }
            }
            .frame(width: size, height: size)
        }
        .overlay { if let marks, marks.hasDrawing { DrawingLayer(marks: marks) } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityIdentifier("explainBoard")
    }

    /// La grille pendant l'hypothèse : les chiffres posés « pour voir » en bleu, le dernier en surbrillance,
    /// et à la fin l'endroit où tout casse en rouge.
    private func hypothesis(_ step: BoardStep, _ proof: ForcingProof, _ walked: Int) -> some View {
        let state = proof.state(after: walked, values: step.values, candidates: step.candidates)
        let done = walked >= proof.links.count
        var broken = Set<Int>()
        if done {
            switch proof.contradiction {
            case .emptyCell(let c): broken = [c]
            case .noPlace(let u, _): broken = Set(Sudoku.units[u])
            }
        }
        // Candidat qu'une preuve imbriquée vient d'exclure, s'il y en a un à cette étape.
        var excluded: CandidateRef?
        if walked > 0, case .exclusion(let inner) = proof.links[walked - 1] { excluded = inner.assumption }
        let last = excluded == nil ? state.hypothetical.last : nil
        return BoardFrame { i, size in
            let value = state.values[i]
            let supposed = state.hypothetical.contains(i)
            ZStack {
                if broken.contains(i) { Palette.errorFill }
                else if i == last || i == excluded?.cell { Palette.hintCell }
                else if supposed { Palette.freeze.opacity(0.14) }
                if value != 0 {
                    GridGlyph(digit: value, given: givens[i] != 0,
                              color: supposed ? Palette.freeze : (givens[i] != 0 ? Palette.given : Palette.entry), size: size,
                              keepColor: supposed)
                } else {
                    NotesView(notes: state.candidates[i] | (i == excluded?.cell ? Sudoku.bit(excluded!.digit) : 0), size: size) { d in
                        i == excluded?.cell && d == excluded?.digit ? Palette.error : nil
                    }
                }
            }
            .frame(width: size, height: size)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityIdentifier("explainHypothesis")
    }

    /// Couleurs d'une étape (ou d'un seul temps de son explication), calculées une fois.
    /// Vert : le motif, ou ce qui est vrai dans le raisonnement ; bleu : l'autre couleur, ou ce qui est faux ;
    /// rouge barré : exclu ou retiré ; gris : mis de côté dans ce cas.
    struct Marks {
        private var region = Set<Int>()
        private var cover = Set<Int>()
        private var focus = Set<Int>()
        private var other = Set<Int>()
        private var target = Set<Int>()
        private var removedCells = Set<Int>()
        let links: [InferenceLink]
        let path: [Int]
        /// Candidats exclus : barrés, pour ne pas dépendre de la seule couleur.
        private(set) var struck: [CandidateRef] = []
        /// Coloriage : un rond pour une couleur, un carré pour l'autre.
        private(set) var circles: [CandidateRef] = []
        private(set) var squares: [CandidateRef] = []
        /// Clé = case * 9 + chiffre - 1.
        private var colors: [Int: Color] = [:]

        init(_ s: BoardStep, beat: Int?) {
            var paint = Paint.empty
            if let step = s.step { paint = beat.flatMap { step.beats.indices.contains($0) ? step.beats[$0].paint : nil } ?? step.overview }
            self.init(s, paint: paint)
        }

        /// Une image précise de ce coup (aide de la campagne).
        init(_ s: BoardStep, paint: Paint) {
            links = paint.links
            path = paint.path
            for u in paint.units { region.formUnion(Sudoku.units[u]) }
            for u in paint.otherUnits { cover.formUnion(Sudoku.units[u]) }
            focus = Set(paint.cells)
            other = Set(paint.otherCells)
            for r in paint.faded { colors[Self.key(r)] = Palette.note.opacity(0.35) }
            for r in paint.off { colors[Self.key(r)] = Palette.freeze }
            for r in paint.on { colors[Self.key(r)] = Palette.success }
            for r in paint.excluded { colors[Self.key(r)] = Palette.error }
            struck = paint.excluded
            if s.step?.tactic.family == .coloring { circles = paint.on; squares = paint.off }
            guard paint.showsResult || s.step == nil else { return }
            for e in s.eliminations {
                removedCells.insert(e.cell)
                colors[Self.key(e)] = Palette.error
            }
            struck = s.eliminations
            for p in s.placements {
                target.insert(p.cell)
                colors[p.cell * 9 + Int(p.digit) - 1] = Palette.success
            }
        }

        /// Le contour quand il relie les quatre coins d'un rectangle.
        var rectangle: (rows: ClosedRange<Int>, columns: ClosedRange<Int>)? {
            let rows = Set(path.map(Sudoku.row)).sorted(), columns = Set(path.map(Sudoku.col)).sorted()
            guard path.count == 5, path[0] == path[4], rows.count == 2, columns.count == 2 else { return nil }
            return (rows[0]...rows[1], columns[0]...columns[1])
        }

        private static func key(_ r: CandidateRef) -> Int { r.cell * 9 + Int(r.digit) - 1 }

        var hasDrawing: Bool { !links.isEmpty || !path.isEmpty || !struck.isEmpty || !circles.isEmpty || !squares.isEmpty }

        func color(_ cell: Int, _ digit: UInt8) -> Color? { colors[cell * 9 + Int(digit) - 1] }

        func background(_ i: Int) -> Color {
            if target.contains(i) { return Palette.hintCell }
            if focus.contains(i) { return Palette.hintCell.opacity(0.45) }
            if other.contains(i) { return Palette.freeze.opacity(0.16) }
            if removedCells.contains(i) { return Palette.errorFill }
            switch (region.contains(i), cover.contains(i)) {
            case (true, true): return Palette.hintRegion.mix(with: ExplainBoard.coverRegion, by: 0.5)
            case (true, false): return Palette.hintRegion
            case (false, true): return ExplainBoard.coverRegion
            default: return .clear
            }
        }
    }

    /// Seconde zone d'un motif (zones d'arrivée d'un poisson) : assez loin du jaune des zones de départ.
    static let coverRegion = Color(light: 0xE6E1FA, dark: 0x302A4D)
}

/// Ce qui se trace par-dessus la grille : les liens d'une chaîne de candidat à candidat (trait plein = lien fort,
/// pointillé = lien faible), le contour d'un motif, les candidats barrés et les formes du coloriage.
struct DrawingLayer: View {
    let marks: ExplainBoard.Marks

    var body: some View {
        Canvas { context, size in
            let cell = min(size.width, size.height) / 9
            /// Centre du petit chiffre `r` dans sa case (voir `NotesView`).
            func center(_ r: CandidateRef) -> CGPoint { center(InferenceNode(r.digit, cell: r.cell)) }
            func center(_ n: InferenceNode) -> CGPoint {
                let cells = n.cells.cells
                let columns = cells.reduce(0) { $0 + $1 % 9 }, rows = cells.reduce(0) { $0 + $1 / 9 }
                let count = CGFloat(cells.count)
                let d = Int(n.digit) - 1
                // Place du petit chiffre dans la case (voir `NotesView`).
                let dx = CGFloat(d % 3 - 1) / 3.2, dy = CGFloat(d / 3 - 1) / 3.2
                let x = CGFloat(columns) / count + 0.5 + dx
                let y = CGFloat(rows) / count + 0.5 + dy
                return CGPoint(x: x * cell, y: y * cell)
            }
            if let r = marks.rectangle {
                // Rectangle : un cadre au ras des cases, qui ne barre aucun chiffre.
                let box = CGRect(x: CGFloat(r.columns.lowerBound) * cell, y: CGFloat(r.rows.lowerBound) * cell,
                                 width: CGFloat(r.columns.count) * cell, height: CGFloat(r.rows.count) * cell).insetBy(dx: cell * 0.04, dy: cell * 0.04)
                context.stroke(Path(roundedRect: box, cornerRadius: cell * 0.16), with: .color(Palette.accent.opacity(0.75)), lineWidth: max(1.5, cell * 0.05))
            } else {
                // Suite ou boucle : un trait large et pâle, qui laisse lire les chiffres qu'il traverse.
                for (from, to) in zip(marks.path, marks.path.dropFirst()) {
                    let a = CGPoint(x: (CGFloat(from % 9) + 0.5) * cell, y: (CGFloat(from / 9) + 0.5) * cell)
                    let b = CGPoint(x: (CGFloat(to % 9) + 0.5) * cell, y: (CGFloat(to / 9) + 0.5) * cell)
                    let length = max(hypot(b.x - a.x, b.y - a.y), 1), ux = (b.x - a.x) / length, uy = (b.y - a.y) / length
                    let gap = min(0.4 * cell, length * 0.4)
                    var line = Path()
                    line.move(to: CGPoint(x: a.x + ux * gap, y: a.y + uy * gap))
                    line.addLine(to: CGPoint(x: b.x - ux * gap, y: b.y - uy * gap))
                    context.stroke(line, with: .color(Palette.accent.opacity(0.32)), style: StrokeStyle(lineWidth: max(3, cell * 0.12), lineCap: .round))
                }
            }
            let half = cell * 0.15, thin = max(1, cell * 0.03)
            for r in marks.circles {
                let c = center(r)
                context.stroke(Path(ellipseIn: CGRect(x: c.x - half, y: c.y - half, width: half * 2, height: half * 2)), with: .color(Palette.success), lineWidth: thin)
            }
            for r in marks.squares {
                let c = center(r)
                context.stroke(Path(CGRect(x: c.x - half, y: c.y - half, width: half * 2, height: half * 2)), with: .color(Palette.freeze), lineWidth: thin)
            }
            for r in marks.struck {
                let c = center(r)
                var line = Path()
                line.move(to: CGPoint(x: c.x - half * 0.8, y: c.y + half * 0.8))
                line.addLine(to: CGPoint(x: c.x + half * 0.8, y: c.y - half * 0.8))
                context.stroke(line, with: .color(Palette.error), style: StrokeStyle(lineWidth: max(1.2, cell * 0.035), lineCap: .round))
            }
            for l in marks.links {
                let a = center(l.from), b = center(l.to)
                let length = hypot(b.x - a.x, b.y - a.y)
                let gap = cell * 0.17
                guard length > gap * 2 else { continue }
                let ux = (b.x - a.x) / length, uy = (b.y - a.y) / length
                let start = CGPoint(x: a.x + ux * gap, y: a.y + uy * gap), end = CGPoint(x: b.x - ux * gap, y: b.y - uy * gap)
                // Légère courbe : un lien ne passe pas sur les candidats alignés entre ses deux bouts.
                // Elle se courbe vers le centre, pour ne jamais sortir de la grille.
                let middle = CGPoint(x: size.width / 2 - (a.x + b.x) / 2, y: size.height / 2 - (a.y + b.y) / 2)
                let side: CGFloat = -uy * middle.x + ux * middle.y >= 0 ? 1 : -1
                let bend = side * min(length * 0.14, cell * 0.6)
                let control = CGPoint(x: (a.x + b.x) / 2 - uy * bend, y: (a.y + b.y) / 2 + ux * bend)
                var path = Path()
                path.move(to: start)
                path.addQuadCurve(to: end, control: control)
                let ink = Palette.accent.opacity(l.isStrong ? 0.9 : 0.6)
                context.stroke(path, with: .color(ink), style: StrokeStyle(lineWidth: max(1.2, cell * 0.04), lineCap: .round, dash: l.isStrong ? [] : [cell * 0.09, cell * 0.09]))
                // Pointe : dans quel sens se lit le raisonnement.
                let angle = atan2(end.y - control.y, end.x - control.x), arrow = cell * 0.14
                var head = Path()
                head.move(to: end)
                head.addLine(to: CGPoint(x: end.x - arrow * cos(angle - 0.45), y: end.y - arrow * sin(angle - 0.45)))
                head.addLine(to: CGPoint(x: end.x - arrow * cos(angle + 0.45), y: end.y - arrow * sin(angle + 0.45)))
                head.closeSubpath()
                context.fill(head, with: .color(ink))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

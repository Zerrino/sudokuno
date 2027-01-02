import SudokuKit
import SwiftUI

/// Le bouton principal d'un écran de la campagne, fixé en bas.
struct BottomAction: View {
    let title: String
    var symbol: String?
    let id: String
    let action: () -> Void

    init(_ title: String, symbol: String? = nil, id: String, action: @escaping () -> Void) {
        (self.title, self.symbol, self.id, self.action) = (title, symbol, id, action)
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Text(title).multilineTextAlignment(.center)
                if let symbol { Image(systemName: symbol).accessibilityHidden(true) }
            }
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 36)
        }
        .buttonStyle(.glassProminent)
        .tint(Palette.accentStrong)
        .accessibilityIdentifier(id)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(maxWidth: 640)
        .frame(maxWidth: .infinity)
    }
}

/// Une réponse, une aide ou une annonce.
struct CampaignNoteCard<Actions: View>: View {
    let note: CampaignNote
    @ViewBuilder var actions: Actions

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: note.symbol).font(.title3).foregroundStyle(note.tint).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(note.title).font(.subheadline.weight(.bold))
                if !note.text.isEmpty {
                    Text(note.text).font(.subheadline).foregroundStyle(Palette.secondaryText)
                }
                actions
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Palette.card, in: .rect(cornerRadius: 18, style: .continuous))
    }
}

extension CampaignNoteCard where Actions == EmptyView {
    init(note: CampaignNote) { self.init(note: note) { EmptyView() } }
}

/// La grille de la campagne : chiffres, candidats laissés et retirés, zone ou motif montrés. Mêmes cases que le jeu.
struct CampaignBoard: View {
    let givens: SudokuKit.Grid
    let values: [UInt8]
    /// Candidats ou notes encore là.
    let notes: [UInt16]
    /// Candidats retirés par le joueur : pâles et barrés, pour pouvoir les remettre.
    var removed = [UInt16](repeating: 0, count: 81)
    /// Chiffres posés par le joueur dans cet exercice.
    var placed: Set<Int> = []
    var errors: Set<Int> = []
    var selected: Int?
    var zone: [Int] = []
    /// Motif montré par une aide.
    var marks: ExplainBoard.Marks?
    /// « candidats » dans un exercice, « notes » sur la grille entière.
    var saysCandidates = true
    let onSelect: (Int) -> Void
    @AppStorage(SettingKey.highlightSameDigits) private var highlightSame = true
    @AppStorage(SettingKey.highlightRelated) private var highlightRelated = true

    var body: some View {
        let shown = Set(zone.flatMap { Sudoku.units[$0] })
        let digit = highlightSame ? selected.map { values[$0] } ?? 0 : 0
        BoardFrame { i, size in
            let fill = background(i, shown, digit)
            CellView(value: values[i], notes: notes[i], isGiven: givens[i] != 0, isError: errors.contains(i), background: fill.color, size: size,
                     noteColor: { d in marks?.color(i, d) ?? (d == digit ? Palette.accent : nil) }, ghostNotes: removed[i],
                     ring: selected == i && fill.taken ? Palette.accent : nil)
                .overlay { if removed[i] != 0 { RemovedStrokes(digits: removed[i]) } }
                .onTapGesture { onSelect(i); Haptics.tap() }
                .accessibilityElement()
                .accessibilityLabel(label(i, shown: shown.contains(i) || marks.map { $0.background(i) != .clear } == true))
                .accessibilityAddTraits(selected == i ? [.isButton, .isSelected] : .isButton)
                .accessibilityIdentifier("cell-\(i)")
        }
        .overlay { if let marks, marks.hasDrawing { DrawingLayer(marks: marks) } }
        .cornerDigitForced() // les phrases parlent en chiffres
        .plainNotesForced() // candidats colorés seulement par le motif ou le chiffre choisi
    }

    /// `taken` : le fond dit déjà autre chose, la case choisie est marquée par un contour.
    private func background(_ i: Int, _ shown: Set<Int>, _ digit: UInt8) -> (color: Color, taken: Bool) {
        if errors.contains(i) { return (CellFill.errorFill.color, true) }
        if let c = marks?.background(i), c != .clear { return (c, true) }
        if shown.contains(i) { return (CellFill.hintRegion.color, true) }
        if selected == i { return (CellFill.selection.color, false) }
        if placed.contains(i) { return (CellFill.selection.color, false) }
        if digit != 0, values[i] == digit { return (CellFill.sameDigit.color, false) }
        if highlightRelated, let s = selected, Sudoku.sees(s, i) { return (CellFill.related.color, false) }
        return (.clear, false)
    }

    private func label(_ i: Int, shown: Bool) -> String {
        var parts = [BoardView.cellLabel(i, value: values[i], given: givens[i] != 0, error: errors.contains(i), notes: saysCandidates ? 0 : notes[i])]
        func list(_ m: UInt16) -> String { Sudoku.digits(m).map(String.init).joined(separator: " ") }
        if values[i] == 0, saysCandidates {
            if notes[i] != 0 { parts.append(L("candidats %@", list(notes[i]))) }
            if removed[i] != 0 { parts.append(L("retirés %@", list(removed[i]))) }
        }
        if shown { parts.append(L("en couleur")) }
        return parts.joined(separator: ", ")
    }
}

/// Un trait sur chaque candidat retiré : la pâleur seule se verrait mal.
private struct RemovedStrokes: View {
    let digits: UInt16

    var body: some View {
        Canvas { context, size in
            let cell = size.width, half = cell * 0.12
            for d in Sudoku.digits(digits) {
                let k = Int(d) - 1
                let x = (0.5 + CGFloat(k % 3 - 1) / 3.2) * cell, y = (0.5 + CGFloat(k / 3 - 1) / 3.2) * cell
                var line = Path()
                line.move(to: CGPoint(x: x - half, y: y + half))
                line.addLine(to: CGPoint(x: x + half, y: y - half))
                context.stroke(line, with: .color(Palette.note), style: StrokeStyle(lineWidth: max(1.2, cell * 0.035), lineCap: .round))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Les neuf touches. `state` : ce que fait chaque touche pour la case choisie.
struct CampaignPad: View {
    struct Key {
        var enabled: Bool
        /// Candidat déjà retiré : la touche le remet.
        var struck = false
        var label: String
    }

    let grid: Bool
    /// Touches fines : candidats et notes. Pleines : chiffres à poser.
    let light: Bool
    let key: (UInt8) -> Key
    let action: (UInt8) -> Void

    var body: some View {
        if grid {
            Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                ForEach(0..<3, id: \.self) { r in GridRow { ForEach(1...3, id: \.self) { button(UInt8(r * 3 + $0)) } } }
            }
        } else {
            HStack(spacing: 6) { ForEach(1...9, id: \.self) { button(UInt8($0)) } }
        }
    }

    private func button(_ d: UInt8) -> some View {
        let k = key(d)
        return Button { action(d) } label: {
            PadGlyph(digit: d, size: grid ? 34 : 28, color: light ? Palette.note : Palette.entry, weight: light ? .regular : .semibold)
                .overlay { if k.struck { Capsule().fill(Palette.note).frame(width: 34, height: 2).rotationEffect(.degrees(-45)) } }
                .frame(maxWidth: .infinity, minHeight: grid ? 64 : 54)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .background(Palette.card, in: .rect(cornerRadius: 12, style: .continuous))
        .opacity(k.enabled ? 1 : 0.3)
        .disabled(!k.enabled)
        .accessibilityLabel(k.label)
        .accessibilityIdentifier("key-\(d)")
    }
}

/// Un bouton de la rangée d'actions, comme ceux d'une partie.
struct CampaignControl: View {
    let title: String
    let symbol: String
    let id: String
    var enabled = true
    var active = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: symbol).font(.title3)
                Text(title).font(.caption.weight(.medium)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity, minHeight: 46)
            .foregroundStyle(active ? Palette.accent : .primary)
        }
        .buttonStyle(.glass)
        .disabled(!enabled)
        .accessibilityIdentifier(id)
    }
}

/// Grille, consigne, réponse et touches : en colonne sur iPhone et iPad droit, côte à côte sur iPad couché. La grille et les touches
/// restent toujours à l'écran.
struct CampaignPlayLayout<Head: View, Board: View, Note: View, Controls: View>: View {
    @ViewBuilder let head: Head
    @ViewBuilder let board: Board
    @ViewBuilder let note: Note
    /// `true` : touches en carré (iPad couché).
    @ViewBuilder let controls: (Bool) -> Controls
    @State private var headHeight: CGFloat = 60
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height && geo.size.width > 700
            if wide {
                HStack(alignment: .top, spacing: 28) {
                    board.frame(maxHeight: .infinity)
                    VStack(spacing: 16) {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 16) { head; note }.frame(maxWidth: .infinity, alignment: .leading)
                        }
                        controls(true).dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    }
                    .frame(width: min(400, geo.size.width * 0.38))
                }
                .padding(24)
            } else if typeSize.isAccessibilitySize {
                // Très grand texte : la grille reste entière en haut, la réponse puis la consigne défilent dessous.
                VStack(spacing: 10) {
                    board.frame(height: min(geo.size.width - 32, geo.size.height * 0.46))
                    ScrollView { VStack(alignment: .leading, spacing: 12) { note; head }.frame(maxWidth: .infinity, alignment: .leading) }
                    controls(false).dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .frame(maxWidth: 820)
                .frame(maxWidth: .infinity)
            } else {
                VStack(spacing: 10) {
                    GeometryReader { room in
                        ScrollView {
                            VStack(alignment: .leading, spacing: 10) {
                                head.onGeometryChange(for: CGFloat.self) { $0.size.height } action: { headHeight = $0 }
                                // La grille rétrécit juste de ce que prend la réponse, pour rester entière.
                                board
                                    .frame(height: min(room.size.width, max(room.size.height - headHeight - 18, geo.size.height * 0.34)))
                                    .frame(maxWidth: .infinity)
                                    .padding(.horizontal, 1.5) // le cadre déborde un peu de la grille, le défilement le couperait
                            }
                            .padding(.top, 4)
                            .padding(.bottom, 2)
                        }
                        .scrollBounceBehavior(.basedOnSize)
                    }
                    ViewThatFits(in: .vertical) {
                        note
                        ScrollView { note }
                    }
                    .frame(maxHeight: geo.size.height * 0.34)
                    .fixedSize(horizontal: false, vertical: true)
                    .layoutPriority(1)
                    controls(false).dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
                .frame(maxWidth: geo.size.width > 700 ? 820 : 640)
                .frame(maxWidth: .infinity)
            }
        }
        .background(Palette.background.ignoresSafeArea())
    }
}

/// Un coup expliqué : la grille reste en haut, l'explication du Coach se lit dessous.
struct CampaignExplained<Top: View, Bottom: View>: View {
    let givens: SudokuKit.Grid
    let step: BoardStep
    let solution: SudokuKit.Grid
    @ViewBuilder let top: Top
    @ViewBuilder let bottom: Bottom
    @State private var beat: Int?
    @State private var walked: Int?
    @State private var opened: Tactic?

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height && geo.size.width > 700
            let layout = wide ? AnyLayout(HStackLayout(alignment: .top, spacing: 28)) : AnyLayout(VStackLayout(spacing: 12))
            layout {
                ExplainBoard(givens: givens, step: step, solution: solution, walked: walked, beat: beat)
                    .cornerDigitForced()
                    .plainNotesForced()
                    .frame(maxHeight: wide ? .infinity : geo.size.height * 0.48)
                    .padding(.top, wide ? 0 : 4)
                ScrollView {
                    VStack(spacing: 14) {
                        top
                        if let coach = step.step { explanation(coach) }
                    }
                    .padding(.bottom, 12)
                }
                .safeAreaBar(edge: .bottom) { bottom }
                .frame(width: wide ? min(440, geo.size.width * 0.42) : nil)
            }
            .padding(.horizontal, wide ? 24 : 16)
            .padding(.vertical, wide ? 24 : 0)
            .frame(maxWidth: wide ? .infinity : 640)
            .frame(maxWidth: .infinity)
        }
        .background(Palette.background.ignoresSafeArea())
        .techniqueSheet($opened)
    }

    private func explanation(_ coach: CoachStep) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            // Le nom mène à la fiche, comme dans l'explication d'une grille.
            Button { opened = coach.tactic } label: {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(CoachText.title(coach)).font(.title3.weight(.bold)).multilineTextAlignment(.leading)
                    Image(systemName: "info.circle").font(.body).foregroundStyle(Palette.accent)
                }
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(CoachText.title(coach))
            .accessibilityHint(L("Ouvre la fiche de la technique"))
            .accessibilityIdentifier("explainTechnique")
            StepExplanation(step: coach, beat: $beat, walked: $walked)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

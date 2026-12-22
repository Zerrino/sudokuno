import SwiftUI
import SudokuKit

/// La grille 9×9. Elle reste opaque et nette (pas de Liquid Glass sous les chiffres).
struct BoardView: View {
    @Bindable var session: GameSession
    @AppStorage(SettingKey.highlightConflicts) private var highlightConflicts = true
    @AppStorage(SettingKey.highlightSameDigits) private var highlightSame = true
    @AppStorage(SettingKey.highlightRelated) private var highlightRelated = true
    @AppStorage(SettingKey.showMistakes) private var showMistakes = true
    @AppStorage(SettingKey.bigScreen) private var bigScreen = false

    var body: some View {
        BoardFrame { i, cell in
            CellView(
                value: session.values[i],
                notes: session.notes[i],
                isGiven: session.isGiven(i),
                isError: isError(i),
                background: fill(i).color,
                size: cell,
                bigNotes: bigScreen,
                ring: session.selected == i && isError(i) ? Palette.accent : nil
            )
            .onTapGesture {
                session.select(i)
                Haptics.tap()
            }
            .accessibilityElement()
            .accessibilityLabel(accessibilityLabel(i))
            .accessibilityAddTraits(session.selected == i ? [.isButton, .isSelected] : .isButton)
            .accessibilityIdentifier("cell-\(i)")
        }
    }

    private func isError(_ i: Int) -> Bool {
        guard !session.isGiven(i), session.values[i] != 0 else { return false }
        // Grille ratée : les chiffres faux sont toujours montrés. Mode validation : jamais avant.
        if session.isFailed { return session.isWrong(i) }
        return (showMistakes && session.revealsMistakes && session.isWrong(i)) || (highlightConflicts && session.hasConflict(i))
    }

    private func fill(_ i: Int) -> CellFill {
        var hint: CellFill?
        if let h = session.activeHint {
            if session.hintStage >= 2 && h.cell == i { hint = .hintCell }
            else if session.hintStage >= 2 && h.focus.contains(i) { hint = .hintFocus }
            else if h.region.contains(i) { hint = .hintRegion }
        }
        let s = session.selected
        let v = s.map { session.values[$0] } ?? 0
        return CellFill.resolve(
            isError: isError(i), hint: hint, isSelected: s == i,
            sameDigit: highlightSame && v != 0 && session.values[i] == v,
            related: highlightRelated && s.map { Sudoku.row(i) == Sudoku.row($0) || Sudoku.col(i) == Sudoku.col($0) || Sudoku.box(i) == Sudoku.box($0) } == true)
    }

    private func accessibilityLabel(_ i: Int) -> String {
        Self.cellLabel(i, value: session.values[i], given: session.isGiven(i), error: isError(i), notes: session.notes[i])
    }

    /// Ce que VoiceOver dit d'une case : toujours le chiffre, quel que soit le jeu de symboles affiché.
    static func cellLabel(_ i: Int, value v: UInt8, given: Bool, error: Bool, notes: UInt16) -> String {
        var parts = [L("Ligne %1$lld, colonne %2$lld", Sudoku.row(i) + 1, Sudoku.col(i) + 1)]
        if v != 0 {
            parts.append(given ? L("%lld, donné", Int(v)) : "\(v)")
            if error { parts.append(L("erreur")) }
        } else {
            parts.append(L("vide"))
            let n = Sudoku.digits(notes)
            if !n.isEmpty { parts.append(L("notes %@", n.map(String.init).joined(separator: " "))) }
        }
        return parts.joined(separator: ", ")
    }
}

/// Fond d'une case du jeu. Une erreur montrée garde TOUJOURS son fond rouge pâle, même sélectionnée, même du chiffre
/// sélectionné ou sous un indice : sur la couleur de sélection, le chiffre rouge descendait à 2,8:1. La case sélectionnée
/// est alors marquée par un contour (`CellView.ring`). Contrastes vérifiés par `AppearanceTests.testThemeContrast`.
nonisolated enum CellFill: Equatable {
    case clear, selection, sameDigit, related, errorFill, hintCell, hintFocus, hintRegion

    /// `hint` : `.hintCell`, `.hintFocus` ou `.hintRegion` si un indice met la case en avant.
    static func resolve(isError: Bool, hint: CellFill?, isSelected: Bool, sameDigit: Bool, related: Bool) -> CellFill {
        if isError { return .errorFill }
        if let hint { return hint }
        if isSelected { return .selection }
        if sameDigit { return .sameDigit }
        if related { return .related }
        return .clear
    }

    @MainActor var color: Color {
        switch self {
        case .clear: .clear
        case .selection: Palette.selection
        case .sameDigit: Palette.sameDigit
        case .related: Palette.related
        case .errorFill: Palette.errorFill
        case .hintCell: Palette.hintCell
        case .hintFocus: Palette.hintCell.opacity(0.45)
        case .hintRegion: Palette.hintRegion
        }
    }
}

/// Cadre commun à toutes les grilles (jeu, créateur, explication, replay) : 81 cases carrées, traits et coins arrondis.
/// Le style (Réglages › Apparence) vient de l'environnement (`\.boardAppearance`).
struct BoardFrame<Cell: View>: View {
    /// Contenu d'une case : son index (0-80) et son côté en points.
    @ViewBuilder let cell: (_ index: Int, _ size: CGFloat) -> Cell
    @Environment(\.boardAppearance) private var look

    var body: some View {
        let style = look.style
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            ZStack(alignment: .topLeading) {
                VStack(spacing: 0) {
                    ForEach(0..<9, id: \.self) { r in
                        HStack(spacing: 0) {
                            ForEach(0..<9, id: \.self) { c in
                                cell(r * 9 + c, side / 9)
                                    .environment(\.boardCellIndex, r * 9 + c)
                            }
                        }
                    }
                }
                GridLines(style: style)
                    .allowsHitTesting(false)
            }
            .frame(width: side, height: side)
            .background(Palette.board)
            .clipShape(.rect(cornerRadius: style.cornerRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: style.cornerRadius, style: .continuous).stroke(Palette.gridBold, lineWidth: style.outerWidth))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

struct CellView: View {
    let value: UInt8
    let notes: UInt16
    let isGiven: Bool
    let isError: Bool
    let background: Color
    let size: CGFloat
    /// Mode grand écran : notes plus grosses.
    var bigNotes = false
    /// Replay : couleur de chaque note, et candidats possibles non notés (affichés en pâle).
    var noteColor: ((UInt8) -> Color?)?
    var ghostNotes: UInt16 = 0
    /// Contour de la case sélectionnée quand son fond est déjà pris (erreur : fond rouge pâle gardé).
    var ring: Color? = nil
    @Environment(\.boardAppearance) private var look
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if look.style.roundedCells {
                // Style doux : fond de case arrondi et détaché.
                RoundedRectangle(cornerRadius: size * 0.22, style: .continuous)
                    .fill(background)
                    .padding(size * 0.05)
            } else {
                background
            }
            if let ring {
                RoundedRectangle(cornerRadius: look.style.roundedCells ? size * 0.22 : size * 0.06, style: .continuous)
                    .strokeBorder(ring, lineWidth: max(2, size * 0.06))
                    .padding(look.style.roundedCells ? size * 0.02 : 0)
            }
            if value != 0 {
                GridGlyph(digit: value, given: isGiven, color: isError ? Palette.error : (isGiven ? Palette.given : Palette.entry),
                          size: size, isError: isError)
                    .contentTransition(reduceMotion ? .opacity : .numericText())
                    .transition(Motion.transition(.scale(scale: 0.6).combined(with: .opacity), reduced: reduceMotion))
            } else if notes != 0 || ghostNotes != 0 {
                NotesView(notes: notes, size: size, big: bigNotes, highlight: noteColor, ghost: ghostNotes)
            }
        }
        .frame(width: size, height: size)
        .contentShape(.rect)
        .animation(Motion.animation(.spring(duration: 0.25), reduced: reduceMotion), value: value)
    }
}

struct NotesView: View {
    let notes: UInt16
    let size: CGFloat
    /// Mode grand écran : chiffres plus gros et plus gras.
    var big = false
    /// Couleur d'un candidat mis en avant (explication) ; `nil` = couleur normale des notes.
    var highlight: ((UInt8) -> Color?)?
    /// Chiffres à montrer en pâle sans être notés (replay : candidats que le joueur n'avait pas notés).
    var ghost: UInt16 = 0
    /// Notes en chiffres (police choisie), ou en mini-symboles avec « Notes en symboles ». Chaque note garde sa place
    /// fixe (1 en haut à gauche … 9 en bas à droite).
    @Environment(\.boardAppearance) private var look

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<3, id: \.self) { r in
                HStack(spacing: 0) {
                    ForEach(0..<3, id: \.self) { c in
                        note(UInt8(r * 3 + c + 1))
                            .frame(width: size / 3.2, height: size / 3.2)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func note(_ d: UInt8) -> some View {
        let noted = notes & Sudoku.bit(d) != 0
        let pale = !noted && ghost & Sudoku.bit(d) != 0
        let mark = noted ? highlight?(d) : nil
        // Couleur du chiffre (réglage), sauf dans l'explication où seules les couleurs de l'étape comptent.
        let ink = look.plainNotes ? Palette.note : (look.digitColor(d) ?? Palette.note)
        if (noted || pale) && look.noteSymbolsActive, let art = look.art(d) {
            let box = size / 3.2
            // Mise en avant (replay : vert / rouge) par un fond et un cadre : l'image n'est jamais teintée.
            SymbolImage(art: art, color: ink)
                .frame(width: box * (big ? 0.9 : 0.82), height: box * (big ? 0.9 : 0.82))
                .opacity(pale ? 0.3 : 1)
                .frame(width: box, height: box)
                .background {
                    if let mark {
                        RoundedRectangle(cornerRadius: box * 0.22, style: .continuous).fill(mark.opacity(0.22))
                        RoundedRectangle(cornerRadius: box * 0.22, style: .continuous).strokeBorder(mark, lineWidth: max(1, box * 0.1))
                    }
                }
        } else {
            Text(noted || pale ? "\(d)" : " ")
                .font(.system(size: size * (big ? 0.32 : 0.27), weight: mark != nil ? .heavy : (big ? .semibold : .medium), design: look.font.design))
                .foregroundStyle(pale ? Palette.note.opacity(0.35) : (mark ?? ink))
        }
    }
}

/// Traits de la grille : fins entre les cases, épais entre les blocs.
struct GridLines: View {
    var style: BoardStyle = .classic

    var body: some View {
        Canvas { ctx, size in
            let step = size.width / 9
            for k in 1..<9 {
                let bold = k % 3 == 0
                var path = Path()
                path.move(to: CGPoint(x: CGFloat(k) * step, y: 0))
                path.addLine(to: CGPoint(x: CGFloat(k) * step, y: size.height))
                path.move(to: CGPoint(x: 0, y: CGFloat(k) * step))
                path.addLine(to: CGPoint(x: size.width, y: CGFloat(k) * step))
                // Contrasté : traits fins plus foncés (couleur des traits épais, atténuée) pour la lisibilité.
                let thin = style == .bold ? Palette.gridBold.opacity(0.45) : Palette.gridLine
                ctx.stroke(path, with: .color(bold ? Palette.gridBold : thin), lineWidth: bold ? style.boldWidth : style.thinWidth)
            }
        }
    }
}

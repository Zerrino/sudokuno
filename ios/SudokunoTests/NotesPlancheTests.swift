import SwiftUI
import XCTest
import SudokuKit
@testable import Sudokuno

/// Planche de vérification visuelle (pas une assertion) : cases de notes du replay « Comparer avec les vraies notes »
/// en mini-symboles, à la taille réelle d'une case (40 pt, 48 pt en grand écran) et @3x, en clair et en sombre.
/// Ne tourne que si `SUDOKUNO_PLANCHES` (dossier de sortie) est défini : `TEST_RUNNER_SUDOKUNO_PLANCHES=<dossier> xcodebuild test`.
@MainActor
final class NotesPlancheTests: XCTestCase {
    func testReplayCompareNotesPlanche() throws {
        guard let dir = ProcessInfo.processInfo.environment["SUDOKUNO_PLANCHES"] else { throw XCTSkip("planche seulement à la demande") }
        // Notes 1 2 4 5 7 9 ; vraies possibilités 1 3 5 7 8 : vert = 1 5 7, rouge = 2 4 9, pâles = 3 8.
        let notes: UInt16 = [1, 2, 4, 5, 7, 9].reduce(0) { $0 | Sudoku.bit($1) }
        let possible: UInt16 = [1, 3, 5, 7, 8].reduce(0) { $0 | Sudoku.bit($1) }
        for (name, set) in [("formes", SymbolSet.shapes), ("chiffres", .digits), ("fruits", .fruits)] {
            for scheme in [ColorScheme.light, .dark] {
                var look = BoardAppearance()
                look.symbols = set
                look.noteSymbols = true
                let row = HStack(spacing: 12) {
                    ForEach([40.0, 48.0], id: \.self) { size in
                        CellView(value: 0, notes: notes, isGiven: false, isError: false, background: .clear, size: size,
                                 bigNotes: size > 40,
                                 noteColor: { d in possible & Sudoku.bit(d) != 0 ? Palette.success : Palette.error },
                                 ghostNotes: possible & ~notes)
                            .background(Palette.board)
                            .border(Palette.gridLine)
                    }
                }
                .padding(8)
                .background(Palette.board)
                .environment(\.boardAppearance, look)
                .environment(\.colorScheme, scheme)
                let renderer = ImageRenderer(content: row)
                renderer.scale = 3
                let data = try XCTUnwrap(renderer.uiImage?.pngData())
                try data.write(to: URL(fileURLWithPath: dir).appendingPathComponent("replay-notes-\(name)-\(scheme == .dark ? "sombre" : "clair").png"))
            }
        }
    }
}

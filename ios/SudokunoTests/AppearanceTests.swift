import SwiftUI
import UIKit
import XCTest
import SudokuKit
@testable import Sudokuno

/// Personnalisation (Réglages › Apparence) : contrastes des thèmes, réglages par défaut, symboles = affichage seulement.
@MainActor
final class AppearanceTests: XCTestCase {

    // MARK: - Contraste WCAG

    private func luminance(_ hex: UInt32) -> Double {
        func channel(_ v: UInt32) -> Double {
            let c = Double(v) / 255
            return c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel((hex >> 16) & 0xFF) + 0.7152 * channel((hex >> 8) & 0xFF) + 0.0722 * channel(hex & 0xFF)
    }

    private func ratio(_ a: UInt32, _ b: UInt32) -> Double {
        let (la, lb) = (luminance(a), luminance(b))
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }

    /// Exceptions connues : le thème Indigo est celui d'origine, gardé STRICTEMENT identique (décision du propriétaire).
    /// Ses chiffres saisis sur la case sélectionnée sont sous 4,5:1 (mesuré : 4,26 en clair, 3,61 en sombre).
    private let knownExceptions: Set<String> = ["indigo/clair/entry-selection", "indigo/sombre/entry-selection"]

    func testThemeContrast() {
        var failures: [String] = []
        for theme in ColorTheme.allCases {
            for (mode, c) in [("clair", theme.light), ("sombre", theme.dark)] {
                var checks: [(String, Double, Double)] = []
                for (fgName, fg) in [("given", c.given), ("entry", c.entry)] {
                    for (bgName, bg) in [("board", c.board), ("selection", c.selection), ("related", c.related), ("sameDigit", c.sameDigit)] {
                        checks.append(("\(fgName)-\(bgName)", ratio(fg, bg), 4.5))
                    }
                }
                for (bgName, bg) in [("board", c.board), ("selection", c.selection), ("related", c.related)] {
                    checks.append(("note-\(bgName)", ratio(c.note, bg), 3))
                }
                // Traits épais nettement distincts des traits fins, et du fond.
                checks.append(("gridBold-gridLine", ratio(c.gridBold, c.gridLine), 2))
                checks.append(("gridBold-board", ratio(c.gridBold, c.board), 3))
                // Boutons pleins : texte blanc.
                checks.append(("white-accentStrong", ratio(0xFFFFFF, c.accentStrong), 4.5))

                // Erreur (audit 04, I1-I2) : chiffre rouge, en grand (≥ 3:1). La case sélectionnée en erreur garde le fond
                // rouge pâle (`CellFill`) et la sélection devient un contour (accent, ≥ 3:1 sur ce fond).
                let dark = mode == "sombre"
                let error = dark ? SemanticColors.error.dark : SemanticColors.error.light
                let errorFill = dark ? SemanticColors.errorFill.dark : SemanticColors.errorFill.light
                XCTAssertEqual(CellFill.resolve(isError: true, hint: nil, isSelected: true, sameDigit: true, related: true), .errorFill)
                checks.append(("error-errorFill", ratio(error, errorFill), 3))
                checks.append(("error-selectedCell", ratio(error, hex(CellFill.resolve(isError: true, hint: nil, isSelected: true,
                                                                                        sameDigit: false, related: false), c, dark: dark)), 3))
                checks.append(("error-board", ratio(error, c.board), 3))
                checks.append(("selectionRing-errorFill", ratio(c.accent, errorFill), 3))
                checks.append(("errorFrame-errorFill", ratio(error, errorFill), 3))
                // Pastille du nombre d'indices (I3) : chiffre blanc en `caption2` gras, donc 4,5:1.
                let empty = dark ? SemanticColors.badgeEmpty.dark : SemanticColors.badgeEmpty.light
                checks.append(("hintBadge-white", ratio(0xFFFFFF, c.accentStrong), 4.5))
                checks.append(("hintBadgeEmpty-white", ratio(0xFFFFFF, empty), 4.5))
                for (name, value, minimum) in checks {
                    let key = "\(theme.rawValue)/\(mode)/\(name)"
                    print(String(format: "contraste %@ = %.2f", key, value))
                    if value < minimum && !knownExceptions.contains(key) {
                        failures.append(String(format: "%@ = %.2f < %.1f", key, value, minimum))
                    }
                }
            }
        }
        XCTAssertEqual(failures, [])
    }

    /// Couleur (hex) d'un fond de case pour un thème et un mode.
    private func hex(_ fill: CellFill, _ c: ThemeColors, dark: Bool) -> UInt32 {
        switch fill {
        case .clear: c.board
        case .selection: c.selection
        case .sameDigit: c.sameDigit
        case .related: c.related
        case .errorFill: dark ? SemanticColors.errorFill.dark : SemanticColors.errorFill.light
        case .hintCell: dark ? 0x8A6118 : 0xFFD27A
        case .hintFocus, .hintRegion: dark ? 0x3A2F17 : 0xFFF3DC
        }
    }

    /// Une erreur montrée garde son fond rouge pâle quoi qu'il arrive ; sinon l'ordre d'origine (indice, sélection,
    /// chiffre identique, ligne/colonne/bloc).
    func testCellFillPriority() {
        XCTAssertEqual(CellFill.resolve(isError: true, hint: .hintCell, isSelected: true, sameDigit: true, related: true), .errorFill)
        XCTAssertEqual(CellFill.resolve(isError: false, hint: .hintRegion, isSelected: true, sameDigit: false, related: true), .hintRegion)
        XCTAssertEqual(CellFill.resolve(isError: false, hint: nil, isSelected: true, sameDigit: true, related: true), .selection)
        XCTAssertEqual(CellFill.resolve(isError: false, hint: nil, isSelected: false, sameDigit: true, related: true), .sameDigit)
        XCTAssertEqual(CellFill.resolve(isError: false, hint: nil, isSelected: false, sameDigit: false, related: true), .related)
        XCTAssertEqual(CellFill.resolve(isError: false, hint: nil, isSelected: false, sameDigit: false, related: false), .clear)
    }

    /// Les couleurs de `Palette` viennent bien des valeurs testées.
    func testSemanticColorsMatchPalette() {
        func resolved(_ color: Color, dark: Bool) -> UIColor {
            UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: dark ? .dark : .light))
        }
        XCTAssertEqual(resolved(Palette.error, dark: false), UIColor(hex: SemanticColors.error.light))
        XCTAssertEqual(resolved(Palette.error, dark: true), UIColor(hex: SemanticColors.error.dark))
        XCTAssertEqual(resolved(Palette.errorFill, dark: true), UIColor(hex: SemanticColors.errorFill.dark))
        XCTAssertEqual(resolved(Palette.badgeEmpty, dark: true), UIColor(hex: SemanticColors.badgeEmpty.dark))
    }

    /// VoiceOver (audit 04, I7 c) : cases et blocs dits en clair, le texte affiché garde « L2C5 » et « le bloc 1 ».
    func testSpokenCellsAndBoxes() {
        L10n.apply(.fr)
        XCTAssertEqual(StepText.cell(13), "L2C5")
        XCTAssertEqual(StepText.spoken { StepText.cell(13) }, "ligne 2, colonne 5")
        XCTAssertEqual(StepText.spoken { StepText.unit(18) }, "le bloc en haut à gauche")
        XCTAssertEqual(StepText.unit(18), "le bloc 1")
        XCTAssertFalse(StepText.speaking, "le mode VoiceOver ne doit pas rester actif")
        L10n.apply(.en)
        XCTAssertEqual(StepText.spoken { StepText.cell(80) }, "row 9, column 9")
        L10n.apply(.fr)
    }

    /// Le thème par défaut est le rendu d'origine, valeur par valeur.
    func testIndigoIsUnchanged() {
        XCTAssertEqual(ColorTheme.indigo.light, ThemeColors(background: 0xF3F2FA, card: 0xFFFFFF, board: 0xFFFFFF, gridLine: 0xD6D4E6,
                                                            gridBold: 0x3A3D9E, given: 0x17172B, entry: 0x4B3FD9, note: 0x6E6C85,
                                                            selection: 0xC9C4FF, related: 0xEFEDFB, sameDigit: 0xDDD9FF, accent: 0x4B3FD9,
                                                            accentStrong: 0x4B3FD9, secondaryText: 0x6B6982))
        XCTAssertEqual(ColorTheme.indigo.dark, ThemeColors(background: 0x0F0F17, card: 0x1B1A27, board: 0x1B1A27, gridLine: 0x34334A,
                                                           gridBold: 0x7C77E6, given: 0xEDECFA, entry: 0xA49DFF, note: 0x9C9AB5,
                                                           selection: 0x463F9C, related: 0x24233A, sameDigit: 0x343070, accent: 0xA49DFF,
                                                           accentStrong: 0x5B4FE6, secondaryText: 0x9C9AB5))
    }

    /// Les couleurs du thème passent par le trait UIKit (résolues hors du fil principal comme le fait SwiftUI).
    func testThemedColorFollowsTrait() async {
        let color = Palette.gridBold
        let resolved = await Task.detached {
            let board = UIColor(color)
            return ColorTheme.allCases.map { theme in
                board.resolvedColor(with: UITraitCollection { traits in
                    traits.userInterfaceStyle = .light
                    traits[ColorThemeTrait.self] = theme
                })
            }
        }.value
        XCTAssertEqual(resolved, ColorTheme.allCases.map { UIColor(hex: $0.light.gridBold) })
        // Sans trait : Indigo.
        XCTAssertEqual(UIColor(Palette.gridBold).resolvedColor(with: UITraitCollection(userInterfaceStyle: .dark)), UIColor(hex: 0x7C77E6))
    }

    func testSixDistinctThemes() {
        XCTAssertEqual(ColorTheme.allCases.count, 6)
        XCTAssertEqual(Set(ColorTheme.allCases.map(\.light.entry)).count, 6)
        XCTAssertEqual(Set(ColorTheme.allCases.map(\.dark.gridBold)).count, 6)
    }

    // MARK: - Réglages

    func testDefaultsAreTheOriginalLook() {
        SettingKey.registerDefaults()
        let keys = [SettingKey.colorTheme, SettingKey.boardStyle, SettingKey.digitFont, SettingKey.symbolSet, SettingKey.cornerDigit]
        let suite = UserDefaults(suiteName: "AppearanceTests")!
        suite.removePersistentDomain(forName: "AppearanceTests")
        let registered = UserDefaults.standard.volatileDomain(forName: UserDefaults.registrationDomain)
        XCTAssertEqual(registered[SettingKey.colorTheme] as? String, "indigo")
        XCTAssertEqual(registered[SettingKey.boardStyle] as? String, "classic")
        XCTAssertEqual(registered[SettingKey.digitFont] as? String, "rounded")
        XCTAssertEqual(registered[SettingKey.symbolSet] as? String, "digits")
        XCTAssertEqual(registered[SettingKey.cornerDigit] as? Bool, true)
        XCTAssertEqual(Set(keys).count, 5)
        let look = BoardAppearance()
        XCTAssertEqual(look.style, .classic)
        XCTAssertEqual(look.font, .rounded)
        XCTAssertEqual(look.symbols, .digits)
        XCTAssertFalse(look.showsCornerDigit, "pas de petit chiffre avec les chiffres")
        XCTAssertEqual(BoardStyle.classic.cornerRadius, 14)
        XCTAssertEqual(BoardStyle.classic.outerWidth, 2.5)
        XCTAssertEqual(BoardStyle.classic.thinWidth, 0.75)
        XCTAssertEqual(BoardStyle.classic.boldWidth, 2)
    }

    func testStylesKeepThickLinesThicker() {
        for style in BoardStyle.allCases {
            XCTAssertGreaterThanOrEqual(style.boldWidth / style.thinWidth, 2, style.rawValue)
        }
    }

    /// Les symboles ne touchent ni le fichier d'état ni les codes : aucune clé d'apparence dans une sauvegarde.
    func testAppearanceIsNotPersistedInState() throws {
        let puzzle = PuzzleFactory.make(PuzzleCode(string: "SKN1-M-0000-0000-00C1-SS")!)
        let session = GameSession(puzzle: puzzle, mode: .level, hintsEnabled: true, strict: false)
        let json = String(data: try JSONEncoder().encode(session.snapshot), encoding: .utf8)!
        for word in ["symbol", "theme", "colorTheme", "boardStyle", "digitFont", "cornerDigit"] {
            XCTAssertFalse(json.contains(word), word)
        }
    }

    // MARK: - Symboles

    func testEverySymbolHasAnImage() {
        for set in SymbolSet.allCases where set != .digits {
            for d: UInt8 in 1...9 {
                let name = set.imageName(d)
                XCTAssertNotNil(name.flatMap { UIImage(named: $0) }, "\(set.rawValue) \(d)")
            }
        }
        XCTAssertNil(SymbolSet.digits.imageName(5))
    }

    /// VoiceOver lit toujours le chiffre : l'étiquette d'une case ne dépend pas du jeu de symboles.
    func testVoiceOverReadsTheDigit() {
        L10n.apply(.fr)
        XCTAssertEqual(BoardView.cellLabel(10, value: 7, given: false, error: false, notes: 0), "Ligne 2, colonne 2, 7")
        XCTAssertEqual(BoardView.cellLabel(0, value: 3, given: true, error: false, notes: 0), "Ligne 1, colonne 1, 3, donné")
        XCTAssertEqual(BoardView.cellLabel(1, value: 0, given: false, error: false, notes: Sudoku.bit(2) | Sudoku.bit(9)),
                       "Ligne 1, colonne 2, vide, notes 2 9")
    }
}

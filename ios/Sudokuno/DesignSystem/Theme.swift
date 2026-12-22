import SwiftUI
import UIKit

extension UIColor {
    nonisolated convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }
}

extension Color {
    /// Couleur qui s'adapte au mode clair / sombre (la même dans tous les thèmes : couleurs à valeur de sens).
    init(light: UInt32, dark: UInt32) {
        // SwiftUI peut résoudre la couleur sur son thread de rendu.
        self.init(uiColor: UIColor { @Sendable traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }

    /// Couleur du thème choisi (Réglages › Apparence), en clair ou en sombre. Le thème arrive par le trait
    /// `ColorThemeTrait`, relié à l'environnement SwiftUI (`\.colorTheme`) : changer de thème recolore tout
    /// l'écran sans le reconstruire.
    init(themed pick: @escaping @Sendable (ThemeColors) -> UInt32) {
        self.init(uiColor: UIColor { @Sendable traits in
            let theme = traits[ColorThemeTrait.self]
            return UIColor(hex: pick(traits.userInterfaceStyle == .dark ? theme.dark : theme.light))
        })
    }
}

/// Couleurs sémantiques de Sudokuno (clair / sombre). Celles qui portent un sens (erreur, indice, succès, flamme,
/// gel) sont les mêmes dans tous les thèmes ; les autres suivent le thème de couleurs.
enum Palette {
    static let background = Color(themed: { $0.background })
    static let card = Color(themed: { $0.card })
    static let board = Color(themed: { $0.board })
    static let gridLine = Color(themed: { $0.gridLine })
    static let gridBold = Color(themed: { $0.gridBold })
    static let given = Color(themed: { $0.given })
    static let entry = Color(themed: { $0.entry })
    static let note = Color(themed: { $0.note })
    static let selection = Color(themed: { $0.selection })
    static let related = Color(themed: { $0.related })
    static let sameDigit = Color(themed: { $0.sameDigit })
    static let error = Color(SemanticColors.error)
    static let errorFill = Color(SemanticColors.errorFill)
    static let hintRegion = Color(light: 0xFFF3DC, dark: 0x3A2F17)
    static let hintCell = Color(light: 0xFFD27A, dark: 0x8A6118)
    /// Pastille du nombre d'indices quand il n'en reste plus : gris assez foncé pour un chiffre blanc (4,5:1).
    static let badgeEmpty = Color(SemanticColors.badgeEmpty)
    static let accent = Color(themed: { $0.accent })
    /// Fond des boutons pleins : assez foncé pour un texte blanc lisible, même en mode sombre.
    static let accentStrong = Color(themed: { $0.accentStrong })
    static let secondaryText = Color(themed: { $0.secondaryText })
    static let flameStart = Color(light: 0xFF4D2E, dark: 0xFF5A3C)
    static let flameEnd = Color(light: 0xFFB23F, dark: 0xFFC05A)
    static let freeze = Color(light: 0x2E9BE6, dark: 0x5DB8FF)
    static let success = Color(light: 0x1F9D55, dark: 0x4ADE80)

    static var flame: LinearGradient {
        LinearGradient(colors: [flameEnd, flameStart], startPoint: .top, endPoint: .bottom)
    }
}

/// Couleurs à valeur de sens, les mêmes dans tous les thèmes, en hexadécimal (clair, sombre) : lues aussi par les tests
/// de contraste (`AppearanceTests.testThemeContrast`).
nonisolated enum SemanticColors {
    static let error: (light: UInt32, dark: UInt32) = (0xD93A40, 0xFF6B70)
    static let errorFill: (light: UInt32, dark: UInt32) = (0xFDE3E4, 0x4A1D22)
    static let badgeEmpty: (light: UInt32, dark: UInt32) = (0x636366, 0x636366)
}

extension Color {
    init(_ pair: (light: UInt32, dark: UInt32)) { self.init(light: pair.light, dark: pair.dark) }
}

/// Les couleurs d'un thème dans un mode (clair ou sombre), en hexadécimal.
nonisolated struct ThemeColors: Sendable, Equatable {
    var background, card, board, gridLine, gridBold, given, entry, note, selection, related, sameDigit,
        accent, accentStrong, secondaryText: UInt32
}

/// Thème de couleurs (Réglages › Apparence). Indigo est le thème d'origine, gardé à l'identique.
/// Tous sont gratuits et disponibles dès l'installation.
nonisolated enum ColorTheme: String, CaseIterable, Identifiable, Sendable {
    case indigo, ocean, forest, sand, rose, graphite
    var id: String { rawValue }

    var light: ThemeColors {
        switch self {
        case .indigo: ThemeColors(background: 0xF3F2FA, card: 0xFFFFFF, board: 0xFFFFFF, gridLine: 0xD6D4E6, gridBold: 0x3A3D9E,
                                  given: 0x17172B, entry: 0x4B3FD9, note: 0x6E6C85, selection: 0xC9C4FF, related: 0xEFEDFB,
                                  sameDigit: 0xDDD9FF, accent: 0x4B3FD9, accentStrong: 0x4B3FD9, secondaryText: 0x6B6982)
        case .ocean: ThemeColors(background: 0xEEF5F8, card: 0xFFFFFF, board: 0xFFFFFF, gridLine: 0xCCDEE6, gridBold: 0x0E5C7A,
                                 given: 0x0F2530, entry: 0x075A7E, note: 0x5A707B, selection: 0xB5DFF0, related: 0xE7F3F8,
                                 sameDigit: 0xCFE9F4, accent: 0x0A6A94, accentStrong: 0x0A6A94, secondaryText: 0x5A707B)
        case .forest: ThemeColors(background: 0xF0F5EE, card: 0xFFFFFF, board: 0xFFFFFF, gridLine: 0xD0DDCB, gridBold: 0x2F6B3A,
                                  given: 0x16221A, entry: 0x1F6226, note: 0x5F7160, selection: 0xC2E2BE, related: 0xECF4EA,
                                  sameDigit: 0xD5EBD1, accent: 0x2A7330, accentStrong: 0x2A7330, secondaryText: 0x5F7160)
        case .sand: ThemeColors(background: 0xF6F1E7, card: 0xFFFDF8, board: 0xFFFFFF, gridLine: 0xE2D6C0, gridBold: 0x8A5A1F,
                                given: 0x2B2116, entry: 0x7E3F08, note: 0x74644F, selection: 0xE3CDA6, related: 0xF0E9DC,
                                sameDigit: 0xEADBC0, accent: 0x93520F, accentStrong: 0x93520F, secondaryText: 0x726450)
        case .rose: ThemeColors(background: 0xFAF0F3, card: 0xFFFFFF, board: 0xFFFFFF, gridLine: 0xEBD1DA, gridBold: 0xA3315F,
                                given: 0x2A1520, entry: 0x8A2F86, note: 0x7A606C, selection: 0xF4C4D6, related: 0xFBEDF2,
                                sameDigit: 0xF6DAE5, accent: 0xA82E62, accentStrong: 0xA82E62, secondaryText: 0x7A606C)
        case .graphite: ThemeColors(background: 0xF1F1F2, card: 0xFFFFFF, board: 0xFFFFFF, gridLine: 0xD4D5D9, gridBold: 0x3A3D44,
                                    given: 0x111214, entry: 0x284F86, note: 0x696C73, selection: 0xCBD0D8, related: 0xEEEFF1,
                                    sameDigit: 0xDDE1E7, accent: 0x3E4A5C, accentStrong: 0x3E4A5C, secondaryText: 0x686B72)
        }
    }

    var dark: ThemeColors {
        switch self {
        case .indigo: ThemeColors(background: 0x0F0F17, card: 0x1B1A27, board: 0x1B1A27, gridLine: 0x34334A, gridBold: 0x7C77E6,
                                  given: 0xEDECFA, entry: 0xA49DFF, note: 0x9C9AB5, selection: 0x463F9C, related: 0x24233A,
                                  sameDigit: 0x343070, accent: 0xA49DFF, accentStrong: 0x5B4FE6, secondaryText: 0x9C9AB5)
        case .ocean: ThemeColors(background: 0x09141A, card: 0x13232B, board: 0x13232B, gridLine: 0x29404A, gridBold: 0x3FA9D1,
                                 given: 0xE6F3F8, entry: 0x7FD0F0, note: 0x8FA9B4, selection: 0x1E5870, related: 0x1A2F38,
                                 sameDigit: 0x1C4555, accent: 0x7FD0F0, accentStrong: 0x1C7399, secondaryText: 0x8FA9B4)
        case .forest: ThemeColors(background: 0x0C120D, card: 0x172019, board: 0x172019, gridLine: 0x2E3C30, gridBold: 0x6BBF75,
                                  given: 0xE8F2E8, entry: 0x8FD694, note: 0x98AB99, selection: 0x2D5932, related: 0x1E2B20,
                                  sameDigit: 0x27482B, accent: 0x8FD694, accentStrong: 0x2A7330, secondaryText: 0x98AB99)
        case .sand: ThemeColors(background: 0x14100A, card: 0x221C14, board: 0x221C14, gridLine: 0x3E3426, gridBold: 0xD29A4E,
                                given: 0xF5ECDD, entry: 0xF0B870, note: 0xB3A48E, selection: 0x5A4120, related: 0x2E261B,
                                sameDigit: 0x47361F, accent: 0xF0B870, accentStrong: 0x8E4F12, secondaryText: 0xB3A48E)
        case .rose: ThemeColors(background: 0x160D11, card: 0x26171E, board: 0x26171E, gridLine: 0x45303A, gridBold: 0xE07AA5,
                                given: 0xF8E8EF, entry: 0xE3A6E6, note: 0xB89AA8, selection: 0x692E49, related: 0x33202A,
                                sameDigit: 0x4C2A3A, accent: 0xF08DB8, accentStrong: 0xA32E62, secondaryText: 0xB89AA8)
        case .graphite: ThemeColors(background: 0x0E0F11, card: 0x1C1D20, board: 0x1C1D20, gridLine: 0x35373C, gridBold: 0x9EA3AD,
                                    given: 0xF1F2F4, entry: 0xA9C3EA, note: 0x9A9DA4, selection: 0x42464F, related: 0x26282C,
                                    sameDigit: 0x3A3D44, accent: 0xC9CED8, accentStrong: 0x4A5363, secondaryText: 0x9A9DA4)
        }
    }
}

/// Trait UIKit qui porte le thème de couleurs jusqu'aux couleurs dynamiques (`Color(themed:)`).
nonisolated struct ColorThemeTrait: UITraitDefinition {
    static let defaultValue = ColorTheme.indigo
    static let affectsColorAppearance = true
    static let name = "SudokunoColorTheme"
    static let identifier = "com.alexafer.sudokuno.colorTheme"
}

/// Clé d'environnement reliée au trait : `.environment(\.colorTheme, …)` à la racine suffit.
nonisolated struct ColorThemeKey: EnvironmentKey, UITraitBridgedEnvironmentKey {
    static let defaultValue = ColorTheme.indigo
    static func read(from traitCollection: UITraitCollection) -> ColorTheme { traitCollection[ColorThemeTrait.self] }
    static func write(to mutableTraits: inout any UIMutableTraits, value: ColorTheme) { mutableTraits[ColorThemeTrait.self] = value }
}

extension EnvironmentValues {
    var colorTheme: ColorTheme {
        get { self[ColorThemeKey.self] }
        set { self[ColorThemeKey.self] = newValue }
    }
}

extension Font {
    /// Chiffres de la grille : SF Pro Rounded (police « Arrondie », celle d'origine), chasse fixe.
    static func gridDigit(size: CGFloat, given: Bool, design: Font.Design = .rounded) -> Font {
        .system(size: size, weight: given ? .semibold : .medium, design: design).monospacedDigit()
    }
}

/// Réglages › Accessibilité › Mouvement › « Réduire les animations » : un fondu court remplace ressorts, glissements,
/// zooms et rebonds. Dans un `body`, lire plutôt `@Environment(\.accessibilityReduceMotion)` (redessin immédiat).
enum Motion {
    static var reduced: Bool { UIAccessibility.isReduceMotionEnabled }

    /// Animation d'un changement d'état ; un fondu court si les animations sont réduites.
    static func animation(_ normal: Animation, reduced: Bool = Motion.reduced) -> Animation {
        reduced ? .easeInOut(duration: 0.2) : normal
    }

    /// Apparition d'une vue : glissement ou zoom, ou fondu seul.
    static func transition(_ normal: AnyTransition, reduced: Bool) -> AnyTransition { reduced ? .opacity : normal }
}

/// Carte arrondie utilisée sur l'accueil.
struct CardBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(Palette.card, in: .rect(cornerRadius: 22, style: .continuous))
            .shadow(color: .black.opacity(0.06), radius: 12, y: 4)
    }
}

extension View {
    func card() -> some View { modifier(CardBackground()) }
}

extension String {
    /// « mardi 10 novembre 2026 » → « Mardi 10 novembre 2026 » (seule la première lettre).
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}

enum TimeFormat {
    /// 402 → « 6:42 », 3725 → « 1:02:05 »
    static func clock(_ seconds: Int) -> String {
        let h = seconds / 3600, m = (seconds % 3600) / 60, s = seconds % 60
        return h > 0 ? String(format: "%d:%02d:%02d", h, m, s) : String(format: "%d:%02d", m, s)
    }
}

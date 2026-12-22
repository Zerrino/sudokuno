import SwiftUI
import UIKit

// Personnalisation (Réglages › Apparence) : gratuite, tout est disponible dès l'installation, sans condition de région,
// de date ni de configuration à distance. Affichage seulement : le moteur, les codes de grille, la sauvegarde et le
// score ne savent rien des thèmes, styles ni symboles (réglages dans `UserDefaults`, jamais dans le fichier d'état).

extension ColorTheme {
    @MainActor var label: String {
        switch self {
        case .indigo: L("Indigo")
        case .ocean: L("Océan")
        case .forest: L("Forêt")
        case .sand: L("Sable")
        case .rose: L("Rose")
        case .graphite: L("Graphite")
        }
    }
}

/// Style de grille. Classique = le rendu d'origine.
nonisolated enum BoardStyle: String, CaseIterable, Identifiable, Sendable {
    case classic, bold, soft
    var id: String { rawValue }

    /// Rayon des coins du cadre.
    var cornerRadius: CGFloat {
        switch self {
        case .classic: 14
        case .bold: 8
        case .soft: 22
        }
    }

    /// Trait du cadre.
    var outerWidth: CGFloat {
        switch self {
        case .classic: 2.5
        case .bold: 3.5
        case .soft: 2
        }
    }

    /// Traits fins (entre les cases).
    var thinWidth: CGFloat {
        switch self {
        case .classic: 0.75
        case .bold: 1.25
        case .soft: 0.75
        }
    }

    /// Traits épais (entre les blocs).
    var boldWidth: CGFloat {
        switch self {
        case .classic: 2
        case .bold: 3.5
        case .soft: 2
        }
    }

    /// Doux : le fond d'une case mise en avant (sélection, chiffres identiques…) est un carré arrondi détaché.
    var roundedCells: Bool { self == .soft }

    @MainActor var label: String {
        switch self {
        case .classic: L("Classique")
        case .bold: L("Contrasté")
        case .soft: L("Doux")
        }
    }
}

/// Police des chiffres de la grille. Arrondie = la police d'origine (SF Pro Rounded).
nonisolated enum DigitFont: String, CaseIterable, Identifiable, Sendable {
    case rounded, serif, mono
    var id: String { rawValue }

    var design: Font.Design {
        switch self {
        case .rounded: .rounded
        case .serif: .serif
        case .mono: .monospaced
        }
    }

    @MainActor var label: String {
        switch self {
        case .rounded: L("Arrondie")
        case .serif: L("Sérif")
        case .mono: L("Monospace")
        }
    }
}

/// Jeu de symboles fourni avec l'app, dessiné à la place des chiffres 1-9 dans les cases et sur le pavé. Les indices,
/// les explications et VoiceOver restent en chiffres. Sets personnels : `CustomSymbolLibrary`.
nonisolated enum SymbolSet: String, CaseIterable, Identifiable, Sendable {
    case digits, shapes, fruits, animals, cats
    var id: String { rawValue }

    /// Nom de l'image du chiffre `d` (1-9) dans le catalogue d'assets, `nil` pour les chiffres.
    func imageName(_ d: UInt8) -> String? {
        self == .digits ? nil : "sym-\(rawValue)-\(d)"
    }

    /// Formes : dessin d'une seule couleur, qui prend la couleur du chiffre (thème, donné, joueur, erreur).
    var isTemplate: Bool { self == .shapes }

    @MainActor var label: String {
        switch self {
        case .digits: L("Chiffres")
        case .shapes: L("Formes")
        case .fruits: L("Fruits")
        case .animals: L("Animaux")
        case .cats: L("Chats")
        }
    }
}

/// « Notes en symboles » : un choix par set (valeur du réglage `symbolSet`), avec une valeur par défaut propre au set.
/// Activé d'office pour Formes et pour les sets personnels ; désactivé pour Fruits, Animaux et Chats, illisibles en
/// tout petit. Stocké dans `SettingKey.noteSymbols` sous la forme « shapes=1;fruits=0;custom:<id>=1 ».
nonisolated enum NoteSymbolsSetting {
    static func defaultValue(forSet value: String) -> Bool {
        if value.hasPrefix("custom:") { return true }
        return SymbolSet(rawValue: value) == .shapes
    }

    static func parse(_ stored: String) -> [String: Bool] {
        var out: [String: Bool] = [:]
        for part in stored.split(separator: ";") {
            let kv = part.split(separator: "=", maxSplits: 1)
            if kv.count == 2 { out[String(kv[0])] = kv[1] == "1" }
        }
        return out
    }

    static func value(forSet value: String, stored: String) -> Bool {
        parse(stored)[value] ?? defaultValue(forSet: value)
    }

    static func setting(_ on: Bool, forSet value: String, stored: String) -> String {
        var all = parse(stored)
        all[value] = on
        return all.keys.sorted().map { "\($0)=\(all[$0]! ? 1 : 0)" }.joined(separator: ";")
    }
}

/// Couleurs des chiffres (Réglages › Apparence › Couleurs des chiffres) : une couleur par chiffre, choisie par le
/// joueur ou prise dans une palette. Désactivé par défaut. Stocké dans `SettingKey.digitColors` (« RRGGBB,… » × 9).
nonisolated enum DigitPalette: String, CaseIterable, Identifiable, Sendable {
    case rainbow, okabeIto, jewel
    var id: String { rawValue }

    /// Teintes ramenées dans la bande de luminance où le contraste est d'au moins 3:1 sur le fond de grille de chaque
    /// thème, en clair comme en sombre (calcul : `AppearanceTests.testDigitPalettesAreReadableEverywhere`).
    var colors: [UInt32] {
        switch self {
        case .rainbow: [0xD31F1B, 0xC97000, 0x8F7700, 0x43A147, 0x007B8A, 0x1A84E0, 0x8561D0, 0xE95188, 0x957469]
        case .okabeIto: [0x906400, 0x1B8ECF, 0x008A64, 0x9A900C, 0x0075B6, 0xD45E00, 0xBC4E8B, 0x898989, 0xA4713F]
        case .jewel: [0xD01A62, 0xBA5FE0, 0x6271D0, 0x0295E4, 0x007E6F, 0x5D8E32, 0x777A1D, 0xD66C00, 0xA17060]
        }
    }

    @MainActor var label: String {
        switch self {
        case .rainbow: L("Arc-en-ciel")
        case .okabeIto: L("Daltonisme (Okabe-Ito)")
        case .jewel: L("Pierres précieuses")
        }
    }
}

nonisolated enum DigitColors {
    /// Seuil d'avertissement : 3:1, le minimum WCAG pour un grand texte et pour un élément graphique (chiffres de la
    /// grille, symboles).
    static let minimumContrast = 3.0

    static func encode(_ colors: [UInt32]) -> String { colors.map { String(format: "%06X", $0) }.joined(separator: ",") }

    static func decode(_ text: String) -> [UInt32] {
        let parsed = text.split(separator: ",").compactMap { UInt32($0, radix: 16) }
        return parsed.count == 9 ? parsed : DigitPalette.rainbow.colors
    }

    static func luminance(_ hex: UInt32) -> Double {
        func channel(_ v: UInt32) -> Double {
            let c = Double(v) / 255
            return c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel((hex >> 16) & 0xFF) + 0.7152 * channel((hex >> 8) & 0xFF) + 0.0722 * channel(hex & 0xFF)
    }

    static func contrast(_ a: UInt32, _ b: UInt32) -> Double {
        let (la, lb) = (luminance(a), luminance(b))
        return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
    }

    /// Contraste d'une couleur avec le fond de grille du thème, en clair puis en sombre.
    static func contrast(_ hex: UInt32, on theme: ColorTheme) -> (light: Double, dark: Double) {
        (contrast(hex, theme.light.board), contrast(hex, theme.dark.board))
    }

    static func hex(_ color: Color) -> UInt32 {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: .light)).getRed(&r, green: &g, blue: &b, alpha: &a)
        func c(_ v: CGFloat) -> UInt32 { UInt32(max(0, min(255, (v * 255).rounded()))) }
        return c(r) << 16 | c(g) << 8 | c(b)
    }
}

/// Image d'un symbole : un asset de l'app (vectoriel) ou une image d'un set personnel.
nonisolated enum SymbolArt {
    case asset(String, template: Bool)
    case bitmap(UIImage)
}

/// Tout ce qui change le dessin d'une grille, lu une fois à la racine et passé par l'environnement.
nonisolated struct BoardAppearance: Equatable, Sendable {
    var style: BoardStyle = .classic
    var font: DigitFont = .rounded
    var symbols: SymbolSet = .digits
    /// Set personnel choisi (complet) ; remplace `symbols`.
    var custom: CustomSymbolImages?
    /// « Petit chiffre dans le coin » (activé par défaut), seulement utile avec un jeu de symboles.
    var cornerDigit = true
    /// « Notes en symboles » pour le set choisi.
    var noteSymbols = false
    /// Couleurs des chiffres 1-9 (`nil` : désactivé, rendu d'origine).
    var digitColors: [UInt32]?
    /// Explication : notes toujours en chiffres, couleurs de l'étape seulement.
    var plainNotes = false

    var usesSymbols: Bool { custom != nil || symbols != .digits }
    var showsCornerDigit: Bool { usesSymbols && cornerDigit }
    var noteSymbolsActive: Bool { usesSymbols && noteSymbols && !plainNotes }
    /// Les symboles prennent la couleur du chiffre (Formes).
    var isTemplate: Bool { custom == nil && symbols.isTemplate }

    func art(_ d: UInt8) -> SymbolArt? {
        if let custom, (1...9).contains(d) { return .bitmap(custom.images[Int(d) - 1]) }
        return symbols.imageName(d).map { .asset($0, template: symbols.isTemplate) }
    }

    func digitColor(_ d: UInt8) -> Color? {
        guard let digitColors, (1...9).contains(d) else { return nil }
        return Color(uiColor: UIColor(hex: digitColors[Int(d) - 1]))
    }

    /// Explication, replay : le symbole est toujours accompagné de son chiffre (les textes parlent en chiffres).
    var withCornerDigit: BoardAppearance {
        var copy = self
        copy.cornerDigit = true
        return copy
    }
}

private nonisolated struct BoardAppearanceKey: EnvironmentKey {
    static let defaultValue = BoardAppearance()
}

extension EnvironmentValues {
    var boardAppearance: BoardAppearance {
        get { self[BoardAppearanceKey.self] }
        set { self[BoardAppearanceKey.self] = newValue }
    }

    /// Index de la case dans `BoardFrame` : les cases des coins écartent leurs marques du coin arrondi du cadre.
    @Entry var boardCellIndex: Int? = nil
}

/// Lit les réglages d'apparence et les passe à toute la vue (racine de l'app et partie en plein écran).
struct AppearanceEnvironment: ViewModifier {
    @AppStorage(SettingKey.colorTheme) private var colorTheme = ColorTheme.indigo.rawValue
    @AppStorage(SettingKey.boardStyle) private var boardStyle = BoardStyle.classic.rawValue
    @AppStorage(SettingKey.digitFont) private var digitFont = DigitFont.rounded.rawValue
    @AppStorage(SettingKey.symbolSet) private var symbolSet = SymbolSet.digits.rawValue
    @AppStorage(SettingKey.cornerDigit) private var cornerDigit = true
    @AppStorage(SettingKey.noteSymbols) private var noteSymbols = ""
    @AppStorage(SettingKey.digitColorsEnabled) private var colorsOn = false
    @AppStorage(SettingKey.digitColors) private var colors = ""
    private var library = CustomSymbolLibrary.shared

    func body(content: Content) -> some View {
        content
            .onAppear { Self.applyToWindows(ColorTheme(rawValue: colorTheme) ?? .indigo) }
            .onChange(of: colorTheme) { _, new in Self.applyToWindows(ColorTheme(rawValue: new) ?? .indigo) }
            .environment(\.colorTheme, ColorTheme(rawValue: colorTheme) ?? .indigo)
            .environment(\.boardAppearance, look)
    }

    private var look: BoardAppearance {
        // Set personnel introuvable ou incomplet : on dessine des chiffres.
        let custom = CustomSymbolLibrary.id(fromSetting: symbolSet).flatMap(library.images)
        return BoardAppearance(style: BoardStyle(rawValue: boardStyle) ?? .classic,
                               font: DigitFont(rawValue: digitFont) ?? .rounded,
                               symbols: SymbolSet(rawValue: symbolSet) ?? .digits,
                               custom: custom,
                               cornerDigit: cornerDigit,
                               noteSymbols: NoteSymbolsSetting.value(forSet: symbolSet, stored: noteSymbols),
                               digitColors: colorsOn ? DigitColors.decode(colors) : nil)
    }

    static func applyToWindows(_ theme: ColorTheme) {
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows { window.traitOverrides[ColorThemeTrait.self] = theme }
        }
    }
}

/// Explication et replay : le symbole s'affiche toujours avec son petit chiffre.
private struct CornerDigitForced: ViewModifier {
    @Environment(\.boardAppearance) private var look
    func body(content: Content) -> some View {
        content.environment(\.boardAppearance, look.withCornerDigit)
    }
}

/// Explication : les candidats restent des chiffres, colorés seulement par l'étape (les phrases parlent en chiffres).
private struct PlainNotesForced: ViewModifier {
    @Environment(\.boardAppearance) private var look
    func body(content: Content) -> some View {
        var copy = look
        copy.plainNotes = true
        return content.environment(\.boardAppearance, copy)
    }
}

extension View {
    func appearanceEnvironment() -> some View { modifier(AppearanceEnvironment()) }
    func cornerDigitForced() -> some View { modifier(CornerDigitForced()) }
    func plainNotesForced() -> some View { modifier(PlainNotesForced()) }
}

/// Un chiffre de la grille ou son symbole. Affichage seulement : l'étiquette VoiceOver de la case dit toujours le chiffre.
struct GridGlyph: View {
    @Environment(\.boardAppearance) private var look
    @Environment(\.boardCellIndex) private var index
    let digit: UInt8
    let given: Bool
    let color: Color
    /// Côté de la case.
    let size: CGFloat
    /// Erreur montrée : chiffre (ou symbole) rouge ET cadre rouge autour, quel que soit le style. Le cadre ne dépend pas
    /// de la couleur : un joueur daltonien voit l'erreur même quand le rouge se confond avec la couleur du chiffre.
    var isError = false
    /// Couleur à valeur de sens (explication : chiffre supposé) : jamais remplacée par la couleur du chiffre.
    var keepColor = false

    private var ink: Color { isError || keepColor ? color : (look.digitColor(digit) ?? color) }
    /// Chiffre du joueur marqué d'un point quand la couleur ne distingue plus donné et saisi.
    private var showsEntryDot: Bool { !given && !isError && (!look.isTemplate || look.digitColors != nil) }

    var body: some View {
        glyph
            .frame(width: size, height: size)
            .overlay { if isError { errorFrame } }
    }

    /// Marque d'erreur : cadre arrondi rouge dans la case, écarté du coin arrondi de la grille pour les cases des coins.
    private var errorFrame: some View {
        let corner = [0, 8, 72, 80].contains(index ?? -1) ? look.style.cornerRadius * 0.2 : 0
        return RoundedRectangle(cornerRadius: size * 0.16, style: .continuous)
            .strokeBorder(Palette.error, lineWidth: max(1.5, size * 0.05))
            .padding(size * 0.07 + corner)
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var glyph: some View {
        if let art = look.art(digit) {
            ZStack(alignment: .topLeading) {
                SymbolImage(art: art, color: ink)
                    .frame(width: size * 0.64, height: size * 0.64)
                    .frame(width: size, height: size)
                    .offset(x: look.showsCornerDigit ? size * 0.04 : 0, y: look.showsCornerDigit ? size * 0.04 : 0)
                if look.showsCornerDigit {
                    Text("\(digit)")
                        .font(.system(size: size * 0.25, weight: .bold, design: look.font.design))
                        .foregroundStyle(ink)
                        // Case en haut à gauche : le coin arrondi du cadre couperait le chiffre.
                        .padding(.leading, size * 0.07 + (index == 0 ? look.style.cornerRadius * 0.3 : 0))
                        .padding(.top, size * 0.02 + (index == 0 ? look.style.cornerRadius * 0.3 : 0))
                }
                if showsEntryDot {
                    entryDot
                }
            }
            .frame(width: size, height: size)
        } else if look.digitColors != nil && !isError && !keepColor {
            // Couleurs des chiffres : donné plus gras, saisi plus fin avec un point.
            Text("\(digit)")
                .font(.system(size: size * 0.58, weight: given ? .heavy : .regular, design: look.font.design).monospacedDigit())
                .foregroundStyle(ink)
                .frame(width: size, height: size)
                .overlay { if !given { entryDot } }
        } else {
            Text("\(digit)")
                .font(.gridDigit(size: size * 0.58, given: given, design: look.font.design))
                .foregroundStyle(ink)
        }
    }

    private var entryDot: some View {
        // Chiffre du joueur : un point de la couleur du chiffre.
        Circle().fill(ink)
            .frame(width: size * 0.12, height: size * 0.12)
            .frame(width: size, height: size, alignment: .bottomTrailing)
            .offset(x: -size * 0.08 - (index == 80 ? look.style.cornerRadius * 0.25 : 0),
                    y: -size * 0.08 - (index == 80 ? look.style.cornerRadius * 0.25 : 0))
    }
}

/// Une touche du pavé : le chiffre, ou le symbole avec toujours son chiffre en petit (légende permanente).
/// `notesMode` : les notes s'écrivent en chiffres, sauf avec « Notes en symboles ».
struct PadGlyph: View {
    @Environment(\.boardAppearance) private var look
    let digit: UInt8
    /// Taille du chiffre seul.
    let size: CGFloat
    let color: Color
    var weight: Font.Weight = .semibold
    var notesMode = false

    var body: some View {
        let ink = look.digitColor(digit) ?? color
        if !notesMode || look.noteSymbolsActive, let art = look.art(digit) {
            SymbolImage(art: art, color: ink)
                .frame(width: size * 0.95, height: size * 0.95)
                .opacity(notesMode ? 0.8 : 1)
                .padding(.leading, size * 0.22)
                .overlay(alignment: .topLeading) {
                    Text("\(digit)")
                        .font(.system(size: size * 0.42, weight: .bold, design: look.font.design))
                        .foregroundStyle(ink)
                        // Reste dans la touche : un décalage vers la gauche faisait déborder le chiffre.
                        .offset(x: size * 0.06, y: -size * 0.12)
                }
        } else {
            Text("\(digit)")
                .font(.system(size: size, weight: weight, design: look.font.design))
                .foregroundStyle(ink)
        }
    }
}

/// Image d'un symbole : vectorielle (catalogue d'assets, « Preserve Vector Data ») ou image d'un set personnel.
struct SymbolImage: View {
    let art: SymbolArt
    let color: Color

    var body: some View {
        switch art {
        case .asset(let name, let template):
            if template {
                Image(name).renderingMode(.template).resizable().scaledToFit().foregroundStyle(color)
            } else {
                Image(name).renderingMode(.original).resizable().scaledToFit()
            }
        case .bitmap(let image):
            // Liseré gris autour du dessin : une image très claire (ou très sombre) reste visible sur la grille,
            // en clair comme en sombre.
            Image(uiImage: image).resizable().interpolation(.high).scaledToFit()
                .shadow(color: Color(white: 0.45).opacity(0.9), radius: 0.7)
                .shadow(color: Color(white: 0.45).opacity(0.6), radius: 0.7)
        }
    }
}

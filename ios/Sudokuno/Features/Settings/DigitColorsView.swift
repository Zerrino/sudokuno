import SwiftUI

/// Réglages › Apparence › Couleurs des chiffres : une couleur par chiffre (désactivé par défaut).
/// La couleur s'applique au chiffre de la grille, à la touche du pavé, aux notes et aux Formes ; les images en couleurs
/// (fruits, animaux, chats, sets personnels) ne sont pas teintées, seuls leur petit chiffre et leurs notes en chiffres
/// la prennent. Une erreur reste rouge.
struct DigitColorsView: View {
    @AppStorage(SettingKey.digitColorsEnabled) private var enabled = false
    @AppStorage(SettingKey.digitColors) private var stored = ""
    @AppStorage(SettingKey.colorTheme) private var colorTheme = ColorTheme.indigo.rawValue
    @Environment(\.boardAppearance) private var look

    private var colors: [UInt32] { DigitColors.decode(stored) }
    private var theme: ColorTheme { ColorTheme(rawValue: colorTheme) ?? .indigo }

    var body: some View {
        Form {
            Section {
                Toggle(L("Une couleur par chiffre"), isOn: $enabled)
                    .accessibilityIdentifier("digitColorsToggle")
            } footer: {
                Text(L("Dans la grille, un chiffre donné est plus gras et un chiffre saisi porte un point. Les dessins en couleurs (fruits, animaux, chats, tes images) ne sont pas teintés : leur petit chiffre et leurs notes en chiffres prennent la couleur. Une erreur reste rouge."))
            }

            Section {
                ForEach(DigitPalette.allCases) { palette in
                    Button {
                        stored = DigitColors.encode(palette.colors)
                        enabled = true
                    } label: {
                        HStack {
                            Text(palette.label).foregroundStyle(.primary)
                            Spacer()
                            HStack(spacing: 3) {
                                ForEach(Array(palette.colors.enumerated()), id: \.offset) { _, hex in
                                    Circle().fill(Color(uiColor: UIColor(hex: hex))).frame(width: 12, height: 12)
                                }
                            }
                            if colors == palette.colors { Image(systemName: "checkmark").foregroundStyle(Palette.accent) }
                        }
                    }
                    .accessibilityIdentifier("palette-\(palette.rawValue)")
                }
            } header: {
                Text(L("Palettes prêtes"))
            } footer: {
                Text(L("Les trois palettes restent lisibles sur toutes les grilles, en clair comme en sombre. « Daltonisme » reprend les teintes d'Okabe et Ito, choisies pour rester distinctes avec les formes de daltonisme les plus courantes."))
            }

            Section {
                ForEach(1...9, id: \.self) { d in
                    row(d)
                }
                Button(L("Réinitialiser"), role: .destructive) {
                    stored = DigitColors.encode(DigitPalette.rainbow.colors)
                }
                .accessibilityIdentifier("digitColorsReset")
            } header: {
                Text(L("Chiffres"))
            } footer: {
                Text(L("Un avertissement apparaît quand une couleur est peu lisible sur le fond de la grille du thème %@ (contraste inférieur à 3:1), en clair ou en sombre. Il ne bloque rien.", theme.label))
            }
            .disabled(!enabled)
        }
        .navigationTitle(L("Couleurs des chiffres"))
    }

    private func row(_ d: Int) -> some View {
        let hex = colors[d - 1]
        let c = DigitColors.contrast(hex, on: theme)
        let (badLight, badDark) = (c.light < DigitColors.minimumContrast, c.dark < DigitColors.minimumContrast)
        let weak = badLight && badDark ? L("en clair et en sombre") : (badLight ? L("en clair") : (badDark ? L("en sombre") : ""))
        return VStack(alignment: .leading, spacing: 4) {
            ColorPicker(selection: binding(d), supportsOpacity: false) {
                HStack(spacing: 10) {
                    sample(d, hex)
                    Text(L("Chiffre %lld", d))
                }
            }
            .accessibilityIdentifier("digitColor-\(d)")
            if !weak.isEmpty {
                Label(L("Peu lisible %1$@ (contraste %2$@:1)", weak,
                        min(c.light, c.dark).formatted(.number.precision(.fractionLength(1)).locale(L10n.locale))),
                      systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(Palette.flameStart)
                    .accessibilityIdentifier("digitColorWarning-\(d)")
            }
        }
    }

    /// Le chiffre (ou son symbole) dans sa couleur, sur le fond de grille clair et sombre du thème.
    private func sample(_ d: Int, _ hex: UInt32) -> some View {
        HStack(spacing: 2) {
            ForEach([theme.light.board, theme.dark.board], id: \.self) { bg in
                ZStack {
                    Color(uiColor: UIColor(hex: bg))
                    if look.isTemplate, let art = look.art(UInt8(d)) {
                        SymbolImage(art: art, color: Color(uiColor: UIColor(hex: hex))).padding(5)
                    } else {
                        Text("\(d)").font(.system(size: 18, weight: .semibold, design: look.font.design))
                            .foregroundStyle(Color(uiColor: UIColor(hex: hex)))
                    }
                }
                .frame(width: 28, height: 28)
                .clipShape(.rect(cornerRadius: 6))
            }
        }
        .accessibilityHidden(true)
    }

    private func binding(_ d: Int) -> Binding<Color> {
        Binding(get: { Color(uiColor: UIColor(hex: colors[d - 1])) },
                set: { new in
                    var all = colors
                    all[d - 1] = DigitColors.hex(new)
                    stored = DigitColors.encode(all)
                })
    }
}

import SwiftUI
import SudokuKit

/// Réglages › Apparence : thème de couleurs, style de grille, police des chiffres, jeu de symboles.
/// Tout est gratuit et disponible dès l'installation. Affichage seulement (voir `Appearance.swift`).
struct AppearanceView: View {
    @AppStorage(SettingKey.colorTheme) private var colorTheme = ColorTheme.indigo.rawValue
    @AppStorage(SettingKey.boardStyle) private var boardStyle = BoardStyle.classic.rawValue
    @AppStorage(SettingKey.digitFont) private var digitFont = DigitFont.rounded.rawValue
    @AppStorage(SettingKey.symbolSet) private var symbolSet = SymbolSet.digits.rawValue
    @AppStorage(SettingKey.cornerDigit) private var cornerDigit = true
    @AppStorage(SettingKey.noteSymbols) private var noteSymbols = ""
    @AppStorage(SettingKey.digitColorsEnabled) private var colorsOn = false
    @AppStorage(SettingKey.digitColors) private var digitColors = ""
    private var library = CustomSymbolLibrary.shared

    private var usesSymbols: Bool { symbolSet != SymbolSet.digits.rawValue }

    /// « Notes en symboles » du set choisi (valeur par défaut propre au set, voir `NoteSymbolsSetting`).
    private var noteSymbolsBinding: Binding<Bool> {
        Binding(get: { usesSymbols && NoteSymbolsSetting.value(forSet: symbolSet, stored: noteSymbols) },
                set: { noteSymbols = NoteSymbolsSetting.setting($0, forSet: symbolSet, stored: noteSymbols) })
    }

    var body: some View {
        Form {
            Section {
                AppearancePreview()
                    .listRowInsets(EdgeInsets(top: 12, leading: 12, bottom: 12, trailing: 12))
            } header: {
                Text(L("Aperçu"))
            } footer: {
                Text(L("L'aperçu montre un chiffre donné, des chiffres saisis, la case sélectionnée, une case de notes et une erreur."))
            }

            Section {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 92), spacing: 10)], spacing: 10) {
                    ForEach(ColorTheme.allCases) { theme in
                        ThemeSwatch(theme: theme, selected: theme.rawValue == colorTheme) { colorTheme = theme.rawValue }
                    }
                }
                .padding(.vertical, 4)
            } header: {
                Text(L("Couleurs"))
            } footer: {
                Text(L("Chaque thème existe en clair et en sombre : le mode se choisit sur l'écran Réglages. Les couleurs des erreurs, des indices, de la série et des niveaux restent les mêmes."))
            }

            Section {
                titledPicker(L("Style de grille"), selection: $boardStyle, id: "boardStylePicker") {
                    ForEach(BoardStyle.allCases) { Text($0.label).tag($0.rawValue) }
                }
                titledPicker(L("Police des chiffres"), selection: $digitFont, id: "digitFontPicker") {
                    ForEach(DigitFont.allCases) { Text($0.label).tag($0.rawValue) }
                }
            } header: {
                Text(L("Grille"))
            } footer: {
                Text(L("Classique : le style d'origine. Contrasté : traits plus marqués. Doux : coins arrondis. Le style s'applique à toutes les grilles : jeu, bac à sable, explication et replay."))
            }

            Section {
                // Petit aperçu : l'aperçu du haut n'est plus visible quand on choisit ses symboles.
                AppearancePreview(compact: true)
                    .listRowInsets(EdgeInsets(top: 10, leading: 12, bottom: 10, trailing: 12))
                ForEach(SymbolSet.allCases) { set in
                    SymbolSetRow(key: set.rawValue, label: set.label, arts: (1...9).map { set.imageName(UInt8($0)).map { .asset($0, template: set.isTemplate) } },
                                 missing: 0, selected: set.rawValue == symbolSet) { symbolSet = set.rawValue }
                }
                ForEach(library.sets) { info in
                    let key = CustomSymbolLibrary.settingValue(info.id)
                    let images = library.images(info.id)
                    SymbolSetRow(key: key, label: info.name,
                                 arts: (1...9).map { d in library.image(info.id, digit: d).map(SymbolArt.bitmap) },
                                 missing: images == nil ? library.missingCount(info.id) : 0, selected: key == symbolSet) {
                        if images != nil { symbolSet = key }
                    }
                }
                NavigationLink {
                    CustomSymbolsView()
                } label: {
                    Label(L("Mes symboles"), systemImage: "photo.on.rectangle.angled")
                }
                .accessibilityIdentifier("customSymbolsLink")
                Toggle(L("Petit chiffre dans le coin"), isOn: $cornerDigit)
                    .disabled(!usesSymbols)
                    .accessibilityIdentifier("cornerDigitToggle")
                Toggle(L("Notes en symboles"), isOn: noteSymbolsBinding)
                    .disabled(!usesSymbols)
                    .accessibilityIdentifier("noteSymbolsToggle")
            } header: {
                Text(L("Symboles"))
            } footer: {
                Text(L("Remplace les chiffres 1 à 9 dans les cases et sur le pavé. Les indices et les explications parlent toujours en chiffres, et VoiceOver lit toujours le chiffre.")
                     + " " + L("Le petit chiffre aide à suivre les explications et à distinguer les symboles sans les couleurs.")
                     + " " + L("Notes en symboles : chaque note est un mini-symbole, à la place de son chiffre dans la case. Activé d'office pour les formes et tes propres symboles ; les dessins détaillés (fruits, animaux, chats) restent en chiffres, plus lisibles en tout petit, mais tu peux changer ce réglage pour chaque jeu."))
                    .accessibilityIdentifier("symbolsFooter")
            }

            Section {
                NavigationLink {
                    DigitColorsView()
                } label: {
                    HStack {
                        Label(L("Couleurs des chiffres"), systemImage: "paintbrush")
                        Spacer()
                        if colorsOn {
                            HStack(spacing: 2) {
                                ForEach(Array(DigitColors.decode(digitColors).enumerated()), id: \.offset) { _, hex in
                                    Circle().fill(Color(uiColor: UIColor(hex: hex))).frame(width: 8, height: 8)
                                }
                            }
                        } else {
                            Text(L("Désactivé")).foregroundStyle(.secondary)
                        }
                    }
                }
                .accessibilityIdentifier("digitColorsLink")
            } footer: {
                Text(L("Une couleur pour chaque chiffre, dans la grille, sur le pavé et dans les notes."))
            }

            Section {
                Text(L("Ces réglages ne changent que l'affichage : les codes de grille, les scores, les classements et les messages partagés restent les mêmes. Tout est gratuit."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .navigationTitle(L("Apparence"))
        .accessibilityIdentifier("appearanceScreen")
    }

    /// Sélecteur segmenté avec son titre visible au-dessus (dans un `Form`, le titre d'un `Picker` segmenté est caché).
    private func titledPicker<Content: View>(_ title: String, selection: Binding<String>, id: String,
                                             @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .accessibilityHidden(true)
            Picker(title, selection: selection, content: content)
                .pickerStyle(.segmented)
                .accessibilityIdentifier(id)
        }
        .padding(.vertical, 2)
    }
}

/// Un thème : trois pastilles (fond, chiffres saisis, traits épais) prises dans le mode actuel.
private struct ThemeSwatch: View {
    let theme: ColorTheme
    let selected: Bool
    let action: () -> Void
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let c = scheme == .dark ? theme.dark : theme.light
        Button(action: action) {
            VStack(spacing: 6) {
                HStack(spacing: -6) {
                    swatch(c.background)
                    swatch(c.entry)
                    swatch(c.gridBold)
                }
                Text(theme.label)
                    .font(.caption.weight(selected ? .bold : .regular))
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity, minHeight: 64)
            .padding(.vertical, 6)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(selected ? Color(uiColor: UIColor(hex: c.accent)) : Color.secondary.opacity(0.25), lineWidth: selected ? 2.5 : 1))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(theme.label)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
        .accessibilityIdentifier("theme-\(theme.rawValue)")
    }

    private func swatch(_ hex: UInt32) -> some View {
        Circle()
            .fill(Color(uiColor: UIColor(hex: hex)))
            .overlay(Circle().stroke(Color.secondary.opacity(0.35), lineWidth: 0.5))
            .frame(width: 22, height: 22)
    }
}

/// Un jeu de symboles : son nom et ses 9 symboles (avec leur chiffre).
struct SymbolSetRow: View {
    /// Valeur du réglage `symbolSet` (« shapes », « custom:<id> »…).
    let key: String
    let label: String
    /// Image de chaque chiffre (`nil` : chiffre, ou emplacement vide d'un set personnel).
    let arts: [SymbolArt?]
    /// Images manquantes d'un set personnel : il n'est pas sélectionnable.
    let missing: Int
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(label).foregroundStyle(missing > 0 ? .secondary : .primary)
                    Spacer()
                    if missing > 0 {
                        Text(L("Il manque %lld images", missing)).font(.caption).foregroundStyle(.secondary)
                    } else if selected {
                        Image(systemName: "checkmark").foregroundStyle(Palette.accent).fontWeight(.semibold)
                    }
                }
                HStack(spacing: 4) {
                    ForEach(1...9, id: \.self) { d in
                        VStack(spacing: 1) {
                            if let art = arts[d - 1] {
                                SymbolImage(art: art, color: Palette.entry)
                                    .frame(width: 24, height: 24)
                            } else if missing > 0 {
                                RoundedRectangle(cornerRadius: 5).strokeBorder(.secondary.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [3]))
                                    .frame(width: 24, height: 24)
                            } else {
                                Text("\(d)").font(.system(size: 20, weight: .semibold, design: .rounded)).foregroundStyle(Palette.entry)
                                    .frame(width: 24, height: 24)
                            }
                            Text("\(d)").font(.caption2).foregroundStyle(Palette.secondaryText)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .disabled(missing > 0)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(missing > 0 ? label + ", " + L("Il manque %lld images", missing) : label)
        .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier("symbols-\(key)")
    }
}

/// Aperçu en direct : une vraie grille (`BoardFrame`, `CellView`) et le pavé, avec les réglages en cours.
struct AppearancePreview: View {
    /// Grille d'exemple : 0 = vide. Chiffres donnés, chiffres saisis, une erreur, une case de notes.
    private static let givens: [UInt8] = Array("530070000600195000098000060800060003400803001700020006060000280000419005000080079").map { UInt8(String($0))! }
    private static let entries: [Int: UInt8] = [2: 4, 3: 6, 10: 7, 11: 2, 18: 1, 21: 3, 22: 4, 28: 5, 37: 2]
    private static let errorCell = 5
    private static let errorDigit: UInt8 = 9
    private static let notesCell = 23
    private static let notes: UInt16 = Sudoku.bit(1) | Sudoku.bit(2) | Sudoku.bit(5) | Sudoku.bit(7) | Sudoku.bit(9)
    private static let selected = 10
    /// Petite version (section Symboles) : la grille seule, plus petite.
    var compact = false

    var body: some View {
        VStack(spacing: 12) {
            BoardFrame { i, size in
                CellView(value: value(i), notes: i == Self.notesCell ? Self.notes : 0, isGiven: Self.givens[i] != 0,
                         isError: i == Self.errorCell, background: background(i).color, size: size)
            }
            .frame(maxWidth: compact ? 190 : 300)
            .frame(maxWidth: .infinity)
            if !compact {
                HStack(spacing: 4) {
                    ForEach(1...9, id: \.self) { d in
                        PadGlyph(digit: UInt8(d), size: 22, color: Palette.entry)
                            .frame(maxWidth: .infinity, minHeight: 40)
                            .background(Palette.card, in: .rect(cornerRadius: 8, style: .continuous))
                    }
                }
            }
        }
        .padding(10)
        .background(Palette.background, in: .rect(cornerRadius: 16, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L("Aperçu de la grille"))
        .accessibilityIdentifier(compact ? "appearancePreviewSymbols" : "appearancePreview")
    }

    private func value(_ i: Int) -> UInt8 {
        if i == Self.errorCell { return Self.errorDigit }
        return Self.givens[i] != 0 ? Self.givens[i] : (Self.entries[i] ?? 0)
    }

    /// Mêmes règles que la partie (`CellFill`) : l'erreur garde son fond rouge pâle.
    private func background(_ i: Int) -> CellFill {
        let s = Self.selected
        return CellFill.resolve(isError: i == Self.errorCell, hint: nil, isSelected: i == s,
                                sameDigit: value(i) != 0 && value(i) == value(s),
                                related: Sudoku.row(i) == Sudoku.row(s) || Sudoku.col(i) == Sudoku.col(s) || Sudoku.box(i) == Sudoku.box(s))
    }
}

/// Réglages › À propos › Licences : images de tiers et leur licence (texte complet).
struct LicensesView: View {
    var body: some View {
        Form {
            Section {
                Text(L("Les jeux de symboles « Fruits » et « Animaux » utilisent des images Fluent Emoji de Microsoft (style Flat), sous licence MIT. Les formes et les chats ont été dessinés pour Sudokuno."))
                Link("github.com/microsoft/fluentui-emoji", destination: URL(string: "https://github.com/microsoft/fluentui-emoji")!)
            } header: {
                Text(L("Images"))
            }
            Section {
                Text(Self.mitLicense)
                    .font(.footnote.monospaced())
                    .textSelection(.enabled)
                    .accessibilityIdentifier("fluentLicense")
            } header: {
                Text("Fluent Emoji — MIT License")
            }
        }
        .navigationTitle(L("Licences"))
    }

    /// Texte de la licence, recopié tel quel de https://github.com/microsoft/fluentui-emoji/blob/main/LICENSE.
    static let mitLicense = """
    MIT License

    Copyright (c) Microsoft Corporation.

    Permission is hereby granted, free of charge, to any person obtaining a copy
    of this software and associated documentation files (the "Software"), to deal
    in the Software without restriction, including without limitation the rights
    to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
    copies of the Software, and to permit persons to whom the Software is
    furnished to do so, subject to the following conditions:

    The above copyright notice and this permission notice shall be included in all
    copies or substantial portions of the Software.

    THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
    IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
    FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
    AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
    LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
    OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
    SOFTWARE
    """
}

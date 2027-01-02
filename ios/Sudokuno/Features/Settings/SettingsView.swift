import SwiftUI
import SudokuKit

/// Mode clair / sombre : sélecteur segmenté avec son titre visible (dans un `Form`, le titre d'un `Picker` segmenté
/// n'est pas affiché).
struct AppearanceModePicker: View {
    @AppStorage(SettingKey.theme) private var theme = AppTheme.system.rawValue

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L("Mode clair ou sombre"))
                .accessibilityHidden(true)
            Picker(L("Mode clair ou sombre"), selection: $theme) {
                ForEach(AppTheme.allCases) { Text($0.label).tag($0.rawValue) }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("themeModePicker")
        }
        .padding(.vertical, 2)
    }
}

struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @AppStorage(AppLanguage.storageKey) private var language = AppLanguage.system.rawValue
    @AppStorage(SettingKey.hintsEnabled) private var hintsEnabled = true
    @AppStorage(SettingKey.highlightConflicts) private var highlightConflicts = true
    @AppStorage(SettingKey.highlightSameDigits) private var highlightSame = true
    @AppStorage(SettingKey.highlightRelated) private var highlightRelated = true
    @AppStorage(SettingKey.autoRemoveNotes) private var autoRemoveNotes = true
    @AppStorage(SettingKey.showMistakes) private var showMistakes = true
    @AppStorage(SettingKey.showTimer) private var showTimer = true
    @AppStorage(SettingKey.showScore) private var showScore = true
    @AppStorage(SettingKey.haptics) private var haptics = true
    @AppStorage(SettingKey.uniqueness) private var uniqueness = true
    @AppStorage(SettingKey.hardMode) private var hardMode = false
    @AppStorage(SettingKey.bigScreen) private var bigScreen = false
    @AppStorage(SettingKey.reminderEnabled) private var reminderEnabled = false
    @AppStorage(SettingKey.reminderMinutes) private var reminderMinutes = 20 * 60
    @State private var confirmReset = false

    /// Site sudokuno.app (dossier `site/` du dépôt).
    static let siteURL = URL(string: "https://sudokuno.app/")!
    static let privacyURL = URL(string: "https://sudokuno.app/privacy.html")!
    static let legalURL = URL(string: "https://sudokuno.app/legal.html")!

    var body: some View {
        Form {
            Section {
                // Un seul endroit pour le mode clair / sombre : ici, avec un titre visible. Les « Couleurs » (thèmes
                // Indigo… Graphite) sont dans Apparence, avec l'aperçu.
                AppearanceModePicker()
                NavigationLink {
                    AppearanceView()
                } label: {
                    Label(L("Couleurs, grille et symboles"), systemImage: "paintpalette")
                }
                .accessibilityIdentifier("appearanceLink")
            } header: {
                Text(L("Apparence"))
            } footer: {
                Text(L("Six thèmes de couleurs, trois styles de grille, trois polices, une couleur par chiffre et des symboles (formes, fruits, animaux, chats ou tes propres images) à la place des chiffres. Tout est gratuit."))
            }

            Section {
                Picker(L("Langue"), selection: Binding(get: { language }, set: { new in
                    // Charger les traductions AVANT que l'interface se reconstruise.
                    L10n.apply(AppLanguage(rawValue: new) ?? .system)
                    language = new
                })) {
                    ForEach(AppLanguage.allCases) { Text($0.nativeName).tag($0.rawValue) }
                }
            } header: {
                Text(L("Langue"))
            } footer: {
                Text(L("Change la langue de Sudokuno sans modifier celle de ton iPhone."))
            }

            Section {
                Toggle(L("Indices (3 par grille)"), isOn: $hintsEnabled)
            } header: {
                Text(L("Indices"))
            } footer: {
                Text(L("Le nombre d'indices utilisés apparaît à la fin de la partie et dans les messages partagés. Tu peux changer ce réglage en cours de partie, tant qu'aucun indice n'y a été utilisé.")
                     + " " + L("Les indices ne sont pas proposés au niveau Légende."))
                    .accessibilityIdentifier("hintsFooter")
            }

            Section {
                Toggle(L("Mode difficile"), isOn: $hardMode)
                    .accessibilityIdentifier("hardModeToggle")
            } header: {
                Text(L("Erreurs"))
            } footer: {
                Text(L("Erreurs tolérées avant qu'une grille soit ratée : 5 en Facile, 3 en Moyen, 1 en Difficile et Expert. En mode difficile, comme toujours en Diabolique et en Légende, aucune erreur n'est signalée : tu valides ta grille une fois remplie, et elle est juste ou ratée. S'applique aux nouvelles parties."))
            }

            Section(L("Aides")) {
                Toggle(L("Afficher les erreurs"), isOn: $showMistakes)
                Toggle(L("Surligner les conflits"), isOn: $highlightConflicts)
                Toggle(L("Surligner les chiffres identiques"), isOn: $highlightSame)
                Toggle(L("Surligner ligne, colonne et bloc"), isOn: $highlightRelated)
                Toggle(L("Effacer les notes automatiquement"), isOn: $autoRemoveNotes)
            }

            Section {
                Toggle(L("Grand écran"), isOn: $bigScreen)
                    .accessibilityIdentifier("bigScreenToggle")
                Toggle(L("Afficher le chrono"), isOn: $showTimer)
                Toggle(L("Afficher le score en jouant"), isOn: $showScore)
                    .accessibilityIdentifier("showScoreToggle")
                Toggle(L("Vibrations"), isOn: $haptics)
            } header: {
                Text(L("Jeu"))
            } footer: {
                Text(L("Le score n'apparaît jamais en mode validation : il trahirait les erreurs."))
            }

            Section {
                Toggle(L("Techniques de solution unique"), isOn: $uniqueness)
                    .accessibilityIdentifier("uniquenessToggle")
            } header: {
                Text(L("Explications"))
            } footer: {
                Text(L("Les rectangles uniques et le BUG+1 s'appuient sur le fait qu'une grille n'a qu'une solution. Certains joueurs préfèrent s'en passer : l'explication prend alors un autre chemin."))
            }

            keyboardSection

            Section {
                Toggle(L("Rappel de série"), isOn: $reminderEnabled)
                    .onChange(of: reminderEnabled) { _, on in
                        Task {
                            if on, !(await ReminderScheduler.requestAuthorization()) { reminderEnabled = false }
                            reschedule()
                        }
                    }
                if reminderEnabled {
                    DatePicker(L("Heure"), selection: reminderTime, displayedComponents: .hourAndMinute)
                }
            } header: {
                Text(L("Notifications"))
            } footer: {
                Text(L("Une notification locale si le Sudoku du jour n'est pas encore fait. Rien n'est envoyé sur Internet."))
            }

            Section(L("Game Center")) {
                if model.gameCenter.isAuthenticated {
                    LabeledContent(L("Connecté"), value: model.gameCenter.playerName ?? "")
                    Button(L("Ouvrir Game Center")) { model.gameCenter.showDashboard() }
                    Button(L("Succès")) { model.gameCenter.showAchievements() }
                } else {
                    Text(L("Non connecté. Connecte-toi dans Réglages › Game Center pour apparaître dans les classements."))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }

            TipJarSection()

            Section(L("À propos")) {
                LabeledContent(L("Version"), value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0")
                Link(L("Aide et contact"), destination: Self.siteURL)
                Link(L("Politique de confidentialité"), destination: Self.privacyURL)
                Link(L("Mentions légales"), destination: Self.legalURL)
                NavigationLink(L("Licences")) { LicensesView() }
                    .accessibilityIdentifier("licensesLink")
                Text(L("Sudokuno est gratuit, sans publicité et sans suivi. Les seuls achats sont des dons facultatifs. Tes données restent sur ton appareil."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            // Section à part, tout en bas : l'action efface tout l'état de jeu, son nom le dit.
            Section {
                Button(L("Effacer statistiques, série et parties"), role: .destructive) { confirmReset = true }
                    .accessibilityIdentifier("resetAll")
            } footer: {
                Text(L("Efface de cet appareil les statistiques, la série, les objectifs, les scores, l'historique, les parties en cours, Mes grilles et la campagne. Les réglages et l'apparence sont gardés."))
            }
        }
        .navigationTitle(L("Réglages"))
        .confirmationDialog(L("Effacer statistiques, série et parties ?"), isPresented: $confirmReset, titleVisibility: .visible) {
            Button(L("Tout effacer"), role: .destructive) { model.resetStatistics() }
            Button(L("Annuler"), role: .cancel) {}
        } message: {
            Text(L("Statistiques, série, objectifs, scores, historique, parties en cours, Mes grilles et campagne seront effacés. C'est définitif."))
        }
        .onChange(of: reminderMinutes) { _, _ in reschedule() }
    }

    /// Toutes les touches reconnues pendant une partie : raccourcis des boutons visibles de `ControlsView` et `NumberPad`.
    private var keyboardSection: some View {
        Section {
            LabeledContent(L("Poser un chiffre (ou une note en mode notes)"), value: "1 – 9")
            LabeledContent(L("Activer ou couper le mode notes"), value: "N")
            LabeledContent(L("Indice (si les indices sont activés, sauf en Légende)"), value: "H")
        } header: {
            Text(L("Clavier physique"))
        } footer: {
            Text(L("Pendant une partie, avec un clavier relié à l'iPhone ou à l'iPad."))
        }
        .accessibilityIdentifier("keyboardHelp")
    }

    private var reminderTime: Binding<Date> {
        Binding {
            Calendar.current.date(bySettingHour: reminderMinutes / 60, minute: reminderMinutes % 60, second: 0, of: .now) ?? .now
        } set: { date in
            let c = Calendar.current.dateComponents([.hour, .minute], from: date)
            reminderMinutes = (c.hour ?? 20) * 60 + (c.minute ?? 0)
        }
    }

    private func reschedule() {
        ReminderScheduler.reschedule(streak: model.state.streak.current,
                                     doneToday: model.state.streak.isCompleted(model.today))
    }
}

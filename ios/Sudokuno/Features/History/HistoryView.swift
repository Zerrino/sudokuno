import SwiftUI
import SudokuKit

/// Parties en cours (à reprendre, plusieurs à la fois) et grilles terminées (à rejouer ou partager).
/// Règle 5.6 : chaque action a un bouton visible (Partager et Rejouer à côté de la ligne, « Modifier » pour supprimer) ;
/// le glissé et le menu contextuel (appui long) restent comme raccourcis.
struct HistoryView: View {
    @Environment(AppModel.self) private var model
    @Environment(Router.self) private var router
    @State private var editMode: EditMode = .inactive
    /// Partie abandonnée à reprendre alors que la même grille est déjà en cours : le joueur choisit.
    @State private var conflict: HistoryEntry?

    var body: some View {
        List {
            Section {
                if model.inProgress.isEmpty {
                    Text(L("Aucune partie en cours.")).foregroundStyle(.secondary)
                }
                ForEach(model.inProgress, id: \.code) { saved in
                    Button {
                        router.activeGame = model.resume(saved)
                    } label: {
                        row(title: saved.title, level: saved.level,
                            detail: Text(progress(saved)),
                            date: saved.updatedAt, symbol: "play.circle.fill")
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("inProgressEntry")
                    .swipeActions {
                        Button(L("Supprimer"), role: .destructive) { model.deleteSaved(saved) }
                    }
                }
                .onDelete { offsets in
                    for saved in offsets.map({ model.inProgress[$0] }) { model.deleteSaved(saved) }
                    if model.inProgress.isEmpty { editMode = .inactive }
                }
            } header: {
                Text(L("En cours"))
            } footer: {
                if !model.inProgress.isEmpty { Text(L("Touche Modifier pour supprimer une partie en cours (ou glisse-la vers la gauche).")) }
            }

            Section {
                if model.state.history.isEmpty {
                    Text(L("Les grilles que tu termines apparaîtront ici.")).foregroundStyle(.secondary)
                }
                ForEach(model.state.history) { entry in
                    HStack(spacing: 4) {
                        // Toucher une partie finie montre la grille telle qu'elle a été jouée ; une partie abandonnée reprend.
                        Button {
                            open(entry)
                        } label: {
                            row(title: GameMode.title(entry.mode, code: entry.code, level: entry.level, rating: entry.rating), level: entry.level,
                                detail: detail(entry), date: entry.completedAt,
                                symbol: entry.isAbandoned ? "flag.fill" : (entry.isFailed ? "xmark.circle.fill" : "checkmark.circle.fill"),
                                tint: entry.isAbandoned ? .gray : (entry.isFailed ? Palette.error : nil))
                        }
                        .buttonStyle(.plain)
                        .accessibilityValue(entry.isAbandoned ? L("Abandonnée") : (entry.isFailed ? L("Ratée") : L("Réussie")))
                        .accessibilityIdentifier("historyEntry")
                        // À côté de la ligne, jamais dedans : revoir une partie abandonnée, ou rejouer une grille finie,
                        // et partager la grille.
                        if entry.isAbandoned {
                            if entry.review != nil { sideButton("play.rectangle.fill", L("Revoir la partie"), id: "reviewGame") { router.path.append(.playback(entry)) } }
                        } else {
                            sideButton("arrow.counterclockwise", L("Rejouer"), id: "replayGrid") { router.play { await model.replay(entry) } }
                        }
                        ShareGridButton(code: entry.code, level: entry.level, rating: entry.rating)
                    }
                    .contextMenu {
                        if entry.review != nil {
                            Button {
                                router.path.append(.playback(entry))
                            } label: {
                                Label(L("Revoir la partie"), systemImage: "play.rectangle")
                            }
                        }
                        Button {
                            if entry.isAbandoned { resumeAbandoned(entry) } else { router.play { await model.replay(entry) } }
                        } label: {
                            if entry.isAbandoned {
                                Label(L("Reprendre"), systemImage: "play.fill")
                            } else {
                                Label(L("Rejouer"), systemImage: "arrow.counterclockwise")
                            }
                        }
                        ShareLink(item: ShareContent.inviteMessage(code: entry.code, level: entry.level, rating: entry.rating)) {
                            Label(L("Partager cette grille"), systemImage: "square.and.arrow.up")
                        }
                    }
                }
            } header: {
                Text(L("Terminées"))
            } footer: {
                if model.state.history.contains(where: \.isAbandoned) {
                    Text(L("Touche une partie abandonnée pour la reprendre où tu l'avais laissée."))
                } else if !model.state.history.isEmpty {
                    Text(L("Touche une partie pour revoir ta grille et tes coups."))
                }
            }
        }
        .environment(\.editMode, $editMode)
        .navigationTitle(L("Historique"))
        .alert(L("Cette grille est déjà en cours"), isPresented: Binding(get: { conflict != nil }, set: { if !$0 { conflict = nil } }),
               presenting: conflict) { entry in
            Button(L("Ouvrir la partie en cours")) {
                if let saved = model.gameInProgress(blocking: entry) { router.activeGame = model.resume(saved) }
            }
            Button(L("Remplacer par la partie abandonnée"), role: .destructive) {
                router.activeGame = model.resumeAbandoned(entry, replacing: true)
            }
            Button(L("Annuler"), role: .cancel) {}
        } message: { entry in
            if let current = model.gameInProgress(blocking: entry), let abandoned = entry.abandoned {
                Text(L("Partie en cours : %1$@. Partie abandonnée : %2$@. Si tu remplaces la partie en cours, elle est perdue.",
                       progress(current), progress(abandoned)))
            }
        }
        .toolbar {
            if !model.inProgress.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    EditToggle(editMode: $editMode)
                }
            }
        }
    }

    private func open(_ entry: HistoryEntry) {
        if entry.isAbandoned {
            resumeAbandoned(entry)
        } else if entry.review != nil {
            router.path.append(.playback(entry))
        } else {
            // Partie d'avant le replay : on ne peut que rejouer la grille.
            router.play { await model.replay(entry) }
        }
    }

    private func resumeAbandoned(_ entry: HistoryEntry) {
        if model.gameInProgress(blocking: entry) != nil {
            conflict = entry
        } else {
            router.activeGame = model.resumeAbandoned(entry)
        }
    }

    private func progress(_ saved: SavedGame) -> String {
        L("%lld/81 cases · %@", saved.values.filter { $0 != 0 }.count, TimeFormat.clock(saved.elapsed))
    }

    /// Temps, indices, erreurs et score d'une partie ; état d'une partie abandonnée ou ratée.
    private func detail(_ entry: HistoryEntry) -> Text {
        if let saved = entry.abandoned {
            return Text(L("Abandonnée") + " · " + progress(saved))
        }
        var parts = [ShareContent.hintsPlain(entry.hints, enabled: entry.hintsEnabled), L("%lld erreurs", entry.mistakes)]
        if let score = entry.score { parts.append(L("%@ pts", score.total.formatted(.number.locale(L10n.locale)))) }
        var head = ""
        if entry.isPractice { head += L("Entraînement") + " · " }
        if entry.isFailed { head += L("Ratée") + " · " }
        // Symbole SF du chrono à la place de l'émoji ⏱ (gardé dans les messages partagés).
        let rest = " " + TimeFormat.clock(entry.seconds) + " · " + parts.joined(separator: " · ")
        return Text("\(Text(verbatim: head))\(Image(systemName: "timer"))\(Text(verbatim: rest))")
    }

    private func row(title: String, level: Level, detail: Text, date: Date, symbol: String, tint: Color? = nil) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(tint ?? level.tint)
                // Sans cela, VoiceOver lisait « Sélectionné » pour la coche d'une partie réussie : l'état est dit
                // par `accessibilityValue` sur la ligne, après le titre.
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                detail.font(.subheadline).foregroundStyle(.secondary).monospacedDigit()
                // La date passe sous le détail : la ligne laisse la place aux boutons Rejouer et Partager.
                Text(date.formatted(Date.RelativeFormatStyle(presentation: .named, unitsStyle: .abbreviated, locale: L10n.locale)))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .contentShape(.rect)
    }

    private func sideButton(_ symbol: String, _ label: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.title3).foregroundStyle(Palette.accent)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(label)
        .accessibilityIdentifier(id)
    }
}

/// Bouton visible « Partager cette grille », à côté d'une ligne (Historique, Mes grilles) : 44 × 44 pt.
struct ShareGridButton: View {
    let code: PuzzleCode
    let level: Level
    let rating: Int?

    var body: some View {
        ShareLink(item: ShareContent.inviteMessage(code: code, level: level, rating: rating)) {
            Image(systemName: "square.and.arrow.up").font(.title3).foregroundStyle(Palette.accent)
                .frame(minWidth: 44, minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel(L("Partager cette grille"))
        .accessibilityIdentifier("shareGrid")
    }
}

/// « Modifier » / « OK » dans la barre : passe la liste en mode suppression (bouton rouge visible sur chaque ligne).
/// Libellé traduit par l'app (le `EditButton` système suivrait la langue de l'iPhone, pas celle choisie dans Sudokuno).
struct EditToggle: View {
    @Binding var editMode: EditMode

    var body: some View {
        Button(editMode.isEditing ? L("OK") : L("Modifier")) {
            withAnimation(Motion.animation(.default)) { editMode = editMode.isEditing ? .inactive : .active }
        }
        .fontWeight(editMode.isEditing ? .semibold : .regular)
        .accessibilityIdentifier("editList")
    }
}

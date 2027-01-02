import SwiftUI
import SudokuKit

/// « Mes grilles » : les grilles créées avec l'éditeur et celles reçues par lien ou par code.
struct MyGridsView: View {
    @Environment(AppModel.self) private var model
    @Environment(Router.self) private var router
    @State private var tab = Tab.created
    /// Niveau et note des grilles créées, calculés en arrière-plan (quelques dizaines de ms par grille).
    @State private var levels: [String: RatedLevel] = [:]
    @State private var editMode: EditMode = .inactive

    enum Tab: Hashable { case created, received }

    var body: some View {
        let records = tab == .created ? model.state.createdGrids : model.state.receivedGrids
        List {
            Section {
                Picker(L("Mes grilles"), selection: $tab) {
                    Text(L("Créées")).tag(Tab.created)
                    Text(L("Reçues")).tag(Tab.received)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
                .accessibilityIdentifier("myGridsTabs")
            }
            Section {
                if records.isEmpty {
                    Text(tab == .created ? L("Aucune grille créée. Crée la tienne avec le bac à sable !")
                                         : L("Les grilles reçues par lien ou par code apparaîtront ici."))
                        .foregroundStyle(.secondary)
                }
                ForEach(records) { record in
                    if let code = record.puzzleCode {
                        row(record, code: code)
                    }
                }
                .onDelete { offsets in
                    for record in offsets.map({ records[$0] }) { model.forget(record, received: tab == .received) }
                }
            } footer: {
                if !records.isEmpty {
                    Text(L("Touche une grille pour la jouer, ou le bouton de partage pour l'envoyer. Touche Modifier pour en retirer une de la liste (ou glisse-la vers la gauche)."))
                }
            }
        }
        .environment(\.editMode, $editMode)
        .navigationTitle(L("Mes grilles"))
        .toolbar {
            if !records.isEmpty {
                ToolbarItem(placement: .topBarTrailing) { EditToggle(editMode: $editMode) }
            }
        }
        .onChange(of: tab) { editMode = .inactive }
        .onChange(of: records.isEmpty) { _, empty in if empty { editMode = .inactive } }
        .task(id: tab) { await computeLevels(records) }
    }

    /// Règle 5.6 : jouer (la ligne), partager (bouton visible à côté) et supprimer (« Modifier ») sans geste caché ;
    /// glissé et appui long restent comme raccourcis. Jamais de bouton à l'intérieur du bouton de la ligne.
    private func row(_ record: GridRecord, code: PuzzleCode) -> some View {
        let (level, rating) = level(of: code, key: record.code)
        return HStack(spacing: 4) {
            Button {
                router.play { await model.openGrid(code) }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: tab == .created ? "pencil.and.outline" : "tray.and.arrow.down.fill")
                        .font(.title2)
                        .foregroundStyle(level?.tint ?? .secondary)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title(code, level: level, rating: rating)).font(.headline)
                        Text(status(code)).font(.subheadline).foregroundStyle(.secondary).monospacedDigit()
                        Text(record.date.formatted(Date.RelativeFormatStyle(presentation: .named, unitsStyle: .abbreviated, locale: L10n.locale)))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("myGrid-\(record.code)")
            ShareGridButton(code: code, level: level ?? .facile, rating: rating)
        }
        .swipeActions {
            Button(L("Supprimer"), role: .destructive) { model.forget(record, received: tab == .received) }
        }
        .contextMenu {
            ShareLink(item: ShareContent.inviteMessage(code: code, level: level ?? .facile, rating: rating)) {
                Label(L("Partager cette grille"), systemImage: "square.and.arrow.up")
            }
        }
    }

    /// Le niveau d'une grille créée arrive un instant après la ligne : « Grille créée » seul en attendant.
    private func title(_ code: PuzzleCode, level: Level?, rating: Int?) -> String {
        level.map { GameMode.title(.shared(nil), code: code, level: $0, rating: rating) } ?? L("Grille créée")
    }

    private func status(_ code: PuzzleCode) -> String {
        if model.isInProgress(code) { return L("En cours") }
        if let best = model.bestTime(code) { return L("Résolue · %@", TimeFormat.clock(best)) }
        return L("Pas encore jouée")
    }

    private func level(of code: PuzzleCode, key: String) -> (Level?, Int?) {
        switch code {
        case .custom: (levels[key]?.level, levels[key]?.tenths)
        case .daily(let day): (DailySchedule.level(for: day), nil)
        // Une grille reçue n'entre dans la liste avec un code `B` qu'une fois sa note confirmée (`AppModel.sharedGame`).
        case .bank(_, let tenths): (code.level, tenths)
        default: (code.level, nil)
        }
    }

    private func computeLevels(_ records: [GridRecord]) async {
        for record in records where levels[record.code] == nil {
            guard case .custom(let grid) = record.puzzleCode else { continue }
            guard let level = await RatedLevel.of(grid) else { continue }
            if Task.isCancelled { return }
            levels[record.code] = level
        }
    }
}

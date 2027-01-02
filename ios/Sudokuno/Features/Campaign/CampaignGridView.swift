import SudokuKit
import SwiftUI

/// La grille de fin de chapitre. Un écran à part de la partie : `GameView` enregistre un score, des statistiques et un historique.
struct CampaignGridView: View {
    @Environment(AppModel.self) private var model
    @Environment(Router.self) private var router
    let chapter: Campaign.Chapter
    @State private var session: CampaignGridSession?
    @State private var missing = false

    var body: some View {
        Group {
            if let session { CampaignGridPlay(session: session, after: model.campaign.after(in: chapter), onNext: next) }
            else if missing { ContentUnavailableView(L("Pas de grille"), systemImage: "square.grid.3x3", description: Text(L("Aucune grille n'a pu être préparée. Reviens en arrière et réessaie."))) }
            else { ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity) }
        }
        .background(Palette.background.ignoresSafeArea())
        .navigationTitle(chapter.place)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            guard session == nil else { return }
            guard let game = await model.openCampaignGrid(chapter) else { missing = !Task.isCancelled; return }
            let s = CampaignGridSession(game)
            s.onChange = { [model, weak s] in
                guard let s else { return }
                if s.isComplete { model.finishCampaignGrid(s.game) } else { model.saveCampaignGrid(s.game) }
            }
            session = s
        }
    }

    private func next(_ after: CampaignAfter) {
        switch after {
        case .go(let n): if let route = n.route { router.replaceTop(route) }
        case .open(let c): router.path = [.campaign, .campaignChapter(c)]
        case .again, .back: router.path.removeLast()
        }
    }
}

private struct CampaignGridPlay: View {
    @Bindable var session: CampaignGridSession
    let after: CampaignAfter
    let onNext: (CampaignAfter) -> Void
    @AppStorage(SettingKey.showMistakes) private var showMistakes = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var chapter: Campaign.Chapter { session.chapter }

    var body: some View {
        if case .step(let s) = session.aid, session.aidStage >= 2 { explained(s.showing(candidates: chapter.showsCandidates)) } else { play }
    }

    private var play: some View {
        CampaignPlayLayout {
            VStack(alignment: .leading, spacing: 4) {
                Text(L("Grille entière")).font(.headline).accessibilityAddTraits(.isHeader)
                if !session.isComplete {
                    Text(chapter == .firstSteps ? L("Finis cette grille avec les techniques de ce chapitre. L'aide est libre.")
                         : L("Finis cette grille avec les techniques vues jusqu'ici. Les candidats sont remplis en notes. L'aide est libre."))
                        .font(.subheadline)
                        .foregroundStyle(Palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("gridInstruction")
                }
            }
            .padding(.horizontal, 4)
        } board: {
            CampaignBoard(givens: session.game.givens, values: session.game.values, notes: session.game.notes, errors: errors, selected: session.selected, zone: zone,
                          saysCandidates: false) { session.select($0) }
        } note: {
            if let note {
                CampaignNoteCard(note: note) {
                    if let action {
                        Button(action.title, action: action.run)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Palette.accent)
                            .frame(minHeight: 44)
                            .contentShape(.rect)
                            .accessibilityIdentifier("gridAidNext")
                    }
                }
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("gridNote")
                .transition(Motion.transition(.move(edge: .bottom).combined(with: .opacity), reduced: reduceMotion))
            }
        } controls: { grid in
            if session.isComplete {
                BottomAction(CampaignText.button(after), symbol: "chevron.right", id: "gridNext") { onNext(after) }.padding(.horizontal, -16)
            } else {
                VStack(spacing: 10) {
                    HStack(spacing: 8) {
                        CampaignControl(title: L("Annuler le geste"), symbol: "arrow.uturn.backward", id: "gridUndo", enabled: session.canUndo) { session.undo() }
                        CampaignControl(title: L("Effacer"), symbol: "eraser", id: "gridErase", enabled: session.canErase) { session.erase() }
                        CampaignControl(title: session.notesMode ? L("Notes : oui") : L("Notes"), symbol: session.notesMode ? "pencil.circle.fill" : "pencil", id: "gridNotes",
                                        active: session.notesMode) { session.notesMode.toggle() }
                        CampaignControl(title: L("Aide"), symbol: "lightbulb", id: "gridAid", enabled: !session.searching && session.aid == nil) { Task { await showAid() } }
                    }
                    CampaignPad(grid: grid, light: session.notesMode) { d in
                        .init(enabled: session.placedCount(d) < 9, label: session.notesMode ? L("Note %lld", Int(d)) : "\(d)")
                    } action: { d in
                        withAnimation(Motion.animation(.snappy)) { session.input(d) }
                        if session.isComplete {
                            Haptics.success()
                            if let note { AccessibilityNotification.Announcement(note.spoken).post() }
                        } else if showMistakes, let i = session.selected, session.isWrong(i) { Haptics.error() } else { Haptics.tap() }
                    }
                }
            }
        }
    }

    private func showAid() async {
        await session.showAid()
        if session.aid != nil { AccessibilityNotification.Announcement(StepText.spoken { note?.spoken ?? "" }).post() }
    }

    /// Chiffres faux : selon le réglage « Afficher les erreurs », et toujours quand l'aide en montre un.
    private var errors: Set<Int> {
        if showMistakes { return Set((0..<81).filter(session.isWrong)) }
        if case .wrongDigit(let i) = session.aid { return [i] }
        return []
    }

    private var zone: [Int] { if case .step(let s) = session.aid { s.step.map(Self.zone) ?? [] } else { [] } }

    /// Les zones dont parle le coup ; sans zone, les blocs de son motif.
    static func zone(_ step: CoachStep) -> [Int] {
        let o = step.overview, units = o.units.isEmpty ? step.beats.first?.paint.units ?? [] : o.units
        if !units.isEmpty { return Array(Set(units)).sorted() }
        return Set((o.cells + (o.on + o.off).map(\.cell) + step.placements.map(\.cell)).map { 18 + Sudoku.box($0) }).sorted()
    }

    private var note: CampaignNote? {
        if session.isComplete {
            let text: String = if case .open(let c) = after { L("Le chapitre %1$@ est fini. Le chapitre %2$@ est ouvert.", "\(chapter.number ?? 0)", "\(c.number ?? 0)") }
                else if case .back = after { L("Le chapitre %@ est fini.", "\(chapter.number ?? 0)") }
                else { L("Il reste des exercices dans ce chapitre.") }
            return CampaignNote(symbol: "checkmark.circle.fill", tint: Palette.success, title: L("Grille réussie"), text: text)
        }
        let bulb = ("lightbulb.fill", Palette.flameEnd), alarm = ("exclamationmark.triangle.fill", Palette.error)
        switch session.aid {
        case .wrongDigit: return CampaignNote(symbol: alarm.0, tint: alarm.1, title: L("Il y a une erreur"), text: L("Ce chiffre ne correspond pas à la solution."))
        case .wrongNote: return CampaignNote(symbol: alarm.0, tint: alarm.1, title: L("Une de tes notes est fausse"), text: L("Le bon chiffre manque dans les notes de cette case."))
        case .reveal(let p): return CampaignNote(symbol: bulb.0, tint: bulb.1, title: L("Aide"), text: StepText.reveal(p))
        case .step(let s):
            guard let step = s.step else { return nil }
            let units = Self.zone(step)
            return CampaignNote(symbol: bulb.0, tint: bulb.1, title: CoachText.title(step), text: units.count <= 4 ? L("Regarde %@.", CoachText.units(units)) : L("Regarde la zone en couleur."))
        case nil:
            guard session.isFullButWrong else { return nil }
            return CampaignNote(symbol: alarm.0, tint: alarm.1, title: L("La grille est pleine, mais il y a une erreur"), text: L("L'aide peut te la montrer."))
        }
    }

    private var action: (title: String, run: () -> Void)? {
        func run(_ work: @escaping () -> Void) -> () -> Void { { withAnimation(Motion.animation(.snappy)) { work() } } }
        return switch session.aid {
        case .wrongDigit: (L("Effacer l'erreur"), run(session.applyAid))
        case .wrongNote: (L("Corriger la note"), run(session.applyAid))
        case .reveal: (L("Révéler le chiffre"), run(session.applyAid))
        case .step: (L("Voir l'explication"), run(session.explainAid))
        case nil: nil
        }
    }

    private func explained(_ s: BoardStep) -> some View {
        CampaignExplained(givens: session.game.givens, step: s, solution: session.game.solution) { EmptyView() } bottom: {
            HStack(spacing: 10) {
                Button { session.closeAid() } label: { Text(L("Fermer")).font(.headline).frame(maxWidth: .infinity, minHeight: 36) }
                    .buttonStyle(.glass)
                    .accessibilityIdentifier("gridAidClose")
                Button { withAnimation(Motion.animation(.snappy)) { session.applyAid() } } label: { Text(L("Faire ce coup")).font(.headline).frame(maxWidth: .infinity, minHeight: 36) }
                    .buttonStyle(.glassProminent)
                    .tint(Palette.accentStrong)
                    .accessibilityIdentifier("gridAidApply")
            }
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .padding(.vertical, 8)
        }
    }
}

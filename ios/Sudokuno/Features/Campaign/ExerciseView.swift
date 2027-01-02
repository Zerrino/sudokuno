import SudokuKit
import SwiftUI

/// Les exercices d'une technique, ou les mélangés d'un chapitre, l'un après l'autre.
struct ExerciseView: View {
    @Environment(AppModel.self) private var model
    @Environment(Router.self) private var router
    let slot: CampaignSlot

    /// L'exercice à l'écran, sa place dans la suite, et si la suite était déjà finie avant lui.
    @State private var current: (session: ExerciseSession, step: String, wasDone: Bool)?
    @State private var missing = false
    @State private var round = 0
    @State private var opened: Tactic?

    var body: some View {
        Group {
            if let current {
                ExercisePlay(session: current.session, step: current.step, after: model.campaign.after(slot, wasDone: current.wasDone), onNext: next)
                    .id(round)
            } else if missing {
                ContentUnavailableView(L("Pas d'exercice"), systemImage: "square.grid.3x3", description: Text(L("Aucun exercice n'a pu être préparé. Reviens en arrière et réessaie.")))
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .background(Palette.background.ignoresSafeArea())
        .navigationTitle(slot.chapter.place)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Relire la leçon n'est pas une aide : son exemple est une autre grille. Jamais dans un mélange, où le nom est à trouver.
            if case .tactic(let t) = slot {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { opened = t } label: { Label(L("Leçon"), systemImage: "book") }
                        .accessibilityIdentifier("exerciseLesson")
                }
            }
        }
        .techniqueSheet($opened)
        .task(id: round) { await load() }
    }

    private func load() async {
        guard current == nil else { return }
        let before = model.campaign
        let drawn = await model.drawExercise(slot)
        guard !Task.isCancelled else { return }
        guard let drawn else { missing = true; return }
        current = (ExerciseSession(drawn), CampaignText.step(drawn, before), before.isDone(slot))
    }

    private func next(_ after: CampaignAfter) {
        switch after {
        case .again:
            current = nil
            round += 1
        case .go(let n): if let route = n.route { router.replaceTop(route) }
        case .open(let c): router.path = [.campaign, .campaignChapter(c)]
        case .back: router.path.removeLast()
        }
    }
}

private struct ExercisePlay: View {
    @Environment(AppModel.self) private var model
    @Bindable var session: ExerciseSession
    let step: String
    let after: CampaignAfter
    let onNext: (CampaignAfter) -> Void
    @State private var confirmAid = false
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var exercise: CampaignExercise { session.exercise }

    var body: some View {
        if session.isOver { over } else { play }
    }

    // MARK: - Jouer

    private var play: some View {
        CampaignPlayLayout {
            VStack(alignment: .leading, spacing: 4) {
                let row = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 10))
                row {
                    Text(exercise.isNamed ? exercise.tactic.name : L("Quelle technique ?")).font(.headline).accessibilityAddTraits(.isHeader).accessibilityIdentifier("exerciseTitle")
                    if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
                    Text(step).font(.footnote.weight(.semibold)).foregroundStyle(Palette.secondaryText).monospacedDigit().accessibilityIdentifier("exerciseStep")
                }
                Text(CampaignText.instruction(session))
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityLabel(StepText.spoken { CampaignText.instruction(session) })
                    .accessibilityIdentifier("exerciseInstruction")
            }
            .padding(.horizontal, 4)
        } board: {
            CampaignBoard(givens: exercise.practice.givens, values: session.values, notes: (0..<81).map(session.candidates), removed: removedShown,
                          placed: Set((0..<81).filter { session.values[$0] != exercise.practice.values[$0] }), selected: session.selected,
                          zone: session.aid == .pattern ? [] : session.zone, marks: session.patternPaint.map { ExplainBoard.Marks(session.step, paint: $0) }) { session.select($0) }
        } note: {
            if let note = shownNote.0 {
                CampaignNoteCard(note: note)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(shownNote.1)
                    .accessibilityIdentifier("exerciseNote")
                    .transition(Motion.transition(.move(edge: .bottom).combined(with: .opacity), reduced: reduceMotion))
            }
        } controls: { grid in
            VStack(spacing: 10) {
                if exercise.showsCandidates {
                    Picker(L("Geste"), selection: $session.placing) {
                        Text(L("Retirer")).tag(false)
                        Text(L("Poser")).tag(true)
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("exerciseMode")
                }
                HStack(spacing: 10) {
                    CampaignControl(title: L("Annuler le geste"), symbol: "arrow.uturn.backward", id: "exerciseUndo", enabled: session.hasChanges) { session.undo() }
                    CampaignControl(title: L("Aide"), symbol: "lightbulb", id: "exerciseAid") { if session.isAided { showAid() } else { confirmAid = true } }
                    Button(action: verify) {
                        Text(L("Vérifier")).font(.headline).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity, minHeight: 46)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(Palette.accentStrong)
                    .accessibilityIdentifier("exerciseVerify")
                }
                CampaignPad(grid: grid, light: exercise.showsCandidates && !session.placing) { d in key(d) } action: { d in
                    session.input(d)
                    Haptics.tap()
                }
            }
        }
        .alert(L("Voir une aide ?"), isPresented: $confirmAid) {
            Button(L("Voir l'aide")) { showAid() }
            Button(L("Annuler"), role: .cancel) {}
        } message: {
            Text(L("Cet exercice ne comptera plus : un autre te sera donné ensuite."))
        }
    }

    /// Candidats retirés, sauf dans une case où un chiffre est posé.
    private var removedShown: [UInt16] { (0..<81).map { session.values[$0] == 0 ? session.removed[$0] : 0 } }

    /// La réponse à la dernière vérification, sinon l'aide ouverte ; et ce que VoiceOver en dit.
    private var shownNote: (CampaignNote?, String) {
        func make() -> CampaignNote? { session.judgement.map { CampaignText.verdict($0, session) } ?? CampaignText.aid(session) }
        return (make(), StepText.spoken { make()?.spoken ?? "" })
    }

    private func key(_ d: UInt8) -> CampaignPad.Key {
        let struck = session.selected.map { !session.placing && session.removed[$0] & Sudoku.bit(d) != 0 } ?? false
        let label = session.placing ? L("Poser le %@", "\(d)") : struck ? L("Remettre le %@", "\(d)") : L("Retirer le %@", "\(d)")
        return .init(enabled: session.accepts(d), struck: struck, label: label)
    }

    private func verify() {
        var verdict = CampaignJudgement.Verdict.nothing
        withAnimation(Motion.animation(.snappy)) { verdict = session.verify().verdict }
        if verdict.succeeds {
            Haptics.success()
            model.updateCampaign { $0.finish(exercise, aided: session.isAided) }
        } else if verdict == .wrong { Haptics.error() } else { Haptics.tap() }
        announce(StepText.spoken { session.isOver ? CampaignText.over(session).spoken : session.judgement.map { CampaignText.verdict($0, session).spoken } ?? "" })
    }

    private func showAid() {
        withAnimation(Motion.animation(.snappy)) { session.showNextAid() }
        announce(StepText.spoken { session.isOver ? CampaignText.over(session).spoken : CampaignText.aid(session)?.spoken ?? "" })
    }

    private func announce(_ text: String) { if !text.isEmpty { AccessibilityNotification.Announcement(text).post() } }

    // MARK: - Fini

    private var over: some View {
        CampaignExplained(givens: exercise.practice.givens, step: session.step, solution: exercise.solution) {
            CampaignNoteCard(note: CampaignText.over(session))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(StepText.spoken { CampaignText.over(session).spoken })
                .accessibilityIdentifier("exerciseNote")
            if let milestone {
                CampaignNoteCard(note: milestone).accessibilityElement(children: .combine).accessibilityIdentifier("exerciseMilestone")
            }
        } bottom: {
            BottomAction(CampaignText.button(after), symbol: "chevron.right", id: "exerciseNext") { onNext(after) }
                .padding(.horizontal, -16)
        }
    }

    /// Ce que cet exercice vient de finir.
    private var milestone: CampaignNote? {
        if after == .again || session.isAided { return nil }
        if exercise.isNamed { return CampaignNote(symbol: "star.fill", tint: Palette.accent, title: L("Technique acquise"), text: exercise.tactic.name) }
        let next = exercise.chapter.following.map { L("Le chapitre %@ est ouvert.", "\($0.number ?? 0)") }
        return CampaignNote(symbol: "star.fill", tint: Palette.accent, title: L("Exercices mélangés réussis"), text: next ?? "")
    }
}

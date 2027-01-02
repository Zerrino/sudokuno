import SwiftUI
import SudokuKit

/// La fiche d'une technique : l'idée, un exemple qu'on déroule sur une vraie grille, comment la repérer, pourquoi elle
/// marche et l'erreur à éviter. L'exemple est un état de grille : le moteur y refait le coup et son explication.
struct TechniqueView: View {
    @State private var tactic: Tactic
    @State private var example: (tactic: Tactic, givens: SudokuKit.Grid, step: CoachedStep, solution: SudokuKit.Grid)?
    @State private var beat: Int? = 0
    @State private var walked: Int?
    @State private var nameVisible = true

    /// Leçon de la campagne : le bouton fixe du bas mène aux exercices, et la fiche ne propose pas d'autre technique.
    private let practice: (title: String, action: () -> Void)?

    init(tactic: Tactic, practice: (title: String, action: () -> Void)? = nil) {
        _tactic = State(initialValue: tactic)
        self.practice = practice
    }

    var body: some View {
        ScrollViewReader { scroll in
            page
                // Dès qu'on suit l'exemple, la grille se cale en haut : elle et la phrase restent visibles ensemble.
                .onChange(of: [beat, walked]) { _, now in
                    guard example != nil, now != [nil, nil] else { return }
                    withAnimation(Motion.animation(.snappy)) { scroll.scrollTo(Self.boardID, anchor: .top) }
                }
        }
        .safeAreaBar(edge: .bottom) {
            if let practice { BottomAction(practice.title, symbol: "chevron.right", id: "lessonPractice", action: practice.action) }
        }
        .background(Palette.background.ignoresSafeArea())
        .navigationTitle(tactic.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Le nom est en tête de page ; la barre le reprend quand il a défilé.
            ToolbarItem(placement: .principal) {
                Text(tactic.name).font(.headline).lineLimit(1).opacity(nameVisible ? 0 : 1).accessibilityHidden(true)
            }
        }
        .task(id: tactic) { await load() }
    }

    private static let boardID = "board"

    private var page: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                if let guide = tactic.guide {
                    exampleSection(guide)
                    lessons(guide)
                }
                if practice == nil { neighbors }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .id(tactic) // une autre technique se lit depuis le haut
        .scrollEdgeEffectStyle(.hard, for: .top) // grille calée en haut : le titre passé dessous ne transparaît pas
    }

    private func load() async {
        guard example?.tactic != tactic, let source = tactic.guide?.example else { return }
        let t = tactic
        // Les motifs extrêmes demandent un instant de recherche : hors de l'écran.
        let found = await Task.detached(priority: .userInitiated) { source.step(t) }.value
        guard !Task.isCancelled, t == tactic, let found else { return }
        // Une preuve par l'absurde s'ouvre sur sa vue d'ensemble, où se trouve la supposition à dérouler.
        beat = found.step.step?.proof == nil ? 0 : nil
        walked = nil
        example = (t, source.givens, found.step, found.solution)
    }

    // MARK: - L'idée

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(tactic.name)
                .font(.title2.weight(.bold))
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("techniqueName")
                .onScrollVisibilityChange(threshold: 0.3) { nameVisible = $0 }
            HStack(spacing: 10) {
                LevelPill(level: tactic.gridLevel)
                Text(tactic.family.name).font(.subheadline).foregroundStyle(Palette.secondaryText)
            }
            if let guide = tactic.guide {
                Text(CoachText.text(guide.idea)).font(.body).fixedSize(horizontal: false, vertical: true)
            }
            if tactic.needsUniqueness {
                Label(L("Suppose que la grille n'a qu'une solution. C'est le cas de toutes les grilles de Sudokuno."), systemImage: "1.circle")
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("techniqueUniqueness")
            }
        }
        .padding(.horizontal, 4)
    }

    // MARK: - L'exemple

    @ViewBuilder
    private func exampleSection(_ guide: TacticGuide) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("Un exemple sur une vraie grille"))
                .font(.title3.weight(.bold))
                .padding(.horizontal, 4)
                .accessibilityAddTraits(.isHeader)
            if let example, example.tactic == tactic, let step = example.step.step {
                ExplainBoard(givens: example.givens, step: BoardStep(example.step), solution: example.solution, walked: walked, beat: beat, label: L("Grille d'exemple"))
                    .cornerDigitForced() // les phrases parlent en chiffres
                    .plainNotesForced() // candidats colorés seulement par l'explication
                    .id(Self.boardID)
                StepExplanation(step: step, beat: $beat, walked: $walked)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()
            } else if guide.example != nil {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .aspectRatio(1, contentMode: .fit)
                    .background(Palette.board, in: .rect(cornerRadius: 12, style: .continuous))
            }
        }
    }

    // MARK: - Repérer, comprendre, éviter l'erreur

    private func lessons(_ guide: TacticGuide) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            lesson(L("Comment le repérer"), "eye", Palette.accent) {
                Text(CoachText.text(guide.whenToLook)).foregroundStyle(Palette.secondaryText).fixedSize(horizontal: false, vertical: true)
                SpottingSteps(steps: guide.spotting)
            }
            .accessibilityIdentifier("techniqueSpotting")
            Divider()
            lesson(L("Pourquoi ça marche"), "checkmark.seal", Palette.success) {
                Text(CoachText.text(guide.why)).fixedSize(horizontal: false, vertical: true)
            }
            Divider()
            lesson(L("Le piège"), "exclamationmark.triangle", Palette.error) {
                Text(CoachText.text(guide.trap)).fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func lesson(_ title: String, _ symbol: String, _ tint: Color, @ViewBuilder _ content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label { Text(title) } icon: { Image(systemName: symbol).foregroundStyle(tint) }
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            content()
        }
    }

    // MARK: - Technique suivante

    @ViewBuilder
    private var neighbors: some View {
        let order = TechniquesView.order
        if let i = order.firstIndex(of: tactic) {
            VStack(spacing: 10) {
                if i + 1 < order.count {
                    neighbor(order[i + 1], L("Technique suivante"), "chevron.right", "techniqueNext")
                }
                if i > 0 {
                    neighbor(order[i - 1], L("Technique précédente"), "chevron.left", "techniquePrevious")
                }
            }
        }
    }

    private func neighbor(_ t: Tactic, _ title: String, _ symbol: String, _ id: String) -> some View {
        Button { show(t) } label: {
            HStack(spacing: 12) {
                if symbol == "chevron.left" { Image(systemName: symbol).foregroundStyle(Palette.accent) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.footnote).foregroundStyle(Palette.secondaryText)
                    Text(t.name).font(.body.weight(.semibold)).multilineTextAlignment(.leading)
                }
                Spacer(minLength: 0)
                if symbol != "chevron.left" { Image(systemName: symbol).foregroundStyle(Palette.accent) }
            }
            .frame(minHeight: 44)
            .card()
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier(id)
    }

    /// Tout repart à zéro DANS LE MÊME changement : le nouvel exemple peut avoir moins de temps.
    private func show(_ t: Tactic) {
        example = nil
        beat = 0
        walked = nil
        tactic = t
    }
}

extension View {
    /// La fiche d'une technique par-dessus l'écran en cours (explication, partie), qui garde sa place.
    func techniqueSheet(_ tactic: Binding<Tactic?>) -> some View {
        sheet(isPresented: Binding(get: { tactic.wrappedValue != nil }, set: { if !$0 { tactic.wrappedValue = nil } })) {
            if let t = tactic.wrappedValue {
                NavigationStack {
                    TechniqueView(tactic: t)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button { tactic.wrappedValue = nil } label: { Image(systemName: "xmark") }
                                    .accessibilityLabel(L("Fermer"))
                                    .accessibilityIdentifier("techniqueClose")
                            }
                        }
                }
                .appearanceEnvironment()
            }
        }
    }
}

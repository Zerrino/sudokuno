import SwiftUI
import SudokuKit

/// Résolution expliquée pas à pas : à chaque étape, la grille avec ses candidats, le motif repéré,
/// la technique utilisée et pourquoi elle marche.
struct ExplainView: View {
    let givens: SudokuKit.Grid

    /// Étapes déjà calculées : elles arrivent une à une, la suite se calcule pendant qu'on lit le début.
    @State private var steps: [CoachedStep] = []
    /// Résolution complète, une fois le calcul terminé.
    @State private var explanation: CoachedSolution?
    @State private var solution: SudokuKit.Grid?
    @State private var failed = false
    /// Étape affichée ; `steps.count` = la grille résolue.
    @State private var index = 0
    /// Preuve par l'absurde déroulée sur la grille : nombre de conséquences déjà appliquées. `nil` = vue d'ensemble.
    @State private var walked: Int?
    /// Temps de l'explication montré seul sur la grille. `nil` = vue d'ensemble de l'étape.
    @State private var beat: Int?
    /// Technique dont la fiche est ouverte.
    @State private var opened: Tactic?
    @AppStorage(SettingKey.uniqueness) private var uniqueness = true

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 12) {
                if let solution, !steps.isEmpty {
                    let step = index < steps.count ? steps[index] : nil
                    // La grille reste fixée en haut : on lit le raisonnement dessous sans la perdre de vue.
                    ExplainBoard(givens: givens, step: step.map(BoardStep.init), solution: solution, walked: walked, beat: beat)
                        .cornerDigitForced() // les phrases parlent en chiffres : symbole toujours avec son chiffre
                        .plainNotesForced() // candidats en chiffres, colorés seulement par l'étape
                        .frame(maxHeight: geo.size.height * 0.48)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                    ScrollView {
                        VStack(spacing: 16) {
                            stepCard(step)
                            controls
                            if let explanation { techniquesCard(explanation) }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 16)
                    }
                    // Nouvelle étape, ou début du raisonnement suivi : on relit depuis le haut.
                    .id("\(index)-\(beat == nil)")
                } else if failed {
                    Label(L("Cette grille n'a pas de solution unique : impossible de l'expliquer."), systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(Palette.secondaryText)
                        .card()
                        .padding(16)
                    Spacer()
                } else {
                    ProgressView(L("Analyse de la grille…")).padding(.top, 80)
                    Spacer()
                }
            }
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(Palette.background.ignoresSafeArea())
        .navigationTitle(L("Explication pas à pas"))
        .navigationBarTitleDisplayMode(.inline)
        .techniqueSheet($opened)
        .task {
            let g = givens, allowsUniqueness = uniqueness
            // Le calcul tourne hors de l'écran et envoie chaque étape ; il s'arrête si on quitte l'écran.
            let stream = AsyncStream<Progress> { continuation in
                let work = Task.detached(priority: .userInitiated) {
                    guard let sols = Solver.solutions(g, limit: 2), sols.count == 1 else {
                        continuation.yield(.failed)
                        continuation.finish()
                        return
                    }
                    continuation.yield(.solution(sols[0]))
                    let result = Coach.explain(g, solution: sols[0], uniqueness: allowsUniqueness) { step in
                        continuation.yield(.step(step))
                        return !Task.isCancelled
                    }
                    if let result { continuation.yield(.done(result)) }
                    continuation.finish()
                }
                continuation.onTermination = { _ in work.cancel() }
            }
            for await event in stream {
                switch event {
                case .failed: failed = true
                case .solution(let s): solution = s
                case .step(let s): steps.append(s)
                case .done(let e): explanation = e
                }
            }
        }
    }

    private enum Progress: Sendable {
        case failed
        case solution(SudokuKit.Grid)
        case step(CoachedStep)
        case done(CoachedSolution)
    }

    /// Change d'étape. Le temps suivi repart à zéro DANS LE MÊME changement : l'étape suivante peut en avoir moins,
    /// et `onChange` n'agirait qu'après un premier affichage hors limites.
    private func show(_ i: Int) {
        walked = nil
        beat = nil
        index = i
    }

    /// Le calcul est terminé et toutes les étapes sont là.
    private var isComplete: Bool { explanation != nil }

    // MARK: - Étape

    private func stepCard(_ step: CoachedStep?) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(step == nil ? L("Grille résolue") : L("Étape %1$@ sur %2$@", "\(index + 1)", isComplete ? "\(steps.count)" : "…"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Palette.secondaryText)
                    .monospacedDigit()
                    .accessibilityIdentifier("explainProgress")
                Spacer()
                if let t = step?.tactic { LevelPill(level: t.gridLevel) }
            }
            if let step {
                if let coach = step.step {
                    // Le nom mène à la fiche : l'explication reste ouverte dessous, à la même étape.
                    Button { opened = coach.tactic } label: {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(CoachText.title(coach)).font(.title3.weight(.bold)).multilineTextAlignment(.leading)
                            Image(systemName: "info.circle").font(.body).foregroundStyle(Palette.accent)
                        }
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(CoachText.title(coach))
                    .accessibilityHint(L("Ouvre la fiche de la technique"))
                    .accessibilityIdentifier("explainTechnique")
                } else {
                    Text(L("Au-delà des techniques classiques"))
                        .font(.title3.weight(.bold))
                        .accessibilityIdentifier("explainTechnique")
                }
                if let coach = step.step {
                    StepExplanation(step: coach, beat: $beat, walked: $walked)
                    if let guide = coach.tactic.guide { tipBox(coach.tactic, guide) }
                } else {
                    Text(StepText.reveal(step.placements[0])).fixedSize(horizontal: false, vertical: true)
                }
            } else {
                Label(L("Tu as vu toute la résolution, en %@ étapes.", "\(steps.count)"), systemImage: "checkmark.seal.fill")
                    .font(.headline)
                    .foregroundStyle(Palette.success)
                    .accessibilityIdentifier("explainDone")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    /// Le repérage propre à cette technique, et le chemin vers sa fiche.
    private func tipBox(_ tactic: Tactic, _ guide: TacticGuide) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 6) {
                Label(L("Comment le repérer"), systemImage: "eye").font(.subheadline.weight(.semibold)).foregroundStyle(Palette.accent)
                SpottingSteps(steps: guide.spotting).font(.subheadline).foregroundStyle(Palette.secondaryText)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("explainTip")
            Button { opened = tactic } label: {
                Label(L("Voir la fiche et un exemple"), systemImage: "book")
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .foregroundStyle(Palette.accent)
            .accessibilityIdentifier("explainGuide")
        }
        .padding(.horizontal, 12)
        .padding(.top, 12)
        .padding(.bottom, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.accent.opacity(0.08), in: .rect(cornerRadius: 12))
    }

    private var controls: some View {
        VStack(spacing: 10) {
            if !isComplete {
                // Grilles très dures : la suite se calcule pendant qu'on lit.
                HStack(spacing: 8) {
                    ProgressView()
                    Text(L("Calcul de la suite…")).font(.subheadline).foregroundStyle(Palette.secondaryText)
                }
                .accessibilityIdentifier("explainComputing")
            }
            HStack(spacing: 10) {
                Button {
                    withAnimation(Motion.animation(.snappy)) { show(index - 1) }
                } label: {
                    Label(L("Précédent"), systemImage: "chevron.left").frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.glass)
                .disabled(index == 0)
                .accessibilityIdentifier("explainPrevious")
                Button {
                    withAnimation(Motion.animation(.snappy)) { show(index + 1) }
                } label: {
                    Label(L("Suivant"), systemImage: "chevron.right").labelStyle(.titleAndIcon).frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.glassProminent)
                .tint(Palette.accentStrong)
                .disabled(index >= (isComplete ? steps.count : steps.count - 1))
                .accessibilityIdentifier("explainNext")
            }
            // Saute les singletons pour aller au prochain coup qui fait la difficulté de la grille.
            if let next = steps.indices.first(where: { $0 > index && steps[$0].isKey }) {
                Button {
                    withAnimation(Motion.animation(.snappy)) { show(next) }
                } label: {
                    Label(L("Étape clé suivante"), systemImage: "forward.end").frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(.glass)
                .accessibilityIdentifier("explainNextKey")
            }
            if index > 0 {
                Button(L("Revenir au début")) { withAnimation(Motion.animation(.snappy)) { show(0) } }
                    .font(.subheadline)
            }
        }
    }

    // MARK: - Techniques

    private func techniquesCard(_ e: CoachedSolution) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(L("Techniques utilisées"), systemImage: "graduationcap").font(.headline)
            ForEach(e.tactics, id: \.tactic) { item in
                // Touche une technique pour aller à sa première utilisation.
                Button {
                    if let i = e.steps.firstIndex(where: { $0.tactic == item.tactic }) {
                        withAnimation(Motion.animation(.snappy)) { show(i) }
                    }
                } label: {
                    HStack {
                        Circle().fill(item.tactic.gridLevel.tint).frame(width: 8, height: 8)
                        Text(item.tactic.name)
                        Spacer()
                        Text("× \(item.count)").foregroundStyle(Palette.secondaryText).monospacedDigit()
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            if e.reveals > 0 {
                HStack {
                    Circle().fill(Level.legende.tint).frame(width: 8, height: 8)
                    Text(L("Au-delà des techniques classiques"))
                    Spacer()
                    Text("× \(e.reveals)").foregroundStyle(Palette.secondaryText).monospacedDigit()
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

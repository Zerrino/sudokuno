import SwiftUI
import SudokuKit

/// L'explication d'un coup, à lire d'un bloc ou à suivre temps par temps sur la grille (`ExplainBoard`, qui reçoit les
/// mêmes `beat` et `walked`). Partagée par l'explication d'une grille et par les fiches de techniques.
struct StepExplanation: View {
    let step: CoachStep
    /// Temps montré seul sur la grille. `nil` = vue d'ensemble. L'écran qui change de coup le remet à zéro dans le même
    /// changement : un autre coup peut avoir moins de temps.
    @Binding var beat: Int?
    /// Preuve par l'absurde déroulée sur la grille : nombre de conséquences déjà appliquées. `nil` = vue d'ensemble.
    @Binding var walked: Int?
    /// Dérouler les suppositions imbriquées des preuves par l'absurde.
    @State private var detailed = false

    /// Jamais hors limites, même pendant le changement de coup.
    private var current: Int? { beat.flatMap { step.beats.indices.contains($0) ? $0 : nil } }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if current == nil { beatList }
            if let proof = step.proof, current == nil { proofList(proof) } else { beatControls }
        }
    }

    /// L'explication, temps par temps. Toucher un temps ne montre que lui sur la grille.
    @ViewBuilder
    private var beatList: some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(step.beats.enumerated()), id: \.offset) { i, b in
                // Le titre du temps n'est répété que quand il change : une longue chaîne reste une seule suite de « pourquoi ».
                let isNew = i == 0 || step.beats[i - 1].role != b.role
                Button {
                    withAnimation(Motion.animation(.snappy)) { walked = nil; beat = i }
                } label: {
                    beatText(b, titled: isNew)
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                // VoiceOver : « ligne 2, colonne 5 » au lieu de « L2C5 » (le texte affiché ne change pas).
                .accessibilityLabel(StepText.spoken { CoachText.role(b.role) + ". " + CoachText.text(b) })
                .accessibilityHint(L("Montre ce moment du raisonnement sur la grille"))
                .accessibilityIdentifier(i == 0 ? "explainReason" : "explainBeat-\(i)")
            }
        }
    }

    private func beatText(_ b: Beat, titled: Bool) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            if titled {
                Text(CoachText.role(b.role)).font(.caption.weight(.bold)).foregroundStyle(b.role == .conclude ? Palette.success : Palette.accent)
            }
            ForEach(Array(b.lines.enumerated()), id: \.offset) { _, line in
                Text(CoachText.text(line))
                    .fontWeight(b.role == .conclude ? .semibold : .regular)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Avancer d'un temps à l'autre. Les boutons restent juste sous la grille, à la même place : seule la phrase change.
    private var beatControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let b = current {
                HStack(spacing: 10) {
                    Button { withAnimation(Motion.animation(.snappy)) { beat = b - 1 } } label: { Image(systemName: "chevron.left").frame(minWidth: 40, minHeight: 32) }
                        .disabled(b == 0)
                        .accessibilityLabel(L("Moment précédent"))
                        .accessibilityIdentifier("explainBeatBack")
                    Text("\(b + 1) / \(step.beats.count)").font(.subheadline).monospacedDigit().foregroundStyle(Palette.secondaryText)
                        .frame(minWidth: 52)
                        .accessibilityLabel(L("Moment %1$@ sur %2$@", "\(b + 1)", "\(step.beats.count)"))
                        .accessibilityIdentifier("explainBeatCount")
                    Button { withAnimation(Motion.animation(.snappy)) { beat = b + 1 } } label: { Image(systemName: "chevron.right").frame(minWidth: 40, minHeight: 32) }
                        .disabled(b >= step.beats.count - 1)
                        .accessibilityLabel(L("Moment suivant"))
                        .accessibilityIdentifier("explainBeatForward")
                    Spacer(minLength: 0)
                    Button { withAnimation(Motion.animation(.snappy)) { beat = nil } } label: {
                        Image(systemName: "list.bullet").frame(minWidth: 40, minHeight: 32)
                    }
                    .accessibilityLabel(L("Revenir à la vue d'ensemble"))
                    .accessibilityIdentifier("explainBeatStop")
                }
                beatText(step.beats[b], titled: true)
                    .font(.body.weight(.regular))
                    .padding(12)
                    .background(Palette.accent.opacity(0.08), in: .rect(cornerRadius: 12))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(StepText.spoken { CoachText.role(step.beats[b].role) + ". " + CoachText.text(step.beats[b]) })
                    .accessibilityIdentifier("explainCurrentBeat")
            } else {
                Button { withAnimation(Motion.animation(.snappy)) { walked = nil; beat = 0 } } label: {
                    Label(L("Suivre le raisonnement sur la grille"), systemImage: "play.circle").frame(minHeight: 32)
                }
                .accessibilityIdentifier("explainBeats")
            }
            legend
        }
        .buttonStyle(.glass)
        .font(.subheadline.weight(.semibold))
    }

    /// Le sens des couleurs, seulement celles que ce coup utilise.
    @ViewBuilder
    private var legend: some View {
        if step.tactic.family == .fish {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 16) { fishLegend }
                VStack(alignment: .leading, spacing: 6) { fishLegend }
            }
            .font(.footnote)
            .foregroundStyle(Palette.secondaryText)
        }
        if !step.links.isEmpty || !step.branches.isEmpty {
            legendText(L("Vert : vrai. Bleu : faux. Rouge : retiré. Trait plein : si l'un est faux, l'autre est vrai. Pointillé : si l'un est vrai, l'autre est faux."))
                .accessibilityIdentifier("explainLegend")
        } else if step.beats.contains(where: { !$0.paint.excluded.isEmpty }) {
            legendText(L("Rouge barré : exclu. Gris : mis de côté pour l'instant."))
        }
    }

    @ViewBuilder
    private var fishLegend: some View {
        swatch(Palette.hintRegion, L("Zones de départ"))
        swatch(ExplainBoard.coverRegion, L("Zones d'arrivée"))
    }

    private func swatch(_ color: Color, _ title: String) -> some View {
        HStack(spacing: 6) {
            RoundedRectangle(cornerRadius: 4, style: .continuous).fill(color)
                .overlay(RoundedRectangle(cornerRadius: 4, style: .continuous).strokeBorder(Palette.gridLine))
                .frame(width: 18, height: 18)
                .accessibilityHidden(true)
            Text(title)
        }
    }

    private func legendText(_ text: String) -> some View {
        Text(text).font(.footnote.weight(.regular)).foregroundStyle(Palette.secondaryText).fixedSize(horizontal: false, vertical: true)
    }

    /// Preuve par l'absurde : une ligne par conséquence, les suppositions imbriquées en retrait.
    /// Chaque ligne qui fait avancer l'hypothèse est un bouton (flèche visible) : il montre la grille à ce moment,
    /// comme on la suivrait au crayon. Le bouton « Dérouler la supposition » fait la même chose depuis le début.
    @ViewBuilder
    private func proofList(_ proof: ForcingProof) -> some View {
        // Mêmes lignes rédigées pour VoiceOver (« ligne 2, colonne 5 ») : mêmes `id`, même ordre.
        let spoken = StepText.spoken { StepText.proofLines(proof, detailed: detailed) }
        VStack(alignment: .leading, spacing: 6) {
            ForEach(StepText.proofLines(proof, detailed: detailed)) { line in
                let dimmed = walked.map { w in line.reached.map { $0 > w } ?? false } ?? false
                let content = HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(line.isConclusion ? "⇒" : "•").foregroundStyle(line.isConclusion ? Palette.error : Palette.secondaryText)
                        .accessibilityHidden(true)
                    Text(line.text)
                        .fontWeight(line.isConclusion || line.reached == walked ? .semibold : .regular)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityLabel(line.id < spoken.count ? spoken[line.id].text : line.text)
                }
                .font(.subheadline)
                .padding(.leading, CGFloat(line.indent) * 16)
                .opacity(dimmed ? 0.35 : 1)
                if let r = line.reached {
                    Button {
                        withAnimation(Motion.animation(.snappy)) { beat = nil; walked = min(r, proof.links.count) }
                    } label: {
                        HStack(alignment: .firstTextBaseline, spacing: 4) {
                            content
                            Image(systemName: "chevron.right.circle")
                                .font(.subheadline)
                                .foregroundStyle(Palette.accent)
                                .accessibilityHidden(true)
                        }
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(L("Montre la grille à ce moment de la supposition"))
                    .accessibilityIdentifier("explainProofLine")
                } else {
                    content
                }
            }
        }
        .accessibilityIdentifier("explainProof")
        HStack(spacing: 10) {
            if let w = walked {
                Button {
                    withAnimation(Motion.animation(.snappy)) { walked = w - 1 }
                } label: { Image(systemName: "chevron.left").frame(minWidth: 44, minHeight: 44) }
                    .disabled(w == 0)
                    .accessibilityLabel(L("Coup précédent de la supposition"))
                    .accessibilityIdentifier("explainWalkBack")
                Button {
                    withAnimation(Motion.animation(.snappy)) { walked = w + 1 }
                } label: { Image(systemName: "chevron.right").frame(minWidth: 44, minHeight: 44) }
                    .disabled(w >= proof.links.count)
                    .accessibilityLabel(L("Coup suivant de la supposition"))
                    .accessibilityIdentifier("explainWalkForward")
                Button(L("Revenir à la vue d'ensemble")) { withAnimation(Motion.animation(.snappy)) { walked = nil } }
                    .accessibilityIdentifier("explainWalkStop")
            } else {
                Button {
                    withAnimation(Motion.animation(.snappy)) { beat = nil; walked = 0 }
                } label: {
                    Label(L("Dérouler la supposition sur la grille"), systemImage: "play.circle")
                }
                .accessibilityIdentifier("explainWalk")
            }
        }
        .buttonStyle(.glass)
        .font(.subheadline.weight(.semibold))
        if proof.isNested {
            Button(detailed ? L("Masquer les preuves imbriquées") : L("Détailler les preuves imbriquées")) { detailed.toggle() }
                .font(.subheadline.weight(.semibold))
                .accessibilityIdentifier("explainProofDetail")
        }
    }
}

/// Les gestes d'une technique, numérotés : ils se font dans l'ordre.
struct SpottingSteps: View {
    let steps: [Say]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(steps.enumerated()), id: \.offset) { i, step in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("\(i + 1).").monospacedDigit().fontWeight(.semibold)
                    Text(CoachText.text(step)).fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .combine)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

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
    /// Dérouler les suppositions imbriquées des preuves par l'absurde.
    @State private var detailed = false
    /// Preuve par l'absurde déroulée sur la grille : nombre de conséquences déjà appliquées. `nil` = vue d'ensemble.
    @State private var walked: Int?
    /// Temps de l'explication montré seul sur la grille. `nil` = vue d'ensemble de l'étape.
    @State private var beat: Int?
    @AppStorage(SettingKey.uniqueness) private var uniqueness = true

    var body: some View {
        GeometryReader { geo in
            VStack(spacing: 12) {
                if let solution, !steps.isEmpty {
                    let step = index < steps.count ? steps[index] : nil
                    // La grille reste fixée en haut : on lit le raisonnement dessous sans la perdre de vue.
                    ExplainBoard(givens: givens, step: step, solution: solution, walked: walked, beat: beat)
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
                if let t = step?.tactic { LevelPill(level: t.level) }
            }
            if let step {
                Text(step.step.map(CoachText.title) ?? L("Au-delà des techniques classiques"))
                    .font(.title3.weight(.bold))
                    .accessibilityIdentifier("explainTechnique")
                if let coach = step.step {
                    if beat == nil { beatList(coach) }
                    if let proof = coach.proof, beat == nil { proofList(proof) } else { beatControls(coach) }
                    if let t = step.tactic { tipBox(CoachText.tip(t)) }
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

    /// L'explication, temps par temps. Toucher un temps ne montre que lui sur la grille.
    @ViewBuilder
    private func beatList(_ step: CoachStep) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            ForEach(Array(step.beats.enumerated()), id: \.offset) { i, b in
                // Le titre du temps n'est répété que quand il change : une longue chaîne reste une seule suite de « pourquoi ».
                let isNew = i == 0 || step.beats[i - 1].role != b.role
                Button {
                    withAnimation(Motion.animation(.snappy)) { walked = nil; beat = i }
                } label: {
                    beatText(b, titled: isNew)
                        .frame(minHeight: 32)
                        .padding(.vertical, 4)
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

    /// Avancer d'un temps à l'autre : seule la phrase en cours reste affichée, juste sous la grille qui la montre.
    private func beatControls(_ step: CoachStep) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            if let b = beat {
                beatText(step.beats[b], titled: true)
                    .font(.body.weight(.regular))
                    .padding(10)
                    .background(Palette.accent.opacity(0.08), in: .rect(cornerRadius: 12))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(StepText.spoken { CoachText.role(step.beats[b].role) + ". " + CoachText.text(step.beats[b]) })
                    .accessibilityIdentifier("explainCurrentBeat")
                Text("\(b + 1) / \(step.beats.count)").font(.footnote).monospacedDigit().foregroundStyle(Palette.secondaryText)
                HStack(spacing: 10) {
                    Button { withAnimation(Motion.animation(.snappy)) { beat = b - 1 } } label: { Image(systemName: "chevron.left").frame(minWidth: 44, minHeight: 44) }
                        .disabled(b == 0)
                        .accessibilityLabel(L("Moment précédent"))
                        .accessibilityIdentifier("explainBeatBack")
                    Button { withAnimation(Motion.animation(.snappy)) { beat = b + 1 } } label: { Image(systemName: "chevron.right").frame(minWidth: 44, minHeight: 44) }
                        .disabled(b >= step.beats.count - 1)
                        .accessibilityLabel(L("Moment suivant"))
                        .accessibilityIdentifier("explainBeatForward")
                    Button(L("Revenir à la vue d'ensemble")) { withAnimation(Motion.animation(.snappy)) { beat = nil } }
                        .accessibilityIdentifier("explainBeatStop")
                }
            } else {
                Button { withAnimation(Motion.animation(.snappy)) { beat = 0 } } label: {
                    Label(L("Suivre le raisonnement sur la grille"), systemImage: "play.circle")
                }
                .accessibilityIdentifier("explainBeats")
            }
            if !step.links.isEmpty || !step.branches.isEmpty {
                Text(L("Vert : vrai. Bleu : faux. Rouge : retiré. Trait plein : si l'un est faux, l'autre est vrai. Pointillé : si l'un est vrai, l'autre est faux."))
                    .font(.footnote)
                    .foregroundStyle(Palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("explainLegend")
            }
        }
        .buttonStyle(.glass)
        .font(.subheadline.weight(.semibold))
    }

    private func tipBox(_ tip: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(L("Comment le repérer"), systemImage: "eye").font(.subheadline.weight(.semibold)).foregroundStyle(Palette.accent)
            Text(tip).font(.subheadline).foregroundStyle(Palette.secondaryText).fixedSize(horizontal: false, vertical: true)
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.accent.opacity(0.08), in: .rect(cornerRadius: 12))
        .accessibilityIdentifier("explainTip")
    }

    /// Preuve par l'absurde : une ligne par conséquence, les suppositions imbriquées en retrait.
    /// Chaque ligne qui fait avancer l'hypothèse est un bouton (flèche visible) : il montre la grille à ce moment,
    /// comme on la suivrait au crayon. Le bouton « Dérouler l'hypothèse » fait la même chose depuis le début.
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
                    .accessibilityHint(L("Montre la grille à ce moment de l'hypothèse"))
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
                    .accessibilityLabel(L("Coup précédent de l'hypothèse"))
                    .accessibilityIdentifier("explainWalkBack")
                Button {
                    withAnimation(Motion.animation(.snappy)) { walked = w + 1 }
                } label: { Image(systemName: "chevron.right").frame(minWidth: 44, minHeight: 44) }
                    .disabled(w >= proof.links.count)
                    .accessibilityLabel(L("Coup suivant de l'hypothèse"))
                    .accessibilityIdentifier("explainWalkForward")
                Button(L("Revenir à la vue d'ensemble")) { withAnimation(Motion.animation(.snappy)) { walked = nil } }
                    .accessibilityIdentifier("explainWalkStop")
            } else {
                Button {
                    withAnimation(Motion.animation(.snappy)) { beat = nil; walked = 0 }
                } label: {
                    Label(L("Dérouler l'hypothèse sur la grille"), systemImage: "play.circle")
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
                        Circle().fill(item.tactic.level.tint).frame(width: 8, height: 8)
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

/// La grille d'une étape : chiffres posés, candidats restants, motif et effets du coup mis en couleur.
private struct ExplainBoard: View {
    let givens: SudokuKit.Grid
    /// `nil` : grille résolue.
    let step: CoachedStep?
    let solution: SudokuKit.Grid
    /// Preuve par l'absurde déroulée : nombre de conséquences appliquées (`nil` = vue d'ensemble).
    var walked: Int?
    /// Temps de l'explication montré seul (`nil` = vue d'ensemble).
    var beat: Int?

    var body: some View {
        if let step, let proof = step.step?.proof, let walked {
            hypothesis(step, proof, walked)
        } else {
            overview
        }
    }

    private var overview: some View {
        let marks = step.map { Marks($0, beat: beat) }
        return BoardFrame { i, size in
            let value = step?.values[i] ?? solution[i]
            ZStack {
                marks?.background(i) ?? .clear
                if value != 0 {
                    GridGlyph(digit: value, given: givens[i] != 0, color: givens[i] != 0 ? Palette.given : Palette.entry, size: size)
                } else if let step, let marks {
                    NotesView(notes: step.candidates[i], size: size) { marks.color(i, $0) }
                }
            }
            .frame(width: size, height: size)
        }
        .overlay { if let links = marks?.links, !links.isEmpty { LinksLayer(links: links) } }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L("Explication pas à pas"))
        .accessibilityIdentifier("explainBoard")
    }

    /// La grille pendant l'hypothèse : les chiffres posés « pour voir » en bleu, le dernier en surbrillance,
    /// et à la fin l'endroit où tout casse en rouge.
    private func hypothesis(_ step: CoachedStep, _ proof: ForcingProof, _ walked: Int) -> some View {
        let state = proof.state(after: walked, values: step.values, candidates: step.candidates)
        let done = walked >= proof.links.count
        var broken = Set<Int>()
        if done {
            switch proof.contradiction {
            case .emptyCell(let c): broken = [c]
            case .noPlace(let u, _): broken = Set(Sudoku.units[u])
            }
        }
        // Candidat qu'une preuve imbriquée vient d'exclure, s'il y en a un à cette étape.
        var excluded: CandidateRef?
        if walked > 0, case .exclusion(let inner) = proof.links[walked - 1] { excluded = inner.assumption }
        let last = excluded == nil ? state.hypothetical.last : nil
        return BoardFrame { i, size in
            let value = state.values[i]
            let supposed = state.hypothetical.contains(i)
            ZStack {
                if broken.contains(i) { Palette.errorFill }
                else if i == last || i == excluded?.cell { Palette.hintCell }
                else if supposed { Palette.freeze.opacity(0.14) }
                if value != 0 {
                    GridGlyph(digit: value, given: givens[i] != 0,
                              color: supposed ? Palette.freeze : (givens[i] != 0 ? Palette.given : Palette.entry), size: size,
                              keepColor: supposed)
                } else {
                    NotesView(notes: state.candidates[i] | (i == excluded?.cell ? Sudoku.bit(excluded!.digit) : 0), size: size) { d in
                        i == excluded?.cell && d == excluded?.digit ? Palette.error : nil
                    }
                }
            }
            .frame(width: size, height: size)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L("Explication pas à pas"))
        .accessibilityIdentifier("explainHypothesis")
    }

    /// Couleurs d'une étape (ou d'un seul temps de son explication), calculées une fois.
    /// Vert : le motif, ou ce qui est vrai dans le raisonnement ; bleu : l'autre couleur, ou ce qui est faux ; rouge : retiré.
    struct Marks {
        private var region = Set<Int>()
        private var focus = Set<Int>()
        private var other = Set<Int>()
        private var target = Set<Int>()
        private var removedCells = Set<Int>()
        let links: [InferenceLink]
        /// Clé = case * 9 + chiffre - 1.
        private var colors: [Int: Color] = [:]

        init(_ s: CoachedStep, beat: Int?) {
            var paint = Paint.empty
            if let step = s.step { paint = beat.map { step.beats[$0].paint } ?? step.overview }
            links = paint.links
            for u in paint.units { region.formUnion(Sudoku.units[u]) }
            focus = Set(paint.cells)
            other = Set(paint.otherCells)
            for r in paint.off { colors[r.cell * 9 + Int(r.digit) - 1] = Palette.freeze }
            for r in paint.on { colors[r.cell * 9 + Int(r.digit) - 1] = Palette.success }
            guard paint.showsResult || s.step == nil else { return }
            for e in s.eliminations {
                removedCells.insert(e.cell)
                colors[e.cell * 9 + Int(e.digit) - 1] = Palette.error
            }
            for p in s.placements {
                target.insert(p.cell)
                colors[p.cell * 9 + Int(p.digit) - 1] = Palette.success
            }
        }

        func color(_ cell: Int, _ digit: UInt8) -> Color? { colors[cell * 9 + Int(digit) - 1] }

        func background(_ i: Int) -> Color {
            if target.contains(i) { return Palette.hintCell }
            if focus.contains(i) { return Palette.hintCell.opacity(0.45) }
            if other.contains(i) { return Palette.freeze.opacity(0.16) }
            if removedCells.contains(i) { return Palette.errorFill }
            if region.contains(i) { return Palette.hintRegion }
            return .clear
        }
    }
}

/// Les liens d'une chaîne, tracés de candidat à candidat : trait plein = lien fort, pointillé = lien faible.
private struct LinksLayer: View {
    let links: [InferenceLink]

    var body: some View {
        Canvas { context, size in
            let cell = min(size.width, size.height) / 9
            func center(_ n: InferenceNode) -> CGPoint {
                let cells = n.cells.cells
                let columns = cells.reduce(0) { $0 + $1 % 9 }, rows = cells.reduce(0) { $0 + $1 / 9 }
                let count = CGFloat(cells.count)
                let d = Int(n.digit) - 1
                // Place du petit chiffre dans la case (voir `NotesView`).
                let dx = CGFloat(d % 3 - 1) / 3.2, dy = CGFloat(d / 3 - 1) / 3.2
                let x = CGFloat(columns) / count + 0.5 + dx
                let y = CGFloat(rows) / count + 0.5 + dy
                return CGPoint(x: x * cell, y: y * cell)
            }
            for l in links {
                let a = center(l.from), b = center(l.to)
                let length = hypot(b.x - a.x, b.y - a.y)
                let gap = cell * 0.17
                guard length > gap * 2 else { continue }
                let ux = (b.x - a.x) / length, uy = (b.y - a.y) / length
                let start = CGPoint(x: a.x + ux * gap, y: a.y + uy * gap), end = CGPoint(x: b.x - ux * gap, y: b.y - uy * gap)
                // Légère courbe : un lien ne passe pas sur les candidats alignés entre ses deux bouts.
                // Elle se courbe vers le centre, pour ne jamais sortir de la grille.
                let middle = CGPoint(x: size.width / 2 - (a.x + b.x) / 2, y: size.height / 2 - (a.y + b.y) / 2)
                let side: CGFloat = -uy * middle.x + ux * middle.y >= 0 ? 1 : -1
                let bend = side * min(length * 0.14, cell * 0.6)
                let control = CGPoint(x: (a.x + b.x) / 2 - uy * bend, y: (a.y + b.y) / 2 + ux * bend)
                var path = Path()
                path.move(to: start)
                path.addQuadCurve(to: end, control: control)
                let ink = Palette.accent.opacity(l.isStrong ? 0.9 : 0.6)
                context.stroke(path, with: .color(ink), style: StrokeStyle(lineWidth: max(1.2, cell * 0.04), lineCap: .round, dash: l.isStrong ? [] : [cell * 0.09, cell * 0.09]))
                // Pointe : dans quel sens se lit le raisonnement.
                let angle = atan2(end.y - control.y, end.x - control.x), arrow = cell * 0.14
                var head = Path()
                head.move(to: end)
                head.addLine(to: CGPoint(x: end.x - arrow * cos(angle - 0.45), y: end.y - arrow * sin(angle - 0.45)))
                head.addLine(to: CGPoint(x: end.x - arrow * cos(angle + 0.45), y: end.y - arrow * sin(angle + 0.45)))
                head.closeSubpath()
                context.fill(head, with: .color(ink))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

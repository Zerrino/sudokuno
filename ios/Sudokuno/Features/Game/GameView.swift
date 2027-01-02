import SwiftUI
import SudokuKit

struct GameView: View {
    @Environment(AppModel.self) private var model
    @Environment(Router.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @Bindable var session: GameSession

    @AppStorage(SettingKey.showMistakes) private var showMistakes = true
    @AppStorage(SettingKey.hintsEnabled) private var hintsSetting = true
    @AppStorage(SettingKey.bigScreen) private var bigScreen = false
    @State private var summary: CompletionSummary?
    /// Grille ratée : l'écran d'échec est affiché (on peut le fermer pour regarder ses erreurs).
    @State private var showFailure = false
    @State private var codeCopied = false
    @State private var confirmAbandon = false
    /// Technique d'un indice dont la fiche est ouverte.
    @State private var openedTechnique: Tactic?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var timerRunning: Bool { scenePhase == .active && !session.isOver }

    var body: some View {
        content
            // Écran de jeu à mise en page fixe : aux tailles d'accessibilité, l'en-tête et les touches débordaient
            // et la grille rétrécissait. Le réglage « Grand écran » agrandit la grille et les touches.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            // Fiche ouverte depuis l'indice, au-dessus de la partie (hors de la limite de taille du texte).
            .techniqueSheet($openedTechnique)
    }

    private var content: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height && geo.size.width > 700
            ZStack {
                Palette.background.ignoresSafeArea()
                if wide {
                    HStack(spacing: 28) {
                        BoardView(session: session)
                            .frame(maxHeight: .infinity)
                        VStack(spacing: 18) {
                            header
                            infoRow
                            hintBanner
                            Spacer(minLength: 0)
                            validateButton
                            ControlsView(session: session, big: bigScreen)
                            NumberPad(session: session, layout: .grid, big: bigScreen)
                                .frame(maxWidth: 360)
                        }
                        .frame(width: min(400, geo.size.width * 0.38))
                    }
                    .padding(bigScreen ? 10 : 24)
                } else {
                    VStack(spacing: 14) {
                        header
                        infoRow
                        // Le bandeau d'indice s'affiche sous la grille sans la faire bouger (avant, elle remontait de
                        // 80 pt à chaque indice).
                        BoardWithHint(spacing: 14) {
                            BoardView(session: session)
                            hintBanner
                        }
                        .padding(.top, 4)
                        validateButton
                        ControlsView(session: session, big: bigScreen)
                        NumberPad(session: session, layout: .row, big: bigScreen)
                    }
                    // Grand écran : la grille va d'un bord à l'autre, sans largeur maximale.
                    .padding(.horizontal, bigScreen ? 4 : 16)
                    .padding(.vertical, bigScreen ? 4 : 8)
                    .frame(maxWidth: bigScreen ? .infinity : (geo.size.width > 700 ? 820 : 640))
                    .frame(maxWidth: .infinity)
                }
            }
            // Écran de fin affiché : VoiceOver ne doit plus atteindre la grille ni les touches en dessous.
            .accessibilityHidden(summary != nil || showFailure)
            .overlay {
                ZStack {
                    if let summary {
                        CompletionView(summary: summary, givens: session.puzzle.givens)
                            .transition(Motion.transition(.opacity.combined(with: .scale(scale: 0.95)), reduced: reduceMotion))
                    }
                    if showFailure {
                        FailureView(session: session) { withAnimation(Motion.animation(.default)) { showFailure = false } }
                            .transition(Motion.transition(.opacity.combined(with: .scale(scale: 0.95)), reduced: reduceMotion))
                    }
                }
            }
        }
        // Clavier physique : seulement les raccourcis des boutons visibles (chiffres, N, H), listés dans Réglages › Clavier physique.
        // Ni flèches ni ⌫ : sur iOS, les capter demande une vue premier répondeur, qui fait apparaître le clavier à l'écran
        // quand un menu s'ouvre (iOS 26). Tout raccourci ajouté doit être vérifié (test4) et listé dans les réglages.
        .task(id: timerRunning) {
            guard timerRunning else { return }
            var ticks = 0
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                if Task.isCancelled { break }
                session.tick()
                ticks += 1
                if ticks % 10 == 0 { model.save(session) }
            }
        }
        .onChange(of: session.lastEvent) { _, event in
            switch event {
            case .placed(_, let correct, let units, _):
                if !correct { Haptics.error() } else if units > 0 { Haptics.unit() } else { Haptics.tap() }
            case .completed:
                Haptics.success()
                withAnimation(Motion.animation(.spring(duration: 0.5))) { summary = model.complete(session) }
            case .failed:
                Haptics.error()
                model.fail(session)
                withAnimation(Motion.animation(.spring(duration: 0.5))) { showFailure = true }
            case nil:
                break
            }
        }
        .onDisappear { model.save(session) }
        // Le réglage des indices s'applique tout de suite à la partie, sauf si un indice y a déjà servi.
        .onAppear { session.syncHints(hintsSetting) }
        .onChange(of: hintsSetting) { _, on in session.syncHints(on) }
    }

    /// Mode validation : quand la grille est pleine, c'est au joueur de la faire vérifier.
    @ViewBuilder
    private var validateButton: some View {
        if session.canValidate {
            Button {
                withAnimation(Motion.animation(.snappy)) { session.validate() }
            } label: {
                Label(L("Valider la grille"), systemImage: "checkmark.seal.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 46)
            }
            .buttonStyle(.glassProminent)
            .tint(Palette.accentStrong)
            .accessibilityIdentifier("validateButton")
            .transition(Motion.transition(.move(edge: .bottom).combined(with: .opacity), reduced: reduceMotion))
        } else if session.isFailed && !showFailure {
            Button {
                withAnimation(Motion.animation(.default)) { showFailure = true }
            } label: {
                Label(L("Grille ratée"), systemImage: "xmark.octagon.fill").frame(maxWidth: .infinity, minHeight: 46)
            }
            .buttonStyle(.glass)
            .tint(Palette.error)
            .accessibilityIdentifier("failureReopen")
        }
    }

    // MARK: - En-tête

    private var header: some View {
        HStack {
            Button {
                model.save(session)
                router.activeGame = nil
            } label: {
                Image(systemName: "xmark")
                    .font(.headline)
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .accessibilityLabel(L("Fermer"))
            .accessibilityIdentifier("closeGame")

            Spacer()
            VStack(spacing: 2) {
                Text(title).font(.headline)
                GameClock(session: session)
            }
            Spacer()

            Menu {
                Button {
                    UIPasteboard.general.string = session.puzzle.code.string
                    codeCopied = true
                } label: {
                    // Un code qui contient la grille (60 caractères) serait coupé dans le menu : il s'affiche en entier une fois copié.
                    Label(session.puzzle.code.grid == nil ? L("Copier le code %@", session.puzzle.code.string) : L("Copier le code"), systemImage: "doc.on.doc")
                }
                ShareLink(item: ShareContent.inviteMessage(code: session.puzzle.code, level: session.puzzle.level, rating: session.rating)) {
                    Label(L("Partager cette grille"), systemImage: "square.and.arrow.up")
                }
                if !session.isOver {
                    Divider()
                    Button(role: .destructive) {
                        confirmAbandon = true
                    } label: {
                        Label(L("Abandonner la partie"), systemImage: "flag")
                    }
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.headline)
                    .frame(width: 36, height: 36)
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .accessibilityLabel(L("Plus d'options"))
        }
        .confirmationDialog(L("Abandonner cette partie ?"), isPresented: $confirmAbandon, titleVisibility: .visible) {
            Button(L("Abandonner"), role: .destructive) {
                model.abandon(session)
                router.activeGame = nil
            }
            Button(L("Annuler"), role: .cancel) {}
        } message: {
            Text(L("Elle sera rangée dans l'historique avec les parties terminées. Tu pourras la reprendre à tout moment."))
        }
        .alert(L("Code copié"), isPresented: $codeCopied) {
            Button(L("OK"), role: .cancel) {}
        } message: {
            Text(session.puzzle.code.string)
        }
    }

    private var title: String {
        GameMode.title(session.mode, code: session.puzzle.code, level: session.puzzle.level, rating: session.rating)
    }

    private var infoRow: some View {
        HStack(spacing: 14) {
            if session.practice {
                Label(L("Entraînement"), systemImage: "figure.run")
                    .foregroundStyle(Palette.secondaryText)
                    .accessibilityIdentifier("practiceMode")
            }
            if session.strict && !session.isFailed {
                // Mode validation : aucun compteur, rien n'est signalé avant la fin.
                Label(L("Validation à la fin"), systemImage: "checkmark.shield")
                    .foregroundStyle(Palette.secondaryText)
                    .accessibilityIdentifier("strictMode")
            } else if showMistakes || session.mistakeLimit != nil || session.isFailed {
                // Erreurs commises, et le maximum toléré à ce niveau.
                Label(session.mistakeLimit.map { "\(session.mistakes)/\($0)" } ?? "\(session.mistakes)", systemImage: "xmark.circle")
                    .foregroundStyle(session.mistakes > 0 ? Palette.error : Palette.secondaryText)
                    .accessibilityLabel(session.mistakeLimit.map { L("Erreurs : %1$lld sur %2$lld", session.mistakes, $0) }
                                        ?? L("%lld erreurs", session.mistakes))
                    .accessibilityIdentifier("mistakes")
            }
            // Légende : ni indice ni compteur d'indices (`GameSession.hintsAvailable`).
            if session.hintsAvailable {
                Label("\(session.hintsUsed)/\(GameSession.maxHints)", systemImage: "lightbulb")
                    .foregroundStyle(Palette.secondaryText)
                    .accessibilityLabel(L("%1$lld indices utilisés sur %2$lld", session.hintsUsed, GameSession.maxHints))
            } else {
                Label(L("Sans aide"), systemImage: "lightbulb.slash")
                    .foregroundStyle(Palette.secondaryText)
            }
            Spacer()
            if let challenge = session.challenge {
                ChallengeLabel(session: session, challenge: challenge)
            }
        }
        .font(.subheadline.weight(.semibold))
        .labelStyle(.titleAndIcon)
    }

    @ViewBuilder
    private var hintBanner: some View {
        if let hint = session.activeHint {
            HintBanner(hint: hint, stage: session.hintStage) {
                withAnimation(Motion.animation(.snappy)) { session.advanceHint() }
            } onClose: {
                withAnimation(Motion.animation(.snappy)) { session.clearHint() }
            } onTechnique: { openedTechnique = $0 }
            .transition(Motion.transition(.move(edge: .bottom).combined(with: .opacity), reduced: reduceMotion))
        }
    }
}

/// La grille en haut de la place libre, le bandeau d'indice (s'il y en a un) juste dessous. La grille garde sa taille
/// et sa place quand le bandeau s'ouvre ou se ferme, tant qu'il tient dans la place libre ; sinon (petit écran) elle
/// rétrécit juste de ce qu'il faut.
struct BoardWithHint: Layout {
    var spacing: CGFloat = 14

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 360
        let banner = subviews.count > 1 ? subviews[1].sizeThatFits(ProposedViewSize(width: width, height: nil)).height : 0
        return CGSize(width: width, height: proposal.height ?? width + (banner > 0 ? banner + spacing : 0))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let board = subviews.first else { return }
        let width = bounds.width
        let bannerHeight = subviews.count > 1 ? subviews[1].sizeThatFits(ProposedViewSize(width: width, height: nil)).height : 0
        let room = bounds.height - (bannerHeight > 0 ? bannerHeight + spacing : 0)
        let side = max(0, min(width, room))
        board.place(at: CGPoint(x: bounds.midX, y: bounds.minY), anchor: .top, proposal: ProposedViewSize(width: width, height: side))
        if subviews.count > 1 {
            subviews[1].place(at: CGPoint(x: bounds.minX, y: bounds.minY + side + spacing), anchor: .topLeading,
                              proposal: ProposedViewSize(width: width, height: bannerHeight))
        }
    }
}

// MARK: - Contrôles

struct ControlsView: View {
    @Bindable var session: GameSession
    /// Mode grand écran : boutons plus hauts.
    var big = false

    var body: some View {
        HStack(spacing: 10) {
            control(L("Effacer"), "eraser", id: "eraseButton", enabled: !session.isOver) { session.erase() }
            control(session.notesMode ? L("Notes : oui") : L("Notes"), session.notesMode ? "pencil.circle.fill" : "pencil", id: "notesButton",
                    enabled: !session.isOver, active: session.notesMode) {
                session.notesMode.toggle()
            }
            .keyboardShortcut("n", modifiers: [])
            if session.hintsAvailable {
                // Plus d'indice, mais une erreur en rouge : l'indice gratuit reste proposé, avec « ! » à la place de « 0 ».
                let free = session.freeHintAvailable
                control(L("Indice"), "lightbulb", id: "hintButton",
                        enabled: (session.hintsRemaining > 0 || free || session.activeHint != nil) && !session.isOver,
                        badge: free ? "!" : "\(session.hintsRemaining)", badgeActive: free || session.hintsRemaining > 0) {
                    withAnimation(Motion.animation(.snappy)) { session.advanceHint() }
                }
                .accessibilityValue(free ? L("Il y a une erreur") : "\(session.hintsRemaining)")
                .keyboardShortcut("h", modifiers: [])
            }
        }
    }

    private func control(_ title: String, _ symbol: String, id: String, enabled: Bool, active: Bool = false, badge: String? = nil,
                         badgeActive: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: symbol)
                    .font(.title3)
                    .overlay(alignment: .topTrailing) {
                        if let badge {
                            // Fond foncé dans les deux modes : le blanc sur l'accent clair du mode sombre tombait à 1,6:1.
                            Text(badge)
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(.white)
                                .frame(minWidth: 16, minHeight: 16)
                                .background(badgeActive ? Palette.accentStrong : Palette.badgeEmpty, in: .circle)
                                .offset(x: 12, y: -8)
                        }
                    }
                Text(title).font((big ? Font.subheadline : .caption).weight(.medium))
            }
            .frame(maxWidth: .infinity, minHeight: big ? 64 : 50)
            .foregroundStyle(active ? Palette.accent : .primary)
        }
        .buttonStyle(.glass)
        .disabled(!enabled)
        .accessibilityIdentifier(id)
    }
}

struct NumberPad: View {
    enum Layout { case row, grid }
    @Bindable var session: GameSession
    let layout: Layout
    /// Mode grand écran : touches plus grandes.
    var big = false

    var body: some View {
        switch layout {
        case .row:
            HStack(spacing: 6) {
                ForEach(1...9, id: \.self) { key(UInt8($0)) }
            }
        case .grid:
            Grid(horizontalSpacing: 10, verticalSpacing: 10) {
                ForEach(0..<3, id: \.self) { r in
                    GridRow { ForEach(1...3, id: \.self) { key(UInt8(r * 3 + $0)) } }
                }
            }
        }
    }

    private func key(_ d: UInt8) -> some View {
        let done = session.placedCount(d) >= 9
        return Button {
            session.input(d)
        } label: {
            VStack(spacing: 0) {
                // Avec un jeu de symboles : le symbole et son chiffre ; en mode notes, le chiffre seul, sauf avec « Notes en symboles ».
                PadGlyph(digit: d, size: (layout == .grid ? 34 : 28) + (big ? 6 : 0), color: session.notesMode ? Palette.note : Palette.entry,
                         weight: session.notesMode ? .regular : .semibold, notesMode: session.notesMode)
                if !done {
                    Text("\(9 - session.placedCount(d))")
                        .font(.caption2)
                        .foregroundStyle(Palette.secondaryText)
                }
            }
            .frame(maxWidth: .infinity, minHeight: (layout == .grid ? 72 : 58) + (big ? 14 : 0))
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .background(Palette.card, in: .rect(cornerRadius: 12, style: .continuous))
        .opacity(done ? 0.3 : 1)
        .disabled(done || session.isOver)
        .keyboardShortcut(KeyEquivalent(Character("\(d)")), modifiers: [])
        .accessibilityLabel(session.notesMode ? L("Note %lld", Int(d)) : "\(d)")
        .accessibilityIdentifier("key-\(d)")
    }
}

// MARK: - Indice

struct HintBanner: View {
    let hint: Hint
    let stage: Int
    let onNext: () -> Void
    let onClose: () -> Void
    /// Ouvrir la fiche d'une technique citée par l'indice.
    let onTechnique: (Tactic) -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: isError ? "exclamationmark.triangle.fill" : "lightbulb.fill")
                .font(.title3)
                .foregroundStyle(isError ? Palette.error : Palette.flameEnd)
            VStack(alignment: .leading, spacing: 4) {
                if hint.kind == .placement, let t = hint.technique { techniqueButton(t, "hintTechnique") } else { Text(title).font(.subheadline.weight(.bold)) }
                Text(message).font(.subheadline).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    // VoiceOver : « le bloc en haut à gauche » plutôt que « le bloc 1 » (texte affiché inchangé).
                    .accessibilityLabel(StepText.spoken { message })
                if hint.kind == .placement, stage < 2, let t = hint.supportingTechnique { techniqueButton(t, "hintSupport") }
                Button(stage >= 2 ? actionTitle : L("Montrer la case"), action: onNext)
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 44)
                    .contentShape(.rect)
                    .accessibilityIdentifier("hintNext")
            }
            Spacer(minLength: 0)
            Button(action: onClose) {
                Image(systemName: "xmark").font(.footnote.weight(.bold))
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            // La croix reste dans le coin : sa zone de toucher de 44 pt déborde sur la marge du bandeau.
            .padding(.top, -12)
            .padding(.trailing, -12)
            .accessibilityLabel(L("Fermer l'indice"))
            .accessibilityIdentifier("hintClose")
        }
        .padding(14)
        .glassEffect(.regular, in: .rect(cornerRadius: 18))
    }

    /// Le nom d'une technique, qui mène à sa fiche.
    private func techniqueButton(_ t: Tactic, _ id: String) -> some View {
        Button { onTechnique(t) } label: {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(t.name).font(.subheadline.weight(.bold)).multilineTextAlignment(.leading)
                Image(systemName: "info.circle").font(.footnote.weight(.semibold)).foregroundStyle(Palette.accent)
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(.vertical, -12) // zone de toucher de 44 pt sans agrandir le bandeau
        .accessibilityLabel(t.name)
        .accessibilityHint(L("Ouvre la fiche de la technique"))
        .accessibilityIdentifier(id)
    }

    private var isError: Bool { hint.kind == .mistake || hint.kind == .noteMistake }

    private var actionTitle: String {
        switch hint.kind {
        case .mistake: L("Effacer l'erreur")
        case .noteMistake: L("Corriger la note")
        case .placement, .revelation: L("Révéler le chiffre")
        }
    }

    private var title: String {
        switch hint.kind {
        case .mistake: L("Il y a une erreur")
        case .noteMistake: L("Une de tes notes est fausse")
        case .revelation: L("Coup difficile")
        case .placement: hint.technique?.name ?? L("Indice")
        }
    }

    private var message: String {
        switch hint.kind {
        case .mistake:
            return stage >= 2 ? L("Ce chiffre ne correspond pas à la solution.") : L("Un des chiffres de ce bloc est faux.")
        case .noteMistake:
            return stage >= 2 ? L("Le bon chiffre manque dans les notes de cette case.")
                : L("Dans ce bloc, une case a perdu le bon chiffre de ses notes.")
        case .revelation:
            return stage >= 2 ? L("Cette case est la plus contrainte de la grille.")
                : L("Aucune technique classique ne s'applique ici. Regarde ce bloc.")
        case .placement:
            if stage >= 2 { return detail }
            var text = L("Regarde %@.", regionName)
            if let s = hint.supportingTechnique { text += " " + L("Pense d'abord à éliminer des candidats (%@).", s.name) }
            return text
        }
    }

    private var detail: String {
        switch hint.technique {
        case .nakedSingle, .fullHouse: L("Dans cette case, un seul chiffre est encore possible. Lequel ?")
        case .hiddenSingleBox, .hiddenSingleLine: L("Dans %@, un des chiffres manquants ne peut aller que dans cette case. Lequel ?", regionName)
        default: L("Cette case n'a plus qu'une possibilité.")
        }
    }

    private var regionName: String {
        let cells = Set(hint.region)
        for u in 0..<27 where Set(Sudoku.units[u]) == cells {
            switch Sudoku.unitName(u) {
            case .row(let r): return L("la ligne %lld", r + 1)
            case .column(let c): return L("la colonne %lld", c + 1)
            case .box(let b): return StepText.speaking ? StepText.boxName(b) : L("le bloc %lld", b + 1)
            }
        }
        return L("cette zone")
    }
}

/// Score en direct, avec les points du dernier chiffre (« +30 ») qui apparaissent un instant.
private struct LiveScoreLabel: View {
    let score: Int
    let gain: GameSession.Gain?
    @State private var shown: GameSession.Gain?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: 4) {
            Text(L("%@ pts", score.formatted(.number.locale(L10n.locale))))
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Palette.accent)
                .contentTransition(reduceMotion ? .opacity : .numericText())
                .animation(Motion.animation(.snappy, reduced: reduceMotion), value: score)
                .accessibilityIdentifier("liveScore")
            if let shown {
                Text(shown.lucky ? L("+%@ (chance)", "\(shown.points)") : "+\(shown.points)")
                    .font(.caption.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(shown.lucky ? Palette.secondaryText : Palette.success)
                    .transition(Motion.transition(.move(edge: .bottom).combined(with: .opacity), reduced: reduceMotion))
            }
        }
        .task(id: gain?.nonce) {
            guard let gain else { return }
            withAnimation(Motion.animation(.snappy)) { shown = gain }
            try? await Task.sleep(for: .seconds(1.2))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut) { shown = nil }
        }
    }
}

// MARK: - Chrono

/// Chrono et score en direct. Vues à part : le tic de chaque seconde ne redessine qu'elles. Quand il redessinait tout
/// l'écran de jeu, le menu « … » ouvert était reconstruit chaque seconde et un tap sur l'un de ses éléments pouvait se perdre.
private struct GameClock: View {
    let session: GameSession
    @AppStorage(SettingKey.showTimer) private var showTimer = true
    @AppStorage(SettingKey.showScore) private var showScore = true

    var body: some View {
        HStack(spacing: 10) {
            if showTimer {
                Text(TimeFormat.clock(session.elapsed))
                    .font(.subheadline.weight(.medium))
                    .monospacedDigit()
                    .foregroundStyle(Palette.secondaryText)
                    .contentTransition(.numericText())
            }
            if showScore, !session.strict, let score = session.liveScore {
                LiveScoreLabel(score: score, gain: session.lastGain)
            }
        }
    }
}

/// Défi reçu : le temps à battre, en couleur tant qu'il n'est pas dépassé.
private struct ChallengeLabel: View {
    let session: GameSession
    let challenge: Challenge

    var body: some View {
        // Symboles SF à la place des émojis ; l'émoji 💡 reste dans les messages partagés.
        HStack(spacing: 6) {
            Label(L("Battre %@", TimeFormat.clock(challenge.seconds)), systemImage: "flag.checkered")
            Label("\(challenge.hints)", systemImage: "lightbulb")
                .labelStyle(.titleAndIcon)
        }
        .foregroundStyle(session.elapsed < challenge.seconds ? Palette.accent : Palette.error)
        .monospacedDigit()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L("Battre %@", TimeFormat.clock(challenge.seconds)) + ", " + ShareContent.hintsPlain(challenge.hints, enabled: true))
    }
}

import SwiftUI
import SudokuKit

struct CompletionView: View {
    @Environment(AppModel.self) private var model
    @Environment(Router.self) private var router
    let summary: CompletionSummary
    /// Chiffres de départ de la grille, pour en montrer la résolution expliquée.
    let givens: SudokuKit.Grid
    @State private var appeared = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let streak = model.state.streak.current
        ZStack {
            Color.black.opacity(0.3).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 18) {
                    Image(systemName: summary.isPerfect ? "star.circle.fill" : "checkmark.seal.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(summary.isPerfect ? AnyShapeStyle(Palette.flame) : AnyShapeStyle(Palette.success))
                        .symbolEffect(.bounce, value: reduceMotion ? false : appeared)
                        .accessibilityHidden(true)
                    Text(summary.isPerfect ? L("Parfait !") : L("Bravo !"))
                        .font(.largeTitle.weight(.heavy))
                        .accessibilityIdentifier("completionTitle")
                    Text(subtitle).font(.headline).foregroundStyle(Palette.secondaryText)
                        .multilineTextAlignment(.center)
                    if summary.rating != nil { RatingPill(level: summary.level, rating: summary.rating) }

                    HStack(spacing: 12) {
                        stat(TimeFormat.clock(summary.seconds), L("Temps"), "timer")
                        stat("\(summary.mistakes)", L("Erreurs"), "xmark.circle")
                        stat(summary.hintsEnabled ? "\(summary.hints)" : "–", L("Indices"), "lightbulb")
                    }

                    scoreCard

                    if summary.practice {
                        banner(L("Entraînement : grille déjà jouée, cette partie ne compte pas."), "figure.run", Palette.secondaryText)
                    }
                    if summary.isNewRecord, let previous = summary.previousBest {
                        banner(L("Nouveau record ! (avant : %@)", TimeFormat.clock(previous)), "trophy.fill", Palette.flameEnd)
                    }
                    if let challenge = summary.challenge {
                        let won = summary.seconds < challenge.seconds
                        let diff = abs(challenge.seconds - summary.seconds)
                        banner(won ? L("Défi réussi : %@ plus rapide !", TimeFormat.clock(diff)) : L("Défi raté de %@. Retente ta chance !", TimeFormat.clock(diff)),
                               "flag.checkered", won ? Palette.success : Palette.error)
                    }
                    if summary.countsForDaily, let s = summary.streak {
                        HStack(spacing: 12) {
                            FlameBadge(count: s, size: 48)
                            VStack(alignment: .leading) {
                                Text(L("%lld jours de série", s)).font(.headline)
                                if let m = summary.milestone {
                                    Label(L("Jalon atteint : %lld jours", m), systemImage: "party.popper.fill")
                                        .font(.subheadline).foregroundStyle(Palette.secondaryText)
                                } else {
                                    Text(L("Reviens demain pour la prolonger.")).font(.subheadline).foregroundStyle(Palette.secondaryText)
                                }
                            }
                            Spacer()
                        }
                        .padding(14)
                        .background(Palette.flameEnd.opacity(0.14), in: .rect(cornerRadius: 16))
                    }
                    if let level = summary.levelMilestone {
                        banner(L("Palier %@ atteint !", level.name), "flag.checkered", level.tint)
                    }

                    VStack(spacing: 10) {
                        ShareLink(item: ShareContent.resultMessage(summary, streak: streak),
                                  preview: SharePreview(L("Défi Sudokuno"), image: shareImage(streak: streak))) {
                            Label(L("Partager mon temps"), systemImage: "square.and.arrow.up")
                                .font(.headline)
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.glassProminent)
                        .tint(Palette.accentStrong)

                        if summary.mode == .level {
                            Button {
                                if summary.level == .legende {
                                    router.activeGame = nil
                                    if router.path.last != .legends { router.path.append(.legends) }
                                } else {
                                    router.play { await model.newLevelGame(summary.level) }
                                }
                            } label: {
                                Text(summary.level == .legende ? L("Voir les grilles Légende") : L("Nouvelle grille %@", summary.level.name))
                                    .font(.headline)
                                    .frame(maxWidth: .infinity, minHeight: 44)
                            }
                            .buttonStyle(.glass)
                        }
                        Button {
                            router.activeGame = nil
                            router.path.append(.explain(givens))
                        } label: {
                            Label(L("Voir la résolution expliquée"), systemImage: "list.number")
                                .font(.headline)
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.glass)
                        .accessibilityIdentifier("completionExplain")
                        Button {
                            router.activeGame = nil
                        } label: {
                            Text(L("Accueil")).font(.headline).frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.glass)
                        .accessibilityIdentifier("completionHome")
                    }
                    .padding(.top, 4)
                }
                .padding(24)
                .background(Palette.card, in: .rect(cornerRadius: 28, style: .continuous))
                .padding(20)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        // VoiceOver reste dans la carte de fin (la grille dessous est aussi masquée par `GameView`).
        .accessibilityAddTraits(.isModal)
        .onAppear { appeared = true }
    }

    /// Le score arrive une ou deux secondes après la victoire : il faut rejouer la logique de chaque coup.
    @ViewBuilder
    private var scoreCard: some View {
        if let score = model.score(of: summary.entryID) {
            VStack(spacing: 6) {
                Text(L("Score")).font(.caption.weight(.semibold)).foregroundStyle(Palette.secondaryText)
                Text(score.total.formatted(.number.locale(L10n.locale)))
                    .font(.system(size: 40, weight: .heavy, design: .rounded))
                    .foregroundStyle(Palette.accent)
                    .contentTransition(reduceMotion ? .opacity : .numericText())
                    .accessibilityIdentifier("completionScore")
                Text(ScoreText.breakdown(score))
                    .font(.footnote)
                    .foregroundStyle(Palette.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
            .padding(12)
            .background(Palette.accent.opacity(0.08), in: .rect(cornerRadius: 14))
        } else if summary.entryID != nil {
            HStack(spacing: 8) {
                ProgressView()
                Text(L("Calcul du score…")).font(.subheadline).foregroundStyle(Palette.secondaryText)
            }
        }
    }

    private var subtitle: String {
        switch summary.mode {
        case .daily: summary.countsForDaily ? L("Sudoku du jour réussi") : L("Grille d'un jour passé réussie")
        case .level: L("Grille %@ terminée", summary.level.name)
        case .shared: L("Grille partagée terminée")
        }
    }

    private func stat(_ value: String, _ label: String, _ symbol: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: symbol).foregroundStyle(Palette.accent)
            Text(value).font(.title2.weight(.bold)).monospacedDigit()
            Text(label).font(.caption).foregroundStyle(Palette.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Palette.background, in: .rect(cornerRadius: 14))
        // Une seule lecture « Erreurs, 0 » : l'icône (une croix) se lisait « Fermer ».
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(value == "–" ? L("Désactivés") : value)
    }

    private func banner(_ text: String, _ symbol: String, _ color: Color) -> some View {
        Label(text, systemImage: symbol)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(color)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(color.opacity(0.12), in: .rect(cornerRadius: 14))
    }

    private func shareImage(streak: Int) -> Image {
        let renderer = ImageRenderer(content: ShareCardView(summary: summary, streak: streak))
        renderer.scale = 3
        return renderer.uiImage.map(Image.init(uiImage:)) ?? Image(systemName: "square.grid.3x3.fill")
    }
}

/// Texte du détail d'un score : ce qui a rapporté des points et ce qui en a coûté.
enum ScoreText {
    static func breakdown(_ s: GameScore) -> String {
        var parts = [L("%@ chiffres trouvés par la logique", "\(s.deduced)")]
        if let t = s.hardestTechnique, t > .hiddenSingle { parts.append(L("la plus difficile : %@", t.name)) }
        if s.guessed > 0 { parts.append(L("%@ coups de chance (2 points chacun)", "\(s.guessed)")) }
        if s.hinted > 0 { parts.append(L("%@ donnés par un indice (0 point)", "\(s.hinted)")) }
        let percent = (s.timePermille - 1000) / 10
        parts.append(L("rapidité : %@", (percent >= 0 ? "+" : "−") + "\(abs(percent)) %"))
        return parts.joined(separator: " · ")
    }
}

/// Grille ratée : trop d'erreurs pour ce niveau, ou grille fausse au moment de la validation.
struct FailureView: View {
    @Environment(AppModel.self) private var model
    @Environment(Router.self) private var router
    let session: GameSession
    /// Fermer l'écran pour regarder la grille et ses erreurs.
    let onClose: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.3).ignoresSafeArea()
            ScrollView {
                VStack(spacing: 16) {
                    Image(systemName: "xmark.octagon.fill")
                        .font(.system(size: 60))
                        .foregroundStyle(Palette.error)
                        .accessibilityHidden(true)
                    Text(L("Grille ratée"))
                        .font(.largeTitle.weight(.heavy))
                        .accessibilityIdentifier("failureTitle")
                    Text(reason)
                        .font(.headline)
                        .foregroundStyle(Palette.secondaryText)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("failureReason")
                    VStack(spacing: 10) {
                        Button {
                            model.continueAfterFailure(session)
                            onClose()
                        } label: {
                            Label(L("Continuer sans compter"), systemImage: "play.fill")
                                .font(.headline).frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.glassProminent)
                        .tint(Palette.accentStrong)
                        .accessibilityIdentifier("failureContinue")
                        Button {
                            router.activeGame = nil
                            router.play { await model.retry(session) }
                        } label: {
                            Label(L("Réessayer cette grille"), systemImage: "arrow.counterclockwise")
                                .font(.headline).frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.glass)
                        .accessibilityIdentifier("failureRetry")
                        Button(action: onClose) {
                            Label(L("Voir mes erreurs"), systemImage: "eye").font(.headline).frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.glass)
                        .accessibilityIdentifier("failureShow")
                        Button {
                            router.activeGame = nil
                            router.path.append(.explain(session.puzzle.givens))
                        } label: {
                            Label(L("Voir la résolution expliquée"), systemImage: "list.number")
                                .font(.headline).frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.glass)
                        Button {
                            router.activeGame = nil
                        } label: {
                            Text(L("Accueil")).font(.headline).frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.glass)
                        .accessibilityIdentifier("failureHome")
                        Text(L("La grille reste ratée. Continuer ou la recommencer ne compte plus : ni score, ni classement, ni statistiques."))
                            .font(.footnote)
                            .foregroundStyle(Palette.secondaryText)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(24)
                .background(Palette.card, in: .rect(cornerRadius: 28, style: .continuous))
                .padding(20)
                .frame(maxWidth: 520)
                .frame(maxWidth: .infinity)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .accessibilityAddTraits(.isModal)
    }

    private var reason: String {
        if session.strict { return L("Ta grille contenait %lld chiffres faux au moment de la validation.", session.mistakes) }
        return L("Trop d'erreurs : %1$@, pour un maximum de %2$@ en %3$@.", "\(session.mistakes)", "\(session.mistakeLimit ?? 0)", session.puzzle.level.name)
    }
}

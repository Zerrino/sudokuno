import SwiftUI
import SudokuKit

struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(Router.self) private var router
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var explainRating = false

    var body: some View {
        ScrollView {
            Group {
                if sizeClass == .regular {
                    // iPad (pleine largeur ou grande fenêtre) : deux colonnes au lieu d'une colonne de téléphone. Série,
                    // jour, reprise et raccourcis à gauche ; niveaux à droite. Le bloc (1 200 pt au plus) est centré, et
                    // le grand titre fait partie du bloc : le titre système resterait collé au bord gauche de l'écran.
                    VStack(alignment: .leading, spacing: 12) {
                        Text(L("Sudokuno"))
                            .font(.largeTitle.bold())
                            .accessibilityAddTraits(.isHeader)
                        HStack(alignment: .top, spacing: 24) {
                            VStack(spacing: 16) {
                                today
                                shortcuts
                            }
                            levels
                                .padding(.top, -4)
                        }
                    }
                    .padding(.horizontal, 20)
                    .frame(maxWidth: 1200)
                    .frame(maxWidth: .infinity)
                } else {
                    VStack(spacing: 16) {
                        today
                        levels
                        shortcuts
                    }
                    .padding(.horizontal, 16)
                    .frame(maxWidth: 640)
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.bottom, 24)
        }
        .background(Palette.background.ignoresSafeArea())
        .navigationTitle(L("Sudokuno"))
        // iPad : le titre est dans le bloc centré (voir plus haut), la barre ne garde que ses boutons.
        .navigationBarTitleDisplayMode(sizeClass == .regular ? .inline : .large)
        .toolbar(removing: sizeClass == .regular ? .title : nil)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { router.path.append(.leaderboard) } label: {
                    Image(systemName: "trophy")
                }
                .accessibilityLabel(L("Classements Game Center"))
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button { router.path.append(.settings) } label: {
                    Image(systemName: "gearshape")
                }
                .accessibilityLabel(L("Réglages"))
            }
        }
    }

    /// Série (un vrai bouton : retour visuel au toucher et trait bouton pour VoiceOver), grille du jour, reprise.
    @ViewBuilder
    private var today: some View {
        Button { router.path.append(.streak) } label: { StreakCard() }
            .buttonStyle(.plain)
            .accessibilityIdentifier("streakCard")
        DailyCard()
        if let saved = model.lastInProgress {
            ContinueCard(saved: saved, others: model.inProgress.count - 1)
        }
        CampaignCard()
    }

    private var levels: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L("Niveaux"))
                    .font(.title3.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                RatingHelpButton(isPresented: $explainRating)
            }
            .padding(.horizontal, 4)
            ForEach(Level.allCases) { level in
                LevelRow(level: level) { level == .legende ? router.path.append(.legends) : start(level) }
                .accessibilityIdentifier("level-\(level.servicesLetter)")
            }
        }
        .padding(.top, 4)
        .ratingHelp(isPresented: $explainRating)
    }

    private var shortcuts: some View {
        Grid(horizontalSpacing: 12, verticalSpacing: 12) {
            GridRow {
                ShortcutButton(title: L("Bac à sable"), symbol: "square.and.pencil") { router.path.append(.creator) }
                ShortcutButton(title: L("Grille partagée"), symbol: "link") { router.path.append(.enterCode) }
            }
            GridRow {
                ShortcutButton(title: L("Mes grilles"), symbol: "square.grid.3x3.fill") { router.path.append(.myGrids) }
                ShortcutButton(title: L("Historique"), symbol: "clock.arrow.circlepath") { router.path.append(.history) }
            }
            GridRow {
                ShortcutButton(title: L("Techniques"), symbol: "graduationcap.fill") { router.path.append(.techniques) }
                ShortcutButton(title: L("Statistiques"), symbol: "chart.bar.fill") { router.path.append(.stats) }
            }
        }
    }

    private func start(_ level: Level) {
        router.play { await model.newLevelGame(level) }
    }
}

// MARK: - Cartes

struct StreakCard: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let streak = model.state.streak
        let atRisk = streak.isAtRisk(today: model.today)
        CardRow(accessibility: typeSize.isAccessibilitySize, spacing: 16) {
            FlameBadge(count: streak.current, dimmed: streak.current == 0 || atRisk)
            VStack(alignment: .leading, spacing: 4) {
                Text(streak.current == 0 ? L("Lance ta série") : L("%lld jours de série", streak.current))
                    .font(.headline)
                Text(subtitle(atRisk: atRisk, current: streak.current))
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
                if streak.freezes > 0 {
                    Label(L("%lld gels de série", streak.freezes), systemImage: "snowflake")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Palette.freeze)
                }
            }
            Spacer(minLength: 0)
            // Aux tailles d'accessibilité, la carte s'empile : le chevron se retrouvait seul sur une ligne.
            if !typeSize.isAccessibilitySize {
                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
            }
        }
        .card()
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private func subtitle(atRisk: Bool, current: Int) -> String {
        if current == 0 { return L("Réussis le Sudoku du jour pour allumer la flamme.") }
        if atRisk { return L("Fais le Sudoku du jour pour la prolonger !") }
        return L("Bravo, la flamme est entretenue aujourd'hui.")
    }
}

struct FlameBadge: View {
    let count: Int
    var dimmed = false
    var size: CGFloat = 56
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Circle()
                .fill(dimmed ? AnyShapeStyle(Color.gray.opacity(0.18)) : AnyShapeStyle(Palette.flame.opacity(0.18)))
            Image(systemName: "flame.fill")
                .font(.system(size: size * 0.5))
                .foregroundStyle(dimmed ? AnyShapeStyle(Color.gray) : AnyShapeStyle(Palette.flame))
                // Réduire les animations : pas de rebond.
                .symbolEffect(.bounce, value: reduceMotion ? 0 : count)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct DailyCard: View {
    @Environment(AppModel.self) private var model
    @Environment(Router.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let today = model.today
        let level = DailySchedule.level(for: today)
        let result = model.dailyResult(today)
        let saved = model.savedDaily(today)

        VStack(alignment: .leading, spacing: 12) {
            CardRow(accessibility: typeSize.isAccessibilitySize) {
                Label(L("Sudoku du jour"), systemImage: "calendar")
                    .font(.headline)
                Spacer(minLength: 0)
                LevelPill(level: level)
            }
            Text(today.date.formatted(Date.FormatStyle(date: .complete, time: .omitted, locale: L10n.locale, timeZone: .gmt)).capitalizedFirst)
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)

            if let result, result.onTime {
                HStack(spacing: 12) {
                    Label(L("Réussi en %@", TimeFormat.clock(result.seconds)), systemImage: "checkmark.seal.fill")
                        .foregroundStyle(Palette.success)
                    Label(result.hints == 0 ? L("Sans indice") : "\(result.hints)",
                          systemImage: result.hints == 0 ? "lightbulb.slash" : "lightbulb")
                        .foregroundStyle(Palette.secondaryText)
                        .accessibilityLabel(ShareContent.hintsPlain(result.hints, enabled: true))
                }
                .font(.subheadline.weight(.semibold))
            }

            CardRow(accessibility: typeSize.isAccessibilitySize) {
                TimelineView(.periodic(from: .now, by: 30)) { context in
                    let remaining = max(0, Int(today.nextStart.timeIntervalSince(context.date)))
                    Text(L("Prochaine grille dans %1$lld h %2$02lld", remaining / 3600, (remaining % 3600) / 60))
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                        .monospacedDigit()
                }
                Spacer(minLength: 0)
                if result?.onTime != true {
                    Button {
                        router.play { await model.dailyGame(for: today) }
                    } label: {
                        Text(saved == nil ? L("Jouer") : L("Continuer"))
                            .font(.headline)
                            .padding(.horizontal, 10)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(Palette.accentStrong)
                    .accessibilityIdentifier("dailyPlay")
                }
            }
        }
        .card()
    }
}

struct ContinueCard: View {
    @Environment(AppModel.self) private var model
    @Environment(Router.self) private var router
    let saved: SavedGame
    var others = 0
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button {
            router.activeGame = model.resume(saved)
        } label: {
            CardRow(accessibility: typeSize.isAccessibilitySize, spacing: 14) {
                Image(systemName: "play.fill")
                    .font(.title3)
                    .frame(width: 44, height: 44)
                    .background(saved.level.tint.opacity(0.18), in: .circle)
                    .foregroundStyle(saved.level.tint)
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Reprendre · %@", saved.title)).font(.headline)
                    Text(L("%lld/81 cases · %@", saved.values.filter { $0 != 0 }.count, TimeFormat.clock(saved.elapsed)))
                        .font(.subheadline)
                        .foregroundStyle(Palette.secondaryText)
                        .monospacedDigit()
                    if others > 0 {
                        Text(L("+ %lld autres parties en cours", others))
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Palette.accent)
                    }
                }
                Spacer(minLength: 0)
                if !typeSize.isAccessibilitySize {
                    Image(systemName: "chevron.right").foregroundStyle(.tertiary)
                }
            }
            .card()
        }
        .buttonStyle(.plain)
    }
}

struct LevelRow: View {
    @Environment(AppModel.self) private var model
    let level: Level
    let action: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let stats = model.state.stats[level]

        Button(action: action) {
            CardRow(accessibility: typeSize.isAccessibilitySize, spacing: 14) {
                Image(systemName: level.symbol)
                    .font(.title3)
                    .frame(width: 44, height: 44)
                    .background(level.tint.opacity(0.16), in: .rect(cornerRadius: 12))
                    .foregroundStyle(level.tint)
                VStack(alignment: .leading, spacing: 2) {
                    Text(level.name).font(.headline)
                    // En mots simples d'abord ; les noms des techniques ensuite, pour qui les connaît.
                    Text(level.summary)
                        .font(.caption)
                        .foregroundStyle(Palette.secondaryText)
                    if let techniques = level.techniques {
                        Text(techniques)
                            .font(.caption2)
                            .foregroundStyle(Palette.secondaryText)
                    }
                }
                Spacer(minLength: 8)
                if let best = stats?.bestSeconds {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(TimeFormat.clock(best)).font(.subheadline.weight(.semibold)).monospacedDigit()
                        Text(L("record")).font(.caption2).foregroundStyle(Palette.secondaryText)
                    }
                }
            }
            .card()
        }
        .buttonStyle(.plain)
        .accessibilityHint(level == .legende ? L("Voir les grilles Légende") : L("Lance une nouvelle grille"))
    }
}

struct LevelPill: View {
    let level: Level
    var rating: Int?

    var body: some View {
        Text(level.label(rating))
            .font(.caption.weight(.bold))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(level.tint.opacity(0.16), in: .capsule)
            .foregroundStyle(level.tint)
    }
}

/// Le niveau et la note d'une grille : toucher explique la note. Sans note (ancienne grille, Légende), rien à expliquer.
struct RatingPill: View {
    let level: Level
    let rating: Int?
    @State private var explained = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if rating != nil {
            Button { explained = true } label: {
                HStack(spacing: 6) {
                    LevelPill(level: level, rating: rating)
                    Image(systemName: "info.circle").font(.footnote.weight(.semibold)).foregroundStyle(Palette.accent)
                }
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .padding(.vertical, typeSize.isAccessibilitySize ? 0 : -10) // zone de toucher de 44 pt sans écarter les lignes voisines
            .accessibilityLabel(L("Note de la grille : %@", level.label(rating)))
            .accessibilityHint(L("Explique la note"))
            .accessibilityIdentifier("gridRating")
            .ratingHelp(isPresented: $explained)
        } else {
            LevelPill(level: level)
        }
    }
}

/// « Comment lire la note », à côté du titre des niveaux.
struct RatingHelpButton: View {
    @Binding var isPresented: Bool
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button { isPresented = true } label: {
            Label(L("La note"), systemImage: "info.circle")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.accent)
                .frame(minHeight: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(.vertical, typeSize.isAccessibilitySize ? 0 : -10)
        .accessibilityHint(L("Explique la note"))
        .accessibilityIdentifier("ratingHelp")
    }
}

extension View {
    /// L'explication de la note, en trois phrases.
    func ratingHelp(isPresented: Binding<Bool>) -> some View {
        alert(L("La note"), isPresented: isPresented) {
            Button(L("OK"), role: .cancel) {}
        } message: {
            Text(RatingText.explanation)
        }
    }
}

struct ShortcutButton: View {
    let title: String
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                // Même hauteur pour tous les symboles : les boutons d'une rangée restent alignés.
                Image(systemName: symbol).font(.title3).frame(minHeight: 28)
                Text(title).font(.subheadline.weight(.semibold))
            }
            .frame(maxWidth: .infinity)
            .card()
        }
        .buttonStyle(.plain)
    }
}

/// Ligne d'une carte de l'accueil : côte à côte d'habitude, empilée aux très grandes tailles de texte
/// (sinon le texte n'a plus qu'une colonne étroite, un mot par ligne).
struct CardRow<Content: View>: View {
    let accessibility: Bool
    var spacing: CGFloat = 14
    @ViewBuilder let content: Content

    var body: some View {
        let layout = accessibility
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
            : AnyLayout(HStackLayout(spacing: spacing))
        layout { content }
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

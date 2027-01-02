import SwiftUI
import SudokuKit

@main
struct SudokunoApp: App {
    @State private var model: AppModel
    @State private var router = Router()
    @AppStorage(SettingKey.theme) private var theme = AppTheme.system.rawValue
    @AppStorage(AppLanguage.storageKey) private var language = AppLanguage.system.rawValue

    init() {
        SettingKey.registerDefaults()
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "debugReset") {
            UserDefaults.standard.removeObject(forKey: AppLanguage.storageKey)
            UserDefaults.standard.removeObject(forKey: "creatorDraft")
            // Tests : apparence d'origine à chaque lancement (un test qui change de thème ne déteint pas sur les autres).
            for key in SettingKey.appearanceKeys {
                UserDefaults.standard.removeObject(forKey: key)
            }
            // … et aucun set personnel.
            for set in CustomSymbolLibrary.shared.sets { CustomSymbolLibrary.shared.delete(set.id) }
        }
        // Tests d'interface : set personnel créé à partir des images d'un dossier (sans le sélecteur système).
        if let folder = UserDefaults.standard.string(forKey: "debugImportSymbols") {
            CustomSymbolLibrary.shared.debugImport(from: folder,
                                                   name: UserDefaults.standard.string(forKey: "debugImportSymbolsName") ?? "Test")
        }
        #endif
        // Set personnel choisi mais introuvable ou incomplet : retour aux chiffres.
        CustomSymbolLibrary.shared.validateSelection()
        L10n.applyStored()
        _model = State(initialValue: AppModel())
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .environment(router)
                .environment(\.locale, L10n.locale)
                .id(language) // reconstruit l'interface dans la nouvelle langue
                .preferredColorScheme(AppTheme(rawValue: theme)?.colorScheme)
                .tint(Palette.accent)
                // Thème de couleurs et grille (Réglages › Apparence) : s'appliquent tout de suite, sans reconstruire.
                .appearanceEnvironment()
        }
    }
}

enum Route: Hashable {
    case streak, stats, settings, leaderboard, enterCode, creator, history, legends, myGrids
    /// Résolution expliquée pas à pas d'une grille (ses chiffres de départ).
    case explain(SudokuKit.Grid)
    /// Revoir une partie de l'historique, coup par coup.
    case playback(HistoryEntry)
    /// Les techniques du Coach, et la fiche de l'une d'elles.
    case techniques, technique(Tactic)
    /// La campagne : le parcours, un chapitre, la leçon d'une technique, un exercice, la grille de fin de chapitre.
    case campaign, campaignChapter(Campaign.Chapter), campaignLesson(Tactic), campaignExercise(CampaignSlot), campaignGrid(Campaign.Chapter)
}

/// Navigation et lancement des parties.
@Observable
final class Router {
    var path: [Route] = []
    var activeGame: GameSession?
    var loadingMessage: String?
    /// Lien reçu qui ne peut pas être ouvert : message montré au joueur (au lieu de rester muet).
    var linkProblem: LinkProblem?

    func play(_ message: String? = nil, _ make: @escaping () async -> GameSession) {
        guard loadingMessage == nil else { return }
        loadingMessage = message ?? L("Préparation de la grille…")
        Task {
            let session = await make()
            loadingMessage = nil
            activeGame = session
        }
    }

    /// Campagne : l'écran suivant prend la place de celui qui vient de finir. « Retour » ramène toujours au chapitre.
    func replaceTop(_ route: Route) {
        if !path.isEmpty { path.removeLast() }
        if path.last != route { path.append(route) }
    }

    /// Ouvre la grille d'un lien ou d'un code. Une grille écrite dans le code (`C` ou `B`) est d'abord vérifiée, hors du fil de
    /// l'écran : sans solution unique, la partie en cours reste ouverte et le joueur est prévenu.
    func open(_ link: ShareContent.Link, in model: AppModel) {
        guard loadingMessage == nil else { return }
        guard link.code.grid != nil else {
            activeGame = nil
            play { await model.sharedGame(code: link.code, challenge: link.challenge) }
            return
        }
        loadingMessage = L("Préparation de la grille…")
        Task {
            let ready = await AppModel.check(link.code)
            loadingMessage = nil
            guard let ready else { linkProblem = .notPlayable; return }
            activeGame = nil
            play { await model.sharedGame(code: ready.puzzle.code, challenge: link.challenge, ready: ready) }
        }
    }
}

/// Pourquoi un lien reçu ne s'ouvre pas.
enum LinkProblem: Identifiable, Equatable {
    /// Pas de code lisible (lien coupé, somme de contrôle fausse…).
    case invalid
    /// Grille du jour pas encore disponible.
    case futureDaily(DayStamp)
    /// Grille créée sans solution unique.
    case notPlayable

    var id: String { message }

    var message: String {
        switch self {
        case .invalid:
            L("Ce lien ne contient pas de code de grille valide. Il a peut-être été coupé : colle le message entier dans Accueil › Grille partagée.")
        case .futureDaily(let day):
            L("Cette grille du jour n'est pas encore disponible. Reviens le %@.",
              day.date.formatted(Date.FormatStyle(date: .long, time: .omitted, locale: L10n.locale, timeZone: .gmt)))
        case .notPlayable:
            L("Cette grille n'a pas de solution unique.")
        }
    }
}

extension AppModel {
    /// Le lien peut-il être ouvert ? Sinon, pourquoi. Ce qui se voit dans le code seulement : la solution unique d'une grille
    /// `C` ou `B` demande un calcul (`check`).
    func problem(opening link: ShareContent.Link?) -> LinkProblem? {
        guard let link else { return .invalid }
        if case .daily(let day) = link.code {
            if day > today { return .futureDaily(day) }
            if day.dayNumber < 0 { return .invalid }
        }
        return nil
    }
}

struct RootView: View {
    @Environment(AppModel.self) private var model
    @Environment(Router.self) private var router
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        @Bindable var router = router
        NavigationStack(path: $router.path) {
            HomeView()
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .streak: StreakView()
                    case .stats: StatsView()
                    case .settings: SettingsView()
                    case .leaderboard: LeaderboardView()
                    case .enterCode: EnterCodeView()
                    case .creator: CreatorView()
                    case .history: HistoryView()
                    case .legends: LegendsView()
                    case .myGrids: MyGridsView()
                    case .explain(let grid): ExplainView(givens: grid)
                    case .playback(let entry): PlaybackView(entry: entry)
                    case .techniques: TechniquesView()
                    case .technique(let tactic): TechniqueView(tactic: tactic)
                    case .campaign: CampaignView()
                    case .campaignChapter(let chapter): ChapterView(chapter: chapter)
                    case .campaignLesson(let tactic): LessonView(tactic: tactic)
                    case .campaignExercise(let slot): ExerciseView(slot: slot).id(slot)
                    case .campaignGrid(let chapter): CampaignGridView(chapter: chapter)
                    }
                }
        }
        .fullScreenCover(item: $router.activeGame) { session in
            GameView(session: session)
                .environment(model)
                .environment(router)
                .appearanceEnvironment()
                .alert(L("Lien impossible à ouvrir"), isPresented: linkAlert(inGame: true)) {
                    Button(L("OK"), role: .cancel) {}
                } message: {
                    Text(router.linkProblem?.message ?? "")
                }
        }
        .alert(L("Lien impossible à ouvrir"), isPresented: linkAlert(inGame: false)) {
            Button(L("OK"), role: .cancel) {}
        } message: {
            Text(router.linkProblem?.message ?? "")
        }
        .alert(storageTitle, isPresented: storageAlert) {
            Button(L("OK"), role: .cancel) {}
        } message: {
            Text(storageMessage)
        }
        .overlay {
            if let message = router.loadingMessage {
                LoadingOverlay(message: message)
            }
        }
        .onOpenURL { open($0) }
        .task {
            model.gameCenter.authenticate()
            model.tipJar.start()
            model.prepare(.facile)
            #if DEBUG
            // Tests manuels : xcrun simctl launch <udid> com.alexafer.sudokuno -debugOpenURL "sudokuno://p/…"
            if let s = UserDefaults.standard.string(forKey: "debugOpenURL"), let url = URL(string: s) { open(url) }
            #endif
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                // Sauvegarde illisible au lancement : nouvel essai (la partie ouverte peut être remplacée par la vraie).
                if model.storageBlocked { router.activeGame = model.retryStorage(open: router.activeGame) }
                model.refreshStreak()
            }
            if phase == .background {
                if let game = router.activeGame { model.save(game) }
                // Sauvegarde pas encore lue : la série affichée n'est pas la vraie, on garde les rappels prévus.
                guard !model.storageBlocked else { return }
                ReminderScheduler.reschedule(streak: model.state.streak.current,
                                             doneToday: model.state.streak.isCompleted(model.today))
            }
        }
    }
}

extension RootView {
    /// Ouvre un lien reçu ; s'il ne peut pas l'être, le dit (la partie en cours reste ouverte).
    func open(_ url: URL) {
        let link = ShareContent.parse(url: url)
        if let problem = model.problem(opening: link) {
            router.linkProblem = problem
            return
        }
        guard let link else { return }
        router.open(link, in: model)
    }

    /// Une seule alerte à la fois : sur la partie si elle est ouverte, sinon sur l'accueil.
    func linkAlert(inGame: Bool) -> Binding<Bool> {
        Binding(get: { router.linkProblem != nil && (router.activeGame != nil) == inGame },
                set: { if !$0 { router.linkProblem = nil } })
    }

    var storageAlert: Binding<Bool> {
        Binding(get: { model.storageNotice != nil && router.activeGame == nil && router.linkProblem == nil },
                set: { if !$0 { model.storageNotice = nil } })
    }

    var storageTitle: String {
        model.storageNotice == .restoredFromBackup ? L("Sauvegarde restaurée") : L("Sauvegarde illisible")
    }

    var storageMessage: String {
        switch model.storageNotice {
        case .restoredFromBackup:
            L("Le fichier de sauvegarde n'a pas pu être lu : Sudokuno a repris sa copie de secours. Les toutes dernières actions avant la fermeture peuvent manquer.")
        case .unreadable(let name):
            L("Le fichier de sauvegarde n'a pas pu être lu et aucune copie de secours n'était lisible : Sudokuno repart de zéro. L'ancien fichier n'a pas été effacé, il est gardé sur l'appareil sous le nom %@.", name)
        case .unavailable:
            L("Ta sauvegarde existe, mais elle ne peut pas être lue pour l'instant. Elle n'est pas effacée et rien n'est enregistré en attendant. Sudokuno réessaiera quand tu reviendras dans l'app ; si tu la fermes avant, ce que tu joues maintenant sera perdu.")
        case nil: ""
        }
    }
}

struct LoadingOverlay: View {
    let message: String

    var body: some View {
        ZStack {
            Color.black.opacity(0.25).ignoresSafeArea()
            VStack(spacing: 14) {
                ProgressView().controlSize(.large)
                Text(message).font(.subheadline.weight(.medium))
            }
            .padding(28)
            .glassEffect(.regular, in: .rect(cornerRadius: 24))
        }
        .transition(.opacity)
    }
}

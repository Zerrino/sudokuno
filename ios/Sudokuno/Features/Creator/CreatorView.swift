import SwiftUI
import SudokuKit

/// Bac à sable : poser les chiffres qu'on veut ou importer une grille, avec analyse en direct
/// (jouable ou non, difficulté, résolution expliquée), puis partage par code.
struct CreatorView: View {
    @Environment(AppModel.self) private var model
    @Environment(Router.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize
    @AppStorage("creatorDraft") private var draft = String(repeating: ".", count: 81)

    @State private var grid = Grid()
    @State private var selected: Int? = 0
    @State private var analysis: PuzzleAnalysis?
    /// Niveau et note de la grille, calculés juste après l'analyse.
    @State private var rated: RatedLevel?
    @State private var analyzing = false
    @State private var confirmClear = false
    @State private var codeCopied = false
    @State private var loaded = false
    @State private var savedNotice = false
    /// Chiffres qu'on peut retirer sans perdre l'unicité (calculé en arrière-plan quand la grille est valide).
    @State private var redundant: [Int] = []
    @State private var showRedundant = false
    @State private var completing = false
    @State private var importFailed = false
    /// Code d'une grille du jour pas encore disponible : refusé, comme dans les liens.
    @State private var importProblem: LinkProblem?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                board
                pad
                analysisCard
                if let analysis, case .unique = analysis.status {
                    shareCard
                }
            }
            .padding(16)
            .frame(maxWidth: 640)
            .frame(maxWidth: .infinity)
        }
        .background(Palette.background.ignoresSafeArea())
        .navigationTitle(L("Bac à sable"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(L("Tout effacer"), role: .destructive) { confirmClear = true }
                    .disabled(grid.clueCount == 0)
            }
        }
        .alert(L("Rien à importer"), isPresented: $importFailed) {
            Button(L("OK"), role: .cancel) {}
        } message: {
            Text(L("Copie d'abord une grille (81 chiffres, 0 ou un point pour une case vide) ou un code Sudokuno, puis touche Coller."))
        }
        .alert(L("Rien à importer"), isPresented: Binding(get: { importProblem != nil }, set: { if !$0 { importProblem = nil } })) {
            Button(L("OK"), role: .cancel) {}
        } message: {
            Text(importProblem?.message ?? "")
        }
        .confirmationDialog(L("Effacer toute la grille ?"), isPresented: $confirmClear, titleVisibility: .visible) {
            Button(L("Tout effacer"), role: .destructive) { grid = Grid(); selected = 0 }
        }
        .alert(L("Code copié"), isPresented: $codeCopied) {
            Button(L("OK"), role: .cancel) {}
        }
        .alert(L("Grille enregistrée"), isPresented: $savedNotice) {
            Button(L("OK"), role: .cancel) {}
        } message: {
            Text(L("Tu la retrouves dans Mes grilles. Tu peux en créer une nouvelle."))
        }
        .onAppear {
            guard !loaded else { return }
            loaded = true
            grid = Grid(string: draft) ?? Grid()
        }
        .task(id: grid) {
            draft = grid.string
            analyzing = true
            try? await Task.sleep(for: .milliseconds(150))
            guard !Task.isCancelled else { return }
            let g = grid
            let result = await Task.detached(priority: .userInitiated) { PuzzleAnalysis.analyze(g) }.value
            guard !Task.isCancelled else { return }
            analysis = result
            rated = nil
            analyzing = false
            redundant = []
            guard result.isPlayable else { showRedundant = false; return }
            let level = await RatedLevel.of(g)
            guard !Task.isCancelled else { return }
            rated = level
            let extra = await Task.detached(priority: .utility) { PuzzleAnalysis.redundantClues(g) }.value
            guard !Task.isCancelled else { return }
            redundant = extra
            if extra.isEmpty { showRedundant = false }
        }
    }

    /// Importe la grille collée : 81 chiffres, ou un code Sudokuno (lien compris). Une grille du jour à venir est refusée.
    private func importText(_ text: String) {
        if case .daily(let day)? = Self.code(in: text), day > model.today {
            importProblem = .futureDaily(day)
            return
        }
        Task {
            if let imported = await Self.grid(from: text) {
                grid = imported
                selected = 0
            } else {
                importFailed = true
            }
        }
    }

    /// Lit une grille dans un texte : 81 caractères (chiffres, `0` ou `.` pour une case vide), sinon un code Sudokuno.
    static func grid(from text: String) async -> SudokuKit.Grid? {
        if let g = grid81(text) { return g }
        guard let code = PuzzleCode.find(in: text) else { return nil }
        // Une grille écrite dans le code se montre telle quelle, jouable ou non : l'analyse dit ce qui ne va pas.
        if let grid = code.grid { return grid }
        return await AppModel.generate(code).givens
    }

    private static func grid81(_ text: String) -> SudokuKit.Grid? {
        let compact = text.filter { !$0.isWhitespace }
        return compact.count == 81 ? SudokuKit.Grid(string: compact) : nil
    }

    /// Le code Sudokuno du texte, s'il ne s'agit pas d'une grille de 81 chiffres.
    static func code(in text: String) -> PuzzleCode? {
        grid81(text) == nil ? PuzzleCode.find(in: text) : nil
    }

    // MARK: - Grille

    private var conflictCells: Set<Int> {
        if case .conflict(let cells) = analysis?.status { return Set(cells) }
        return []
    }

    private var board: some View {
        BoardFrame { i, cell in
            CellView(value: grid[i], notes: 0, isGiven: true, isError: conflictCells.contains(i),
                     background: background(i), size: cell)
                .opacity(showRedundant && redundant.contains(i) ? 0.35 : 1)
                .onTapGesture { selected = i; Haptics.tap() }
                .accessibilityElement()
                .accessibilityLabel(L("Ligne %1$lld, colonne %2$lld", Sudoku.row(i) + 1, Sudoku.col(i) + 1) + ", "
                                    + (grid[i] == 0 ? L("vide") : "\(grid[i])"))
                .accessibilityAddTraits(selected == i ? [.isButton, .isSelected] : .isButton)
                .accessibilityIdentifier("create-\(i)")
        }
    }

    private func background(_ i: Int) -> Color {
        if selected == i { return Palette.selection }
        if conflictCells.contains(i) { return Palette.errorFill }
        if let s = selected, grid[s] != 0, grid[i] == grid[s] { return Palette.sameDigit }
        if let s = selected, Sudoku.row(i) == Sudoku.row(s) || Sudoku.col(i) == Sudoku.col(s) || Sudoku.box(i) == Sudoku.box(s) {
            return Palette.related
        }
        return .clear
    }

    private var pad: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                ForEach(1...9, id: \.self) { d in
                    Button {
                        guard let i = selected else { return }
                        grid[i] = grid[i] == UInt8(d) ? 0 : UInt8(d)
                        Haptics.tap()
                    } label: {
                        PadGlyph(digit: UInt8(d), size: 26, color: Palette.entry)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .background(Palette.card, in: .rect(cornerRadius: 12, style: .continuous))
                    .accessibilityLabel("\(d)") // toujours le chiffre, même avec un jeu de symboles
                    .accessibilityIdentifier("createKey-\(d)")
                }
            }
            HStack(spacing: 8) {
                Button {
                    if let i = selected { grid[i] = 0 }
                } label: {
                    Label(L("Effacer"), systemImage: "eraser")
                        .frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(.glass)
                // Import : bouton Coller du système, dans la page (dans la barre d'outils, iOS redemandait
                // « Autoriser le collage ? » à chaque fois).
                PasteButton(payloadType: String.self) { strings in
                    let text = strings.first ?? ""
                    Task { @MainActor in importText(text) }
                }
                .buttonBorderShape(.capsule)
                .controlSize(.large)
                .accessibilityIdentifier("sandboxImport")
            }
        }
    }

    // MARK: - Analyse

    private var analysisCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label(L("Analyse"), systemImage: "checklist").font(.headline)
                Spacer()
                Text(L("%lld chiffres", grid.clueCount))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Palette.secondaryText)
                    .monospacedDigit()
            }
            if analyzing && analysis == nil {
                ProgressView()
            } else if let analysis {
                status(analysis)
            }
            // Avec 7 chiffres différents ou moins, deux chiffres absents peuvent toujours s'échanger.
            if grid.clueCount >= 17 && Set(grid.cells).subtracting([0]).count < 8 {
                Text(L("Utilise au moins 8 chiffres différents : avec moins, il y a forcément plusieurs solutions."))
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
            }
            if grid.clueCount < 17 {
                Text(L("Il faut au moins 17 chiffres pour qu'une grille ait une solution unique."))
                    .font(.caption)
                    .foregroundStyle(Palette.secondaryText)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    @ViewBuilder
    private func status(_ a: PuzzleAnalysis) -> some View {
        switch a.status {
        case .conflict:
            statusLine(L("Conflit : un chiffre apparaît deux fois dans une ligne, une colonne ou un bloc."),
                       "exclamationmark.triangle.fill", Palette.error)
        case .noSolution:
            statusLine(L("Aucune solution : cette grille est impossible. Retire ou change un chiffre."),
                       "xmark.octagon.fill", Palette.error)
        case .undetermined:
            statusLine(L("Pas encore assez de chiffres pour conclure. Continue à remplir."),
                       "hourglass", Palette.secondaryText)
        case .multipleSolutions(let suggestion):
            VStack(alignment: .leading, spacing: 8) {
                statusLine(L("Plusieurs solutions possibles : ajoute des chiffres pour qu'il n'y en ait qu'une."),
                           "arrow.triangle.branch", Palette.flameEnd)
                Button {
                    grid[suggestion.cell] = suggestion.digit
                    selected = suggestion.cell
                    Haptics.tap()
                } label: {
                    Label(L("Ajouter un chiffre suggéré"), systemImage: "wand.and.stars")
                }
                .buttonStyle(.glass)
                .accessibilityIdentifier("addSuggestion")
                Button {
                    completing = true
                    let g = grid
                    Task {
                        let done = await Task.detached(priority: .userInitiated) { PuzzleAnalysis.completed(g) }.value
                        completing = false
                        if let done, grid == g { grid = done }
                    }
                } label: {
                    Label(L("Compléter automatiquement"), systemImage: "sparkles")
                }
                .buttonStyle(.glass)
                .disabled(completing)
                .accessibilityIdentifier("autoComplete")
            }
        case .unique:
            VStack(alignment: .leading, spacing: 8) {
                CardRow(accessibility: typeSize.isAccessibilitySize, spacing: 8) {
                    statusLine(L("Grille valide : solution unique"), "checkmark.seal.fill", Palette.success)
                        .accessibilityIdentifier("validPuzzle")
                    Spacer(minLength: 0)
                    if let rated { RatingPill(level: rated.level, rating: rated.tenths) }
                }
                if let rated {
                    Text(hardest(rated))
                        .font(.subheadline)
                        .foregroundStyle(Palette.secondaryText)
                }
                quality
                Button {
                    router.path.append(.explain(grid))
                } label: {
                    Label(L("Voir la résolution expliquée"), systemImage: "list.number")
                }
                .buttonStyle(.glass)
                .accessibilityIdentifier("explainCustom")
            }
        }
    }

    private func hardest(_ r: RatedLevel) -> String {
        if let t = r.hardest { return L("Technique la plus difficile : %@", t.name) }
        return r.tenths != nil ? L("Se joue sans notes.") : L("Demande des techniques au-delà des classiques.")
    }

    /// Conseils de créateur : chiffres en trop et symétrie du motif.
    @ViewBuilder
    private var quality: some View {
        if redundant.isEmpty {
            Label(L("Grille minimale : aucun chiffre en trop."), systemImage: "checkmark.circle")
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
        } else {
            HStack {
                Label(L("%@ chiffres peuvent être retirés sans changer la solution.", "\(redundant.count)"), systemImage: "minus.circle")
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                Button(showRedundant ? L("Masquer") : L("Voir")) { showRedundant.toggle() }
                    .font(.subheadline.weight(.semibold))
                    .accessibilityIdentifier("showRedundant")
            }
        }
        if PuzzleAnalysis.isSymmetric(grid) {
            Label(L("Motif symétrique, comme les grilles des créateurs."), systemImage: "arrow.triangle.2.circlepath")
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
        }
    }

    private func statusLine(_ text: String, _ symbol: String, _ color: Color) -> some View {
        Label(text, systemImage: symbol)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(color)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - Partage

    private var shareCard: some View {
        let code = PuzzleCode.custom(grid)
        return VStack(alignment: .leading, spacing: 12) {
            Label(L("Code de ta grille"), systemImage: "number").font(.headline)
            Text(code.string)
                .font(.footnote.monospaced().weight(.semibold))
                .textSelection(.enabled)
                .accessibilityIdentifier("customCode")
            HStack(spacing: 10) {
                ShareLink(item: ShareContent.inviteMessage(code: code, level: rated?.level ?? .facile, rating: rated?.tenths)) {
                    Label(L("Partager"), systemImage: "square.and.arrow.up").frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(.glassProminent)
                .tint(Palette.accentStrong)
                .disabled(rated == nil) // le message annonce le niveau
                .simultaneousGesture(TapGesture().onEnded { model.recordCreated(code) })
                Button {
                    model.recordCreated(code)
                    UIPasteboard.general.string = code.string
                    codeCopied = true
                } label: {
                    Label(L("Copier"), systemImage: "doc.on.doc").frame(maxWidth: .infinity, minHeight: 40)
                }
                .buttonStyle(.glass)
            }
            Button {
                model.recordCreated(code)
                router.play { await model.sharedGame(code: code, challenge: nil) }
            } label: {
                Label(L("Jouer cette grille"), systemImage: "play.fill").frame(maxWidth: .infinity, minHeight: 40)
            }
            .buttonStyle(.glass)
            .accessibilityIdentifier("playCustom")
            Button {
                // Terminé : la grille rejoint « Mes grilles » et l'éditeur repart d'une grille vide.
                model.recordCreated(code)
                grid = Grid()
                selected = 0
                savedNotice = true
            } label: {
                Label(L("Terminé"), systemImage: "checkmark").frame(maxWidth: .infinity, minHeight: 40)
            }
            .buttonStyle(.glassProminent)
            .tint(Palette.accentStrong)
            .accessibilityIdentifier("creatorDone")
            Text(L("Le code contient toute ta grille : tes amis retrouvent exactement la même, même hors ligne."))
                .font(.caption)
                .foregroundStyle(Palette.secondaryText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

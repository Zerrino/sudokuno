import SwiftUI
import SudokuKit

struct EnterCodeView: View {
    @Environment(AppModel.self) private var model
    @Environment(Router.self) private var router
    @State private var text = ""
    @State private var link: ShareContent.Link?
    @FocusState private var fieldFocused: Bool
    /// Touche Retour ou collage : la saisie est finie, un code incomplet peut être signalé.
    @State private var submitted = false
    @State private var pasted = false
    /// Grille du code (`C` ou `B`) une fois vérifiée, avec le code dont elle vient.
    @State private var checked: (code: PuzzleCode, grid: RatedPuzzle?)?

    var body: some View {
        Form {
            Section {
                // Une seule ligne : la touche Retour valide (« Jouer » ou « Relever le défi ») au lieu d'ajouter une ligne.
                TextField("SKN1-D-XXXX-XXXX-XXXX-XX", text: $text)
                    .font(.body.monospaced())
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .submitLabel(.go)
                    .focused($fieldFocused)
                    .onSubmit { submitted = true; play() }
                    .onChange(of: text) { _, new in
                        link = ShareContent.parse(text: new)
                        if !pasted { submitted = false }
                        pasted = false
                    }
                    .accessibilityIdentifier("codeField")
                PasteButton(payloadType: String.self) { strings in
                    if let s = strings.first {
                        // Après un collage, le clavier se ferme : il cachait le bouton « Relever le défi ».
                        // Un texte collé est complet : s'il ne contient pas de code valable, on le dit tout de suite.
                        Task { @MainActor in pasted = true; submitted = true; text = s; fieldFocused = false }
                    }
                }
            } header: {
                Text(L("Code de la grille"))
            } footer: {
                Text(L("Colle le message reçu ou tape le code. On retrouve exactement la même grille, et le défi s'il y en a un."))
            }

            if let link {
                Section(L("Grille trouvée")) {
                    LabeledContent(L("Code"), value: link.code.string)
                    if let grid = link.code.grid {
                        if let legend = Legends.find(grid) {
                            LabeledContent(L("Légende"), value: legend.name)
                        } else if let checked, checked.code == link.code {
                            if let found = checked.grid {
                                let level = found.puzzle.level.label(found.rating)
                                // Une note `B` non confirmée : `RatedPuzzle` en a fait une grille créée.
                                if case .bank = found.puzzle.code {
                                    LabeledContent(L("Niveau"), value: level)
                                } else {
                                    LabeledContent(L("Grille créée par un joueur"), value: level)
                                }
                            } else {
                                Label(L("Cette grille n'a pas de solution unique."), systemImage: "exclamationmark.triangle")
                                    .foregroundStyle(Palette.error)
                            }
                        } else {
                            ProgressView()
                        }
                    } else if let level = link.code.level {
                        LabeledContent(L("Niveau"), value: level.name)
                    } else if case .daily(let day) = link.code {
                        LabeledContent(L("Sudoku du jour"), value: day.date.formatted(Date.FormatStyle(date: .long, time: .omitted, locale: L10n.locale, timeZone: .gmt)))
                    }
                    if let c = link.challenge {
                        LabeledContent(L("Défi"), value: "\(TimeFormat.clock(c.seconds)) · \(ShareContent.hintsPlain(c.hints, enabled: true))")
                    }
                    if case .futureDaily = model.problem(opening: link), let problem = model.problem(opening: link) {
                        Label(problem.message, systemImage: "calendar.badge.clock")
                            .foregroundStyle(Palette.error)
                    }
                    Button(action: play) {
                        Label(link.challenge == nil ? L("Jouer") : L("Relever le défi"), systemImage: "play.fill")
                            .font(.headline)
                    }
                    .disabled(!canPlay(link))
                    .accessibilityIdentifier("playSharedCode")
                }
            } else if let problem = CodeCheck.problem(text, submitted: submitted) {
                Section {
                    Label(problem.message, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(Palette.error)
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("codeProblem")
                }
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(L("Grille partagée"))
        .onAppear { fieldFocused = true }
        .task(id: link?.code) {
            guard let code = link?.code, code.grid != nil, checked?.code != code else { return }
            let grid = await AppModel.check(code)
            if !Task.isCancelled { checked = (code, grid) }
        }
    }

    /// Ce qui ne va pas dans le texte saisi. Pendant la frappe, on ne signale que ce qui est déjà sûrement faux
    /// (début différent de SKN1, type de grille inconnu, code complet mais mal recopié) ; un code encore incomplet
    /// n'est signalé qu'après la touche Retour ou un collage.
    enum CodeCheck: Equatable {
        case wrongStart, unknownKind, incomplete, mistyped

        var message: String {
            switch self {
            case .wrongStart: L("Code invalide : un code Sudokuno commence par SKN1.")
            case .unknownKind: L("Code invalide : la lettre après SKN1 ne correspond à aucun type de grille.")
            case .incomplete: L("Code incomplet : il manque des caractères.")
            case .mistyped: L("Code mal recopié : un caractère est faux. Vérifie-le caractère par caractère.")
            }
        }

        /// Longueur (sans tirets) d'un code complet par lettre : graine (F, M, D, E, Z, X), jour (J). Les codes
        /// qui contiennent la grille (C, B) n'ont pas de longueur fixe.
        private static let lengths: [Character: Int] = ["F": 19, "M": 19, "D": 19, "E": 19, "Z": 19, "X": 19, "J": 13]

        static func problem(_ text: String, submitted: Bool) -> CodeCheck? {
            if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || ShareContent.parse(text: text) != nil { return nil }
            let upper = text.uppercased()
            // Un message collé : le code commence à « SKN1 », où qu'il soit.
            let start = upper.range(of: "SKN1")?.lowerBound ?? upper.startIndex
            let cleaned = upper[start...].prefix { $0.isLetter || $0.isNumber || $0 == "-" || $0 == " " }
                .filter { $0 != "-" && $0 != " " }
            guard cleaned.hasPrefix("SKN1") else {
                // Début encore compatible (« SK ») : on attend la suite.
                return "SKN1".hasPrefix(cleaned) && !submitted ? nil : .wrongStart
            }
            guard let kind = cleaned.dropFirst(4).first else { return submitted ? .incomplete : nil }
            if kind == "C" || kind == "B" { return submitted ? .mistyped : nil }
            guard let length = lengths[kind] else { return .unknownKind }
            if cleaned.count < length { return submitted ? .incomplete : nil }
            return .mistyped
        }
    }

    private func canPlay(_ link: ShareContent.Link) -> Bool {
        model.problem(opening: link) == nil && (link.code.grid == nil || (checked?.code == link.code && checked?.grid != nil))
    }

    private func play() {
        fieldFocused = false
        // Touche Retour avant la fin de la vérification : `Router.open` la refait et prévient si la grille n'est pas jouable.
        guard let l = link, model.problem(opening: l) == nil else { return }
        router.open(l, in: model)
    }
}

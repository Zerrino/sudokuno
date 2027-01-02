import Foundation
import Observation
import SudokuKit

// La campagne côté app : quoi faire ensuite, un exercice à l'écran, la grille de fin de chapitre. Les règles (ouverture, jugement,
// tirage) sont dans le moteur (`CampaignProgress`, `CampaignBank`, `CampaignJudge`).
// Rien ici ne touche à `GameSession` : celle-ci calcule un score et finit dans l'historique, les statistiques et les classements.

/// Une suite d'exercices : ceux d'une technique, ou les exercices mélangés d'un chapitre.
nonisolated enum CampaignSlot: Hashable, Sendable {
    case tactic(Tactic), mixed(Campaign.Chapter)

    var chapter: Campaign.Chapter {
        switch self {
        case .tactic(let t): Campaign.chapter(of: t) ?? .firstSteps
        case .mixed(let c): c
        }
    }
}

/// Ce qui vient ensuite dans un chapitre.
nonisolated enum CampaignNext: Hashable, Sendable {
    case lesson(Tactic), exercise(Tactic), mixed(Campaign.Chapter), grid(Campaign.Chapter), finished

    var route: Route? {
        switch self {
        case .lesson(let t): .campaignLesson(t)
        case .exercise(let t): .campaignExercise(.tactic(t))
        case .mixed(let c): .campaignExercise(.mixed(c))
        case .grid(let c): .campaignGrid(c)
        case .finished: nil
        }
    }
}

/// Après un exercice ou une grille réussis.
nonisolated enum CampaignAfter: Hashable, Sendable {
    /// Un autre exercice de la même suite.
    case again
    case go(CampaignNext)
    /// Le chapitre suivant, qui est ouvert.
    case open(Campaign.Chapter)
    /// Retour au chapitre : rien ne suit.
    case back
}

nonisolated extension Campaign.Chapter {
    /// Chapitre suivant du parcours principal.
    var following: Campaign.Chapter? { Campaign.main.first { $0.previous == self } }
    /// Numéro dans le parcours principal.
    var number: Int? { Campaign.main.firstIndex(of: self).map { $0 + 1 } }
}

nonisolated extension CampaignProgress {
    func acquired(in c: Campaign.Chapter) -> Int { c.tactics.count(where: isAcquired) }
    /// Techniques du parcours principal acquises.
    var acquiredInMain: Int { Campaign.main.reduce(0) { $0 + acquired(in: $1) } }

    /// Le chapitre où en est le joueur : le plus loin ouvert et pas fini, sinon le premier laissé en route.
    var current: Campaign.Chapter? { Campaign.main.last { isOpen($0) && !isFinished($0) } ?? Campaign.main.first { !isFinished($0) } }

    func next(in c: Campaign.Chapter) -> CampaignNext {
        if let t = c.tactics.first(where: { !isAcquired($0) }) { return stage(t) == .lesson ? .lesson(t) : .exercise(t) }
        if mixedDone(c) < c.mixedCount { return .mixed(c) }
        return gridsDone(c) < c.gridCount ? .grid(c) : .finished
    }

    func isDone(_ slot: CampaignSlot) -> Bool {
        switch slot {
        case .tactic(let t): isAcquired(t)
        case .mixed(let c): mixedDone(c) >= c.mixedCount
        }
    }

    /// Après un exercice. `wasDone` : la suite était déjà terminée avant lui, le joueur s'entraîne en plus.
    func after(_ slot: CampaignSlot, wasDone: Bool) -> CampaignAfter {
        if wasDone || !isDone(slot) { return .again }
        // « Je connais déjà » : les mélangés ouvrent la suite avant les leçons.
        if case .mixed(let c) = slot, acquired(in: c) < c.tactics.count, let f = c.following, isOpen(f) { return .open(f) }
        return after(in: slot.chapter)
    }

    func after(in c: Campaign.Chapter) -> CampaignAfter {
        let n = next(in: c)
        if n != .finished { return .go(n) }
        if let f = c.following, isOpen(f), !isFinished(f) { return .open(f) }
        return .back
    }

    /// Une grille de fin de chapitre réussie. Le moteur ne sait compter qu'un `CampaignGrid` tiré à l'instant ; une grille reprise
    /// d'une sauvegarde passe donc par une progression qui ne contient qu'elle, réunie à celle-ci.
    func crediting(_ game: CampaignGridGame) -> CampaignProgress {
        guard let data = try? JSONEncoder().encode(["grids": [game.chapter: [game.id]]]),
              let one = try? JSONDecoder().decode(CampaignProgress.self, from: data) else { return self }
        return merged(with: one)
    }
}

// MARK: - Tirages, hors du fil de l'écran

extension AppModel {
    private static var campaignSeed: UInt64 {
        #if DEBUG
        // Tests d'interface : toujours le même tirage, que le test refait de son côté.
        let fixed = UserDefaults.standard.integer(forKey: "debugCampaignSeed")
        if fixed > 0 { return UInt64(fixed) }
        #endif
        return PuzzleFactory.randomSeed()
    }

    /// Le prochain exercice de cette suite. Il est noté « montré » tout de suite : quitté avant la fin, il n'est pas repris, un autre
    /// viendra à sa place.
    func drawExercise(_ slot: CampaignSlot) async -> CampaignExercise? {
        let p = campaign, seed = Self.campaignSeed
        let drawn = await Task.detached(priority: .userInitiated) { () -> CampaignExercise? in
            switch slot {
            case .mixed(let c): return CampaignBank.shared.mixed(c, progress: p, seed: seed)
            case .tactic(let t):
                let guided = p.guidedDone(t) < (Campaign.chapter(of: t)?.guidedCount ?? 0)
                return CampaignBank.shared.exercise(t, role: guided ? .guided : .solo, progress: p, seed: seed)
            }
        }.value
        guard let drawn, !Task.isCancelled else { return nil }
        updateCampaign { $0.begin(drawn) }
        return drawn
    }

    /// La grille de fin de chapitre : celle commencée, sinon une nouvelle.
    func openCampaignGrid(_ chapter: Campaign.Chapter) async -> CampaignGridGame? {
        if let saved = campaignGrid(chapter) { return saved }
        let p = campaign, seed = Self.campaignSeed
        let drawn = await Task.detached(priority: .userInitiated) { CampaignBank.shared.grid(chapter, progress: p, seed: seed) }.value
        guard let drawn, !Task.isCancelled else { return nil }
        updateCampaign { $0.begin(drawn) }
        let game = CampaignGridGame(drawn)
        saveCampaignGrid(game)
        return game
    }
}

// MARK: - Un exercice

/// Un exercice à l'écran : les gestes du joueur, l'annulation, la vérification et les aides. Sans interface.
@Observable
final class ExerciseSession: Identifiable {
    let exercise: CampaignExercise
    var id: String { exercise.id }

    private(set) var values: [UInt8]
    /// Candidats retirés par le joueur, case par case.
    private(set) var removed = [UInt16](repeating: 0, count: 81)
    private(set) var selected: Int?
    /// Poser un chiffre, ou retirer un candidat.
    var placing: Bool
    private var past: [(values: [UInt8], removed: [UInt16])] = []
    /// Réponse de la dernière vérification. Effacée au geste suivant.
    private(set) var judgement: CampaignJudgement?
    private(set) var aid: CampaignExercise.Aid?
    /// Réussi, ou dernière aide montrée : il ne reste qu'à lire l'explication.
    private(set) var isOver = false

    init(_ e: CampaignExercise) {
        exercise = e
        values = e.practice.values
        // Un exercice mélangé ne dit pas s'il faut poser ou retirer.
        placing = !e.showsCandidates || (e.isNamed && !e.step.placements.isEmpty)
    }

    /// Une aide ouverte par le joueur. La zone d'un exercice guidé est montrée d'office : elle n'en est pas une.
    var isAided: Bool { aid != nil }
    var isGuided: Bool { exercise.role == .guided }
    var showsZone: Bool { isGuided || isAided }
    var zone: [Int] { showsZone ? exercise.zone : [] }

    /// Les aides de cet exercice, dans l'ordre. Guidé : la zone est déjà là.
    var aids: [CampaignExercise.Aid] { isGuided ? [.pattern, .explanation] : CampaignExercise.Aid.allCases }
    var nextAid: CampaignExercise.Aid? { aids.first { a in aid.map { a > $0 } ?? true } }

    func candidates(_ i: Int) -> UInt16 { exercise.showsCandidates && values[i] == 0 ? exercise.practice.candidates[i] & ~removed[i] : 0 }
    func isFixed(_ i: Int) -> Bool { exercise.practice.values[i] != 0 }
    var hasChanges: Bool { !past.isEmpty }

    func select(_ i: Int) { if !isOver { selected = i } }

    /// Ce chiffre est-il proposé pour la case choisie ? Seulement un candidat affiché, ou un chiffre quelconque sans candidats.
    func accepts(_ d: UInt8) -> Bool {
        guard !isOver, let i = selected, !isFixed(i) else { return false }
        guard exercise.showsCandidates else { return true }
        return exercise.practice.candidates[i] & Sudoku.bit(d) != 0 && (placing || values[i] == 0)
    }

    /// Le même geste une deuxième fois revient en arrière.
    func input(_ d: UInt8) {
        guard accepts(d), let i = selected else { return }
        past.append((values, removed))
        if placing { values[i] = values[i] == d ? 0 : d } else { removed[i] ^= Sudoku.bit(d) }
        judgement = nil
    }

    func undo() {
        guard !isOver, let last = past.popLast() else { return }
        (values, removed) = last
        judgement = nil
    }

    @discardableResult func verify() -> CampaignJudgement {
        let j = exercise.judge(values: values, candidates: exercise.showsCandidates ? (0..<81).map { exercise.practice.candidates[$0] & ~removed[$0] } : nil)
        judgement = j
        if j.verdict.succeeds { isOver = true; selected = nil }
        return j
    }

    func showNextAid() {
        guard !isOver, let a = nextAid else { return }
        aid = a
        judgement = nil
        if a == .explanation { isOver = true; selected = nil }
    }

    /// Deuxième aide : tout le motif, sans ce qu'il permet de faire.
    var patternPaint: Paint? {
        guard aid == .pattern else { return nil }
        let help = exercise.help(.pattern)
        return help.paint ?? help.beats.map(\.paint).combined
    }

    var step: BoardStep { BoardStep(values: exercise.practice.values, candidates: exercise.practice.candidates, step: exercise.step).showing(candidates: exercise.showsCandidates) }
}

nonisolated extension [Paint] {
    /// Les images de plusieurs temps réunies.
    var combined: Paint {
        reduce(into: Paint.empty) { out, p in
            out.units += p.units.filter { !out.units.contains($0) }
            out.otherUnits += p.otherUnits.filter { !out.otherUnits.contains($0) }
            out.cells += p.cells
            out.otherCells += p.otherCells
            out.on += p.on
            out.off += p.off
            out.links += p.links.filter { !out.links.contains($0) }
            out.excluded += p.excluded
            out.faded += p.faded
            if out.path.isEmpty { out.path = p.path }
        }
    }
}

nonisolated extension BoardStep {
    /// Chapitre 1 : aucun candidat affiché, sauf le chiffre que le coup pose.
    func showing(candidates shown: Bool) -> BoardStep {
        guard !shown, let step else { return self }
        var only = [UInt16](repeating: 0, count: 81)
        for p in placements { only[p.cell] = Sudoku.bit(p.digit) }
        return BoardStep(values: values, candidates: only, step: step)
    }
}

// MARK: - La grille de fin de chapitre

/// Une grille de fin de chapitre en cours, telle qu'elle est enregistrée.
nonisolated struct CampaignGridGame: Codable, Hashable, Sendable {
    let id: String
    /// `Campaign.Chapter.rawValue`.
    let chapter: String
    let givens: SudokuKit.Grid
    let solution: SudokuKit.Grid
    var values: [UInt8]
    var notes: [UInt16]

    init(_ g: CampaignGrid) {
        (id, chapter, givens, solution, values) = (g.id, g.chapter.rawValue, g.givens, g.solution, g.givens.cells)
        // Comme dans les exercices : rien au chapitre 1, ensuite les candidats sont déjà remplis.
        notes = g.chapter.showsCandidates ? CoachSolver(g.givens).candidates : [UInt16](repeating: 0, count: 81)
    }

    var filled: Int { values.count { $0 != 0 } }
    /// Chiffres posés par le joueur : deux grilles n'ont pas le même nombre de départs.
    var placed: Int { (0..<81).count { values[$0] != 0 && givens[$0] == 0 } }
    /// Une sauvegarde abîmée ou d'un chapitre inconnu est laissée de côté.
    var isValid: Bool {
        values.count == 81 && notes.count == 81 && givens.cells.count == 81 && solution.cells.count == 81 && Campaign.Chapter(rawValue: chapter) != nil
            && (0..<81).allSatisfy { values[$0] <= 9 && (givens[$0] == 0 || values[$0] == givens[$0]) }
    }
}

/// Une aide sur la grille entière.
nonisolated enum CampaignGridAid: Sendable {
    /// Un chiffre posé est faux.
    case wrongDigit(Int)
    /// Le bon chiffre n'est plus dans les notes de cette case.
    case wrongNote(Int)
    case step(BoardStep)
    /// Aucune technique déjà vue n'avance ici (jamais rencontré) : un chiffre de la solution.
    case reveal(Placement)

    /// Le prochain coup, avec les seules techniques déjà vues (`CampaignGrid.nextStep` fait la même recherche). À appeler hors de l'écran.
    static func find(_ g: CampaignGridGame, chapter: Campaign.Chapter) -> CampaignGridAid? {
        let open = (0..<81).filter { g.values[$0] == 0 }
        if let i = (0..<81).first(where: { g.values[$0] != 0 && g.values[$0] != g.solution[$0] }) { return .wrongDigit(i) }
        guard !open.isEmpty else { return nil }
        let basic = CoachSolver(values: g.values, givens: g.givens)
        var mine = basic.candidates
        if chapter.showsCandidates {
            if let i = open.first(where: { g.notes[$0] & Sudoku.bit(g.solution[$0]) == 0 }) { return .wrongNote(i) }
            for i in open { mine[i] &= g.notes[i] }
        }
        // Depuis les candidats que le joueur a laissés : l'aide ne redit pas ce qu'il a déjà fait.
        if let s = CoachSolver(values: g.values, candidates: mine, givens: g.givens).nextStep(among: chapter.learned) {
            return .step(BoardStep(values: g.values, candidates: mine, step: s))
        }
        // Sinon depuis les chiffres seuls, jusqu'au premier coup qu'il n'a pas fait.
        var solver = basic
        while let s = solver.nextStep(among: chapter.learned) {
            if !s.placements.isEmpty || s.eliminations.contains(where: { mine[$0.cell] & Sudoku.bit($0.digit) != 0 }) {
                return .step(BoardStep(values: solver.values, candidates: solver.candidates, step: s))
            }
            solver.apply(s)
        }
        let i = open.min { mine[$0].nonzeroBitCount < mine[$1].nonzeroBitCount }!
        return .reveal(Placement(i, g.solution[i]))
    }
}

/// La grille de fin de chapitre à l'écran. Pas de chrono, pas de score, pas de limite d'erreurs ; l'aide est libre.
@Observable
final class CampaignGridSession {
    private(set) var game: CampaignGridGame
    let chapter: Campaign.Chapter
    private(set) var selected: Int?
    var notesMode = false
    private var past: [(values: [UInt8], notes: [UInt16])] = []
    private(set) var isComplete: Bool
    /// Aide ouverte, et jusqu'où : 1 = où regarder, 2 = l'explication.
    private(set) var aid: CampaignGridAid?
    private(set) var aidStage = 0
    private(set) var searching = false
    /// Appelé après chaque changement (sauvegarde).
    @ObservationIgnored var onChange: (() -> Void)?

    init(_ game: CampaignGridGame) {
        self.game = game
        chapter = Campaign.Chapter(rawValue: game.chapter) ?? .firstSteps
        isComplete = game.values == game.solution.cells
        #if DEBUG
        let keep = UserDefaults.standard.integer(forKey: "debugPrefillAllBut")
        if keep > 0, !isComplete {
            for i in (0..<81).filter({ game.values[$0] == 0 }).dropFirst(keep) { place(i, game.solution[i]) }
            past = []
        }
        #endif
    }

    func isGiven(_ i: Int) -> Bool { game.givens[i] != 0 }
    func isWrong(_ i: Int) -> Bool { game.values[i] != 0 && game.values[i] != game.solution[i] }
    var isFullButWrong: Bool { !isComplete && !game.values.contains(0) }
    func placedCount(_ d: UInt8) -> Int { (0..<81).count { game.values[$0] == d && game.solution[$0] == d } }
    var canUndo: Bool { !past.isEmpty && !isComplete }
    var canErase: Bool { !isComplete && selected.map { !isGiven($0) && game.values[$0] != 0 } == true }

    func select(_ i: Int) { if !isComplete { selected = i } }

    func input(_ d: UInt8) {
        guard !isComplete, let i = selected, !isGiven(i) else { return }
        if notesMode, game.values[i] == 0 {
            remember()
            game.notes[i] ^= Sudoku.bit(d)
        } else {
            guard game.values[i] != d else { return }
            remember()
            place(i, d)
        }
        changed()
    }

    func erase() {
        guard canErase, let i = selected else { return }
        remember()
        game.values[i] = 0
        if chapter.showsCandidates { game.notes[i] = allowed(i) }
        changed()
    }

    func undo() {
        guard canUndo, let last = past.popLast() else { return }
        (game.values, game.notes) = last
        changed()
    }

    /// Candidats d'une case d'après les chiffres posés.
    private func allowed(_ i: Int) -> UInt16 { Sudoku.peers[i].reduce(Sudoku.allDigits) { game.values[$1] == 0 ? $0 : $0 & ~Sudoku.bit(game.values[$1]) } }

    private func remember() {
        past.append((game.values, game.notes))
        if past.count > 300 { past.removeFirst() }
    }

    private func place(_ i: Int, _ d: UInt8) {
        game.values[i] = d
        game.notes[i] = 0
        // Un chiffre faux n'efface rien chez les autres, comme dans une partie.
        if d == game.solution[i], chapter.showsCandidates || SettingKey.bool(SettingKey.autoRemoveNotes) { for p in Sudoku.peers[i] { game.notes[p] &= ~Sudoku.bit(d) } }
    }

    private func changed() {
        closeAid()
        if game.values == game.solution.cells { isComplete = true; selected = nil }
        onChange?()
    }

    // MARK: - Aide

    func closeAid() { aid = nil; aidStage = 0 }

    func showAid() async {
        guard !isComplete, !searching, aid == nil else { return }
        searching = true
        let g = game, c = chapter
        let found = await Task.detached(priority: .userInitiated) { CampaignGridAid.find(g, chapter: c) }.value
        searching = false
        // La grille a changé pendant la recherche : l'aide ne lui correspond plus.
        guard g == game, let found else { return }
        aid = found
        aidStage = 1
        switch found {
        case .wrongDigit(let i), .wrongNote(let i): selected = i
        case .reveal(let p): selected = p.cell
        case .step: selected = nil
        }
    }

    func explainAid() { if case .step = aid { aidStage = 2 } }

    /// Fait ce que l'aide propose.
    func applyAid() {
        guard let aid else { return }
        remember()
        switch aid {
        case .wrongDigit(let i):
            game.values[i] = 0
            if chapter.showsCandidates { game.notes[i] = allowed(i) }
        case .wrongNote(let i): game.notes[i] = allowed(i)
        case .reveal(let p): place(p.cell, p.digit)
        case .step(let s):
            for p in s.placements { place(p.cell, p.digit) }
            for e in s.eliminations { game.notes[e.cell] &= ~Sudoku.bit(e.digit) }
            selected = s.placements.first?.cell
        }
        changed()
    }
}

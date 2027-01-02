import SudokuKit
import UIKit
import XCTest

/// La campagne, jouée à l'écran. Le test refait le tirage de l'app (même graine, même progression) pour connaître le coup : rien dans
/// l'app ne le donne. `SUDOKUNO_SHOTS` : dossier où copier les captures.
@MainActor
final class CampaignUITests: XCTestCase {
    override func setUp() async throws { continueAfterFailure = false }

    // MARK: - Outils

    /// Ce que l'app sait au même moment.
    private struct Mirror {
        var progress = CampaignProgress()
        var seed: UInt64 = 7

        mutating func draw(_ t: Tactic) -> CampaignExercise {
            let guided = progress.guidedDone(t) < Campaign.chapter(of: t)!.guidedCount
            let e = CampaignBank.shared.exercise(t, role: guided ? .guided : .solo, progress: progress, seed: seed)!
            progress.begin(e)
            return e
        }

        mutating func mixed(_ c: Campaign.Chapter) -> CampaignExercise {
            let e = CampaignBank.shared.mixed(c, progress: progress, seed: seed)!
            progress.begin(e)
            return e
        }
    }

    /// Une progression écrite d'avance : techniques acquises, mélangés réussis, leçons lues, grilles finies.
    private func progress(acquired: [Tactic] = [], lessons: [Tactic] = [], guided: [Tactic] = [], mixed: [Campaign.Chapter: Int] = [:], grids: [Campaign.Chapter] = []) -> CampaignProgress {
        func ids(_ n: Int) -> [String] { (0..<n).map { "test\($0)" } }
        let json: [String: Any] = [
            "lessons": (lessons + guided).map(\.rawValue),
            "guided": Dictionary(uniqueKeysWithValues: (acquired + guided).map { ($0.rawValue, ids(2)) }),
            "solo": Dictionary(uniqueKeysWithValues: acquired.map { ($0.rawValue, ids(3)) }),
            "mixed": Dictionary(uniqueKeysWithValues: mixed.map { ($0.rawValue, ids($1)) }),
            "grids": Dictionary(uniqueKeysWithValues: grids.map { ($0.rawValue, ids(1)) }),
        ]
        return try! JSONDecoder().decode(CampaignProgress.self, from: JSONSerialization.data(withJSONObject: json))
    }

    private func launch(_ m: Mirror, _ extra: [String] = ["-theme", "light"], language: String = "fr") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-debugReset", "YES", "-debugNoGameCenter", "YES", "-appLanguage", language, "-debugCampaignSeed", "\(m.seed)",
                               "-debugCampaign", try! JSONEncoder().encode(m.progress).base64EncodedString()] + extra
        app.launch()
        XCTAssertTrue(element(app, "dailyPlay").waitForExistence(timeout: 30))
        return app
    }

    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func wait(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        let e = element(app, id)
        XCTAssertTrue(e.waitForExistence(timeout: 20), id)
        return e
    }

    private func reveal(_ app: XCUIApplication, _ e: XCUIElement) {
        for _ in 0..<14 where !(e.exists && e.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(e.isHittable, e.debugDescription.prefix(200).description)
    }

    private func tap(_ app: XCUIApplication, _ id: String) {
        let e = element(app, id)
        _ = e.waitForExistence(timeout: 10)
        reveal(app, e)
        // Pas sous le bouton fixe du bas : il prendrait l'appui.
        if id.hasPrefix("tactic-") || id.hasPrefix("chapter-") || ["chapterMixed", "chapterGrid"].contains(id) {
            for _ in 0..<8 where e.frame.midY > app.frame.maxY - 140 { app.swipeUp(velocity: .slow) }
        }
        e.tap()
    }

    private var prefix = ""
    private func snap(_ name: String) {
        guard !prefix.isEmpty else { return }
        Thread.sleep(forTimeInterval: 0.9)
        let shot = XCUIScreen.main.screenshot()
        let a = XCTAttachment(screenshot: shot)
        a.name = "\(prefix) \(name)"
        a.lifetime = .keepAlways
        add(a)
        if let dir = ProcessInfo.processInfo.environment["SUDOKUNO_SHOTS"] {
            try? shot.pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent("\(prefix) \(name).png"))
        }
    }

    private func back(_ app: XCUIApplication) { app.navigationBars.buttons.firstMatch.tap() }

    /// Fait ce coup sans le vérifier. `only` : une partie des retraits.
    private func make(_ app: XCUIApplication, _ move: CampaignMove, in e: CampaignExercise, only: Int? = nil) {
        for p in move.placements { place(app, p.cell, p.digit, e) }
        if !move.eliminations.isEmpty { mode(app, "Retirer", e) }
        for r in move.eliminations.prefix(only ?? .max) { hit(app, r.cell); element(app, "key-\(r.digit)").tap() }
    }

    private func hit(_ app: XCUIApplication, _ cell: Int) {
        // Grand texte : le bas de la grille peut être sous la réponse.
        let c = element(app, "cell-\(cell)")
        for _ in 0..<4 where !c.isHittable { app.scrollViews.firstMatch.swipeUp(velocity: .slow) }
        for _ in 0..<4 where !c.isHittable { app.scrollViews.firstMatch.swipeDown(velocity: .slow) }
        c.tap()
    }

    private func mode(_ app: XCUIApplication, _ name: String, _ e: CampaignExercise) {
        if e.showsCandidates { element(app, "exerciseMode").buttons[name].tap() }
    }

    private func place(_ app: XCUIApplication, _ cell: Int, _ digit: UInt8, _ e: CampaignExercise) {
        mode(app, "Poser", e)
        hit(app, cell)
        element(app, "key-\(digit)").tap()
    }

    private func verify(_ app: XCUIApplication, _ text: String) {
        element(app, "exerciseVerify").tap()
        let note = element(app, "exerciseNote")
        let shown = NSPredicate(format: "label BEGINSWITH %@", text)
        XCTAssertEqual(XCTWaiter().wait(for: [expectation(for: shown, evaluatedWith: note)], timeout: 10), .completed, "\(text) / \(note.exists ? note.label : "rien")")
    }

    private func openChapter(_ app: XCUIApplication, _ c: Campaign.Chapter) {
        if element(app, "campaignCard").exists { tap(app, "campaignCard") }
        tap(app, "chapter-\(c.rawValue)")
        _ = wait(app, "chapterName")
    }

    private func openExercise(_ app: XCUIApplication, _ t: Tactic) {
        openChapter(app, Campaign.chapter(of: t)!)
        tap(app, "tactic-\(t.rawValue)")
        tap(app, "lessonPractice")
        _ = wait(app, "exerciseInstruction")
    }

    // MARK: - Parcours

    /// Nouveau joueur : de l'accueil au premier exercice réussi, puis au deuxième.
    func test40_PremierExercice() {
        var m = Mirror()
        let app = launch(m)
        XCTAssertTrue(element(app, "campaignCard").label.contains("Chapitre 1 · Techniques : 0 sur 40"))
        tap(app, "campaignCard")
        tap(app, "chapter-firstSteps")
        XCTAssertEqual(wait(app, "chapterNext").label, "Leçon : Dernière case")
        tap(app, "chapterNext")
        XCTAssertEqual(wait(app, "techniqueName").label, "Dernière case")
        XCTAssertFalse(element(app, "techniqueNext").exists, "la leçon mène aux exercices, pas à une autre fiche")
        tap(app, "lessonPractice")
        m.progress.readLesson(.fullHouse)
        let e = m.draw(.fullHouse)
        XCTAssertEqual(wait(app, "exerciseStep").label, "Guidé : 1 sur 2")
        XCTAssertFalse(element(app, "exerciseMode").exists, "chapitre 1 : rien à retirer")
        XCTAssertFalse(element(app, "cell-\(e.step.placements[0].cell)").label.contains("candidats"))
        XCTAssertTrue(element(app, "exerciseInstruction").label.hasPrefix("Regarde "))
        make(app, e.moves[0], in: e)
        element(app, "exerciseUndo").tap()
        XCTAssertTrue(element(app, "cell-\(e.step.placements[0].cell)").label.contains("vide"))
        make(app, e.moves[0], in: e)
        verify(app, "Réussi. C'est le coup demandé.")
        XCTAssertTrue(element(app, "explainBoard").exists)
        m.progress.finish(e, aided: false)
        tap(app, "exerciseNext")
        let second = m.draw(.fullHouse)
        XCTAssertEqual(wait(app, "exerciseStep").label, "Guidé : 2 sur 2")
        make(app, second.moves[0], in: second)
        verify(app, "Réussi")
        back(app)
        XCTAssertTrue(wait(app, "tactic-fullHouse").label.contains("Exercices seul : 0 sur 3"))
        // Ni partie, ni historique, ni statistiques.
        back(app); back(app)
        tap(app, "streakCard")
        back(app)
        let history = app.buttons["Historique"]
        reveal(app, history)
        history.tap()
        XCTAssertFalse(element(app, "historyEntry").exists)
    }

    /// Une aide : prévenu avant, l'exercice ne compte pas, un autre suit au même rang.
    func test41_Aide() {
        var m = Mirror(progress: progress(guided: [.hiddenSingleBox]))
        let app = launch(m)
        openExercise(app, .hiddenSingleBox)
        m.progress.readLesson(.hiddenSingleBox)
        let e = m.draw(.hiddenSingleBox)
        XCTAssertEqual(element(app, "exerciseStep").label, "Seul : 1 sur 3")
        element(app, "exerciseAid").tap()
        let alert = app.alerts["Voir une aide ?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Annuler"].tap()
        XCTAssertFalse(element(app, "exerciseNote").exists)
        element(app, "exerciseAid").tap()
        alert.buttons["Voir l'aide"].tap()
        XCTAssertTrue(wait(app, "exerciseNote").label.hasPrefix("Aide 1 sur 3. Regarde "))
        element(app, "exerciseAid").tap()
        XCTAssertFalse(alert.waitForExistence(timeout: 1), "prévenu une seule fois")
        XCTAssertTrue(element(app, "exerciseNote").label.hasPrefix("Aide 2 sur 3. Cherche où va le \(e.step.placements[0].digit)"))
        make(app, e.moves[0], in: e)
        verify(app, "Réussi. C'est le coup demandé. Tu as pris une aide : cet exercice ne compte pas.")
        tap(app, "exerciseNext")
        let other = m.draw(.hiddenSingleBox)
        XCTAssertNotEqual(other.id, e.id)
        XCTAssertEqual(wait(app, "exerciseStep").label, "Seul : 1 sur 3")
        element(app, "exerciseAid").tap()
        alert.buttons["Voir l'aide"].tap()
        for _ in 0..<2 { element(app, "exerciseAid").tap() }
        XCTAssertEqual(wait(app, "exerciseNote").label, "L'explication. Tu as pris une aide : cet exercice ne compte pas.")
        XCTAssertTrue(element(app, "explainBoard").exists)
    }

    /// Chapitre fermé : la raison, le moyen de l'ouvrir, et un bouton qui y mène.
    func test42_ChapitreFerme() {
        let app = launch(Mirror())
        tap(app, "campaignCard")
        XCTAssertTrue(wait(app, "chapter-firstNotes").label.hasSuffix("Fermé. Pour l'ouvrir, finis le chapitre 1, ou réussis seulement ses 5 exercices mélangés."))
        openChapter(app, .groups)
        XCTAssertEqual(element(app, "chapterClosed").label, "Fermé. Pour l'ouvrir, finis le chapitre 2, ou réussis seulement ses 5 exercices mélangés.")
        XCTAssertFalse(element(app, "tactic-nakedTriple").isEnabled)
        XCTAssertFalse(element(app, "chapterKnown").exists)
        XCTAssertEqual(element(app, "chapterNext").label, "Aller au chapitre 1")
        tap(app, "chapterNext")
        XCTAssertEqual(wait(app, "chapterName").label, "Premiers pas")
        back(app)
        tap(app, "chapter-masterWings")
        XCTAssertTrue(wait(app, "tactic-nakedQuad").isEnabled, "Maître : toujours ouvert")
    }

    /// « Je connais déjà » : les cinq mélangés, sans le nom, ouvrent le chapitre suivant.
    func test43_JeConnaisDeja() {
        var m = Mirror()
        let app = launch(m)
        openChapter(app, .firstSteps)
        tap(app, "chapterKnown")
        for n in 1...5 {
            let e = m.mixed(.firstSteps)
            XCTAssertEqual(wait(app, "exerciseStep").label, "Mélangé : \(n) sur 5")
            XCTAssertEqual(element(app, "exerciseTitle").label, "Quelle technique ?")
            XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "ingleton")).firstMatch.exists, "le nom ne s'affiche pas")
            XCTAssertFalse(element(app, "exerciseLesson").exists)
            make(app, e.moves[0], in: e)
            verify(app, "Réussi. La technique était : ")
            m.progress.finish(e, aided: false)
            if n < 5 { XCTAssertEqual(element(app, "exerciseNext").label, "Exercice suivant"); tap(app, "exerciseNext") }
        }
        XCTAssertTrue(element(app, "exerciseMilestone").label.contains("Le chapitre 2 est ouvert."))
        XCTAssertEqual(element(app, "exerciseNext").label, "Chapitre 2 : Les premières notes")
        tap(app, "exerciseNext")
        XCTAssertEqual(wait(app, "chapterNext").label, "Leçon : Pointage")
        back(app)
        XCTAssertTrue(wait(app, "chapter-firstSteps").label.contains("Techniques acquises : 0 sur 4"), "le chapitre 1 n'est pas fini pour autant")
    }

    /// Une progression où le prochain exercice seul de cette technique convient : les autres sont déjà montrés.
    private func ready(_ t: Tactic, _ start: CampaignProgress, _ fits: (CampaignExercise) -> Bool) -> Mirror {
        var m = Mirror(progress: start)
        while true {
            let before = m
            if fits(m.draw(t)) { return before }
            XCTAssertLessThan(m.progress.seen.count, 20, "aucun exercice ne convient")
        }
    }

    /// Un coup connu qui se juge « autrement ».
    private func otherMove(_ e: CampaignExercise) -> CampaignMove? {
        e.moves.dropFirst().first { CampaignJudge.judge(placements: $0.placements, eliminations: $0.eliminations, moves: e.moves, candidates: e.practice.candidates, solution: e.solution).verdict == .other }
    }

    /// Un exercice à candidats, avec les six verdicts.
    func test44_Verdicts() { verdicts() }

    private func verdicts(_ extra: [String] = ["-theme", "light"]) {
        let base = progress(guided: [.nakedPair], mixed: [.firstSteps: 5])
        var m = ready(.nakedPair, base) { $0.step.eliminations.count >= 2 }
        var app = launch(m, extra)
        openExercise(app, .nakedPair)
        m.progress.readLesson(.nakedPair)
        let e = m.draw(.nakedPair), move = e.moves[0]
        XCTAssertTrue(element(app, "cell-\(move.eliminations[0].cell)").label.contains("candidats"))
        snap("20 exercice seul")
        verify(app, "Rien à vérifier")
        snap("21 verdict rien")
        // Une bonne réponse retirée.
        let first = move.eliminations[0]
        hit(app, first.cell)
        element(app, "key-\(e.solution[first.cell])").tap()
        XCTAssertTrue(element(app, "cell-\(first.cell)").label.contains("retirés \(e.solution[first.cell])"))
        verify(app, "Il y a une erreur. Un candidat retiré est le bon chiffre de sa case.")
        snap("22 verdict erreur")
        element(app, "exerciseUndo").tap()
        XCTAssertFalse(element(app, "exerciseNote").exists, "un geste efface la réponse")
        // Un chiffre juste, mais sans rapport avec le coup.
        let free = (0..<81).first { c in
            e.practice.values[c] == 0 && CampaignJudge.judge(placements: [Placement(c, e.solution[c])], eliminations: [], moves: e.moves, candidates: e.practice.candidates, solution: e.solution).verdict == .unrelated
        }!
        place(app, free, e.solution[free], e)
        verify(app, "Juste, mais ce n'est pas le coup demandé. Cherche : Paire nue.")
        snap("23 verdict juste mais pas demandé")
        element(app, "exerciseUndo").tap()
        make(app, move, in: e, only: 1)
        verify(app, "Bon début, pas fini. Il reste des candidats à retirer.")
        snap("24 verdict pas fini")
        for r in move.eliminations.dropFirst() { hit(app, r.cell); element(app, "key-\(r.digit)").tap() }
        verify(app, "Réussi. C'est le coup demandé.")
        snap("25 verdict réussi")
        app.terminate()

        // Un deuxième coup de la même technique.
        let chapters: [Campaign.Chapter: Int] = [.firstSteps: 5, .firstNotes: 5, .groups: 5]
        let far = progress(guided: [.skyscraper], mixed: chapters)
        m = ready(.skyscraper, far) { self.otherMove($0) != nil }
        app = launch(m, extra)
        openExercise(app, .skyscraper)
        m.progress.readLesson(.skyscraper)
        let s = m.draw(.skyscraper)
        make(app, otherMove(s)!, in: s)
        verify(app, "Réussi autrement. Ton coup est juste aussi. Technique utilisée : Gratte-ciel.")
        snap("26 verdict réussi autrement")
        app.terminate()
    }

    /// La grille de fin de chapitre : quittée, reprise, aidée, finie. Le chapitre suivant s'ouvre, l'historique reste vide.
    func test45_GrilleFinale() {
        let app = launch(Mirror(progress: progress(acquired: Campaign.Chapter.firstSteps.tactics, mixed: [.firstSteps: 5])), ["-theme", "light", "-debugPrefillAllBut", "3"])
        openChapter(app, .firstSteps)
        XCTAssertEqual(element(app, "chapterNext").label, "Grille entière")
        tap(app, "chapterNext")
        XCTAssertTrue(wait(app, "gridInstruction").label.hasPrefix("Finis cette grille"))
        func empty() -> [XCUIElement] { app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'cell-' AND label CONTAINS 'vide'")).allElementsBoundByIndex }
        XCTAssertEqual(empty().count, 3)
        func aid() {
            element(app, "gridAid").tap()
            XCTAssertEqual(wait(app, "gridAidNext").label, "Voir l'explication")
            element(app, "gridAidNext").tap()
            tap(app, "gridAidApply")
            _ = wait(app, "cell-0")
        }
        aid()
        XCTAssertEqual(empty().count, 2)
        back(app)
        XCTAssertTrue(wait(app, "chapterGrid").label.contains("En cours : 79 cases sur 81"))
        tap(app, "chapterGrid")
        _ = wait(app, "gridInstruction")
        XCTAssertEqual(empty().count, 2, "reprise au même endroit")
        aid(); aid()
        XCTAssertTrue(app.staticTexts["Grille réussie"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Le chapitre 1 est fini. Le chapitre 2 est ouvert."].exists, "l'aide n'annule rien")
        tap(app, "gridNext")
        XCTAssertEqual(wait(app, "chapterName").label, "Les premières notes")
        back(app)
        XCTAssertTrue(wait(app, "chapter-firstSteps").label.hasSuffix("Fini"))
        back(app)
        XCTAssertTrue(wait(app, "streakCard").label.contains("Lance ta série"))
        let history = app.buttons["Historique"]
        reveal(app, history)
        history.tap()
        XCTAssertFalse(element(app, "historyEntry").exists)
    }

    // MARK: - Captures

    private func visit(_ mode: String, _ extra: [String]) {
        prefix = mode
        // Au milieu du parcours : chapitres 1 et 2 finis, le 3 en cours.
        let done = Campaign.Chapter.firstNotes.learned
        let p = progress(acquired: done + [.nakedTriple], lessons: [.hiddenTriple], mixed: [.firstSteps: 5, .firstNotes: 5, .groups: 2], grids: [.firstSteps, .firstNotes])
        var m = Mirror(progress: p)
        var app = launch(m, extra)
        snap("01 accueil")
        reveal(app, element(app, "campaignCard"))
        snap("01b accueil, campagne")
        tap(app, "campaignCard")
        _ = wait(app, "chapter-groups")
        snap("02 parcours")
        let master = element(app, "chapter-masterWings")
        reveal(app, master)
        snap("03 Maître")
        app.terminate()
        app = launch(m, extra)
        openChapter(app, .groups)
        snap("04 chapitre")
        app.swipeUp()
        snap("05 chapitre, fin")
        tap(app, "tactic-hiddenTriple")
        _ = wait(app, "explainBoard")
        snap("06 leçon")
        tap(app, "lessonPractice")
        let g = m.draw(.hiddenTriple)
        _ = wait(app, "exerciseInstruction")
        snap("07 exercice guidé")
        make(app, g.moves[0], in: g, only: 1)
        snap("08 candidat retiré")
        back(app)
        back(app)
        tap(app, "chapter-oneDigit")
        _ = wait(app, "chapterClosed")
        snap("09 chapitre fermé")
        app.terminate()

        // Nouveau joueur : chapitre 1, sans candidats.
        m = Mirror(progress: progress(lessons: [.hiddenSingleBox], guided: [.hiddenSingleBox]))
        app = launch(m, extra)
        openChapter(app, .firstSteps)
        snap("10 premier chapitre")
        tap(app, "tactic-hiddenSingleBox")
        tap(app, "lessonPractice")
        let e = m.draw(.hiddenSingleBox)
        _ = wait(app, "exerciseInstruction")
        hit(app, e.step.placements[0].cell)
        snap("11 exercice sans candidats")
        element(app, "exerciseAid").tap()
        XCTAssertTrue(app.alerts["Voir une aide ?"].waitForExistence(timeout: 5))
        snap("12 avant l'aide")
        app.alerts.buttons["Voir l'aide"].tap()
        snap("13 aide 1")
        element(app, "exerciseAid").tap()
        snap("14 aide 2")
        element(app, "exerciseAid").tap()
        snap("15 aide 3")
        app.terminate()

        // Mélangé, et aide d'un exercice à candidats.
        m = Mirror(progress: progress(acquired: Campaign.Chapter.oneDigit.learned, mixed: [.firstSteps: 5, .firstNotes: 5, .groups: 5, .oneDigit: 4], grids: [.firstSteps, .firstNotes, .groups]))
        app = launch(m, extra)
        openChapter(app, .oneDigit)
        tap(app, "chapterNext")
        let x = m.mixed(.oneDigit)
        _ = wait(app, "exerciseInstruction")
        snap("16 mélangé")
        make(app, x.moves[0], in: x)
        verify(app, "Réussi. La technique était")
        snap("17 mélangé réussi")
        tap(app, "exerciseNext")
        _ = wait(app, "gridInstruction")
        snap("18 grille entière")
        app.terminate()

        verdicts(extra)

        m = Mirror(progress: progress(guided: [.xyWing], mixed: [.firstSteps: 5, .firstNotes: 5, .groups: 5, .oneDigit: 5]))
        app = launch(m, extra)
        openExercise(app, .xyWing)
        element(app, "exerciseAid").tap()
        app.alerts.buttons["Voir l'aide"].tap()
        snap("27 aide 1 avec candidats")
        element(app, "exerciseAid").tap()
        snap("28 aide 2 avec candidats")
        element(app, "exerciseAid").tap()
        snap("29 aide 3 avec candidats")
        app.terminate()

        app = launch(Mirror(progress: progress(acquired: Campaign.Chapter.firstSteps.tactics, mixed: [.firstSteps: 5])), extra + ["-debugPrefillAllBut", "1"])
        openChapter(app, .firstSteps)
        tap(app, "chapterNext")
        _ = wait(app, "gridInstruction")
        element(app, "gridAid").tap()
        _ = wait(app, "gridAidNext")
        snap("30 grille, aide")
        element(app, "gridAidNext").tap()
        snap("31 grille, explication")
        tap(app, "gridAidApply")
        snap("32 grille réussie")
        app.terminate()
        prefix = ""
    }

    func test50_CapturesClair() { visit("clair", ["-theme", "light"]) }
    func test51_CapturesSombre() { visit("sombre", ["-theme", "dark"]) }
    func test52_CapturesGrandTexte() { visit("grand texte", ["-theme", "light", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"]) }

    /// Les mots les plus longs, dans les quatre autres langues.
    func test56_Langues() {
        for code in ["en", "nl", "pt-PT", "zh-Hans"] {
            prefix = code
            var m = Mirror(progress: progress(lessons: [.hiddenSingleLine], guided: [.hiddenSingleLine], mixed: [.firstSteps: 5]))
            let app = launch(m, ["-theme", "light"], language: code)
            snap("01 accueil")
            tap(app, "campaignCard")
            _ = wait(app, "chapter-groups")
            snap("02 parcours")
            tap(app, "chapter-firstSteps")
            _ = wait(app, "chapterName")
            snap("03 chapitre")
            tap(app, "chapterNext")
            _ = wait(app, "explainBoard")
            back(app)
            tap(app, "tactic-hiddenSingleLine")
            tap(app, "lessonPractice")
            _ = m.draw(.hiddenSingleLine)
            _ = wait(app, "exerciseInstruction")
            element(app, "exerciseAid").tap()
            XCTAssertTrue(app.alerts.buttons.element(boundBy: 1).waitForExistence(timeout: 5))
            snap("04 avant l'aide")
            app.alerts.buttons.allElementsBoundByIndex.last!.tap()
            element(app, "exerciseVerify").tap()
            snap("05 exercice")
            back(app)
            back(app)
            tap(app, "chapter-firstNotes")
            tap(app, "tactic-pointing")
            tap(app, "lessonPractice")
            _ = wait(app, "exerciseInstruction")
            element(app, "exerciseVerify").tap()
            XCTAssertEqual(element(app, "exerciseUndo").label, ["en": "Undo", "nl": "Herstel", "pt-PT": "Desfazer", "zh-Hans": "撤销"][code])
            snap("06 exercice à candidats")
            back(app)
            tap(app, "chapterGrid")
            _ = wait(app, "gridInstruction")
            snap("07 grille")
            app.terminate()
        }
    }

    /// iPad couché : grille à gauche, consigne et touches à droite.
    func test55_IPadPaysage() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad)
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        prefix = "paysage"
        var m = Mirror(progress: progress(guided: [.xWing], mixed: [.firstSteps: 5, .firstNotes: 5, .groups: 5], grids: []))
        let app = launch(m)
        snap("01 accueil")
        openChapter(app, .oneDigit)
        snap("02 chapitre")
        tap(app, "tactic-xWing")
        tap(app, "lessonPractice")
        m.progress.readLesson(.xWing)
        let e = m.draw(.xWing)
        _ = wait(app, "exerciseInstruction")
        element(app, "exerciseAid").tap()
        app.alerts.buttons["Voir l'aide"].tap()
        snap("03 aide")
        make(app, e.moves[0], in: e)
        snap("04 coup fait")
        verify(app, "Réussi")
        snap("05 réussi")
        back(app)
        tap(app, "chapterGrid")
        _ = wait(app, "gridInstruction")
        snap("06 grille")
    }

    /// Un exercice d'une technique par chapitre, dont le coup est fait pour de vrai. Maître : la première aide montre la zone.
    func test53_UnParChapitre() { tour([.nakedSingle, .lockedPair, .almostLockedPair, .emptyRectangle, .wWing, .bugPlusOne, .simpleColoring, .alsXZ, .aic]) }
    func test54_UnParChapitreMaitre() { tour([.erip, .digitTemplates, .krakenFish, .uniqueLoop, .gurthSymmetry, .sueDeCoq, .exocet, .forcingNet]) }

    private func tour(_ chosen: [Tactic]) {
        prefix = "tour"
        var m = Mirror(progress: progress(mixed: Dictionary(uniqueKeysWithValues: Campaign.main.map { ($0, 5) })))
        let app = launch(m)
        tap(app, "campaignCard")
        for t in chosen {
            let c = Campaign.chapter(of: t)!
            let row = element(app, "chapter-\(c.rawValue)")
            for _ in 0..<8 where !(row.exists && row.isHittable) { app.swipeDown() }
            tap(app, "chapter-\(c.rawValue)")
            tap(app, "tactic-\(t.rawValue)")
            tap(app, "lessonPractice")
            m.progress.readLesson(t)
            let e = m.draw(t)
            _ = wait(app, "exerciseInstruction")
            if c.isMaster {
                element(app, "exerciseAid").tap()
                app.alerts.buttons["Voir l'aide"].tap()
            }
            snap("\(c.rawValue) \(t.rawValue) 1")
            make(app, e.moves[0], in: e)
            verify(app, "Réussi")
            snap("\(c.rawValue) \(t.rawValue) 2")
            if !c.isMaster { m.progress.finish(e, aided: false) }
            back(app)
            back(app)
        }
    }
}

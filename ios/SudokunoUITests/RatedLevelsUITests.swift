import XCTest

/// Niveaux notés : la note sur l'accueil, dans la partie, à la fin, dans l'historique et sur une grille reçue ; une ancienne
/// partie garde son niveau. En clair, en sombre, et en grande taille de texte (`SUDOKUNO_SHOTS` pour regarder les captures).
@MainActor
final class RatedLevelsUITests: XCTestCase {
    /// Grille de la banque, notée 3,8 (`tools/puzzle-bank-corpus.txt`), puis la même avec une note fausse de Facile.
    private let bank = "SKN1-B-HB21-6416-6826-84D8-KCN4-0A4R-6G82-H60V-MAN4-2167-F"
    private let oldCode = "SKN1-M-0000-0003-NQK8-NE"

    override func setUp() async throws { continueAfterFailure = false }

    private func launch(_ extra: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-debugReset", "YES", "-debugNoGameCenter", "YES", "-appLanguage", "fr"] + extra
        app.launch()
        return app
    }

    private func snap(_ name: String) {
        Thread.sleep(forTimeInterval: 0.8) // fin des animations
        let shot = XCUIScreen.main.screenshot()
        let a = XCTAttachment(screenshot: shot)
        a.name = name
        a.lifetime = .keepAlways
        add(a)
        if let dir = ProcessInfo.processInfo.environment["SUDOKUNO_SHOTS"] {
            try? shot.pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent(name + ".png"))
        }
    }

    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    /// Ouvre un lien comme une autre app : `XCUIApplication.open` relance l'app, et `-debugReset` efface alors les parties.
    private func open(_ url: String) {
        XCUIDevice.shared.system.open(URL(string: url)!)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let allow = springboard.buttons.matching(NSPredicate(format: "label IN %@", ["Ouvrir", "Open"])).firstMatch
        if allow.waitForExistence(timeout: 3) { allow.tap() }
    }

    private func reveal(_ app: XCUIApplication, _ e: XCUIElement) {
        for _ in 0..<12 where !(e.exists && e.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(e.isHittable)
    }

    /// Un indice entier : la grille n'a plus qu'une case vide.
    private func finish(_ app: XCUIApplication) {
        element(app, "hintButton").tap()
        for _ in 0..<2 {
            XCTAssertTrue(element(app, "hintNext").waitForExistence(timeout: 5))
            element(app, "hintNext").tap()
        }
        XCTAssertTrue(element(app, "completionTitle").waitForExistence(timeout: 10))
    }

    private func visit(_ mode: String, _ extra: [String]) {
        var app = launch(extra + ["-debugPrefillAllBut", "1"])
        XCTAssertTrue(element(app, "dailyPlay").waitForExistence(timeout: 15))
        snap("\(mode) 01 accueil")
        let help = element(app, "ratingHelp")
        reveal(app, help)
        help.tap()
        let alert = app.alerts["La note"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(alert.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'La technique la plus dure'")).firstMatch.exists)
        snap("\(mode) 02 explication de la note")
        alert.buttons["OK"].tap()
        let hard = element(app, "level-D")
        reveal(app, hard)
        XCTAssertTrue(element(app, "level-F").label.contains("Sans notes"))
        XCTAssertTrue(element(app, "level-M").label.contains("sans notes"))
        snap("\(mode) 03 niveaux")
        hard.tap()

        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 60))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Difficile 3,'")).firstMatch.exists, "note en tête de partie")
        snap("\(mode) 04 partie")
        finish(app)
        let rating = element(app, "gridRating")
        XCTAssertTrue(rating.label.hasPrefix("Note de la grille : Difficile 3,"), rating.label)
        XCTAssertTrue(element(app, "completionScore").waitForExistence(timeout: 30))
        snap("\(mode) 05 fin de partie")
        let home = element(app, "completionHome")
        reveal(app, home)
        home.tap()

        // Ancien code Moyen : il garde son niveau ; seul le détail dit où il se placerait aujourd'hui.
        open("sudokuno://p/\(oldCode)")
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 60))
        XCTAssertTrue(app.staticTexts["Grille partagée · Moyen"].exists)
        finish(app)
        XCTAssertFalse(element(app, "gridRating").exists, "pas de note à la fin d'une ancienne grille")
        reveal(app, home)
        home.tap()
        let history = app.buttons["Historique"]
        reveal(app, history)
        history.tap()
        let old = app.buttons.matching(NSPredicate(format: "identifier == 'historyEntry' AND label BEGINSWITH 'Grille partagée · Moyen, '")).firstMatch
        XCTAssertTrue(old.waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'nouveaux niveaux'")).firstMatch.exists)
        snap("\(mode) 06 historique")
        old.tap()
        let today = element(app, "playbackNewLevel")
        XCTAssertTrue(today.waitForExistence(timeout: 30))
        XCTAssertTrue(today.label.hasPrefix("Avec les nouveaux niveaux : Difficile 3,"), today.label)
        reveal(app, today)
        snap("\(mode) 07 détail d'une ancienne partie")
        app.navigationBars.buttons.firstMatch.tap()
        // En grand texte, la deuxième ligne est sous l'écran.
        let new = app.buttons.matching(NSPredicate(format: "identifier == 'historyEntry' AND label BEGINSWITH 'Difficile 3,'")).firstMatch
        reveal(app, new)
        new.tap()
        reveal(app, element(app, "gridRating"))
        XCTAssertFalse(today.exists)
        snap("\(mode) 08 détail d'une nouvelle partie")
        app.terminate()

        // Lien B reçu, puis le même code saisi, et une grille du bac à sable.
        app = launch(extra + ["-creatorDraft", "1...3...8.8..67....2.5...4....3896..3.......7..6742....6...5.1....81..7.5...7...9"])
        XCTAssertTrue(element(app, "dailyPlay").waitForExistence(timeout: 15))
        open("sudokuno://p/\(bank)?t=402&h=1")
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 60))
        XCTAssertTrue(app.staticTexts["Défi · Difficile 3,8"].exists)
        snap("\(mode) 09 lien B reçu")
        app.buttons["Plus d'options"].tap()
        XCTAssertTrue(app.buttons["Abandonner la partie"].waitForExistence(timeout: 5))
        snap("\(mode) 10 menu de partie")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Copier le code'")).firstMatch.tap()
        XCTAssertTrue(app.alerts["Code copié"].waitForExistence(timeout: 5))
        snap("\(mode) 11 code copié")
        app.alerts.buttons["OK"].tap()
        element(app, "closeGame").tap()

        let share = app.buttons["Grille partagée"]
        reveal(app, share)
        share.tap()
        let field = element(app, "codeField")
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(bank)
        let level = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Difficile 3,8'")).firstMatch
        _ = level.waitForExistence(timeout: 10)
        reveal(app, level)
        snap("\(mode) 12 code saisi")
        app.navigationBars.buttons.firstMatch.tap()

        let grids = app.buttons["Mes grilles"]
        reveal(app, grids)
        grids.tap()
        app.buttons["Reçues"].tap()
        XCTAssertTrue(app.staticTexts["Grille partagée · Difficile 3,8"].waitForExistence(timeout: 5))
        snap("\(mode) 13 Mes grilles")
        app.navigationBars.buttons.firstMatch.tap()
        let sandbox = app.buttons["Bac à sable"]
        reveal(app, sandbox)
        sandbox.tap()
        let rated = element(app, "gridRating")
        XCTAssertTrue(rated.waitForExistence(timeout: 30))
        XCTAssertEqual(rated.label, "Note de la grille : Difficile 3,4")
        reveal(app, rated)
        let middle = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85))
        middle.press(forDuration: 0.1, thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55)))
        snap("\(mode) 14 bac à sable")
        app.terminate()
    }

    func test30_NoteEnClair() { visit("clair", ["-theme", "light"]) }
    func test31_NoteEnSombre() { visit("sombre", ["-theme", "dark"]) }
    func test32_NoteEnGrandTexte() {
        visit("grand texte", ["-theme", "light", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXL"])
    }

    /// Code B abîmé : message, rien ne s'ouvre. Note fausse : la grille s'ouvre comme une grille créée, avec sa vraie note.
    func test33_CodesBFaux() {
        let app = launch(["-theme", "light"])
        XCTAssertTrue(element(app, "dailyPlay").waitForExistence(timeout: 15))
        open("sudokuno://p/\(bank.dropLast())G")
        XCTAssertTrue(app.alerts["Lien impossible à ouvrir"].waitForExistence(timeout: 10))
        app.alerts.buttons["OK"].tap()
        // Ligne « code » du corpus : même grille qu'une Facile, note 2,5 écrite à la place.
        open("sudokuno://p/SKN1-B-JF0A-D4Q2-4EJB-50F4-KG8A-ME9T-K2RK-N0SH-3A4W-7C5V-JA4R-0S69")
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Grille créée · Facile 1,'")).firstMatch.waitForExistence(timeout: 60))
    }
}

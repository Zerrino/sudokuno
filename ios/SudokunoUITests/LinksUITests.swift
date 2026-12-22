import XCTest

/// Liens de partage, « Grille partagée », bac à sable, indices en mode validation (audit 12/2026).
@MainActor
final class LinksUITests: XCTestCase {
    private let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    private let m = "SKN1-M-0000-0003-NQK8-NE"
    private let d = "SKN1-D-0000-0003-NQK8-NN"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    private func launch(language: String = "fr", extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-debugReset", "YES", "-debugNoGameCenter", "YES", "-theme", "light", "-appLanguage", language] + extra
        app.launch()
        return app
    }

    private func snap(_ name: String) {
        let shot = XCUIScreen.main.screenshot()
        let a = XCTAttachment(screenshot: shot)
        a.name = name
        a.lifetime = .keepAlways
        add(a)
        // Vérification à la main : `TEST_RUNNER_SUDOKUNO_SHOTS=<dossier> xcodebuild … test` y copie aussi chaque capture.
        if let dir = ProcessInfo.processInfo.environment["SUDOKUNO_SHOTS"] {
            try? shot.pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent(name + ".png"))
        }
    }

    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id].firstMatch
    }

    private func text(_ app: XCUIApplication, beginning prefix: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", prefix)).firstMatch
    }

    private func filledCount(_ app: XCUIApplication) -> Int {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND NOT (label CONTAINS %@)", "cell-", "vide")).count
    }

    /// Ouvre une URL comme une autre app, et accepte « Ouvrir dans « Sudokuno » ? » si iOS le demande.
    private func open(_ url: String) {
        XCUIDevice.shared.system.open(URL(string: url)!)
        for label in ["Ouvrir", "Open"] {
            let b = springboard.buttons[label]
            if b.waitForExistence(timeout: 3) { b.tap(); return }
        }
    }

    private func day(_ offset: Int) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyyMMdd"
        return f.string(from: Date().addingTimeInterval(TimeInterval(offset) * 86_400))
    }

    /// Ancien lien `sudokuno://`, même grille avec un autre défi, grille du jour avec défi, liens invalides.
    func test20_LiensRecus() {
        let app = launch()
        XCTAssertTrue(element(app, "dailyPlay").waitForExistence(timeout: 15))

        open("sudokuno://p/\(m)?t=300&h=0")
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        XCTAssertTrue(text(app, beginning: "Battre 5:00").waitForExistence(timeout: 5), "défi du lien")
        // Deux chiffres posés (le premier chiffre disponible : juste ou faux).
        for _ in 0..<2 {
            let cell = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "cell-", "vide")).firstMatch
            cell.tap()
            (1...9).map { element(app, "key-\($0)") }.first(where: \.isEnabled)!.tap()
        }
        let filled = filledCount(app)
        let mistakes = element(app, "mistakes").label
        snap("l01 Ancien lien sudokuno, partie jouée")

        // Même grille, autre défi : la partie continue (cases, erreurs), le défi change.
        open("sudokuno://p/\(m)?t=999&h=3")
        XCTAssertTrue(text(app, beginning: "Battre 16:39").waitForExistence(timeout: 30), "le nouveau défi remplace l'ancien")
        XCTAssertEqual(filledCount(app), filled, "les cases restent")
        XCTAssertEqual(element(app, "mistakes").label, mistakes, "les erreurs restent")
        snap("l02 Même grille, autre défi : cases gardées")

        // Grille du jour avec défi.
        open("sudokuno://p/SKN1-J-\(day(0))?t=402&h=1")
        XCTAssertTrue(text(app, beginning: "Du jour").waitForExistence(timeout: 60), "grille du jour")
        XCTAssertTrue(text(app, beginning: "Battre 6:42").waitForExistence(timeout: 5), "défi du jour affiché")
        snap("l03 Lien du jour avec défi")

        // Lien coupé pendant une partie : message, la partie reste ouverte.
        open("sudokuno://p/SKN1-D-0000-0003-NQK8-?t=402&h=1")
        XCTAssertTrue(app.alerts["Lien impossible à ouvrir"].waitForExistence(timeout: 10))
        snap("l04 Lien coupé : message")
        app.alerts.buttons["OK"].tap()
        XCTAssertTrue(element(app, "cell-0").exists)
        element(app, "closeGame").tap()

        // Grille du jour à venir, sur l'accueil.
        open("sudokuno://p/SKN1-J-\(day(2))")
        let alert = app.alerts["Lien impossible à ouvrir"]
        XCTAssertTrue(alert.waitForExistence(timeout: 10))
        XCTAssertTrue(alert.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "pas encore disponible")).firstMatch.exists)
        snap("l05 Grille du jour à venir : message")
        alert.buttons["OK"].tap()
    }

    /// Message reçu (nouveau lien https) collé dans « Grille partagée » : clavier fermé, bouton touchable ; Retour valide.
    func test21_GrillePartageeCollage() {
        let messages = [
            ("fr", "Relever le défi", "Sudokuno · Difficile\n⏱ 6:42 · 💡 1 indice\nÀ toi de battre mon temps ! Code : \(d)\nhttps://sudokuno.app/p/?c=\(d)&t=402&h=1"),
            ("zh-Hans", "接受挑战", "Sudokuno · 困难\n⏱ 6:42 · 💡 1 次提示\n你能打破我的纪录吗？代码：\(d)\nhttps://sudokuno.app/p/?c=\(d)&t=402&h=1"),
            ("en", "Take the challenge", "Sudokuno · Hard\n⏱ 6:42 · 💡 1 hint\nCan you beat my time? Code: \(d)\nhttps://sudokuno.app/p/?c=\(d)&t=402&h=1"),
            ("nl", "Uitdaging aangaan", "Sudokuno · Moeilijk\n⏱ 6:42 · 💡 1 hint\nKun jij mijn tijd verslaan? Code: \(d)\nhttps://sudokuno.app/p/?c=\(d)&t=402&h=1"),
            ("pt-PT", "Aceitar o desafio", "Sudokuno · Difícil\n⏱ 6:42 · 💡 1 dica\nConsegues bater o meu tempo? Código: \(d)\nhttps://sudokuno.app/p/?c=\(d)&t=402&h=1"),
        ]
        for (lang, play, message) in messages {
            UIPasteboard.general.string = message
            let app = launch(language: lang)
            XCTAssertTrue(element(app, "dailyPlay").waitForExistence(timeout: 15))
            let share = app.buttons.matching(NSPredicate(format: "label IN %@", ["Grille partagée", "Shared puzzle", "Gedeelde puzzel", "Grelha partilhada", "分享的谜题"])).firstMatch
            if !share.isHittable { app.swipeUp() }
            share.tap()
            XCTAssertTrue(element(app, "codeField").waitForExistence(timeout: 5))
            let paste = app.buttons.matching(NSPredicate(format: "label IN %@", ["Coller", "Paste", "Plakken", "Colar", "粘贴"])).firstMatch
            XCTAssertTrue(paste.waitForExistence(timeout: 5))
            paste.tap()
            let allow = springboard.buttons.matching(NSPredicate(format: "label IN %@", ["Autoriser le collage", "Allow Paste"])).firstMatch
            let asked = allow.waitForExistence(timeout: 2)
            print("PASTE-PROMPT grille-partagee \(lang)=\(asked)")
            if asked { allow.tap() }
            let button = element(app, "playSharedCode")
            XCTAssertTrue(button.waitForExistence(timeout: 5), "code reconnu (\(lang))")
            XCTAssertTrue(app.buttons[play].exists, "défi reconnu (\(lang))")
            let keyboardGone = NSPredicate(format: "count == 0")
            expectation(for: keyboardGone, evaluatedWith: app.keyboards)
            waitForExpectations(timeout: 5)
            XCTAssertTrue(button.isHittable, "« \(play) » touchable après collage (\(lang))")
            snap("l1\(messages.firstIndex { $0.0 == lang }!) Grille partagée après collage (\(lang))")
            app.terminate()
        }

        // Code tapé puis touche Retour : la partie s'ouvre.
        let app = launch()
        app.buttons["Grille partagée"].tap()
        let field = element(app, "codeField")
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(d.lowercased() + "\n")
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30), "Retour lance la partie")
        snap("l16 Code tapé, Retour")
    }

    /// Bac à sable : un code du jour à venir est refusé, comme dans les liens (import par le bouton Coller du système).
    func test22_BacASableRefuseUnJourFutur() {
        UIPasteboard.general.string = "SKN1-J-\(day(2))"
        let app = launch()
        app.swipeUp()
        app.buttons["Bac à sable"].tap()
        let paste = element(app, "sandboxImport")
        XCTAssertTrue(paste.waitForExistence(timeout: 5))
        snap("l20 Bac à sable, bouton Coller")
        paste.tap()
        let allow = springboard.buttons.matching(NSPredicate(format: "label IN %@", ["Autoriser le collage", "Allow Paste"])).firstMatch
        XCTAssertFalse(allow.waitForExistence(timeout: 2), "PasteButton : iOS ne demande pas l'autorisation")
        let alert = app.alerts["Rien à importer"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(alert.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "pas encore disponible")).firstMatch.exists)
        snap("l21 Bac à sable : jour futur refusé")
        alert.buttons["OK"].tap()

        // Un code valide s'importe.
        UIPasteboard.general.string = "Code : \(d)"
        paste.tap()
        XCTAssertFalse(allow.waitForExistence(timeout: 2))
        XCTAssertTrue(element(app, "validPuzzle").waitForExistence(timeout: 30), "code valide importé")
        snap("l22 Bac à sable : code importé")
    }

    /// Point 17 : pas d'indice en Légende ; le bouton reste en Diabolique et en Facile avec « Mode difficile ».
    func test23_IndicesEtLegende() {
        var app = launch()
        app.swipeUp()
        element(app, "level-L").tap()
        let escargot = element(app, "legend-escargot")
        XCTAssertTrue(escargot.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Les indices ne sont pas proposés au niveau Légende")).firstMatch.exists)
        escargot.tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 60))
        XCTAssertFalse(element(app, "hintButton").exists, "Légende : pas de bouton Indice")
        let cell = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "cell-", "vide")).firstMatch
        cell.tap()
        app.typeKey("h", modifierFlags: [])
        XCTAssertFalse(element(app, "hintNext").waitForExistence(timeout: 2), "H sans effet")
        snap("l30 Légende sans indice")
        app.terminate()

        app = launch()
        let z = element(app, "level-X") // Diabolique (`Level.servicesLetter`)
        XCTAssertTrue(z.waitForExistence(timeout: 10))
        if !z.isHittable { app.swipeUp() }
        z.tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 60))
        XCTAssertTrue(element(app, "strictMode").exists)
        XCTAssertTrue(element(app, "hintButton").exists, "Diabolique : bouton Indice")
        snap("l31 Diabolique avec indice")
        app.terminate()

        app = launch(extra: ["-hardMode", "YES"])
        element(app, "level-F").tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        XCTAssertTrue(element(app, "strictMode").exists)
        XCTAssertTrue(element(app, "hintButton").exists, "Facile en mode difficile : bouton Indice")
        snap("l32 Facile mode difficile avec indice")
        element(app, "closeGame").tap()

        app.buttons["Réglages"].firstMatch.tap()
        let sentence = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Les indices ne sont pas proposés au niveau Légende")).firstMatch
        for _ in 0..<4 where !sentence.exists { app.swipeUp() }
        XCTAssertTrue(sentence.waitForExistence(timeout: 5))
        snap("l33 Réglages : indices et Légende")
    }
}

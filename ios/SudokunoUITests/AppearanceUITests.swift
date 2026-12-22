import XCTest

/// Réglages › Apparence : thème, style, police, jeu de symboles, puis un chiffre joué avec des symboles.
@MainActor
final class AppearanceUITests: XCTestCase {

    override func setUp() async throws {
        continueAfterFailure = false
    }

    private func snap(_ name: String) {
        let shot = XCUIScreen.main.screenshot()
        let a = XCTAttachment(screenshot: shot)
        a.name = name
        a.lifetime = .keepAlways
        add(a)
        if let dir = ProcessInfo.processInfo.environment["SUDOKUNO_SHOTS"] {
            try? shot.pngRepresentation.write(to: URL(fileURLWithPath: dir).appendingPathComponent(name + ".png"))
        }
    }

    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id].firstMatch
    }

    private func back(_ app: XCUIApplication) {
        app.navigationBars.buttons.element(boundBy: 0).tap()
    }

    func test17_Apparence() {
        let app = XCUIApplication()
        app.launchArguments = ["-debugReset", "YES", "-debugNoGameCenter", "YES", "-theme", "light", "-appLanguage", "fr"]
        app.launch()

        app.buttons["Réglages"].firstMatch.tap()
        let link = element(app, "appearanceLink")
        XCTAssertTrue(link.waitForExistence(timeout: 5), "Réglages › Apparence doit être visible")
        snap("A1 Réglages, section Apparence")
        link.tap()
        XCTAssertTrue(element(app, "appearancePreview").waitForExistence(timeout: 5))
        snap("A2 Apparence (Indigo, Classique, Chiffres)")

        // Thème : s'applique tout de suite, sans quitter l'écran.
        element(app, "theme-ocean").tap()
        XCTAssertTrue(element(app, "appearancePreview").exists, "Changer de thème ne doit pas fermer l'écran")
        XCTAssertTrue(element(app, "theme-ocean").isSelected)
        snap("A3 Thème Océan")
        element(app, "theme-rose").tap()
        snap("A4 Thème Rose")

        // Style de grille et police.
        let soft = app.buttons["Doux"]
        for _ in 0..<4 where !(soft.exists && soft.isHittable) { app.swipeUp(velocity: .slow) }
        soft.tap()
        app.buttons["Sérif"].tap()
        snap("A5 Style doux, police sérif (réglages)")
        app.swipeDown()
        app.swipeDown()
        snap("A5b Style doux, police sérif (aperçu)")

        // Jeu de symboles.
        let fruits = element(app, "symbols-fruits")
        for _ in 0..<6 where !(fruits.exists && fruits.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(fruits.waitForExistence(timeout: 5))
        fruits.tap()
        XCTAssertTrue(fruits.isSelected)
        let footer = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@",
                                                          "Les indices et les explications parlent toujours en chiffres")).firstMatch
        for _ in 0..<3 where !footer.exists { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(footer.exists, "La phrase sur les chiffres doit être visible dans Apparence")
        XCTAssertTrue(element(app, "cornerDigitToggle").isEnabled)
        snap("A6 Symboles (liste)")
        for _ in 0..<4 { app.swipeDown() }
        snap("A6b Symboles Fruits (aperçu)")

        // Retour à l'accueil, partie Facile avec les fruits.
        back(app)
        back(app)
        element(app, "level-F").tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30), "La grille doit s'afficher")
        snap("A7 Partie avec fruits, thème Rose, style doux")
        XCTAssertEqual(element(app, "key-1").label, "1", "VoiceOver lit le chiffre sur le pavé")
        let empty = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "cell-", "vide"))
            .allElementsBoundByIndex
        let cell = empty[0]
        let id = cell.identifier
        cell.tap()
        let key = (1...9).map { element(app, "key-\($0)") }.first(where: \.isEnabled)!
        let digit = key.identifier.replacingOccurrences(of: "key-", with: "")
        key.tap()
        let label = element(app, id).label
        XCTAssertTrue(label.hasSuffix(", \(digit)") || label.contains(", \(digit),"), "VoiceOver lit toujours le chiffre : \(label)")
        snap("A8 Un fruit joué")

        // Mode notes : le pavé repasse en chiffres.
        element(app, "notesButton").tap()
        snap("A9 Mode notes (chiffres)")
        element(app, "notesButton").tap()
        element(app, "closeGame").tap()

        // Licences : texte MIT consultable.
        app.buttons["Réglages"].firstMatch.tap()
        let licenses = element(app, "licensesLink")
        for _ in 0..<6 where !licenses.isHittable { app.swipeUp() }
        licenses.tap()
        XCTAssertTrue(element(app, "fluentLicense").waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, "fluentLicense").label.contains("Copyright (c) Microsoft Corporation."))
        snap("A10 Licences")
    }

    /// 9 dessins PNG transparents écrits par le test, importés par l'app via `-debugImportSymbols` (Debug seulement).
    private func writeTestImages() throws -> String {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("sudokuno-ui-symbols-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let names = ["star.fill", "heart.fill", "leaf.fill", "bolt.fill", "moon.fill", "sun.max.fill", "cloud.fill", "flame.fill", "drop.fill"]
        let colors: [UIColor] = [.systemYellow, .systemPink, .systemGreen, .systemOrange, .systemIndigo, .systemRed, .systemTeal, .systemBrown, .systemBlue]
        for (k, name) in names.enumerated() {
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            format.opaque = false
            let data = UIGraphicsImageRenderer(size: CGSize(width: 400, height: 300), format: format).pngData { _ in
                let symbol = UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: 220, weight: .bold))!
                    .withTintColor(colors[k], renderingMode: .alwaysOriginal)
                let s = symbol.size
                symbol.draw(in: CGRect(x: (400 - s.width) / 2, y: (300 - s.height) / 2, width: s.width, height: s.height))
            }
            try data.write(to: dir.appendingPathComponent("\(k + 1).png"))
        }
        return dir.path
    }

    func test18_SymbolesPersonnelsNotesEtCouleurs() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-debugReset", "YES", "-debugNoGameCenter", "YES", "-theme", "light", "-appLanguage", "fr",
                               "-debugImportSymbols", try writeTestImages(), "-debugImportSymbolsName", "Dessins du test"]
        app.launch()

        app.buttons["Réglages"].firstMatch.tap()
        element(app, "appearanceLink").tap()
        XCTAssertTrue(element(app, "appearancePreview").waitForExistence(timeout: 5))
        snap("B1 Set personnel choisi (aperçu)")

        // Le set personnel est listé, complet et choisi ; ses notes sont en symboles par défaut.
        let row = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "symbols-custom:")).firstMatch
        for _ in 0..<6 where !(row.exists && row.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(row.exists)
        XCTAssertTrue(row.isSelected, "le set importé est choisi")
        let notesToggle = element(app, "noteSymbolsToggle")
        for _ in 0..<3 where !notesToggle.isHittable { app.swipeUp(velocity: .slow) }
        XCTAssertEqual(notesToggle.value as? String, "1", "Notes en symboles : activé d'office pour un set personnel")
        snap("B2 Symboles : set personnel et notes en symboles")

        // Écran « Mes symboles ».
        element(app, "customSymbolsLink").tap()
        XCTAssertTrue(element(app, "customSet-Dessins du test").waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Complet"].exists)
        snap("B3 Mes symboles")
        element(app, "customSet-Dessins du test").tap()
        XCTAssertTrue(element(app, "slot-9").waitForExistence(timeout: 5))
        snap("B4 Un set personnel")
        back(app)
        back(app)

        // Couleurs des chiffres : palette daltonisme.
        let colorsLink = element(app, "digitColorsLink")
        for _ in 0..<4 where !(colorsLink.exists && colorsLink.isHittable) { app.swipeUp(velocity: .slow) }
        colorsLink.tap()
        let toggle = element(app, "digitColorsToggle")
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        XCTAssertEqual(toggle.value as? String, "0", "désactivé par défaut")
        element(app, "palette-okabeIto").tap()
        XCTAssertEqual(toggle.value as? String, "1")
        XCTAssertFalse(element(app, "digitColorWarning-1").exists, "palette prête : aucun avertissement")
        snap("B5 Couleurs des chiffres")
        back(app)
        back(app)
        back(app)

        // Partie : un chiffre joué et des notes en mini-symboles.
        element(app, "level-F").tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        let empty = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "cell-", "vide"))
            .allElementsBoundByIndex
        let (first, second) = (empty[0], empty[1])
        let (firstID, secondID) = (first.identifier, second.identifier)
        first.tap()
        let key = (1...9).map { element(app, "key-\($0)") }.first(where: \.isEnabled)!
        let digit = key.identifier.replacingOccurrences(of: "key-", with: "")
        key.tap()
        let label = element(app, firstID).label
        XCTAssertTrue(label.hasSuffix(", \(digit)") || label.contains(", \(digit),"), "VoiceOver lit le chiffre : \(label)")
        element(app, secondID).tap()
        element(app, "notesButton").tap()
        snap("B6 Pavé en mode notes (symboles)")
        for d in [1, 5, 9] { element(app, "key-\(d)").tap() }
        XCTAssertTrue(element(app, secondID).label.contains("notes 1 5 9"), "VoiceOver lit les notes en chiffres : \(element(app, secondID).label)")
        element(app, "notesButton").tap()
        snap("B7 Partie : set personnel, couleurs, notes en symboles")
    }
}

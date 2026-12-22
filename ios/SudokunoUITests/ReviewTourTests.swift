import XCTest

/// Visite de toute l'app, en anglais, pour la vidéo jointe à la vérification App Store (installation neuve).
/// Ignoré sauf si REVIEW_TOUR est défini. Enregistrer l'écran pendant le test :
///   xcrun simctl uninstall <udid> com.alexafer.sudokuno
///   xcrun simctl io <udid> recordVideo tour.mp4 &   (puis Ctrl-C à la fin)
///   TEST_RUNNER_REVIEW_TOUR=1 xcodebuild test … -only-testing:SudokunoUITests/ReviewTourTests
@MainActor
final class ReviewTourTests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() async throws {
        continueAfterFailure = true
        guard ProcessInfo.processInfo.environment["REVIEW_TOUR"] != nil else {
            throw XCTSkip("Vidéo de vérification : définir TEST_RUNNER_REVIEW_TOUR")
        }
        XCUIDevice.shared.orientation = .portrait
    }

    private func pause(_ seconds: Double = 1.6) { Thread.sleep(forTimeInterval: seconds) }

    private func el(_ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    private func back() {
        app.navigationBars.buttons.element(boundBy: 0).tap()
        pause(1)
    }

    private func scrollTo(_ element: XCUIElement, maxSwipes: Int = 8) {
        for _ in 0..<maxSwipes where !element.isHittable { app.swipeUp(velocity: .slow) }
    }

    private func firstEmptyCell() -> XCUIElement? {
        (0..<81).lazy.map { self.el("cell-\($0)") }.first { $0.label.contains("empty") }
    }

    func testReviewTour() {
        app = XCUIApplication()
        app.launchArguments = ["-appLanguage", "en", "-theme", "light", "-debugNoGameCenter", "YES"]
        app.launch()
        XCTAssertTrue(el("dailyPlay").waitForExistence(timeout: 15))
        pause(3)

        // Accueil : tout est visible en faisant défiler.
        app.swipeUp(velocity: .slow); pause()
        app.swipeUp(velocity: .slow); pause()
        app.swipeDown(velocity: .fast); app.swipeDown(velocity: .fast); pause(1)

        // Sudoku du jour : notes, chiffre, indice en trois étapes, menu « … ».
        el("dailyPlay").tap()
        XCTAssertTrue(el("cell-0").waitForExistence(timeout: 60))
        pause(2)
        if let cell = firstEmptyCell() { cell.tap(); pause(1) }
        el("notesButton").tap(); pause(0.8)
        el("key-1").tap(); el("key-2").tap(); pause(1.2)
        el("notesButton").tap(); pause(0.8)
        el("hintButton").tap(); pause(2)
        if el("hintNext").waitForExistence(timeout: 5) { el("hintNext").tap(); pause(2) }
        if el("hintNext").exists { el("hintNext").tap(); pause(2) }
        app.buttons["More options"].tap(); pause(2.5)
        app.swipeDown(velocity: .fast) // ferme le menu
        if app.buttons["More options"].isHittable == false { app.tap() }
        pause(1)
        el("closeGame").tap(); pause(1.5)

        // Série.
        el("streakCard").tap(); pause(2.5)
        app.swipeUp(velocity: .slow); pause()
        back()

        // Niveaux : une grille Facile, puis la collection Légende.
        el("level-F").tap()
        XCTAssertTrue(el("cell-0").waitForExistence(timeout: 60))
        pause(2)
        el("closeGame").tap(); pause(1)
        scrollTo(el("level-L"))
        el("level-L").tap(); pause(2.5)
        app.swipeUp(velocity: .slow); pause()
        el("legend-escargot").tap()
        XCTAssertTrue(el("cell-0").waitForExistence(timeout: 30))
        pause(2)
        el("closeGame").tap(); pause(1)
        back()

        // Grille partagée : un code recrée la grille sur l'appareil.
        scrollTo(app.buttons["Shared puzzle"])
        app.buttons["Shared puzzle"].tap(); pause(1.5)
        app.typeText("SKN1-D-0000-0000-0000-2J"); pause(3)
        back()

        // Bac à sable, Mes grilles, Historique, Statistiques.
        scrollTo(app.buttons["Sandbox"])
        app.buttons["Sandbox"].tap(); pause(2.5)
        app.swipeUp(velocity: .slow); pause()
        back()
        scrollTo(app.buttons["My puzzles"])
        app.buttons["My puzzles"].tap(); pause(2)
        back()
        scrollTo(app.buttons["History"])
        app.buttons["History"].tap(); pause(2)
        back()
        scrollTo(app.buttons["Statistics"])
        app.buttons["Statistics"].tap(); pause(2)
        app.swipeUp(velocity: .slow); pause()
        back()

        // Classements Game Center.
        app.swipeDown(velocity: .fast); app.swipeDown(velocity: .fast)
        app.buttons["Game Center leaderboards"].tap(); pause(2.5)
        back()

        // Réglages, jusqu'en bas : clavier physique, dons (trois achats intégrés), à propos.
        app.buttons["Settings"].tap(); pause(2)

        // Apparence (1.1.0) : thème, symboles, « My symbols », puis une partie avec les fruits.
        el("appearanceLink").tap(); pause(2)
        el("theme-ocean").tap(); pause(1.5)
        scrollTo(el("symbols-fruits"))
        el("symbols-fruits").tap(); pause(1.5)
        scrollTo(el("customSymbolsLink"))
        el("customSymbolsLink").tap(); pause(2.5)
        back()
        app.swipeUp(velocity: .slow); pause(2)
        back(); back()
        scrollTo(el("level-M"))
        el("level-M").tap()
        XCTAssertTrue(el("cell-0").waitForExistence(timeout: 60))
        pause(3)
        el("closeGame").tap(); pause(1)
        app.swipeDown(velocity: .fast); app.swipeDown(velocity: .fast)
        app.buttons["Settings"].tap(); pause(2)
        for _ in 0..<9 { app.swipeUp(velocity: .slow); pause(1.4) }
        pause(2)
        back()
        pause(1.5)
    }
}

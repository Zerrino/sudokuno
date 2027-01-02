import XCTest

/// Parcours joués automatiquement dans le simulateur, avec une capture à chaque étape.
@MainActor
final class SudokunoUITests: XCTestCase {

    override func setUp() async throws {
        continueAfterFailure = false
    }

    private func launch(prefill: Int? = nil, dark: Bool = false, language: String? = "fr", extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-debugReset", "YES", "-debugNoGameCenter", "YES", "-theme", dark ? "dark" : "light"] + extra
        if let language { app.launchArguments += ["-appLanguage", language] }
        if let prefill { app.launchArguments += ["-debugPrefillAllBut", "\(prefill)"] }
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

    /// Mode validation (Légende) : la seule touche encore active est le chiffre qui manque (une grille à une case vide).
    private func fillLastCell(_ app: XCUIApplication) {
        let empty = emptyCells(app)
        XCTAssertEqual(empty.count, 1)
        empty[0].tap()
        (1...9).map { element(app, "key-\($0)") }.first(where: \.isEnabled)!.tap()
    }

    private func element(_ app: XCUIApplication, _ id: String) -> XCUIElement {
        app.descendants(matching: .any)[id].firstMatch
    }

    private func emptyCells(_ app: XCUIApplication) -> [XCUIElement] {
        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@ AND label CONTAINS %@", "cell-", "vide"))
            .allElementsBoundByIndex
    }

    /// Utilise un indice complet (3 étapes). Retourne false si le bouton est indisponible.
    private func useHint(_ app: XCUIApplication, snapPrefix: String? = nil) -> Bool {
        let hint = element(app, "hintButton")
        guard hint.isEnabled else { return false }
        hint.tap()
        let next = element(app, "hintNext")
        XCTAssertTrue(next.waitForExistence(timeout: 5), "Le bandeau d'indice doit apparaître")
        if let p = snapPrefix { snap("\(p) - indice étape 1 (zone)") }
        next.tap()
        if let p = snapPrefix {
            _ = element(app, "hintNext").waitForExistence(timeout: 2)
            Thread.sleep(forTimeInterval: 0.6)
            snap("\(p) - indice étape 2 (case)")
        }
        element(app, "hintNext").tap()
        return true
    }

    func test1_PartieFacileComplete() {
        let app = launch(prefill: 3)
        snap("01 Accueil")

        element(app, "level-F").tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30), "La grille doit s'afficher")
        snap("02 Partie Facile")

        // Plus de bouton Annuler : on corrige avec Effacer.
        XCTAssertFalse(element(app, "undoButton").exists, "Le bouton Annuler a été retiré")
        let free = emptyCells(app)[1]
        let freeID = free.identifier
        free.tap()
        (1...9).map { element(app, "key-\($0)") }.first(where: \.isEnabled)!.tap()
        element(app, "eraseButton").tap()
        XCTAssertTrue(element(app, freeID).label.contains("vide"))

        // Erreur volontaire puis effacement
        var empties = emptyCells(app)
        XCTAssertEqual(empties.count, 3)
        let target = empties[0]
        let targetID = target.identifier
        target.tap()
        snap("03 Case sélectionnée")
        for d in 1...9 {
            let key = element(app, "key-\(d)")
            guard key.isEnabled else { continue }
            let before = element(app, "mistakes").label
            key.tap()
            if element(app, "mistakes").label != before {
                snap("04 Erreur affichée en rouge")
                element(app, "eraseButton").tap()
                XCTAssertTrue(element(app, targetID).label.contains("vide"), "Effacer doit vider la case")
                break
            }
            // Chiffre juste par hasard : on garde.
            break
        }

        // Notes
        empties = emptyCells(app)
        if let noteCell = empties.first {
            noteCell.tap()
            element(app, "notesButton").tap()
            let keys = (1...9).map { element(app, "key-\($0)") }.filter(\.isEnabled)
            XCTAssertFalse(keys.isEmpty)
            for key in keys.prefix(3) { key.tap() }
            snap("05 Notes")
            XCTAssertTrue(element(app, noteCell.identifier).label.contains("notes"))
            element(app, "notesButton").tap()
        }

        // Indices jusqu'à la fin
        var first = true
        while !element(app, "completionTitle").exists {
            XCTAssertTrue(useHint(app, snapPrefix: first ? "06" : nil), "Il doit rester des indices")
            first = false
        }
        XCTAssertTrue(element(app, "completionTitle").waitForExistence(timeout: 5))
        snap("07 Victoire")

        element(app, "completionHome").tap()
        snap("08 Accueil après victoire")
        app.swipeUp()
        app.buttons["Statistiques"].tap()
        let goal = app.staticTexts["Objectif · 1/5 victoires en Facile"]
        for _ in 0..<4 where !goal.isHittable { app.swipeUp() }
        XCTAssertTrue(goal.waitForExistence(timeout: 5))
    }

    func test2_GrilleDuJourEtSerie() {
        let app = launch(prefill: 1)
        element(app, "dailyPlay").tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        snap("10 Grille du jour")
        XCTAssertTrue(useHint(app))
        XCTAssertTrue(element(app, "completionTitle").waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["1 jour de série"].exists, "La série doit passer à 1")
        snap("11 Victoire du jour avec série")

        element(app, "completionHome").tap()
        XCTAssertTrue(app.staticTexts["1 jour de série"].waitForExistence(timeout: 5))
        snap("12 Accueil avec flamme")
        element(app, "streakCard").tap()
        snap("13 Écran série")
        app.swipeUp()
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let day = utc.component(.day, from: Date())
        XCTAssertTrue(app.buttons["\(day), réussi"].waitForExistence(timeout: 5), "Aujourd'hui doit être marqué réussi")
        // Le 1er du mois, aucun autre jour passé n'est affiché.
        if day > 1 { XCTAssertTrue(app.buttons["1, non joué"].exists, "Le 1er du mois doit être dans le calendrier") }
        snap("14 Calendrier")
    }

    func test3_CodeEtModeSombre() {
        let app = launch(dark: true)
        snap("20 Accueil sombre")
        app.buttons["Grille partagée"].tap()
        let field = app.textFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("skn1-d-0000-0000-0000-2j")
        XCTAssertTrue(app.staticTexts["Niveau, Difficile"].waitForExistence(timeout: 5), "Le code doit être reconnu")
        if app.buttons["Continue"].exists { app.buttons["Continue"].tap() } // bulle d'aide du clavier iOS
        snap("21 Code reconnu")
        app.buttons["Jouer"].tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        XCTAssertTrue(element(app, "cell-0").label.contains("3"), "Même grille que la référence")
        snap("22 Grille partagée sombre")
        element(app, "closeGame").tap()

        // La grille reçue apparaît dans « Mes grilles ».
        app.navigationBars.buttons.firstMatch.tap()
        app.swipeUp()
        app.buttons["Mes grilles"].tap()
        app.buttons["Reçues"].tap()
        XCTAssertTrue(app.staticTexts["Grille partagée · Difficile"].waitForExistence(timeout: 5), "La grille reçue doit être listée")
        XCTAssertTrue(app.staticTexts["En cours"].exists)
        snap("24 Mes grilles reçues")
        app.navigationBars.buttons.firstMatch.tap()
        app.swipeDown()
        app.buttons["Réglages"].tap()
        snap("23 Réglages")
    }

    func test5_LanguesEtSoutien() {
        // Changement de langue depuis les réglages (sans argument de lancement, pour que le choix s'applique).
        let app = launch(language: nil)
        app.buttons["Réglages"].firstMatch.tap()
        let picker = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Langue'")).firstMatch
        XCTAssertTrue(picker.waitForExistence(timeout: 5))
        let support = app.staticTexts["Soutenir Sudokuno"]
        var swipes = 0
        while !support.exists && swipes < 6 { app.swipeUp(); swipes += 1 }
        XCTAssertTrue(support.exists, "Section de soutien attendue")
        snap("40 Réglages : soutien")
        while !picker.isHittable && swipes > -6 { app.swipeDown(); swipes -= 1 }
        picker.tap()
        app.buttons["English"].firstMatch.tap()
        XCTAssertTrue(app.navigationBars["Settings"].waitForExistence(timeout: 5), "L'interface doit passer en anglais")
        snap("41 Settings in English")
        app.terminate()

        for (lang, title) in [("nl", "42 Nederlands"), ("pt-PT", "43 Português"), ("zh-Hans", "44 中文")] {
            let a = launch(language: lang)
            XCTAssertTrue(a.buttons.matching(identifier: "dailyPlay").firstMatch.waitForExistence(timeout: 10))
            snap(title)
            a.terminate()
        }
        let en = launch(language: "en")
        XCTAssertTrue(en.staticTexts["Daily Sudoku"].waitForExistence(timeout: 10))
        // Tous les niveaux sont ouverts : plus aucun texte « … to unlock » sur l'accueil.
        XCTAssertTrue(en.staticTexts["Levels"].exists)
        XCTAssertFalse(en.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'unlock'")).firstMatch.exists)
    }

    func test6_Createur() {
        // Brouillon : grille de référence avec 4 chiffres retirés (plusieurs solutions).
        let draft = String(repeating: ".", count: 18) + "001806400008102900700000008006708200002609500800203009005010300"
        let app = launch(extra: ["-creatorDraft", draft])
        app.buttons["Bac à sable"].tap()
        XCTAssertTrue(app.staticTexts["Analyse"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Plusieurs solutions possibles : ajoute des chiffres pour qu'il n'y en ait qu'une."].waitForExistence(timeout: 10))
        snap("50 Créateur : plusieurs solutions")

        // Conflit : un 7 en haut de la colonne 1, qui contient déjà un 7.
        element(app, "create-0").tap()
        element(app, "createKey-7").tap()
        XCTAssertTrue(app.staticTexts["Conflit : un chiffre apparaît deux fois dans une ligne, une colonne ou un bloc."].waitForExistence(timeout: 5))
        snap("51 Créateur : conflit")
        element(app, "createKey-7").tap() // retaper le même chiffre l'efface

        // Suivre les suggestions jusqu'à une grille valide.
        var n = 0
        while !element(app, "validPuzzle").exists && n < 20 {
            let add = app.buttons["addSuggestion"].firstMatch
            if add.waitForExistence(timeout: 3) { add.tap() }
            n += 1
        }
        XCTAssertTrue(element(app, "validPuzzle").waitForExistence(timeout: 5), "La grille doit devenir valide")
        app.swipeUp()
        XCTAssertTrue(element(app, "customCode").label.hasPrefix("SKN1-C-"))
        snap("52 Créateur : grille valide et code")

        element(app, "playCustom").tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        snap("53 Grille créée en jeu")

        // Terminé : la grille est enregistrée, l'éditeur repart à vide, elle est dans « Mes grilles ».
        element(app, "closeGame").tap()
        app.swipeUp()
        XCTAssertTrue(element(app, "creatorDone").waitForExistence(timeout: 5))
        element(app, "creatorDone").tap()
        XCTAssertTrue(app.alerts["Grille enregistrée"].waitForExistence(timeout: 5))
        app.alerts.buttons["OK"].tap()
        XCTAssertFalse(element(app, "creatorDone").exists, "L'éditeur doit repartir d'une grille vide")
        snap("54 Créateur après Terminé")
        app.navigationBars.buttons.firstMatch.tap()
        app.swipeUp()
        app.buttons["Mes grilles"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Grille créée'")).firstMatch.waitForExistence(timeout: 5))
        snap("55 Mes grilles créées")
    }

    func test7_PlusieursPartiesEtHistorique() {
        let app = launch(prefill: 30)
        for _ in 0..<2 {
            element(app, "level-F").tap()
            XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
            element(app, "closeGame").tap()
        }
        XCTAssertTrue(app.staticTexts["+ 1 autre partie en cours"].waitForExistence(timeout: 5))
        snap("60 Accueil : deux parties en cours")
        app.swipeUp()
        app.buttons["Historique"].tap()
        XCTAssertTrue(app.staticTexts["En cours"].waitForExistence(timeout: 5) || app.staticTexts["EN COURS"].exists)
        snap("61 Historique")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Facile 1,'")).firstMatch.tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 10), "Reprise depuis l'historique")
    }

    /// Menu « … » d'une partie : il n'ouvre jamais le clavier à l'écran (c'était le cas avec une vue premier répondeur
    /// pour les flèches, retirée depuis), et ses éléments répondent à chaque fois. Le chrono redessinait tout l'écran
    /// chaque seconde et un tap sur un élément du menu ouvert se perdait une fois sur deux (voir `GameClock`).
    func test16_MenuDePartie() {
        let app = launch()
        element(app, "dailyPlay").tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 60))
        element(app, "cell-0").tap()
        Thread.sleep(forTimeInterval: 1)
        XCTAssertEqual(app.keyboards.count, 0, "Pas de clavier en jouant")
        let copy = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Copier le code'")).firstMatch
        for (round, delay) in [0.0, 0.6, 1.3, 2.1].enumerated() {
            app.buttons["Plus d'options"].tap()
            XCTAssertTrue(copy.waitForExistence(timeout: 5))
            Thread.sleep(forTimeInterval: delay)
            if round == 0 { snap("80 Menu de partie") }
            XCTAssertEqual(app.keyboards.count, 0, "Le menu ne doit pas ouvrir le clavier")
            copy.tap()
            XCTAssertTrue(app.alerts["Code copié"].waitForExistence(timeout: 4), "L'élément du menu doit répondre (essai \(round + 1))")
            app.alerts["Code copié"].buttons["OK"].tap()
            Thread.sleep(forTimeInterval: 0.8)
        }
        XCTAssertEqual(app.keyboards.count, 0, "Pas de clavier après le menu")
    }

    /// Le fichier StoreKit de test n'est appliqué que par Xcode (⌘R), pas par `xcodebuild test`.
    /// Ici on vérifie la section ; l'achat se teste à la main dans Xcode.
    func test8_Dons() throws {
        let app = launch()
        app.buttons["Réglages"].firstMatch.tap()
        let header = app.staticTexts["Soutenir Sudokuno"]
        var swipes = 0
        while !header.exists && swipes < 8 { app.swipeUp(); swipes += 1 }
        XCTAssertTrue(header.waitForExistence(timeout: 5))
        XCTAssertFalse(app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'Ko-fi'")).firstMatch.exists,
                       "Le lien Ko-fi doit avoir disparu")
        let small = app.buttons["tip-com.alexafer.sudokuno.tip.small"]
        let unavailable = app.staticTexts["Dons indisponibles pour le moment."]
        XCTAssertTrue(small.waitForExistence(timeout: 10) || unavailable.exists)
        snap("70 Pot à pourboires")
        guard small.exists else { throw XCTSkip("StoreKit de test non chargé hors de Xcode : achat à vérifier avec ⌘R") }
        // Tips.storekit (vitrine France) affiche « 0,99 € ». Lancée par xcodebuild, l'app ne reçoit pas ce fichier (il
        // n'est attaché qu'à l'action Run du schéma) : elle charge les vrais produits du bac à sable dans la vitrine du
        // compte (0,99 $ aux États-Unis), et l'achat ouvre la connexion au compte bac à sable au lieu de « Merci ! ».
        guard small.label.contains("€") else {
            throw XCTSkip("Produits du vrai bac à sable (\(small.label)), pas de Tips.storekit : achat à vérifier avec ⌘R")
        }
        small.tap()
        XCTAssertTrue(app.alerts["Merci !"].waitForExistence(timeout: 30))
        snap("72 Merci")
    }

    /// Tous les niveaux s'ouvrent depuis l'accueil sur une installation neuve.
    func test8_TousLesNiveauxDesLePremierLancement() {
        let app = launch()
        XCTAssertTrue(element(app, "level-F").waitForExistence(timeout: 10))
        for level in ["F", "M", "D", "E", "X"] {
            let row = element(app, "level-\(level)")
            for _ in 0..<4 where !row.isHittable { app.swipeUp() }
            row.tap()
            XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 90), "Le niveau \(level) doit ouvrir une grille")
            element(app, "closeGame").tap()
        }
        let legends = element(app, "level-L")
        for _ in 0..<4 where !legends.isHittable { app.swipeUp() }
        legends.tap()
        let escargot = element(app, "legend-escargot")
        XCTAssertTrue(escargot.waitForExistence(timeout: 10))
        escargot.tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
    }

    func test9_AbandonEtReprise() {
        let app = launch(prefill: 30)
        element(app, "level-F").tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        // Au plus 30 cases vides : une grille Facile peut avoir jusqu'à 60 chiffres donnés.
        let empty = emptyCells(app).count
        XCTAssertTrue((1...30).contains(empty))
        // Une note, pour vérifier que tout l'état est conservé
        let target = emptyCells(app)[0]
        let targetID = target.identifier
        target.tap()
        element(app, "notesButton").tap()
        let key = (1...9).map { element(app, "key-\($0)") }.first(where: \.isEnabled)!
        key.tap()
        XCTAssertTrue(element(app, targetID).label.contains("notes"))
        element(app, "notesButton").tap()
        snap("79 Avant le menu")

        app.buttons["Plus d'options"].tap()
        let item = app.buttons["Abandonner la partie"]
        XCTAssertTrue(item.waitForExistence(timeout: 5))
        snap("79b Menu ouvert")
        item.tap()
        let confirm = app.buttons.matching(NSPredicate(format: "label == 'Abandonner'")).firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5), "La confirmation doit apparaître")
        snap("80 Confirmation d'abandon")
        confirm.tap()

        // Retour à l'accueil : plus de partie en cours
        XCTAssertTrue(element(app, "dailyPlay").waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Reprendre'")).firstMatch.exists)
        app.swipeUp()
        app.buttons["Historique"].tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Abandonnée'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5), "La partie abandonnée doit être dans l'historique")
        snap("81 Historique avec partie abandonnée")

        // Reprise : même état (autant de cases vides, la note est là)
        row.tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 10))
        XCTAssertEqual(emptyCells(app).count, empty)
        XCTAssertTrue(element(app, targetID).label.contains("notes"), "Les notes doivent être conservées")
        snap("82 Partie reprise")
        element(app, "closeGame").tap()

        // Elle est de nouveau « en cours » et n'est plus dans les terminées
        XCTAssertTrue(app.staticTexts["En cours"].waitForExistence(timeout: 5) || app.staticTexts["EN COURS"].exists)
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label CONTAINS 'Abandonnée'")).firstMatch.exists)
    }

    func test4_IPadPaysage() throws {
        try XCTSkipUnless(UIDevice.current.userInterfaceIdiom == .pad, "iPad uniquement")
        XCUIDevice.shared.orientation = .landscapeLeft
        let app = launch(prefill: 20)
        snap("30 iPad accueil paysage")
        element(app, "level-F").tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        let cell = emptyCells(app).first!
        let id = cell.identifier
        cell.tap()
        snap("31 iPad partie paysage")
        // Clavier physique : N active les notes, 1 pose une note
        app.typeKey("n", modifierFlags: [])
        XCTAssertTrue(element(app, "notesButton").label.contains(":"), "N doit activer les notes : \(element(app, "notesButton").label)")
        app.typeKey("1", modifierFlags: [])
        XCTAssertTrue(element(app, id).label.contains("notes"), "Les raccourcis clavier doivent fonctionner : \(element(app, id).label)")
        // H : indice (les trois touches listées dans Réglages › Clavier physique sont 1-9, N et H).
        app.typeKey("h", modifierFlags: [])
        XCTAssertTrue(element(app, "hintNext").waitForExistence(timeout: 5), "H doit ouvrir l'indice")
        // Aucun bouton invisible (taille nulle) dans l'écran de jeu : seuls les boutons visibles ont des raccourcis.
        let invisible = app.buttons.allElementsBoundByIndex.filter { $0.frame.width < 1 || $0.frame.height < 1 }
        XCTAssertTrue(invisible.isEmpty, "Boutons invisibles : \(invisible.map(\.debugDescription))")
        element(app, "closeGame").tap()
        // Les touches sont listées dans les réglages.
        app.buttons["Réglages"].firstMatch.tap()
        let help = app.staticTexts.matching(NSPredicate(format: "label ==[c] 'Clavier physique'")).firstMatch
        for _ in 0..<8 where !help.exists { app.swipeUp() }
        XCTAssertTrue(help.waitForExistence(timeout: 5), "La section Clavier physique doit être visible")
        snap("32 Réglages clavier physique")
        XCUIDevice.shared.orientation = .portrait
    }

    /// Niveau Légende : une grille célèbre jouée jusqu'au bout, puis retour au catalogue.
    func test10_Legende() {
        let app = launch(prefill: 1)
        app.swipeUp()
        let row = element(app, "level-L")
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        snap("90 Accueil avec Légende")
        row.tap()
        let escargot = element(app, "legend-escargot")
        XCTAssertTrue(escargot.waitForExistence(timeout: 5), "La liste des Légendes doit s'afficher")
        XCTAssertTrue(app.staticTexts["AI Escargot"].exists)
        XCTAssertTrue(app.staticTexts["Pas encore résolue"].firstMatch.exists)
        snap("91 Liste des Légendes")
        escargot.tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        XCTAssertTrue(app.staticTexts["AI Escargot"].waitForExistence(timeout: 5), "Le titre doit être le nom de la grille")
        snap("92 Partie AI Escargot")
        // Légende : mode validation. Rien n'est signalé, et la grille pleine ne se termine pas toute seule.
        XCTAssertTrue(element(app, "strictMode").exists)
        // Pas d'indice au niveau Légende.
        XCTAssertFalse(element(app, "hintButton").exists)
        fillLastCell(app)
        let validate = app.buttons["validateButton"].firstMatch
        XCTAssertTrue(validate.waitForExistence(timeout: 10))
        XCTAssertFalse(element(app, "completionTitle").exists)
        validate.tap()
        XCTAssertTrue(element(app, "completionTitle").waitForExistence(timeout: 5))
        snap("93 Légende réussie")
        app.buttons["Voir les grilles Légende"].tap()
        XCTAssertTrue(escargot.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Résolue'")).firstMatch.waitForExistence(timeout: 5))
        snap("94 Légende résolue dans la liste")
    }

    func test11_ExplicationEtAidesDuCreateur() {
        // Créateur : complétion automatique, puis résolution expliquée de la grille créée.
        let draft = String(repeating: ".", count: 18) + "001806400008102900700000008006708200002609500800203009005010300"
        var app = launch(extra: ["-creatorDraft", draft])
        app.buttons["Bac à sable"].tap()
        let auto = app.buttons["autoComplete"].firstMatch
        XCTAssertTrue(auto.waitForExistence(timeout: 10))
        auto.tap()
        XCTAssertTrue(element(app, "validPuzzle").waitForExistence(timeout: 10), "La complétion automatique doit donner une grille valide")
        app.swipeUp()
        let explain = app.buttons["explainCustom"].firstMatch
        XCTAssertTrue(explain.waitForExistence(timeout: 10))
        snap("95 Créateur : aides")
        explain.tap()
        let progress = element(app, "explainProgress")
        XCTAssertTrue(progress.waitForExistence(timeout: 10))
        XCTAssertTrue(progress.label.hasPrefix("Étape 1 sur"))
        XCTAssertFalse(element(app, "explainReason").label.isEmpty)
        snap("96 Explication : début")
        app.swipeUp()
        app.buttons["explainNext"].firstMatch.tap()
        XCTAssertTrue(progress.label.hasPrefix("Étape 2 sur"))
        app.buttons["explainPrevious"].firstMatch.tap()
        XCTAssertTrue(progress.label.hasPrefix("Étape 1 sur"))
        // Une étape clé, si la grille en a une.
        let key = app.buttons["explainNextKey"].firstMatch
        if key.exists {
            key.tap()
            snap("97 Explication : étape clé")
        }

        // Fin de partie : le bouton mène à la résolution expliquée de la grille jouée.
        app = launch(prefill: 1)
        element(app, "level-F").tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        XCTAssertTrue(useHint(app))
        let button = app.buttons["completionExplain"].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 10))
        button.tap()
        XCTAssertTrue(element(app, "explainProgress").waitForExistence(timeout: 10))
        // Jusqu'au bout : la dernière étape affiche la grille résolue.
        app.swipeUp()
        var guardCount = 0
        while !element(app, "explainDone").exists && guardCount < 90 {
            app.buttons["explainNext"].firstMatch.tap()
            guardCount += 1
        }
        XCTAssertTrue(element(app, "explainDone").exists, "La dernière étape doit afficher la grille résolue")
        snap("98 Explication : fin")
    }

    /// Le raisonnement suivi sur la grille, temps par temps, sur une grille qui demande une chaîne.
    func test11b_CoachTempsParTemps() {
        let grid = "9..31..8.....7...586.5.4..16.......2...84....3....7.....1...2...8....37..9.....18"
        let app = launch(extra: ["-creatorDraft", grid])
        app.buttons["Bac à sable"].tap()
        XCTAssertTrue(element(app, "validPuzzle").waitForExistence(timeout: 10))
        app.swipeUp()
        app.buttons["explainCustom"].firstMatch.tap()
        XCTAssertTrue(element(app, "explainProgress").waitForExistence(timeout: 10))
        snap("97a Coach : première étape")
        let technique = element(app, "explainTechnique")
        var tries = 0
        while !technique.label.contains("AIC"), tries < 40 {
            let key = app.buttons["explainNextKey"].firstMatch
            var scrolls = 0
            while !key.isHittable, scrolls < 6 { app.swipeUp(); scrolls += 1 }
            key.tap()
            tries += 1
        }
        XCTAssertTrue(technique.label.contains("AIC"), "La grille demande une chaîne")
        snap("97b Coach : chaîne, vue d'ensemble")
        let start = app.buttons["explainBeats"].firstMatch
        var scrolls = 0
        while !start.isHittable, scrolls < 8 { app.swipeUp(); scrolls += 1 }
        start.tap()
        let forward = app.buttons["explainBeatForward"].firstMatch
        XCTAssertTrue(forward.waitForExistence(timeout: 5))
        forward.tap()
        forward.tap()
        snap("97c Coach : deuxième lien")
        while forward.isEnabled { forward.tap() }
        snap("97d Coach : conclusion")
        // Changer d'étape depuis le dernier temps : l'étape suivante en a souvent moins (plantage évité le 30/12/2026).
        let next = app.buttons["explainNext"].firstMatch
        scrolls = 0
        while !next.isHittable, scrolls < 8 { app.swipeUp(); scrolls += 1 }
        next.tap()
        XCTAssertTrue(app.buttons["explainBeats"].firstMatch.waitForExistence(timeout: 5), "La nouvelle étape s'ouvre sur sa vue d'ensemble")
        let previous = app.buttons["explainPrevious"].firstMatch
        scrolls = 0
        while !previous.isHittable, scrolls < 8 { app.swipeUp(); scrolls += 1 }
        previous.tap()
        scrolls = 0
        while !start.isHittable, scrolls < 8 { app.swipeUp(); scrolls += 1 }
        start.tap()
        app.buttons["explainBeatStop"].firstMatch.tap()
        XCTAssertTrue(app.buttons["explainBeats"].firstMatch.waitForExistence(timeout: 5))
        // Toucher un temps le montre directement.
        let second = app.buttons["explainBeat-1"].firstMatch
        XCTAssertTrue(second.waitForExistence(timeout: 5))
        second.tap()
        XCTAssertTrue(element(app, "explainCurrentBeat").waitForExistence(timeout: 5))
    }

    // MARK: - Fiches de techniques

    /// Ouvre la fiche d'une technique depuis la liste, en la cherchant par son nom.
    private func openGuide(_ app: XCUIApplication, _ id: String, search: String) {
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        if let old = field.value as? String, !old.isEmpty, old != field.placeholderValue {
            field.buttons.firstMatch.tap() // la croix : effacer au clavier dépend de la place du curseur
        }
        field.typeText(search)
        let row = element(app, "technique-\(id)")
        XCTAssertTrue(row.waitForExistence(timeout: 5), "\(search) doit trouver \(id)")
        row.tap()
        XCTAssertTrue(element(app, "techniqueName").waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, "explainBoard").waitForExistence(timeout: 30), "L'exemple de \(id) doit s'afficher")
    }

    private func reveal(_ app: XCUIApplication, _ e: XCUIElement) {
        var n = 0
        while !e.isHittable, n < 10 { app.swipeUp(velocity: .slow); n += 1 }
    }

    /// Accueil → Techniques → une fiche, son exemple déroulé jusqu'au bout, puis d'autres techniques.
    func test15_FichesDeTechniques() {
        let app = launch()
        let entry = app.buttons["Techniques"].firstMatch
        reveal(app, entry)
        snap("100 Accueil : entrée Techniques")
        entry.tap()
        XCTAssertTrue(element(app, "technique-fullHouse").waitForExistence(timeout: 5))
        snap("101 Techniques : liste")
        openGuide(app, "xWing", search: "x-wing")
        XCTAssertEqual(element(app, "techniqueName").label, "X-Wing")
        let forward = app.buttons["explainBeatForward"].firstMatch
        XCTAssertTrue(forward.waitForExistence(timeout: 5))
        reveal(app, forward)
        var beats = 1
        while forward.isEnabled, beats < 60 { forward.tap(); beats += 1 }
        XCTAssertGreaterThanOrEqual(beats, 3)
        XCTAssertTrue(element(app, "explainCurrentBeat").label.hasPrefix("Donc"), "Le dernier temps est la conclusion")
        // Changer de technique depuis le dernier temps : le nouvel exemple peut en avoir moins.
        let next = element(app, "techniqueNext")
        reveal(app, next)
        next.tap()
        XCTAssertTrue(element(app, "techniqueName").waitForExistence(timeout: 5))
        XCTAssertEqual(element(app, "techniqueName").label, "Swordfish")
        XCTAssertTrue(element(app, "explainBoard").waitForExistence(timeout: 30))
        XCTAssertTrue(app.buttons["explainBeatBack"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["explainBeatBack"].firstMatch.isEnabled, "Un nouvel exemple s'ouvre sur son premier temps")
        // Vue d'ensemble, puis retour au suivi.
        app.buttons["explainBeatStop"].firstMatch.tap()
        XCTAssertTrue(element(app, "explainReason").waitForExistence(timeout: 5))
        let previous = element(app, "techniquePrevious")
        reveal(app, previous)
        previous.tap()
        XCTAssertEqual(element(app, "techniqueName").label, "X-Wing")
        app.navigationBars.buttons.firstMatch.tap()
        // Une preuve par l'absurde se déroule aussi. Sans accent ni majuscule : la recherche les ignore.
        openGuide(app, "forcingChain", search: "preuve par l'absurde")
        let walk = app.buttons["explainWalk"].firstMatch
        reveal(app, walk)
        walk.tap()
        XCTAssertTrue(element(app, "explainHypothesis").waitForExistence(timeout: 5))
        app.navigationBars.buttons.firstMatch.tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("zzz")
        XCTAssertTrue(app.staticTexts["Aucune technique trouvée"].waitForExistence(timeout: 5))
    }

    /// L'indice nomme la technique : son nom ouvre la fiche sans quitter la partie.
    func test15b_FicheDepuisLIndice() {
        let app = launch(prefill: 20)
        element(app, "level-F").tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        element(app, "hintButton").tap()
        let name = app.buttons["hintTechnique"].firstMatch
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        snap("102 Indice : technique à toucher")
        let title = name.label
        name.tap()
        XCTAssertTrue(element(app, "techniqueName").waitForExistence(timeout: 5))
        XCTAssertEqual(element(app, "techniqueName").label, title)
        snap("103 Fiche ouverte depuis l'indice")
        app.buttons["techniqueClose"].firstMatch.tap()
        XCTAssertTrue(app.buttons["hintNext"].firstMatch.waitForExistence(timeout: 5), "La partie et son indice sont toujours là")
    }

    /// Captures à regarder : des fiches de chaque genre, en clair et en sombre (`SUDOKUNO_SHOTS`).
    func test15c_CapturesDesFiches() {
        for dark in [false, true] {
            let app = launch(dark: dark)
            let entry = app.buttons["Techniques"].firstMatch
            reveal(app, entry)
            entry.tap()
            for (id, search) in [("nakedSingle", "Singleton nu"), ("xWing", "X-Wing"), ("uniqueRectangle1", "type 1"), ("alsXZ", "ALS-XZ"), ("aic", "(AIC)"), ("exocet", "Exocet"),
                                 ("finnedXWing", "X-Wing à nageoire"), ("simpleColoring", "Coloriage simple"), ("tridagon", "Tridagone"), ("remotePair", "Paires à distance"), ("sashimiXWing", "X-Wing sashimi")] {
                openGuide(app, id, search: search)
                let mode = dark ? "sombre" : "clair"
                snap("F \(id) \(mode) 1 haut")
                let forward = app.buttons["explainBeatForward"].firstMatch
                reveal(app, forward)
                forward.tap()
                Thread.sleep(forTimeInterval: 0.6)
                snap("F \(id) \(mode) 2 temps 2")
                forward.tap()
                Thread.sleep(forTimeInterval: 0.4)
                snap("F \(id) \(mode) 3 temps 3")
                var n = 0
                while forward.isEnabled, n < 60 { forward.tap(); n += 1 }
                Thread.sleep(forTimeInterval: 0.4)
                snap("F \(id) \(mode) 4 fin")
                app.swipeUp()
                snap("F \(id) \(mode) 5 bas")
                app.navigationBars.buttons.firstMatch.tap()
            }
            app.terminate()
        }
    }

    func test12_HistoriqueErreursEtReplay() {
        let app = launch(prefill: 3)
        element(app, "level-F").tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        // Deux chiffres différents dans la même case : au moins l'un des deux est une erreur.
        emptyCells(app)[0].tap()
        let keys = (1...9).map { element(app, "key-\($0)") }.filter(\.isEnabled)
        for key in keys.prefix(2) { key.tap() }
        element(app, "eraseButton").tap()
        var n = 0
        while !element(app, "completionTitle").exists && n < 4 {
            _ = useHint(app)
            n += 1
        }
        XCTAssertTrue(element(app, "completionTitle").waitForExistence(timeout: 10))
        element(app, "completionHome").tap()
        app.swipeUp()
        app.buttons["Historique"].tap()
        // L'historique affiche le nombre d'erreurs de la partie.
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'erreur'")).firstMatch.waitForExistence(timeout: 5))
        snap("99 Historique avec erreurs")
        // Toucher la partie terminée montre la grille telle qu'elle a été laissée : pleine, avec ses erreurs comptées.
        let entry = app.buttons["historyEntry"].firstMatch
        XCTAssertTrue(entry.waitForExistence(timeout: 5))
        entry.tap()
        let progress = element(app, "playbackProgress")
        XCTAssertTrue(progress.waitForExistence(timeout: 5))
        XCTAssertFalse(progress.label.hasPrefix("Coup 0 sur"), "on doit ouvrir sur la fin de la partie")
        XCTAssertTrue(element(app, "playbackMistakes").label.contains("erreur"))
        app.swipeUp()
        app.buttons["playbackNextMistake"].firstMatch.tap()
        XCTAssertTrue(element(app, "playbackMove").label.contains("pas le bon chiffre"))
        snap("99b Replay : erreur")
        app.buttons["playbackNext"].firstMatch.tap()
        app.buttons["playbackPrevious"].firstMatch.tap()
        XCTAssertTrue(element(app, "playbackMove").label.contains("pas le bon chiffre"))
    }

    func test13_LegendeExpliqueeParLAbsurde() {
        // AI Escargot terminée, puis sa résolution expliquée : les coups durs sont des preuves par l'absurde rédigées.
        let app = launch(prefill: 1)
        app.swipeUp()
        element(app, "level-L").tap()
        element(app, "legend-escargot").tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        XCTAssertFalse(element(app, "hintButton").exists, "pas d'indice au niveau Légende")
        fillLastCell(app)
        let validate = app.buttons["validateButton"].firstMatch
        XCTAssertTrue(validate.waitForExistence(timeout: 10))
        validate.tap()
        let explain = app.buttons["completionExplain"].firstMatch
        XCTAssertTrue(explain.waitForExistence(timeout: 10))
        explain.tap()
        XCTAssertTrue(element(app, "explainProgress").waitForExistence(timeout: 60))
        app.swipeUp()
        let deadline = Date().addingTimeInterval(180)
        var found = false
        while !found && Date() < deadline {
            let reason = element(app, "explainReason")
            found = reason.exists && reason.label.contains("raisonne par l'absurde")
            if found { break }
            let key = app.buttons["explainNextKey"].firstMatch
            if key.exists { key.tap() } else { Thread.sleep(forTimeInterval: 0.5) }
        }
        XCTAssertTrue(found, "Une preuve par l'absurde doit être affichée")
        snap("99c Explication d'une Légende")
        // Le coach : comment repérer la technique, puis l'hypothèse déroulée sur la grille.
        XCTAssertTrue(element(app, "explainTip").exists)
        // La fiche s'ouvre par-dessus l'explication, qui garde son étape.
        let step = element(app, "explainProgress").label
        element(app, "explainTechnique").tap()
        XCTAssertTrue(element(app, "techniqueName").waitForExistence(timeout: 5))
        app.buttons["techniqueClose"].firstMatch.tap()
        XCTAssertTrue(element(app, "explainTechnique").waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, "explainProgress").label.hasPrefix(step.components(separatedBy: " sur").first!))
        let walk = app.buttons["explainWalk"].firstMatch
        XCTAssertTrue(walk.waitForExistence(timeout: 5))
        walk.tap()
        XCTAssertTrue(element(app, "explainHypothesis").waitForExistence(timeout: 5))
        for _ in 0..<3 where app.buttons["explainWalkForward"].firstMatch.isEnabled { app.buttons["explainWalkForward"].firstMatch.tap() }
        snap("99d Hypothèse déroulée")
        app.buttons["explainWalkStop"].firstMatch.tap()
        XCTAssertTrue(element(app, "explainBoard").waitForExistence(timeout: 5))
    }

    func test14_LimiteDErreursEtGrilleRatee() {
        // Facile : 5 erreurs tolérées, la sixième rate la grille. Une seule erreur comptée par case tant qu'elle n'a pas
        // reçu son chiffre juste (règle C11) : une erreur dans chacune de six cases différentes.
        let app = launch(prefill: 12)
        element(app, "level-F").tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        var cells = 0
        while !element(app, "failureTitle").exists && cells < 12, let cell = emptyCells(app).first {
            cell.tap()
            for d in 1...9 where !element(app, "failureTitle").exists {
                let key = element(app, "key-\(d)")
                guard key.isEnabled else { continue }
                key.tap()
                // Erreur ou chiffre juste : la case n'est plus vide, on passe à la suivante.
                if !element(app, cell.identifier).label.contains("vide") { break }
            }
            cells += 1
        }
        XCTAssertTrue(element(app, "failureTitle").waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, "failureReason").label.contains("maximum de 5"))
        snap("99e Grille ratée")
        // On peut regarder ses erreurs, puis rouvrir l'écran ; la grille ne se joue plus.
        app.buttons["failureShow"].firstMatch.tap()
        XCTAssertTrue(app.buttons["failureReopen"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(element(app, "eraseButton").isEnabled)
        app.buttons["failureReopen"].firstMatch.tap()
        app.buttons["failureHome"].firstMatch.tap()
        // Pas de victoire comptée ; l'historique la montre comme ratée.
        app.swipeUp()
        app.buttons["Statistiques"].tap()
        let goal = app.staticTexts["Objectif · 0/5 victoires en Facile"]
        for _ in 0..<4 where !goal.isHittable { app.swipeUp() }
        XCTAssertTrue(goal.waitForExistence(timeout: 5))
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["Historique"].tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Ratée'")).firstMatch.waitForExistence(timeout: 5))
    }

    /// Feuille de partage du système ouverte (iOS 26 : bouton Fermer / Close, ou la liste d'activités).
    private func shareSheetShown(_ app: XCUIApplication) -> Bool {
        let close = app.buttons.matching(NSPredicate(format: "label IN %@", ["Fermer", "Close"])).firstMatch
        return app.otherElements["ActivityListView"].waitForExistence(timeout: 6) || close.waitForExistence(timeout: 2)
    }

    private func closeShareSheet(_ app: XCUIApplication) {
        let close = app.buttons.matching(NSPredicate(format: "label IN %@", ["Fermer", "Close"])).firstMatch
        if close.exists { close.tap() } else { app.swipeDown(velocity: .fast) }
        Thread.sleep(forTimeInterval: 1)
    }

    /// Règle 5.6 (audit 04, B1) : dans l'historique, Partager et Supprimer ont un bouton visible (plus seulement l'appui
    /// long et le glissé).
    func test17_HistoriqueBoutonsVisibles() {
        let app = launch(prefill: 1)
        // Une partie terminée…
        element(app, "level-F").tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        XCTAssertTrue(useHint(app))
        XCTAssertTrue(element(app, "completionHome").waitForExistence(timeout: 10))
        element(app, "completionHome").tap()
        // … et une partie en cours.
        element(app, "level-F").tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        element(app, "closeGame").tap()
        app.swipeUp()
        app.buttons["Historique"].tap()

        // Partager : bouton visible à côté de la partie terminée.
        let share = app.buttons["shareGrid"].firstMatch
        XCTAssertTrue(share.waitForExistence(timeout: 5))
        XCTAssertTrue(share.isHittable)
        XCTAssertEqual(share.label, "Partager cette grille")
        XCTAssertGreaterThanOrEqual(share.frame.width, 44)
        XCTAssertGreaterThanOrEqual(share.frame.height, 44)
        XCTAssertGreaterThanOrEqual(app.buttons["replayGrid"].firstMatch.frame.height, 44, "Rejouer : 44 pt")
        snap("100 Historique : Rejouer et Partager visibles")
        share.tap()
        XCTAssertTrue(shareSheetShown(app), "Le bouton Partager doit ouvrir la feuille de partage")
        snap("101 Historique : feuille de partage")
        closeShareSheet(app)

        // Supprimer : « Modifier » dans la barre, puis le bouton rouge de la ligne.
        XCTAssertEqual(app.buttons.matching(identifier: "inProgressEntry").count, 1)
        let edit = app.buttons["editList"].firstMatch
        XCTAssertTrue(edit.waitForExistence(timeout: 5))
        XCTAssertEqual(edit.label, "Modifier")
        edit.tap()
        // Bouton rouge « supprimer » (–) en tête de ligne : il fait apparaître le bouton Supprimer.
        let minus = app.images["minus.circle.fill"].firstMatch
        XCTAssertTrue(minus.waitForExistence(timeout: 5), "Le mode Modifier doit montrer un bouton de suppression")
        snap("102 Historique : mode Modifier")
        minus.tap()
        let confirm = app.buttons["Supprimer"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(app.staticTexts["Aucune partie en cours."].waitForExistence(timeout: 5), "La partie en cours doit être supprimée")
        XCTAssertFalse(app.buttons["editList"].exists, "Plus rien à supprimer : plus de bouton Modifier")
        XCTAssertTrue(app.buttons["historyEntry"].firstMatch.exists, "La partie terminée reste")
    }

    /// Règle 5.6 (audit 04, B1) : dans Mes grilles, Partager et Supprimer ont un bouton visible.
    func test18_MesGrillesBoutonsVisibles() {
        let app = launch()
        app.buttons["Grille partagée"].tap()
        let field = element(app, "codeField")
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("skn1-d-0000-0000-0000-2j\n")
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        element(app, "closeGame").tap()
        app.navigationBars.buttons.firstMatch.tap()
        app.swipeUp()
        app.buttons["Mes grilles"].tap()
        app.buttons["Reçues"].tap()
        XCTAssertTrue(app.staticTexts["Grille partagée · Difficile"].waitForExistence(timeout: 5))

        let share = app.buttons["shareGrid"].firstMatch
        XCTAssertTrue(share.waitForExistence(timeout: 5))
        XCTAssertTrue(share.isHittable)
        XCTAssertGreaterThanOrEqual(share.frame.width, 44)
        snap("103 Mes grilles : Partager visible")
        share.tap()
        XCTAssertTrue(shareSheetShown(app), "Le bouton Partager doit ouvrir la feuille de partage")
        closeShareSheet(app)

        let edit = app.buttons["editList"].firstMatch
        XCTAssertTrue(edit.waitForExistence(timeout: 5))
        edit.tap()
        // Bouton rouge « supprimer » (–) en tête de ligne : il fait apparaître le bouton Supprimer.
        let minus = app.images["minus.circle.fill"].firstMatch
        XCTAssertTrue(minus.waitForExistence(timeout: 5))
        snap("104 Mes grilles : mode Modifier")
        minus.tap()
        let confirm = app.buttons["Supprimer"].firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(app.staticTexts["Les grilles reçues par lien ou par code apparaîtront ici."].waitForExistence(timeout: 5))
    }

    /// Audit 04, I8 et I9 : le bouton qui efface tout dit ce qu'il efface ; un code juste mais incomplet n'est signalé
    /// qu'après la touche Retour.
    func test19_EffacerToutEtCodeIncomplet() {
        let app = launch()
        app.buttons["Réglages"].firstMatch.tap()
        let reset = app.buttons["resetAll"].firstMatch
        for _ in 0..<10 where !(reset.exists && reset.isHittable) { app.swipeUp() }
        XCTAssertEqual(reset.label, "Effacer statistiques, série et parties")
        reset.tap()
        let erase = app.buttons["Tout effacer"].firstMatch
        XCTAssertTrue(erase.waitForExistence(timeout: 5), "Confirmation « Tout effacer »")
        snap("105 Réglages : effacer tout")
        // iPhone : la confirmation est une bulle sans bouton Annuler ; toucher à côté la ferme sans rien effacer.
        let cancel = app.buttons["Annuler"].firstMatch
        if cancel.exists && cancel.isHittable { cancel.tap() } else { app.coordinate(withNormalizedOffset: CGVector(dx: 0.03, dy: 0.6)).tap() }
        XCTAssertFalse(erase.waitForExistence(timeout: 2))
        app.navigationBars.buttons.firstMatch.tap()

        app.buttons["Grille partagée"].tap()
        let field = element(app, "codeField")
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("SKN1-D-1234")
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH 'Code invalide' OR label BEGINSWITH 'Code incomplet' OR label BEGINSWITH 'Code mal'"))
                        .firstMatch.waitForExistence(timeout: 1),
                       "Pas d'erreur pendant la frappe")
        field.typeText("\n")
        let problem = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Code incomplet")).firstMatch
        XCTAssertTrue(problem.waitForExistence(timeout: 5), "Message « Code incomplet » après Retour")
        snap("106 Code incomplet après Retour")
    }

    func test15_ModeDifficileValidationEtScore() {
        // Mode difficile : une grille pleine mais fausse ne dit rien tant qu'on ne la valide pas.
        var app = launch(extra: ["-hardMode", "YES", "-debugFillWithError", "YES"])
        element(app, "level-F").tap()
        let validate = app.buttons["validateButton"].firstMatch
        XCTAssertTrue(validate.waitForExistence(timeout: 30))
        XCTAssertTrue(element(app, "strictMode").exists)
        XCTAssertFalse(element(app, "mistakes").exists, "aucun compteur d'erreurs en mode validation")
        XCTAssertFalse(element(app, "failureTitle").exists)
        validate.tap()
        XCTAssertTrue(element(app, "failureTitle").waitForExistence(timeout: 5))
        XCTAssertTrue(element(app, "failureReason").label.contains("1 chiffre faux"), element(app, "failureReason").label)
        snap("99f Validation ratée")

        // Même mode, grille juste : la validation gagne la partie, et le score s'affiche.
        app = launch(prefill: 1, extra: ["-hardMode", "YES"])
        element(app, "level-F").tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        XCTAssertTrue(useHint(app))
        XCTAssertTrue(app.buttons["validateButton"].firstMatch.waitForExistence(timeout: 10))
        app.buttons["validateButton"].firstMatch.tap()
        XCTAssertTrue(element(app, "completionTitle").waitForExistence(timeout: 10))
        XCTAssertTrue(element(app, "completionScore").waitForExistence(timeout: 30), "le score doit s'afficher")
        snap("99g Score")

        // Grand écran : la partie s'affiche et reste jouable.
        app = launch(prefill: 2, extra: ["-bigScreen", "YES"])
        element(app, "level-F").tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        XCTAssertTrue(element(app, "key-1").exists && element(app, "eraseButton").exists)
        snap("99h Grand écran")
    }

    /// Reprendre une partie abandonnée alors que la même grille est en cours : le joueur choisit, rien n'est perdu sinon.
    func test20_RepriseAvecPartieEnCours() {
        let app = launch(prefill: 30)
        let play = element(app, "dailyPlay")
        XCTAssertTrue(play.waitForExistence(timeout: 10))
        // Première partie : 52 cases, abandonnée.
        play.tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        XCTAssertTrue(useHint(app))
        app.buttons["Plus d'options"].tap()
        XCTAssertTrue(app.buttons["Abandonner la partie"].waitForExistence(timeout: 5))
        app.buttons["Abandonner la partie"].tap()
        let confirm = app.buttons.matching(NSPredicate(format: "label == 'Abandonner'")).firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        // Deuxième partie de la même grille : 53 cases, laissée en cours.
        XCTAssertTrue(play.waitForExistence(timeout: 5))
        play.tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        XCTAssertTrue(useHint(app))
        XCTAssertTrue(useHint(app))
        XCTAssertEqual(emptyCells(app).count, 28)
        element(app, "closeGame").tap()

        let history = app.buttons["Historique"]
        for _ in 0..<4 where !history.isHittable { app.swipeUp() }
        history.tap()
        let row = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Abandonnée'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        let alert = app.alerts["Cette grille est déjà en cours"]

        row.tap()
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(alert.staticTexts.matching(NSPredicate(format: "label CONTAINS '53/81' AND label CONTAINS '52/81'")).firstMatch.exists)
        snap("100 Reprise avec partie en cours")
        alert.buttons["Annuler"].tap()
        XCTAssertTrue(row.waitForExistence(timeout: 5), "Annuler ne change rien")

        row.tap()
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Ouvrir la partie en cours"].tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 10))
        XCTAssertEqual(emptyCells(app).count, 28)
        element(app, "closeGame").tap()

        XCTAssertTrue(row.waitForExistence(timeout: 5), "la partie abandonnée est toujours là")
        row.tap()
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Remplacer par la partie abandonnée"].tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 10))
        XCTAssertEqual(emptyCells(app).count, 29)
    }

    /// Les 3 indices utilisés : le bouton est éteint, sauf si une erreur est en rouge (l'indice qui l'efface est gratuit).
    func test21_IndiceGratuitQuandTousSontUtilises() {
        let app = launch(prefill: 30)
        element(app, "level-F").tap()
        XCTAssertTrue(element(app, "cell-0").waitForExistence(timeout: 30))
        for _ in 0..<3 { XCTAssertTrue(useHint(app)) }
        let hint = element(app, "hintButton")
        XCTAssertFalse(hint.isEnabled)
        sleep(2) // fin des animations
        snap("101 Indices utilises")

        // Un chiffre au hasard dans une case vide, jusqu'à une erreur.
        for cell in emptyCells(app).prefix(4) where !hint.isEnabled {
            cell.tap()
            (1...9).map { element(app, "key-\($0)") }.first(where: \.isEnabled)!.tap()
        }
        XCTAssertTrue(hint.isEnabled)
        XCTAssertEqual(hint.value as? String, "Il y a une erreur")
        sleep(2) // fin des animations
        snap("102 Indice gratuit")
        XCTAssertTrue(useHint(app))
        XCTAssertFalse(hint.isEnabled, "l'erreur est effacée, le bouton s'éteint")
        sleep(2) // fin des animations
        snap("103 Apres indice gratuit")
    }

    /// Un code d'avant 1970 reçu par un lien ne plante pas : message, puis l'app reste utilisable.
    func test22_CodeAvant1970() {
        let app = launch()
        XCTAssertTrue(element(app, "level-F").waitForExistence(timeout: 10))
        app.open(URL(string: "sudokuno://p/SKN1-J-19600101")!)
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 10))
        snap("104 Code avant 1970")
        alert.buttons.firstMatch.tap()
        XCTAssertTrue(element(app, "level-F").waitForExistence(timeout: 5))
    }
}

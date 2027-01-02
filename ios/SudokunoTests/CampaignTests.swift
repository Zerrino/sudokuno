import SudokuKit
import XCTest
@testable import Sudokuno

/// La campagne dans l'app : progression et ouverture, aide, exercice à l'écran, grille de fin de chapitre, sauvegarde, et aucun effet
/// sur le reste (score, statistiques, série, historique, succès).
@MainActor
final class CampaignTests: XCTestCase {
    private var dir: URL!

    override func setUp() async throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("CampaignTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        L10n.apply(.fr)
    }

    override func tearDown() async throws {
        L10n.applyStored()
        try? FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: main.path)
        try? FileManager.default.removeItem(at: dir)
    }

    // MARK: - Outils

    private var main: URL { dir.appendingPathComponent(AppModel.stateFile) }
    private func model() -> AppModel { AppModel(directory: dir) }

    private func draw(_ m: AppModel, _ slot: CampaignSlot) async throws -> ExerciseSession {
        let e = await m.drawExercise(slot)
        return ExerciseSession(try XCTUnwrap(e))
    }

    /// Un exercice dont le coup retire au moins deux candidats : un seul retrait ne le finit pas.
    private func drawTwoRemovals(_ m: AppModel, _ t: Tactic) async throws -> ExerciseSession {
        for _ in 0..<20 {
            let s = try await draw(m, .tactic(t))
            if s.exercise.moves[0].eliminations.count >= 2 { return s }
        }
        throw XCTSkip("aucun exercice à deux retraits")
    }

    /// Le joueur fait ce coup, geste par geste.
    private func make(_ s: ExerciseSession, _ move: CampaignMove, only: Int = .max) {
        for p in move.placements { s.placing = true; s.select(p.cell); s.input(p.digit) }
        for r in move.eliminations.prefix(only) { s.placing = false; s.select(r.cell); s.input(r.digit) }
    }

    /// Réussit le prochain exercice, comme l'écran.
    private func solve(_ m: AppModel, _ slot: CampaignSlot, aided: Bool = false) async throws {
        let s = try await draw(m, slot)
        if aided { s.showNextAid() }
        make(s, s.exercise.moves[0])
        XCTAssertTrue(s.verify().verdict.succeeds)
        m.updateCampaign { $0.finish(s.exercise, aided: s.isAided) }
    }

    private func finishGrid(_ m: AppModel, _ c: Campaign.Chapter) async throws {
        let opened = await m.openCampaignGrid(c)
        let s = CampaignGridSession(try XCTUnwrap(opened))
        for i in 0..<81 where s.game.values[i] == 0 { s.select(i); s.input(s.game.solution[i]) }
        XCTAssertTrue(s.isComplete)
        m.finishCampaignGrid(s.game)
    }

    /// Tout l'état sauf la campagne.
    private func rest(_ s: PersistedState) throws -> NSDictionary {
        var s = s
        s.campaign = nil
        s.campaignGrids = nil
        return try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(s)) as? NSDictionary)
    }

    // MARK: - Progression et ouverture

    /// Un chapitre entier, dans l'ordre que donne le bouton principal. Il ouvre le suivant, et rien d'autre ne change dans l'état.
    func testWholeChapterFollowsTheMainButtonAndTouchesNothingElse() async throws {
        let m = model(), c = Campaign.Chapter.firstSteps, before = try rest(m.state)
        var steps = 0
        loop: while true {
            steps += 1
            XCTAssertLessThan(steps, 60)
            switch m.campaign.next(in: c) {
            case .lesson(let t): m.updateCampaign { $0.readLesson(t) }
            case .exercise(let t): try await solve(m, .tactic(t))
            case .mixed: try await solve(m, .mixed(c))
            case .grid: try await finishGrid(m, c)
            case .finished: break loop
            }
        }
        XCTAssertEqual(steps, 4 + 20 + 5 + 1 + 1)
        XCTAssertTrue(m.campaign.isFinished(c) && m.campaign.isOpen(.firstNotes) && !m.campaign.isOpen(.groups))
        XCTAssertEqual(m.campaign.acquiredInMain, 4)
        XCTAssertEqual(m.campaign.current, .firstNotes)
        XCTAssertEqual(m.campaign.after(in: c), .open(.firstNotes))
        XCTAssertEqual(try rest(m.state), before, "score, statistiques, série, historique et succès intacts")
        XCTAssertTrue(m.state.history.isEmpty && m.state.saved.isEmpty && m.state.stats.isEmpty && m.state.scoredCodes.isEmpty && m.state.achievements.isEmpty)
        // Relu du disque.
        XCTAssertEqual(AppModel(directory: dir).campaign, m.campaign)
    }

    func testMixedExercisesAloneOpenTheNextChapter() async throws {
        let m = model(), slot = CampaignSlot.mixed(.firstSteps)
        for n in 1...5 {
            XCTAssertFalse(m.campaign.isOpen(.firstNotes))
            try await solve(m, slot)
            XCTAssertEqual(m.campaign.after(slot, wasDone: false), n < 5 ? .again : .open(.firstNotes))
        }
        XCTAssertTrue(m.campaign.isOpen(.firstNotes))
        XCTAssertFalse(m.campaign.isFinished(.firstSteps))
        XCTAssertEqual(m.campaign.next(in: .firstSteps), .lesson(.fullHouse), "les leçons restent à faire")
        XCTAssertEqual(m.campaign.current, .firstNotes)
        XCTAssertEqual(m.campaign.after(slot, wasDone: true), .again, "s'entraîner en plus ne fait pas quitter la suite")
    }

    func testWhatFollowsAnExercise() async throws {
        let m = model(), slot = CampaignSlot.tactic(.brokenWing)
        for n in 1...3 {
            try await solve(m, slot)
            XCTAssertEqual(m.campaign.after(slot, wasDone: false), n < 3 ? .again : .go(.lesson(.groupedXChain)))
        }
        XCTAssertEqual(CampaignText.button(.go(.lesson(.fullHouse))), "Leçon : Dernière case")
        // Dernier chapitre : rien ne s'ouvre après.
        XCTAssertNil(Campaign.Chapter.chains.following)
        XCTAssertNil(Campaign.Chapter.masterWings.number)
    }

    // MARK: - Aide

    func testAnAidedExerciseDoesNotCount() async throws {
        let m = model(), slot = CampaignSlot.tactic(.fullHouse)
        try await solve(m, slot, aided: true)
        XCTAssertEqual(m.campaign.guidedDone(.fullHouse), 0)
        let seen = Set(m.campaign.seen.keys)
        XCTAssertEqual(seen.count, 1, "montré : il ne reviendra pas tout de suite")
        let next = try await draw(m, slot)
        XCTAssertFalse(seen.contains(next.exercise.id), "un autre exercice est donné")
        try await solve(m, slot)
        XCTAssertEqual(m.campaign.guidedDone(.fullHouse), 1)
    }

    func testAidsComeInOrderAndTheGuidedZoneIsNotOne() async throws {
        let m = model()
        let guided = try await draw(m, .tactic(.fullHouse))
        XCTAssertTrue(guided.isGuided && !guided.isAided && !guided.zone.isEmpty)
        XCTAssertEqual(guided.aids, [.pattern, .explanation])
        for _ in 0..<2 { try await solve(m, .tactic(.fullHouse)) }
        let solo = try await draw(m, .tactic(.fullHouse))
        XCTAssertTrue(!solo.isGuided && solo.zone.isEmpty && solo.patternPaint == nil)
        solo.showNextAid()
        XCTAssertTrue(solo.isAided && !solo.zone.isEmpty && solo.patternPaint == nil && !solo.isOver)
        solo.showNextAid()
        XCTAssertNotNil(solo.patternPaint)
        XCTAssertFalse(solo.isOver)
        solo.showNextAid()
        XCTAssertTrue(solo.isOver, "l'explication donne la réponse : l'exercice est fini")
        XCTAssertNil(solo.nextAid)
        XCTAssertTrue(CampaignText.over(solo).text.contains("ne compte pas"))
    }

    // MARK: - Un exercice

    /// Les six verdicts, avec leur phrase. Seul un vrai tort parle d'erreur.
    func testVerdictSentences() async throws {
        let s = try await drawTwoRemovals(model(), .nakedPair), e = s.exercise, move = e.moves[0]
        func said(_ make: () -> Void) -> (CampaignJudgement.Verdict, String) {
            while s.hasChanges { s.undo() }
            make()
            let j = s.verify()
            return (j.verdict, CampaignText.verdict(j, s).spoken)
        }
        var sentences: [String] = []
        func check(_ v: CampaignJudgement.Verdict, _ start: String, _ make: () -> Void) {
            let (got, text) = said(make)
            XCTAssertEqual(got, v)
            XCTAssertTrue(text.hasPrefix(start), text)
            sentences.append(text)
        }
        check(.nothing, "Rien à vérifier") {}
        let cell = move.eliminations[0].cell
        check(.wrong, "Il y a une erreur. Un candidat retiré est le bon chiffre") { s.placing = false; s.select(cell); s.input(e.solution[cell]) }
        check(.wrong, "Il y a une erreur. Un chiffre posé") {
            s.placing = true; s.select(cell); s.input(Sudoku.digits(e.practice.candidates[cell]).first { $0 != e.solution[cell] }!)
        }
        let free = (0..<81).first { c in
            e.practice.values[c] == 0 && CampaignJudge.judge(placements: [Placement(c, e.solution[c])], eliminations: [], moves: e.moves, candidates: e.practice.candidates, solution: e.solution).verdict == .unrelated
        }!
        check(.unrelated, "Juste, mais ce n'est pas le coup demandé") { s.placing = true; s.select(free); s.input(e.solution[free]) }
        check(.incomplete, "Bon début, pas fini. Il reste des candidats à retirer.") { make(s, move, only: 1) }
        XCTAssertFalse(s.isOver)
        check(.asked, "Réussi. C'est le coup demandé.") { make(s, move) }
        XCTAssertTrue(s.isOver)
        XCTAssertEqual(Set(sentences).count, sentences.count)
        for t in sentences where !t.hasPrefix("Il y a une erreur") { XCTAssertFalse(t.lowercased().contains("erreur") || t.lowercased().contains("faux"), t) }
    }

    /// « Autrement » : la technique utilisée est nommée.
    func testAnotherMoveSaysWhichTechnique() async throws {
        let m = model()
        for _ in 0..<20 {
            let s = try await draw(m, .tactic(.skyscraper)), e = s.exercise
            guard let other = e.moves.dropFirst().first(where: {
                CampaignJudge.judge(placements: $0.placements, eliminations: $0.eliminations, moves: e.moves, candidates: e.practice.candidates, solution: e.solution).verdict == .other
            }) else { continue }
            make(s, other)
            let j = s.verify()
            XCTAssertEqual(j.verdict, .other)
            XCTAssertTrue(CampaignText.verdict(j, s).text.contains("Technique utilisée : Gratte-ciel"))
            return
        }
        XCTFail("aucun exercice à deux coups")
    }

    func testGesturesUndoAndCandidates() async throws {
        let s = try await drawTwoRemovals(model(), .pointing), e = s.exercise
        let r = e.moves[0].eliminations[0], fixed = (0..<81).first { e.practice.values[$0] != 0 }!
        XCTAssertFalse(s.accepts(r.digit), "aucune case choisie")
        s.select(fixed)
        XCTAssertFalse((1...9).contains { s.accepts($0) })
        s.select(r.cell)
        for d in UInt8(1)...9 { XCTAssertEqual(s.accepts(d), e.practice.candidates[r.cell] & Sudoku.bit(d) != 0) }
        s.input(r.digit)
        XCTAssertEqual(s.candidates(r.cell), e.practice.candidates[r.cell] & ~Sudoku.bit(r.digit))
        s.input(r.digit)
        XCTAssertEqual(s.candidates(r.cell), e.practice.candidates[r.cell], "le même geste remet le candidat")
        s.undo()
        XCTAssertEqual(s.removed[r.cell], Sudoku.bit(r.digit))
        _ = s.verify()
        XCTAssertNotNil(s.judgement)
        s.input(r.digit)
        XCTAssertNil(s.judgement, "la réponse ne vaut plus après un geste")
        _ = s.verify()
        s.undo()
        XCTAssertNil(s.judgement, "ni après une annulation")
        s.undo()
        XCTAssertFalse(s.hasChanges)
        // Poser masque les candidats de la case, annuler les rend.
        s.placing = true
        s.input(e.solution[r.cell])
        XCTAssertEqual(s.candidates(r.cell), 0)
        s.undo()
        XCTAssertEqual(s.candidates(r.cell), e.practice.candidates[r.cell])
    }

    /// Chapitre 1 : aucun candidat, même dans l'explication. Un mélange ne trahit ni le nom, ni le geste.
    func testNothingIsGivenAway() async throws {
        let m = model(), s = try await draw(m, .mixed(.firstSteps))
        XCTAssertTrue(s.placing && !s.exercise.showsCandidates)
        XCTAssertTrue((0..<81).allSatisfy { s.candidates($0) == 0 })
        XCTAssertEqual(s.step.candidates.count { $0 != 0 }, 1)
        for _ in 0..<12 {
            let x = try await draw(m, .mixed(.oneSolution))
            XCTAssertFalse(x.placing, "« Poser » d'office désignerait BUG+1")
            XCTAssertFalse(CampaignText.instruction(x).contains(x.exercise.tactic.name))
            XCTAssertFalse(CampaignText.verdict(x.verify(), x).spoken.contains(x.exercise.tactic.name))
        }
        let bug = try await draw(m, .tactic(.bugPlusOne))
        XCTAssertTrue(bug.placing)
    }

    /// Chaque technique a une consigne et trois aides écrites, sans dire la case quand le coup pose un chiffre au chapitre 1.
    func testEveryTacticHasInstructionsAndAids() async throws {
        for c in Campaign.Chapter.allCases {
            XCTAssertEqual(c.name, c.title)
            for t in c.tactics {
                let e = try XCTUnwrap(CampaignBank.shared.exercise(t, role: c.isMaster ? .solo : .guided, progress: CampaignProgress(), seed: 3))
                let s = ExerciseSession(e)
                XCTAssertFalse(CampaignText.instruction(s).isEmpty)
                while let a = s.nextAid, a != .explanation {
                    s.showNextAid()
                    let note = try XCTUnwrap(CampaignText.aid(s))
                    XCTAssertFalse(note.text.isEmpty || note.text.contains("%"), "\(t)")
                    if t.isPlacement { XCTAssertFalse(note.text.contains(StepText.cell(e.step.placements[0].cell)), "\(t) : \(note.text)") }
                }
                XCTAssertFalse(s.patternPaint?.showsResult ?? true, "\(t) : l'aide 2 ne montre pas le résultat")
            }
        }
    }

    // MARK: - Grille de fin de chapitre

    /// L'aide seule finit chaque grille, avec les techniques déjà vues, sans jamais révéler un chiffre ni se répéter.
    func testAidSolvesEveryChapterGridWithLearnedTacticsOnly() async throws {
        for c in Campaign.main {
            let g = try XCTUnwrap(CampaignBank.shared.grid(c, progress: CampaignProgress(), seed: 11))
            let s = CampaignGridSession(CampaignGridGame(g))
            XCTAssertEqual(s.game.notes.contains { $0 != 0 }, c.showsCandidates)
            var used = Set<Tactic>(), moves = 0
            while !s.isComplete {
                await s.showAid()
                guard case .step(let b) = s.aid, let step = b.step else { return XCTFail("\(c) : pas de coup expliqué") }
                used.insert(step.tactic)
                let before = s.game
                s.applyAid()
                XCTAssertNotEqual(s.game, before, "\(c) \(step.tactic) : l'aide ne change rien")
                moves += 1
                XCTAssertLessThan(moves, 400)
                if moves >= 400 { return }
            }
            XCTAssertTrue(used.isSubset(of: c.learned), "\(c)")
            XCTAssertFalse(used.isDisjoint(with: c.tactics), "\(c) : une technique du chapitre sert")
        }
    }

    func testGridAidStartsWithTheMistake() async throws {
        let g = try XCTUnwrap(CampaignBank.shared.grid(.firstNotes, progress: CampaignProgress(), seed: 5))
        let s = CampaignGridSession(CampaignGridGame(g))
        let i = (0..<81).first { g.givens[$0] == 0 }!, good = g.solution[i], notes = s.game.notes
        // Une note juste effacée.
        s.notesMode = true
        s.select(i); s.input(good)
        await s.showAid()
        guard case .wrongNote(i) = s.aid else { return XCTFail() }
        s.applyAid()
        XCTAssertEqual(s.game.notes, notes)
        // Un chiffre faux, effacé par l'aide ; ses candidats reviennent.
        s.notesMode = false
        s.select(i); s.input(good % 9 + 1)
        XCTAssertTrue(s.isWrong(i))
        XCTAssertEqual((0..<81).filter { s.game.notes[$0] != notes[$0] }, [i], "un chiffre faux n'efface pas les notes des autres")
        await s.showAid()
        guard case .wrongDigit(i) = s.aid else { return XCTFail() }
        s.applyAid()
        XCTAssertEqual(s.game.values, g.givens.cells)
        XCTAssertEqual(s.game.notes, notes)
        // Un chiffre juste, puis annulé.
        s.select(i); s.input(good)
        XCTAssertTrue(Sudoku.peers[i].allSatisfy { s.game.notes[$0] & Sudoku.bit(good) == 0 })
        s.undo()
        XCTAssertEqual(s.game.notes, notes)
    }

    func testGridResumesThenCountsOnce() async throws {
        let m = model()
        let opened = await m.openCampaignGrid(.firstSteps)
        let s = CampaignGridSession(try XCTUnwrap(opened))
        s.onChange = { [weak m, weak s] in m!.saveCampaignGrid(s!.game) }
        let i = s.game.values.firstIndex(of: 0)!
        s.select(i); s.input(s.game.solution[i])
        let again = AppModel(directory: dir)
        let resumed = await again.openCampaignGrid(.firstSteps)
        XCTAssertEqual(resumed, s.game, "reprise au même endroit")
        XCTAssertEqual(again.campaign.seen.values.reduce(0, +), 1, "une reprise n'est pas un nouveau tirage")
        try await finishGrid(again, .firstSteps)
        XCTAssertNil(again.campaignGrid(.firstSteps))
        XCTAssertEqual(again.campaign.gridsDone(.firstSteps), 1)
        XCTAssertTrue(again.state.history.isEmpty && again.state.saved.isEmpty && again.state.stats.isEmpty)
        // Même compte que le moteur sur un tirage direct.
        let g = try XCTUnwrap(CampaignBank.shared.grid(.wings, progress: CampaignProgress(), seed: 2))
        var direct = CampaignProgress()
        direct.finish(g)
        XCTAssertEqual(CampaignProgress().crediting(CampaignGridGame(g)), direct)
    }

    // MARK: - Sauvegarde

    /// Sauvegarde d'avant la campagne : lue, et rien n'est ajouté tant que le joueur n'y entre pas.
    func testOldSaveIsReadable() throws {
        var old = PersistedState()
        old.scoredCodes = ["x": 42]
        try JSONEncoder().encode(old).write(to: main)
        let text = try String(contentsOf: main, encoding: .utf8)
        XCTAssertFalse(text.contains("campaign"))
        let m = model()
        XCTAssertEqual(m.state.scoredCodes, ["x": 42])
        XCTAssertNil(m.state.campaign)
        XCTAssertEqual(m.campaign, CampaignProgress())
        XCTAssertNil(m.storageNotice)
    }

    /// Une campagne illisible ne fait pas perdre le reste.
    func testDamagedCampaignKeepsEverythingElse() throws {
        var s = PersistedState()
        s.scoredCodes = ["x": 42]
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: JSONEncoder().encode(s)) as? [String: Any])
        json["campaign"] = "abîmé"
        json["campaignGrids"] = ["firstSteps": ["id": 3], "wings": [:]] as [String: Any]
        try JSONSerialization.data(withJSONObject: json).write(to: main)
        let m = model()
        XCTAssertNil(m.storageNotice)
        XCTAssertEqual(m.state.scoredCodes, ["x": 42])
        XCTAssertEqual(m.campaign, CampaignProgress())
        XCTAssertNil(m.campaignGrid(.firstSteps))
    }

    /// Une grille enregistrée incohérente est laissée de côté.
    func testInvalidSavedGridIsIgnored() async throws {
        let m = model()
        let opened = await m.openCampaignGrid(.wings)
        var game = try XCTUnwrap(opened)
        XCTAssertTrue(game.isValid)
        game.values.removeLast()
        m.saveCampaignGrid(game)
        XCTAssertNil(AppModel(directory: dir).campaignGrid(.wings))
    }

    /// Sauvegarde illisible au lancement, campagne jouée en attendant : les deux se réunissent.
    func testBlockedStorageMergesTheCampaign() async throws {
        let first = model()
        try await solve(first, .tactic(.fullHouse))
        let opened = await first.openCampaignGrid(.firstSteps)
        var game = try XCTUnwrap(opened)
        let i = game.values.firstIndex(of: 0)!
        game.values[i] = game.solution[i]
        XCTAssertEqual(game.placed, 1, "sans compter les chiffres de départ")
        first.saveCampaignGrid(game)
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: main.path)
        let m = model()
        XCTAssertTrue(m.storageBlocked)
        try await solve(m, .tactic(.pointing))
        _ = await m.openCampaignGrid(.firstSteps)
        _ = await m.openCampaignGrid(.wings)
        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: main.path)
        _ = m.retryStorage()
        XCTAssertFalse(m.storageBlocked)
        XCTAssertEqual(m.campaign.guidedDone(.fullHouse), 1)
        XCTAssertEqual(m.campaign.guidedDone(.pointing), 1)
        XCTAssertEqual(m.campaignGrid(.firstSteps), game, "la grille la plus avancée reste")
        XCTAssertNotNil(m.campaignGrid(.wings))
    }

    func testResetErasesTheCampaign() async throws {
        let m = model()
        try await solve(m, .tactic(.fullHouse))
        m.resetStatistics()
        XCTAssertEqual(m.campaign, CampaignProgress())
    }

    /// Un seul chapitre fermé dit tout ; les autres disent après lequel ils s'ouvrent.
    func testChapterStates() {
        let p = CampaignProgress()
        XCTAssertEqual(CampaignText.state(.firstSteps, p), "Techniques acquises : 0 sur 4")
        XCTAssertEqual(CampaignText.state(.firstNotes, p), "Fermé. Pour l'ouvrir, finis le chapitre 1, ou réussis seulement ses 5 exercices mélangés.")
        XCTAssertEqual(CampaignText.state(.chains, p, reason: false), "Fermé. S'ouvre après le chapitre 8.")
        XCTAssertEqual(CampaignText.state(.masterFish, p), "Techniques acquises : 0 sur 11")
    }
}

import SudokuKit
import XCTest
@testable import Sudokuno

/// Problème 5 : un fichier d'état illisible n'est jamais écrasé en silence.
@MainActor
final class PersistenceTests: XCTestCase {
    private var dir: URL!
    private var main: URL { dir.appendingPathComponent(AppModel.stateFile) }
    private var backup: URL { dir.appendingPathComponent(AppModel.backupFile) }

    override func setUp() async throws {
        dir = FileManager.default.temporaryDirectory.appendingPathComponent("PersistenceTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    override func tearDown() async throws { try? FileManager.default.removeItem(at: dir) }

    /// État réel écrit par la 1.0.16 (une partie Difficile en cours).
    private func realState() throws -> Data {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "state-1.0.16", withExtension: "json"))
        return try Data(contentsOf: url)
    }

    private func files() -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: dir.path)) ?? []).sorted()
    }

    func testRealStateFrom1016Loads() throws {
        try realState().write(to: main)
        let model = AppModel(directory: dir)
        XCTAssertNil(model.storageNotice)
        XCTAssertEqual(model.state.saved.count, 1)
        XCTAssertEqual(model.state.stats[.difficile]?.started, 1)
        XCTAssertNotNil(model.state.saved["SKN1-D-4S76-T5ED-727N-HX"])
    }

    /// Champs inconnus (version plus récente) et champs facultatifs absents (version plus ancienne) : rien ne casse.
    func testUnknownAndMissingFieldsDecode() throws {
        var json = try XCTUnwrap(JSONSerialization.jsonObject(with: realState()) as? [String: Any])
        json["champFutur"] = ["a": 1]
        var saved = try XCTUnwrap(json["saved"] as? [String: Any])
        var game = try XCTUnwrap(saved["SKN1-D-4S76-T5ED-727N-HX"] as? [String: Any])
        game["autreChampFutur"] = true
        game["challenge"] = ["seconds": 402, "hints": 1]
        game.removeValue(forKey: "moves")
        game.removeValue(forKey: "strict")
        saved["SKN1-D-4S76-T5ED-727N-HX"] = game
        json["saved"] = saved
        json.removeValue(forKey: "scoredCodes")
        json.removeValue(forKey: "receivedGrids")
        try JSONSerialization.data(withJSONObject: json).write(to: main)
        let model = AppModel(directory: dir)
        XCTAssertNil(model.storageNotice)
        let g = try XCTUnwrap(model.state.saved["SKN1-D-4S76-T5ED-727N-HX"])
        XCTAssertNil(g.moves)
        XCTAssertEqual(g.challenge, Challenge(seconds: 402, hints: 1))
        XCTAssertEqual(model.state.stats[.difficile]?.started, 1)
    }

    /// Reproduction de l'audit : fichier tronqué à 300 octets, sans copie de secours.
    func testTruncatedFileIsKeptAndPlayerIsTold() throws {
        let truncated = try realState().prefix(300)
        try truncated.write(to: main)
        let model = AppModel(directory: dir)
        guard case .unreadable(let kept) = model.storageNotice else { return XCTFail("le joueur doit être prévenu") }
        XCTAssertTrue(kept.hasPrefix("sudokuno-state.damaged-"), kept)
        XCTAssertEqual(try Data(contentsOf: dir.appendingPathComponent(kept)), Data(truncated), "fichier abîmé gardé tel quel")
        XCTAssertTrue(model.state.saved.isEmpty)

        // L'app continue : plusieurs sauvegardes n'écrasent jamais le fichier mis de côté.
        model.recordCreated(PuzzleCode(string: "SKN1-D-0000-0003-NQK8-NN")!)
        model.persist()
        model.persist()
        XCTAssertEqual(try Data(contentsOf: dir.appendingPathComponent(kept)), Data(truncated))
        XCTAssertTrue(files().contains(AppModel.stateFile))
        XCTAssertTrue(files().contains(AppModel.backupFile))

        // Relance : plus de message (prévenu une seule fois).
        XCTAssertNil(AppModel(directory: dir).storageNotice)
    }

    /// Fichier principal illisible, copie de secours lisible : on reprend la copie et on le dit.
    func testBackupIsUsedWhenMainIsUnreadable() throws {
        try realState().write(to: backup)
        try realState().prefix(300).write(to: main)
        let model = AppModel(directory: dir)
        XCTAssertEqual(model.storageNotice, .restoredFromBackup)
        XCTAssertEqual(model.state.saved.count, 1)
        XCTAssertTrue(files().contains { $0.hasPrefix("sudokuno-state.damaged-") })
    }

    /// Rotation : après une sauvegarde, la copie de secours est l'état précédent, lisible.
    func testPersistRotatesTheBackup() throws {
        try realState().write(to: main)
        let model = AppModel(directory: dir)
        model.recordCreated(PuzzleCode(string: "SKN1-D-0000-0003-NQK8-NN")!)
        let previous = try JSONDecoder().decode(PersistedState.self, from: Data(contentsOf: backup))
        XCTAssertTrue(previous.created.isEmpty, "la copie est l'état d'avant")
        let current = try JSONDecoder().decode(PersistedState.self, from: Data(contentsOf: main))
        XCTAssertEqual(current.created.count, 1)
        XCTAssertFalse(files().contains { $0.hasSuffix(".new") })

        // Arrêt entre les deux renommages : seul le fichier de secours existe, il est repris sans message.
        try FileManager.default.removeItem(at: main)
        let restarted = AppModel(directory: dir)
        XCTAssertNil(restarted.storageNotice)
        XCTAssertEqual(restarted.state.saved.count, 1)
    }
}

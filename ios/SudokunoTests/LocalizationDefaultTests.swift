import Foundation
import XCTest
@testable import Sudokuno

/// L'anglais est la langue par défaut : valeurs initiales, région de développement et repli d'un texte manquant.
@MainActor
final class LocalizationDefaultTests: XCTestCase {
    private let dir = FileManager.default.temporaryDirectory.appendingPathComponent("L10nTests-\(UUID().uuidString)")

    /// Dossier .lproj factice contenant `strings` (Localizable.strings) et éventuellement un pluriel (stringsdict).
    private func fakeBundle(_ code: String, _ strings: [String: String], plural: (key: String, one: String, other: String)? = nil) throws -> Bundle {
        let dir = dir
        addTeardownBlock { try? FileManager.default.removeItem(at: dir) }
        let lproj = dir.appendingPathComponent("\(code).lproj")
        try FileManager.default.createDirectory(at: lproj, withIntermediateDirectories: true)
        try PropertyListSerialization.data(fromPropertyList: strings, format: .xml, options: 0)
            .write(to: lproj.appendingPathComponent("Localizable.strings"))
        if let plural {
            let dict: [String: Any] = [plural.key: [
                "NSStringLocalizedFormatKey": "%#@n@",
                "n": ["NSStringFormatSpecTypeKey": "NSStringPluralRuleType", "NSStringFormatValueTypeKey": "lld",
                      "one": plural.one, "other": plural.other],
            ]]
            try PropertyListSerialization.data(fromPropertyList: dict, format: .xml, options: 0)
                .write(to: lproj.appendingPathComponent("Localizable.stringsdict"))
        }
        return try XCTUnwrap(Bundle(path: lproj.path))
    }

    func testDefaultLanguageIsEnglish() throws {
        XCTAssertEqual(L10n.defaultCode, "en")
        let fallback = try XCTUnwrap(L10n.fallbackBundle, "en.lproj absent de l'app")
        XCTAssertEqual(fallback.bundleURL.lastPathComponent, "en.lproj")
        XCTAssertEqual(Bundle.main.developmentLocalization, "en")
        XCTAssertEqual(Bundle.main.object(forInfoDictionaryKey: "CFBundleDevelopmentRegion") as? String, "en")
    }

    func testMissingTextFallsBackToEnglishThenFrenchKey() throws {
        let nl = try fakeBundle("nl", ["Bonjour": "Hallo"])
        let en = try fakeBundle("en", ["Bonjour": "Hello", "Seulement en anglais": "English only"])

        XCTAssertEqual(L10n.lookup("Bonjour", bundle: nl, code: "nl", fallback: en).text, "Hallo")
        let english = L10n.lookup("Seulement en anglais", bundle: nl, code: "nl", fallback: en)
        XCTAssertEqual(english.text, "English only")
        XCTAssertEqual(english.locale.identifier, "en")
        let none = L10n.lookup("Nulle part", bundle: nl, code: "nl", fallback: en)
        XCTAssertEqual(none.text, "Nulle part")
        XCTAssertEqual(none.locale.identifier, "fr")
    }

    func testFrenchNeverFallsBackToEnglish() throws {
        let fr = try fakeBundle("fr", [:])
        let en = try fakeBundle("en", ["Seulement en anglais": "English only"])
        XCTAssertEqual(L10n.lookup("Seulement en anglais", bundle: fr, code: "fr", fallback: en).text, "Seulement en anglais")
    }

    func testEnglishFallbackUsesEnglishPluralRule() throws {
        let nl = try fakeBundle("nl", [:])
        let en = try fakeBundle("en", [:], plural: ("%lld grille(s)", "%lld grid", "%lld grids"))
        let found = L10n.lookup("%lld grille(s)", bundle: nl, code: "nl", fallback: en)
        // Règle anglaise : 0 → « other » (la règle française donnerait « one »).
        XCTAssertEqual(String(format: found.text, locale: found.locale, 0), "0 grids")
        XCTAssertEqual(String(format: found.text, locale: found.locale, 1), "1 grid")
        XCTAssertEqual(String(format: found.text, locale: found.locale, 2), "2 grids")
    }

    func testRealEnglishCatalogIsTheFallback() throws {
        let en = try XCTUnwrap(L10n.fallbackBundle)
        let empty = try fakeBundle("nl", [:])
        let key = "Langue de l'appareil"
        let english = en.localizedString(forKey: key, value: nil, table: nil)
        XCTAssertNotEqual(english, key)
        XCTAssertEqual(L10n.lookup(key, bundle: empty, code: "nl", fallback: en).text, english)

        // Pluriel du vrai catalogue en repli anglais : règle anglaise (0 → pluriel).
        let plural = L10n.lookup("%lld chiffres", bundle: empty, code: "nl", fallback: en)
        XCTAssertEqual(String(format: plural.text, locale: plural.locale, 0), "0 numbers")
        XCTAssertEqual(String(format: plural.text, locale: plural.locale, 1), "1 number")
    }

    func testSystemResolutionUnchanged() {
        XCTAssertEqual(L10n.resolveSystem(["fr-FR"]), "fr")
        XCTAssertEqual(L10n.resolveSystem(["de-DE"]), "en")
        XCTAssertEqual(L10n.resolveSystem([]), "en")
        XCTAssertEqual(L10n.resolveSystem(["de-DE", "nl-NL", "fr-FR"]), "nl")
        XCTAssertEqual(L10n.resolveSystem(["pt-BR"]), "pt-PT")
        XCTAssertEqual(L10n.resolveSystem(["zh-Hans-CN"]), "zh-Hans")
    }

    func testApplyKeepsChosenLanguage() {
        defer { L10n.applyStored() }
        L10n.apply(.fr)
        XCTAssertEqual(L10n.code, "fr")
        XCTAssertEqual(L("Langue de l'appareil"), "Langue de l'appareil")
        L10n.apply(.en)
        XCTAssertEqual(L10n.code, "en")
        XCTAssertEqual(L("Langue de l'appareil"), L10n.fallbackBundle?.localizedString(forKey: "Langue de l'appareil", value: nil, table: nil))
    }
}

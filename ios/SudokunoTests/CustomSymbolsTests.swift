import SwiftUI
import UIKit
import XCTest
@testable import Sudokuno

/// Sets personnels, import d'images et de SVG, couleurs des chiffres, notes en symboles.
@MainActor
final class CustomSymbolsTests: XCTestCase {
    private var root: URL!

    override func setUp() async throws {
        root = FileManager.default.temporaryDirectory.appendingPathComponent("CustomSymbolsTests-\(UUID().uuidString)")
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: root)
    }

    private func png(width: Int, height: Int, color: UIColor = .systemTeal, transparent: Bool = false) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = !transparent
        return UIGraphicsImageRenderer(size: CGSize(width: width, height: height), format: format).pngData { ctx in
            color.setFill()
            if transparent {
                UIBezierPath(ovalIn: CGRect(x: width / 4, y: height / 4, width: width / 2, height: height / 2)).fill()
            } else {
                ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
            }
        }
    }

    private func stored(_ data: Data) throws -> Data {
        let image = try SymbolImport.decode(data)
        return SymbolImport.png(image, crop: SymbolImport.centerSquare(image))
    }

    // MARK: - Stockage

    func testSetIsStoredAndReloaded() throws {
        let library = CustomSymbolLibrary(root: root)
        let info = try library.create(name: "Famille")
        for d in 1...9 { library.setImage(info.id, digit: d, png: try stored(png(width: 300 + d, height: 200, transparent: true))) }
        let reloaded = CustomSymbolLibrary(root: root)
        XCTAssertEqual(reloaded.sets.map(\.name), ["Famille"])
        let images = try XCTUnwrap(reloaded.images(info.id))
        XCTAssertEqual(images.images.count, 9)
        XCTAssertEqual(images.images[0].size, CGSize(width: 256, height: 256))
        // Transparence conservée : coin vide.
        let cg = try XCTUnwrap(images.images[0].cgImage)
        XCTAssertTrue([.premultipliedLast, .premultipliedFirst, .last, .first].contains(cg.alphaInfo))
        reloaded.rename(info.id, to: "  Chats de mamie ")
        XCTAssertEqual(CustomSymbolLibrary(root: root).sets.first?.name, "Chats de mamie")
        reloaded.delete(info.id)
        XCTAssertTrue(CustomSymbolLibrary(root: root).sets.isEmpty)
    }

    func testIncompleteSetIsNotSelectable() throws {
        let library = CustomSymbolLibrary(root: root)
        let info = try library.create(name: "Moitié")
        for d in 1...7 { library.setImage(info.id, digit: d, png: try stored(png(width: 64, height: 64))) }
        XCTAssertNil(library.images(info.id))
        XCTAssertEqual(library.missingCount(info.id), 2)
        // Choisi malgré tout (réglage ancien, fichiers effacés) : retour aux chiffres au lancement.
        let defaults = try XCTUnwrap(UserDefaults(suiteName: "CustomSymbolsTests"))
        defaults.set(CustomSymbolLibrary.settingValue(info.id), forKey: SettingKey.symbolSet)
        library.validateSelection(defaults)
        XCTAssertEqual(defaults.string(forKey: SettingKey.symbolSet), "digits")
        defaults.set("custom:inconnu", forKey: SettingKey.symbolSet)
        library.validateSelection(defaults)
        XCTAssertEqual(defaults.string(forKey: SettingKey.symbolSet), "digits")
        defaults.removePersistentDomain(forName: "CustomSymbolsTests")
    }

    func testMaximumTenSets() throws {
        let library = CustomSymbolLibrary(root: root)
        for k in 1...10 { try library.create(name: "S\(k)") }
        XCTAssertThrowsError(try library.create(name: "S11")) { XCTAssertEqual($0 as? SymbolImportError, .tooManySets) }
    }

    func testCorruptFiles() throws {
        let library = CustomSymbolLibrary(root: root)
        let info = try library.create(name: "Abîmé")
        for d in 1...9 { library.setImage(info.id, digit: d, png: try stored(png(width: 64, height: 64))) }
        // Fichier abîmé sur le disque : le set redevient incomplet, sans planter.
        try Data("pas une image".utf8).write(to: root.appendingPathComponent(info.id).appendingPathComponent("3.png"))
        let reloaded = CustomSymbolLibrary(root: root)
        XCTAssertNil(reloaded.images(info.id))
        XCTAssertEqual(reloaded.missingCount(info.id), 1)
        // meta.json illisible : le set est ignoré.
        try Data("{".utf8).write(to: root.appendingPathComponent(info.id).appendingPathComponent("meta.json"))
        XCTAssertTrue(CustomSymbolLibrary(root: root).sets.isEmpty)
        // Import d'un fichier qui n'est pas une image.
        XCTAssertThrowsError(try SymbolImport.decode(Data("GIF89a…".utf8))) { XCTAssertEqual($0 as? SymbolImportError, .unreadable) }
        XCTAssertThrowsError(try SymbolImport.decode(Data(count: SymbolImport.maxFileBytes + 1))) {
            XCTAssertEqual($0 as? SymbolImportError, .fileTooBig)
        }
    }

    func testHugeImageIsReduced() throws {
        let big = png(width: 6000, height: 4000)
        let image = try SymbolImport.decode(big)
        XCTAssertEqual(max(image.width, image.height), SymbolImport.workingSide)
        let out = SymbolImport.png(image, crop: SymbolImport.centerSquare(image))
        XCTAssertEqual(UIImage(data: out)?.size, CGSize(width: 256, height: 256))
        // Plus de 16 000 pixels de côté : refusé avant tout décodage.
        XCTAssertThrowsError(try SymbolImport.decode(png(width: 16_500, height: 4))) {
            XCTAssertEqual($0 as? SymbolImportError, .tooManyPixels)
        }
    }

    // MARK: - SVG

    private let cleanSVG = ##"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100"><defs><linearGradient id="g"><stop offset="0" stop-color="#f00"/><stop offset="1" stop-color="#00f"/></linearGradient></defs><circle cx="50" cy="50" r="40" fill="url(#g)"/></svg>"##

    func testUnsafeSVGIsRefused() {
        let bad = [
            #"<svg xmlns="http://www.w3.org/2000/svg"><script>alert(1)</script><rect width="10" height="10"/></svg>"#,
            #"<svg xmlns="http://www.w3.org/2000/svg" onload="alert(1)"><rect width="10" height="10"/></svg>"#,
            #"<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink"><image xlink:href="https://example.com/a.png"/></svg>"#,
            #"<svg xmlns="http://www.w3.org/2000/svg"><use href="file:///etc/passwd#x"/></svg>"#,
            #"<svg xmlns="http://www.w3.org/2000/svg"><rect fill="url(https://example.com/p.svg#p)" width="9" height="9"/></svg>"#,
            #"<svg xmlns="http://www.w3.org/2000/svg"><style>@import url(https://example.com/a.css);</style></svg>"#,
            #"<?xml version="1.0"?><!DOCTYPE svg [<!ENTITY x SYSTEM "file:///etc/passwd">]><svg xmlns="http://www.w3.org/2000/svg"><text>&x;</text></svg>"#,
            #"<svg xmlns="http://www.w3.org/2000/svg"><foreignObject><iframe src="https://example.com"/></foreignObject></svg>"#,
            #"<svg xmlns="http://www.w3.org/2000/svg"><a href="javascript:alert(1)"><rect width="9" height="9"/></a></svg>"#,
        ]
        for svg in bad {
            XCTAssertThrowsError(try SVGCheck.check(Data(svg.utf8)), svg) { XCTAssertEqual($0 as? SymbolImportError, .unsafeSVG, svg) }
        }
        XCTAssertNoThrow(try SVGCheck.check(Data(cleanSVG.utf8)))
        XCTAssertThrowsError(try SVGCheck.check(Data(count: SVGCheck.maxBytes + 1))) { XCTAssertEqual($0 as? SymbolImportError, .fileTooBig) }
        XCTAssertThrowsError(try SVGCheck.check(Data("pas du svg".utf8))) { XCTAssertEqual($0 as? SymbolImportError, .unreadable) }
    }

    func testSVGIsRasterizedOnceWithTransparency() async throws {
        let image = try await SVGRasterizer.rasterize(Data(cleanSVG.utf8))
        XCTAssertEqual(image.size, CGSize(width: 512, height: 512))
        let decoded = try SymbolImport.decode(try XCTUnwrap(image.pngData()))
        let corner = pixel(decoded, x: 2, y: 2)
        let center = pixel(decoded, x: decoded.width / 2, y: decoded.height / 2)
        XCTAssertEqual(corner.a, 0, "coin transparent")
        XCTAssertGreaterThan(center.a, 200, "le cercle est dessiné")
        await assertThrows(.unsafeSVG) { try await SVGRasterizer.rasterize(Data(#"<svg xmlns="http://www.w3.org/2000/svg"><script>1</script></svg>"#.utf8)) }
    }

    private func assertThrows(_ expected: SymbolImportError, _ body: () async throws -> UIImage) async {
        do {
            _ = try await body()
            XCTFail("aurait dû échouer")
        } catch {
            XCTAssertEqual(error as? SymbolImportError, expected)
        }
    }

    private func pixel(_ image: CGImage, x: Int, y: Int) -> (r: UInt8, g: UInt8, b: UInt8, a: UInt8) {
        var data = [UInt8](repeating: 0, count: 4)
        let ctx = CGContext(data: &data, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(),
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(image, in: CGRect(x: -x, y: -(image.height - 1 - y), width: image.width, height: image.height))
        return (data[0], data[1], data[2], data[3])
    }

    // MARK: - Couleurs des chiffres

    func testDigitPalettesAreReadableEverywhere() {
        for palette in DigitPalette.allCases {
            XCTAssertEqual(palette.colors.count, 9)
            XCTAssertEqual(Set(palette.colors).count, 9)
            for hex in palette.colors {
                for theme in ColorTheme.allCases {
                    let c = DigitColors.contrast(hex, on: theme)
                    XCTAssertGreaterThanOrEqual(c.light, DigitColors.minimumContrast, "\(palette) \(String(hex, radix: 16)) \(theme) clair")
                    XCTAssertGreaterThanOrEqual(c.dark, DigitColors.minimumContrast, "\(palette) \(String(hex, radix: 16)) \(theme) sombre")
                }
            }
        }
    }

    func testContrastWarning() {
        // Jaune vif : illisible sur fond clair, lisible sur fond sombre.
        let yellow = DigitColors.contrast(0xFFE600, on: .indigo)
        XCTAssertLessThan(yellow.light, 3)
        XCTAssertGreaterThan(yellow.dark, 3)
        // Bleu nuit : l'inverse.
        let navy = DigitColors.contrast(0x101040, on: .indigo)
        XCTAssertGreaterThan(navy.light, 3)
        XCTAssertLessThan(navy.dark, 3)
    }

    func testDigitColorsStorage() {
        let colors: [UInt32] = [0x112233, 0xABCDEF, 0, 0xFFFFFF, 1, 2, 3, 4, 5]
        XCTAssertEqual(DigitColors.decode(DigitColors.encode(colors)), colors)
        XCTAssertEqual(DigitColors.decode("n'importe quoi"), DigitPalette.rainbow.colors)
        XCTAssertEqual(DigitColors.hex(Color(uiColor: UIColor(hex: 0x3A7BC8))), 0x3A7BC8)
        // Désactivé par défaut : rendu d'origine.
        SettingKey.registerDefaults()
        let registered = UserDefaults.standard.volatileDomain(forName: UserDefaults.registrationDomain)
        XCTAssertEqual(registered[SettingKey.digitColorsEnabled] as? Bool, false)
        XCTAssertNil(BoardAppearance().digitColor(5))
        var look = BoardAppearance()
        look.digitColors = colors
        XCTAssertNotNil(look.digitColor(1))
        XCTAssertNil(look.digitColor(0))
    }

    // MARK: - Notes en symboles

    func testNoteSymbolsDefaults() {
        XCTAssertTrue(NoteSymbolsSetting.defaultValue(forSet: "shapes"))
        XCTAssertTrue(NoteSymbolsSetting.defaultValue(forSet: "custom:ABC"))
        for set in ["fruits", "animals", "cats", "digits"] { XCTAssertFalse(NoteSymbolsSetting.defaultValue(forSet: set), set) }
        var stored = NoteSymbolsSetting.setting(true, forSet: "fruits", stored: "")
        stored = NoteSymbolsSetting.setting(false, forSet: "shapes", stored: stored)
        XCTAssertTrue(NoteSymbolsSetting.value(forSet: "fruits", stored: stored))
        XCTAssertFalse(NoteSymbolsSetting.value(forSet: "shapes", stored: stored))
        XCTAssertFalse(NoteSymbolsSetting.value(forSet: "cats", stored: stored), "les autres sets gardent leur défaut")
        // Avec les chiffres, jamais de mini-symboles ; dans l'explication non plus.
        var look = BoardAppearance()
        look.noteSymbols = true
        XCTAssertFalse(look.noteSymbolsActive)
        look.symbols = .shapes
        XCTAssertTrue(look.noteSymbolsActive)
        look.plainNotes = true
        XCTAssertFalse(look.noteSymbolsActive)
    }
}

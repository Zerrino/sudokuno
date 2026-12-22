import Foundation
import ImageIO
import Observation
import UIKit
import UniformTypeIdentifiers

// Jeux de symboles personnels (Réglages › Apparence › Mes symboles). Les images restent sur l'appareil, dans
// Application Support/CustomSymbols/<id>/ (1.png … 9.png, 256 px, transparence conservée, et meta.json). Jamais dans le
// fichier d'état, jamais envoyées : un code ou un lien de grille partagé n'emporte aucune image.

/// Nom et date d'un set personnel (meta.json).
nonisolated struct CustomSymbolSetInfo: Codable, Identifiable, Hashable, Sendable {
    var id: String
    var name: String
    var created: Date
}

/// Les 9 images d'un set complet, prêtes à dessiner. Immuable : une image remplacée donne un nouvel objet (`revision`).
nonisolated final class CustomSymbolImages: @unchecked Sendable, Equatable {
    let id: String
    let revision: Int
    /// Index 0 = chiffre 1.
    let images: [UIImage]

    init(id: String, revision: Int, images: [UIImage]) {
        self.id = id
        self.revision = revision
        self.images = images
    }

    static func == (a: CustomSymbolImages, b: CustomSymbolImages) -> Bool { a.id == b.id && a.revision == b.revision }
}

/// Erreurs d'import, avec un message pour le joueur.
nonisolated enum SymbolImportError: Error, Equatable {
    case fileTooBig
    case tooManyPixels
    case unreadable
    case unsafeSVG
    case svgFailed
    case tooManySets

    @MainActor var message: String {
        switch self {
        case .fileTooBig: L("Ce fichier est trop lourd (30 Mo au plus, 512 Ko pour un SVG).")
        case .tooManyPixels: L("Cette image est trop grande (16 000 pixels de côté au plus).")
        case .unreadable: L("Ce fichier n'est pas une image lisible (PNG, JPEG, HEIC ou SVG).")
        case .unsafeSVG: L("Ce SVG contient des scripts ou des liens vers d'autres fichiers : il n'est pas accepté.")
        case .svgFailed: L("Ce SVG n'a pas pu être dessiné.")
        case .tooManySets: L("Tu as déjà 10 jeux personnels : supprimes-en un pour en créer un autre.")
        }
    }
}

/// Décodage et réduction des images importées (ImageIO : une photo de 48 Mpx n'est jamais décodée en entier).
nonisolated enum SymbolImport {
    static let maxFileBytes = 30_000_000
    static let maxSide = 16_000
    /// Taille de travail pour le recadrage.
    static let workingSide = 2048
    /// Taille enregistrée.
    static let storedSide = 256

    /// Décode une image (PNG, JPEG, HEIC…) réduite à `workingSide`, orientation appliquée.
    static func decode(_ data: Data) throws(SymbolImportError) -> CGImage {
        guard data.count <= maxFileBytes else { throw .fileTooBig }
        guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
              CGImageSourceGetCount(source) > 0,
              let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let w = props[kCGImagePropertyPixelWidth] as? Int, let h = props[kCGImagePropertyPixelHeight] as? Int,
              w > 0, h > 0
        else { throw .unreadable }
        guard w <= maxSide, h <= maxSide else { throw .tooManyPixels }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true,
            kCGImageSourceThumbnailMaxPixelSize: min(workingSide, max(w, h)),
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { throw .unreadable }
        return image
    }

    /// Carré central (coordonnées en pixels de l'image).
    static func centerSquare(_ image: CGImage) -> CGRect {
        let side = CGFloat(min(image.width, image.height))
        return CGRect(x: (CGFloat(image.width) - side) / 2, y: (CGFloat(image.height) - side) / 2, width: side, height: side)
    }

    /// Découpe le carré `crop` et l'enregistre en PNG `storedSide` × `storedSide`, transparence conservée.
    static func png(_ image: CGImage, crop: CGRect) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let side = CGFloat(storedSide)
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)
        return renderer.pngData { ctx in
            let k = side / crop.width
            // Dessin en coordonnées UIKit (origine en haut à gauche).
            UIImage(cgImage: image).draw(in: CGRect(x: -crop.minX * k, y: -crop.minY * k,
                                                    width: CGFloat(image.width) * k, height: CGFloat(image.height) * k))
            _ = ctx
        }
    }
}

/// Bibliothèque des sets personnels.
@Observable
@MainActor
final class CustomSymbolLibrary {
    static let shared = CustomSymbolLibrary(root: CustomSymbolLibrary.defaultRoot)
    static let maxSets = 10
    static var defaultRoot: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("CustomSymbols")
    }
    /// Valeur du réglage `SettingKey.symbolSet` pour un set personnel.
    static func settingValue(_ id: String) -> String { "custom:" + id }
    static func id(fromSetting value: String) -> String? { value.hasPrefix("custom:") ? String(value.dropFirst(7)) : nil }

    let root: URL
    private(set) var sets: [CustomSymbolSetInfo] = []
    /// Change à chaque modification d'image (les vues et `CustomSymbolImages` en dépendent).
    private(set) var revisions: [String: Int] = [:]
    @ObservationIgnored private var cache: [String: CustomSymbolImages] = [:]

    init(root: URL) {
        self.root = root
        reload()
    }

    func reload() {
        cache = [:]
        let fm = FileManager.default
        let dirs = (try? fm.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? []
        sets = dirs.compactMap { dir in
            guard let data = try? Data(contentsOf: dir.appendingPathComponent("meta.json")),
                  let info = try? JSONDecoder().decode(CustomSymbolSetInfo.self, from: data),
                  info.id == dir.lastPathComponent else { return nil }
            return info
        }
        .sorted { $0.created < $1.created }
    }

    private func dir(_ id: String) -> URL { root.appendingPathComponent(id, isDirectory: true) }
    private func file(_ id: String, _ d: Int) -> URL { dir(id).appendingPathComponent("\(d).png") }

    func info(_ id: String) -> CustomSymbolSetInfo? { sets.first { $0.id == id } }

    /// Image d'un emplacement (1-9), `nil` si absente ou illisible.
    func image(_ id: String, digit d: Int) -> UIImage? {
        let key = "\(id)/\(d)/\(revisions[id] ?? 0)"
        if let hit = imageCache[key] { return hit }
        guard let data = try? Data(contentsOf: file(id, d)), let image = UIImage(data: data) else { return nil }
        imageCache[key] = image
        return image
    }
    /// Images déjà lues (clé : id/chiffre/révision).
    @ObservationIgnored private var imageCache: [String: UIImage] = [:]

    /// Nombre d'images manquantes (ou illisibles) dans le set.
    func missingCount(_ id: String) -> Int {
        _ = revisions[id]
        return (1...9).filter { image(id, digit: $0) == nil }.count
    }

    /// Les 9 images d'un set complet ; `nil` si le set n'existe pas ou s'il manque une image.
    func images(_ id: String) -> CustomSymbolImages? {
        let rev = revisions[id] ?? 0
        if let c = cache[id], c.revision == rev { return c }
        guard info(id) != nil else { return nil }
        let all = (1...9).compactMap { image(id, digit: $0) }
        guard all.count == 9 else { return nil }
        let loaded = CustomSymbolImages(id: id, revision: rev, images: all)
        cache[id] = loaded
        return loaded
    }

    @discardableResult
    func create(name: String) throws(SymbolImportError) -> CustomSymbolSetInfo {
        guard sets.count < Self.maxSets else { throw .tooManySets }
        let info = CustomSymbolSetInfo(id: UUID().uuidString, name: name, created: .now)
        write(info)
        sets.append(info)
        return info
    }

    func rename(_ id: String, to name: String) {
        guard let i = sets.firstIndex(where: { $0.id == id }) else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        sets[i].name = trimmed
        write(sets[i])
    }

    func delete(_ id: String) {
        try? FileManager.default.removeItem(at: dir(id))
        sets.removeAll { $0.id == id }
        cache[id] = nil
        revisions[id] = nil
    }

    /// Enregistre l'image d'un emplacement (PNG déjà réduit par `SymbolImport.png`).
    func setImage(_ id: String, digit d: Int, png: Data) {
        guard (1...9).contains(d), info(id) != nil else { return }
        try? FileManager.default.createDirectory(at: dir(id), withIntermediateDirectories: true)
        try? png.write(to: file(id, d), options: .atomic)
        revisions[id, default: 0] += 1
    }

    private func write(_ info: CustomSymbolSetInfo) {
        try? FileManager.default.createDirectory(at: dir(info.id), withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(info) {
            try? data.write(to: dir(info.id).appendingPathComponent("meta.json"), options: .atomic)
        }
    }

    /// Lancement : un set personnel choisi mais introuvable ou incomplet → retour aux chiffres, sans planter.
    func validateSelection(_ defaults: UserDefaults = .standard) {
        guard let value = defaults.string(forKey: SettingKey.symbolSet), let id = Self.id(fromSetting: value) else { return }
        if images(id) == nil { defaults.set(SymbolSet.digits.rawValue, forKey: SettingKey.symbolSet) }
    }

    #if DEBUG
    /// Tests d'interface : crée un set à partir des 9 premières images (PNG, JPEG, HEIC) d'un dossier et le choisit,
    /// sans passer par le sélecteur système (`-debugImportSymbols <dossier>`, `-debugImportSymbolsName <nom>`).
    func debugImport(from folder: String, name: String) {
        let files = ((try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? [])
            .filter { ["png", "jpg", "jpeg", "heic"].contains(($0 as NSString).pathExtension.lowercased()) }
            .sorted().prefix(9)
        guard files.count == 9, let info = try? create(name: name) else { return }
        for (k, f) in files.enumerated() {
            guard let data = FileManager.default.contents(atPath: (folder as NSString).appendingPathComponent(f)),
                  let image = try? SymbolImport.decode(data) else { continue }
            setImage(info.id, digit: k + 1, png: SymbolImport.png(image, crop: SymbolImport.centerSquare(image)))
        }
        UserDefaults.standard.set(Self.settingValue(info.id), forKey: SettingKey.symbolSet)
    }
    #endif
}

import StoreKit
import StoreKitTest
import XCTest

/// Vérifie le fichier Tips.storekit : identifiants, prix et achat d'un don.
///
/// Prix réels dans App Store Connect (lus le 21/12/2026, `asc iap pricing summary`) : territoire de base France,
/// 0,99 €, 2,99 € et 4,99 € (aux États-Unis : 0,99 $, 2,99 $ et 3,99 $). Le fichier de test reprend les prix français.
final class StoreKitConfigTests: XCTestCase {
    private let ids = ["com.alexafer.sudokuno.tip.small", "com.alexafer.sudokuno.tip.medium", "com.alexafer.sudokuno.tip.large"]
    private let prices = [Decimal(string: "0.99")!, Decimal(string: "2.99")!, Decimal(string: "4.99")!]

    /// Lecture directe du fichier : tourne partout, y compris en ligne de commande.
    func testConfigurationFileMatchesAppStoreConnect() throws {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "Tips", withExtension: "storekit"))
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let products = try XCTUnwrap(json["products"] as? [[String: Any]])
        XCTAssertEqual(products.compactMap { $0["productID"] as? String }, ids)
        XCTAssertEqual(products.compactMap { ($0["displayPrice"] as? String).flatMap { Decimal(string: $0) } }, prices)
        XCTAssertTrue(products.allSatisfy { $0["type"] as? String == "Consumable" })
        let settings = try XCTUnwrap(json["settings"] as? [String: Any])
        XCTAssertEqual(settings["_storefront"] as? String, "FRA", "prix du fichier = prix de la France, territoire de base")
    }

    func testTipProductsAndPurchase() async throws {
        let session = try SKTestSession(configurationFileNamed: "Tips")
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true

        let products = try await Product.products(for: ids).sorted { $0.price < $1.price }
        if products.isEmpty { throw XCTSkip("StoreKit de test inactif dans cet environnement") }
        XCTAssertEqual(products.map(\.id), ids)
        XCTAssertTrue(products.allSatisfy { $0.type == .consumable })
        // En ligne de commande (xcodebuild), la session StoreKit de test ne démarre pas (SKInternalErrorDomain 3) :
        // les produits viennent alors du vrai bac à sable, dans la vitrine du compte (3,99 $ aux États-Unis), et un
        // achat attendrait une connexion au compte bac à sable. Achat à vérifier avec ⌘U dans Xcode.
        let storefront = await Storefront.current?.countryCode
        guard storefront == "FRA" else {
            throw XCTSkip("Session StoreKit de test inactive (vitrine \(storefront ?? "?")) : lancer avec ⌘U dans Xcode")
        }
        XCTAssertEqual(products.map(\.price), prices)

        let result = try await products[0].purchase()
        guard case .success(let verification) = result, case .verified(let transaction) = verification else {
            return XCTFail("Achat attendu : \(result)")
        }
        XCTAssertEqual(transaction.productID, ids[0])
        await transaction.finish()
    }
}

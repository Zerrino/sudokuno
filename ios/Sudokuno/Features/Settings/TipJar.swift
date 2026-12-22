import Observation
import StoreKit
import SwiftUI

/// Pot à pourboires : dons facultatifs en achat intégré « consommable ». Ils ne débloquent rien.
/// Identifiants à créer à l'identique dans App Store Connect (voir docs/IN_APP_PURCHASES.md).
@Observable
final class TipJar {
    enum Tip: String, CaseIterable {
        case small = "com.alexafer.sudokuno.tip.small"
        case medium = "com.alexafer.sudokuno.tip.medium"
        case large = "com.alexafer.sudokuno.tip.large"

        /// Symbole SF du don (les émojis ☕️🥐 décalaient le texte quand il y en avait deux).
        var symbol: String {
            switch self {
            case .small: "cup.and.saucer.fill"
            case .medium: "mug.fill"
            case .large: "takeoutbag.and.cup.and.straw.fill"
            }
        }

        /// Nom traduit dans la langue choisie dans l'app (le nom App Store suit la langue du compte).
        var name: String {
            switch self {
            case .small: L("Petit café")
            case .medium: L("Grand café")
            case .large: L("Café et croissant")
            }
        }
    }

    enum Status: Equatable {
        case idle
        case purchasing(String)
        case thanked
        case pending
        case failed
    }

    private(set) var products: [Product] = []
    /// Vrai seulement quand l'App Store a répondu.
    private(set) var loaded = false
    private(set) var loading = false
    /// Le dernier essai a échoué.
    private(set) var failed = false
    var status: Status = .idle
    private(set) var tipCount = UserDefaults.standard.integer(forKey: "tipCount")

    private var updates: Task<Void, Never>?
    @ObservationIgnored private let fetch: () async throws -> [Product]

    /// `fetch` : remplacé dans les tests pour simuler une panne réseau.
    init(fetch: @escaping () async throws -> [Product] = { try await Product.products(for: Tip.allCases.map(\.rawValue)) }) {
        self.fetch = fetch
    }

    /// À lancer au démarrage : termine les transactions arrivées en dehors de l'app (paiement validé plus tard).
    func start() {
        guard updates == nil else { return }
        updates = Task { [weak self] in
            for await update in Transaction.updates {
                if case .verified(let transaction) = update {
                    await transaction.finish()
                    self?.recordTip()
                }
            }
        }
    }

    /// Après un échec (réseau) ou une réponse vide, un nouvel appel réessaie : retour dans les Réglages ou « Réessayer ».
    func load() async {
        guard !loading, !loaded || products.isEmpty else { return }
        loading = true
        defer { loading = false }
        do {
            products = try await fetch().sorted { $0.price < $1.price }
            loaded = true
            failed = false
        } catch {
            failed = true
        }
    }

    func buy(_ product: Product) async {
        status = .purchasing(product.id)
        do {
            switch try await product.purchase() {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    recordTip()
                    status = .thanked
                } else {
                    status = .failed
                }
            case .pending:
                status = .pending
            case .userCancelled:
                status = .idle
            @unknown default:
                status = .idle
            }
        } catch {
            status = .failed
        }
    }

    private func recordTip() {
        tipCount += 1
        UserDefaults.standard.set(tipCount, forKey: "tipCount")
    }
}

/// Section « Soutenir Sudokuno » des réglages.
struct TipJarSection: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let jar = model.tipJar
        Section {
            if jar.loading || (!jar.loaded && !jar.failed) {
                HStack { Spacer(); ProgressView(); Spacer() }
            } else if jar.products.isEmpty {
                Text(L("Dons indisponibles pour le moment."))
                    .foregroundStyle(.secondary)
                Button(L("Réessayer")) { Task { await jar.load() } }
                    .accessibilityIdentifier("tipsRetry")
            } else {
                ForEach(jar.products, id: \.id) { product in
                    let tip = TipJar.Tip(rawValue: product.id)
                    HStack(spacing: 12) {
                        // Largeur fixe : les noms des trois dons commencent au même endroit.
                        Image(systemName: tip?.symbol ?? "heart.fill")
                            .font(.title3)
                            .foregroundStyle(Palette.accent)
                            .frame(width: 32)
                            .accessibilityHidden(true)
                        Text(tip?.name ?? product.displayName)
                        Spacer()
                        Button {
                            Task { await jar.buy(product) }
                        } label: {
                            if jar.status == .purchasing(product.id) {
                                ProgressView()
                            } else {
                                Text(product.displayPrice).monospacedDigit()
                            }
                        }
                        .buttonStyle(.glassProminent)
                        .tint(Palette.accentStrong)
                        .disabled(isBusy(jar))
                        .accessibilityIdentifier("tip-\(product.id)")
                    }
                }
            }
            if jar.tipCount > 0 {
                Label(L("Tu as fait %lld dons. Merci !", jar.tipCount), systemImage: "heart.fill")
                    .foregroundStyle(Palette.accent)
            }
        } header: {
            Text(L("Soutenir Sudokuno"))
        } footer: {
            Text(L("Sudokuno est gratuit et sans publicité. Un don facultatif aide à financer son développement, il ne débloque rien. Merci !"))
        }
        .task { await jar.load() }
        .alert(alertTitle(jar.status), isPresented: Binding(
            get: { [.thanked, .pending, .failed].contains(jar.status) },
            set: { if !$0 { jar.status = .idle } }
        )) {
            Button(L("OK"), role: .cancel) { jar.status = .idle }
        } message: {
            Text(alertMessage(jar.status))
        }
    }

    private func isBusy(_ jar: TipJar) -> Bool {
        if case .purchasing = jar.status { return true }
        return false
    }

    private func alertTitle(_ status: TipJar.Status) -> String {
        switch status {
        case .thanked: L("Merci !")
        case .pending: L("Paiement en attente")
        default: L("Don non effectué")
        }
    }

    private func alertMessage(_ status: TipJar.Status) -> String {
        switch status {
        case .thanked: L("Ton soutien compte beaucoup pour Sudokuno.")
        case .pending: L("Le paiement doit encore être validé. Merci de ta patience !")
        default: L("L'achat n'a pas pu aboutir. Aucun montant n'a été débité.")
        }
    }
}

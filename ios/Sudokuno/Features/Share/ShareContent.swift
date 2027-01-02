import SwiftUI
import SudokuKit

/// Messages et liens de partage. Tout passe par le code de la grille : aucun serveur.
enum ShareContent {
    struct Link: Hashable {
        var code: PuzzleCode
        var challenge: Challenge?
    }

    /// Page du site qui ouvre la grille : cliquable dans toutes les messageries, et utile sans l'app
    /// (lien App Store, code à coller). La page propose le lien `sudokuno://` sur un bouton.
    /// Domaine déclaré en Associated Domains (`applinks:sudokuno.app`) : avec l'app installée, iOS l'ouvre directement.
    static let webHost = "sudokuno.app"
    static let webPath = "/p/"
    /// Pages lues : `sudokuno.app` (avec ou sans `www.`), aussi en `http` (lien recopié ou réécrit par une messagerie),
    /// et l'ancienne adresse GitHub Pages. Aucune version publiée n'a envoyé cette dernière (la 1.0.16 ne partageait
    /// que `sudokuno://p/…`) et la page répond 404 ; on lit quand même le code qu'un tel lien contient.
    static let readPages: [(host: String, path: String, schemes: Set<String>)] = [
        (webHost, webPath, ["https", "http"]), ("www." + webHost, webPath, ["https", "http"]),
        ("zerrino.github.io", "/sudokuno/p/", ["https"]),
    ]

    /// https://sudokuno.app/p/?c=SKN1-D-XXXX-XXXX-XXXX-XX&t=402&h=1 (`t` et `h` seulement avec un défi)
    static func url(code: PuzzleCode, challenge: Challenge?) -> URL {
        var comps = URLComponents()
        comps.scheme = "https"
        comps.host = webHost
        comps.path = webPath
        var items = [URLQueryItem(name: "c", value: code.string)]
        if let challenge {
            items += [URLQueryItem(name: "t", value: String(challenge.seconds)),
                      URLQueryItem(name: "h", value: String(challenge.hints))]
        }
        comps.queryItems = items
        return comps.url!
    }

    /// Lit un lien : l'ancienne forme `sudokuno://p/<code>?t&h` (messages envoyés par la 1.0.16), la forme https du site
    /// (`https://sudokuno.app/p/?c=<code>&t&h`, reçue en Universal Link, aussi avec `www.` ou en `http`) et l'ancienne
    /// adresse `https://zerrino.github.io/sudokuno/p/?c=…` (voir `readPages`). Hôte sans tenir compte de la casse ; tout autre hôte ou chemin : nil.
    static func parse(url: URL) -> Link? {
        guard let comps = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        let scheme = comps.scheme?.lowercased(), host = comps.host?.lowercased()
        let items = comps.queryItems ?? []
        func value(_ name: String) -> String? { items.first { $0.name == name }?.value }
        if scheme == "sudokuno", host == "p" {
            if let code = PuzzleCode(string: url.lastPathComponent) {
                return Link(code: code, challenge: challenge(t: value("t"), h: value("h")))
            }
            // Lien entièrement encodé (`%3F` à la place de `?`…) : on le relit comme un texte.
            return url.absoluteString.removingPercentEncoding.flatMap { parse(text: $0) }
        }
        if let scheme,
           readPages.contains(where: { $0.host == host && $0.schemes.contains(scheme) && ($0.path == comps.path || $0.path == comps.path + "/") }),
           let c = value("c"), let code = PuzzleCode(string: c) {
            return Link(code: code, challenge: challenge(t: value("t"), h: value("h")))
        }
        return nil
    }

    /// Défi lu dans un lien : `t` en secondes (obligatoire), `h` indices (0 s'il manque). Valeurs absurdes ignorées.
    static func challenge(t: String?, h: String?) -> Challenge? {
        guard let t = t.flatMap({ Int($0) }), (1...359_999).contains(t) else { return nil }
        let hints = h.flatMap { Int($0) }.flatMap { (0...GameSession.maxHints).contains($0) ? $0 : nil } ?? 0
        return Challenge(seconds: t, hints: hints)
    }

    /// Lit un message partagé collé : le code, et le défi s'il y en a un (`t` et `h` dans n'importe quel ordre,
    /// `&` éventuellement écrit `&amp;` par un passage en HTML).
    static func parse(text: String) -> Link? {
        guard let code = PuzzleCode.find(in: text) else { return nil }
        let plain = text.replacingOccurrences(of: "&amp;", with: "&")
        let t = plain.firstMatch(of: /[?&]t=(\d+)/).map { String($0.1) }
        let h = plain.firstMatch(of: /[?&]h=(\d+)/).map { String($0.1) }
        return Link(code: code, challenge: challenge(t: t, h: h))
    }

    /// Dans l'app (historique, défi, classements) : sans émoji, le symbole SF éventuel est à côté.
    static func hintsPlain(_ hints: Int, enabled: Bool) -> String {
        if !enabled { return L("sans aide") }
        return hints == 0 ? L("sans indice") : L("%lld indices", hints)
    }

    /// Messages partagés : l'émoji reste (texte envoyé hors de l'app).
    static func hintsText(_ hints: Int, enabled: Bool) -> String {
        if !enabled { return L("🚫 sans aide") }
        return hints == 0 ? L("💡 sans indice") : L("💡 %lld indices", hints)
    }

    /// Message envoyé après une victoire (ne dévoile rien de la grille).
    static func resultMessage(_ s: CompletionSummary, streak: Int) -> String {
        let level = s.level.label(s.rating)
        let label = s.code.isDaily ? L("Sudoku du jour · %@", level) : level
        let flame = s.countsForDaily && streak > 0 ? " 🔥\(streak)" : ""
        let link = url(code: s.code, challenge: Challenge(seconds: s.seconds, hints: s.hints))
        return "Sudokuno · \(label)\(flame)\n"
            + "⏱ \(TimeFormat.clock(s.seconds)) · \(hintsText(s.hints, enabled: s.hintsEnabled))\n"
            + L("À toi de battre mon temps ! Code : %@", s.code.string) + "\n"
            + link.absoluteString
    }

    /// Invitation à jouer une grille (sans résultat).
    static func inviteMessage(code: PuzzleCode, level: Level, rating: Int?) -> String {
        L("Essaie cette grille Sudokuno (%@) !", level.label(rating)) + "\n"
            + L("Code : %@", code.string) + "\n"
            + url(code: code, challenge: nil).absoluteString
    }
}

/// Carte image partagée avec le message.
struct ShareCardView: View {
    let summary: CompletionSummary
    let streak: Int

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text(L("Sudokuno")).font(.title2.weight(.heavy))
                Spacer()
                if summary.countsForDaily && streak > 0 {
                    Label("\(streak)", systemImage: "flame.fill")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(Palette.flameStart)
                }
            }
            Text(summary.code.isDaily ? L("Sudoku du jour") : L("Défi %@", summary.level.label(summary.rating)))
                .font(.headline)
                .foregroundStyle(summary.level.tint)
                .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 24) {
                stat(TimeFormat.clock(summary.seconds), L("temps"))
                stat(summary.hintsEnabled ? "\(summary.hints)" : "–", L("indices"))
                stat("\(summary.mistakes)", L("erreurs"))
            }
            MiniGridPattern()
                .frame(height: 90)
            Text(summary.code.string)
                .font(.footnote.monospaced().weight(.semibold))
                .foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 340)
        .background(Palette.card)
        .environment(\.colorScheme, .light)
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value).font(.title.weight(.bold)).monospacedDigit()
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

/// Motif décoratif (aucune information sur la grille réelle).
struct MiniGridPattern: View {
    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<9, id: \.self) { k in
                RoundedRectangle(cornerRadius: 6)
                    .fill(k == 4 ? AnyShapeStyle(Palette.flame) : AnyShapeStyle(Palette.accent.opacity(k % 2 == 0 ? 0.35 : 0.18)))
            }
        }
    }
}

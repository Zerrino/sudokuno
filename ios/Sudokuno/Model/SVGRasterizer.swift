import Foundation
import UIKit
import WebKit

/// Import d'un SVG (donnée non fiable) : iOS n'a pas d'API publique pour dessiner un SVG chargé à l'exécution.
/// 1. `check` refuse tout ce qui n'est pas un dessin autonome : scripts, gestionnaires d'évènements, liens vers
///    d'autres fichiers ou sites, entités XML, contenu HTML, fichier de plus de 512 Ko.
/// 2. `rasterize` le dessine une seule fois dans une WKWebView hors écran (JavaScript coupé, aucun stockage, toute
///    requête réseau ou fichier bloquée, SVG affiché comme une image `<img>`, qui ne lance jamais de script ni ne
///    charge rien), délai de 5 s, puis le résultat suit le chemin des autres images (PNG 256 px).
nonisolated enum SVGCheck {
    static let maxBytes = 512 * 1024

    static func check(_ data: Data) throws(SymbolImportError) -> String {
        guard data.count <= maxBytes else { throw .fileTooBig }
        guard let text = String(data: data, encoding: .utf8), text.range(of: "<svg", options: .caseInsensitive) != nil
        else { throw .unreadable }
        let lower = text.lowercased()
        let forbidden = ["<script", "javascript:", "<foreignobject", "<!entity", "<iframe", "<embed", "<object",
                         "<audio", "<video", "<feimage", "@import", "<?xml-stylesheet", "data:text"]
        if forbidden.contains(where: lower.contains) { throw .unsafeSVG }
        // Attributs d'évènement (onload=, onclick=…).
        if lower.range(of: #"\son[a-z]+\s*="#, options: .regularExpression) != nil { throw .unsafeSVG }
        // Liens : seuls les renvois internes (#id) sont admis.
        if lower.range(of: #"href\s*=\s*["'](?!#)"#, options: .regularExpression) != nil { throw .unsafeSVG }
        if lower.range(of: #"url\(\s*["']?(?!#)"#, options: .regularExpression) != nil { throw .unsafeSVG }
        return text
    }
}

@MainActor
final class SVGRasterizer: NSObject, WKNavigationDelegate {
    static let side: CGFloat = 512
    private var continuation: CheckedContinuation<Bool, Never>?
    private var loaded = false

    /// SVG → image (512 × 512 points à l'échelle 1, fond transparent).
    static func rasterize(_ data: Data) async throws(SymbolImportError) -> UIImage {
        let text = try SVGCheck.check(data)
        let renderer = SVGRasterizer()
        guard let image = await renderer.render(text) else { throw .svgFailed }
        return image
    }

    private func render(_ svg: String) async -> UIImage? {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.defaultWebpagePreferences.allowsContentJavaScript = false
        config.preferences.javaScriptCanOpenWindowsAutomatically = false
        config.suppressesIncrementalRendering = true
        // Bloque toute requête qui ne soit pas la page elle-même ou l'image en data: (défense en plus de `check`).
        // (Les expressions des règles WebKit n'acceptent pas l'alternative « | » : une règle par schéma.)
        let rules = ["^https?:", "^file:", "^ftp:", "^wss?:", "^blob:"]
            .map { #"{"trigger":{"url-filter":"\#($0)"},"action":{"type":"block"}}"# }
            .joined(separator: ",")
        guard let store = WKContentRuleListStore.default() else { return nil }
        do {
            guard let list = try await store.compileContentRuleList(forIdentifier: "SudokunoSVGBlockAll", encodedContentRuleList: "[\(rules)]")
            else { return nil }
            config.userContentController.add(list)
        } catch {
            return nil
        }
        let web = WKWebView(frame: CGRect(x: 0, y: 0, width: Self.side, height: Self.side), configuration: config)
        web.isOpaque = false
        web.backgroundColor = .clear
        web.scrollView.backgroundColor = .clear
        // Posée dans la fenêtre, la vue décalerait son contenu sous la barre d'état : le dessin serait coupé en bas.
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.navigationDelegate = self
        // Une vue web ne se dessine que dans une fenêtre : posée sous la vue principale (qui la cache) et inerte.
        // Pas d'alpha réduit : le cliché le reprendrait.
        let host = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.windows.first }.first
        web.isUserInteractionEnabled = false
        host?.insertSubview(web, at: 0)
        defer { web.removeFromSuperview() }

        let b64 = Data(svg.utf8).base64EncodedString()
        let html = """
        <!DOCTYPE html><html><head><meta name="viewport" content="width=\(Int(Self.side))">
        <style>html,body{margin:0;padding:0;background:transparent}img{width:\(Int(Self.side))px;height:\(Int(Self.side))px;object-fit:contain;display:block}</style>
        </head><body><img src="data:image/svg+xml;base64,\(b64)"></body></html>
        """
        let finished = await withCheckedContinuation { (c: CheckedContinuation<Bool, Never>) in
            continuation = c
            web.loadHTMLString(html, baseURL: nil)
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(5))
                self?.finish(false)
            }
        }
        guard finished else { web.stopLoading(); return nil }
        // Laisse un tour au moteur de rendu pour décoder l'image.
        try? await Task.sleep(for: .milliseconds(150))
        let snap = WKSnapshotConfiguration()
        snap.rect = CGRect(x: 0, y: 0, width: Self.side, height: Self.side)
        snap.snapshotWidth = NSNumber(value: Double(Self.side))
        snap.afterScreenUpdates = true
        let image = try? await web.takeSnapshot(configuration: snap)
        return image.flatMap(Self.normalized)
    }

    /// Image à l'échelle 1 avec transparence (le cliché de WebKit est à l'échelle de l'écran).
    private static func normalized(_ image: UIImage) -> UIImage? {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { _ in
            image.draw(in: CGRect(x: 0, y: 0, width: side, height: side))
        }
    }

    private func finish(_ ok: Bool) {
        continuation?.resume(returning: ok)
        continuation = nil
    }

    // Seule la page de départ (about:blank) est chargée ; toute autre navigation est annulée.
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
        if !loaded, action.request.url?.absoluteString == "about:blank" { return .allow }
        return .cancel
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        loaded = true
        finish(true)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) { finish(false) }
    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) { finish(false) }
}

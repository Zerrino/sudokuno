import SudokuKit
import XCTest
@testable import Sudokuno

/// Liens de partage : forme https du site, ancienne forme `sudokuno://`, message collé.
@MainActor
final class ShareContentTests: XCTestCase {
    let d = "SKN1-D-0000-0003-NQK8-NN"
    var code: PuzzleCode { PuzzleCode(string: d)! }

    override func tearDown() async throws { L10n.applyStored() }

    func testURLIsTheWebPage() {
        XCTAssertEqual(ShareContent.url(code: code, challenge: Challenge(seconds: 402, hints: 1)).absoluteString,
                       "https://sudokuno.app/p/?c=\(d)&t=402&h=1")
        XCTAssertEqual(ShareContent.url(code: code, challenge: nil).absoluteString,
                       "https://sudokuno.app/p/?c=\(d)")
        XCTAssertEqual(ShareContent.webHost, "sudokuno.app")
        XCTAssertEqual(ShareContent.webPath, "/p/")
        // Le lien produit se relit.
        for challenge in [Challenge(seconds: 402, hints: 1), nil] {
            XCTAssertEqual(ShareContent.parse(url: ShareContent.url(code: code, challenge: challenge)),
                           ShareContent.Link(code: code, challenge: challenge))
        }
    }

    func testParseOldAppLinks() {
        // Messages déjà envoyés par la 1.0.16 : ils doivent continuer de marcher.
        let l = ShareContent.parse(url: URL(string: "sudokuno://p/\(d)?t=402&h=1")!)
        XCTAssertEqual(l, ShareContent.Link(code: code, challenge: Challenge(seconds: 402, hints: 1)))
        XCTAssertEqual(ShareContent.parse(url: URL(string: "sudokuno://p/\(d)?h=1&t=402")!)?.challenge, Challenge(seconds: 402, hints: 1))
        XCTAssertEqual(ShareContent.parse(url: URL(string: "sudokuno://p/\(d)")!), ShareContent.Link(code: code, challenge: nil))
        XCTAssertEqual(ShareContent.parse(url: URL(string: "sudokuno://p/\(d)?t=402")!)?.challenge, Challenge(seconds: 402, hints: 0))
        XCTAssertEqual(ShareContent.parse(url: URL(string: "SUDOKUNO://P/\(d)?t=402&h=1")!)?.code, code)
        // Lien entièrement encodé : relu comme un texte.
        XCTAssertEqual(ShareContent.parse(url: URL(string: "sudokuno://p/\(d)%3Ft%3D402%26h%3D1")!)?.challenge, Challenge(seconds: 402, hints: 1))
        // Code tronqué ou somme de contrôle fausse : rien.
        XCTAssertNil(ShareContent.parse(url: URL(string: "sudokuno://p/SKN1-D-0000-0003-NQK8-?t=402&h=1")!))
        XCTAssertNil(ShareContent.parse(url: URL(string: "sudokuno://p/SKN1-D-0000-0003-NQK8-NP")!))
    }

    /// Lien du site sudokuno.app (Universal Link) : `/p/` et `/p`, `www.`, hôte en majuscules, paramètres dans le désordre.
    func testParseWebLinks() {
        let expected = ShareContent.Link(code: code, challenge: Challenge(seconds: 402, hints: 1))
        for s in ["https://sudokuno.app/p/?c=\(d)&t=402&h=1", "https://sudokuno.app/p?c=\(d)&t=402&h=1",
                  "https://www.sudokuno.app/p/?c=\(d)&t=402&h=1", "https://www.sudokuno.app/p?c=\(d)&t=402&h=1",
                  "https://SUDOKUNO.APP/p/?c=\(d)&t=402&h=1", "https://WWW.Sudokuno.App/p?c=\(d)&t=402&h=1",
                  "https://sudokuno.app/p/?h=1&c=\(d)&t=402", "https://sudokuno.app/p/?c=\(d.lowercased())&t=402&h=1"] {
            XCTAssertEqual(ShareContent.parse(url: URL(string: s)!), expected, s)
        }
        XCTAssertEqual(ShareContent.parse(url: URL(string: "https://sudokuno.app/p/?c=\(d)")!),
                       ShareContent.Link(code: code, challenge: nil))
        XCTAssertEqual(ShareContent.parse(url: URL(string: "https://www.sudokuno.app/p?c=\(d)")!),
                       ShareContent.Link(code: code, challenge: nil))
        // Sans code, ou code faux : rien.
        XCTAssertNil(ShareContent.parse(url: URL(string: "https://sudokuno.app/p/?t=402")!))
        XCTAssertNil(ShareContent.parse(url: URL(string: "https://sudokuno.app/p/?c=SKN1-D-0000-0003-NQK8-NP")!))
    }

    /// Ancienne page GitHub Pages : liens envoyés par la 1.0.16 et les builds précédents.
    func testParseOldWebLinks() {
        let expected = ShareContent.Link(code: code, challenge: Challenge(seconds: 402, hints: 1))
        for s in ["https://zerrino.github.io/sudokuno/p/?c=\(d)&t=402&h=1", "https://zerrino.github.io/sudokuno/p?c=\(d)&t=402&h=1",
                  "https://zerrino.github.io/sudokuno/p/?h=1&c=\(d)&t=402", "https://ZERRINO.github.io/sudokuno/p/?c=\(d.lowercased())&t=402&h=1"] {
            XCTAssertEqual(ShareContent.parse(url: URL(string: s)!), expected, s)
        }
        XCTAssertEqual(ShareContent.parse(url: URL(string: "https://zerrino.github.io/sudokuno/p/?c=\(d)")!)?.challenge, nil)
        XCTAssertNil(ShareContent.parse(url: URL(string: "https://zerrino.github.io/sudokuno/p/?t=402")!))
    }

    /// Tout autre hôte, chemin ou schéma : nil (=> alerte `LinkProblem`).
    func testParseRejectsUnknownHostsAndPaths() {
        for s in ["https://evil.example/p/?c=\(d)&t=402&h=1", "https://example.com/sudokuno/p/?c=\(d)",
                  "https://sudokuno.app.evil.example/p/?c=\(d)", "https://evilsudokuno.app/p/?c=\(d)",
                  "https://m.sudokuno.app/p/?c=\(d)",
                  // Chemins inconnus sur sudokuno.app (dont l'ancien chemin GitHub et la racine).
                  "https://sudokuno.app/?c=\(d)", "https://sudokuno.app?c=\(d)", "https://sudokuno.app/autre/?c=\(d)",
                  "https://sudokuno.app/sudokuno/p/?c=\(d)", "https://sudokuno.app/p/x?c=\(d)", "https://sudokuno.app/pp/?c=\(d)",
                  "https://sudokuno.app/privacy.html?c=\(d)",
                  // Ancien hôte : seul son chemin `/sudokuno/p/` est lu.
                  "https://zerrino.github.io/autre/p/?c=\(d)", "https://zerrino.github.io/p/?c=\(d)",
                  // http : lu seulement pour sudokuno.app et www.sudokuno.app ; autre schéma refusé.
                  "http://evil.example/p/?c=\(d)", "ftp://sudokuno.app/p/?c=\(d)", "http://zerrino.github.io/sudokuno/p/?c=\(d)"] {
            XCTAssertNil(ShareContent.parse(url: URL(string: s)!), s)
        }
    }

    func testParseReadsHTTPLinksOfTheSite() {
        for s in ["http://sudokuno.app/p/?c=\(d)&t=402&h=1", "http://www.sudokuno.app/p/?c=\(d)&t=402&h=1",
                  "HTTP://WWW.Sudokuno.app/p?c=\(d)&t=402&h=1"] {
            XCTAssertEqual(ShareContent.parse(url: URL(string: s)!),
                           ShareContent.Link(code: code, challenge: Challenge(seconds: 402, hints: 1)), s)
        }
    }

    func testChallengeBounds() {
        XCTAssertNil(ShareContent.challenge(t: "-5", h: "1"))
        XCTAssertNil(ShareContent.challenge(t: "abc", h: "1"))
        XCTAssertNil(ShareContent.challenge(t: nil, h: "1"))
        XCTAssertEqual(ShareContent.challenge(t: "402", h: "99"), Challenge(seconds: 402, hints: 0))
    }

    /// Problème 9 : le défi se lit quel que soit l'ordre de `t` et `h`, et avec `&amp;`, pour les deux formes de lien.
    func testParseTextAnyOrderAndAmp() {
        let expected = Challenge(seconds: 402, hints: 1)
        for link in ["sudokuno://p/\(d)?h=1&t=402", "sudokuno://p/\(d)?t=402&amp;h=1", "sudokuno://p/\(d)?h=1&amp;t=402",
                     "https://sudokuno.app/p/?c=\(d)&h=1&t=402", "https://sudokuno.app/p/?c=\(d)&amp;t=402&amp;h=1",
                     "https://zerrino.github.io/sudokuno/p/?c=\(d)&h=1&t=402", "https://zerrino.github.io/sudokuno/p/?c=\(d)&amp;t=402&amp;h=1"] {
            let l = ShareContent.parse(text: "Code : \(d)\n\(link)")
            XCTAssertEqual(l?.code, code, link)
            XCTAssertEqual(l?.challenge, expected, link)
        }
        // Invitation (sans défi) : le lien https ne contient que `c`.
        XCTAssertEqual(ShareContent.parse(text: "Code : \(d)\nhttps://sudokuno.app/p/?c=\(d)"), ShareContent.Link(code: code, challenge: nil))
        XCTAssertNil(ShareContent.parse(text: "Code : \(d)\nhttps://zerrino.github.io/sudokuno/p/?c=\(d)")?.challenge)
    }

    /// Les deux messages gardent la ligne « Code : … » et portent le lien https, dans les 5 langues.
    func testMessagesInFiveLanguages() {
        let codeLine = ["fr": "Code : \(d)", "en": "Code: \(d)", "nl": "Code: \(d)", "pt-PT": "Código: \(d)", "zh-Hans": "代码：\(d)"]
        let summary = CompletionSummary(seconds: 402, mistakes: 0, hints: 1, hintsEnabled: true, level: .difficile, code: code,
                                        mode: .level)
        for lang in [AppLanguage.fr, .en, .nl, .pt, .zh] {
            L10n.apply(lang)
            let result = ShareContent.resultMessage(summary, streak: 0)
            let invite = ShareContent.inviteMessage(code: code, level: .difficile, rating: nil)
            for message in [result, invite] {
                XCTAssertTrue(message.contains(codeLine[lang.rawValue]!), "\(lang): \(message)")
                XCTAssertFalse(message.contains("sudokuno://"), "\(lang): \(message)")
            }
            XCTAssertTrue(result.hasSuffix("\nhttps://sudokuno.app/p/?c=\(d)&t=402&h=1"), result)
            XCTAssertTrue(invite.hasSuffix("\nhttps://sudokuno.app/p/?c=\(d)"), invite)
            XCTAssertFalse((result + invite).contains("github.io"), "\(lang)")
            // Collé dans « Grille partagée », le message redonne la grille et le défi.
            XCTAssertEqual(ShareContent.parse(text: result), ShareContent.Link(code: code, challenge: Challenge(seconds: 402, hints: 1)))
            print("MESSAGE \(lang.rawValue)\n\(result)\n---\n\(invite)")
        }
    }

    /// Problème 10 : « 1 chiffre faux » au singulier, pluriel juste dans les 5 langues.
    func testWrongDigitsPlural() {
        let key = "Ta grille contenait %lld chiffres faux au moment de la validation."
        let expected: [AppLanguage: (String, String)] = [
            .fr: ("Ta grille contenait 1 chiffre faux au moment de la validation.", "Ta grille contenait 2 chiffres faux au moment de la validation."),
            .en: ("Your grid had 1 wrong number when you checked it.", "Your grid had 2 wrong numbers when you checked it."),
            .nl: ("Je rooster bevatte 1 fout cijfer toen je het controleerde.", "Je rooster bevatte 2 foute cijfers toen je het controleerde."),
            .pt: ("A tua grelha tinha 1 número errado no momento da validação.", "A tua grelha tinha 2 números errados no momento da validação."),
            .zh: ("提交检查时，你的盘面有 1 个错误数字。", "提交检查时，你的盘面有 2 个错误数字。"),
        ]
        for (lang, (one, two)) in expected {
            L10n.apply(lang)
            XCTAssertEqual(L(key, 1), one)
            XCTAssertEqual(L(key, 2), two)
        }
    }

    /// Audit 04, I9 : pendant la frappe, pas de « code invalide » pour un code juste mais incomplet ; après Retour (ou un
    /// collage), un message qui dit ce qui ne va pas.
    func testCodeFieldProblems() {
        typealias Check = EnterCodeView.CodeCheck
        // Saisie en cours d'un code qui commence bien : rien.
        for partial in ["S", "SK", "skn1", "SKN1-", "SKN1-D", "SKN1-D-1234", "skn1-d-0000-0000-0000", "SKN1-C-ABCD"] {
            XCTAssertNil(Check.problem(partial, submitted: false), partial)
        }
        // Code valide, tapé ou collé dans un message : rien.
        XCTAssertNil(Check.problem("SKN1-D-0000-0000-0000-2J", submitted: true))
        XCTAssertNil(Check.problem("Essaie cette grille !\nCode : SKN1-D-0000-0000-0000-2J", submitted: true))
        // Après Retour : incomplet.
        XCTAssertEqual(Check.problem("SKN1-D-1234", submitted: true), .incomplete)
        XCTAssertEqual(Check.problem("SKN1", submitted: true), .incomplete)
        // Sûrement faux, dit tout de suite : mauvais début, type inconnu, code complet mal recopié.
        XCTAssertEqual(Check.problem("ABC", submitted: false), .wrongStart)
        XCTAssertEqual(Check.problem("SK", submitted: true), .wrongStart)
        XCTAssertEqual(Check.problem("SKN1-Q-1234", submitted: false), .unknownKind)
        XCTAssertEqual(Check.problem("SKN1-D-0000-0000-0000-2K", submitted: false), .mistyped)
        XCTAssertEqual(Check.problem("SKN1-J-2026", submitted: true), .incomplete)
        XCTAssertNil(Check.problem("", submitted: true))
        // Les messages sont traduits et distincts.
        L10n.apply(.fr)
        XCTAssertEqual(Check.incomplete.message, "Code incomplet : il manque des caractères.")
        XCTAssertEqual(Set([Check.wrongStart, .unknownKind, .incomplete, .mistyped].map(\.message)).count, 4)
        L10n.apply(.en)
        XCTAssertEqual(Check.wrongStart.message, "Invalid code: a Sudokuno code starts with SKN1.")
        L10n.apply(.fr)
    }
}

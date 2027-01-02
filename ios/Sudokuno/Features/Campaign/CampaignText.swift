import SudokuKit
import SwiftUI

extension Campaign.Chapter {
    /// Titre traduit. Le français est celui du moteur (`title`), un test le vérifie.
    var name: String {
        switch self {
        case .firstSteps: L("Premiers pas")
        case .firstNotes: L("Les premières notes")
        case .groups: L("Les groupes")
        case .oneDigit: L("Suivre un seul chiffre")
        case .wings: L("Les ailes")
        case .oneSolution: L("Une seule solution")
        case .fishAndColors: L("Poissons et couleurs")
        case .lockedSets: L("Les ensembles")
        case .chains: L("Les chaînes")
        case .masterWings: L("Autres ailes et groupes")
        case .masterOneDigit: L("Autres motifs à un chiffre")
        case .masterFish: L("Autres poissons")
        case .masterUniqueness: L("Unicité avancée")
        case .masterSymmetry: L("Symétries et indices")
        case .masterSets: L("Autres ensembles")
        case .masterExtreme: L("Grilles extrêmes")
        case .masterLastResort: L("Dernier recours")
        }
    }

    /// « Chapitre 2 », ou « Maître ».
    var place: String { number.map { L("Chapitre %@", "\($0)") } ?? L("Maître") }
}

/// Une réponse ou une aide : un titre, et une phrase.
struct CampaignNote: Equatable {
    var symbol: String
    var tint: Color
    var title: String
    var text: String = ""

    /// Lu d'un bloc par VoiceOver.
    var spoken: String { text.isEmpty ? title : title + ". " + text }
}

/// Les phrases de la campagne.
enum CampaignText {
    // MARK: - Consignes

    /// « Exercice guidé 1 sur 2 ». Sans compte quand la suite est déjà finie : le joueur s'entraîne en plus.
    static func step(_ e: CampaignExercise, _ p: CampaignProgress) -> String {
        switch e.role {
        case .guided: L("Guidé : %1$@ sur %2$@", "\(p.guidedDone(e.tactic) + 1)", "\(e.chapter.guidedCount)")
        case .solo: p.isAcquired(e.tactic) ? L("En plus") : L("Seul : %1$@ sur %2$@", "\(p.soloDone(e.tactic) + 1)", "\(e.chapter.soloCount)")
        case .mixed: p.mixedDone(e.chapter) >= e.chapter.mixedCount ? L("En plus") : L("Mélangé : %1$@ sur %2$@", "\(p.mixedDone(e.chapter) + 1)", "\(e.chapter.mixedCount)")
        }
    }

    static func instruction(_ s: ExerciseSession) -> String {
        let e = s.exercise
        var parts: [String] = []
        if !e.isNamed { parts.append(L("Une technique de ce chapitre sert ici. À toi de trouver laquelle.")) }
        if s.isGuided { parts.append(zone(e)) }
        if !e.showsCandidates { parts.append(L("Touche une case, puis son chiffre.")) }
        else if s.placing { parts.append(L("Touche une case, puis le chiffre à poser.")) }
        else { parts.append(L("Touche une case, puis chaque candidat à retirer.")) }
        return parts.joined(separator: " ")
    }

    /// Où regarder. Quelques lignes, colonnes ou blocs se nomment ; une zone qui couvre presque toute la grille n'aide pas : on dit
    /// alors quel chiffre suivre, si le motif n'en a qu'un.
    static func zone(_ e: CampaignExercise) -> String {
        if e.zone.count <= 4 { return L("Regarde %@.", CoachText.units(e.zone)) }
        let o = e.step.overview, digits = Set((o.on + o.off).map(\.digit))
        if digits.count == 1, let d = digits.first { return L("Suis le %@ dans la zone en couleur.", "\(d)") }
        return L("Regarde la zone en couleur.")
    }

    // MARK: - Verdicts

    static func verdict(_ j: CampaignJudgement, _ s: ExerciseSession) -> CampaignNote {
        let e = s.exercise
        switch j.verdict {
        case .nothing:
            return CampaignNote(symbol: "hand.point.up.left", tint: Palette.accent, title: L("Rien à vérifier"),
                                text: e.showsCandidates ? L("Retire un candidat ou pose un chiffre d'abord.") : L("Pose un chiffre d'abord."))
        case .asked:
            return CampaignNote(symbol: "checkmark.circle.fill", tint: Palette.success, title: L("Réussi"),
                                text: e.isNamed ? L("C'est le coup demandé.") : L("La technique était : %@.", CoachText.title(e.step)))
        case .other:
            let used = j.move?.tactic.name ?? e.tactic.name
            return CampaignNote(symbol: "checkmark.circle.fill", tint: Palette.success, title: L("Réussi autrement"),
                                text: L("Ton coup est juste aussi. Technique utilisée : %@. L'explication montre le coup prévu.", used))
        case .incomplete:
            return CampaignNote(symbol: "circle.lefthalf.filled", tint: Palette.accent, title: L("Bon début, pas fini"),
                                text: L("Il reste des candidats à retirer."))
        case .unrelated:
            return CampaignNote(symbol: "arrow.uturn.backward.circle", tint: Palette.accent, title: L("Juste, mais ce n'est pas le coup demandé"),
                                text: e.isNamed ? L("Cherche : %@.", e.tactic.name) : L("Cherche un autre coup."))
        case .wrong:
            let placed = j.wrong.contains { s.values[$0.cell] == $0.digit }
            return CampaignNote(symbol: "xmark.circle.fill", tint: Palette.error, title: L("Il y a une erreur"),
                                text: placed ? L("Un chiffre posé ne va pas dans sa case.") : L("Un candidat retiré est le bon chiffre de sa case."))
        }
    }

    /// Exercice fini : ce que le joueur a fait, et s'il compte.
    static func over(_ s: ExerciseSession) -> CampaignNote {
        let uncounted = L("Tu as pris une aide : cet exercice ne compte pas.")
        guard let j = s.judgement, j.verdict.succeeds else {
            return CampaignNote(symbol: "lightbulb.fill", tint: Palette.flameEnd, title: L("L'explication"), text: uncounted)
        }
        var note = verdict(j, s)
        if s.isAided { note.text += " " + uncounted }
        return note
    }

    // MARK: - Aides

    static func aid(_ s: ExerciseSession) -> CampaignNote? {
        guard let aid = s.aid, aid != .explanation, let n = s.aids.firstIndex(of: aid) else { return nil }
        let title = L("Aide %1$@ sur %2$@", "\(n + 1)", "\(s.aids.count)")
        return CampaignNote(symbol: "lightbulb.fill", tint: Palette.flameEnd, title: title, text: aid == .zone ? zone(s.exercise) : pattern(s.exercise))
    }

    /// Le motif. Pour un chiffre à poser, les phrases du Coach donnent déjà la réponse : on dit seulement quoi chercher.
    private static func pattern(_ e: CampaignExercise) -> String {
        let help = e.help(.pattern), units = CoachText.units(help.paint?.units ?? help.units)
        switch e.tactic {
        case .fullHouse: return L("Il ne manque qu'un chiffre dans %@.", units)
        case .nakedSingle: return L("Un seul chiffre est encore possible dans la case en couleur.")
        default:
            if let d = help.digit { return L("Cherche où va le %1$@ dans %2$@.", "\(d)", units) }
            return help.beats.map(CoachText.text).joined(separator: " ")
        }
    }

    // MARK: - Suite

    static func button(_ after: CampaignAfter) -> String {
        switch after {
        case .again: L("Exercice suivant")
        case .go(let n): button(n)
        case .open(let c): L("%1$@ : %2$@", c.place, c.name)
        case .back: L("Retour au chapitre")
        }
    }

    static func button(_ next: CampaignNext) -> String {
        switch next {
        case .lesson(let t): L("Leçon : %@", t.name)
        case .exercise(let t): L("Exercices : %@", t.name)
        case .mixed: L("Exercices mélangés")
        case .grid: L("Grille entière")
        case .finished: L("Chapitre fini")
        }
    }

    // MARK: - États

    /// L'état d'un chapitre, en une ligne. `reason` : dire en entier comment l'ouvrir (le premier chapitre fermé seulement).
    static func state(_ c: Campaign.Chapter, _ p: CampaignProgress, reason: Bool = true) -> String {
        if p.isFinished(c) { return L("Fini") }
        if !p.isOpen(c), let previous = c.previous {
            return reason ? closed(c) : L("Fermé. S'ouvre après le chapitre %@.", "\(previous.number ?? 0)")
        }
        let done = p.acquired(in: c)
        if done == c.tactics.count, !c.isMaster {
            return p.mixedDone(c) < c.mixedCount ? L("En cours. Il reste les exercices mélangés.") : L("En cours. Il reste la grille entière.")
        }
        return L("Techniques acquises : %1$@ sur %2$@", "\(done)", "\(c.tactics.count)")
    }

    static func closed(_ c: Campaign.Chapter) -> String {
        let n = "\(c.previous?.number ?? 0)"
        return L("Fermé. Pour l'ouvrir, finis le chapitre %1$@, ou réussis seulement ses %2$@ exercices mélangés.", n, "\(c.previous?.mixedCount ?? 0)")
    }

    static func stage(_ t: Tactic, _ p: CampaignProgress) -> String {
        switch p.stage(t) {
        case .lesson: L("Leçon à lire")
        case .guided: L("Exercices guidés : %1$@ sur %2$@", "\(p.guidedDone(t))", "\(Campaign.chapter(of: t)?.guidedCount ?? 0)")
        case .solo: L("Exercices seul : %1$@ sur %2$@", "\(p.soloDone(t))", "\(Campaign.chapter(of: t)?.soloCount ?? 0)")
        case .acquired: L("Acquise")
        }
    }
}

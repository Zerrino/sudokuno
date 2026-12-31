import SudokuKit

/// Noms des cases et des unités, et rédaction des preuves par l'absurde. Les autres explications : `CoachText`.
enum StepText {
    /// « L3C7 » : ligne 3, colonne 7 (notation habituelle des solveurs).
    static func cell(_ i: Int) -> String {
        if speaking { return L("ligne %1$@, colonne %2$@", "\(Sudoku.row(i) + 1)", "\(Sudoku.col(i) + 1)") }
        return L("L%1$@C%2$@", "\(Sudoku.row(i) + 1)", "\(Sudoku.col(i) + 1)")
    }

    // MARK: - VoiceOver (iOS seulement, le texte affiché ne change pas)

    /// Vrai pendant `spoken { … }` : les cases et les blocs sont rédigés en clair pour VoiceOver.
    private(set) static var speaking = false

    /// Le même texte, mais « ligne 2, colonne 5 » au lieu de « L2C5 » et « le bloc en haut à gauche » au lieu de
    /// « le bloc 1 » : à passer à `.accessibilityLabel`. L'écran garde la notation courte.
    static func spoken<T>(_ make: () -> T) -> T {
        let was = speaking
        speaking = true
        defer { speaking = was }
        return make()
    }

    /// Bloc `b` (0-8) nommé par sa place dans la grille.
    static func boxName(_ b: Int) -> String {
        switch b {
        case 0: L("le bloc en haut à gauche")
        case 1: L("le bloc en haut au milieu")
        case 2: L("le bloc en haut à droite")
        case 3: L("le bloc au milieu à gauche")
        case 4: L("le bloc du centre")
        case 5: L("le bloc au milieu à droite")
        case 6: L("le bloc en bas à gauche")
        case 7: L("le bloc en bas au milieu")
        default: L("le bloc en bas à droite")
        }
    }


    /// « la ligne 3 », « la colonne 7 », « le bloc 5 ».
    static func unit(_ u: Int) -> String {
        switch Sudoku.unitName(u) {
        case .row(let r): L("la ligne %@", "\(r + 1)")
        case .column(let c): L("la colonne %@", "\(c + 1)")
        case .box(let b): speaking ? boxName(b) : L("le bloc %@", "\(b + 1)")
        }
    }

    /// Repli quand aucune technique ne s'applique : on pose un chiffre de la solution.
    static func reveal(_ p: Placement) -> String {
        L("Aucune des techniques de Sudokuno ne permet d'avancer ici : cette grille demande des méthodes encore plus avancées. On pose le %1$@ en %2$@, tiré de la solution, pour continuer.", "\(p.digit)", cell(p.cell))
    }

    /// Une ligne d'une preuve par l'absurde ; `indent` > 0 pour une supposition imbriquée.
    struct ProofLine: Identifiable, Hashable {
        let id: Int
        let indent: Int
        let text: String
        /// Dernière ligne d'un bloc : la contradiction ou la conclusion.
        let isConclusion: Bool
        /// Nombre de conséquences principales appliquées quand on en est à cette ligne
        /// (pour montrer la grille à ce moment de la supposition). `nil` : ligne d'une preuve imbriquée.
        let reached: Int?
    }

    /// La preuve, ligne par ligne. `detailed` : dérouler aussi les suppositions imbriquées.
    static func proofLines(_ proof: ForcingProof, detailed: Bool) -> [ProofLine] {
        var lines: [ProofLine] = []
        var reached = 0
        func add(_ indent: Int, _ text: String, conclusion: Bool = false) {
            lines.append(ProofLine(id: lines.count, indent: indent, text: text, isConclusion: conclusion,
                                   reached: indent == 0 ? reached : nil))
        }
        func walk(_ p: ForcingProof, _ indent: Int) {
            for link in p.links {
                if indent == 0 { reached += 1 }
                switch link {
                case .placement(let pl, .nakedSingle):
                    add(indent, L("%1$@ = %2$@ : c'est son seul candidat restant.", cell(pl.cell), "\(pl.digit)"))
                case .placement(let pl, .hiddenSingle(let u)):
                    add(indent, L("%1$@ = %2$@ : c'est la seule place du %2$@ dans %3$@.", cell(pl.cell), "\(pl.digit)", unit(u)))
                case .exclusion(let inner):
                    let a = inner.assumption
                    if detailed {
                        add(indent, L("%1$@ ne peut pas contenir le %2$@. En effet, si c'était le cas :", cell(a.cell), "\(a.digit)"))
                        walk(inner, indent + 1)
                    } else {
                        add(indent, L("%1$@ ne peut pas contenir le %2$@ : cela mènerait aussi à une contradiction (preuve imbriquée, %3$@ coups).", cell(a.cell), "\(a.digit)", "\(inner.size)"))
                    }
                }
            }
            switch p.contradiction {
            case .emptyCell(let c):
                add(indent, L("Contradiction : %@ n'a plus aucun candidat.", cell(c)), conclusion: true)
            case .noPlace(let u, let d):
                add(indent, L("Contradiction : le %1$@ n'a plus aucune place dans %2$@.", "\(d)", unit(u)), conclusion: true)
            }
        }
        walk(proof, 0)
        add(0, L("La supposition est donc fausse : %1$@ ne contient pas le %2$@.", cell(proof.assumption.cell), "\(proof.assumption.digit)"), conclusion: true)
        return lines
    }
}

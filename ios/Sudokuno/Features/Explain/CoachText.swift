import SudokuKit

/// Met en mots ce que dit le moteur du Coach. Les phrases elles-mêmes sont écrites dans le moteur (`Say`), pour que
/// l'explication reste à côté du raisonnement ; ici on les traduit et on met en forme cases, chiffres et unités.
/// Même logique que `CoachText.kt` côté Android.
enum CoachText {
    static func text(_ s: Say) -> String {
        // Tous les arguments sont du texte (%1$@…) : neuf au plus.
        let a = s.args.map(arg)
        let line: String = switch a.count {
        case 0: L(s.key)
        case 1: L(s.key, a[0])
        case 2: L(s.key, a[0], a[1])
        case 3: L(s.key, a[0], a[1], a[2])
        case 4: L(s.key, a[0], a[1], a[2], a[3])
        case 5: L(s.key, a[0], a[1], a[2], a[3], a[4])
        case 6: L(s.key, a[0], a[1], a[2], a[3], a[4], a[5])
        default: L(s.key, a[0], a[1], a[2], a[3], a[4], a[5], a[6])
        }
        return line.prefix(1).uppercased() + line.dropFirst()
    }

    static func text(_ beat: Beat) -> String { beat.lines.map(text).joined(separator: " ") }

    private static func arg(_ a: Say.Arg) -> String {
        switch a {
        case .digit(let d): return "\(d)"
        case .digits(let d): return list(d.map { "\($0)" })
        case .cell(let c): return StepText.cell(c)
        case .cells(let c): return list(c.map(StepText.cell))
        case .unit(let u): return StepText.unit(u)
        case .units(let u):
            guard let first = u.first else { return "" }
            if u.count > 1, first < 18, u.allSatisfy({ $0 / 9 == first / 9 }) {
                let numbers = list(u.map { "\($0 % 9 + 1)" })
                return first < 9 ? L("les lignes %@", numbers) : L("les colonnes %@", numbers)
            }
            return list(u.map(StepText.unit))
        case .number(let n): return "\(n)"
        case .node(let n): return L("le %1$@ en %2$@", "\(n.digit)", n.cells.cells.map(StepText.cell).joined(separator: StepText.speaking ? ", " : "/"))
        case .color(let k): return k == 0 ? L("verte") : L("bleue")
        }
    }

    /// « 1, 3 et 4 ».
    static func list(_ items: [String]) -> String {
        guard items.count > 1 else { return items.first ?? "" }
        return L("%1$@ et %2$@", items.dropLast().joined(separator: ", "), items.last!)
    }

    static func title(_ step: CoachStep) -> String { step.isRing ? L("%@ (boucle)", step.tactic.name) : step.tactic.name }

    static func role(_ r: Beat.Role) -> String {
        switch r {
        case .look: L("Regarde")
        case .why: L("Pourquoi")
        case .conclude: L("Donc")
        }
    }

    /// Comment repérer soi-même cette technique sur une grille.
    static func tip(_ t: Tactic) -> String {
        switch t {
        case .fullHouse:
            L("Commence toujours par les lignes, colonnes et blocs presque pleins : s'il ne reste qu'une case, le chiffre manquant y va.")
        case .hiddenSingleBox, .hiddenSingleLine:
            L("Concentre-toi sur un chiffre et un bloc. Barre mentalement les lignes et les colonnes qui contiennent déjà ce chiffre : s'il ne reste qu'une case libre dans le bloc, elle est pour lui.")
        case .nakedSingle:
            L("Choisis une case et compte les chiffres déjà présents dans sa ligne, sa colonne et son bloc. S'il n'en manque qu'un, c'est lui. C'est plus facile dans les zones déjà bien remplies.")
        case .pointing, .claiming:
            L("Dans un bloc, regarde où un chiffre peut encore aller. Si toutes ses places sont alignées, ce chiffre est réservé à cet alignement. Fais aussi le contrôle inverse : une ligne dont les places tiennent dans un seul bloc.")
        case .lockedPair, .nakedPair, .lockedTriple, .nakedTriple, .nakedQuad:
            L("Dans une ligne, une colonne ou un bloc, cherche des cases qui n'ont presque plus de candidats. Deux cases avec les deux mêmes candidats (ou trois cases qui s'en partagent trois) se réservent ces chiffres.")
        case .hiddenPair, .hiddenTriple, .hiddenQuad:
            L("Raisonne par chiffre plutôt que par case : dans une unité, cherche deux chiffres (ou trois) qui n'ont que les mêmes cases possibles. Ces cases cachent souvent d'autres candidats, qu'on peut alors effacer.")
        case .xWing, .swordfish, .jellyfish:
            L("Ne regarde qu'un seul chiffre à la fois. Cherche des lignes où il n'a que deux places (ou trois), et vérifie si ces places tombent dans les mêmes colonnes. Pense aussi à inverser lignes et colonnes.")
        case .finnedXWing, .sashimiXWing, .finnedSwordfish, .sashimiSwordfish, .finnedJellyfish, .sashimiJellyfish, .frankenSwordfish, .mutantFish, .krakenFish:
            L("Cherche un X-Wing ou un Swordfish raté de peu : une ou deux places en trop, toutes dans le même bloc. Regarde alors les cases de ce bloc que le motif complet aurait nettoyées.")
        case .skyscraper, .twoStringKite, .crane, .emptyRectangle:
            L("Ne regarde qu'un chiffre. Repère deux zones où il n'a que deux places, puis cherche une place de l'une qui voit une place de l'autre. Les deux places restantes font alors le travail.")
        case .xyWing:
            L("Repère les cases à deux candidats. Prends-en une comme pivot et cherche deux cases qu'elle voit, chacune partageant un chiffre différent avec elle et ayant le même autre chiffre.")
        case .wWing:
            L("Repère deux cases éloignées qui ont exactement les deux mêmes candidats. Cherche ensuite une zone où l'un de ces chiffres n'a que deux places, chacune vue par une des deux cases.")
        case .xyzWing:
            L("Repère une case à trois candidats : ce sera le pivot. Cherche deux cases à deux candidats qu'elle voit, formées de ses chiffres : elles ont un chiffre en commun, et leur autre chiffre diffère. Seule une case qui voit le pivot et les deux ailes perd ce chiffre commun.")
        case .simpleColoring, .medusa:
            L("Choisis un chiffre qui a souvent deux places seulement dans une zone, et colorie-les en alternant. Quand tu ne peux plus avancer, cherche une couleur qui se contredit, ou un candidat qui voit les deux.")
        case .remotePair:
            L("Quand quatre cases ou plus ont les deux mêmes candidats, essaie de passer de l'une à l'autre. Après un nombre impair de pas, les deux bouts sont forcément différents.")
        case .uniqueRectangle1, .uniqueRectangle2, .uniqueRectangle3, .uniqueRectangle4, .uniqueRectangle5, .uniqueRectangle6, .hiddenRectangle, .avoidableRectangle, .extendedRectangle:
            L("Repère deux cases à deux candidats identiques sur une même ligne ou colonne, puis cherche les mêmes chiffres en face, dans un seul autre bloc. Si le rectangle se ferme, une de ses cases doit casser le motif.")
        case .bugPlusOne:
            L("En fin de grille, quand presque toutes les cases ont deux candidats, cherche la seule qui en a trois. Le bon chiffre est celui qui a trois places dans sa ligne, sa colonne et son bloc.")
        case .wxyzWing, .alsXZ, .sueDeCoq, .alsXYWing, .alsChain, .alsAIC, .deathBlossom:
            L("Dans chaque zone, cherche de petits groupes de cases avec juste un chiffre de plus que de cases. Une case à deux candidats en est déjà un. Relie-les par un chiffre qui ne peut pas être dans les deux à la fois.")
        case .xChain, .groupedXChain, .xyChain, .aic, .groupedAIC, .rectangleAIC:
            L("Pars d'un « soit l'un, soit l'autre » : un chiffre qui n'a que deux places dans une unité, ou une case à deux candidats. Suis ces liens de proche en proche, en alternant. Quand les deux bouts visent un même candidat, il tombe.")
        case .skLoop:
            L("Sur une grille qui résiste à tout, cherche quatre chiffres déjà posés qui forment un rectangle sur quatre blocs. Regarde les deux voisines de chacun sur sa ligne et sur sa colonne, à l'intérieur de son bloc : si ces seize cases se partagent peu de chiffres, compte-les.")
        case .fireworkTriple, .fireworkQuad:
            L("Choisis une ligne et une colonne qui se coupent. Hors du bloc du croisement, cherche des chiffres qui n'y ont chacun qu'une place, toujours les deux mêmes. Avec trois chiffres dans ce cas, le motif est complet.")
        case .alignedPair:
            L("Prends deux cases entourées de petits groupes presque verrouillés. Pour un chiffre de la première, essaie chaque chiffre de la seconde : si toutes les paires cassent un groupe, ce chiffre tombe.")
        case .bivalueOddagon:
            L("Quand les deux mêmes candidats reviennent dans beaucoup de cases, cherche une boucle de cinq ou sept cases qui se voient de proche en proche. Repère ensuite celles qui ont un candidat en plus.")
        case .tridagon, .tridagonChain:
            L("Repère trois chiffres absents de quatre blocs en rectangle. Si les trois mêmes candidats y remplissent trois cases par bloc, une par ligne et par colonne, regarde les rares cases qui ont autre chose.")
        case .exocet:
            L("Sur une grille extrême, cherche dans un bloc deux cases alignées qui n'ont que trois ou quatre candidats en tout. Regarde ensuite dans les deux blocs voisins si ces chiffres n'ont qu'une case possible par colonne.")
        case .multiSector:
            L("Sépare les chiffres en deux groupes. Prends quelques lignes et colonnes, puis compte un groupe par ligne et l'autre par colonne. S'il y a autant de chiffres comptés que de cases vides, le motif est là.")
        case .cellForcingChain, .unitForcingChain, .cellForcingNet, .regionForcingNet:
            L("Prends une case à deux ou trois candidats, ou un chiffre qui a peu de places dans une zone. Suis les conséquences de chaque possibilité : si elles se rejoignent, la conclusion est sûre.")
        case .contradictionChain, .forcingChain, .forcingNet:
            L("C'est l'outil de dernier recours des experts, quand aucun motif ne se voit. Choisis un candidat dans une case très contrainte et déroule ses conséquences obligatoires, au crayon. Si tu arrives à une impossibilité, le candidat de départ est faux.")
        }
    }
}

extension Tactic {
    var name: String {
        switch self {
        case .fullHouse: L("Dernière case")
        case .hiddenSingleBox: L("Singleton caché (bloc)")
        case .hiddenSingleLine: L("Singleton caché (ligne ou colonne)")
        case .nakedSingle: L("Singleton nu")
        case .pointing: L("Pointage")
        case .claiming: L("Réduction bloc-ligne")
        case .lockedPair: L("Paire verrouillée")
        case .nakedPair: L("Paire nue")
        case .hiddenPair: L("Paire cachée")
        case .lockedTriple: L("Triplet verrouillé")
        case .nakedTriple: L("Triplet nu")
        case .hiddenTriple: L("Triplet caché")
        case .nakedQuad: L("Quadruplet nu")
        case .hiddenQuad: L("Quadruplet caché")
        case .xWing: "X-Wing"
        case .swordfish: "Swordfish"
        case .jellyfish: "Jellyfish"
        case .finnedXWing: L("%@ à nageoire", "X-Wing")
        case .sashimiXWing: L("%@ sashimi", "X-Wing")
        case .finnedSwordfish: L("%@ à nageoire", "Swordfish")
        case .sashimiSwordfish: L("%@ sashimi", "Swordfish")
        case .finnedJellyfish: L("%@ à nageoire", "Jellyfish")
        case .sashimiJellyfish: L("%@ sashimi", "Jellyfish")
        case .frankenSwordfish: L("Poisson Franken")
        case .skyscraper: L("Gratte-ciel")
        case .twoStringKite: L("Cerf-volant à deux cordes")
        case .crane: L("Grue")
        case .emptyRectangle: L("Rectangle vide")
        case .xyWing: "XY-Wing"
        case .wWing: "W-Wing"
        case .xyzWing: "XYZ-Wing"
        case .wxyzWing: "WXYZ-Wing"
        case .simpleColoring: L("Coloriage simple")
        case .medusa: L("Méduse 3D")
        case .remotePair: L("Paires à distance")
        case .uniqueRectangle1: L("Rectangle unique, type %@", "1")
        case .uniqueRectangle2: L("Rectangle unique, type %@", "2")
        case .uniqueRectangle3: L("Rectangle unique, type %@", "3")
        case .uniqueRectangle4: L("Rectangle unique, type %@", "4")
        case .uniqueRectangle5: L("Rectangle unique, type %@", "5")
        case .uniqueRectangle6: L("Rectangle unique, type %@", "6")
        case .hiddenRectangle: L("Rectangle caché")
        case .avoidableRectangle: L("Rectangle évitable")
        case .bugPlusOne: "BUG+1"
        case .extendedRectangle: L("Rectangle unique étendu")
        case .fireworkTriple: L("Feu d'artifice triple")
        case .fireworkQuad: L("Feu d'artifice quadruple")
        case .alignedPair: L("Exclusion par paire")
        case .bivalueOddagon: L("Oddagone à deux chiffres")
        case .mutantFish: L("Poisson mutant")
        case .krakenFish: L("Poisson Kraken")
        case .tridagon: L("Tridagone")
        case .tridagonChain: L("Chaîne par tridagone")
        case .exocet: "Exocet"
        case .multiSector: L("Ensemble multi-secteurs (MSLS)")
        case .cellForcingNet: L("Filet forcé par une case")
        case .regionForcingNet: L("Filet forcé par une zone")
        case .alsXZ: "ALS-XZ"
        case .alsXYWing: "ALS-XY-Wing"
        case .alsChain: L("Chaîne d'ALS")
        case .alsAIC: "ALS-AIC"
        case .sueDeCoq: "Sue de Coq"
        case .xChain: "X-Chain"
        case .groupedXChain: L("%@ groupée", "X-Chain")
        case .xyChain: "XY-Chain"
        case .aic: L("Chaîne d'inférences (AIC)")
        case .groupedAIC: L("Chaîne d'inférences groupée")
        case .rectangleAIC: L("Chaîne par rectangle unique")
        case .skLoop: "SK-Loop"
        case .deathBlossom: "Death Blossom"
        case .cellForcingChain: L("Chaîne forcée par une case")
        case .unitForcingChain: L("Chaîne forcée par une zone")
        case .contradictionChain: L("Chaîne de contradiction")
        case .forcingChain: L("Preuve par l'absurde")
        case .forcingNet: L("Réseau forcé")
        }
    }
}

package com.alexafer.sudokuno.ui

import com.alexafer.sudokuno.i18n.L
import com.alexafer.sudokuno.kit.coach.Beat
import com.alexafer.sudokuno.kit.coach.CoachStep
import com.alexafer.sudokuno.kit.coach.Say
import com.alexafer.sudokuno.kit.coach.Tactic
import com.alexafer.sudokuno.kit.coach.guide

/**
 * Met en mots ce que dit le moteur du Coach. Les phrases elles-mêmes sont écrites dans le moteur (`Say`), pour que
 * l'explication reste à côté du raisonnement ; ici on les traduit et on met en forme cases, chiffres et unités.
 * Même logique que `CoachText.swift` côté iOS.
 */
object CoachText {
    fun text(s: Say): String {
        // Tous les arguments sont du texte (%1$@…).
        val args = s.args.map { arg(it) }.toTypedArray()
        return (if (args.isEmpty()) L(s.key) else L(s.key, *args)).capitalizedFirst()
    }

    fun text(beat: Beat): String = beat.lines.joinToString(" ") { text(it) }

    /** Un temps lu par TalkBack : « ligne 2, colonne 5 » au lieu de « L2C5 » (le texte affiché ne change pas). */
    fun spoken(beat: Beat): String = StepText.spoken { role(beat.role) + ". " + text(beat) }

    private fun arg(a: Say.Arg): String = when (a) {
        is Say.Arg.Digit -> "${a.digit}"
        is Say.Arg.Digits -> list(a.digits.map { "$it" })
        is Say.Arg.Cell -> StepText.cell(a.cell)
        is Say.Arg.Cells -> list(a.cells.map { StepText.cell(it) })
        is Say.Arg.Zone -> StepText.unit(a.unit)
        is Say.Arg.Zones -> units(a.units)
        is Say.Arg.Count -> "${a.number}"
        is Say.Arg.Node -> L("le %1\$@ en %2\$@", "${a.node.digit}", either(a.node.cells.cells.map { StepText.cell(it) }))
        is Say.Arg.Color -> if (a.side == 0) L("verte") else L("bleue")
    }

    /** « les lignes 2 et 7 » si toutes les unités sont des lignes (ou des colonnes), sinon l'une après l'autre. */
    private fun units(u: List<Int>): String {
        val first = u.firstOrNull() ?: return ""
        if (u.size > 1 && first < 18 && u.all { it / 9 == first / 9 }) {
            val numbers = list(u.map { "${it % 9 + 1}" })
            return if (first < 9) L("les lignes %@", numbers) else L("les colonnes %@", numbers)
        }
        return list(u.map { StepText.unit(it) })
    }

    /** « 1, 3 et 4 ». */
    fun list(items: List<String>): String =
        if (items.size < 2) items.firstOrNull() ?: ""
        else L("%1\$@ et %2\$@", items.dropLast(1).joinToString(L(", ")), items.last())

    /** « L3C1 ou L3C2 » : le chiffre est dans l'une de ces cases. */
    private fun either(items: List<String>): String =
        if (items.size < 2) items.firstOrNull() ?: ""
        else L("%1\$@ ou %2\$@", items.dropLast(1).joinToString(L(", ")), items.last())

    fun title(step: CoachStep): String = if (step.isRing) L("%@ (boucle)", step.tactic.displayName) else step.tactic.displayName

    fun role(r: Beat.Role): String = when (r) {
        Beat.Role.LOOK -> L("Regarde")
        Beat.Role.WHY -> L("Pourquoi")
        Beat.Role.CONCLUDE -> L("Donc")
    }

    /** Comment repérer soi-même cette technique sur une grille. */
    fun tip(t: Tactic): String = when (t) {
        Tactic.FULL_HOUSE ->
            L("Commence toujours par les lignes, colonnes et blocs presque pleins : s'il ne reste qu'une case, le chiffre manquant y va.")
        Tactic.HIDDEN_SINGLE_BOX, Tactic.HIDDEN_SINGLE_LINE ->
            L("Concentre-toi sur un chiffre et un bloc. Barre mentalement les lignes et les colonnes qui contiennent déjà ce chiffre : s'il ne reste qu'une case libre dans le bloc, elle est pour lui.")
        Tactic.NAKED_SINGLE ->
            L("Choisis une case et compte les chiffres déjà présents dans sa ligne, sa colonne et son bloc. S'il n'en manque qu'un, c'est lui. C'est plus facile dans les zones déjà bien remplies.")
        Tactic.POINTING, Tactic.CLAIMING ->
            L("Dans un bloc, regarde où un chiffre peut encore aller. Si toutes ses places sont alignées, ce chiffre est réservé à cet alignement. Fais aussi le contrôle inverse : une ligne dont les places tiennent dans un seul bloc.")
        Tactic.LOCKED_PAIR, Tactic.NAKED_PAIR, Tactic.LOCKED_TRIPLE, Tactic.NAKED_TRIPLE, Tactic.NAKED_QUAD ->
            L("Dans une ligne, une colonne ou un bloc, cherche des cases qui n'ont presque plus de candidats. Deux cases avec les deux mêmes candidats (ou trois cases qui s'en partagent trois) se réservent ces chiffres.")
        Tactic.HIDDEN_PAIR, Tactic.HIDDEN_TRIPLE, Tactic.HIDDEN_QUAD ->
            L("Raisonne par chiffre plutôt que par case : dans une unité, cherche deux chiffres (ou trois) qui n'ont que les mêmes cases possibles. Ces cases cachent souvent d'autres candidats, qu'on peut alors effacer.")
        Tactic.X_WING, Tactic.SWORDFISH, Tactic.JELLYFISH ->
            L("Ne regarde qu'un seul chiffre à la fois. Cherche des lignes où il n'a que deux places (ou trois), et vérifie si ces places tombent dans les mêmes colonnes. Pense aussi à inverser lignes et colonnes.")
        Tactic.FINNED_X_WING, Tactic.SASHIMI_X_WING, Tactic.FINNED_SWORDFISH, Tactic.SASHIMI_SWORDFISH,
        Tactic.FINNED_JELLYFISH, Tactic.SASHIMI_JELLYFISH, Tactic.FRANKEN_SWORDFISH, Tactic.MUTANT_FISH, Tactic.KRAKEN_FISH ->
            L("Cherche un X-Wing ou un Swordfish raté de peu : une ou deux places en trop, toutes dans le même bloc. Regarde alors les cases de ce bloc que le motif complet aurait nettoyées.")
        Tactic.SKYSCRAPER, Tactic.TWO_STRING_KITE, Tactic.CRANE, Tactic.EMPTY_RECTANGLE ->
            L("Ne regarde qu'un chiffre. Repère deux zones où il n'a que deux places, puis cherche une place de l'une qui voit une place de l'autre. Les deux places restantes font alors le travail.")
        Tactic.XY_WING ->
            L("Repère les cases à deux candidats. Prends-en une comme pivot et cherche deux cases qu'elle voit, chacune partageant un chiffre différent avec elle et ayant le même autre chiffre.")
        Tactic.W_WING ->
            L("Repère deux cases éloignées qui ont exactement les deux mêmes candidats. Cherche ensuite une zone où l'un de ces chiffres n'a que deux places, chacune vue par une des deux cases.")
        Tactic.XYZ_WING ->
            L("Repère une case à trois candidats : ce sera le pivot. Cherche deux cases à deux candidats qu'elle voit, formées de ses chiffres : elles ont un chiffre en commun, et leur autre chiffre diffère. Seule une case qui voit le pivot et les deux ailes perd ce chiffre commun.")
        Tactic.SIMPLE_COLORING, Tactic.MEDUSA ->
            L("Choisis un chiffre qui a souvent deux places seulement dans une zone, et colorie-les en alternant. Quand tu ne peux plus avancer, cherche une couleur qui se contredit, ou un candidat qui voit les deux.")
        Tactic.REMOTE_PAIR ->
            L("Quand quatre cases ou plus ont les deux mêmes candidats, essaie de passer de l'une à l'autre. Après un nombre impair de pas, les deux bouts sont forcément différents.")
        Tactic.UNIQUE_RECTANGLE_1, Tactic.UNIQUE_RECTANGLE_2, Tactic.UNIQUE_RECTANGLE_3, Tactic.UNIQUE_RECTANGLE_4,
        Tactic.UNIQUE_RECTANGLE_5, Tactic.UNIQUE_RECTANGLE_6, Tactic.HIDDEN_RECTANGLE, Tactic.AVOIDABLE_RECTANGLE,
        Tactic.EXTENDED_RECTANGLE ->
            L("Repère deux cases à deux candidats identiques sur une même ligne ou colonne, puis cherche les mêmes chiffres en face, dans un seul autre bloc. Si le rectangle se ferme, une de ses cases doit casser le motif.")
        Tactic.BUG_PLUS_ONE ->
            L("En fin de grille, quand presque toutes les cases ont deux candidats, cherche la seule qui en a trois. Le bon chiffre est celui qui a trois places dans sa ligne, sa colonne et son bloc.")
        Tactic.WXYZ_WING, Tactic.ALS_XZ, Tactic.SUE_DE_COQ, Tactic.ALS_XY_WING,
        Tactic.ALS_CHAIN, Tactic.ALS_AIC, Tactic.DEATH_BLOSSOM ->
            L("Dans chaque zone, cherche de petits groupes de cases avec juste un chiffre de plus que de cases. Une case à deux candidats en est déjà un. Relie-les par un chiffre qui ne peut pas être dans les deux à la fois.")
        Tactic.X_CHAIN, Tactic.GROUPED_X_CHAIN, Tactic.XY_CHAIN, Tactic.AIC, Tactic.GROUPED_AIC, Tactic.RECTANGLE_AIC ->
            L("Pars d'un « soit l'un, soit l'autre » : un chiffre qui n'a que deux places dans une unité, ou une case à deux candidats. Suis ces liens de proche en proche, en alternant. Quand les deux bouts visent un même candidat, il tombe.")
        Tactic.SK_LOOP ->
            L("Sur une grille qui résiste à tout, cherche quatre chiffres déjà posés qui forment un rectangle sur quatre blocs. Regarde les deux voisines de chacun sur sa ligne et sur sa colonne, à l'intérieur de son bloc : si ces seize cases se partagent peu de chiffres, compte-les.")
        Tactic.FIREWORK_TRIPLE, Tactic.FIREWORK_QUAD ->
            L("Choisis une ligne et une colonne qui se coupent. Hors du bloc du croisement, cherche des chiffres qui n'y ont chacun qu'une place, toujours les deux mêmes. Avec trois chiffres dans ce cas, le motif est complet.")
        Tactic.ALIGNED_PAIR ->
            L("Prends deux cases entourées de petits groupes presque verrouillés. Pour un chiffre de la première, essaie chaque chiffre de la seconde : si toutes les paires cassent un groupe, ce chiffre tombe.")
        Tactic.BIVALUE_ODDAGON ->
            L("Quand les deux mêmes candidats reviennent dans beaucoup de cases, cherche une boucle de cinq ou sept cases qui se voient de proche en proche. Repère ensuite celles qui ont un candidat en plus.")
        Tactic.TRIDAGON, Tactic.TRIDAGON_CHAIN ->
            L("Repère trois chiffres absents de quatre blocs en rectangle. Si les trois mêmes candidats y remplissent trois cases par bloc, une par ligne et par colonne, regarde les rares cases qui ont autre chose.")
        Tactic.EXOCET ->
            L("Sur une grille extrême, cherche dans un bloc deux cases alignées qui n'ont que trois ou quatre candidats en tout. Regarde ensuite dans les deux blocs voisins si ces chiffres n'ont qu'une case possible par colonne.")
        Tactic.MULTI_SECTOR ->
            L("Sépare les chiffres en deux groupes. Prends quelques lignes et colonnes, puis compte un groupe par ligne et l'autre par colonne. S'il y a autant de chiffres comptés que de cases vides, le motif est là.")
        Tactic.CELL_FORCING_CHAIN, Tactic.UNIT_FORCING_CHAIN, Tactic.CELL_FORCING_NET, Tactic.REGION_FORCING_NET ->
            L("Prends une case à deux ou trois candidats, ou un chiffre qui a peu de places dans une zone. Suis les conséquences de chaque possibilité : si elles se rejoignent, la conclusion est sûre.")
        Tactic.CONTRADICTION_CHAIN, Tactic.FORCING_CHAIN, Tactic.FORCING_NET ->
            L("C'est l'outil de dernier recours des experts, quand aucun motif ne se voit. Choisis un candidat dans une case très contrainte et déroule ses conséquences obligatoires, au crayon. Si tu arrives à une impossibilité, le candidat de départ est faux.")
        // Techniques ajoutées depuis : la fiche dit comment les repérer.
        else -> t.guide!!.spotting.joinToString(" ") { text(it) }
    }
}

val Tactic.displayName: String
    get() = when (this) {
        Tactic.FULL_HOUSE -> L("Dernière case")
        Tactic.HIDDEN_SINGLE_BOX -> L("Singleton caché (bloc)")
        Tactic.HIDDEN_SINGLE_LINE -> L("Singleton caché (ligne ou colonne)")
        Tactic.NAKED_SINGLE -> L("Singleton nu")
        Tactic.POINTING -> L("Pointage")
        Tactic.CLAIMING -> L("Réduction bloc-ligne")
        Tactic.LOCKED_PAIR -> L("Paire verrouillée")
        Tactic.NAKED_PAIR -> L("Paire nue")
        Tactic.HIDDEN_PAIR -> L("Paire cachée")
        Tactic.LOCKED_TRIPLE -> L("Triplet verrouillé")
        Tactic.NAKED_TRIPLE -> L("Triplet nu")
        Tactic.HIDDEN_TRIPLE -> L("Triplet caché")
        Tactic.NAKED_QUAD -> L("Quadruplet nu")
        Tactic.HIDDEN_QUAD -> L("Quadruplet caché")
        Tactic.X_WING -> "X-Wing"
        Tactic.SWORDFISH -> "Swordfish"
        Tactic.JELLYFISH -> "Jellyfish"
        Tactic.FINNED_X_WING -> L("%@ à nageoire", "X-Wing")
        Tactic.SASHIMI_X_WING -> L("%@ sashimi", "X-Wing")
        Tactic.FINNED_SWORDFISH -> L("%@ à nageoire", "Swordfish")
        Tactic.SASHIMI_SWORDFISH -> L("%@ sashimi", "Swordfish")
        Tactic.FINNED_JELLYFISH -> L("%@ à nageoire", "Jellyfish")
        Tactic.SASHIMI_JELLYFISH -> L("%@ sashimi", "Jellyfish")
        Tactic.FRANKEN_SWORDFISH -> L("Poisson Franken")
        Tactic.SKYSCRAPER -> L("Gratte-ciel")
        Tactic.TWO_STRING_KITE -> L("Cerf-volant à deux cordes")
        Tactic.CRANE -> L("Grue")
        Tactic.EMPTY_RECTANGLE -> L("Rectangle vide")
        Tactic.XY_WING -> "XY-Wing"
        Tactic.W_WING -> "W-Wing"
        Tactic.XYZ_WING -> "XYZ-Wing"
        Tactic.WXYZ_WING -> "WXYZ-Wing"
        Tactic.SIMPLE_COLORING -> L("Coloriage simple")
        Tactic.MEDUSA -> L("Méduse 3D")
        Tactic.REMOTE_PAIR -> L("Paires à distance")
        Tactic.UNIQUE_RECTANGLE_1 -> L("Rectangle unique, type %@", "1")
        Tactic.UNIQUE_RECTANGLE_2 -> L("Rectangle unique, type %@", "2")
        Tactic.UNIQUE_RECTANGLE_3 -> L("Rectangle unique, type %@", "3")
        Tactic.UNIQUE_RECTANGLE_4 -> L("Rectangle unique, type %@", "4")
        Tactic.UNIQUE_RECTANGLE_5 -> L("Rectangle unique, type %@", "5")
        Tactic.UNIQUE_RECTANGLE_6 -> L("Rectangle unique, type %@", "6")
        Tactic.HIDDEN_RECTANGLE -> L("Rectangle caché")
        Tactic.AVOIDABLE_RECTANGLE -> L("Rectangle évitable")
        Tactic.BUG_PLUS_ONE -> "BUG+1"
        Tactic.EXTENDED_RECTANGLE -> L("Rectangle unique étendu")
        Tactic.FIREWORK_TRIPLE -> L("Feu d'artifice triple")
        Tactic.FIREWORK_QUAD -> L("Feu d'artifice quadruple")
        Tactic.ALIGNED_PAIR -> L("Exclusion par paire")
        Tactic.BIVALUE_ODDAGON -> L("Oddagone à deux chiffres")
        Tactic.MUTANT_FISH -> L("Poisson mutant")
        Tactic.KRAKEN_FISH -> L("Poisson Kraken")
        Tactic.TRIDAGON -> L("Tridagone")
        Tactic.TRIDAGON_CHAIN -> L("Chaîne par tridagone")
        Tactic.EXOCET -> "Exocet"
        Tactic.MULTI_SECTOR -> L("Ensemble multi-secteurs (MSLS)")
        Tactic.CELL_FORCING_NET -> L("Filet forcé par une case")
        Tactic.REGION_FORCING_NET -> L("Filet forcé par une zone")
        Tactic.ALS_XZ -> "ALS-XZ"
        Tactic.ALS_XY_WING -> "ALS-XY-Wing"
        Tactic.ALS_CHAIN -> L("Chaîne d'ALS")
        Tactic.ALS_AIC -> "ALS-AIC"
        Tactic.SUE_DE_COQ -> "Sue de Coq"
        Tactic.X_CHAIN -> "X-Chain"
        Tactic.GROUPED_X_CHAIN -> L("%@ groupée", "X-Chain")
        Tactic.XY_CHAIN -> "XY-Chain"
        Tactic.AIC -> L("Chaîne d'inférences (AIC)")
        Tactic.GROUPED_AIC -> L("Chaîne d'inférences groupée")
        Tactic.RECTANGLE_AIC -> L("Chaîne par rectangle unique")
        Tactic.SK_LOOP -> "SK-Loop"
        Tactic.DEATH_BLOSSOM -> "Death Blossom"
        Tactic.CELL_FORCING_CHAIN -> L("Chaîne forcée par une case")
        Tactic.UNIT_FORCING_CHAIN -> L("Chaîne forcée par une zone")
        Tactic.CONTRADICTION_CHAIN -> L("Chaîne de contradiction")
        Tactic.FORCING_CHAIN -> L("Preuve par l'absurde")
        Tactic.FORCING_NET -> L("Réseau forcé")
        Tactic.ALMOST_LOCKED_PAIR -> L("Paire presque verrouillée")
        Tactic.ALMOST_LOCKED_TRIPLE -> L("Triplet presque verrouillé")
        Tactic.CHUTE_REMOTE_PAIR -> L("Paires à distance dans une bande")
        Tactic.ERIP -> L("Paire et rectangle vide (ERIP)")
        Tactic.XYZ_RING -> L("Anneau XYZ")
        Tactic.INCOMPLETE_RECTANGLE -> L("Rectangle incomplet")
        Tactic.AVOIDABLE_RECTANGLE_2 -> L("Rectangle évitable, type %@", "2")
        Tactic.AVOIDABLE_RECTANGLE_3 -> L("Rectangle évitable, type %@", "3")
        Tactic.EXTENDED_RECTANGLE_4 -> L("Rectangle unique étendu, type %@", "4")
        Tactic.EXTENDED_RECTANGLE_3 -> L("Rectangle unique étendu, type %@", "3")
        Tactic.LARGE_RECTANGLE -> L("Grand rectangle étendu")
        Tactic.UNIQUE_LOOP -> L("Boucle unique")
        Tactic.BUG_PLUS_N -> "BUG+n"
        Tactic.BUG_LITE -> "BUG Lite"
        Tactic.CLUE_COVER -> L("Deux indices dans une bande")
        Tactic.GURTH_SYMMETRY -> L("Symétrie de Gurth")
        Tactic.ANTI_GURTH -> L("Symétrie impossible")
        Tactic.REVERSE_BUG_LITE -> L("BUG inversé léger")
        Tactic.REVERSE_BUG -> L("BUG inversé")
        Tactic.BROKEN_WING -> L("Aile brisée")
        Tactic.DISJOINT_SUBSET -> L("Ensemble réparti")
        Tactic.SUBSET_COUNT -> L("Comptage de sous-ensemble")
        Tactic.FAT_RING -> L("Grand anneau (Fat Ring)")
        Tactic.BORESCOPER -> L("Motif de Borescoper")
        Tactic.UNIQUE_MATRIX -> L("Matrice unique")
        Tactic.ROTATING_PATTERN -> L("Matrice moins une case")
        Tactic.QIU_PATTERN -> L("Motif de Qiu")
        Tactic.BRAID_ANALYSIS -> L("Analyse des tresses")
        Tactic.M_WING -> "M-Wing"
        Tactic.S_WING -> "S-Wing"
        Tactic.H_WING -> "H-Wing"
        Tactic.L_WING -> "L-Wing"
        Tactic.ALIGNED_TRIPLE -> L("Exclusion par trois")
        Tactic.ALS_W_WING -> "ALS-W-Wing"
        Tactic.FRANKEN_JELLYFISH -> L("Jellyfish Franken")
        Tactic.MUTANT_JELLYFISH -> L("Jellyfish mutant")
        Tactic.DIGIT_TEMPLATES -> L("Gabarits à un chiffre")
        Tactic.THREE_DIGIT_PATTERN -> L("Motif impossible à trois chiffres")
        Tactic.ALIGNED_EXOCET -> L("Exocet à cibles alignées")
        Tactic.SINGLE_TARGET_EXOCET -> L("Exocet à une cible")
        Tactic.SENIOR_EXOCET -> L("Exocet Senior")
        Tactic.DOUBLE_EXOCET -> L("Double Exocet")
        Tactic.SET_EQUIVALENCE -> L("Égalité d'ensembles")
        Tactic.FOUR_DIGIT_PATTERN -> L("Motif impossible à quatre chiffres")
        Tactic.BLOSSOM_LOOP -> L("Boucle à fleur")
        Tactic.KRAKEN_JELLYFISH -> L("Jellyfish Kraken")
        Tactic.DEADLY_PATTERN_CHAIN -> L("Chaîne par motif d'unicité")
        Tactic.IMPOSSIBLE_PATTERN_CHAIN -> L("Chaîne par motif impossible")
        Tactic.ALMOST_EXOCET -> L("Presque Exocet")
    }

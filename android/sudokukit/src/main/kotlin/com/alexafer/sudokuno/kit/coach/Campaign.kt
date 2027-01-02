package com.alexafer.sudokuno.kit.coach

/**
 * La campagne : apprendre les techniques une par une (`ios/docs/coach/campagne.md`). Ici, le plan seulement.
 * Rien dans la campagne n'appelle `Generator`, `Grader` ni `Scoring`, et rien n'y change le score, les classements, la série ou
 * les statistiques.
 *
 * Traduction de Campaign.swift, CampaignJudge.swift, CampaignBank.swift et CampaignProgress.swift, à garder identique (mêmes
 * tirages, mêmes jugements, même sauvegarde) : le corpus `tools/campagne-corpus.txt` le vérifie des deux côtés.
 */
object Campaign {
    /**
     * `id` est un identifiant stable, commun avec iOS (sauvegardes, `campaign.txt`) : ne jamais le renommer.
     * `title` : titre en français, clé de traduction. `tactics` : les techniques, dans l'ordre où on les apprend.
     */
    enum class Chapter(val id: String, val title: String, vararg tactics: Tactic) {
        // Parcours principal, dans l'ordre
        FIRST_STEPS(
            "firstSteps", "Premiers pas",
            Tactic.FULL_HOUSE, Tactic.HIDDEN_SINGLE_BOX, Tactic.HIDDEN_SINGLE_LINE, Tactic.NAKED_SINGLE,
        ),
        FIRST_NOTES(
            "firstNotes", "Les premières notes",
            Tactic.POINTING, Tactic.CLAIMING, Tactic.NAKED_PAIR, Tactic.HIDDEN_PAIR, Tactic.LOCKED_PAIR,
        ),
        GROUPS(
            "groups", "Les groupes",
            Tactic.NAKED_TRIPLE, Tactic.HIDDEN_TRIPLE, Tactic.LOCKED_TRIPLE, Tactic.ALMOST_LOCKED_PAIR, Tactic.ALMOST_LOCKED_TRIPLE,
        ),
        ONE_DIGIT(
            "oneDigit", "Suivre un seul chiffre",
            Tactic.X_WING, Tactic.SKYSCRAPER, Tactic.TWO_STRING_KITE, Tactic.CRANE, Tactic.EMPTY_RECTANGLE,
        ),
        WINGS(
            "wings", "Les ailes",
            Tactic.XY_WING, Tactic.W_WING, Tactic.XYZ_WING, Tactic.XYZ_RING,
        ),
        ONE_SOLUTION(
            "oneSolution", "Une seule solution",
            Tactic.UNIQUE_RECTANGLE_1, Tactic.UNIQUE_RECTANGLE_4, Tactic.HIDDEN_RECTANGLE, Tactic.BUG_PLUS_ONE,
        ),
        FISH_AND_COLORS(
            "fishAndColors", "Poissons et couleurs",
            Tactic.SWORDFISH, Tactic.FINNED_X_WING, Tactic.FINNED_SWORDFISH, Tactic.SIMPLE_COLORING,
        ),
        LOCKED_SETS(
            "lockedSets", "Les ensembles",
            Tactic.WXYZ_WING, Tactic.ALS_XZ, Tactic.ALS_XY_WING, Tactic.FAT_RING,
        ),
        CHAINS(
            "chains", "Les chaînes",
            Tactic.X_CHAIN, Tactic.XY_CHAIN, Tactic.MEDUSA, Tactic.AIC, Tactic.GROUPED_AIC,
        ),

        // Maître : facultatifs, toujours ouverts
        MASTER_WINGS(
            "masterWings", "Autres ailes et groupes",
            Tactic.NAKED_QUAD, Tactic.HIDDEN_QUAD, Tactic.CHUTE_REMOTE_PAIR, Tactic.ERIP, Tactic.REMOTE_PAIR, Tactic.M_WING,
            Tactic.S_WING, Tactic.H_WING, Tactic.L_WING,
        ),
        MASTER_ONE_DIGIT(
            "masterOneDigit", "Autres motifs à un chiffre",
            Tactic.BROKEN_WING, Tactic.GROUPED_X_CHAIN, Tactic.DIGIT_TEMPLATES,
        ),
        MASTER_FISH(
            "masterFish", "Autres poissons",
            Tactic.SASHIMI_X_WING, Tactic.SASHIMI_SWORDFISH, Tactic.JELLYFISH, Tactic.FINNED_JELLYFISH, Tactic.SASHIMI_JELLYFISH,
            Tactic.FRANKEN_SWORDFISH, Tactic.MUTANT_FISH, Tactic.FRANKEN_JELLYFISH, Tactic.MUTANT_JELLYFISH, Tactic.KRAKEN_FISH,
            Tactic.KRAKEN_JELLYFISH,
        ),
        MASTER_UNIQUENESS(
            "masterUniqueness", "Unicité avancée",
            Tactic.UNIQUE_RECTANGLE_2, Tactic.UNIQUE_RECTANGLE_3, Tactic.UNIQUE_RECTANGLE_5, Tactic.UNIQUE_RECTANGLE_6,
            Tactic.AVOIDABLE_RECTANGLE, Tactic.AVOIDABLE_RECTANGLE_2, Tactic.AVOIDABLE_RECTANGLE_3, Tactic.EXTENDED_RECTANGLE,
            Tactic.EXTENDED_RECTANGLE_3, Tactic.EXTENDED_RECTANGLE_4, Tactic.INCOMPLETE_RECTANGLE, Tactic.LARGE_RECTANGLE,
            Tactic.UNIQUE_LOOP, Tactic.BUG_PLUS_N, Tactic.BUG_LITE, Tactic.REVERSE_BUG, Tactic.REVERSE_BUG_LITE, Tactic.BORESCOPER,
            Tactic.UNIQUE_MATRIX, Tactic.ROTATING_PATTERN, Tactic.QIU_PATTERN, Tactic.RECTANGLE_AIC, Tactic.DEADLY_PATTERN_CHAIN,
        ),
        MASTER_SYMMETRY(
            "masterSymmetry", "Symétries et indices",
            Tactic.CLUE_COVER, Tactic.GURTH_SYMMETRY, Tactic.ANTI_GURTH,
        ),
        MASTER_SETS(
            "masterSets", "Autres ensembles",
            Tactic.SUE_DE_COQ, Tactic.DISJOINT_SUBSET, Tactic.SUBSET_COUNT, Tactic.ALIGNED_PAIR, Tactic.ALIGNED_TRIPLE,
            Tactic.ALS_W_WING, Tactic.ALS_CHAIN, Tactic.ALS_AIC, Tactic.BLOSSOM_LOOP, Tactic.DEATH_BLOSSOM,
        ),
        MASTER_EXTREME(
            "masterExtreme", "Grilles extrêmes",
            Tactic.FIREWORK_TRIPLE, Tactic.FIREWORK_QUAD, Tactic.BIVALUE_ODDAGON, Tactic.TRIDAGON, Tactic.TRIDAGON_CHAIN,
            Tactic.THREE_DIGIT_PATTERN, Tactic.FOUR_DIGIT_PATTERN, Tactic.IMPOSSIBLE_PATTERN_CHAIN, Tactic.EXOCET,
            Tactic.ALIGNED_EXOCET, Tactic.SINGLE_TARGET_EXOCET, Tactic.SENIOR_EXOCET, Tactic.DOUBLE_EXOCET, Tactic.ALMOST_EXOCET,
            Tactic.SK_LOOP, Tactic.MULTI_SECTOR, Tactic.BRAID_ANALYSIS, Tactic.SET_EQUIVALENCE,
        ),
        MASTER_LAST_RESORT(
            "masterLastResort", "Dernier recours",
            Tactic.CELL_FORCING_CHAIN, Tactic.UNIT_FORCING_CHAIN, Tactic.CONTRADICTION_CHAIN, Tactic.FORCING_CHAIN,
            Tactic.CELL_FORCING_NET, Tactic.REGION_FORCING_NET, Tactic.FORCING_NET,
        );

        val tactics: List<Tactic> = tactics.asList()

        val isMaster: Boolean get() = this >= MASTER_WINGS

        /** Chapitre qui précède dans le parcours principal. `null` : premier chapitre, ou Maître. */
        val previous: Chapter? get() = if (isMaster || this == FIRST_STEPS) null else entries[ordinal - 1]

        /** Ce que le joueur a vu à la fin de ce chapitre du parcours : chapitres 1 à n. Maître : ses propres techniques. */
        val learned: List<Tactic> get() = if (isMaster) tactics else entries.take(ordinal + 1).flatMap { it.tactics }

        /** Chapitre 1 : l'exercice se voit sur les chiffres posés, aucun candidat n'est affiché. Ensuite, ils sont déjà remplis. */
        val showsCandidates: Boolean get() = this != FIRST_STEPS

        /** Exercices guidés puis seul, à réussir par technique. */
        val guidedCount: Int get() = if (isMaster) 0 else 2
        val soloCount: Int get() = 3

        /** Exercices mélangés et grilles entières de fin de chapitre. */
        val mixedCount: Int get() = if (isMaster) 0 else 5
        val gridCount: Int get() = if (isMaster) 0 else 1

        companion object {
            fun fromId(id: String): Chapter? = entries.firstOrNull { it.id == id }
        }
    }

    val main: List<Chapter> = Chapter.entries.filter { !it.isMaster }
    val master: List<Chapter> = Chapter.entries.filter { it.isMaster }

    private val chapters: Map<Tactic, Chapter> = Chapter.entries.flatMap { c -> c.tactics.map { it to c } }.toMap()

    /** `null` : technique ajoutée au moteur sans être rangée dans la campagne (un test le signale). */
    fun chapter(of: Tactic): Chapter? = chapters[of]
}

/**
 * Le coup le plus simple parmi ces techniques seulement, dans l'ordre du Coach : pour aider sur une grille de la campagne sans
 * montrer une technique pas encore vue. Les preuves par l'absurde n'y sont jamais.
 */
fun CoachSolver.nextStep(among: List<Tactic>): CoachStep? {
    val board = CoachBoard(this)
    if (board.isBroken) return null
    for (stage in CoachBoard.stages) for (t in stage.tactics) {
        if (t !in among || (t.needsUniqueness && !uniqueness)) continue
        val step = stage.find(board, t)
        if (step != null && step.tactic == t) return step
    }
    return null
}

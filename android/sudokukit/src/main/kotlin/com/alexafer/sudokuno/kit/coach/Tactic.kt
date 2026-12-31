package com.alexafer.sudokuno.kit.coach

import com.alexafer.sudokuno.kit.Level

/**
 * Le catalogue complet du Coach, dans l'ordre où il essaie les techniques (de la plus simple à la plus difficile).
 * Traduction de Tactic.swift.
 *
 * À ne pas confondre avec `Technique`, le catalogue FIGÉ qui classe les grilles et compte les points : `Tactic` ne sert
 * qu'à expliquer, aider et entraîner. On peut donc l'enrichir sans changer un seul code de grille.
 * `id` est un identifiant stable, commun avec iOS (sauvegardes, progression) : ne jamais le renommer.
 */
enum class Tactic(val id: String) {
    // Placements
    FULL_HOUSE("fullHouse"), HIDDEN_SINGLE_BOX("hiddenSingleBox"), HIDDEN_SINGLE_LINE("hiddenSingleLine"), NAKED_SINGLE("nakedSingle"),
    // Bases
    POINTING("pointing"), CLAIMING("claiming"),
    LOCKED_PAIR("lockedPair"), NAKED_PAIR("nakedPair"), HIDDEN_PAIR("hiddenPair"),
    LOCKED_TRIPLE("lockedTriple"), NAKED_TRIPLE("nakedTriple"), HIDDEN_TRIPLE("hiddenTriple"),
    // Motifs à un chiffre, ailes, coloriage
    X_WING("xWing"), SKYSCRAPER("skyscraper"), TWO_STRING_KITE("twoStringKite"), CRANE("crane"), EMPTY_RECTANGLE("emptyRectangle"),
    XY_WING("xyWing"), W_WING("wWing"), XYZ_WING("xyzWing"), SWORDFISH("swordfish"), NAKED_QUAD("nakedQuad"),
    SIMPLE_COLORING("simpleColoring"), REMOTE_PAIR("remotePair"),
    // Unicité
    UNIQUE_RECTANGLE_1("uniqueRectangle1"), UNIQUE_RECTANGLE_2("uniqueRectangle2"), UNIQUE_RECTANGLE_4("uniqueRectangle4"),
    UNIQUE_RECTANGLE_5("uniqueRectangle5"), UNIQUE_RECTANGLE_6("uniqueRectangle6"), UNIQUE_RECTANGLE_3("uniqueRectangle3"),
    HIDDEN_RECTANGLE("hiddenRectangle"), AVOIDABLE_RECTANGLE("avoidableRectangle"), BUG_PLUS_ONE("bugPlusOne"),
    EXTENDED_RECTANGLE("extendedRectangle"),
    // Poissons à nageoire, quadruplets
    HIDDEN_QUAD("hiddenQuad"), FINNED_X_WING("finnedXWing"), SASHIMI_X_WING("sashimiXWing"), JELLYFISH("jellyfish"),
    FINNED_SWORDFISH("finnedSwordfish"), SASHIMI_SWORDFISH("sashimiSwordfish"),
    FINNED_JELLYFISH("finnedJellyfish"), SASHIMI_JELLYFISH("sashimiJellyfish"),
    // Ensembles presque verrouillés et chaînes
    WXYZ_WING("wxyzWing"), ALS_XZ("alsXZ"), SUE_DE_COQ("sueDeCoq"),
    FIREWORK_TRIPLE("fireworkTriple"), FIREWORK_QUAD("fireworkQuad"), ALIGNED_PAIR("alignedPair"), BIVALUE_ODDAGON("bivalueOddagon"),
    X_CHAIN("xChain"), GROUPED_X_CHAIN("groupedXChain"), XY_CHAIN("xyChain"), MEDUSA("medusa"), AIC("aic"), GROUPED_AIC("groupedAIC"),
    ALS_XY_WING("alsXYWing"), ALS_CHAIN("alsChain"), ALS_AIC("alsAIC"), RECTANGLE_AIC("rectangleAIC"),
    FRANKEN_SWORDFISH("frankenSwordfish"), MUTANT_FISH("mutantFish"), TRIDAGON("tridagon"), SK_LOOP("skLoop"),
    EXOCET("exocet"), MULTI_SECTOR("multiSector"),
    // Dernier recours
    DEATH_BLOSSOM("deathBlossom"), KRAKEN_FISH("krakenFish"), TRIDAGON_CHAIN("tridagonChain"),
    CELL_FORCING_CHAIN("cellForcingChain"), UNIT_FORCING_CHAIN("unitForcingChain"),
    CONTRADICTION_CHAIN("contradictionChain"), FORCING_CHAIN("forcingChain"),
    CELL_FORCING_NET("cellForcingNet"), REGION_FORCING_NET("regionForcingNet"), FORCING_NET("forcingNet");

    enum class Family(val id: String) {
        SINGLES("singles"), INTERSECTIONS("intersections"), SUBSETS("subsets"), FISH("fish"), SINGLE_DIGIT("singleDigit"),
        WINGS("wings"), COLORING("coloring"), UNIQUENESS("uniqueness"), LOCKED_SETS("lockedSets"), CHAINS("chains"),
        EXOTIC("exotic"), LAST_RESORT("lastResort"),
    }

    val rank: Int get() = ordinal

    val family: Family
        get() = when (this) {
            FULL_HOUSE, HIDDEN_SINGLE_BOX, HIDDEN_SINGLE_LINE, NAKED_SINGLE -> Family.SINGLES
            POINTING, CLAIMING -> Family.INTERSECTIONS
            LOCKED_PAIR, NAKED_PAIR, HIDDEN_PAIR, LOCKED_TRIPLE, NAKED_TRIPLE, HIDDEN_TRIPLE, NAKED_QUAD, HIDDEN_QUAD -> Family.SUBSETS
            X_WING, SWORDFISH, JELLYFISH, FINNED_X_WING, SASHIMI_X_WING, FINNED_SWORDFISH, SASHIMI_SWORDFISH,
            FINNED_JELLYFISH, SASHIMI_JELLYFISH, FRANKEN_SWORDFISH, MUTANT_FISH, KRAKEN_FISH -> Family.FISH
            SKYSCRAPER, TWO_STRING_KITE, CRANE, EMPTY_RECTANGLE -> Family.SINGLE_DIGIT
            XY_WING, W_WING, XYZ_WING, WXYZ_WING -> Family.WINGS
            SIMPLE_COLORING, MEDUSA -> Family.COLORING
            UNIQUE_RECTANGLE_1, UNIQUE_RECTANGLE_2, UNIQUE_RECTANGLE_3, UNIQUE_RECTANGLE_4, UNIQUE_RECTANGLE_5, UNIQUE_RECTANGLE_6,
            HIDDEN_RECTANGLE, AVOIDABLE_RECTANGLE, BUG_PLUS_ONE, EXTENDED_RECTANGLE -> Family.UNIQUENESS
            ALS_XZ, SUE_DE_COQ, ALS_XY_WING, ALS_CHAIN, DEATH_BLOSSOM, ALIGNED_PAIR -> Family.LOCKED_SETS
            REMOTE_PAIR, X_CHAIN, GROUPED_X_CHAIN, XY_CHAIN, AIC, GROUPED_AIC, ALS_AIC, RECTANGLE_AIC -> Family.CHAINS
            FIREWORK_TRIPLE, FIREWORK_QUAD, BIVALUE_ODDAGON, TRIDAGON, TRIDAGON_CHAIN, SK_LOOP, EXOCET, MULTI_SECTOR -> Family.EXOTIC
            CELL_FORCING_CHAIN, UNIT_FORCING_CHAIN, CONTRADICTION_CHAIN, FORCING_CHAIN,
            CELL_FORCING_NET, REGION_FORCING_NET, FORCING_NET -> Family.LAST_RESORT
        }

    /** Repose sur l'hypothèse que la grille n'a qu'une solution (désactivable, voir `CoachSolver.uniqueness`). */
    val needsUniqueness: Boolean get() = family == Family.UNIQUENESS || this == RECTANGLE_AIC

    val isPlacement: Boolean get() = this <= NAKED_SINGLE

    /** Niveau auquel un joueur rencontre la technique (couleur, ordre de la campagne). N'influence jamais le classement d'une grille. */
    val level: Level
        get() = when {
            this <= NAKED_SINGLE -> Level.FACILE
            this <= HIDDEN_PAIR -> Level.MOYEN
            this <= X_WING -> Level.DIFFICILE
            this <= EXTENDED_RECTANGLE -> Level.EXPERT
            this <= GROUPED_AIC -> Level.DIABOLIQUE
            else -> Level.LEGENDE
        }

    companion object {
        fun fromId(id: String): Tactic? = entries.firstOrNull { it.id == id }
    }
}

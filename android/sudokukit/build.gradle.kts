import org.jetbrains.kotlin.gradle.dsl.JvmTarget

// Moteur Sudoku en Kotlin pur : copie EXACTE du SudokuKit Swift (ios/Packages/SudokuKit).
// Les codes de grille doivent donner la même grille sur iOS et Android : voir GoldenTest.
plugins {
    alias(libs.plugins.kotlin.jvm)
    alias(libs.plugins.kotlin.serialization)
}

java {
    sourceCompatibility = JavaVersion.VERSION_17
    targetCompatibility = JavaVersion.VERSION_17
}

kotlin {
    compilerOptions { jvmTarget.set(JvmTarget.JVM_17) }
}

// Banques de grilles et d'exercices : les fichiers du moteur Swift, sans copie.
sourceSets.main { resources.srcDir(rootDir.resolve("../ios/Packages/SudokuKit/Sources/SudokuKit/Resources")) }

dependencies {
    implementation(libs.kotlinx.serialization.json)
    testImplementation(libs.junit)
}

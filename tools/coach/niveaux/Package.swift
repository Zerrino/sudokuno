// swift-tools-version: 6.2
import PackageDescription

/// Outil hors de l'app : mesure les niveaux et fabrique la banque de grilles.
let package = Package(
    name: "niveaux",
    platforms: [.macOS(.v26)],
    dependencies: [.package(path: "../../../ios/Packages/SudokuKit")],
    targets: [.executableTarget(name: "niveaux", dependencies: ["SudokuKit"])]
)

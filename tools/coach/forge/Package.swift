// swift-tools-version: 6.2
import PackageDescription

// Outil de préparation, jamais livré dans l'app : fabrique `ios/Packages/SudokuKit/Sources/SudokuKit/Resources/practice-bank.txt`. Mode d'emploi : `swift run -c release forge`.
let package = Package(
    name: "forge",
    platforms: [.macOS(.v26)],
    dependencies: [.package(path: "../../../ios/Packages/SudokuKit")],
    targets: [.executableTarget(name: "forge", dependencies: ["SudokuKit"], swiftSettings: [.swiftLanguageMode(.v5)])]
)

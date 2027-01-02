// swift-tools-version: 6.2
import PackageDescription

// Outil de préparation, jamais livré dans l'app : fabrique `campaign.txt`. Mode d'emploi : en-tête de main.swift.
// Se compile avec `-Xswiftc -enable-testing` : il lit les recherches internes du Coach (`@testable import`).
let package = Package(
    name: "campagne",
    platforms: [.macOS(.v26)],
    dependencies: [.package(path: "../../../ios/Packages/SudokuKit")],
    targets: [.executableTarget(name: "campagne", dependencies: ["SudokuKit"], swiftSettings: [.swiftLanguageMode(.v5)])]
)

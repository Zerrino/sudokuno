// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "SudokuKit",
    platforms: [.iOS(.v26), .macOS(.v26)],
    products: [
        .library(name: "SudokuKit", targets: ["SudokuKit"]),
    ],
    targets: [
        .target(
            name: "SudokuKit",
            // Banques communes à iOS et Android : `android/sudokukit` lit le même dossier.
            resources: [.process("Resources")]
        ),
        .testTarget(
            name: "SudokuKitTests",
            dependencies: ["SudokuKit"]
        ),
    ]
)

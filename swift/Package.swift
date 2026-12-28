// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "RiceMathNumconv",
    products: [
        .library(name: "RiceMathNumconv", targets: ["RiceMathNumconv"]),
    ],
    targets: [
        .systemLibrary(name: "CRiceMathNumconv", path: "Sources/CRiceMathNumconv"),
        .target(name: "RiceMathNumconv", dependencies: ["CRiceMathNumconv"]),
        .executableTarget(name: "RiceMathNumconvExample", dependencies: ["RiceMathNumconv"]),
        .testTarget(
            name: "RiceMathNumconvTests",
            dependencies: ["RiceMathNumconv", "CRiceMathNumconv"],
            path: "tests/RiceMathNumconvTests"
        ),
    ],
    swiftLanguageModes: [.v6]
)

// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "acoustics",
    platforms: [.macOS(.v27), .iOS(.v27), .tvOS(.v27), .watchOS(.v27), .visionOS(.v27)],
    products: [.library(name: "Acoustics", targets: ["Acoustics"])],
    dependencies: [
        .package(url: "https://github.com/rule-codes/density", branch: "main"),
        .package(url: "https://github.com/rule-codes/velocity", branch: "main"),
        .package(url: "https://github.com/rule-codes/viscosity", branch: "main"),
    ],
    targets: [
        .target(
            name: "Acoustics",
            dependencies: [
                .product(name: "Density", package: "density"),
                .product(name: "Velocity", package: "velocity"),
                .product(name: "Viscosity", package: "viscosity"),
            ]
        ),
        .testTarget(
            name: "Acoustics Tests",
            dependencies: [
                .target(name: "Acoustics")
            ]
        ),
    ],
    swiftLanguageModes: [.v6]
)

for target in package.targets where ![.system, .binary, .plugin, .macro].contains(target.type) {
    target.swiftSettings =
        (target.swiftSettings ?? []) + [
            .strictMemorySafety(),
            .enableUpcomingFeature("ExistentialAny"),
            .enableUpcomingFeature("InternalImportsByDefault"),
            .enableUpcomingFeature("MemberImportVisibility"),
            .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
            .enableUpcomingFeature("InferIsolatedConformances"),
            .enableExperimentalFeature("Lifetimes"),
            .treatAllWarnings(as: .error),
        ]
}

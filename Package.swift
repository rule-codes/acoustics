// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "acoustics",
    platforms: [.macOS(.v27), .iOS(.v27), .tvOS(.v27), .watchOS(.v27), .visionOS(.v27)],
    products: [
        .library(name: "Acoustics", targets: ["Acoustics"]),
        .library(name: "Acoustics Cavity", targets: ["Acoustics Cavity"]),
        .library(name: "Acoustics Fracture", targets: ["Acoustics Fracture"]),
        .library(name: "Acoustics Membrane", targets: ["Acoustics Membrane"]),
        .library(name: "Acoustics Plate", targets: ["Acoustics Plate"]),
        .library(name: "Acoustics Radiation", targets: ["Acoustics Radiation"]),
        .library(name: "Acoustics Resonator", targets: ["Acoustics Resonator"]),
        .library(name: "Acoustics Shell", targets: ["Acoustics Shell"]),
        .library(name: "Acoustics Striker", targets: ["Acoustics Striker"]),
        .library(name: "Acoustics String", targets: ["Acoustics String"]),
        .library(name: "Acoustics Tube", targets: ["Acoustics Tube"]),
        .library(name: "Acoustics Turbulence", targets: ["Acoustics Turbulence"]),
        .library(name: "Acoustics Voice", targets: ["Acoustics Voice"]),
    ],
    traits: [
        .trait(name: "Plate", description: "Acoustics Plate: a plate's modes, solved by Galerkin's method"),
        .trait(name: "Shell", description: "Acoustics Shell: a shell's modes, solved by Galerkin's method", enabledTraits: ["Plate"]),
        .trait(name: "Cavity", description: "Acoustics Cavity: a cavity's modes, solved by Galerkin's method"),
        .trait(name: "Radiation", description: "Acoustics Radiation: radiation into the air, solved by Galerkin's method"),
        .trait(name: "Striker", description: "Acoustics Striker: a body that strikes"),
        .trait(name: "Resonator", description: "Acoustics Resonator: a body struck and set ringing", enabledTraits: ["Striker"]),
        .trait(name: "String", description: "Acoustics String: a string set ringing", enabledTraits: ["Resonator"]),
        .trait(
            name: "Fracture",
            description: "Acoustics Fracture: a body that breaks, and its fragments set ringing",
            enabledTraits: ["Plate", "Resonator", "Striker"]
        ),
        .trait(
            name: "Galerkin",
            description: "Deprecated: Plate, Shell, Cavity and Radiation, each its own trait now",
            enabledTraits: ["Plate", "Shell", "Cavity", "Radiation"]
        ),
        .trait(
            name: "Contact",
            description: "Deprecated: Striker, Resonator, String and Fracture, each its own trait now",
            enabledTraits: ["Striker", "Resonator", "String", "Fracture"]
        ),
        .trait(name: "Tube", description: "Acoustics Tube: sound that runs both ways through a tube of changing width"),
        .trait(name: "Bessel", description: "Membrane: a drum head's modes in Bessel functions"),
        .trait(name: "Threefry", description: "Turbulence: noise drawn from a Threefry generator"),
        .trait(name: "Fourier", description: "Voice: a source-filter voice shaped in the Fourier domain", enabledTraits: ["Tube"]),
    ],
    dependencies: [
        .package(url: "https://github.com/rule-codes/product", branch: "main", traits: ["Macro"]),
        .package(url: "https://github.com/rule-codes/density", branch: "main"),
        .package(url: "https://github.com/rule-codes/velocity", branch: "main"),
        .package(url: "https://github.com/rule-codes/viscosity", branch: "main"),
        .package(url: "https://github.com/rule-codes/galerkin", branch: "main"),
        .package(url: "https://github.com/rule-codes/sparse", branch: "main"),
        .package(url: "https://github.com/rule-codes/eigen", branch: "main"),
        .package(url: "https://github.com/rule-codes/point", branch: "main"),
        .package(url: "https://github.com/rule-codes/space", branch: "main"),
        .package(url: "https://github.com/rule-codes/frequency", branch: "main"),
        .package(url: "https://github.com/rule-codes/mass", branch: "main"),
        .package(url: "https://github.com/rule-codes/mesh", branch: "main"),
        .package(url: "https://github.com/rule-codes/complex", branch: "main"),
        .package(url: "https://github.com/rule-codes/numeric", branch: "main"),
        .package(url: "https://github.com/rule-codes/contact", branch: "main"),
        .package(url: "https://github.com/rule-codes/acceleration", branch: "main"),
        .package(url: "https://github.com/rule-codes/decay", branch: "main"),
        .package(url: "https://github.com/rule-codes/loss", branch: "main"),
        .package(url: "https://github.com/rule-codes/modulus", branch: "main"),
        .package(url: "https://github.com/rule-codes/strain", branch: "main"),
        .package(url: "https://github.com/rule-codes/pressure", branch: "main"),
        .package(url: "https://github.com/rule-codes/stress", branch: "main"),
        .package(url: "https://github.com/rule-codes/threefry", branch: "main"),
        .package(url: "https://github.com/rule-codes/bessel", branch: "main"),
        .package(url: "https://github.com/rule-codes/cardinal", branch: "main"),
        .package(url: "https://github.com/rule-codes/angle", branch: "main"),
        .package(url: "https://github.com/rule-codes/tension", branch: "main"),
        .package(url: "https://github.com/rule-codes/wavenumber", branch: "main"),
        .package(url: "https://github.com/rule-codes/power", branch: "main"),
        .package(url: "https://github.com/rule-codes/energy", branch: "main"),
        .package(url: "https://github.com/rule-codes/force", branch: "main"),
        .package(url: "https://github.com/rule-codes/stiffness", branch: "main"),
        .package(url: "https://github.com/rule-codes/standard-library-extensions", branch: "main"),
        .package(url: "https://github.com/rule-codes/friction", branch: "main"),
        .package(url: "https://github.com/rule-codes/rigidity", branch: "main"),
        .package(url: "https://github.com/rule-codes/slowness", branch: "main"),
        .package(url: "https://github.com/rule-codes/fourier", branch: "main"),
        .package(url: "https://github.com/rule-codes/flow", branch: "main"),
        .package(url: "https://github.com/rule-codes/index", branch: "main"),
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
        .target(
            name: "Acoustics Cavity",
            dependencies: [
                .target(name: "Acoustics"),
                .product(name: "Index", package: "index"),
                .product(name: "Galerkin", package: "galerkin"),
                .product(name: "Eigen", package: "eigen"),
                .product(name: "Point", package: "point"),
                .product(name: "Space", package: "space"),
                .product(name: "Frequency", package: "frequency"),
                .product(name: "Mass", package: "mass"),
                .product(name: "Complex", package: "complex"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Standard Library Extensions", package: "standard-library-extensions"),
            ]
        ),
        .testTarget(
            name: "Acoustics Cavity Tests",
            dependencies: [
                .target(name: "Acoustics Cavity"),
                .target(name: "Acoustics Plate"),
                .target(name: "Acoustics Shell"),
                .product(name: "Mesh", package: "mesh", condition: .when(traits: ["Cavity"])),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions"),
            ]
        ),
        .target(
            name: "Acoustics Fracture",
            dependencies: [
                .product(name: "Standard Library Extensions", package: "standard-library-extensions"),
                .target(name: "Acoustics"),
                .target(name: "Acoustics Plate"),
                .target(name: "Acoustics Resonator"),
                .target(name: "Acoustics Striker"),
                .product(name: "Contact", package: "contact"),
                .product(name: "Acceleration", package: "acceleration"),
                .product(name: "Decay", package: "decay"),
                .product(name: "Frequency", package: "frequency"),
                .product(name: "Loss", package: "loss"),
                .product(name: "Mass", package: "mass"),
                .product(name: "Modulus", package: "modulus"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Strain", package: "strain"),
                .product(name: "Pressure", package: "pressure"),
                .product(name: "Stress", package: "stress"),
                .product(name: "Threefry", package: "threefry"),
            ]
        ),
        .testTarget(
            name: "Acoustics Fracture Tests",
            dependencies: [
                .target(name: "Acoustics Fracture"),
                .product(name: "Numeric", package: "numeric", condition: .when(traits: ["Fracture"])),
            ]
        ),
        .target(
            name: "Acoustics Membrane",
            dependencies: [
                .target(name: "Acoustics"),
                .product(name: "Bessel", package: "bessel", condition: .when(traits: ["Bessel"])),
                .product(name: "Cardinal", package: "cardinal", condition: .when(traits: ["Bessel"])),
                .product(name: "Angle", package: "angle", condition: .when(traits: ["Bessel"])),
                .product(name: "Decay", package: "decay", condition: .when(traits: ["Bessel"])),
                .product(name: "Density", package: "density", condition: .when(traits: ["Bessel"])),
                .product(name: "Frequency", package: "frequency", condition: .when(traits: ["Bessel"])),
                .product(name: "Numeric", package: "numeric", condition: .when(traits: ["Bessel"])),
                .product(name: "Space", package: "space", condition: .when(traits: ["Bessel"])),
                .product(name: "Tension", package: "tension", condition: .when(traits: ["Bessel"])),
                .product(name: "Wavenumber", package: "wavenumber", condition: .when(traits: ["Bessel"])),
            ]
        ),
        .testTarget(
            name: "Acoustics Membrane Tests",
            dependencies: [
                .target(name: "Acoustics Membrane")
            ]
        ),
        .target(
            name: "Acoustics Plate",
            dependencies: [
                .target(name: "Acoustics"),
                .product(name: "Index", package: "index"),
                .product(name: "Eigen", package: "eigen"),
                .product(name: "Galerkin", package: "galerkin"),
                .product(name: "Mesh", package: "mesh"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Density", package: "density"),
                .product(name: "Modulus", package: "modulus"),
                .product(name: "Strain", package: "strain"),
                .product(name: "Frequency", package: "frequency"),
            ]
        ),
        .testTarget(
            name: "Acoustics Plate Tests",
            dependencies: [
                .target(name: "Acoustics Plate"),
                .product(name: "Bessel", package: "bessel", condition: .when(traits: ["Plate"])),
                .product(name: "Numeric", package: "numeric", condition: .when(traits: ["Plate"])),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions", condition: .when(traits: ["Plate"])),
            ]
        ),
        .target(
            name: "Acoustics Radiation",
            dependencies: [
                .target(name: "Acoustics"),
                .product(name: "Galerkin", package: "galerkin"),
                .product(name: "Mesh", package: "mesh"),
                .product(name: "Complex", package: "complex"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Frequency", package: "frequency"),
                .product(name: "Pressure", package: "pressure"),
                .product(name: "Power", package: "power"),
            ]
        ),
        .testTarget(
            name: "Acoustics Radiation Tests",
            dependencies: [
                .target(name: "Acoustics Radiation"),
                .target(name: "Acoustics Plate"),
                .product(name: "Bessel", package: "bessel", condition: .when(traits: ["Radiation"])),
                .product(name: "Numeric", package: "numeric", condition: .when(traits: ["Radiation"])),
            ]
        ),
        .target(
            name: "Acoustics Resonator",
            dependencies: [
                .product(name: "Product Macro", package: "product"),
                .target(name: "Acoustics"),
                .target(name: "Acoustics Striker"),
                .product(name: "Decay", package: "decay"),
                .product(name: "Energy", package: "energy"),
                .product(name: "Force", package: "force"),
                .product(name: "Frequency", package: "frequency"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Space", package: "space"),
                .product(name: "Stiffness", package: "stiffness"),
                .product(name: "Velocity", package: "velocity"),
            ]
        ),
        .testTarget(
            name: "Acoustics Resonator Tests",
            dependencies: [
                .target(name: "Acoustics Resonator")
            ]
        ),
        .target(
            name: "Acoustics Shell",
            dependencies: [
                .product(name: "Standard Library Extensions", package: "standard-library-extensions"),
                .target(name: "Acoustics"),
                .product(name: "Index", package: "index"),
                .product(name: "Galerkin", package: "galerkin"),
                .product(name: "Sparse", package: "sparse"),
                .product(name: "Eigen", package: "eigen"),
                .target(name: "Acoustics Plate"),
            ]
        ),
        .testTarget(
            name: "Acoustics Shell Tests",
            dependencies: [
                .target(name: "Acoustics Shell"),
                .product(name: "Numeric", package: "numeric", condition: .when(traits: ["Shell"])),
                .product(name: "Standard Library Extensions Test Support", package: "standard-library-extensions", condition: .when(traits: ["Shell"])),
            ]
        ),
        .target(
            name: "Acoustics Striker",
            dependencies: [
                .target(name: "Acoustics"),
                .product(name: "Contact", package: "contact"),
                .product(name: "Mass", package: "mass"),
            ]
        ),
        .testTarget(
            name: "Acoustics Striker Tests",
            dependencies: [
                .target(name: "Acoustics Striker")
            ]
        ),
        .target(
            name: "Acoustics String",
            dependencies: [
                .product(name: "Product Macro", package: "product"),
                .product(name: "Standard Library Extensions", package: "standard-library-extensions"),
                .product(name: "Standard Library Extensions Span", package: "standard-library-extensions"),
                .target(name: "Acoustics"),
                .target(name: "Acoustics Resonator"),
                .product(name: "Contact", package: "contact"),
                .product(name: "Decay", package: "decay"),
                .product(name: "Density", package: "density"),
                .product(name: "Friction", package: "friction"),
                .product(name: "Frequency", package: "frequency"),
                .product(name: "Loss", package: "loss"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Rigidity", package: "rigidity"),
                .product(name: "Slowness", package: "slowness"),
                .product(name: "Velocity", package: "velocity"),
                .product(name: "Viscosity", package: "viscosity"),
                .product(name: "Wavenumber", package: "wavenumber"),
            ]
        ),
        .testTarget(
            name: "Acoustics String Tests",
            dependencies: [
                .product(name: "Standard Library Extensions", package: "standard-library-extensions", condition: .when(traits: ["String"])),
                .product(name: "Wavenumber", package: "wavenumber", condition: .when(traits: ["String"])),
                .target(name: "Acoustics String"),
            ]
        ),
        .target(
            name: "Acoustics Tube",
            dependencies: [
                .product(name: "Product Macro", package: "product"),
                .target(name: "Acoustics"),
                .product(name: "Cardinal", package: "cardinal"),
                .product(name: "Complex", package: "complex"),
                .product(name: "Flow", package: "flow"),
                .product(name: "Frequency", package: "frequency"),
                .product(name: "Numeric", package: "numeric"),
                .product(name: "Pressure", package: "pressure"),
                .product(name: "Space", package: "space"),
            ]
        ),
        .testTarget(
            name: "Acoustics Tube Tests",
            dependencies: [
                .target(name: "Acoustics Tube"),
                .product(name: "Numeric", package: "numeric"),
            ]
        ),
        .target(
            name: "Acoustics Turbulence",
            dependencies: [
                .product(name: "Standard Library Extensions", package: "standard-library-extensions", condition: .when(traits: ["Threefry"])),
                .target(name: "Acoustics"),
                .product(name: "Frequency", package: "frequency", condition: .when(traits: ["Threefry"])),
                .product(name: "Numeric", package: "numeric", condition: .when(traits: ["Threefry"])),
                .product(name: "Power", package: "power", condition: .when(traits: ["Threefry"])),
                .product(name: "Pressure", package: "pressure", condition: .when(traits: ["Threefry"])),
                .product(name: "Threefry", package: "threefry", condition: .when(traits: ["Threefry"])),
            ]
        ),
        .testTarget(
            name: "Acoustics Turbulence Tests",
            dependencies: [
                .target(name: "Acoustics Turbulence"),
                .product(name: "Numeric", package: "numeric", condition: .when(traits: ["Threefry"])),
            ]
        ),
        .target(
            name: "Acoustics Voice",
            dependencies: [
                .product(name: "Product Macro", package: "product", condition: .when(traits: ["Fourier"])),
                .product(name: "Standard Library Extensions", package: "standard-library-extensions", condition: .when(traits: ["Fourier"])),
                .target(name: "Acoustics"),
                .target(name: "Acoustics Tube"),
                .product(name: "Fourier", package: "fourier", condition: .when(traits: ["Fourier"])),
                .product(name: "Numeric", package: "numeric", condition: .when(traits: ["Fourier"])),
                .product(name: "Space", package: "space", condition: .when(traits: ["Fourier"])),
                .product(name: "Frequency", package: "frequency", condition: .when(traits: ["Fourier"])),
                .product(name: "Pressure", package: "pressure", condition: .when(traits: ["Fourier"])),
                .product(name: "Flow", package: "flow", condition: .when(traits: ["Fourier"])),
                .product(name: "Mass", package: "mass", condition: .when(traits: ["Fourier"])),
                .product(name: "Stiffness", package: "stiffness", condition: .when(traits: ["Fourier"])),
                .product(name: "Loss", package: "loss", condition: .when(traits: ["Fourier"])),
            ]
        ),
        .testTarget(
            name: "Acoustics Voice Tests",
            dependencies: [
                .target(name: "Acoustics Voice")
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

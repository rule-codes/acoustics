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
        .trait(name: "Bessel", description: "Membrane: a drum head's modes in Bessel functions"),
        .trait(name: "Threefry", description: "Turbulence: noise drawn from a Threefry generator"),
        .trait(name: "Fourier", description: "Voice: a source-filter voice shaped in the Fourier domain"),
    ],
    dependencies: [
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
                .product(name: "Index", package: "index", condition: .when(traits: ["Cavity"])),
                .product(name: "Galerkin", package: "galerkin", condition: .when(traits: ["Cavity"])),
                .product(name: "Sparse", package: "sparse", condition: .when(traits: ["Cavity"])),
                .product(name: "Eigen", package: "eigen", condition: .when(traits: ["Cavity"])),
                .product(name: "Point", package: "point", condition: .when(traits: ["Cavity"])),
                .product(name: "Space", package: "space", condition: .when(traits: ["Cavity"])),
                .product(name: "Frequency", package: "frequency", condition: .when(traits: ["Cavity"])),
                .product(name: "Mass", package: "mass", condition: .when(traits: ["Cavity"])),
                .product(name: "Complex", package: "complex", condition: .when(traits: ["Cavity"])),
                .product(name: "Numeric", package: "numeric", condition: .when(traits: ["Cavity"])),
            ]
        ),
        .testTarget(
            name: "Acoustics Cavity Tests",
            dependencies: [
                .target(name: "Acoustics Cavity"),
                .target(name: "Acoustics Plate"),
                .target(name: "Acoustics Shell"),
                .product(name: "Mesh", package: "mesh", condition: .when(traits: ["Cavity"])),
            ]
        ),
        .target(
            name: "Acoustics Fracture",
            dependencies: [
                .product(name: "Standard Library Extensions", package: "standard-library-extensions", condition: .when(traits: ["Fracture"])),
                .target(name: "Acoustics"),
                .target(name: "Acoustics Plate"),
                .target(name: "Acoustics Resonator"),
                .target(name: "Acoustics Striker"),
                .product(name: "Contact", package: "contact", condition: .when(traits: ["Fracture"])),
                .product(name: "Acceleration", package: "acceleration", condition: .when(traits: ["Fracture"])),
                .product(name: "Decay", package: "decay", condition: .when(traits: ["Fracture"])),
                .product(name: "Frequency", package: "frequency", condition: .when(traits: ["Fracture"])),
                .product(name: "Loss", package: "loss", condition: .when(traits: ["Fracture"])),
                .product(name: "Mass", package: "mass", condition: .when(traits: ["Fracture"])),
                .product(name: "Modulus", package: "modulus", condition: .when(traits: ["Fracture"])),
                .product(name: "Numeric", package: "numeric", condition: .when(traits: ["Fracture"])),
                .product(name: "Strain", package: "strain", condition: .when(traits: ["Fracture"])),
                .product(name: "Pressure", package: "pressure", condition: .when(traits: ["Fracture"])),
                .product(name: "Stress", package: "stress", condition: .when(traits: ["Fracture"])),
                .product(name: "Threefry", package: "threefry", condition: .when(traits: ["Fracture"])),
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
                .product(name: "Index", package: "index", condition: .when(traits: ["Plate"])),
                .product(name: "Sparse", package: "sparse", condition: .when(traits: ["Plate"])),
                .product(name: "Eigen", package: "eigen", condition: .when(traits: ["Plate"])),
                .product(name: "Galerkin", package: "galerkin", condition: .when(traits: ["Plate"])),
                .product(name: "Mesh", package: "mesh", condition: .when(traits: ["Plate"])),
                .product(name: "Numeric", package: "numeric", condition: .when(traits: ["Plate"])),
                .product(name: "Density", package: "density", condition: .when(traits: ["Plate"])),
                .product(name: "Modulus", package: "modulus", condition: .when(traits: ["Plate"])),
                .product(name: "Strain", package: "strain", condition: .when(traits: ["Plate"])),
                .product(name: "Frequency", package: "frequency", condition: .when(traits: ["Plate"])),
            ]
        ),
        .testTarget(
            name: "Acoustics Plate Tests",
            dependencies: [
                .target(name: "Acoustics Plate"),
                .product(name: "Bessel", package: "bessel", condition: .when(traits: ["Plate"])),
                .product(name: "Numeric", package: "numeric", condition: .when(traits: ["Plate"])),
            ]
        ),
        .target(
            name: "Acoustics Radiation",
            dependencies: [
                .target(name: "Acoustics"),
                .product(name: "Galerkin", package: "galerkin", condition: .when(traits: ["Radiation"])),
                .product(name: "Mesh", package: "mesh", condition: .when(traits: ["Radiation"])),
                .product(name: "Complex", package: "complex", condition: .when(traits: ["Radiation"])),
                .product(name: "Numeric", package: "numeric", condition: .when(traits: ["Radiation"])),
                .product(name: "Frequency", package: "frequency", condition: .when(traits: ["Radiation"])),
                .product(name: "Pressure", package: "pressure", condition: .when(traits: ["Radiation"])),
                .product(name: "Power", package: "power", condition: .when(traits: ["Radiation"])),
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
                .target(name: "Acoustics"),
                .target(name: "Acoustics Striker"),
                .product(name: "Decay", package: "decay", condition: .when(traits: ["Resonator"])),
                .product(name: "Energy", package: "energy", condition: .when(traits: ["Resonator"])),
                .product(name: "Force", package: "force", condition: .when(traits: ["Resonator"])),
                .product(name: "Frequency", package: "frequency", condition: .when(traits: ["Resonator"])),
                .product(name: "Numeric", package: "numeric", condition: .when(traits: ["Resonator"])),
                .product(name: "Space", package: "space", condition: .when(traits: ["Resonator"])),
                .product(name: "Stiffness", package: "stiffness", condition: .when(traits: ["Resonator"])),
                .product(name: "Velocity", package: "velocity", condition: .when(traits: ["Resonator"])),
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
                .target(name: "Acoustics"),
                .product(name: "Index", package: "index", condition: .when(traits: ["Shell"])),
                .product(name: "Galerkin", package: "galerkin", condition: .when(traits: ["Shell"])),
                .product(name: "Sparse", package: "sparse", condition: .when(traits: ["Shell"])),
                .product(name: "Eigen", package: "eigen", condition: .when(traits: ["Shell"])),
                .target(name: "Acoustics Plate"),
            ]
        ),
        .testTarget(
            name: "Acoustics Shell Tests",
            dependencies: [
                .target(name: "Acoustics Shell"),
                .product(name: "Numeric", package: "numeric", condition: .when(traits: ["Shell"])),
            ]
        ),
        .target(
            name: "Acoustics Striker",
            dependencies: [
                .target(name: "Acoustics"),
                .product(name: "Contact", package: "contact", condition: .when(traits: ["Striker"])),
                .product(name: "Mass", package: "mass", condition: .when(traits: ["Striker"])),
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
                .product(name: "Standard Library Extensions Span", package: "standard-library-extensions", condition: .when(traits: ["String"])),
                .target(name: "Acoustics"),
                .target(name: "Acoustics Resonator"),
                .product(name: "Contact", package: "contact", condition: .when(traits: ["String"])),
                .product(name: "Decay", package: "decay", condition: .when(traits: ["String"])),
                .product(name: "Density", package: "density", condition: .when(traits: ["String"])),
                .product(name: "Friction", package: "friction", condition: .when(traits: ["String"])),
                .product(name: "Frequency", package: "frequency", condition: .when(traits: ["String"])),
                .product(name: "Loss", package: "loss", condition: .when(traits: ["String"])),
                .product(name: "Numeric", package: "numeric", condition: .when(traits: ["String"])),
                .product(name: "Rigidity", package: "rigidity", condition: .when(traits: ["String"])),
                .product(name: "Slowness", package: "slowness", condition: .when(traits: ["String"])),
                .product(name: "Velocity", package: "velocity", condition: .when(traits: ["String"])),
                .product(name: "Viscosity", package: "viscosity", condition: .when(traits: ["String"])),
                .product(name: "Wavenumber", package: "wavenumber", condition: .when(traits: ["String"])),
            ]
        ),
        .testTarget(
            name: "Acoustics String Tests",
            dependencies: [
                .product(name: "Wavenumber", package: "wavenumber", condition: .when(traits: ["String"])),
                .target(name: "Acoustics String"),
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
                .product(name: "Standard Library Extensions", package: "standard-library-extensions", condition: .when(traits: ["Fourier"])),
                .target(name: "Acoustics"),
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

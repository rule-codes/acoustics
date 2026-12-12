#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Testing
    import Acoustics

    extension Allocations {
        static let airDensity: Density.Value<Double> = Density.amount(1.204)
        static let airSpeed: Velocity.Value<Double> = Velocity.amount(343.2)
        static let airViscosity: Viscosity.Value<Double> = Viscosity.amount(1.8e-5)

        @Test
        func `Acoustics.Air.init(density:speed:viscosity:) makes air`() {
            Self.record("Acoustics.Air.init(density:speed:viscosity:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Air(density: Self.airDensity, speed: Self.airSpeed, viscosity: Self.airViscosity)
                )
            }
        }
    }
#endif

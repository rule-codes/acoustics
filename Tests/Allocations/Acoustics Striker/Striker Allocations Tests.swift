#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Testing
    import Acoustics_Striker

    extension Allocations {
        static let strikerMass: Mass.Value<Double> = Mass.kilograms(0.02)
        static let strikerContact = Contact(
            pushing: Force.newtons(2.0),
            at: Space.Physical.metres(0.0009765625),
            exponent: 2.5
        )

        @Test
        func `Acoustics.Striker.init(mass:contact:) makes a striker`() {
            Self.record("Acoustics.Striker.init(mass:contact:)", expected: 0) {
                Benchmark.consume(Acoustics.Striker(mass: Self.strikerMass, contact: Self.strikerContact))
            }
        }
    }
#endif

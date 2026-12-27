#if (os(macOS) || os(Linux)) && !DEBUG
    import Acoustics_Tube
    import Benchmark
    import Testing

    extension Allocations {
        static let tubeRate = Frequency.hertz(96_000.0)
        static let tubeLosing = Frequency.hertz(300.0)
        static let tubeFlow = Flow.Volume.amount(1e-6)
        static let tubeAreas: [Space::Space.Area<Space.Physical>.Value<Double>] = (0..<64).map {
            Space::Space.Area<Space.Physical>.amount(1e-4 * (1 + Double($0) / 64))
        }
        static let tubeSteepening = Acoustics.Tube.Steepening(sections: 8..<56)
        static let tubeTube = Acoustics.Tube(tubeAreas, stepped: tubeRate, losing: tubeLosing, steepening: tubeSteepening)

        @Test
        func `Acoustics.Tube.init(_:stepped:losing:ending:steepening:in:) of 64 areas, steepened`() {
            Self.record("Acoustics.Tube.init(_:stepped:losing:ending:steepening:in:)", expected: 15) {
                Benchmark.consume(
                    Acoustics.Tube(Self.tubeAreas, stepped: Self.tubeRate, losing: Self.tubeLosing, steepening: Self.tubeSteepening)
                )
            }
        }

        @Test
        func `Acoustics.Tube.section of a tube`() {
            Self.record("Acoustics.Tube.section", expected: 0) { Benchmark.consume(Self.tubeTube.section) }
        }

        @Test
        func `Acoustics.Tube.length of a tube`() {
            Self.record("Acoustics.Tube.length", expected: 0) { Benchmark.consume(Self.tubeTube.length) }
        }

        @Test
        func `Acoustics.Tube.radiated of a tube`() {
            Self.record("Acoustics.Tube.radiated", expected: 0) { Benchmark.consume(Self.tubeTube.radiated) }
        }

        @Test
        func `Acoustics.Tube.shape(_:) of a tube to the areas it has`() {
            var tube = Self.tubeTube
            tube.shape(Self.tubeAreas)
            Self.record("Acoustics.Tube.shape(_:)", expected: 4) {
                tube.shape(Self.tubeAreas)
                Benchmark.consume(tube.radiated)
            }
        }

        @Test
        func `Acoustics.Tube.impedance(at:) of 64 sections`() {
            Self.record("Acoustics.Tube.impedance(at:)", expected: 1) {
                Benchmark.consume(Self.tubeTube.impedance(at: Self.tubeLosing))
            }
        }

        @Test
        func `Acoustics.Tube.resonance(near:) of 64 sections`() {
            Self.record("Acoustics.Tube.resonance(near:)", expected: 150) {
                Benchmark.consume(Self.tubeTube.resonance(near: Self.tubeLosing))
            }
        }

        @Test
        func `Acoustics.Tube.pressure(blown:) of a tube`() {
            Self.record("Acoustics.Tube.pressure(blown:)", expected: 0) {
                Benchmark.consume(Self.tubeTube.pressure(blown: Self.tubeFlow))
            }
        }

        @Test
        func `Acoustics.Tube.flow(through:from:) of an opening`() {
            Self.record("Acoustics.Tube.flow(through:from:)", expected: 0) {
                Benchmark.consume(Self.tubeTube.flow(through: Space::Space.Area<Space.Physical>.amount(4e-6), from: Pressure.pascals(800.0)))
            }
        }

        @Test
        func `Acoustics.Tube.step(blown:) of 64 sections`() {
            var tube = Self.tubeTube
            tube.step(blown: Self.tubeFlow)
            Self.record("Acoustics.Tube.step(blown:)", expected: 0) {
                tube.step(blown: Self.tubeFlow)
                Benchmark.consume(tube.radiated)
            }
        }
    }
#endif

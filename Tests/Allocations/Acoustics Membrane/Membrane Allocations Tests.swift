#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Testing
    import Acoustics_Membrane

    extension Allocations {
        static let membraneRadius: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.32)
        static let membraneTension: Tension.Surface.Value<Double> = Tension.Surface.amount(5_360)
        static let membraneDensity: Density.Surface.Value<Double> = Density.Surface.amount(0.262)
        static let membraneHead = Acoustics.Membrane(
            radius: Self.membraneRadius,
            tension: Self.membraneTension,
            density: Self.membraneDensity,
            load: 3.95
        )
        static let membraneBelow: Frequency.Value<Double> = Frequency.hertz(600)
        static let membraneMode: Acoustics.Membrane.Mode = Self.membraneHead.modes(below: Self.membraneBelow)[0]
        static let membraneFrequency: Frequency.Value<Double> = Self.membraneHead.frequency(of: Self.membraneMode)
        static let membraneAngle: Angle.Radian.Value<Double> = Angle.Radian.amount(0.3)
        static let membraneDistance: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.1)
        static let membraneWidth: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.02)

        @Test
        func `Acoustics.Membrane.init(radius:tension:density:load:) makes a head`() {
            Self.record("Acoustics.Membrane.init(radius:tension:density:load:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Membrane(
                        radius: Self.membraneRadius,
                        tension: Self.membraneTension,
                        density: Self.membraneDensity,
                        load: 3.95
                    )
                )
            }
        }

        @Test
        func `Acoustics.Membrane.modes(below:in:) lists the modes below a frequency`() {
            Self.record("Acoustics.Membrane.modes(below:in:)", expected: 13) {
                Benchmark.consume(Self.membraneHead.modes(below: Self.membraneBelow, in: .room))
            }
        }

        @Test
        func `Acoustics.Membrane.wavenumber(of:) gives a mode's wavenumber`() {
            Self.record("Acoustics.Membrane.wavenumber(of:)", expected: 0) {
                Benchmark.consume(Self.membraneHead.wavenumber(of: Self.membraneMode))
            }
        }

        @Test
        func `Acoustics.Membrane.moved(by:in:) gives the moved mass per area`() {
            Self.record("Acoustics.Membrane.moved(by:in:)", expected: 0) {
                Benchmark.consume(Self.membraneHead.moved(by: Self.membraneMode, in: .room))
            }
        }

        @Test
        func `Acoustics.Membrane.frequency(of:in:) gives a mode's frequency`() {
            Self.record("Acoustics.Membrane.frequency(of:in:)", expected: 0) {
                Benchmark.consume(Self.membraneHead.frequency(of: Self.membraneMode, in: .room))
            }
        }

        @Test
        func `Acoustics.Membrane.shape(of:at:) gives a mode's shape at a distance`() {
            Self.record("Acoustics.Membrane.shape(of:at:)", expected: 0) {
                Benchmark.consume(Self.membraneHead.shape(of: Self.membraneMode, at: Self.membraneDistance))
            }
        }

        @Test
        func `Acoustics.Membrane.patch(of:across:) gives what a patch hears of a mode`() {
            Self.record("Acoustics.Membrane.patch(of:across:)", expected: 0) {
                Benchmark.consume(Self.membraneHead.patch(of: Self.membraneMode, across: Self.membraneWidth))
            }
        }

        @Test
        func `Acoustics.Membrane.mass(of:in:) gives a mode's mass`() {
            Self.record("Acoustics.Membrane.mass(of:in:)", expected: 0) {
                Benchmark.consume(Self.membraneHead.mass(of: Self.membraneMode, in: .room))
            }
        }

        @Test
        func `Acoustics.Membrane.stretch(of:) gives a mode's stretch`() {
            Self.record("Acoustics.Membrane.stretch(of:)", expected: 0) {
                Benchmark.consume(Self.membraneHead.stretch(of: Self.membraneMode))
            }
        }

        @Test
        func `Acoustics.Membrane.area(of:at:tilted:in:) gives a mode's area at an angle`() {
            Self.record("Acoustics.Membrane.area(of:at:tilted:in:)", expected: 0) {
                Benchmark.consume(
                    Self.membraneHead.area(
                        of: Self.membraneMode,
                        at: Self.membraneFrequency,
                        tilted: Self.membraneAngle,
                        in: .room
                    )
                )
            }
        }

        @Test
        func `Acoustics.Membrane.radiated(by:at:in:) gives a mode's radiation decay`() {
            Self.record("Acoustics.Membrane.radiated(by:at:in:)", expected: 0) {
                Benchmark.consume(Self.membraneHead.radiated(by: Self.membraneMode, at: Self.membraneFrequency, in: .room))
            }
        }
    }
#endif

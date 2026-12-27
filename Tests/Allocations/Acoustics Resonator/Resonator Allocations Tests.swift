#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Testing
    import Acoustics_Resonator

    extension Allocations {
        static let resonatorInterval: Time.Duration.Value<Double> = Time.Duration.seconds(1 / 48_000.0)
        static let resonatorFrequency: Frequency.Value<Double> = Frequency.hertz(131)
        static let resonatorDecay: Decay.Value<Double> = Decay.amount(3)
        static let resonatorMass: Mass.Value<Double> = Mass.kilograms(0.009)
        static let resonatorDriven: [Double] = [1.0, 0.5]
        static let resonatorHeard: [Acoustics.Resonator.Mode.Heard] = [
            Acoustics.Resonator.Mode.Heard(moving: 1.0, turning: 0.2)
        ]
        static let resonatorModes: [Acoustics.Resonator.Mode] = [
            (131.0, 0.9, 1.0), (207.0, 1.3, -0.7), (333.0, 0.6, 0.5), (1210.0, 1.1, 0.4),
        ].map {
            Acoustics.Resonator.Mode(
                frequency: Frequency.hertz($0.0),
                decay: Decay.amount(3),
                mass: Mass.kilograms($0.1 * 0.01),
                reach: $0.2,
                stretch: 0,
                driven: [$0.2, 0.5],
                heard: [Acoustics.Resonator.Mode.Heard(moving: $0.2, turning: 0.1)]
            )
        }
        static let resonatorManyModes: [Acoustics.Resonator.Mode] = (0..<40).map {
            Acoustics.Resonator.Mode(
                frequency: Frequency.hertz(131 + 97 * Double($0)),
                decay: Decay.amount(3),
                mass: Mass.kilograms(0.009),
                reach: 1.0,
                stretch: 0,
                driven: [1.0, 0.5],
                heard: [Acoustics.Resonator.Mode.Heard(moving: 1.0, turning: 0.1)]
            )
        }
        static let resonatorBody = Acoustics.Resonator(
            Self.resonatorModes,
            stiffening: .zero,
            every: Self.resonatorInterval
        )
        static let resonatorDisplacements: [Space::Space.Length<Space.Physical, Double>] = [
            Space.Physical.metres(0.001), Space.Physical.metres(-0.0005),
            Space.Physical.metres(0.0002), Space.Physical.metres(0.0001),
        ]
        static let resonatorVelocities: [Velocity.Value<Double>] = [
            Velocity.amount(0.1), Velocity.amount(0), Velocity.amount(-0.1), Velocity.amount(0),
        ]
        static let resonatorRinging: Acoustics.Resonator = {
            var resonator = Self.resonatorBody
            resonator.displace(to: Self.resonatorDisplacements, moving: Self.resonatorVelocities)
            return resonator
        }()
        static let resonatorStriker = Acoustics.Striker(
            mass: Mass.kilograms(0.012),
            contact: Contact(
                pushing: Force.newtons(1.5e9 * Double.math.pow(0x1p-10, 2.5)),
                at: Space.Physical.metres(0x1p-10),
                exponent: 2.5
            )
        )
        static let resonatorSpeed: Velocity.Value<Double> = Velocity.amount(2)
        static let resonatorStruck: Acoustics.Resonator = {
            var resonator = Self.resonatorBody
            resonator.strike(with: Self.resonatorStriker, at: Self.resonatorSpeed)
            return resonator
        }()
        static let resonatorForces: [Force.Value<Double>] = [Force.newtons(0.2), Force.newtons(-0.1)]

        @Test
        func `Acoustics.Resonator.Mode.Heard.init(moving:turning:) makes what an ear hears`() {
            Self.record("Acoustics.Resonator.Mode.Heard.init(moving:turning:)", expected: 0) {
                Benchmark.consume(Acoustics.Resonator.Mode.Heard(moving: 1.0, turning: 0.2))
            }
        }

        @Test
        func `Acoustics.Resonator.Mode.init(frequency:decay:mass:reach:stretch:driven:heard:) makes a mode`() {
            Self.record("Acoustics.Resonator.Mode.init(frequency:decay:mass:reach:stretch:driven:heard:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Resonator.Mode(
                        frequency: Self.resonatorFrequency,
                        decay: Self.resonatorDecay,
                        mass: Self.resonatorMass,
                        reach: 1.0,
                        stretch: 0.5,
                        driven: Self.resonatorDriven,
                        heard: Self.resonatorHeard
                    )
                )
            }
        }

        @Test
        func `Acoustics.Resonator.init(_:stiffening:every:) makes a resonator of many modes`() {
            Self.record("Acoustics.Resonator.init(_:stiffening:every:)", expected: 5) {
                Benchmark.consume(
                    Acoustics.Resonator(Self.resonatorManyModes, stiffening: .zero, every: Self.resonatorInterval)
                )
            }
        }

        @Test
        func `Acoustics.Resonator.displacements lists each mode's displacement`() {
            Self.record("Acoustics.Resonator.displacements", expected: 1) {
                Benchmark.consume(Self.resonatorRinging.displacements)
            }
        }

        @Test
        func `Acoustics.Resonator.displace(to:moving:) sets the modes`() {
            Self.record("Acoustics.Resonator.displace(to:moving:)", expected: 2) {
                var resonator = Self.resonatorBody
                resonator.displace(to: Self.resonatorDisplacements, moving: Self.resonatorVelocities)
                Benchmark.consume(resonator)
            }
        }

        @Test
        func `Acoustics.Resonator.strike(with:at:) starts a stroke`() {
            Self.record("Acoustics.Resonator.strike(with:at:)", expected: 0) {
                var resonator = Self.resonatorBody
                resonator.strike(with: Self.resonatorStriker, at: Self.resonatorSpeed)
                Benchmark.consume(resonator)
            }
        }

        @Test
        func `Acoustics.Resonator.struck says whether a striker is on`() {
            Self.record("Acoustics.Resonator.struck", expected: 0) {
                Benchmark.consume(Self.resonatorStruck.struck)
            }
        }

        @Test
        func `Acoustics.Resonator.energy sums the ringing energy`() {
            Self.record("Acoustics.Resonator.energy", expected: 0) {
                Benchmark.consume(Self.resonatorStruck.energy)
            }
        }

        @Test
        func `Acoustics.Resonator.advance(driven:) steps the resonator once`() {
            Self.record("Acoustics.Resonator.advance(driven:)", expected: 6) {
                var resonator = Self.resonatorStruck
                resonator.advance(driven: Self.resonatorForces)
                Benchmark.consume(resonator)
            }
        }
    }
#endif

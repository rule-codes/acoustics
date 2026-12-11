#if Resonator
    extension Acoustics.Resonator {
        public struct Mode: Hashable, Sendable {
            public var frequency: Frequency.Value<Double>
            public var decay: Decay.Value<Double>
            public var mass: Mass.Value<Double>
            public var reach: Double
            public var stretch: Double
            public var driven: [Double]
            public var heard: [Heard]

            public init(
                frequency: Frequency.Value<Double>,
                decay: Decay.Value<Double>,
                mass: Mass.Value<Double>,
                reach: Double,
                stretch: Double = 0,
                driven: [Double] = [],
                heard: [Heard] = []
            ) {
                self.frequency = frequency
                self.decay = decay
                self.mass = mass
                self.reach = reach
                self.stretch = stretch
                self.driven = driven
                self.heard = heard
            }
        }
    }
#endif

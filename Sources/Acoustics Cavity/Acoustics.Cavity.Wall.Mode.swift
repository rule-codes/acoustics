#if Cavity
    public import Mass

    extension Acoustics.Cavity.Wall {
        public struct Mode {
            public let frequency: Frequency.Value<Double>
            public let mass: Mass.Value<Double>
            public let loss: Double
            public let displacement: [Vector<3, Double>]

            @inlinable
            public init(
                frequency: Frequency.Value<Double>,
                mass: Mass.Value<Double>,
                loss: Double,
                displacement: [Vector<3, Double>]
            ) {
                self.frequency = frequency
                self.mass = mass
                self.loss = loss
                self.displacement = displacement
            }
        }
    }

    extension Acoustics.Cavity.Wall.Mode: Hashable {}

    extension Acoustics.Cavity.Wall.Mode: Sendable {}
#endif

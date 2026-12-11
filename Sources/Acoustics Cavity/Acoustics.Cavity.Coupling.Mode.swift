#if Cavity
    public import Mass

    extension Acoustics.Cavity.Coupling {
        public struct Mode {
            public let frequency: Frequency.Value<Double>
            public let mass: Mass.Value<Double>
            public let loss: Double
            public let volume: Space::Space.Volume<Space.Physical>.Value<Double>
            public let walls: [[Double]]
            public let openings: [Double]

            @inlinable
            public init(
                frequency: Frequency.Value<Double>,
                mass: Mass.Value<Double>,
                loss: Double,
                volume: Space::Space.Volume<Space.Physical>.Value<Double>,
                walls: [[Double]],
                openings: [Double]
            ) {
                self.frequency = frequency
                self.mass = mass
                self.loss = loss
                self.volume = volume
                self.walls = walls
                self.openings = openings
            }
        }
    }

    extension Acoustics.Cavity.Coupling.Mode: Hashable {}
    extension Acoustics.Cavity.Coupling.Mode: Sendable {}
#endif

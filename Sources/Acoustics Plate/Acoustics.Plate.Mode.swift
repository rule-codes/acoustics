#if Plate
    public import Density
    public import Frequency

    extension Acoustics.Plate {
        public struct Mode {
            public let frequency: Frequency.Value<Double>
            public let shape: [Double]
            public let mass: Mass.Value<Double>
            public let area: Space::Space.Area<Space.Physical>.Value<Double>
            public let efficiency: Double

            @inlinable
            public init(
                frequency: Frequency.Value<Double>,
                shape: [Double],
                mass: Mass.Value<Double>,
                area: Space::Space.Area<Space.Physical>.Value<Double>,
                efficiency: Double
            ) {
                self.frequency = frequency
                self.shape = shape
                self.mass = mass
                self.area = area
                self.efficiency = efficiency
            }
        }
    }

    extension Acoustics.Plate.Mode: Hashable {}
    extension Acoustics.Plate.Mode: Sendable {}
#endif

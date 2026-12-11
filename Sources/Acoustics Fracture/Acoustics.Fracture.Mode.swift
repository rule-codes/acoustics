#if Fracture
    extension Acoustics.Fracture {
        public struct Mode: Hashable, Sendable {
            public var frequency: Frequency.Value<Double>
            public var efficiency: Double
            public var corner: Double
            public var release: Velocity.Value<Double>

            @inlinable
            public init(
                frequency: Frequency.Value<Double>,
                efficiency: Double,
                corner: Double,
                release: Velocity.Value<Double>
            ) {
                self.frequency = frequency
                self.efficiency = efficiency
                self.corner = corner
                self.release = release
            }
        }
    }
#endif

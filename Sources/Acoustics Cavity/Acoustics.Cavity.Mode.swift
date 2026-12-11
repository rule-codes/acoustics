#if Cavity
    extension Acoustics.Cavity {
        public struct Mode {
            public let frequency: Frequency.Value<Double>
            public let shape: [Double]
            public let volume: Space::Space.Volume<Space.Physical>.Value<Double>

            @inlinable
            public init(frequency: Frequency.Value<Double>, shape: [Double], volume: Space::Space.Volume<Space.Physical>.Value<Double>) {
                self.frequency = frequency
                self.shape = shape
                self.volume = volume
            }
        }
    }

    extension Acoustics.Cavity.Mode: Hashable {}
    extension Acoustics.Cavity.Mode: Sendable {}
#endif

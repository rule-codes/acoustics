#if Shell
    public import Acoustics_Plate

    extension Acoustics.Shell {
        public struct Mode {
            public let frequency: Frequency.Value<Double>
            public let shape: [Vector<3, Double>]
            public let mass: Mass.Value<Double>

            @inlinable
            public init(frequency: Frequency.Value<Double>, shape: [Vector<3, Double>], mass: Mass.Value<Double>) {
                self.frequency = frequency
                self.shape = shape
                self.mass = mass
            }
        }
    }

    extension Acoustics.Shell.Mode: Hashable {}
    extension Acoustics.Shell.Mode: Sendable {}
#endif

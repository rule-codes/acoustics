#if Fourier
    public import Acoustics

    extension Acoustics.Voice {
        public struct Segment: Hashable, Sendable {
            public var mass: Mass.Value<Double>
            public var stiffness: Stiffness.Value<Double>
            public var loss: Loss.Value<Double>
            public var thickness: Space::Space.Measure<1, Space.Physical>.Value<Double>
            public var rest: Space::Space.Area<Space.Physical>.Value<Double>

            public init(
                mass: Mass.Value<Double>,
                stiffness: Stiffness.Value<Double>,
                loss: Loss.Value<Double>,
                thickness: Space::Space.Measure<1, Space.Physical>.Value<Double>,
                rest: Space::Space.Area<Space.Physical>.Value<Double>
            ) {
                self.mass = mass
                self.stiffness = stiffness
                self.loss = loss
                self.thickness = thickness
                self.rest = rest
            }
        }
    }
#endif

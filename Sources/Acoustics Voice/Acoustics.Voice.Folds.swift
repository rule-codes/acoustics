#if Fourier
    public import Acoustics

    extension Acoustics.Voice {
        public struct Folds: Hashable, Sendable {
            public var lower: Acoustics.Voice.Segment
            public var upper: Acoustics.Voice.Segment
            public var coupling: Stiffness.Value<Double>
            public var length: Space::Space.Measure<1, Space.Physical>.Value<Double>

            public init(
                lower: Acoustics.Voice.Segment,
                upper: Acoustics.Voice.Segment,
                coupling: Stiffness.Value<Double>,
                length: Space::Space.Measure<1, Space.Physical>.Value<Double>
            ) {
                self.lower = lower
                self.upper = upper
                self.coupling = coupling
                self.length = length
            }
        }
    }

    extension Acoustics.Voice.Folds {
        public static var human: Self {
            Self(
                lower: Acoustics.Voice.Segment(
                    mass: Mass.kilograms(0.125e-3),
                    stiffness: Stiffness.amount(80),
                    loss: Loss.amount(0.2),
                    thickness: Space.Physical.metres(2.5e-3),
                    rest: Space::Space.Area<Space.Physical>.amount(0.05e-4)
                ),
                upper: Acoustics.Voice.Segment(
                    mass: Mass.kilograms(0.025e-3),
                    stiffness: Stiffness.amount(8),
                    loss: Loss.amount(0.2),
                    thickness: Space.Physical.metres(0.5e-3),
                    rest: Space::Space.Area<Space.Physical>.amount(0.05e-4)
                ),
                coupling: Stiffness.amount(25),
                length: Space.Physical.metres(1.4e-2)
            )
        }

        public func scaled(by factor: Double) -> Self {
            func segment(_ part: Acoustics.Voice.Segment) -> Acoustics.Voice.Segment {
                Acoustics.Voice.Segment(
                    mass: part.mass * (factor * factor * factor),
                    stiffness: part.stiffness * factor,
                    loss: part.loss,
                    thickness: part.thickness * factor,
                    rest: part.rest * (factor * factor)
                )
            }
            return Self(lower: segment(lower), upper: segment(upper), coupling: coupling * factor, length: length * factor)
        }
    }
#endif

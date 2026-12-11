#if String
    internal import Numeric

    extension Acoustics.String {
        public struct Twist: Hashable, Sendable {
            public var speed: Velocity.Value<Double>
            public var inertia: Density.Linear.Value<Double>
            public var loss: Loss.Value<Double>

            public init(speed: Velocity.Value<Double>, inertia: Density.Linear.Value<Double>, loss: Loss.Value<Double>) {
                precondition(speed > .zero && inertia > .zero && loss >= .zero, "A twist needs a speed and an inertia.")
                self.speed = speed
                self.inertia = inertia
                self.loss = loss
            }
        }
    }

    extension Acoustics.String.Twist {
        public static func solid(
            density: Density.Linear.Value<Double>,
            speed: Velocity.Value<Double>,
            loss: Loss.Value<Double>
        ) -> Self {
            Self(speed: speed, inertia: Density.Linear.amount(density.underlying / 2), loss: loss)
        }

        public var impedance: Double { inertia.underlying * speed.underlying }
    }
#endif

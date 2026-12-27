#if String
    internal import Numeric

    extension Acoustics.String {
        public struct Twist: Hashable, Sendable {
            public let speed: Velocity.Value<Double>
            public let inertia: Density.Linear.Value<Double>
            public let loss: Loss.Value<Double>

            public init?(speed: Velocity.Value<Double>, inertia: Density.Linear.Value<Double>, loss: Loss.Value<Double>) {
                guard speed > .zero, inertia > .zero, loss >= .zero else { return nil }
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
        ) -> Self? {
            Self(speed: speed, inertia: Density.Linear.amount(density.underlying / 2), loss: loss)
        }

        public var impedance: Double { inertia.underlying * speed.underlying }
    }
#endif

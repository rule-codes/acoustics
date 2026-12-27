#if String
    internal import Numeric

    extension Acoustics.String {
        public struct Decay: Hashable, Sendable {
            public let steady: Decay::Decay.Value<Double>
            public let rising: Viscosity.Kinematic.Value<Double>

            public init?(
                steady: Decay::Decay.Value<Double> = .zero,
                rising: Viscosity.Kinematic.Value<Double> = .zero
            ) {
                guard steady.underlying >= 0, steady.underlying.isFinite, rising.underlying >= 0, rising.underlying.isFinite
                else { return nil }
                self.steady = steady
                self.rising = rising
            }

            private init(undamped _: Void) {
                steady = .zero
                rising = .zero
            }
        }
    }

    extension Acoustics.String.Decay {
        public static let none = Self(undamped: ())

        public init?(
            low: (frequency: Frequency.Value<Double>, time: Time.Duration.Value<Double>),
            high: (frequency: Frequency.Value<Double>, time: Time.Duration.Value<Double>),
            tension: Force.Value<Double>,
            density: Density.Linear.Value<Double>,
            stiffness: Rigidity.Flexural.Value<Double>
        ) {
            let speed = tension.underlying / density.underlying
            let bending = stiffness.underlying / density.underlying
            func wavenumber(_ frequency: Double) -> Double {
                let angular = 2 * Double.pi * frequency
                guard bending > 0 else { return angular * angular / speed }
                return (-speed + (speed * speed + 4 * bending * angular * angular).squareRoot())
                    / (2 * bending)
            }
            let near = wavenumber(low.frequency.underlying)
            let far = wavenumber(high.frequency.underlying)
            let scale = 3 * Double.math.log(10) / (far - near)
            self.init(
                steady: Decay::Decay.amount(scale * (far / low.time.underlying - near / high.time.underlying)),
                rising: Viscosity.Kinematic.amount(scale * (1 / high.time.underlying - 1 / low.time.underlying))
            )
        }
    }
#endif

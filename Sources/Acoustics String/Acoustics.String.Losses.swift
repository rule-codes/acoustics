#if String
    internal import Numeric

    extension Acoustics.String {
        public struct Losses: Hashable, Sendable {
            public var diameter: Space::Space.Length<Space.Physical, Double>
            public var air: Acoustics.Air?
            public var bending: Loss.Value<Double>
            public var steady: Loss.Value<Double>

            public init(
                diameter: Space::Space.Length<Space.Physical, Double>,
                air: Acoustics.Air? = .room,
                bending: Loss.Value<Double>,
                steady: Loss.Value<Double> = .zero
            ) {
                self.diameter = diameter
                self.air = air
                self.bending = bending
                self.steady = steady
            }
        }
    }

    extension Acoustics.String.Losses {
        public static let none = Self(diameter: .zero, air: nil, bending: .zero)

        public func loss(
            at frequency: Frequency.Value<Double>,
            tension: Force.Value<Double>,
            density: Density.Linear.Value<Double>,
            stiffness: Rigidity.Flexural.Value<Double>
        ) -> Loss.Value<Double> {
            let f = frequency.underlying
            guard f > 0 else { return .zero }
            let mu = density.underlying
            let pull = tension.underlying
            var total = steady.underlying
            if let air {
                let viscosity = air.viscosity.underlying
                let drag =
                    2 * Double.pi * viscosity
                    + 2 * Double.pi * diameter.underlying * (Double.pi * viscosity * air.density.underlying * f).squareRoot()
                total += drag / (2 * Double.pi * mu * f)
            }
            total += 4 * Double.pi * Double.pi * mu * stiffness.underlying * bending.underlying * f * f / (pull * pull)
            return Loss.amount(total)
        }

        public func decay(
            at frequency: Frequency.Value<Double>,
            tension: Force.Value<Double>,
            density: Density.Linear.Value<Double>,
            stiffness: Rigidity.Flexural.Value<Double>
        ) -> Decay::Decay.Value<Double> {
            let loss = loss(at: frequency, tension: tension, density: density, stiffness: stiffness)
            return Decay::Decay.amount(Double.pi * frequency.underlying * loss.underlying)
        }
    }

    extension Acoustics.String.Losses {
        public static func steel(diameter: Space::Space.Length<Space.Physical, Double>, in air: Acoustics.Air? = .room) -> Self {
            Self(diameter: diameter, air: air, bending: Loss.amount(4.5e-3), steady: Loss.amount(2.03e-4))
        }

        public static func nylon(diameter: Space::Space.Length<Space.Physical, Double>, in air: Acoustics.Air? = .room) -> Self {
            Self(diameter: diameter, air: air, bending: Loss.amount(2.0e-2), steady: Loss.amount(4.0e-4))
        }

        public static func gut(diameter: Space::Space.Length<Space.Physical, Double>, in air: Acoustics.Air? = .room) -> Self {
            Self(diameter: diameter, air: air, bending: Loss.amount(0.04))
        }
    }
#endif

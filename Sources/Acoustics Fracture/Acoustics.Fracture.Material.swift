#if Fracture
    internal import Numeric

    extension Acoustics.Fracture {
        public struct Material: Hashable, Sendable {
            public var young: Modulus.Young.Value<Double>
            public var density: Density.Value<Double>
            public var poisson: Strain.Ratio.Value<Double>
            public var surface: Double
            public var crack: Velocity.Value<Double>
            public var loss: Loss.Value<Double>
            public var rupture: Stress.Value<Double>

            @inlinable
            public init(
                young: Modulus.Young.Value<Double>,
                density: Density.Value<Double>,
                poisson: Strain.Ratio.Value<Double>,
                surface: Double,
                crack: Velocity.Value<Double>,
                loss: Loss.Value<Double>,
                rupture: Stress.Value<Double>
            ) {
                self.young = young
                self.density = density
                self.poisson = poisson
                self.surface = surface
                self.crack = crack
                self.loss = loss
                self.rupture = rupture
            }
        }
    }

    extension Acoustics.Fracture.Material {
        public static var glass: Self {
            Self(
                young: Modulus.Young.pascals(72e9),
                density: Density.amount(2500),
                poisson: Strain.Ratio.amount(0.22),
                surface: 3.9,
                crack: Velocity.amount(1500),
                loss: Loss.amount(0.001),
                rupture: Stress.amount(41e6)
            )
        }

        public var toughness: Double {
            let nu = poisson.underlying
            return (2 * surface * young.underlying / (1 - nu * nu)).squareRoot()
        }

        public func strength(flaw: Space::Space.Length<Space.Physical, Double>) -> Stress.Value<Double> {
            Stress.amount((2 * young.underlying * surface / (Double.pi * flaw.underlying)).squareRoot())
        }

        public var bar: Velocity.Value<Double> {
            Velocity.amount((young.underlying / density.underlying).squareRoot())
        }

        public func fragment(rate: Double) -> Space::Space.Length<Space.Physical, Double> {
            let ratio = 20.0.squareRoot() * toughness / (density.underlying * bar.underlying * rate)
            return Space.Physical.metres(Double.math.pow(ratio, 2.0 / 3.0))
        }
    }
#endif

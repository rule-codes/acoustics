#if Plate
    public import Density
    public import Modulus
    public import Strain

    extension Acoustics.Plate.Material {
        public struct Wood: Hashable, Sendable {
            public var density: Density.Value<Double>
            public var young: Young
            public var shear: Shear
            public var poisson: Poisson

            @inlinable
            public init(density: Density.Value<Double>, young: Young, shear: Shear, poisson: Poisson) {
                self.density = density
                self.young = young
                self.shear = shear
                self.poisson = poisson
            }
        }
    }

    extension Acoustics.Plate.Material.Wood {
        @inlinable
        init(
            specificGravity: Double,
            modulus: Double,
            ratios: (tangential: Double, radial: Double, lr: Double, lt: Double, rt: Double),
            poisson: (lr: Double, lt: Double)
        ) {
            let longitudinal = modulus * 1_000_000 * 1.1
            self.init(
                density: Density.amount(1_000 * specificGravity * 1.12),
                young: Young(
                    longitudinal: Modulus.Young.pascals(longitudinal),
                    radial: Modulus.Young.pascals(longitudinal * ratios.radial),
                    tangential: Modulus.Young.pascals(longitudinal * ratios.tangential)
                ),
                shear: Shear(
                    longitudinal: Shear.Longitudinal(
                        radial: Modulus.Shear.pascals(longitudinal * ratios.lr),
                        tangential: Modulus.Shear.pascals(longitudinal * ratios.lt)
                    ),
                    radial: Shear.Radial(tangential: Modulus.Shear.pascals(longitudinal * ratios.rt))
                ),
                poisson: Poisson(
                    radial: Strain.Ratio.amount(poisson.lr),
                    tangential: Strain.Ratio.amount(poisson.lt)
                )
            )
        }
    }

    extension Acoustics.Plate.Material.Wood {
        public static var spruce: Spruce { Spruce() }

        public static var westernRedcedar: Self {
            Self(
                specificGravity: 0.32,
                modulus: 7_700,
                ratios: (tangential: 0.055, radial: 0.081, lr: 0.087, lt: 0.086, rt: 0.005),
                poisson: (lr: 0.378, lt: 0.296)
            )
        }

        public static var douglasFir: Self {
            Self(
                specificGravity: 0.48,
                modulus: 13_400,
                ratios: (tangential: 0.050, radial: 0.068, lr: 0.064, lt: 0.078, rt: 0.007),
                poisson: (lr: 0.292, lt: 0.449)
            )
        }

        public static var yellowPoplar: Self {
            Self(
                specificGravity: 0.42,
                modulus: 10_900,
                ratios: (tangential: 0.043, radial: 0.092, lr: 0.075, lt: 0.069, rt: 0.011),
                poisson: (lr: 0.318, lt: 0.392)
            )
        }

        public static var blackWalnut: Self {
            Self(
                specificGravity: 0.55,
                modulus: 11_600,
                ratios: (tangential: 0.056, radial: 0.106, lr: 0.085, lt: 0.062, rt: 0.021),
                poisson: (lr: 0.495, lt: 0.632)
            )
        }
    }
#endif

#if Plate
    public import Density
    public import Modulus
    public import Strain

    extension Acoustics.Plate.Material {
        /// The elastic constants of a clear wood at 12% moisture content along its three axes: longitudinal (along the
        /// grain), radial (across the growth rings) and tangential (along them).
        public struct Wood: Hashable, Sendable {
            /// The mass of a cubic metre at 12% moisture content.
            public var density: Density.Value<Double>
            /// E_L, E_R and E_T.
            public var young: Young
            /// G_LR, G_LT and G_RT.
            public var shear: Shear
            /// μ_LR and μ_LT, the narrowing across the grain per stretch along it.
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
        /// The wood the USDA Wood Handbook's tables give, at 12% moisture content.
        ///
        /// - `specificGravity`: Table 5–3a, on ovendry mass and volume at 12% moisture content.
        /// - `modulus`: Table 5–3a's modulus of elasticity in megapascals, from static bending. E_L is it increased by
        ///   10%, as footnote a of Table 5–1 and footnote c of Table 5–3a give, to remove the effect of shear deflection.
        /// - `ratios`: Table 5–1's E_T/E_L, E_R/E_L, G_LR/E_L, G_LT/E_L and G_RT/E_L.
        /// - `poisson`: Table 5–2's μ_LR and μ_LT.
        ///
        /// The density is ρ_w G₁₂ (1 + 12/100) with ρ_w = 1,000 kg m⁻³, Equation 4–14.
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
        /// The spruces: Sitka, the soundboard wood, and Engelmann.
        public static var spruce: Spruce { Spruce() }

        /// Western redcedar (Thuja plicata). Table 5–3a page 5–7 "Western redcedar"; Tables 5–1 and 5–2
        /// "Cedar, western red".
        public static var westernRedcedar: Self {
            Self(
                specificGravity: 0.32,
                modulus: 7_700,
                ratios: (tangential: 0.055, radial: 0.081, lr: 0.087, lt: 0.086, rt: 0.005),
                poisson: (lr: 0.378, lt: 0.296)
            )
        }

        /// Douglas-fir (Pseudotsuga menziesii), Coast. Table 5–3a page 5–7 "Douglas-fir, Coast"; Tables 5–1 and 5–2
        /// "Douglas-fir".
        public static var douglasFir: Self {
            Self(
                specificGravity: 0.48,
                modulus: 13_400,
                ratios: (tangential: 0.050, radial: 0.068, lr: 0.064, lt: 0.078, rt: 0.007),
                poisson: (lr: 0.292, lt: 0.449)
            )
        }

        /// Yellow-poplar (Liriodendron tulipifera). Table 5–3a page 5–6; Tables 5–1 and 5–2 "Yellow-poplar".
        public static var yellowPoplar: Self {
            Self(
                specificGravity: 0.42,
                modulus: 10_900,
                ratios: (tangential: 0.043, radial: 0.092, lr: 0.075, lt: 0.069, rt: 0.011),
                poisson: (lr: 0.318, lt: 0.392)
            )
        }

        /// Black walnut (Juglans nigra). Table 5–3a page 5–6; Tables 5–1 and 5–2 "Walnut, black".
        public static var blackWalnut: Self {
            Self(
                specificGravity: 0.55,
                modulus: 11_600,
                ratios: (tangential: 0.056, radial: 0.106, lr: 0.085, lt: 0.062, rt: 0.021),
                poisson: (lr: 0.495, lt: 0.632)
            )
        }
    }
    extension Acoustics.Plate.Material.Wood {
        @available(*, deprecated, renamed: "spruce.sitka")
        public static var sitkaSpruce: Self { spruce.sitka }

        @available(*, deprecated, renamed: "spruce.engelmann")
        public static var engelmannSpruce: Self { spruce.engelmann }
    }
#endif

#if Plate
    public import Density
    public import Modulus
    public import Strain

    extension Acoustics.Plate {
        public struct Material {
            public var density: Density.Value<Double>
            public var young: Young
            public var shear: Shear
            public var poisson: Strain.Ratio.Value<Double>

            @inlinable
            public init(
                density: Density.Value<Double>,
                young: Young,
                shear: Shear,
                poisson: Strain.Ratio.Value<Double>
            ) {
                self.density = density
                self.young = young
                self.shear = shear
                self.poisson = poisson
            }
        }
    }

    extension Acoustics.Plate.Material: Hashable {}
    extension Acoustics.Plate.Material: Sendable {}

    extension Acoustics.Plate.Material {
        @inlinable
        public static func isotropic(
            density: Density.Value<Double>,
            young: Modulus.Young.Value<Double>,
            poisson: Strain.Ratio.Value<Double>
        ) -> Self {
            let shear = Modulus.Shear.pascals(young.underlying / (2 * (1 + poisson.underlying)))
            return Self(
                density: density,
                young: Young(x: young, y: young),
                shear: Shear(xy: shear, xz: shear, yz: shear),
                poisson: poisson
            )
        }

        @inlinable
        public init(_ wood: Wood, cut: Wood.Cut) {
            switch cut {
            case .quarter:
                self.init(
                    density: wood.density,
                    young: Young(x: wood.young.longitudinal, y: wood.young.radial),
                    shear: Shear(
                        xy: wood.shear.longitudinal.radial,
                        xz: wood.shear.longitudinal.tangential,
                        yz: wood.shear.radial.tangential
                    ),
                    poisson: wood.poisson.radial
                )

            case .flat:
                self.init(
                    density: wood.density,
                    young: Young(x: wood.young.longitudinal, y: wood.young.tangential),
                    shear: Shear(
                        xy: wood.shear.longitudinal.tangential,
                        xz: wood.shear.longitudinal.radial,
                        yz: wood.shear.radial.tangential
                    ),
                    poisson: wood.poisson.tangential
                )
            }
        }
    }
#endif

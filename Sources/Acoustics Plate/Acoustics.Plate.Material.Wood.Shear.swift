#if Plate
    public import Modulus

    extension Acoustics.Plate.Material.Wood {
        /// The shear moduli in the wood's three planes, each named by its two axes: `longitudinal.radial` is G_LR,
        /// `longitudinal.tangential` is G_LT and `radial.tangential` is G_RT.
        public struct Shear: Hashable, Sendable {
            /// G_LR and G_LT, in the planes along the grain.
            public var longitudinal: Longitudinal
            /// G_RT, in the plane across the grain.
            public var radial: Radial

            @inlinable
            public init(longitudinal: Longitudinal, radial: Radial) {
                self.longitudinal = longitudinal
                self.radial = radial
            }
        }
    }

    extension Acoustics.Plate.Material.Wood.Shear {
        @available(*, deprecated, renamed: "init(longitudinal:radial:)")
        public init(
            longitudinalRadial: Modulus.Shear.Value<Double>,
            longitudinalTangential: Modulus.Shear.Value<Double>,
            radialTangential: Modulus.Shear.Value<Double>
        ) {
            self.init(
                longitudinal: Longitudinal(radial: longitudinalRadial, tangential: longitudinalTangential),
                radial: Radial(tangential: radialTangential)
            )
        }

        @available(*, deprecated, renamed: "longitudinal.radial")
        public var longitudinalRadial: Modulus.Shear.Value<Double> {
            get { longitudinal.radial }
            set { longitudinal.radial = newValue }
        }

        @available(*, deprecated, renamed: "longitudinal.tangential")
        public var longitudinalTangential: Modulus.Shear.Value<Double> {
            get { longitudinal.tangential }
            set { longitudinal.tangential = newValue }
        }

        @available(*, deprecated, renamed: "radial.tangential")
        public var radialTangential: Modulus.Shear.Value<Double> {
            get { radial.tangential }
            set { radial.tangential = newValue }
        }
    }
#endif

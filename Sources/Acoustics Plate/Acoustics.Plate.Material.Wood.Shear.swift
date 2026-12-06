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

#endif

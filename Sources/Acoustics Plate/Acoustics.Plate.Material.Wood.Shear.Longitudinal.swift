#if Plate
    public import Modulus

    extension Acoustics.Plate.Material.Wood.Shear {
        /// The shear moduli in the planes along the grain: G_LR and G_LT.
        public struct Longitudinal: Hashable, Sendable {
            /// G_LR.
            public var radial: Modulus.Shear.Value<Double>
            /// G_LT.
            public var tangential: Modulus.Shear.Value<Double>

            @inlinable
            public init(radial: Modulus.Shear.Value<Double>, tangential: Modulus.Shear.Value<Double>) {
                self.radial = radial
                self.tangential = tangential
            }
        }
    }
#endif

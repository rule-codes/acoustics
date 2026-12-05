#if Plate
    public import Modulus

    extension Acoustics.Plate.Material.Wood.Shear {
        /// The shear modulus in the plane across the grain: G_RT.
        public struct Radial: Hashable, Sendable {
            /// G_RT.
            public var tangential: Modulus.Shear.Value<Double>

            @inlinable
            public init(tangential: Modulus.Shear.Value<Double>) {
                self.tangential = tangential
            }
        }
    }
#endif

#if Plate
    public import Modulus

    extension Acoustics.Plate.Material {
        /// The shear moduli in the plate's three planes.
        public struct Shear: Hashable, Sendable {
            /// In the plate's plane.
            public var xy: Modulus.Shear.Value<Double>
            /// Through the thickness, along x.
            public var xz: Modulus.Shear.Value<Double>
            /// Through the thickness, along y.
            public var yz: Modulus.Shear.Value<Double>

            @inlinable
            public init(
                xy: Modulus.Shear.Value<Double>,
                xz: Modulus.Shear.Value<Double>,
                yz: Modulus.Shear.Value<Double>
            ) {
                self.xy = xy
                self.xz = xz
                self.yz = yz
            }
        }
    }
#endif

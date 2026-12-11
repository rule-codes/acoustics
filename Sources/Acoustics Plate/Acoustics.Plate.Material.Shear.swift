#if Plate
    public import Modulus

    extension Acoustics.Plate.Material {
        public struct Shear: Hashable, Sendable {
            public var xy: Modulus.Shear.Value<Double>
            public var xz: Modulus.Shear.Value<Double>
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

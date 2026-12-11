#if Plate
    public import Modulus

    extension Acoustics.Plate.Material.Wood.Shear {
        public struct Longitudinal: Hashable, Sendable {
            public var radial: Modulus.Shear.Value<Double>
            public var tangential: Modulus.Shear.Value<Double>

            @inlinable
            public init(radial: Modulus.Shear.Value<Double>, tangential: Modulus.Shear.Value<Double>) {
                self.radial = radial
                self.tangential = tangential
            }
        }
    }
#endif

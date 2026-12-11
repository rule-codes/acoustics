#if Plate
    public import Modulus

    extension Acoustics.Plate.Material.Wood.Shear {
        public struct Radial: Hashable, Sendable {
            public var tangential: Modulus.Shear.Value<Double>

            @inlinable
            public init(tangential: Modulus.Shear.Value<Double>) {
                self.tangential = tangential
            }
        }
    }
#endif

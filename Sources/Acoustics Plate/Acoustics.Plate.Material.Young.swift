#if Plate
    public import Modulus

    extension Acoustics.Plate.Material {
        /// Young's moduli along the plate's two axes.
        public struct Young: Hashable, Sendable {
            public var x: Modulus.Young.Value<Double>
            public var y: Modulus.Young.Value<Double>

            @inlinable
            public init(x: Modulus.Young.Value<Double>, y: Modulus.Young.Value<Double>) {
                self.x = x
                self.y = y
            }
        }
    }
#endif

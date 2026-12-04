#if Plate
    public import Modulus

    extension Acoustics.Plate.Material.Wood {
        /// E_L, E_R and E_T.
        public struct Young: Hashable, Sendable {
            public var longitudinal: Modulus.Young.Value<Double>
            public var radial: Modulus.Young.Value<Double>
            public var tangential: Modulus.Young.Value<Double>

            @inlinable
            public init(
                longitudinal: Modulus.Young.Value<Double>,
                radial: Modulus.Young.Value<Double>,
                tangential: Modulus.Young.Value<Double>
            ) {
                self.longitudinal = longitudinal
                self.radial = radial
                self.tangential = tangential
            }
        }
    }
#endif

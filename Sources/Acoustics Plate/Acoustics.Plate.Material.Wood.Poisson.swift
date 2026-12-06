#if Plate
    public import Strain

    extension Acoustics.Plate.Material.Wood {
        /// μ_LR and μ_LT: the narrowing across the grain, radial or tangential, per stretch along it.
        public struct Poisson: Hashable, Sendable {
            /// μ_LR.
            public var radial: Strain.Ratio.Value<Double>
            /// μ_LT.
            public var tangential: Strain.Ratio.Value<Double>

            @inlinable
            public init(radial: Strain.Ratio.Value<Double>, tangential: Strain.Ratio.Value<Double>) {
                self.radial = radial
                self.tangential = tangential
            }
        }
    }

#endif

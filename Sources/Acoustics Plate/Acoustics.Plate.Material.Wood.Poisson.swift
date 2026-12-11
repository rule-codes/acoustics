#if Plate
    public import Strain

    extension Acoustics.Plate.Material.Wood {
        public struct Poisson: Hashable, Sendable {
            public var radial: Strain.Ratio.Value<Double>
            public var tangential: Strain.Ratio.Value<Double>

            @inlinable
            public init(radial: Strain.Ratio.Value<Double>, tangential: Strain.Ratio.Value<Double>) {
                self.radial = radial
                self.tangential = tangential
            }
        }
    }

#endif

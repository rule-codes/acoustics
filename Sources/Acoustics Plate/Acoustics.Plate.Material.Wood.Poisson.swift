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

    extension Acoustics.Plate.Material.Wood.Poisson {
        @available(*, deprecated, renamed: "init(radial:tangential:)")
        public init(longitudinalRadial: Strain.Ratio.Value<Double>, longitudinalTangential: Strain.Ratio.Value<Double>) {
            self.init(radial: longitudinalRadial, tangential: longitudinalTangential)
        }

        @available(*, deprecated, renamed: "radial")
        public var longitudinalRadial: Strain.Ratio.Value<Double> {
            get { radial }
            set { radial = newValue }
        }

        @available(*, deprecated, renamed: "tangential")
        public var longitudinalTangential: Strain.Ratio.Value<Double> {
            get { tangential }
            set { tangential = newValue }
        }
    }
#endif

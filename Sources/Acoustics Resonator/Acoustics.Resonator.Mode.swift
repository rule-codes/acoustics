#if Resonator
    import Product_Macro

    extension Acoustics.Resonator {
        @Memberwise
        public struct Mode: Hashable, Sendable {
            public var frequency: Frequency.Value<Double>
            public var decay: Decay.Value<Double>
            public var mass: Mass.Value<Double>
            public var reach: Double
            public var stretch: Double = 0
            public var driven: [Double] = []
            public var heard: [Heard] = []
        }
    }
#endif

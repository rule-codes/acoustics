#if Fourier
    import Product_Macro
    public import Acoustics

    extension Acoustics.Voice {
        @Memberwise
        public struct Segment: Hashable, Sendable {
            public var mass: Mass.Value<Double>
            public var stiffness: Stiffness.Value<Double>
            public var loss: Loss.Value<Double>
            public var thickness: Space::Space.Measure<1, Space.Physical>.Value<Double>
            public var rest: Space::Space.Area<Space.Physical>.Value<Double>
        }
    }
#endif

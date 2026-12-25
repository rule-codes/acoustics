#if Tube
    import Product_Macro

    extension Acoustics.Tube {
        @Memberwise
        public struct Steepening: Hashable, Sendable {
            public var sections: Range<Int>
            public var stages: Cardinal = 6
            public var growth: Double = 1
            public var smoothing: Double = 0
            public var trim: Space::Space.Length<Space.Physical, Double> = .zero
        }
    }
#endif

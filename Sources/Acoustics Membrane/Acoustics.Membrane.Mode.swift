#if Bessel
    extension Acoustics.Membrane {
        public struct Mode: Hashable, Sendable {
            public let diameters: Cardinal
            public let circles: Cardinal
            public let zero: Double
        }
    }
#endif

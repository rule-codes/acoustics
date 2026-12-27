#if Resonator
    extension Acoustics.Resonator {
        struct Resonance: Hashable, Sendable {
            let warped: Double
            let loss: Double
            let mass: Double
            let reach: Double
            let stretch: Double
            var now = 0.0
            var before = 0.0
            var ahead = 0.0
            var lean = 0.0
        }
    }
#endif

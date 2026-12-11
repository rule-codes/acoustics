#if Threefry
    internal import Numeric

    extension Acoustics.Turbulence.Gust {
        struct Bands: Sendable {
            var amplitudes: [Double]
            var angular: [Double]
            var phases: [Double]
        }
    }

    extension Acoustics.Turbulence.Gust.Bands {
        func value(at t: Double) -> Double {
            amplitudes.indices.reduce(0.0) { sum, k in
                sum + amplitudes[k] * Double.math.cos(angular[k] * t + phases[k])
            }
        }
    }
#endif

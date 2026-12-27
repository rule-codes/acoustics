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
            zip(amplitudes, zip(angular, phases)).reduce(0.0) { sum, band in
                sum + band.0 * Double.math.cos(band.1.0 * t + band.1.1)
            }
        }
    }
#endif

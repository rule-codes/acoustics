#if Tube
    internal import Complex

    extension Acoustics.Tube {
        struct Radiation: Sendable {
            var flow: Double = 0
            var numerator: (Double, Double) = (0, 0)
            var denominator: (Double, Double) = (1, 0)
            var lastForward: Double = 0
            var lastReflected: Double = 0
        }
    }

    extension Acoustics.Tube.Radiation {
        mutating func open(_ area: Double, impedance z: Double, rate: Double, density: Double, speed: Double) {
            let r = 128 * density * speed / (9 * Double.pi * Double.pi * area)
            let l = 8 * density * (area / Double.pi).squareRoot() / (3 * Double.pi * area)
            let k = 2 * rate * l
            numerator = (k * (r - z) - z * r, -k * (r - z) - z * r)
            denominator = (k * (r + z) + z * r, -k * (r + z) + z * r)
        }

        func response(_ step: Complex.Number<Double>) -> Complex.Number<Double> {
            (Complex.Number(numerator.0) + step * numerator.1.real) / (Complex.Number(denominator.0) + step * denominator.1.real)
        }

        mutating func reflect(_ forward: Double) -> Double {
            let reflected =
                (numerator.0 * forward + numerator.1 * lastForward - denominator.1 * lastReflected) / denominator.0
            lastForward = forward
            lastReflected = reflected
            return reflected
        }
    }
#endif

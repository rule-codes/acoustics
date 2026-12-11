#if Fourier
    import Numeric

    extension Acoustics.Voice {
        struct Waveguide {
            let sections: Int
            let rate: Double
            let density: Double
            let speed: Double
            let ending: Acoustics.Voice.Mouth
            let attenuation: Double
            var impedance: [Double]
            var junction: [Double]
            var gain: [Double]
            var forward: [Double]
            var backward: [Double]
            var nextForward: [Double]
            var nextBackward: [Double]
            var radiation: Acoustics.Voice.Radiation

            init(tract: Tract, air: Acoustics.Air, sections: Int, mouth ending: Acoustics.Voice.Mouth) {
                let length = tract.length.underlying
                self.sections = sections
                self.speed = air.speed.underlying
                self.density = air.density.underlying
                self.rate = Double(sections) * speed / length
                self.ending = ending
                let thermal = 1 + (1.4 - 1) / 0.71.squareRoot()
                let omega = 2 * Double.pi * speed / (4 * length)
                self.attenuation = (omega * air.viscosity.underlying / (2 * density)).squareRoot() * thermal / speed
                self.impedance = []
                self.junction = []
                self.gain = []
                self.forward = [Double](repeating: 0, count: sections)
                self.backward = [Double](repeating: 0, count: sections)
                self.nextForward = forward
                self.nextBackward = backward
                self.radiation = Acoustics.Voice.Radiation()
                shape(Self.areas(of: tract, sections: sections))
            }
        }
    }

    extension Acoustics.Voice.Waveguide {
        static func areas(of tract: Acoustics.Voice.Tract, sections: Int) -> [Double] {
            let pieces = tract.areas.count
            return (0..<sections).map { i in
                let piece = Swift.min((i * pieces) / sections, pieces - 1)
                return tract.areas[piece].underlying
            }
        }

        mutating func shape(_ areas: [Double]) {
            let delta = speed / rate
            impedance = areas.map { density * speed / $0 }
            junction = areas.indices.dropLast().map { i in (areas[i] - areas[i + 1]) / (areas[i] + areas[i + 1]) }
            gain = areas.map { area in
                let radius = (area / Double.pi).squareRoot()
                return Double.exp(-attenuation / radius * delta)
            }
            let area = areas[sections - 1]
            let z = impedance[sections - 1]
            let r = 128 * density * speed / (9 * Double.pi * Double.pi * area)
            let l = 8 * density * (area / Double.pi).squareRoot() / (3 * Double.pi * area)
            let k = 2 * rate * l
            radiation.numerator = (k * (r - z) - z * r, -k * (r - z) - z * r)
            radiation.denominator = (k * (r + z) + z * r, -k * (r + z) + z * r)
        }

        func pressure(flow: Double) -> Double {
            impedance[0] * (flow + 2 * backward[0])
        }

        mutating func step(flow: Double) {
            let last = sections - 1
            nextForward[0] = gain[0] * (flow + backward[0])
            for i in junction.indices {
                let k = junction[i]
                let f = forward[i]
                let b = backward[i + 1]
                nextBackward[i] = gain[i] * (k * f + (1 + k) * b)
                nextForward[i + 1] = gain[i + 1] * ((1 - k) * f - k * b)
            }
            let f = forward[last]
            let reflected: Double
            switch ending {
            case .open:
                reflected = -f

            case .radiating:
                reflected =
                    (radiation.numerator.0 * f + radiation.numerator.1 * radiation.lastForward - radiation.denominator.1
                        * radiation.lastReflected) / radiation.denominator.0
                radiation.lastForward = f
                radiation.lastReflected = reflected
            }
            nextBackward[last] = gain[last] * reflected
            radiation.flow = f - reflected
            swap(&forward, &nextForward)
            swap(&backward, &nextBackward)
        }
    }
#endif

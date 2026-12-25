#if Tube
    internal import Complex
    internal import Numeric

    extension Acoustics {
        public struct Tube: Sendable {
            public let rate: Frequency.Value<Double>
            public let air: Acoustics.Air
            public let ending: Ending
            let attenuation: Double
            var impedance: [Double]
            var junction: [Double]
            var gain: [Double]
            var forward: [Double]
            var backward: [Double]
            var nextForward: [Double]
            var nextBackward: [Double]
            var radiation: Radiation
            var stages: [Stage]

            public init(
                _ areas: [Space::Space.Area<Space.Physical>.Value<Double>],
                stepped rate: Frequency.Value<Double>,
                losing frequency: Frequency.Value<Double>,
                ending: Ending = .radiating,
                steepening: Steepening? = nil,
                in air: Acoustics.Air = .room
            ) {
                self.rate = rate
                self.air = air
                self.ending = ending
                let speed = air.speed.underlying
                let thermal = 1 + (1.4 - 1) / 0.71.squareRoot()
                let omega = 2 * Double.pi * frequency.underlying
                self.attenuation =
                    (omega * air.viscosity.underlying / (2 * air.density.underlying)).squareRoot() * thermal / speed
                self.impedance = []
                self.junction = []
                self.gain = []
                self.forward = [Double](repeating: 0, count: areas.count)
                self.backward = forward
                self.nextForward = forward
                self.nextBackward = forward
                self.radiation = Radiation()
                self.stages = []
                shape(areas)
                self.stages = Stage.stages(steepening, impedance: impedance, section: speed / rate.underlying, air: air)
            }
        }
    }

    extension Acoustics.Tube {
        public var section: Space::Space.Length<Space.Physical, Double> {
            Space.Physical.metres(air.speed.underlying / rate.underlying)
        }

        public var length: Space::Space.Length<Space.Physical, Double> {
            section * (Double(forward.count) + stages.reduce(0) { $0 + $1.delay } / 2)
        }

        public var radiated: Flow.Volume.Value<Double> { Flow.Volume.amount(radiation.flow) }

        public mutating func shape(_ areas: [Space::Space.Area<Space.Physical>.Value<Double>]) {
            let density = air.density.underlying
            let speed = air.speed.underlying
            let rate = rate.underlying
            let delta = speed / rate
            let areas = areas.map(\.underlying)
            impedance = areas.map { density * speed / $0 }
            junction = zip(areas, areas.dropFirst()).map { ($0 - $1) / ($0 + $1) }
            gain = areas.map { Double.math.exp(-attenuation / ($0 / Double.pi).squareRoot() * delta) }
            guard let area = areas.last, let z = impedance.last else { return }
            radiation.open(area, impedance: z, rate: rate, density: density, speed: speed)
        }

        public func impedance(at frequency: Frequency.Value<Double>) -> Double {
            let turn = 2 * Double.pi * frequency.underlying / rate.underlying
            let step = Complex.Number(Double.cos(turn), -Double.sin(turn))
            var steps = gain.map { step * $0.real }
            for stage in stages { steps[stage.junction + 1] *= stage.response(turn) }
            let end = ending == .open ? Complex.Number(-1.0) : radiation.response(step)
            var returned = step * gain[gain.endIndex - 1].real * end
            for index in junction.indices.reversed() {
                let k = junction[index]
                let onward = steps[index + 1]
                let through = onward * (1 - k).real / (Complex.Number(1.0) + onward * returned * k.real)
                returned = step * gain[index].real * (Complex.Number(k) + returned * through * (1 + k).real)
            }
            let around = steps[0] * returned
            let ratio = (Complex.Number(1.0) + around) / (Complex.Number(1.0) - around)
            return (ratio.real.value * ratio.real.value + ratio.imaginary.value * ratio.imaginary.value).squareRoot()
        }

        public func resonance(near frequency: Frequency.Value<Double>) -> Frequency.Value<Double>? {
            func level(_ hertz: Double) -> Double { impedance(at: Frequency.hertz(hertz)) }
            let wanted = frequency.underlying
            let tried = (0...120).map { wanted * (0.8 + 0.45 * Double($0) / 120) }
            let levels = tried.map(level)
            let tops = levels.indices.dropFirst().dropLast().filter { levels[$0] > levels[$0 - 1] && levels[$0] >= levels[$0 + 1] }
            guard let top = tops.min(by: { (tried[$0] - wanted).magnitude < (tried[$1] - wanted).magnitude }) else { return nil }
            var best = tried[top]
            var width = wanted * 0.45 / 120
            while width > wanted * 1e-6 {
                let left = level(best - width)
                let middle = level(best)
                let right = level(best + width)
                if left <= middle, right <= middle {
                    let bend = left - 2 * middle + right
                    if bend < 0 { best += width * (left - right) / (2 * bend) }
                    width /= 8
                } else {
                    best += left > right ? -width : width
                }
            }
            return Frequency.hertz(best)
        }

        public func pressure(blown flow: Flow.Volume.Value<Double>) -> Pressure.Value<Double> {
            Pressure.pascals(impedance[0] * (flow.underlying + 2 * backward[0]))
        }

        public func flow(
            through opening: Space::Space.Area<Space.Physical>.Value<Double>,
            from pressure: Pressure.Value<Double>
        ) -> Flow.Volume.Value<Double> {
            let area = opening.underlying
            let z = impedance[0]
            let drive = pressure.underlying - 2 * z * backward[0]
            let kinetic = air.density.underlying / (2 * area * area)
            return Flow.Volume.amount(2 * drive / (z + (z * z + 4 * kinetic * drive.magnitude).squareRoot()))
        }

        public mutating func step(blown flow: Flow.Volume.Value<Double>) {
            let last = forward.endIndex - 1
            nextForward[0] = gain[0] * (flow.underlying + backward[0])
            for i in junction.indices {
                let k = junction[i]
                let f = forward[i]
                let b = backward[i + 1]
                nextBackward[i] = gain[i] * (k * f + (1 + k) * b)
                nextForward[i + 1] = gain[i + 1] * ((1 - k) * f - k * b)
            }
            for i in stages.indices {
                let after = stages[i].junction + 1
                nextForward[after] = stages[i].pass(nextForward[after])
            }
            let f = forward[last]
            let reflected = ending == .open ? -f : radiation.reflect(f)
            nextBackward[last] = gain[last] * reflected
            radiation.flow = f - reflected
            swap(&forward, &nextForward)
            swap(&backward, &nextBackward)
        }
    }
#endif

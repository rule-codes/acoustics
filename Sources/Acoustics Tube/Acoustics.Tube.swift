#if Tube
    internal import Complex
    internal import Numeric

    extension Acoustics {
        public struct Tube: Sendable {
            public let rate: Frequency.Value<Double>
            public let air: Acoustics.Air
            public let ending: Ending
            let attenuation: Double
            var entrance = 0.0
            var junction: [Double] = []
            var gain: [Double] = []
            var forward: [Double] = []
            var backward: [Double] = []
            var nextForward: [Double] = []
            var nextBackward: [Double] = []
            var radiation = Radiation()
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
                self.stages = Stage.stages(steepening, areas: areas, section: speed / rate.underlying, air: air)
                shape(areas)
            }
        }
    }

    extension Acoustics.Tube {
        public var section: Space::Space.Length<Space.Physical, Double> {
            Space.Physical.metres(air.speed.underlying / rate.underlying)
        }

        public var length: Space::Space.Length<Space.Physical, Double> {
            let delays = stages.lazy.filter { $0.section < gain.count }.reduce(0) { $0 + $1.delay }
            return section * (Double(gain.count) + delays / 2)
        }

        public var radiated: Flow.Volume.Value<Double> { Flow.Volume.amount(radiation.flow) }

        var returning: Double { backward.first ?? 0 }

        public mutating func shape(_ areas: [Space::Space.Area<Space.Physical>.Value<Double>]) {
            let density = air.density.underlying
            let speed = air.speed.underlying
            let rate = rate.underlying
            let delta = speed / rate
            entrance = areas.first.map { density * speed / $0.underlying } ?? 0
            junction.removeAll(keepingCapacity: true)
            gain.removeAll(keepingCapacity: true)
            junction.reserveCapacity(areas.count)
            gain.reserveCapacity(areas.count)
            var before: Double?
            for area in areas {
                let area = area.underlying
                junction.append(before.map { ($0 - area) / ($0 + area) } ?? 0)
                gain.append(Double.exp(-attenuation / (area / Double.pi).squareRoot() * delta))
                before = area
            }
            if forward.count != areas.count {
                Self.fit(&forward, to: areas.count)
                Self.fit(&backward, to: areas.count)
                nextForward = forward
                nextBackward = backward
            }
            guard let area = before else { return }
            radiation.open(area, impedance: density * speed / area, rate: rate, density: density, speed: speed)
        }

        public func impedance(at frequency: Frequency.Value<Double>) -> Double {
            let turn = 2 * Double.pi * frequency.underlying / rate.underlying
            let step = Complex.Number(Double.cos(turn), -Double.sin(turn))
            var steps = gain.map { step * $0.real }
            for stage in stages {
                let at = stage.section
                if at >= 0, at < steps.count { steps[at] *= stage.response(turn) }
            }
            guard let last = gain.last, let entry = steps.first else { return 0 }
            let end = ending == .open ? Complex.Number(-1.0) : radiation.response(step)
            var returned = step * last.real * end
            for ((k, before), onward) in zip(zip(junction.reversed(), gain.dropLast().reversed()), steps.reversed()) {
                let through = onward * (1 - k).real / (Complex.Number(1.0) + onward * returned * k.real)
                returned = step * before.real * (Complex.Number(k) + returned * through * (1 + k).real)
            }
            let around = entry * returned
            let ratio = (Complex.Number(1.0) + around) / (Complex.Number(1.0) - around)
            return (ratio.real.value * ratio.real.value + ratio.imaginary.value * ratio.imaginary.value).squareRoot()
        }

        public func resonance(near frequency: Frequency.Value<Double>) -> Frequency.Value<Double>? {
            func level(_ hertz: Double) -> Double { impedance(at: Frequency.hertz(hertz)) }
            let wanted = frequency.underlying
            let tried = (0...120).map { wanted * (0.8 + 0.45 * Double($0) / 120) }
            let levels = tried.map(level)
            let around = zip(zip(levels, levels.dropFirst()), zip(levels.dropFirst(2), tried.dropFirst()))
            let tops = around.compactMap { sides, next in sides.1 > sides.0 && sides.1 >= next.0 ? next.1 : nil }
            guard var best = tops.min(by: { ($0 - wanted).magnitude < ($1 - wanted).magnitude }) else { return nil }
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
            Pressure.pascals(entrance * (flow.underlying + 2 * returning))
        }

        public func flow(
            through opening: Space::Space.Area<Space.Physical>.Value<Double>,
            from pressure: Pressure.Value<Double>
        ) -> Flow.Volume.Value<Double> {
            let area = opening.underlying
            let z = entrance
            let drive = pressure.underlying - 2 * z * returning
            let kinetic = air.density.underlying / (2 * area * area)
            return Flow.Volume.amount(2 * drive / (z + (z * z + 4 * kinetic * drive.magnitude).squareRoot()))
        }

        public mutating func step(blown flow: Flow.Volume.Value<Double>) {
            guard let arrived = forward.last else {
                radiation.flow = flow.underlying
                return
            }
            let reflected = ending == .open ? -arrived : radiation.reflect(arrived)
            radiation.flow = arrived - reflected
            var onward: [Double] = []
            var inward: [Double] = []
            swap(&onward, &nextForward)
            swap(&inward, &nextBackward)
            var fore = onward.mutableSpan
            var back = inward.mutableSpan
            Self.scatter(
                forward.span,
                backward.span,
                between: (flow.underlying, reflected),
                narrowing: junction.span,
                keeping: gain.span,
                onward: &fore,
                inward: &back
            )
            for i in stages.indices {
                let at = stages[i].section
                if at >= 0, at < onward.count { onward[at] = stages[i].pass(onward[at]) }
            }
            swap(&forward, &onward)
            swap(&nextForward, &onward)
            swap(&backward, &inward)
            swap(&nextBackward, &inward)
        }

        private static func fit(_ wave: inout [Double], to count: Int) {
            guard wave.count < count else {
                wave = Array(wave.prefix(count))
                return
            }
            wave.reserveCapacity(count)
            while wave.count < count { wave.append(0) }
        }

        private static func scatter(
            _ forward: Span<Double>,
            _ backward: Span<Double>,
            between ends: (blown: Double, reflected: Double),
            narrowing junction: Span<Double>,
            keeping gain: Span<Double>,
            onward: inout MutableSpan<Double>,
            inward: inout MutableSpan<Double>
        ) {
            if gain.count > 0,
                junction.count == gain.count,
                forward.count == gain.count,
                backward.count == gain.count,
                onward.count == gain.count,
                inward.count == gain.count
            {
                onward[0] = gain[0] * (ends.blown + backward[0])
                inward[inward.count - 1] = gain[gain.count - 1] * ends.reflected
                for i in 1..<gain.count {
                    let k = junction[i]
                    let f = forward[i - 1]
                    let b = backward[i]
                    inward[i - 1] = gain[i - 1] * (k * f + (1 + k) * b)
                    onward[i] = gain[i] * ((1 - k) * f - k * b)
                }
            }
        }
    }
#endif

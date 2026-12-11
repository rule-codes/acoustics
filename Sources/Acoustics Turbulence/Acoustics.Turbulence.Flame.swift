#if Threefry
    internal import Numeric

    extension Acoustics.Turbulence {
        public struct Flame: Hashable, Sendable {
            public var jet: Jet
            public var flicker: Double
            public var ratio: Double

            @inlinable
            public init(jet: Jet, flicker: Double, ratio: Double = 1.4) {
                self.jet = jet
                self.flicker = flicker
                self.ratio = ratio
            }
        }
    }

    extension Acoustics.Turbulence.Flame {
        public func pressures(
            heat: [Power.Value<Double>],
            speeds: [Velocity.Value<Double>],
            interval: Time.Duration.Value<Double>,
            air: Acoustics.Air = .room,
            distance: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(1),
            seed: UInt64 = 0
        ) -> [Pressure.Value<Double>] {
            let count = Swift.min(heat.count, speeds.count)
            let dt = interval.underlying
            let noise = jet.turbulence(speeds: Array(speeds.prefix(count)), interval: interval, seed: seed)
            let c = air.speed.underlying
            let scale = (ratio - 1) / (4 * Double.pi * c * c * distance.underlying)
            var state = 0.0
            var previous = 0.0
            var out = [Pressure.Value<Double>]()
            out.reserveCapacity(count)
            var index = 0
            while index < count {
                let share = Swift.min(Swift.max(jet.peak(speed: speeds[index]).underlying * dt, 1e-6), 0.45)
                let g = Double.math.tan(Double.pi * share)
                let v = (noise[index] - state) * g / (1 + g)
                let low = v + state
                state = low + v
                let released = heat[index].underlying * (1 + flicker * 2 * low)
                out.append(Pressure.pascals(scale * (released - previous) / dt))
                previous = released
                index += 1
            }
            return out
        }
    }
#endif

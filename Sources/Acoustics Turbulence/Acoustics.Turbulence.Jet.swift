#if Threefry
    internal import Numeric

    extension Acoustics.Turbulence {
        public struct Jet: Hashable, Sendable {
            public var diameter: Space::Space.Length<Space.Physical, Double>
            public var constant: Double
            public var strouhal: Double

            @inlinable
            public init(diameter: Space::Space.Length<Space.Physical, Double>, constant: Double = 3e-5, strouhal: Double = 0.2) {
                self.diameter = diameter
                self.constant = constant
                self.strouhal = strouhal
            }
        }
    }

    extension Acoustics.Turbulence.Jet {
        @inlinable
        public func peak(speed: Velocity.Value<Double>) -> Frequency.Value<Double> {
            Frequency.hertz(strouhal * Swift.max(speed.underlying, 0) / diameter.underlying)
        }

        @inlinable
        public func power(speed: Velocity.Value<Double>, air: Acoustics.Air) -> Power.Value<Double> {
            let u = Swift.max(speed.underlying, 0)
            let u2 = u * u
            let u4 = u2 * u2
            let c = air.speed.underlying
            let c2 = c * c
            let d = diameter.underlying
            return Power.watts(constant * air.density.underlying * u4 * u4 * d * d / (c2 * c2 * c))
        }

        @inlinable
        public func pressure(
            speed: Velocity.Value<Double>,
            air: Acoustics.Air,
            distance: Space::Space.Length<Space.Physical, Double>
        ) -> Pressure.Value<Double> {
            let w = power(speed: speed, air: air).underlying
            let r = distance.underlying
            let intensity = w / (4 * Double.pi * r * r)
            return Pressure.pascals((air.density.underlying * air.speed.underlying * intensity).squareRoot())
        }

        public func pressures(
            speeds: [Velocity.Value<Double>],
            interval: Time.Duration.Value<Double>,
            air: Acoustics.Air = .room,
            distance: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(1),
            seed: UInt64 = 0
        ) -> [Pressure.Value<Double>] {
            let noise = turbulence(speeds: speeds, interval: interval, seed: seed)
            return speeds.indices.map { index in
                Pressure.pascals(pressure(speed: speeds[index], air: air, distance: distance).underlying * noise[index])
            }
        }

        public func turbulence(
            speeds: [Velocity.Value<Double>],
            interval: Time.Duration.Value<Double>,
            seed: UInt64 = 0
        ) -> [Double] {
            var shaper = Acoustics.Turbulence.Jet.Shaper(seed: seed)
            let dt = interval.underlying
            return speeds.map { speed in
                shaper.next(peak: peak(speed: speed).underlying * dt)
            }
        }
    }
#endif

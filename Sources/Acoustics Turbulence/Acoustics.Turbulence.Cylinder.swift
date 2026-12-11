#if Threefry
    extension Acoustics.Turbulence {
        public struct Cylinder: Hashable, Sendable {
            public var diameter: Space::Space.Length<Space.Physical, Double>
            public var span: Space::Space.Length<Space.Physical, Double>
            public var lift: Double
            public var correlation: Space::Space.Length<Space.Physical, Double>

            @inlinable
            public init(
                diameter: Space::Space.Length<Space.Physical, Double>,
                span: Space::Space.Length<Space.Physical, Double>,
                lift: Double,
                correlation: Space::Space.Length<Space.Physical, Double>
            ) {
                self.diameter = diameter
                self.span = span
                self.lift = lift
                self.correlation = correlation
            }
        }
    }

    extension Acoustics.Turbulence.Cylinder {
        @inlinable
        public func shedding(speed: Velocity.Value<Double>, air: Acoustics.Air) -> Frequency.Value<Double>? {
            let reynolds = Acoustics.Turbulence.reynolds(speed: speed, size: diameter, air: air)
            guard let strouhal = Acoustics.Turbulence.strouhal(reynolds: reynolds) else { return nil }
            return Frequency.hertz(strouhal * speed.underlying / diameter.underlying)
        }

        @inlinable
        public func pressure(
            speed: Velocity.Value<Double>,
            air: Acoustics.Air,
            distance: Space::Space.Length<Space.Physical, Double>,
            alignment: Double
        ) -> Pressure.Value<Double> {
            guard let frequency = shedding(speed: speed, air: air) else { return .zero }
            let u = speed.underlying
            let omega = frequency.angular.underlying
            let length = span.underlying
            let coherent = Swift.min(length, correlation.underlying)
            let force = 0.5 * air.density.underlying * u * u * diameter.underlying * lift
            let p =
                omega * force * alignment * (length * coherent).squareRoot()
                / (4 * Double.pi * air.speed.underlying * distance.underlying)
            return Pressure.pascals(Swift.abs(p))
        }
    }
#endif

#if Radiation
    public import Complex
    public import Frequency
    internal import Galerkin
    internal import Numeric
    public import Power
    public import Pressure

    extension Acoustics.Radiation {
        public struct Field {
            public let body: Body
            public let air: Acoustics.Air
            public let frequency: Frequency.Value<Double>
            public let velocity: [Velocity.Value<Double>]
            public let pressure: [Pressure.Value<Complex.Number<Double>>]
            public let power: Power.Value<Double>
            public let efficiency: Double
            let radiators: [Radiator]

            public init(
                _ body: Body,
                frequency: Frequency.Value<Double>,
                velocity: [Velocity.Value<Double>],
                air: Acoustics.Air = .room
            ) throws(Acoustics.Radiation.Error) {
                guard velocity.count == body.count else { throw .velocity }
                let f = frequency.underlying
                guard f > 0, f.isFinite else { throw .frequency }
                let panels = body.faces.map { Panel($0, mounting: body.mounting, velocity: velocity) }
                let solution = try Solution(body, panels, wavenumber: 2 * Double.pi * f / air.speed.underlying)
                let rho = air.density.underlying
                let omega = 2 * Double.pi * f
                self.body = body
                self.air = air
                self.frequency = frequency
                self.velocity = velocity
                let scale = Complex.Number<Double>(0, omega * rho)
                let pressure = solution.pressure.map { $0 * scale }
                self.pressure = pressure.map { Pressure.pascals($0) }
                var flux = 0.0
                var square = 0.0
                var radiators: [Radiator] = []
                radiators.reserveCapacity(body.mounting == .baffled ? 2 &* panels.count : panels.count)
                for (panel, pressure) in zip(panels, pressure) {
                    let v = panel.source.velocity
                    let area = panel.source.determinant / 2
                    let sum = v.a + v.b + v.c
                    flux += pressure.real.value * area * sum / 3
                    square += area / 12 * (v.a * v.a + v.b * v.b + v.c * v.c + sum * sum)
                    radiators.append(Radiator(source: panel.source, pressure: pressure))
                    if body.mounting == .baffled {
                        radiators.append(Radiator(source: panel.source.image, pressure: pressure))
                    }
                }
                self.radiators = radiators
                let watts = flux / 2
                self.power = Power.watts(watts)
                self.efficiency = square > 0 ? 2 * watts / (rho * air.speed.underlying * square) : 0
            }
        }
    }

    extension Acoustics.Radiation.Field {
        var wavenumber: Double { 2 * Double.pi * frequency.underlying / air.speed.underlying }

        public func pressure(at point: Point<3, Double>) -> Pressure.Value<Complex.Number<Double>> {
            let kernel = Acoustics.Radiation.Kernel(k: wavenumber)
            let x = point.coordinates
            let iOmegaRho = Complex.Number<Double>(0, 2 * Double.pi * frequency.underlying * air.density.underlying)
            var sum = Complex.Number<Double>.zero
            for radiator in radiators {
                let source = radiator.source
                let p = radiator.pressure
                let integrals = kernel.integrals(from: x, over: source)
                sum += p * integrals.double - iOmegaRho * integrals.single
            }
            return Pressure.pascals(sum)
        }

        public func pressure(
            toward direction: Vector<3, Double>,
            at distance: Space::Space.Length<Space.Physical, Double>
        ) throws(Acoustics.Radiation.Error) -> Pressure.Value<Complex.Number<Double>> {
            let length = direction.length
            guard length > 0, length.isFinite else { throw .direction }
            let unit = direction.scaled(by: 1 / length)
            let k = wavenumber
            let kernel = Acoustics.Radiation.Kernel(k: k)
            let omegaRho = 2 * Double.pi * frequency.underlying * air.density.underlying
            var sum = Complex.Number<Double>.zero
            for radiator in radiators {
                let source = radiator.source
                let p = radiator.pressure
                let tilt = Complex.Number<Double>(0, -k * unit.dot(source.normal)) * p
                for (reference, weight) in zip(
                    Acoustics.Radiation.Kernel.rule.points,
                    Acoustics.Radiation.Kernel.rule.weights
                ) {
                    let v = source.velocity(reference.x, reference.y)
                    let integrand = tilt - Complex.Number<Double>(0, omegaRho * v)
                    let y = source.point(reference.x, reference.y)
                    sum += integrand * kernel.phase(-unit.dot(y)) * Complex.Real(weight * source.determinant)
                }
            }
            let r = distance.underlying
            return Pressure.pascals(sum * kernel.phase(r) * Complex.Real(1 / (4 * Double.pi * r)))
        }
    }

    extension Acoustics.Radiation.Field: Sendable {}
#endif

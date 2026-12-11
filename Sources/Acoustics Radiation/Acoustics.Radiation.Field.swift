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

            public init(
                _ body: Body,
                frequency: Frequency.Value<Double>,
                velocity: [Velocity.Value<Double>],
                air: Acoustics.Air = .room
            ) throws(Acoustics.Radiation.Error) {
                guard velocity.count == body.mesh.vertices.count else { throw .velocity }
                let f = frequency.underlying
                guard f > 0, f.isFinite else { throw .frequency }
                let solution = try Solution(body, wavenumber: 2 * Double.pi * f / air.speed.underlying, velocity: velocity)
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
                for (index, face) in body.faces.enumerated() {
                    let v = face.vertices.map { velocity[$0].underlying }
                    let sum = v[0] + v[1] + v[2]
                    flux += pressure[index].real.value * face.area * sum / 3
                    square += face.area / 12 * (v[0] * v[0] + v[1] * v[1] + v[2] * v[2] + sum * sum)
                }
                let watts = flux / 2
                self.power = Power.watts(watts)
                self.efficiency = square > 0 ? 2 * watts / (rho * air.speed.underlying * square) : 0
            }
        }
    }

    extension Acoustics.Radiation.Field {
        var wavenumber: Double { 2 * Double.pi * frequency.underlying / air.speed.underlying }

        var sources: [(face: Acoustics.Radiation.Kernel.Source, pressure: Complex.Number<Double>)] {
            var sources: [(face: Acoustics.Radiation.Kernel.Source, pressure: Complex.Number<Double>)] = []
            for (index, face) in body.faces.enumerated() {
                let source = Acoustics.Radiation.Kernel.Source(
                    corners: face.corners,
                    normal: face.normal,
                    velocity: face.vertices.map { velocity[$0].underlying }
                )
                sources.append((source, pressure[index].underlying))
                if body.mounting == .baffled { sources.append((source.image, pressure[index].underlying)) }
            }
            return sources
        }

        public func pressure(at point: Point<3, Double>) -> Pressure.Value<Complex.Number<Double>> {
            let kernel = Acoustics.Radiation.Kernel(k: wavenumber)
            let x = point.coordinates
            let iOmegaRho = Complex.Number<Double>(0, 2 * Double.pi * frequency.underlying * air.density.underlying)
            var sum = Complex.Number<Double>.zero
            for (source, p) in sources {
                let integrals = kernel.integrals(from: x, over: source)
                sum += p * integrals.double - iOmegaRho * integrals.single
            }
            return Pressure.pascals(sum)
        }

        public func pressure(
            toward direction: Vector<3, Double>,
            at distance: Space::Space.Length<Space.Physical, Double>
        ) -> Pressure.Value<Complex.Number<Double>> {
            let length = direction.length
            precondition(length > 0 && length.isFinite, "a direction")
            let unit = direction.scaled(by: 1 / length)
            let k = wavenumber
            let kernel = Acoustics.Radiation.Kernel(k: k)
            let omegaRho = 2 * Double.pi * frequency.underlying * air.density.underlying
            var sum = Complex.Number<Double>.zero
            for (source, p) in sources {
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

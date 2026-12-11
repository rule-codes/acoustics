#if Fracture
    internal import Acoustics_Resonator
    internal import Acoustics_Striker
    internal import Numeric

    extension Acoustics.Fracture {
        public struct Impact: Sendable {
            public let step: Time.Duration.Value<Double>
            public let forces: [Force.Value<Double>]
            public let rings: [(re: Double, im: Double)]

            public init(
                fragment: Mass.Value<Double>,
                corner: Mass.Value<Double>,
                speed: Velocity.Value<Double>,
                tilt: Double,
                modes: [Acoustics.Fracture.Mode],
                radius: Space::Space.Length<Space.Physical, Double>,
                between first: Contact.Elastic,
                and second: Contact.Elastic,
                restitution: Double
            ) {
                let contact = Contact.hertz(radius: radius, between: first, and: second)
                let m = corner.underlying
                let v = speed.underlying
                let modulus = first.contact(with: second).underlying
                let deepest = Double.math.pow(15 * m * v * v / (16 * modulus * radius.underlying.squareRoot()), 0.4)
                let highest = modes.map { $0.frequency.underlying }.max() ?? 0
                let dt = Swift.min(2.94 * deepest / v / 400, highest > 0 ? 0.02 / highest : .infinity)
                let interval = Time.Duration.amount(dt)
                let c = Double.math.cos(tilt)
                var resonances = [
                    Acoustics.Resonator.Mode(
                        frequency: Frequency.hertz(0),
                        decay: Decay.amount(0),
                        mass: corner,
                        reach: 1
                    )
                ]
                for mode in modes {
                    resonances.append(
                        Acoustics.Resonator.Mode(
                            frequency: mode.frequency,
                            decay: Decay.amount(0),
                            mass: fragment,
                            reach: mode.corner * c
                        )
                    )
                }
                var resonator = Acoustics.Resonator(resonances, every: interval)
                resonator.strike(with: Acoustics.Striker(mass: Mass.kilograms(1e6 * m), contact: contact), at: speed)
                let scale = (1 + restitution) / 2
                var forces: [Force.Value<Double>] = [Force.newtons(0)]
                var before = resonator.displacements.map { $0.underlying }
                var now = before
                var steps = 0
                var pressed = false
                while steps < 100_000 {
                    before = now
                    resonator.advance()
                    now = resonator.displacements.map { $0.underlying }
                    forces.append(Force.newtons(scale * resonator.force.underlying))
                    steps += 1
                    if resonator.touching { pressed = true } else if pressed { break }
                }
                let t = Double(steps) * dt
                self.rings = modes.enumerated().map { index, mode in
                    let omega = 2 * Double.pi * mode.frequency.underlying
                    let q = now[index + 1]
                    let velocity = (now[index + 1] - before[index + 1]) / dt
                    let zr = scale * velocity
                    let zi = scale * omega * q
                    let cr = Double.math.cos(omega * t)
                    let ci = -Double.math.sin(omega * t)
                    return (zr * cr - zi * ci, zr * ci + zi * cr)
                }
                self.step = interval
                self.forces = forces
            }
        }
    }

    extension Acoustics.Fracture.Impact: Hashable {
        public static func == (l: Self, r: Self) -> Bool {
            l.step == r.step && l.forces == r.forces && l.rings.count == r.rings.count
                && zip(l.rings, r.rings).allSatisfy { $0.re == $1.re && $0.im == $1.im }
        }

        public func hash(into hasher: inout Hasher) {
            hasher.combine(step)
            hasher.combine(forces)
        }
    }

    extension Acoustics.Fracture.Impact {
        public var duration: Time.Duration.Value<Double> {
            Time.Duration.amount(step.underlying * Double(forces.endIndex - 1))
        }

        public var impulse: Double {
            var sum = 0.0
            for index in (1..<forces.count) { sum += 0.5 * (forces[index - 1].underlying + forces[index].underlying) }
            return sum * step.underlying
        }

        func force(at time: Double) -> Double {
            let x = time / step.underlying
            guard x > 0, x < Double(forces.endIndex - 1) else { return 0 }
            let index = Int(x)
            let f = x - Double(index)
            return forces[index].underlying * (1 - f) + forces[index + 1].underlying * f
        }
    }
#endif

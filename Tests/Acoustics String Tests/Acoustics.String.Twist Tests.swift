#if String
    import Acoustics_String
    import Numeric
    import Testing

    extension `Acoustics Tests` {
        @Suite struct Twist {}
    }

    extension `Acoustics Tests`.Twist {
        static let length = 0.325
        static let frequency = 659.26
        static let diameter = 0.000_26
        static let density = 7850 * Double.pi * diameter * diameter / 4
        static let tension = density * 4 * length * length * frequency * frequency
        static let impedance = (tension * density).squareRoot()
        static let twist = Acoustics.String.Twist.solid(
            density: Density.Linear.amount(density),
            speed: Velocity.amount((79e9 / 7850).squareRoot()),
            loss: Loss.amount(1 / 17.0)
        )

        static func string(twisting: Bool, losses: Acoustics.String.Losses? = nil) -> Acoustics.String {
            let radius = diameter / 2
            var string = Acoustics.String(
                length: Space.Physical.metres(length),
                tension: Force.newtons(tension),
                density: Density.Linear.amount(density),
                stiffness: Rigidity.Flexural.amount(2e11 * Double.pi * radius * radius * radius * radius / 4),
                losses: losses ?? .steel(diameter: Space.Physical.metres(diameter)),
                every: Time.Duration.seconds(`Acoustics Tests`.interval)
            )
            if twisting { string.twist = twist }
            return string
        }

        static func most(speed: Double, beta: Double) -> Double {
            let rosin = Acoustics.String.Rosin()
            return 2 * impedance * speed / ((rosin.still - rosin.sliding).underlying * beta)
        }

        static func least(speed: Double, beta: Double, resistance: Double) -> Double {
            let rosin = Acoustics.String.Rosin()
            return impedance * speed / (2 * resistance * (rosin.still - rosin.sliding).underlying * beta * beta)
        }

        static func flights(force: Double, twisting: Bool, beta: Double = 0.1, speed: Double = 0.1) -> [Int] {
            let interval = `Acoustics Tests`.interval
            var string = string(twisting: twisting)
            string.bow = .init(
                place: Space.Physical.metres(length * (1 - beta)),
                speed: Velocity.amount(speed),
                force: Force.newtons(force)
            )
            let dashpot = 40 * impedance
            var end = 0.0
            var starts: [Int] = []
            var fastest = 0.0
            var began = 0
            for step in (0..<Int(0.5 / interval)) {
                end += interval * string.pull.across.underlying / dashpot
                string.advance(end: .init(up: .zero, across: Space.Physical.metres(end)))
                let sliding = string.rubbing.underlying.magnitude
                if sliding > 1e-6 {
                    if fastest == 0 { began = step }
                    fastest = Swift.max(fastest, sliding)
                } else {
                    if fastest > 0.3 * speed / beta { starts.append(began) }
                    fastest = 0
                }
            }
            return starts
        }

        static func settled(_ starts: [Int]) -> (regular: Double, perPeriod: Double) {
            let interval = `Acoustics Tests`.interval
            let period = 1 / (frequency * interval)
            let total = Int(0.5 / interval)
            let tail = starts.filter { $0 >= total - Int(40 * period) }
            let gaps = zip(tail, tail.dropFirst()).map { Double($1 - $0) }
            let near = gaps.filter { ($0 - period).magnitude < 0.05 * period }.sorted()
            let heard = near.isEmpty ? period : near[near.count / 2]
            let regular = gaps.filter { ($0 - heard).magnitude <= Swift.max(3, 0.005 * heard) }.count
            return (Double(regular) / 40, Double(tail.count) / 40)
        }

        static func cents(_ starts: [Int]) -> Double {
            let interval = `Acoustics Tests`.interval
            let period = 1 / (frequency * interval)
            let total = Int(0.5 / interval)
            let tail = starts.filter { $0 >= total - Int(40 * period) }
            let gaps = zip(tail, tail.dropFirst()).map { Double($1 - $0) }.sorted()
            guard !gaps.isEmpty else { return -.infinity }
            return 1_200 * Double.math.log2(period / gaps[gaps.count / 2])
        }

        @Test func `A twist without speed, without inertia or with a loss below zero is none`() {
            func twist(speed: Double = 2_000, inertia: Double = 2e-8, loss: Double = 0) -> Acoustics.String.Twist? {
                .init(speed: Velocity.amount(speed), inertia: Density.Linear.amount(inertia), loss: Loss.amount(loss))
            }
            #expect(twist() != nil)
            #expect(twist(speed: 0) == nil)
            #expect(twist(speed: .nan) == nil)
            #expect(twist(inertia: 0) == nil)
            #expect(twist(loss: -0.01) == nil)
            #expect(Acoustics.String.Twist.solid(density: .zero, speed: Velocity.amount(2_000), loss: .zero) == nil)
        }

        @Test func `With no bow the twist changes no bit`() {
            var plain = Self.string(twisting: false)
            var twisted = Self.string(twisting: true)
            for index in (0..<2) {
                let shaped: (Space::Space.Length<Space.Physical, Double>) -> Acoustics.String.Offset<Space::Space.Measure<1, Space.Physical>> = {
                    let along = $0.underlying / Self.length
                    let tent = Swift.min(along / 0.2, (1 - along) / 0.8)
                    return .init(up: Space.Physical.metres(0.0005 * tent), across: Space.Physical.metres(0.001 * tent))
                }
                if index == 0 { plain.displace(shaped) } else { twisted.displace(shaped) }
            }
            for _ in 0..<2_000 {
                plain.advance()
                twisted.advance()
            }
            #expect(plain.shape == twisted.shape)
            #expect(plain.pull == twisted.pull)
        }

        @Test func `The twist's grid steps its speed`() throws {
            let twist = try #require(Self.twist)
            #expect((twist.impedance - Self.density / 2 * twist.speed.underlying).magnitude < 1e-12)
            let ratio = twist.impedance / Self.impedance
            let across = (Self.tension / Self.density).squareRoot()
            #expect((ratio - twist.speed.underlying / (2 * across)).magnitude < 1e-12)
            #expect(ratio > 3.5 && ratio < 4)
        }

        @Test(.enabled(if: `Acoustics Tests`.String.optimized), arguments: [0.4, 0.5, 0.7])
        func `The steel E settles into one flight a period, with its twist and without`(fraction: Double) {
            let force = fraction * Self.most(speed: 0.1, beta: 0.1)
            for twisting in [false, true] {
                let flights = Self.flights(force: force, twisting: twisting)
                let settled = Self.settled(flights)
                #expect(settled.regular >= 0.9, "twisting \(twisting), at \(fraction) × the most")
                #expect((settled.perPeriod - 1).magnitude <= 0.05, "\(settled.perPeriod) flights a period")
                let cents = Self.cents(flights)
                #expect(cents > -25 && cents < 5, "\(cents) cents from the note")
            }
        }

        @Test(.enabled(if: `Acoustics Tests`.String.optimized), arguments: [1.5, 2])
        func `Above Schelleng's most force the twisting string flies back late, more than a quarter of a semitone flat`(over: Double) {
            let flights = Self.flights(force: over * Self.most(speed: 0.1, beta: 0.1), twisting: true)
            #expect(Self.cents(flights) < -25, "\(Self.cents(flights)) cents from the note")
        }

        @Test(.enabled(if: `Acoustics Tests`.String.optimized), arguments: [1.0, 3])
        func `Below about four times Schelleng's least force the twisting string doesn't settle`(under: Double) {
            let least = Self.least(speed: 0.1, beta: 0.1, resistance: 40)
            let settled = Self.settled(Self.flights(force: under * least, twisting: true))
            #expect(settled.regular < 0.2)
            #expect((settled.perPeriod - 1).magnitude > 0.5, "\(settled.perPeriod) flights a period at \(under) × the least")
        }

        @Test(.enabled(if: `Acoustics Tests`.String.optimized))
        func `Six times Schelleng's least force is enough with the twist`() {
            let least = Self.least(speed: 0.1, beta: 0.1, resistance: 40)
            #expect(Self.settled(Self.flights(force: 6 * least, twisting: true)).regular >= 0.9)
        }

        @Test func `Without a moving bow the twisting string only loses energy`() {
            var string = Self.string(twisting: true, losses: Acoustics.String.Losses.none)
            string.displace { place in
                let along = place.underlying / Self.length
                return .init(up: .zero, across: Space.Physical.metres(0.0005 * Swift.min(along / 0.3, (1 - along) / 0.7)))
            }
            string.bow = .init(place: Space.Physical.metres(0.9 * Self.length), speed: .zero, force: Force.newtons(0.3))
            let first = string.energy.underlying
            var last = first
            for step in (0..<6_000) {
                if step == 3_000 { string.bow = nil }
                string.advance()
                let now = string.energy.underlying
                #expect(now <= last * (1 + 1e-12) + 1e-18, "at step \(step)")
                last = now
            }
            #expect(last < 0.75 * first)
        }
    }
#endif

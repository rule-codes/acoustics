#if String
    import Foundation
    import Testing
    @testable import Acoustics_String

    extension `Acoustics Tests` {
        @Suite struct Bow {}
    }

    extension `Acoustics Tests`.Bow {
        static let length = 0.325
        static let tension = 50.0
        static let frequency = 440.0
        static let density = tension / (4 * length * length * frequency * frequency)
        static let impedance = (tension * density).squareRoot()

        struct Bowing {
            var rubbing: [Double] = []
            var finite = true
        }

        static func bow(
            force: Double,
            speed: Double = 0.1,
            beta: Double = 0.1,
            resistance: Double = 40,
            seconds: Double = 0.25,
            losses: Acoustics.String.Losses = .nylon(diameter: Space.Physical.metres(0.0007)),
            stiffness: Double = 0
        ) -> Bowing {
            let interval = `Acoustics Tests`.interval
            var string = Acoustics.String(
                length: Space.Physical.metres(length),
                tension: Force.newtons(tension),
                density: Density.Linear.amount(density),
                stiffness: Rigidity.Flexural.amount(stiffness),
                losses: losses,
                every: Time.Duration.seconds(interval)
            )
            string.bow = .init(
                place: Space.Physical.metres(length * (1 - beta)),
                speed: Velocity.amount(speed),
                force: Force.newtons(force)
            )
            let dashpot = resistance * impedance
            var end = 0.0
            var bowing = Bowing()
            let steps = Int(seconds / interval)
            bowing.rubbing.reserveCapacity(steps)
            for _ in 0..<steps {
                end += interval * string.pull.across.underlying / dashpot
                string.advance(end: .init(up: .zero, across: Space.Physical.metres(end)))
                bowing.rubbing.append(string.rubbing.underlying)
                if !end.isFinite {
                    bowing.finite = false
                    break
                }
            }
            return bowing
        }

        static func slips(_ bowing: Bowing, periods: Int = 20) -> (perPeriod: Double, share: Double) {
            let interval = `Acoustics Tests`.interval
            let span = Int(Double(periods) / frequency / interval)
            let tail = bowing.rubbing.suffix(span)
            var starts = 0
            var slipping = 0
            var was = false
            for speed in tail {
                let slips = speed.magnitude > 1e-6
                if slips { slipping += 1 }
                if slips && !was { starts += 1 }
                was = slips
            }
            return (Double(starts) / Double(periods), Double(slipping) / Double(tail.count))
        }

        static func most(speed: Double = 0.1, beta: Double = 0.1) -> Double {
            let rosin = Acoustics.String.Rosin()
            return 2 * impedance * speed / ((rosin.still - rosin.sliding).underlying * beta)
        }

        static func least(speed: Double = 0.1, beta: Double = 0.1, resistance: Double = 40) -> Double {
            let rosin = Acoustics.String.Rosin()
            return impedance * impedance * speed
                / (2 * resistance * impedance * (rosin.still - rosin.sliding).underlying * beta * beta)
        }

        static func regular(_ bowing: Bowing, periods: Int = 40) -> Double {
            let interval = `Acoustics Tests`.interval
            let period = 1 / frequency / interval
            let tail = Array(bowing.rubbing.suffix(Int(Double(periods) * period)))
            var starts: [Int] = []
            for index in tail.indices.dropFirst() where tail[index].magnitude > 1e-6 && tail[index - 1].magnitude <= 1e-6 {
                starts.append(index)
            }
            let gaps = zip(starts, starts.dropFirst()).map { Double($1 - $0) }
            return Double(gaps.filter { ($0 - period).magnitude <= 3 }.count) / Double(periods)
        }

        static func slide(_ bowing: Bowing, periods: Int = 20) -> Double {
            let interval = `Acoustics Tests`.interval
            let tail = bowing.rubbing.suffix(Int(Double(periods) / frequency / interval)).filter { $0.magnitude > 1e-6 }
            return tail.reduce(0, +) / Double(tail.count)
        }

        @Test(.enabled(if: `Acoustics Tests`.String.optimized), arguments: [(0.08, 0.2), (0.1, 0.1), (0.125, 0.3)])
        func `Between Schelleng's forces the string moves in Helmholtz motion`(bowing: (beta: Double, speed: Double)) {
            let force = 0.6 * Self.most(speed: bowing.speed, beta: bowing.beta)
            let bowed = Self.bow(force: force, speed: bowing.speed, beta: bowing.beta, seconds: 0.5)
            #expect(bowed.finite)
            #expect(Self.regular(bowed) >= 0.9, "one slip a period")
            let period = 1 / (Self.frequency * `Acoustics Tests`.interval)
            let share = Self.slips(bowed).share
            #expect(((share - bowing.beta) * period).magnitude < 5, "slips for \(share) of a period at β \(bowing.beta)")
            let slide = -Self.slide(bowed) * bowing.beta / bowing.speed
            #expect(slide > 0.75 && slide < 1.1, "slides back at \(slide) × v / β")
        }

        @Test(.enabled(if: `Acoustics Tests`.String.optimized), arguments: [0.08, 0.125])
        func `Above Schelleng's most force the bow no longer lets the string go once a period`(beta: Double) {
            let most = Self.most(speed: 0.2, beta: beta)
            #expect(Self.regular(Self.bow(force: 0.75 * most, speed: 0.2, beta: beta, seconds: 0.5)) >= 0.9)
            for over in [1.5, 2] {
                #expect(
                    Self.regular(Self.bow(force: over * most, speed: 0.2, beta: beta, seconds: 0.5)) < 0.2,
                    "at \(over)×"
                )
            }
        }

        @Test(.enabled(if: `Acoustics Tests`.String.optimized), arguments: [12.0, 24])
        func `Below Schelleng's least force the string slips more than once a period`(resistance: Double) {
            let beta = 0.125
            let least = Self.least(speed: 0.2, beta: beta, resistance: resistance)
            for under in [0.5, 1] {
                let bowed = Self.bow(force: under * least, speed: 0.2, beta: beta, resistance: resistance, seconds: 0.5)
                #expect(Self.regular(bowed) == 0)
                #expect(Self.slips(bowed).share > 1.8 * beta, "at \(under)×")
            }
        }

        @Test func `A bow held still only takes energy`() {
            let interval = `Acoustics Tests`.interval
            var string = Acoustics.String(
                length: Space.Physical.metres(Self.length),
                tension: Force.newtons(Self.tension),
                density: Density.Linear.amount(Self.density),
                every: Time.Duration.seconds(interval)
            )
            string.displace { place in
                let along = place.underlying / Self.length
                return .init(up: .zero, across: Space.Physical.metres(0.001 * Swift.min(along / 0.3, (1 - along) / 0.7)))
            }
            string.bow = .init(place: Space.Physical.metres(0.9 * Self.length), speed: .zero, force: Force.newtons(0.3))
            var last = string.energy.underlying
            let first = last
            for _ in 0..<4_000 {
                string.advance()
                let now = string.energy.underlying
                #expect(now <= last * (1 + 1e-12) + 1e-18)
                last = now
            }
            #expect(last < 0.5 * first)
        }
    }

    extension `Acoustics Tests`.Bow {
        static let rosin = Acoustics.String.Rosin()

        static func grip(_ free: Double, give: Double = 1, force: Double = 1, last: Double = 0) -> (force: Double, sliding: Double) {
            var slipping = last
            let grip = Acoustics.String.grip(free, give: give, force: force, rosin: rosin, slipping: &slipping)
            return (grip, slipping)
        }

        @Test func `A bow without force, or on a string that can't give, slides freely`() {
            #expect(Self.grip(0.3, force: 0) == (0, 0.3))
            #expect(Self.grip(-0.3, give: 0) == (0, -0.3))
            #expect(Self.grip(0, last: 0.2) == (0, 0))
        }

        @Test func `A bow holds a string up to the friction at rest`() {
            let most = Self.rosin.still.underlying
            for free in [0.1, -0.1, most, -most] { #expect(Self.grip(2 * free, give: 2) == (-free, 0)) }
            #expect(Self.grip(most.nextUp).sliding > 0)
        }

        @Test(arguments: [1.3, 2, 10, -1.3, -2, -10])
        func `A sliding string feels the friction of the speed it slides at`(free: Double) {
            let (force, sliding) = Self.grip(free)
            #expect((sliding > 0) == (free > 0))
            #expect((free + force - sliding).magnitude < 1e-12 * free.magnitude)
            #expect(force == (free > 0 ? -1 : 1) * Self.rosin.friction(sliding: sliding))
        }

        @Test func `A string that slides goes on at the speed nearest its last, and one that holds or turns is held`() {
            let fast = Self.grip(0.8, last: 0.5).sliding
            let slow = Self.grip(0.8, last: 1e-6).sliding
            #expect(fast > 0.4 && fast < 0.5)
            #expect(slow > 0.01 && slow < 0.03)
            for sliding in [fast, slow] {
                #expect((sliding + Self.rosin.friction(sliding: sliding) - 0.8).magnitude < 1e-12)
            }
            #expect(Self.grip(-0.8, last: -0.5).sliding == -fast)
            #expect(Self.grip(0.8) == (-0.8, 0))
            #expect(Self.grip(0.8, last: -0.5) == (-0.8, 0))
            #expect(Self.grip(0.1, last: 0.5) == (-0.1, 0))
        }

        @Test func `Exactly between two speeds a string goes on at the slower`() throws {
            let fast = Self.grip(0.8, last: 0.5).sliding
            let slow = Self.grip(0.8, last: 1e-6).sliding
            let middle = slow + (fast - slow) / 2
            try #require(fast - middle == middle - slow)
            #expect(Self.grip(0.8, last: middle).sliding == slow)
        }

        static func rested(at place: (Acoustics.String) -> Double, wide: Double = 0) -> (string: Acoustics.String, moved: [Double]) {
            var string = Acoustics.String(
                length: Space.Physical.metres(length),
                tension: Force.newtons(tension),
                density: Density.Linear.amount(density),
                every: Time.Duration.seconds(`Acoustics Tests`.interval)
            )
            string.bow = .init(
                place: Space.Physical.metres(place(string) * string.spacing.underlying),
                speed: Velocity.amount(0.1),
                force: Force.newtons(30),
                width: Space.Physical.metres(wide * string.spacing.underlying)
            )
            string.advance()
            let slack = `Acoustics Tests`.interval * `Acoustics Tests`.interval / (density * string.spacing.underlying)
            return (string, string.shape.map { $0.across.underlying / (slack * string.gripping.underlying) })
        }

        @Test func `A narrow bow pushes the two points beside it, each by its nearness`() {
            let moved = Self.rested { _ in 10.25 }.moved
            for (index, share) in moved.enumerated() {
                #expect((share - (index == 10 ? 0.75 : index == 11 ? 0.25 : 0)).magnitude < 1e-9)
            }
        }

        @Test func `A narrow bow that stands on a point pushes that point alone`() {
            let moved = Self.rested { _ in 8 }.moved
            for (index, share) in moved.enumerated() { #expect((share - (index == 8 ? 1 : 0)).magnitude < 1e-9) }
        }

        @Test func `A bow two points wide pushes as a narrow one`() {
            let narrow = Self.rested { _ in 10.25 }.moved
            let wide = Self.rested(at: { _ in 10.25 }, wide: 2).moved
            #expect(wide == narrow)
        }

        @Test(arguments: [0.0, 0.3])
        func `A wide bow pushes the points beneath it by its cover, and all of them together once`(off: Double) {
            let moved = Self.rested(at: { _ in 20 + off }, wide: 8).moved
            let cover = moved.indices.map { index in
                let away = (Double(index) - 20 - off) / 4
                return away.magnitude < 1 ? (1 - away * away) * (1 - away * away) : 0
            }
            let whole = cover.reduce(0, +)
            for (share, cover) in zip(moved, cover) { #expect((share - cover / whole).magnitude < 1e-9) }
            #expect((moved.reduce(0, +) - 1).magnitude < 1e-9)
        }

        @Test func `A bow at either end moves the string's points and not its ends`() {
            for end in [0, 1] {
                let (string, moved) = Self.rested(at: { Double(end * $0.count) }, wide: 8)
                #expect(moved.first == 0 && moved.last == 0)
                let inside = (end == 0 ? moved.dropFirst().first : moved.dropLast().last) ?? 0
                #expect(inside > 0.1)
                let speeds = string.shape.map { $0.across.underlying / (2 * `Acoustics Tests`.interval) }
                let held = zip(moved, speeds).reduce(0) { $0 + $1.0 * $1.1 }
                #expect((held - 0.1).magnitude < 1e-12, "the points beneath move at the bow's speed")
            }
        }

        @Test func `The rub of a held string is none, and a bow taken away leaves neither rub nor grip`() {
            var (string, _) = Self.rested { _ in 10.25 }
            #expect(string.rubbing.underlying.magnitude < 1e-15)
            #expect(string.gripping.underlying > 0)
            string.bow?.force = Force.newtons(1e-6)
            string.advance()
            #expect(string.rubbing.underlying < -1e-3)
            string.bow = nil
            string.advance()
            #expect(string.rubbing == .zero)
            #expect(string.gripping == .zero)
            #expect(string.slipping == 0)
        }
    }
#endif

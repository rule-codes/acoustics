#if String
    import Testing
    @testable import Acoustics_String

    extension `Acoustics.String.Rosin Tests` {
        @Suite struct Warmth {}
    }

    extension `Acoustics.String.Rosin Tests`.Warmth {
        static let interval = 1 / 96_000.0
        static let rosin = Acoustics.String.Rosin()

        @Test func `Cold rosin grips as rosin at rest`() {
            let warmth = Acoustics.String.Rosin.Warmth(Self.rosin, every: Self.interval)
            #expect(warmth.above == 0)
            #expect(warmth.friction == Self.rosin.still.underlying)
        }

        @Test(arguments: [0.001, 0.01, 0.05, 0.2, 1, 3])
        func `Rosin as warm as steady sliding made it where it was measured grips as it did there`(speed: Double) {
            var warmth = Acoustics.String.Rosin.Warmth(Self.rosin, every: Self.interval)
            warmth.above = Acoustics.String.Rosin.Warmth.steady(Self.rosin, sliding: speed)
            #expect((warmth.friction - Self.rosin.friction(sliding: speed)).magnitude < 1e-3)
        }

        @Test func `Where it was measured, rosin that slides faster is warmer`() {
            var last = 0.0
            var speed = 1e-6
            while speed < 10 {
                let warmth = Acoustics.String.Rosin.Warmth.steady(Self.rosin, sliding: speed)
                #expect(warmth > last)
                last = warmth
                speed *= 1.1
            }
            #expect(Acoustics.String.Rosin.Warmth.steady(Self.rosin, sliding: 0) == 0)
        }

        @Test func `The warmer rosin is the less it grips, down to its friction at speed`() {
            var warmth = Acoustics.String.Rosin.Warmth(Self.rosin, every: Self.interval)
            var last = warmth.friction
            for above in stride(from: 0.5, through: 400, by: 0.5) {
                warmth.above = above
                let friction = warmth.friction
                #expect(friction <= last)
                #expect(friction >= Self.rosin.sliding.underlying)
                last = friction
            }
            #expect((last - Self.rosin.sliding.underlying).magnitude < 1e-6)
        }

        @Test func `Sliding under a bow warms rosin, holding lets it cool, and a bow that lets go leaves it cold`() {
            var warmth = Acoustics.String.Rosin.Warmth(Self.rosin, every: Self.interval)
            var last = 0.0
            for _ in 0..<15 {
                warmth.heat(sliding: -3.5, grip: warmth.friction * 0.5, pressed: 0.5)
                #expect(warmth.above > last)
                last = warmth.above
            }
            #expect(last > 10 && last < 200)
            #expect(warmth.friction < 0.8 * Self.rosin.still.underlying)
            for _ in 0..<130 {
                warmth.heat(sliding: 0, grip: 0.2, pressed: 0.5)
                #expect(warmth.above < last && warmth.above > 0)
                last = warmth.above
            }
            warmth.heat(sliding: 0, grip: 0, pressed: 0)
            #expect(warmth.above == 0)
            #expect(warmth.friction == Self.rosin.still.underlying)
            #expect(warmth.string.warmths.allSatisfy { $0 == 0 } && warmth.wood.warmths.allSatisfy { $0 == 0 })
        }

        @Test func `The same sliding warms rosin alike under a light and a heavy bow`() {
            var light = Acoustics.String.Rosin.Warmth(Self.rosin, every: Self.interval)
            var heavy = light
            for _ in 0..<15 {
                light.heat(sliding: 1, grip: 0.4 * 0.25, pressed: 0.25)
                heavy.heat(sliding: 1, grip: 0.4 * 1, pressed: 1)
            }
            #expect(light.above > 1)
            #expect((heavy.above - light.above).magnitude < 1e-9 * light.above)
        }

        @Test func `Rosin of one friction at every speed grips with it however warm`() {
            let plain = Acoustics.String.Rosin(slow: .zero, fast: .zero)
            var warmth = Acoustics.String.Rosin.Warmth(plain, every: Self.interval)
            for above in [0.0, 10, 100, 1_000] {
                warmth.above = above
                #expect(warmth.friction == 0.35)
            }
        }
    }
#endif

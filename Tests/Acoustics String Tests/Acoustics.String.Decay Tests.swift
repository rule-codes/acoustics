#if String
    import Acoustics_String
    import Numeric
    import Testing

    @Suite struct `Acoustics.String.Decay Tests` {
        @Test(arguments: [0, 0.004])
        func `A decay fitted to two ring times gives each at its frequency`(stiffness: Double) throws {
            let speed = 290 / 0.0062
            let bending = stiffness / 0.0062
            let fitted = Acoustics.String.Decay(
                low: (100, 5),
                high: (2_000, 1),
                tension: 290,
                density: 0.0062,
                stiffness: Rigidity.Flexural.amount(stiffness)
            )
            let decay = try #require(fitted)
            for (frequency, time) in [(100.0, 5.0), (2_000, 1)] {
                let angular = 2 * Double.pi * frequency
                let square =
                    bending > 0
                    ? (-speed + (speed * speed + 4 * bending * angular * angular).squareRoot()) / (2 * bending)
                    : angular * angular / speed
                let rate = decay.steady.underlying + decay.rising.underlying * square
                #expect((rate * time / (3 * Double.math.log(10)) - 1).magnitude < 1e-9)
            }
        }

        @Test(arguments: [(-1.0, 0.0), (0.0, -0.0001), (Double.nan, 0.0), (0.0, Double.nan), (Double.infinity, 0.0)])
        func `A rate below zero or no number makes no decay`(steady: Double, rising: Double) {
            #expect(Acoustics.String.Decay(steady: Decay::Decay.amount(steady), rising: Viscosity.Kinematic.amount(rising)) == nil)
        }

        @Test func `Two ring times that need a rate below zero make no decay`() {
            #expect(Acoustics.String.Decay(low: (100, 1), high: (2_000, 5), tension: 290, density: 0.0062, stiffness: .zero) == nil)
        }
    }
#endif

#if String
    import Testing
    @testable import Acoustics_String

    extension `Acoustics.String.Rosin Tests` {
        @Suite struct Solid {}
    }

    extension `Acoustics.String.Rosin Tests`.Solid {
        static let interval = 1 / 96_000.0
        static let solids = [(conductivity: 1.4, capacity: 3_000_000.0), (conductivity: 0.2, capacity: 1_008_000.0)]

        static func taken(by solid: inout Acoustics.String.Rosin.Solid, under surface: Double, keeping kept: Double = 1) -> Double {
            let given = solid.carry(keeping: kept)
            solid.settle(under: surface)
            return solid.taking * surface - given
        }

        @Test(arguments: solids)
        func `A solid whose face is held warm takes heat as one over the root of the time`(of: (conductivity: Double, capacity: Double)) {
            var solid = Acoustics.String.Rosin.Solid(conductivity: of.conductivity, capacity: of.capacity, every: Self.interval)
            let effusivity = (of.conductivity * of.capacity).squareRoot()
            for step in 1...4_000 {
                let taken = Self.taken(by: &solid, under: 1)
                guard step >= 5 else { continue }
                let exact = effusivity / (Double.pi * (Double(step) - 0.5) * Self.interval).squareRoot()
                #expect((taken / exact - 1).magnitude < 0.05, "at step \(step)")
            }
        }

        @Test(arguments: solids)
        func `Twice as warm a face gives twice the heat, and a cold face takes back what was given`(of: (conductivity: Double, capacity: Double)) {
            var once = Acoustics.String.Rosin.Solid(conductivity: of.conductivity, capacity: of.capacity, every: Self.interval)
            var twice = once
            var given = 0.0
            for _ in 0..<200 {
                let taken = Self.taken(by: &once, under: 1)
                #expect((Self.taken(by: &twice, under: 2) - 2 * taken).magnitude < 1e-9 * taken)
                given += taken
            }
            var back = 0.0
            for _ in 0..<200 {
                let taken = Self.taken(by: &once, under: 0)
                #expect(taken < 0)
                back -= taken
            }
            #expect(back > 0.2 * given && back < given)
        }

        @Test(arguments: [0.01, 0.05])
        func `A solid that sheds a share of its warmth each step takes heat steadily, as the root of that share`(share: Double) {
            var solid = Acoustics.String.Rosin.Solid(conductivity: 0.2, capacity: 1_008_000, every: Self.interval)
            var taken = 0.0
            var before = 0.0
            for _ in 0..<20_000 {
                before = taken
                taken = Self.taken(by: &solid, under: 1, keeping: 1 - share)
            }
            #expect((taken / before - 1).magnitude < 1e-9)
            let steady = (0.2 * 1_008_000 * share / Self.interval).squareRoot()
            #expect((taken / steady - 1).magnitude < 0.1)
        }
    }
#endif

#if Fracture
    import Numeric
    import Testing

    @testable import Acoustics_Fracture

    @Suite struct `Acoustics.Fracture.Square Tests` {
        let leissa: Acoustics.Fracture.Material = {
            var material = Acoustics.Fracture.Material.glass
            material.poisson = Strain.Ratio.amount(0.3)
            return material
        }()

        @Test func `a free square rings at Leissa's eigenvalues`() throws {
            let a = 0.1
            let h = 0.001
            let square = try Acoustics.Fracture.Square(side: a, thickness: h, material: leissa, air: .room)
            let d = 72e9 * h * h * h / (12 * (1 - 0.09))
            let root = (d / (2500 * h)).squareRoot()
            for (mode, lambda) in zip(square.modes, [13.4728, 19.5961, 24.2702]) {
                let expected = lambda / (2 * Double.pi * a * a) * root
                #expect(abs(mode.frequency / expected - 1) < 0.01, "found \(mode.frequency) Hz, Leissa \(expected) Hz")
            }
        }

        @Test func `the twist takes a twist, the saddle and the ring take bends, and the saddle's corners stand still`() throws {
            let square = try Acoustics.Fracture.Square(side: 0.05, thickness: 0.004, material: .glass, air: .room)
            let (twist, saddle, ring) = (square.modes[0], square.modes[1], square.modes[2])
            #expect(abs(twist.bend.xx) < 1e-9 && abs(twist.bend.yy) < 1e-9 && twist.bend.xy > 0.05)
            #expect(abs(saddle.bend.xx + saddle.bend.yy) < 1e-9 && abs(saddle.corner) < 1e-6)
            #expect(abs(ring.bend.xx - ring.bend.yy) < 1e-9 && ring.corner > 1)
            #expect(abs(twist.bending(along: 0)) < 1e-9)
            #expect(abs(twist.bending(along: Double.pi / 4) - twist.bend.xy) < 1e-9)
        }

        @Test func `a bend released into the modes gives them no more than its strain energy, ½ D κ² per area`() throws {
            let a = 0.05
            let h = 0.004
            let square = try Acoustics.Fracture.Square(side: a, thickness: h, material: .glass, air: .room)
            let kappa = 0.1
            let d = 72e9 * h * h * h / (12 * (1 - 0.22 * 0.22))
            let stored = 0.5 * d * kappa * kappa * a * a
            let mass = 2500 * h * a * a
            var taken = 0.0
            for mode in square.modes {
                let q = kappa * a * a * mode.bending(along: 0)
                let omega = 2 * Double.pi * mode.frequency
                taken += 0.5 * mass * omega * omega * q * q
            }
            #expect(taken <= stored)
            #expect(taken > 0.5 * stored, "the lowest modes take \(taken / stored) of the bend")
        }

        @Test func `efficiency rises toward one as the square grows past its coincidence`() throws {
            let small = try Acoustics.Fracture.Square(side: 0.03, thickness: 0.004, material: .glass, air: .room)
            let large = try Acoustics.Fracture.Square(side: 0.2, thickness: 0.004, material: .glass, air: .room)
            for (s, l) in zip(small.modes, large.modes) {
                #expect(s.efficiency > 0.5 && s.efficiency < 1.5)
                #expect(l.efficiency < 0.05)
            }
        }

        @Test func `the table of squares steps from the smallest side to the largest by half an octave`() throws {
            let table = try Acoustics.Fracture.Pane.squares(
                sides: [0.05, 0.2],
                thickness: 0.004,
                material: .glass,
                air: .room
            )
            let sides = table.map(\.side)
            #expect(sides.count == 5)
            #expect(sides.first == 0.05 && sides.last == 0.2)
            #expect(zip(sides, sides.dropFirst()).allSatisfy { abs($1 / $0 - 2.0.squareRoot()) < 1e-12 })
        }

        @Test func `outside the table a square's modes are those of its nearest, scaled by the area`() throws {
            let table = try Acoustics.Fracture.Pane.squares(
                sides: [0.05, 0.1],
                thickness: 0.004,
                material: .glass,
                air: .room
            )
            let smallest = try #require(table.first)
            let largest = try #require(table.last)
            for (square, side) in [(smallest, 0.025), (smallest, smallest.side), (largest, largest.side), (largest, 0.4)] {
                let found = Acoustics.Fracture.Pane.interpolate(table, side: side)
                let scale = square.side * square.side / (side * side)
                #expect(found.map(\.efficiency) == square.modes.map(\.efficiency))
                #expect(found.map(\.corner) == square.modes.map(\.corner))
                #expect(zip(found, square.modes).allSatisfy { abs($0.frequency / ($1.frequency * scale) - 1) < 1e-12 })
            }
            #expect(Acoustics.Fracture.Pane.interpolate([], side: 0.1).isEmpty)
        }
    }
#endif

#if Bessel
    import Testing

    @testable import Acoustics_Membrane

    extension `Acoustics Tests`.Membrane {
        static func head(radius: Double = 0.3, tension: Double = 3_000, density: Double = 0.25, load: Double = 1) -> Acoustics.Membrane {
            Acoustics.Membrane(
                radius: Space.Physical.metres(radius),
                tension: Tension.Surface.amount(tension),
                density: Density.Surface.amount(density),
                load: load
            )
        }

        @Test(arguments: [
            head(tension: 0), head(tension: -1), head(radius: 0), head(radius: -0.3), head(radius: .infinity), head(density: .infinity),
            head(load: .infinity), head(tension: .nan),
        ])
        func `A head that is slack, has no rim or cannot be moved has no modes`(head: Acoustics.Membrane) {
            #expect(head.modes(below: 1_000).isEmpty)
        }

        @Test(arguments: [0, -100, .nan])
        func `No mode lies below no frequency`(frequency: Double) {
            #expect(Self.head().modes(below: Frequency.hertz(frequency)).isEmpty)
        }

        @Test
        func `Every mode below a frequency is found, also past the first eight circles`() {
            let head = Self.head()
            let modes = head.modes(below: 4_000)
            let round = modes.filter { $0.diameters == 0 }
            #expect(round.count > 16)
            #expect(round.map(\.circles) == (1...UInt(round.count)).map { Cardinal($0) })
            for (mode, zero) in zip(round, Bessel.First<Double>(order: 0).zeros(Cardinal(UInt(round.count)))) {
                #expect((mode.zero - zero).magnitude < 1e-12 * zero)
            }
            let next = Acoustics.Membrane.Mode(
                diameters: 0,
                circles: Cardinal(UInt(round.count + 1)),
                zero: Bessel.First<Double>(order: 0).zeros(Cardinal(UInt(round.count + 1)))[round.count]
            )
            #expect(head.frequency(of: next).underlying >= 4_000)
        }

        @Test
        func `A mode of more diameters than any head can show moves nothing at the rim`() {
            let mode = Acoustics.Membrane.Mode(diameters: Cardinal(UInt.max), circles: 1, zero: 3)
            #expect(Self.head().stretch(of: mode) == 0)
        }
    }
#endif

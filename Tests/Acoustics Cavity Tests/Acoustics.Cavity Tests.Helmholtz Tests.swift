#if Cavity && Plate && Shell
    import Acoustics_Cavity
    import Testing

    extension `Acoustics.Cavity Tests` {
        @Suite struct Helmholtz {}
    }

    extension `Acoustics.Cavity Tests`.Helmholtz {
        typealias Base = `Acoustics.Cavity Tests`

        @Test
        func `A body with a neck rings at the Helmholtz resonance`() throws {
            let body = (radius: 0.1, depth: 0.1)
            let neck = (radius: 0.01, length: 0.02)
            let a = neck.radius
            let length = neck.length + 0.85 * a + 0.85 * a * (1 - 1.25 * a / body.radius)
            let volume = Double.pi * body.radius * body.radius * body.depth
            let area = Double.pi * a * a
            let f = Base.c / (2 * Double.pi) * (area / (volume * length)).squareRoot()

            var found: [Double] = []
            for fineness in [1, 2] {
                let cavity = Base.resonator(
                    body: body,
                    neck: neck,
                    outside: (radius: 0.3, height: 0.3),
                    fineness: fineness
                )
                let modes = try Acoustics.Cavity.Modes(cavity, count: 2, air: Base.air)
                found.append(modes[0].frequency.underlying)
                #expect(modes[1].frequency.underlying > 5 * f)
            }
            #expect(Base.error(found[1], f) < 0.02, "\(found[1]) Hz, Ingard \(f)")
            let extrapolated = (4 * found[1] - found[0]) / 3
            #expect(Base.error(extrapolated, f) < 0.01, "\(extrapolated) Hz, Ingard \(f)")
        }
    }
#endif

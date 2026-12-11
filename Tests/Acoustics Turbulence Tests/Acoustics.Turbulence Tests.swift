#if Threefry
    import Acoustics_Turbulence
    import Testing

    @Suite struct `Acoustics.Turbulence Tests` {
        @Test func `the Reynolds number is U d over the air's kinematic viscosity`() {
            let reynolds = Acoustics.Turbulence.reynolds(
                speed: Velocity.amount(10),
                size: Space.Physical.metres(0.004),
                air: .room
            )
            #expect(abs(reynolds - 10 * 0.004 * 1.204 / 1.8e-5) < 1e-9)
        }

        @Test func `no vortex street forms below Reynolds number 40`() {
            #expect(Acoustics.Turbulence.strouhal(reynolds: 39) == nil)
            #expect(Acoustics.Turbulence.strouhal(reynolds: 40) != nil)
        }

        @Test func `the Strouhal number is Roshko's 1954 fits`() {
            #expect(abs(Acoustics.Turbulence.strouhal(reynolds: 100)! - (0.212 * 100 - 4.5) / 100) < 1e-12)
            #expect(abs(Acoustics.Turbulence.strouhal(reynolds: 1000)! - (0.212 * 1000 - 2.7) / 1000) < 1e-12)
            #expect(abs(Acoustics.Turbulence.strouhal(reynolds: 1e5)! - 0.212) < 1e-4)
        }

        @Test(arguments: [50.0, 60, 80, 100, 120, 150])
        func `in the stable range it agrees with Williamson and Brown's 1998 series to 3%`(reynolds: Double) {
            let series = 0.2731 - 1.1129 / reynolds.squareRoot() + 0.4821 / reynolds
            let roshko = Acoustics.Turbulence.strouhal(reynolds: reynolds)!
            #expect(abs(roshko / series - 1) < 0.03)
        }
    }
#endif

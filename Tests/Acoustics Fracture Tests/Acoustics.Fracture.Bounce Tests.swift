#if Fracture
    import Acoustics_Fracture
    import Testing

    @Suite struct `Acoustics.Fracture.Bounce Tests` {
        let g = 9.80665
        let glass = Contact.Elastic(young: Modulus.Young.pascals(72e9), poisson: Strain.Ratio.amount(0.22))

        func tumble(tilt: Double, height: Double = 1) -> [Acoustics.Fracture.Bounce] {
            Acoustics.Fracture.Bounce.tumble(
                side: 0.04,
                mass: 0.016,
                height: height,
                tilt: tilt,
                radius: 0.002,
                body: glass,
                floor: .douglasFir
            )
        }

        @Test func `a fragment on edge lands after falling freely, feels its whole mass, and rises at e v`() {
            let bounces = tumble(tilt: Double.pi / 2)
            let drop = 1 - 0.02
            let first = bounces[0]
            #expect(abs(first.time.underlying - (2 * drop / g).squareRoot()) < 1e-6)
            #expect(abs(first.speed.underlying - (2 * g * drop).squareRoot()) < 1e-4)
            #expect(abs(first.mass.underlying / 0.016 - 1) < 1e-9)
            let rise = first.restitution * first.speed.underlying
            #expect(abs(bounces[1].time.underlying - first.time.underlying - 2 * rise / g) < 1e-5)
            #expect(abs(bounces[1].speed.underlying - rise) < 1e-4)
        }

        @Test func `a fragment landing flat on a corner feels a quarter of its mass, m / (1 + m r² / I)`() {
            let first = tumble(tilt: 0)[0]
            #expect(abs(first.mass.underlying / 0.016 - 0.25) < 1e-6)
            #expect(first.tilt < 1e-6)
        }

        @Test func `the bounces die away`() {
            for tilt in [0.1, 0.5, 1.0, 1.4] {
                let bounces = tumble(tilt: tilt)
                #expect(bounces.count > 1)
                #expect(bounces.last!.speed.underlying < 0.5 * bounces.first!.speed.underlying)
                #expect(zip(bounces, bounces.dropFirst()).allSatisfy { $0.time.underlying < $1.time.underlying })
                #expect(bounces.last!.time.underlying < 2)
            }
        }

        @Test func `a fragment that is still falling after four seconds has not landed`() {
            #expect(tumble(tilt: 0, height: 100).isEmpty)
        }

        @Test func `a fragment that lies flat on the floor never lands`() {
            #expect(tumble(tilt: 0, height: 0).isEmpty)
        }

        @Test func `friction turns a tumbling fragment, and it lands as it did before`() {
            var floor = Acoustics.Fracture.Floor.douglasFir
            floor.friction = 0.5
            let bounces = Acoustics.Fracture.Bounce.tumble(
                side: 0.04,
                mass: 0.016,
                height: 1,
                tilt: 0.3,
                radius: 0.002,
                body: glass,
                floor: floor
            )
            let speeds = bounces.map { $0.speed.underlying }
            let expected: [Double] = [
                4.415583480199845, 6.838503504021784, 2.81272261773338, 0.21689380674900127,
                0.12187772594411517, 0.08030484043256234, 0.05835096897024643, 0.04607660307318377,
            ]
            #expect(speeds.count == expected.count)
            #expect(zip(speeds, expected).allSatisfy { abs($0 - $1) < 1e-9 }, "\(speeds)")
        }
    }
#endif

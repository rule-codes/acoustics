#if Tube
    import Acoustics_Tube
    import Numeric
    import Testing

    @Suite struct `Acoustics.Tube Tests` {}

    extension `Acoustics.Tube Tests` {
        static let rate = 96_000.0
        static let speed = Acoustics.Air.room.speed.underlying

        static func area(_ square: Double) -> Space::Space.Area<Space.Physical>.Value<Double> {
            Space::Space.Area<Space.Physical>.amount(square)
        }

        static func uniform(
            _ sections: Int,
            ending: Acoustics.Tube.Ending = .open,
            steepening: Acoustics.Tube.Steepening? = nil
        ) -> Acoustics.Tube {
            Acoustics.Tube(
                [Space::Space.Area<Space.Physical>.Value<Double>](repeating: area(1e-4), count: sections),
                stepped: Frequency.hertz(rate),
                losing: Frequency.hertz(500),
                ending: ending,
                steepening: steepening
            )
        }

        static func level(_ samples: [Double], at frequency: Double) -> Double {
            var real = 0.0
            var imaginary = 0.0
            for (index, sample) in samples.enumerated() {
                let turn = 2 * Double.pi * frequency * Double(index) / rate
                let window = 0.5 - 0.5 * Double.cos(2 * Double.pi * Double(index) / Double(samples.count))
                real += sample * window * Double.cos(turn)
                imaginary += sample * window * Double.sin(turn)
            }
            return (real * real + imaginary * imaginary).squareRoot()
        }

        static func ringing(_ tube: Acoustics.Tube, near frequency: Double) -> Double {
            var tube = tube
            var heard: [Double] = []
            for step in 0..<19_200 {
                tube.step(blown: Flow.Volume.amount(step == 0 ? 1e-9 : 0))
                heard.append(tube.pressure(blown: .zero).underlying)
            }
            let tried = (-100...100).map { frequency * (1 + 0.0005 * Double($0)) }
            return tried.max { level(heard, at: $0) < level(heard, at: $1) } ?? 0
        }

        static func radiated(_ loud: Double, growth: Double = 1) -> [Double] {
            var tube = uniform(
                280,
                ending: .radiating,
                steepening: Acoustics.Tube.Steepening(sections: 0..<279, growth: growth)
            )
            var heard: [Double] = []
            for step in 0..<906 {
                tube.step(blown: Flow.Volume.amount(loud * Double.sin(2 * Double.pi * 500 * Double(step) / rate)))
                if step >= 330 { heard.append(tube.radiated.underlying) }
            }
            return heard
        }
    }

    extension `Acoustics.Tube Tests` {
        @Test(arguments: [1, 2, 3])
        func `A tube closed at one end rings at the odd quarter waves of its length`(mode: Int) {
            let tube = Self.uniform(200)
            let exact = Double(2 * mode - 1) * Self.speed / (4 * tube.length.underlying)
            #expect((Self.ringing(tube, near: exact) / exact - 1).magnitude < 0.003)
        }

        @Test(arguments: [2, 3, 5])
        func `The resonance read from the impedance is the one the tube rings at`(mode: Int) {
            let steepening = Acoustics.Tube.Steepening(sections: 20..<180, growth: 2, smoothing: 0.3, trim: Space.Physical.metres(0.002))
            let tube = Self.uniform(200, ending: .radiating, steepening: steepening)
            let near = Double(2 * mode - 1) * Self.speed / (4 * tube.length.underlying)
            let read = tube.resonance(near: Frequency.hertz(near))?.underlying ?? 0
            #expect((Self.ringing(tube, near: read) / read - 1).magnitude < 0.001, "\(read) near \(near)")
        }

        @Test(arguments: [0.01, 1, 500], [0.97, 1.004, 1.03])
        func `A resonance is read to a ten millionth, however sharp it is and wherever the search starts`(losing: Double, start: Double) throws {
            let tube = Acoustics.Tube(
                [Space::Space.Area<Space.Physical>.Value<Double>](repeating: Self.area(1e-4), count: 200),
                stepped: Frequency.hertz(Self.rate),
                losing: Frequency.hertz(losing),
                ending: .open
            )
            let exact = 3 * Self.rate / 800
            let read = try #require(tube.resonance(near: Frequency.hertz(exact * start))).underlying
            #expect((read / exact - 1).magnitude < 1e-7, "\(read) against \(exact)")
        }

        @Test
        func `The stages and the trim of a steepened tube count in its length`() {
            let steepening = Acoustics.Tube.Steepening(sections: 20..<180, stages: 6, trim: Space.Physical.metres(0.003))
            let tube = Self.uniform(200, steepening: steepening)
            #expect((tube.length.underlying - (212 * Self.speed / Self.rate + 0.003)).magnitude < 1e-9)
            let exact = 3 * Self.speed / (4 * tube.length.underlying)
            #expect((Self.ringing(tube, near: exact) / exact - 1).magnitude < 0.003)
        }

        @Test
        func `A loud wave steepens on its way and a soft one does not`() {
            func overtone(_ heard: [Double]) -> Double { Self.level(heard, at: 1_000) / Self.level(heard, at: 500) }
            let soft = overtone(Self.radiated(1e-7))
            let loud = overtone(Self.radiated(1e-3))
            let straight = overtone(Self.radiated(1e-3, growth: 0))
            #expect(soft < 0.01, "\(soft)")
            #expect(loud > 0.1, "\(loud)")
            #expect((straight - soft).magnitude < 1e-3, "\(straight) against \(soft)")
        }

        @Test(arguments: [100.0, 1_000, 5_000, -500])
        func `The breath behind an opening is spent on the jet and on the tube`(blown: Double) {
            var tube = Self.uniform(50)
            for _ in 0..<30 { tube.step(blown: Flow.Volume.amount(1e-5)) }
            let opening = Self.area(4e-6)
            let flow = tube.flow(through: opening, from: Pressure.pascals(blown))
            let jet = tube.air.density.underlying * flow.underlying * flow.underlying.magnitude / (2 * 4e-6 * 4e-6)
            #expect((tube.pressure(blown: flow).underlying + jet - blown).magnitude < 1e-6)
        }
    }
#endif

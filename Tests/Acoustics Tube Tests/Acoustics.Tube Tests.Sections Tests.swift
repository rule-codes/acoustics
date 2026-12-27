#if Tube
    import Acoustics_Tube
    import Numeric
    import Testing

    extension `Acoustics.Tube Tests` {
        @Suite struct Sections {}
    }

    extension `Acoustics.Tube Tests`.Sections {
        typealias Area = Space::Space.Area<Space.Physical>.Value<Double>

        static func areas(_ count: Int) -> [Area] {
            (0..<count).map { `Acoustics.Tube Tests`.area(1e-4 * (1 + 0.8 * Double.sin(Double($0)))) }
        }

        static func tube(
            _ areas: [Area],
            ending: Acoustics.Tube.Ending = .radiating,
            steepening: Acoustics.Tube.Steepening? = nil
        ) -> Acoustics.Tube {
            Acoustics.Tube(
                areas,
                stepped: Frequency.hertz(`Acoustics.Tube Tests`.rate),
                losing: Frequency.hertz(500),
                ending: ending,
                steepening: steepening
            )
        }

        static func heard(_ tube: Acoustics.Tube, steps: Int = 600) -> [Double] {
            var tube = tube
            return (0..<steps).map { step in
                tube.step(blown: Flow.Volume.amount(step == 0 ? 1e-6 : 0))
                return tube.radiated.underlying
            }
        }
    }

    extension `Acoustics.Tube Tests`.Sections {
        @Test(arguments: [Acoustics.Tube.Ending.open, .radiating])
        func `A tube of no sections is the open air: the flow leaves at once, against no pressure`(ending: Acoustics.Tube.Ending) {
            var tube = Self.tube([], ending: ending, steepening: Acoustics.Tube.Steepening(sections: 0..<4))
            for blown in [2e-5, -3e-5, 0] {
                tube.step(blown: Flow.Volume.amount(blown))
                #expect(tube.radiated.underlying == blown)
                #expect(tube.pressure(blown: Flow.Volume.amount(blown)) == .zero)
            }
            #expect(tube.length == .zero)
            #expect(tube.impedance(at: Frequency.hertz(440)) == 0)
            #expect(tube.resonance(near: Frequency.hertz(440)) == nil)
            let flow = tube.flow(through: `Acoustics.Tube Tests`.area(4e-6), from: Pressure.pascals(800)).underlying
            let jet = tube.air.density.underlying * flow * flow / (2 * 4e-6 * 4e-6)
            #expect((jet - 800).magnitude < 1e-6)
        }

        @Test(arguments: [Acoustics.Tube.Ending.open, .radiating], [1, 2, 7, 40])
        func `At each change of width the waves scatter by the areas, and each section dampens them`(ending: Acoustics.Tube.Ending, count: Int) {
            let areas = Self.areas(count).map(\.underlying)
            let air = Acoustics.Air.room
            let speed = air.speed.underlying
            let density = air.density.underlying
            let rate = `Acoustics.Tube Tests`.rate
            let loss =
                (2 * Double.pi * 500 * air.viscosity.underlying / (2 * density)).squareRoot() * (1 + 0.4 / 0.71.squareRoot()) / speed
            let gain = areas.map { Double.exp(-loss * (speed / rate) / ($0 / Double.pi).squareRoot()) }
            var onward = [Double](repeating: 0, count: count)
            var back = onward
            var last = (onward: 0.0, back: 0.0)
            let bell = areas[count - 1]
            let z = density * speed / bell
            let r = 128 * z / (9 * Double.pi * Double.pi)
            let k = 2 * rate * 8 * density * (bell / Double.pi).squareRoot() / (3 * Double.pi * bell)
            var tube = Self.tube(Self.areas(count), ending: ending)
            for step in 0..<200 {
                let blown = 1e-5 * Double.sin(Double(step) * 0.2) + 1e-5
                let old = (onward: onward, back: back)
                onward[0] = gain[0] * (blown + old.back[0])
                for i in 1..<count {
                    let change = (areas[i - 1] - areas[i]) / (areas[i - 1] + areas[i])
                    back[i - 1] = gain[i - 1] * (change * old.onward[i - 1] + (1 + change) * old.back[i])
                    onward[i] = gain[i] * ((1 - change) * old.onward[i - 1] - change * old.back[i])
                }
                let arrived = old.onward[count - 1]
                var returned = -arrived
                if ending == .radiating {
                    let now = (k * (r - z) - z * r) * arrived - (k * (r - z) + z * r) * last.onward
                    returned = (now + (k * (r + z) - z * r) * last.back) / (k * (r + z) + z * r)
                    last = (arrived, returned)
                }
                back[count - 1] = gain[count - 1] * returned
                tube.step(blown: Flow.Volume.amount(blown))
                #expect((tube.radiated.underlying - (arrived - returned)).magnitude < 1e-15)
                let pressure = density * speed / areas[0] * (blown + 2 * back[0])
                #expect((tube.pressure(blown: Flow.Volume.amount(blown)).underlying - pressure).magnitude < 1e-9)
            }
        }

        @Test
        func `Given more areas, a tube grows at its bell by sections of still air`() {
            var tube = Self.tube(Self.areas(20))
            tube.shape(Self.areas(50))
            #expect(tube.length == Self.tube(Self.areas(50)).length)
            #expect(Self.heard(tube) == Self.heard(Self.tube(Self.areas(50))))
        }

        @Test(arguments: [(10, true), (30, false)])
        func `Given fewer areas, a tube loses its last sections with the waves in them`(steps: Int, kept: Bool) {
            var tube = `Acoustics.Tube Tests`.uniform(50)
            for step in 0..<steps { tube.step(blown: Flow.Volume.amount(step == 0 ? 1e-6 : 0)) }
            tube.shape([Area](repeating: `Acoustics.Tube Tests`.area(1e-4), count: 20))
            #expect(tube.length == `Acoustics.Tube Tests`.uniform(20).length)
            var loudest = 0.0
            for _ in 0..<40 {
                tube.step(blown: .zero)
                loudest = Swift.max(loudest, tube.radiated.underlying.magnitude)
            }
            #expect((loudest > 1e-6) == kept)
            #expect((loudest == 0) == !kept)
        }

        @Test
        func `Given no areas, a tube is the open air, and given areas again it rings as before`() {
            var tube = Self.tube(Self.areas(30))
            tube.shape([])
            tube.step(blown: Flow.Volume.amount(1e-5))
            #expect(tube.radiated.underlying == 1e-5)
            #expect(tube.length == .zero)
            tube.shape(Self.areas(30))
            #expect(Self.heard(tube) == Self.heard(Self.tube(Self.areas(30))))
        }

        @Test
        func `Reshaped to the areas it has, a tube keeps its waves`() {
            var tube = Self.tube(Self.areas(40))
            var same = tube
            for step in 0..<100 {
                let blown = Flow.Volume.amount(1e-5 * Double.sin(Double(step) * 0.3))
                tube.step(blown: blown)
                same.step(blown: blown)
                same.shape(Self.areas(40))
                #expect(same.radiated == tube.radiated)
            }
        }
    }

    extension `Acoustics.Tube Tests`.Sections {
        @Test(arguments: [
            (-20..<40, 0..<40), (90..<140, 90..<100), (-5..<500, 0..<100), (Int.min..<Int.max, 0..<100),
        ])
        func `A wave steepens only in the sections the tube has`(asked: Range<Int>, had: Range<Int>) {
            let all = Self.tube(Self.areas(100), steepening: Acoustics.Tube.Steepening(sections: asked, growth: 3))
            let part = Self.tube(Self.areas(100), steepening: Acoustics.Tube.Steepening(sections: had, growth: 3))
            #expect(all.length == part.length)
            #expect(Self.heard(all) == Self.heard(part))
        }

        @Test(arguments: [-9..<0, -9..<(-3), 100..<130, 200..<300, 50..<50])
        func `Steepened in sections it does not have, a tube is one without steepening`(asked: Range<Int>) {
            let tube = Self.tube(Self.areas(100), steepening: Acoustics.Tube.Steepening(sections: asked))
            #expect(tube.length == Self.tube(Self.areas(100)).length)
            #expect(Self.heard(tube) == Self.heard(Self.tube(Self.areas(100))))
        }

        @Test(arguments: [1, 2, 3, 30])
        func `A tube steepened to its last section carries every stage within it`(count: Int) {
            let steepening = Acoustics.Tube.Steepening(sections: 0..<count, stages: 6, growth: 0)
            let tube = Self.tube(Self.areas(count), ending: .open, steepening: steepening)
            #expect((tube.length.underlying / tube.section.underlying - Double(count + 12)).magnitude < 1e-9)
            #expect(Self.heard(tube).firstIndex { $0 != 0 } == count + 24)
            #expect(tube.impedance(at: Frequency.hertz(440)).isFinite)
        }

        @Test(arguments: 0..<30)
        func `Cut short, a tube loses the stages beyond its new end, and no others`(kept: Int) {
            let steepening = Acoustics.Tube.Steepening(sections: 0..<30, stages: 30, growth: 0)
            var tube = Self.tube(Self.areas(31), ending: .open, steepening: steepening)
            tube.shape(Self.areas(kept))
            let stages = Swift.max(kept - 1, 0)
            #expect((tube.length.underlying / tube.section.underlying - Double(kept + 2 * stages)).magnitude < 1e-9)
            #expect(tube.impedance(at: Frequency.hertz(440)).isFinite)
            #expect(Self.heard(tube).firstIndex { $0 != 0 } == kept + 4 * stages)
        }

        @Test(arguments: [Double.infinity, -.infinity, .nan])
        func `A flow that is no number makes the sound no number, and ends nothing`(blown: Double) {
            var tube = Self.tube(Self.areas(20), steepening: Acoustics.Tube.Steepening(sections: 2..<18))
            tube.step(blown: Flow.Volume.amount(blown))
            for _ in 0..<200 { tube.step(blown: Flow.Volume.amount(1e-6)) }
            #expect(!tube.radiated.underlying.isFinite)
        }
    }
#endif

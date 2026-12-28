#if Fourier
    import Acoustics_Voice
    import Testing

    @Suite struct `Acoustics.Voice.Error Tests` {
        static let room = Acoustics.Air.room

        static func tract(length: Double = 0.17, areas: Int = 1) -> Acoustics.Voice.Tract {
            Acoustics.Voice.Tract(
                length: Space.Physical.metres(length),
                areas: Array(repeating: Space::Space.Area<Space.Physical>.amount(3e-4), count: areas)
            )
        }

        static func call(from start: Double = 0, to end: Double = 0.01) -> Acoustics.Voice.Call {
            Acoustics.Voice.Call(
                points: [start, end].map { time in
                    Acoustics.Voice.Moment(
                        time: Time.Duration.amount(time),
                        pressure: Pressure.pascals(800),
                        tension: 1,
                        mouth: Space::Space.Area<Space.Physical>.amount(3e-4)
                    )
                }
            )
        }

        static func render(
            _ tract: Acoustics.Voice.Tract = tract(),
            _ call: Acoustics.Voice.Call = call(),
            rate: Double = 8000,
            air: Acoustics.Air = room
        ) throws(Acoustics.Voice.Error) -> [Pressure.Value<Double>] {
            try Acoustics.Voice(tract: tract, source: .folds(.human), call: call).render(rate: Frequency.hertz(rate), air: air)
        }

        @Test(arguments: [0, -8000, .infinity, .nan])
        func `a rate that is no finite number above zero is refused`(rate: Double) {
            #expect(throws: Acoustics.Voice.Error.rate) { try Self.render(rate: rate) }
        }

        @Test(arguments: [0, -0.17, .infinity, .nan])
        func `a tract without a length can neither sound nor ring`(length: Double) {
            let tract = Self.tract(length: length)
            #expect(throws: Acoustics.Voice.Error.tract) { try Self.render(tract) }
            #expect(throws: Acoustics.Voice.Error.tract) { try tract.formants(count: .one) }
        }

        @Test
        func `a tract without areas can neither sound nor ring`() {
            let tract = Self.tract(areas: 0)
            #expect(throws: Acoustics.Voice.Error.tract) { try Self.render(tract) }
            #expect(throws: Acoustics.Voice.Error.tract) { try tract.formants(count: .one) }
        }

        @Test
        func `air that carries no sound is refused`() {
            var air = Self.room
            air.speed = Velocity.amount(0)
            #expect(throws: Acoustics.Voice.Error.tract) { try Self.render(air: air) }
            #expect(throws: Acoustics.Voice.Error.tract) { try Self.tract().formants(count: .one, air: air) }
        }

        @Test(arguments: [1e12, .infinity, .nan])
        func `a call too long to count its samples is refused`(end: Double) {
            #expect(throws: Acoustics.Voice.Error.call) { try Self.render(Self.tract(), Self.call(to: end)) }
        }

        @Test
        func `a call that ended before time began has no samples`() throws {
            #expect(try Self.render(Self.tract(), Self.call(from: -2, to: -1)).isEmpty)
        }

        @Test
        func `a tract longer than any wave still counts its formants`() throws {
            #expect(try Self.tract(length: 1e300).formants(count: .one).count <= 1)
        }
    }
#endif

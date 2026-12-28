#if Fourier
    @testable import Acoustics_Voice
    import Numeric
    import Testing

    @Suite struct `Acoustics.Voice.Call Tests` {
        static func call(_ times: [Double]) -> Acoustics.Voice.Call {
            Acoustics.Voice.Call(
                points: times.enumerated().map { number, time in
                    let level = Double(number + 1)
                    return Acoustics.Voice.Moment(
                        time: Time.Duration.amount(time),
                        pressure: Pressure.pascals(100 * level),
                        tension: level,
                        mouth: Space::Space.Area<Space.Physical>.amount(level)
                    )
                }
            )
        }

        static func crow(_ time: Double) -> (pressure: Double, tension: Double, mouth: Double) {
            Acoustics.Voice.rooster.call.state(at: time)
        }

        @Test(arguments: [(0.5, 1), (1, 1), (1.5, 1.5), (2, 2), (3, 2.5), (4, 3), (9, 3)])
        func `a call holds its first and last moments and runs evenly between two`(time: Double, level: Double) {
            let state = Self.call([1, 2, 4]).state(at: time)
            #expect(state == (100 * level, level, level))
        }

        @Test
        func `a call takes the later of two moments at one time just after it`() {
            let call = Self.call([1, 2, 2, 4])
            #expect(call.state(at: 2).tension == 2)
            #expect(call.state(at: 2 + 1e-12).tension.rounded() == 3)
        }

        @Test
        func `a call begins with the first of two moments at its start`() {
            #expect(Self.call([1, 1, 2]).state(at: 1).tension == 1)
        }

        @Test
        func `the dog's bark swells, holds its pressure and dies away`() {
            let bark = Acoustics.Voice.dog.call.points
            #expect(bark.map(\.pressure) == [0, 0, 1961, 1961, 0].map { Pressure.pascals($0) })
            for (moment, time) in zip(bark, [0, 0.02, 0.05, 0.17, 0.2]) {
                #expect(Swift.abs(moment.time.underlying - time) < 1e-12)
            }
            for (earlier, later) in zip(bark.dropFirst(), bark.dropFirst(2)) {
                #expect(later.tension < earlier.tension)
                #expect(later.mouth > earlier.mouth)
            }
        }

        @Test
        func `the rooster's crow starts from rest with its beak shut`() throws {
            let first = try #require(Acoustics.Voice.rooster.call.points.first)
            #expect(first.time == .zero)
            #expect(first.pressure == .zero)
            #expect(first.tension == 0.62)
            #expect(first.mouth == Acoustics.Voice.rooster.tract.areas.first)
        }

        @Test(arguments: [(0.03, 0.0), (0.201, 300), (0.26, 300), (0.441, 300), (0.5, 300), (0.801, 300), (0.87, 300), (2.051, 0)])
        func `the rooster keeps its breath between syllables and rests only before and after the crow`(time: Double, pressure: Double) {
            #expect(Swift.abs(Self.crow(time).pressure - pressure) < 1e-6)
        }

        @Test
        func `the rooster's last syllable swells over 50 ms and fades over 220 ms`() {
            let quarter = Double.pi / 2
            #expect(Swift.abs(Self.crow(0.9).pressure - 4000 * Double.sin(quarter * 0.6)) < 1e-6)
            #expect(Self.crow(1.8).pressure > 3000)
            #expect(Self.crow(1.94).pressure < 2100)
        }

        @Test
        func `the rooster's last syllable falls slowly at first and trembles`() {
            #expect(Self.crow(1.55).tension > 0.88)
            let tail = Acoustics.Voice.rooster.call.points.filter { $0.time.underlying > 1.6 && $0.time.underlying < 2 }
            #expect(zip(tail, tail.dropFirst()).contains { $1.tension > $0.tension })
            let third = Acoustics.Voice.rooster.call.points.filter { $0.time.underlying > 0.73 && $0.time.underlying < 0.8 }
            #expect(zip(third, third.dropFirst()).allSatisfy { $1.tension < $0.tension })
        }

        @Test
        func `the rooster's beak opens to its gape, stays open and closes to a quarter`() {
            let shut = Self.crow(0).mouth
            #expect(Self.crow(0.87).mouth == shut)
            #expect(Swift.abs(Self.crow(1.4).mouth - 80e-6) < 1e-12)
            #expect(Acoustics.Voice.rooster.call.points.allSatisfy { $0.mouth.underlying <= 80e-6 + 1e-12 })
            #expect(Swift.abs(Self.crow(2.05).mouth - (shut + (80e-6 - shut) / 4)) < 1e-8)
        }

        @Test
        func `the moment after one without a time holds at once`() {
            #expect(Self.call([0, .nan, 4]).state(at: 1) == (300, 3, 3))
        }

        @Test
        func `a call without moments is still, at the tension that changes nothing`() {
            #expect(Self.call([]).state(at: 1) == (0, 1, 0))
        }
    }
#endif

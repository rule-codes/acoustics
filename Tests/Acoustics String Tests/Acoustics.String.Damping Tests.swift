#if String
    import Testing
    @testable import Acoustics_String

    extension `Acoustics Tests` {
        @Suite struct Damping {}
    }

    extension `Acoustics Tests`.Damping {
        static func fitted(
            every interval: Double,
            _ decay: (Double) -> Double
        ) -> Acoustics.String.Damping {
            Acoustics.String.Damping(
                matching: decay,
                length: 0.65,
                speed: 9e4,
                bending: 0.7,
                top: 12000,
                every: interval,
                remembering: true
            )
        }

        @Test func `A partial that dies at once does not take part in the fit`() {
            let damping = Self.fitted(every: 1.0 / 48000) { _ in .infinity }
            #expect(damping.steady == .zero)
            #expect(damping.rising == .zero)
            #expect(damping.steep == 0)
            #expect(damping.memory.isEmpty)
        }

        @Test func `A step too long for any lag to follow is fitted without a memory`() {
            let damping = Self.fitted(every: 1) { _ in 2 }
            #expect(damping.memory.isEmpty)
            #expect(abs(damping.steady.underlying - 2) < 1e-9)
        }

        @Test func `A lag without a step is the limit of ever shorter steps`() {
            let limit = Acoustics.String.Damping.lagging(1_000, 0.001, 0)
            let short = Acoustics.String.Damping.lagging(1_000, 0.001, 1e-8)
            #expect(abs(limit - 0.000_25) < 1e-15)
            #expect(abs(short / limit - 1) < 1e-4)
        }

        @Test func `A partial that sounds at the very top of the range is fitted too`() throws {
            func asked(top: Double) -> [Double] {
                var asked: [Double] = []
                _ = Acoustics.String.Damping(
                    matching: { frequency in
                        asked.append(frequency)
                        return 2
                    },
                    length: 0.65,
                    speed: 9e4,
                    bending: 0.7,
                    top: top
                )
                return asked
            }
            let all = asked(top: 2_000)
            let third = try #require(all.dropFirst(2).first)
            #expect(asked(top: third) == Array(all.prefix(3)))
        }

        @Test func `A string too short to weigh is left undamped`() {
            let damping = Acoustics.String.Damping(
                matching: { _ in 1 },
                length: 1e100,
                speed: 9e4,
                bending: 0,
                top: 1e-95
            )
            #expect(damping.steady == .zero)
            #expect(damping.steep == 0)
        }

        @Test func `A system with no answer has none`() {
            #expect(Acoustics.String.Damping.solve([]) == [])
            #expect(Acoustics.String.Damping.solve([[0, 1]]) == nil)
            #expect(Acoustics.String.Damping.solve([[1e-300, 1]]) == nil)
            #expect(Acoustics.String.Damping.solve([[0, 2, 4], [1, 1, 3]]) == [1, 2])
            #expect(Acoustics.String.Damping.entry([1], 1) == 0)
            #expect(Acoustics.String.Damping.entry([1], -1) == 0)
            #expect(Acoustics.String.Damping.entry([1], 0) == 1)
        }

        @Test func `The fit keeps every strength at or above zero`() {
            #expect(Acoustics.String.Damping.nonnegative([[1, 0], [0, 1]], [3, -2]) == [3, 0])
            #expect(Acoustics.String.Damping.nonnegative([[2, 1], [1, 2]], [1, -1]) == [0.5, 0])
        }

        @Test func `A fit whose system has no answer keeps what it had`() {
            #expect(Acoustics.String.Damping.nonnegative([[0]], [1]) == [0])
        }
    }
#endif

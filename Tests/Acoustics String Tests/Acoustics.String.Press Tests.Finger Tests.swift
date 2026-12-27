#if String
    import Standard_Library_Extensions
    import Testing
    @testable import Acoustics_String

    extension `Acoustics Tests`.Press {
        @Suite struct Finger {}
    }

    extension `Acoustics Tests`.Press.Finger {
        static func string(place: Double, width: Double) -> Acoustics.String {
            var string = `Acoustics Tests`.Press.Region.held([(place, width)])
            string.displace(`Acoustics Tests`.pulled(.init(up: 0.004, across: 0.007), at: 0.86))
            return string
        }

        @Test(arguments: [(0.0, 1), (0.5, 3), (1, 3), (1.5, 5), (4, 9)])
        func `A fingertip is sampled at twice the grid and at its middle`(spacings: Double, count: Int) {
            let width = spacings * `Acoustics Tests`.Press.Region.spacing
            let presses = Self.string(place: 0.3, width: width).presses()
            #expect(presses.count == count)
            #expect((presses.reduce(0) { $0 + $1.share } - 1).magnitude < 1e-12)
            for (press, mirrored) in zip(presses, presses.reversed()) {
                #expect((press.place + mirrored.place - 0.6).magnitude < 1e-12)
                #expect((press.share - mirrored.share).magnitude < 1e-12)
            }
        }

        @Test func `A fingertip past an end presses the end`() {
            #expect(Self.string(place: -1, width: 0.01).presses().allSatisfy { $0.place == 0 })
            #expect(Self.string(place: 2, width: 0.01).presses().allSatisfy { $0.place == 1.06 })
        }

        @Test(arguments: [(Double.nan, 0.01), (0.3, .nan), (0.3, .infinity), (0.3, -0.01), (0.3, 1e300)])
        func `A fingertip without a place or a width leaves the string alone`(place: Double, width: Double) {
            var held = Self.string(place: place, width: width)
            var free = held
            free.fingers = []
            #expect(held.presses().isEmpty)
            for _ in (0..<20) {
                held.advance()
                free.advance()
            }
            #expect(held.shape == free.shape)
            #expect(held.energy == free.energy)
        }
    }
#endif

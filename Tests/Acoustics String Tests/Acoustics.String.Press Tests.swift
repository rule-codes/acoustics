#if String
    import Standard_Library_Extensions
    import Testing
    @testable import Acoustics_String

    extension `Acoustics Tests` {
        @Suite struct Press {}
    }

    extension `Acoustics Tests`.Press {
        static func played(plain: Bool, steps: Int) -> [[UInt64]] {
            let interval = `Acoustics Tests`.interval
            var string = `Acoustics Tests`.string(
                losses: .gut(diameter: `Acoustics Tests`.metres(0.0009)),
                board: `Acoustics Tests`.board(friction: 0.3, damping: 20)
            )
            string.plain = plain
            let flesh = `Acoustics Tests`.flesh
            let pressed = -(0.0008 + 0.006 * 0.30 / 0.86) + 0.007 - 0.0008
            let stopping = { (place: Double, width: Double) -> Acoustics.String.Finger in
                .init(
                    place: `Acoustics Tests`.metres(place),
                    width: `Acoustics Tests`.metres(width),
                    radius: 0.007,
                    centre: .init(up: 0.008),
                    contact: flesh,
                    friction: 0.8,
                    damping: 40
                )
            }
            string.fingers = [
                stopping(0.30, 0.014),
                stopping(0.318, 0.012),
                .init(
                    place: 0.86,
                    width: 0.014,
                    radius: 0.007,
                    centre: .init(up: 0.004, across: -0.0085),
                    contact: flesh,
                    friction: 0.8,
                    damping: 10
                ),
            ]
            var shapes: [[UInt64]] = []
            for step in (0..<steps) {
                let down = min(Double(step) / 300, 1)
                for finger in (0..<2) {
                    string.fingers[finger].centre.up = `Acoustics Tests`.metres(0.008.interpolated(to: pressed, at: down))
                    string.fingers[finger].speed.up = Velocity.amount(down < 1 ? (pressed - 0.008) / (300 * interval) : 0)
                }
                if step >= 300, step < 600 {
                    string.fingers[2].speed.across = 1
                    string.fingers[2].centre.across += `Acoustics Tests`.metres(interval)
                } else if step >= 600 {
                    string.fingers[2].speed.across = 0
                    string.fingers[2].centre.up = 0.05
                }
                if step >= 700, step < 1_000 {
                    string.fingers[0].place += `Acoustics Tests`.metres(2 * interval)
                }
                string.advance()
                if step % 50 == 49 {
                    shapes.append(string.shape.flatMap { [$0.up.underlying.bitPattern, $0.across.underlying.bitPattern] })
                    shapes.append([string.energy.underlying.bitPattern, string.pull.across.underlying.bitPattern])
                }
            }
            return shapes
        }

        @Test func `Kept layouts and matrices and a sparse elimination leave every bit as the plain step's`() {
            let fast = Self.played(plain: false, steps: 1_200)
            let plain = Self.played(plain: true, steps: 1_200)
            #expect(fast.count == plain.count)
            for (index, (one, other)) in zip(fast, plain).enumerated() {
                let same = one == other
                #expect(same, "differs at sample \(index)")
            }
        }

        @Test func `A lone fingertip that slides takes its layout along, to every bit of the plain step's`() {
            func slid(plain: Bool) -> [Acoustics.String.Offset<Space::Space.Measure<1, Space.Physical>>] {
                var string = Region.held([(0.30, 0.014)], board: `Acoustics Tests`.board())
                string.displace(`Acoustics Tests`.pulled(.init(up: 0.002, across: 0.003), at: 0.86))
                string.fingers[0].centre.up = 0.0035
                string.plain = plain
                for _ in (0..<60) {
                    string.fingers[0].place += 0.0001
                    string.advance()
                }
                return string.shape
            }
            #expect(slid(plain: false) == slid(plain: true))
        }

        enum Loss: CaseIterable { case fingertip, flesh, board, wood }

        @Test(arguments: Loss.allCases)
        func `Friction alone and damping alone, of a fingertip or of the board under it, take energy`(loss: Loss) {
            let board = Acoustics.String.Board(
                reach: 0.86,
                contact: .init(pushing: 122_070.3125, at: 0x1p-10, exponent: 1.5),
                friction: Friction.amount(loss == .board ? 0.3 : 0),
                damping: Slowness.amount(loss == .wood ? 20 : 0)
            ) { `Acoustics Tests`.metres(($0.underlying - 0.30).magnitude < 0.007 ? 0.003 : 1) }
            var string = Region.held([(0.30, 0.014)], board: board)
            string.fingers[0].centre = .init(up: 0.0035, across: 0.0005)
            string.fingers[0].friction = Friction.amount(loss == .fingertip ? 0.6 : 0)
            string.fingers[0].damping = Slowness.amount(loss == .flesh ? 30 : 0)
            string.displace(`Acoustics Tests`.pulled(.init(up: 0.002, across: 0.006), at: 0.86))
            let start = string.energy.underlying
            var last = start
            for _ in (0..<1_000) {
                string.advance()
                let energy = string.energy.underlying
                #expect(energy - last < 1e-7 * start)
                last = energy
            }
            #expect(last < (1 - 1e-5) * start)
        }

        @Test func `Fingertips that squeeze a string between them only take energy`() {
            var string = `Acoustics Tests`.string(losses: .gut(diameter: `Acoustics Tests`.metres(0.0009)))
            string.fingers = Region.held([(0.30, 0.014), (0.304, 0.014)]).fingers
            for index in string.fingers.indices {
                string.fingers[index].centre = .init(up: -0.001, across: index == 0 ? 0.002 : -0.002)
                string.fingers[index].friction = 0.8
            }
            var last = string.energy.underlying
            let start = last
            for _ in (0..<40) {
                string.advance()
                let energy = string.energy.underlying
                #expect(energy - last < 1e-6 * start)
                last = energy
            }
        }
    }
#endif

#if String
    import Acoustics_String
    import Testing

    extension `Acoustics Tests`.String {
        @Test func `A bridge with strings held still is heard bit for bit as one stepped with every port read`() {
            var sounding = `Acoustics Tests`.string()
            sounding.displace(`Acoustics Tests`.pulled(.init(up: 0.004, across: 0.007), at: 0.86))
            var resting = `Acoustics Tests`.string()
            resting.displace(`Acoustics Tests`.pulled(.init(up: -0.002, across: 0.003), at: 0.5))
            let body = Acoustics.Resonator(
                [(98.0, 1.0, 0.3, 0.2, -0.6, 0.0, 0.4), (183.0, -0.8, 0.9, 0.5, 0.2, 0.7, -0.3), (412.0, 0.5, -0.7, -0.4, 0.6, 0.1, 0.8)]
                    .map {
                        .init(
                            frequency: Frequency.hertz($0.0),
                            decay: 3,
                            mass: 0.4,
                            reach: 0,
                            driven: [$0.1, $0.2, $0.3, $0.4, $0.5, $0.6],
                            heard: [.init(moving: 1)]
                        )
                    },
                every: Time.Duration.seconds(`Acoustics Tests`.interval)
            )
            let still = [true, false, true]
            var bridge = Acoustics.String.Bridge(strings: [resting, sounding, resting], body: body)
            bridge.still = still
            var strings = bridge.strings
            var plain = body
            for step in 0..<4_800 {
                bridge.advance()
                var forces: [Force.Value<Double>] = []
                for string in strings {
                    let pull = string.pull
                    forces.append(pull.up)
                    forces.append(pull.across)
                }
                plain.advance(driven: forces)
                for index in strings.indices where !still[index] {
                    strings[index].advance(end: .init(up: plain.felt[2 * index], across: plain.felt[2 * index + 1]))
                }
                guard bridge.heard[0].bitPattern == plain.heard[0].bitPattern else {
                    Issue.record("differs at step \(step)")
                    return
                }
            }
            #expect(bridge.heard[0] != 0)
        }
    }
#endif

#if String
    extension Acoustics.String {
        public struct Bridge: Sendable {
            public var strings: [Acoustics.String]
            public var still: [Bool] = []
            public private(set) var body: Acoustics.Resonator

            public init(strings: [Acoustics.String], body: Acoustics.Resonator) {
                self.strings = strings
                self.body = body
            }
        }
    }

    extension Acoustics.String.Bridge {
        public var heard: [Double] { body.heard }

        public var energy: Energy.Value<Double> { strings.reduce(body.energy) { $0 + $1.energy } }

        public mutating func advance() {
            if strings.count > 1, body.ports == 2 * strings.count {
                var forces: [Force.Value<Double>] = []
                forces.reserveCapacity(body.ports)
                for string in strings {
                    let pull = string.pull
                    forces.append(pull.up)
                    forces.append(pull.across)
                }
                body.advance(driven: forces)
                for index in strings.indices where still.isEmpty || !still[index] {
                    strings[index].advance(end: .init(up: body.felt[2 * index], across: body.felt[2 * index + 1]))
                }
                return
            }
            var up = 0.0
            var across = 0.0
            for string in strings {
                let pull = string.pull
                up += pull.up.underlying
                across += pull.across.underlying
            }
            body.advance(driven: [Force.newtons(up), Force.newtons(across)])
            let end = Acoustics.String.Offset(up: body.felt[0], across: body.felt[1])
            for index in strings.indices where still.isEmpty || !still[index] { strings[index].advance(end: end) }
        }
    }
#endif

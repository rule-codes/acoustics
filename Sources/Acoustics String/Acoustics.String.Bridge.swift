#if String
    extension Acoustics.String {
        public struct Bridge: Sendable {
            public var strings: [Acoustics.String]
            public var still: [Bool] = []
            public private(set) var body: Acoustics.Resonator
            var marked: [Bool] = []
            var unread: [Bool] = []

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
                if marked != still {
                    marked = still
                    unread = still.flatMap { [$0, $0] }
                }
                body.advance(driven: forces, unread: unread)
                var felt = body.felt.makeIterator()
                for index in strings.indices {
                    let end = Acoustics.String.Offset(up: felt.next() ?? .zero, across: felt.next() ?? .zero)
                    if !rests(index) { strings[index].advance(end: end) }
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
            var felt = body.felt.makeIterator()
            let end = Acoustics.String.Offset(up: felt.next() ?? .zero, across: felt.next() ?? .zero)
            for index in strings.indices where !rests(index) { strings[index].advance(end: end) }
        }

        func rests(_ index: Int) -> Bool { index < still.count && still[index] }
    }
#endif

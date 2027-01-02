#if String
    import Acoustics_String
    import Numeric
    import Testing

    extension `Acoustics Tests`.Twist {
        @Suite struct Under {}
    }

    extension `Acoustics Tests`.Twist.Under {
        typealias Twist = `Acoustics Tests`.Twist

        static func power(of trace: [Double], at bin: Int) -> Double {
            let turn = 2 * Double.pi * Double(bin) / Double(trace.count)
            let twice = 2 * Double.math.cos(turn)
            var last = 0.0
            var before = 0.0
            for (index, value) in trace.enumerated() {
                let window = 0.5 - 0.5 * Double.math.cos(2 * Double.pi * Double(index) / Double(trace.count))
                let next = window * value + twice * last - before
                before = last
                last = next
            }
            return last * last + before * before - twice * last * before
        }

        static func bowed(force: Double, beta: Double, speed: Double = 0.35) -> (under: Double, slips: Double, cents: Double) {
            let interval = `Acoustics Tests`.interval
            var string = Twist.string(twisting: true)
            let second = Int(1 / interval)
            let rise = 0.05
            let from = Int(1.8 / interval)
            var pull: [Double] = []
            pull.reserveCapacity(second)
            var slips = 0
            var fastest = 0.0
            for step in 0..<(from + second) {
                let risen = Swift.min(1, Double(step) * interval / rise)
                string.bow = .init(
                    place: Space.Physical.metres(Twist.length * (1 - beta)),
                    speed: Velocity.amount(speed * risen),
                    force: Force.newtons(force * risen)
                )
                string.advance()
                guard step >= from else { continue }
                pull.append(string.pull.across.underlying)
                let sliding = string.rubbing.underlying.magnitude
                if sliding > 1e-6 {
                    fastest = Swift.max(fastest, sliding)
                } else {
                    if fastest > 0.3 * speed / beta { slips += 1 }
                    fastest = 0
                }
            }
            let near = Int(Twist.frequency.rounded())
            var first = near
            var most = 0.0
            for bin in (near - 40)...(near + 20) {
                let power = power(of: pull, at: bin)
                if power > most {
                    most = power
                    first = bin
                }
            }
            let note = ((first - 8)...(first + 8)).reduce(0) { $0 + power(of: pull, at: $1) }
            let under = (30...Int(0.95 * Double(first))).reduce(0) { $0 + power(of: pull, at: $1) }
            return (
                10 * Double.math.log10(under / note),
                Double(slips) / Twist.frequency,
                1_200 * Double.math.log2(Double(first) / Twist.frequency)
            )
        }

        @Test(
            .enabled(if: `Acoustics Tests`.String.optimized),
            arguments: [(0.3, 0.093), (0.3, 0.127), (0.57, 0.093), (0.57, 0.1), (0.57, 0.127), (0.7, 0.1), (0.7, 0.127)]
        )
        func `A bowed steel E pulls at its bridge 35 dB or more under its note in all that lies under it`(force: Double, beta: Double) {
            let bowed = Self.bowed(force: force, beta: beta)
            #expect(bowed.under <= -35, "\(bowed.under) dB at \(force) N, \(beta) of the string from the bridge")
            #expect((bowed.slips - 1).magnitude <= 0.02, "\(bowed.slips) slips a period")
            #expect(bowed.cents.magnitude <= 15, "\(bowed.cents) cents from the note")
        }
    }
#endif

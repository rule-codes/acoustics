#if Fourier
    public import Acoustics
    import Numeric

    extension Acoustics {
        public struct Voice: Hashable, Sendable {
            public var tract: Tract
            public var source: Source
            public var call: Call

            public init(tract: Tract, source: Source, call: Call) {
                self.tract = tract
                self.source = source
                self.call = call
            }
        }
    }

    extension Acoustics.Voice {
        public func render(
            rate: Frequency.Value<Double>,
            air: Acoustics.Air = .room,
            distance: Space::Space.Measure<1, Space.Physical>.Value<Double> = Space.Physical.metres(1)
        ) throws(Acoustics.Voice.Error) -> [Pressure.Value<Double>] {
            let output = rate.underlying
            guard output > 0, output.isFinite else { throw .rate }
            let length = tract.length.underlying
            guard let needed = Int32(exactly: (2 * output * length / air.speed.underlying).rounded(.up)) else { throw .tract }
            var (areas, lips) = tract.cut(minimum: Swift.max(32, needed))
            var guide = try tract.tube(areas, ending: .radiating, in: air)
            let inner = guide.rate.underlying
            let interval = 1 / inner
            guard let total = Int32(exactly: ((call.duration.underlying + 0.05) * inner).rounded(.up)) else { throw .call }
            let scale = air.density.underlying / (4 * Double.pi * distance.underlying) * inner
            var oscillator = Oscillator()
            let count = Swift.max(0, Int(total))
            var ahead = 0..<count
            var radiated: [Double] = []
            radiated.reserveCapacity(count)
            var previous = 0.0
            var mouth = -1.0
            while let start = ahead.first {
                let open = call.state(at: Double(start) * interval).mouth
                if open != mouth, open > 0 {
                    mouth = open
                    for section in areas.indices where section >= lips {
                        areas[section] = Space::Space.Area<Space.Physical>.amount(mouth)
                    }
                    guide.shape(areas)
                }
                for t in ahead.prefix(16) {
                    let state = call.state(at: Double(t) * interval)
                    let flow = oscillator.step(
                        source,
                        pressure: state.pressure,
                        tension: state.tension,
                        guide: guide,
                        interval: interval
                    )
                    guide.step(blown: Flow.Volume.amount(flow))
                    radiated.append(scale * (guide.radiated.underlying - previous))
                    previous = guide.radiated.underlying
                }
                ahead = ahead.dropFirst(16)
            }
            return Self.resample(radiated, from: inner, to: output).map { Pressure.pascals($0) }
        }

        static func resample(_ input: [Double], from source: Double, to target: Double) -> [Double] {
            let cutoff = 0.45 * Swift.min(source, target)
            let half = 24 / target
            let count = (Double(input.count) * target / source).rounded(.down)
            var ahead = input[...]
            return stride(from: 0, to: count, by: 1).map { m in
                let time = m / target
                let first = (time - half) * source
                let last = (time + half) * source
                while Double(ahead.startIndex) < first, !ahead.isEmpty { ahead = ahead.dropFirst() }
                var sum = 0.0
                for (n, value) in zip(ahead.indices, ahead) {
                    if Double(n) > last { break }
                    let offset = time - Double(n) / source
                    let phase = 2 * Double.pi * cutoff * offset
                    let sinc = offset == 0 ? 2 * cutoff : Double.sin(phase) / (Double.pi * offset)
                    let w = 0.5 + 0.5 * offset / half
                    let window = 0.42 - 0.5 * Double.cos(2 * Double.pi * w) + 0.08 * Double.cos(4 * Double.pi * w)
                    sum += value * sinc * window
                }
                return sum / source
            }
        }
    }
#endif

#if Fourier
    extension Acoustics.Voice {
        public static var cat: Self {
            let tension = 2.7
            func moment(_ time: Double, _ pressure: Double, _ q: Double, _ mouth: Double) -> Moment {
                Moment(
                    time: Time.Duration.amount(time),
                    pressure: Pressure.pascals(pressure),
                    tension: q * tension,
                    mouth: Space::Space.Area<Space.Physical>.amount(mouth)
                )
            }
            return Self(
                tract: .uniform(length: Space.Physical.metres(0.08), area: Space::Space.Area<Space.Physical>.amount(1.5e-4)),
                source: .folds(.human.scaled(by: 7.5 / 14.0)),
                call: Call(points: [
                    moment(0, 0, 0.85, 0.3e-4),
                    moment(0.06, 1000, 0.9, 0.5e-4),
                    moment(0.25, 1000, 1.08, 2.5e-4),
                    moment(0.45, 1000, 0.95, 1.2e-4),
                    moment(0.56, 600, 0.8, 0.4e-4),
                    moment(0.62, 0, 0.75, 0.4e-4),
                ])
            )
        }
    }
#endif

#if Fourier
    extension Acoustics.Voice {
        public static var dog: Self {
            let tension = 2.25
            return Self(
                tract: .uniform(length: Space.Physical.metres(0.206), area: Space::Space.Area<Space.Physical>.amount(7e-4)),
                source: .folds(.human.scaled(by: 10.0 / 14.0)),
                call: .phrases(
                    [
                        (
                            start: 0.02, end: 0.2, pressure: 1961, tension: (tension, 0.85 * tension),
                            mouth: (3e-4, 14e-4)
                        )
                    ],
                    ramp: 0.03
                )
            )
        }

    }
#endif

#if Fourier
    extension Acoustics.Voice {
        public static var donkey: Self {
            let high = 5.0
            let low = 1.82
            let hee = (tension: (high, 1.1 * high), mouth: (6e-4, 12e-4))
            let haw = (tension: (low, 0.8 * low), mouth: (16e-4, 10e-4))
            return Self(
                tract: .uniform(length: Space.Physical.metres(0.47), area: Space::Space.Area<Space.Physical>.amount(20e-4)),
                source: .folds(.human.scaled(by: 24.0 / 14.0)),
                call: .phrases(
                    [
                        (start: 0.05, end: 0.5, pressure: 2000, tension: hee.tension, mouth: hee.mouth),
                        (start: 0.55, end: 1.2, pressure: 2000, tension: haw.tension, mouth: haw.mouth),
                        (start: 1.3, end: 1.75, pressure: 2000, tension: hee.tension, mouth: hee.mouth),
                        (start: 1.8, end: 2.45, pressure: 2000, tension: haw.tension, mouth: haw.mouth),
                    ],
                    ramp: 0.05
                )
            )
        }

    }

    extension Acoustics.Voice {
        public static var rooster: Self {
            let windpipe = Space::Space.Area<Space.Physical>.amount(Double.pi * 2.9e-3 * 2.9e-3)
            return Self(
                tract: Tract(length: Space.Physical.metres(0.196), areas: [Space::Space.Area<Space.Physical>.Value<Double>](repeating: windpipe, count: 8)),
                source: .syrinx(.fowl),
                call: .syllables(
                    [
                        (start: 0.03, end: 0.20, breath: 0.72, tension: (0.62, 0.80, 0.78), crest: 0.8, gape: 0.55),
                        (start: 0.26, end: 0.44, breath: 0.86, tension: (0.72, 0.92, 0.90), crest: 0.8, gape: 0.7),
                        (start: 0.50, end: 0.80, breath: 1.0, tension: (0.82, 0.98, 0.96), crest: 0.75, gape: 0.85),
                        (start: 0.87, end: 2.05, breath: 1.0, tension: (0.90, 1.0, 0.60), crest: 0.16, gape: 1.0),
                    ],
                    pressure: 4000,
                    floor: 300,
                    mouth: (shut: windpipe.underlying, open: 80e-6),
                    tremor: 0.02
                )
            )
        }
    }
#endif

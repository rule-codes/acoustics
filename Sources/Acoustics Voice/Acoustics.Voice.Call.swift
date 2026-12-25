#if Fourier
    public import Acoustics
    import Numeric
    internal import Standard_Library_Extensions

    extension Acoustics.Voice {
        public struct Call: Hashable, Sendable {
            public var points: [Acoustics.Voice.Moment]

            public init(points: [Acoustics.Voice.Moment]) {
                self.points = points
            }
        }
    }

    extension Acoustics.Voice.Call {
        public var duration: Time.Duration.Value<Double> {
            points.last?.time ?? .zero
        }

        func state(at time: Double) -> (pressure: Double, tension: Double, mouth: Double) {
            guard let first = points.first else { return (0, 1, 0) }
            guard time > first.time.underlying else {
                return (first.pressure.underlying, first.tension, first.mouth.underlying)
            }
            for (a, b) in zip(points, points.dropFirst()) where time <= b.time.underlying {
                let span = b.time.underlying - a.time.underlying
                let w = span > 0 ? (time - a.time.underlying) / span : 1
                return (
                    a.pressure.underlying.interpolated(to: b.pressure.underlying, at: w),
                    a.tension.interpolated(to: b.tension, at: w),
                    a.mouth.underlying.interpolated(to: b.mouth.underlying, at: w)
                )
            }
            guard let last = points.last else { return (0, 1, 0) }
            return (last.pressure.underlying, last.tension, last.mouth.underlying)
        }
    }

    extension Acoustics.Voice.Call {
        static func phrases(
            _ phrases: [(start: Double, end: Double, pressure: Double, tension: (Double, Double), mouth: (Double, Double))],
            ramp: Double
        ) -> Self {
            var points: [Acoustics.Voice.Moment] = []
            if let first = phrases.first {
                points.append(
                    Acoustics.Voice.Moment(
                        time: Time.Duration.amount(0),
                        pressure: Pressure.pascals(0),
                        tension: first.tension.0,
                        mouth: Space::Space.Area<Space.Physical>.amount(first.mouth.0)
                    )
                )
            }
            for phrase in phrases {
                func point(_ time: Double, _ pressure: Double, _ w: Double) -> Acoustics.Voice.Moment {
                    Acoustics.Voice.Moment(
                        time: Time.Duration.amount(time),
                        pressure: Pressure.pascals(pressure),
                        tension: phrase.tension.0.interpolated(to: phrase.tension.1, at: w),
                        mouth: Space::Space.Area<Space.Physical>.amount(phrase.mouth.0.interpolated(to: phrase.mouth.1, at: w))
                    )
                }
                let span = phrase.end - phrase.start
                points.append(point(phrase.start, 0, 0))
                points.append(point(phrase.start + ramp, phrase.pressure, ramp / span))
                points.append(point(phrase.end - ramp, phrase.pressure, 1 - ramp / span))
                points.append(point(phrase.end, 0, 1))
            }
            return Self(points: points)
        }
    }

    extension Acoustics.Voice.Call {
        public func stretched(by factor: Double) -> Self {
            Self(
                points: points.map { point in
                    Acoustics.Voice.Moment(time: point.time * factor, pressure: point.pressure, tension: point.tension, mouth: point.mouth)
                }
            )
        }

        public func tensed(by factor: Double) -> Self {
            Self(
                points: points.map { point in
                    Acoustics.Voice.Moment(time: point.time, pressure: point.pressure, tension: point.tension * factor, mouth: point.mouth)
                }
            )
        }
    }

    extension Acoustics.Voice.Call {
        static func syllables(
            _ syllables: [(start: Double, end: Double, breath: Double, tension: (Double, Double, Double), crest: Double, gape: Double)],
            pressure: Double,
            floor: Double,
            mouth: (shut: Double, open: Double),
            tremor: Double
        ) -> Self {
            func moment(_ time: Double, _ pressure: Double, _ tension: Double, _ mouth: Double) -> Acoustics.Voice.Moment {
                Acoustics.Voice.Moment(
                    time: Time.Duration.amount(time),
                    pressure: Pressure.pascals(pressure),
                    tension: tension,
                    mouth: Space::Space.Area<Space.Physical>.amount(mouth)
                )
            }
            let quarter = Double.pi / 2
            let step = 0.01
            var points: [Acoustics.Voice.Moment] = []
            if let first = syllables.first {
                points.append(moment(0, 0, first.tension.0, mouth.shut))
            }
            for (index, syllable) in zip(syllables.indices, syllables) {
                let opening = index == syllables.startIndex
                let closing = index == syllables.indices.last
                let ramp = closing ? 0.05 : 0.035
                let span = syllable.end - syllable.start
                let count = Int((span / step + 1e-7).rounded(.down))
                for tick in 0...count {
                    let time = syllable.start + Double(tick) * step
                    let share = (time - syllable.start) / span
                    let rise = Double.sin(quarter * Swift.min(1, (time - syllable.start) / ramp))
                    let fall = Double.sin(quarter * Swift.min(1, Swift.max(0, syllable.end - time) / (closing ? 0.22 : ramp)))
                    let body = closing && share > 0.55 ? 1 - 0.35 * (share - 0.55) / 0.45 : 1
                    let blown = pressure * syllable.breath * rise * body * fall
                    let held = (opening && time < syllable.start + ramp) || (closing && time > syllable.end - 0.1)
                    let glide: Double
                    if share < syllable.crest {
                        glide = syllable.tension.0 + (syllable.tension.1 - syllable.tension.0) * Double.sin(quarter * share / syllable.crest)
                    } else {
                        let past = (share - syllable.crest) / (1 - syllable.crest)
                        glide = syllable.tension.1 + (syllable.tension.2 - syllable.tension.1) * (closing ? past * past : past)
                    }
                    let trembling = closing ? tremor * Double.sin(2 * Double.pi * 27 * time) * Swift.max(0, (share - 0.45) / 0.55) : 0
                    let parted = Double.sin(quarter * Swift.min(1, share / 0.35)) * (share < 0.6 ? 1 : 1 - 0.75 * (share - 0.6) / 0.4)
                    points.append(
                        moment(
                            time,
                            held ? blown : Swift.max(blown, floor),
                            glide * (1 + trembling),
                            mouth.shut + (mouth.open * syllable.gape - mouth.shut) * parted
                        )
                    )
                }
                points.append(moment(syllable.end + 0.001, closing ? 0 : floor, syllable.tension.2, mouth.shut))
            }
            return Self(points: points)
        }
    }
#endif

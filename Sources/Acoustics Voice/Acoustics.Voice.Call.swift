#if Fourier
    public import Acoustics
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
#endif

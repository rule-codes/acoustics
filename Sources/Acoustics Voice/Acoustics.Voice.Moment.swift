#if Fourier
    public import Acoustics

    extension Acoustics.Voice {
        public struct Moment: Hashable, Sendable {
            public var time: Time.Duration.Value<Double>
            public var pressure: Pressure.Value<Double>
            public var tension: Double
            public var mouth: Space::Space.Area<Space.Physical>.Value<Double>

            public init(
                time: Time.Duration.Value<Double>,
                pressure: Pressure.Value<Double>,
                tension: Double,
                mouth: Space::Space.Area<Space.Physical>.Value<Double>
            ) {
                self.time = time
                self.pressure = pressure
                self.tension = tension
                self.mouth = mouth
            }
        }
    }
#endif

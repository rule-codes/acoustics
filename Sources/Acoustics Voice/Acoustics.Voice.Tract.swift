#if Fourier
    public import Acoustics

    extension Acoustics.Voice {
        public struct Tract: Hashable, Sendable {
            public var length: Space::Space.Measure<1, Space.Physical>.Value<Double>
            public var areas: [Space::Space.Area<Space.Physical>.Value<Double>]

            public init(length: Space::Space.Measure<1, Space.Physical>.Value<Double>, areas: [Space::Space.Area<Space.Physical>.Value<Double>]) {
                self.length = length
                self.areas = areas
            }
        }
    }

    extension Acoustics.Voice.Tract {
        public static func uniform(
            length: Space::Space.Measure<1, Space.Physical>.Value<Double>,
            area: Space::Space.Area<Space.Physical>.Value<Double>
        ) -> Self {
            Self(length: length, areas: [area])
        }
    }

    extension Acoustics.Voice.Tract {
        public func formants(
            count: Cardinal,
            air: Acoustics.Air = .room,
            mouth: Acoustics.Tube.Ending = .radiating
        ) -> [Frequency.Value<Double>] {
            var guide = tube(sections: sections(minimum: 64), ending: mouth, in: air)
            let n = 1 << 16
            var response = [Double](repeating: 0, count: n)
            for t in response.indices {
                guide.step(blown: Flow.Volume.amount(t == 0 ? 1 : 0))
                response[t] = guide.radiated.underlying
            }
            let peaks = Acoustics.Voice.Spectrum.peaks(of: response, rate: guide.rate.underlying, width: 40)
            return peaks.prefix(count).map { Frequency.hertz($0) }
        }

        func areas(sections: Int) -> [Space::Space.Area<Space.Physical>.Value<Double>] {
            (0..<sections).map { areas[Swift.min(($0 * areas.count) / sections, areas.endIndex - 1)] }
        }

        func tube(sections: Int, ending: Acoustics.Tube.Ending, in air: Acoustics.Air) -> Acoustics.Tube {
            let speed = air.speed.underlying
            let length = length.underlying
            return Acoustics.Tube(
                areas(sections: sections),
                stepped: Frequency.hertz(Double(sections) * speed / length),
                losing: Frequency.hertz(speed / (4 * length)),
                ending: ending,
                in: air
            )
        }

        func sections(minimum: Int) -> Int {
            let pieces = Swift.max(areas.count, 1)
            return pieces * ((minimum + pieces - 1) / pieces)
        }
    }
#endif

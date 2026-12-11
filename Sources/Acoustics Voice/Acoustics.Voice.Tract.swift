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
            mouth: Acoustics.Voice.Mouth = .radiating
        ) -> [Frequency.Value<Double>] {
            var guide = Acoustics.Voice.Waveguide(tract: self, air: air, sections: sections(atLeast: 64), mouth: mouth)
            let n = 1 << 16
            var response = [Double](repeating: 0, count: n)
            for t in response.indices {
                guide.step(flow: t == 0 ? 1 : 0)
                response[t] = guide.radiation.flow
            }
            let peaks = Acoustics.Voice.Spectrum.peaks(of: response, rate: guide.rate, width: 40)
            return peaks.prefix(count).map { Frequency.hertz($0) }
        }

        func sections(atLeast minimum: Int) -> Int {
            let pieces = Swift.max(areas.count, 1)
            return pieces * ((minimum + pieces - 1) / pieces)
        }
    }
#endif

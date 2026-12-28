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
        ) throws(Acoustics.Voice.Error) -> [Frequency.Value<Double>] {
            var guide = try tube(cut(minimum: 64).areas, ending: mouth, in: air)
            var blown = 1.0
            var response: [Double] = []
            response.reserveCapacity(262_144)
            for _ in 0..<65_536 {
                guide.step(blown: Flow.Volume.amount(blown))
                blown = 0
                response.append(guide.radiated.underlying)
            }
            for _ in 65_536..<262_144 { response.append(0) }
            let peaks = Acoustics.Voice.Spectrum.peaks(of: response, rate: guide.rate.underlying, width: 40)
            return peaks.prefix(count).map { Frequency.hertz($0) }
        }

        func cut(minimum: Int32) -> (areas: [Space::Space.Area<Space.Physical>.Value<Double>], mouth: Int) {
            let each = Swift.max(0, Int(minimum) - 1) / Swift.max(areas.count, 1) + 1
            var cut: [Space::Space.Area<Space.Physical>.Value<Double>] = []
            cut.reserveCapacity(Int(minimum) &+ areas.count)
            var mouth = 0
            for area in areas {
                mouth = cut.count
                for _ in 0..<each { cut.append(area) }
            }
            return (cut, mouth)
        }

        func tube(
            _ sections: [Space::Space.Area<Space.Physical>.Value<Double>],
            ending: Acoustics.Tube.Ending,
            in air: Acoustics.Air
        ) throws(Acoustics.Voice.Error) -> Acoustics.Tube {
            let speed = air.speed.underlying
            let length = length.underlying
            let rate = Double(sections.count) * speed / length
            guard rate > 0, rate.isFinite else { throw .tract }
            return Acoustics.Tube(
                sections,
                stepped: Frequency.hertz(rate),
                losing: Frequency.hertz(speed / (4 * length)),
                ending: ending,
                in: air
            )
        }
    }
#endif

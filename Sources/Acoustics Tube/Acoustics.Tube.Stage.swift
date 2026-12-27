#if Tube
    internal import Complex
    internal import Numeric

    extension Acoustics.Tube {
        struct Stage: Sendable {
            let section: Int
            let delay: Double
            let hurry: Double
            let smoothing: Double
            var line = [32 of Double](repeating: 0)
            var head = 0
            var passed = 0.0
            var smoothed = 0.0

            init(at section: Int, delay: Double, hurry: Double, smoothing: Double) {
                self.section = section
                self.delay = delay
                self.hurry = hurry
                self.smoothing = smoothing
            }
        }
    }

    extension Acoustics.Tube.Stage {
        static let held = 4.0

        static func stages(
            _ steepening: Acoustics.Tube.Steepening?,
            areas: [Space::Space.Area<Space.Physical>.Value<Double>],
            section: Double,
            air: Acoustics.Air
        ) -> [Self] {
            guard let steepening else { return [] }
            let first = Swift.max(steepening.sections.lowerBound, 0)
            let steep = areas.prefix(Swift.max(steepening.sections.upperBound, 0)).dropFirst(first)
            guard let area = steep.first else { return [] }
            let count = Swift.max(Int(clamping: steepening.stages), 1)
            let speed = air.speed.underlying
            let whole =
                steepening.growth * 1.2 / (air.density.underlying * speed * speed) * Double(steep.count)
                * (air.density.underlying * speed / area.underlying)
            return (0..<count).map { stage in
                let before = count.dividingFullWidth(steep.count.multipliedFullWidth(by: stage)).quotient
                return Self(
                    at: Swift.min(first &+ before &+ 1, areas.endIndex - 1),
                    delay: held + (stage == 0 ? 2 * steepening.trim.underlying / section : 0),
                    hurry: whole / Double(count),
                    smoothing: steepening.smoothing
                )
            }
        }

        func response(_ turn: Double) -> Complex.Number<Double> {
            let late = Complex.Number(Double.cos(turn * delay), -Double.sin(turn * delay))
            let lag = Complex.Number(1 - smoothing * Double.cos(turn), smoothing * Double.sin(turn))
            return late * (1 - smoothing).real / lag
        }

        mutating func pass(_ wave: Double) -> Double {
            line[head & 31] = wave
            for _ in 0..<3 {
                let late = Swift.min(Swift.max(delay - hurry * passed, 1), 28)
                guard let whole = Int(exactly: late.rounded(.towardZero)) else {
                    passed = .nan
                    break
                }
                let u = late - Double(whole)
                func at(_ back: Int) -> Double { line[(head &- whole &- back) & 31] }
                let near = (u + 1) * (u - 1) * (u - 2) / 2 * at(0) - (u + 1) * u * (u - 2) / 2 * at(1)
                passed = near - u * (u - 1) * (u - 2) / 6 * at(-1) + (u + 1) * u * (u - 1) / 6 * at(2)
            }
            head = (head &+ 1) & 31
            smoothed = (1 - smoothing) * passed + smoothing * smoothed
            return smoothed
        }
    }
#endif

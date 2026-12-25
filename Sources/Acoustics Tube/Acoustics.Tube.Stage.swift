#if Tube
    internal import Complex
    internal import Numeric

    extension Acoustics.Tube {
        struct Stage: Sendable {
            let junction: Int
            let delay: Double
            let hurry: Double
            let smoothing: Double
            var line: [Double]
            var head = 0
            var passed = 0.0
            var smoothed = 0.0

            init(at junction: Int, delay: Double, hurry: Double, smoothing: Double) {
                self.junction = junction
                self.delay = delay
                self.hurry = hurry
                self.smoothing = smoothing
                self.line = [Double](repeating: 0, count: Self.size)
            }
        }
    }

    extension Acoustics.Tube.Stage {
        static let size = 32
        static let held = 4.0

        static func stages(
            _ steepening: Acoustics.Tube.Steepening?,
            impedance: [Double],
            section: Double,
            air: Acoustics.Air
        ) -> [Self] {
            guard let steepening, !steepening.sections.isEmpty else { return [] }
            let count = Swift.max(Int(clamping: steepening.stages), 1)
            let speed = air.speed.underlying
            let whole =
                steepening.growth * 1.2 / (air.density.underlying * speed * speed) * Double(steepening.sections.count)
                * impedance[steepening.sections.lowerBound]
            return (0..<count).map { stage in
                Self(
                    at: steepening.sections.lowerBound + steepening.sections.count * stage / count,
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
            line[head] = wave
            for _ in 0..<3 {
                let late = Swift.min(Swift.max(delay - hurry * passed, 1), Double(Self.size - 4))
                let whole = Int(late)
                let u = late - Double(whole)
                func at(_ back: Int) -> Double { line[(head - whole - back) & (Self.size - 1)] }
                let near = (u + 1) * (u - 1) * (u - 2) / 2 * at(0) - (u + 1) * u * (u - 2) / 2 * at(1)
                passed = near - u * (u - 1) * (u - 2) / 6 * at(-1) + (u + 1) * u * (u - 1) / 6 * at(2)
            }
            head = (head + 1) & (Self.size - 1)
            smoothed = (1 - smoothing) * passed + smoothing * smoothed
            return smoothed
        }
    }
#endif

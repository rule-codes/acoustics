#if Threefry
    internal import Numeric
    internal import Threefry

    extension Acoustics.Turbulence {
        public struct Gust: Hashable, Sendable {
            public var mean: Velocity.Value<Double>
            public var deviation: Velocity.Value<Double>
            public var scale: Space::Space.Length<Space.Physical, Double>

            @inlinable
            public init(
                mean: Velocity.Value<Double>,
                deviation: Velocity.Value<Double>,
                scale: Space::Space.Length<Space.Physical, Double>
            ) {
                self.mean = mean
                self.deviation = deviation
                self.scale = scale
            }
        }
    }

    extension Acoustics.Turbulence.Gust {
        @inlinable
        public static func steady(_ speed: Velocity.Value<Double>) -> Self {
            Self(mean: speed, deviation: .zero, scale: Space.Physical.metres(1))
        }

        public func spectrum(at frequency: Frequency.Value<Double>) -> Double {
            let time = scale.underlying / mean.underlying
            let x = frequency.underlying * time
            let sigma = deviation.underlying
            return 4 * sigma * sigma * time / Double.math.pow(1 + 70.8 * x * x, 5.0 / 6.0)
        }

        public func speeds(
            count: Cardinal,
            interval: Time.Duration.Value<Double>,
            highest: Frequency.Value<Double> = Frequency.hertz(50),
            components: Cardinal = 256,
            seed: UInt64 = 0
        ) -> [Velocity.Value<Double>] {
            let count = Swift.max(Int(clamping: count), 0)
            let components = Int(clamping: components)
            let bands = self.bands(
                duration: interval.underlying * Double(Swift.max(count, 1)),
                highest: highest.underlying,
                components: components,
                seed: seed
            )
            return (0..<count).map { index in
                let t = Double(index) * interval.underlying
                return Velocity.amount(mean.underlying + bands.value(at: t))
            }
        }

        func bands(duration: Double, highest: Double, components: Int, seed: UInt64) -> Bands {
            guard deviation.underlying > 0, components > 0, duration > 0 else {
                return Bands(amplitudes: [], angular: [], phases: [])
            }
            let lowest = 1 / duration
            let top = Swift.max(highest, lowest * 2)
            let step = Double.math.log(top / lowest) / Double(components)
            var draws = Threefry.Generator(key: Threefry.Key(seed: seed), stream: 0x6775_7374)
            var bands = Bands(amplitudes: [], angular: [], phases: [])
            for k in (0..<components) {
                let low = lowest * Double.math.exp(step * Double(k))
                let high = lowest * Double.math.exp(step * Double(k + 1))
                let centre = (low * high).squareRoot()
                let density = spectrum(at: Frequency.hertz(centre))
                bands.amplitudes.append((2 * density * (high - low)).squareRoot())
                bands.angular.append(2 * Double.pi * centre)
                bands.phases.append(2 * Double.pi * draws.unit(as: Double.self))
            }
            return bands
        }
    }
#endif

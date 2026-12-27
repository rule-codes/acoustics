#if Threefry
    internal import Numeric
    internal import Threefry

    extension Acoustics.Turbulence {
        public struct Wind: Sendable {
            public var air: Acoustics.Air
            public var gust: Gust
            public var bodies: [Body]
            public var seed: UInt64

            @inlinable
            public init(air: Acoustics.Air = .room, gust: Gust, bodies: [Body], seed: UInt64 = 0) {
                self.air = air
                self.gust = gust
                self.bodies = bodies
                self.seed = seed
            }
        }
    }

    extension Acoustics.Turbulence.Wind {
        public func pressures(count: Cardinal, interval: Time.Duration.Value<Double>) -> [Pressure.Value<Double>] {
            let count = Int(clamping: count)
            let dt = interval.underlying
            let block = 32
            let bands = gust.bands(
                duration: dt * Double(Swift.max(count, 1)),
                highest: 50,
                components: 256,
                seed: seed
            )
            var draws = Threefry.Generator(key: Threefry.Key(seed: seed), stream: 0x626F_6479)
            var voices: [(body: Acoustics.Turbulence.Body, re: Double, im: Double, amplitude: Double?)] = bodies.map { body in
                let phase = 2 * Double.pi * draws.unit(as: Double.self)
                return (body, Double.math.cos(phase), Double.math.sin(phase), nil)
            }
            var out = [Double](repeating: 0, count: Swift.max(count, 0))
            for start in stride(from: 0, to: out.count, by: block) {
                let n = Swift.min(block, out.count - start)
                let t = (Double(start) + Double(n) / 2) * dt
                let speed = Velocity.amount(Swift.max(0, gust.mean.underlying + bands.value(at: t)))
                for index in voices.indices {
                    let body = voices[index].body
                    let hertz = body.cylinder.shedding(speed: speed, air: air)?.underlying ?? 0
                    let target: Double
                    if hertz > 0, hertz * dt < 0.5 {
                        let rms = body.cylinder.pressure(
                            speed: speed,
                            air: air,
                            distance: body.distance,
                            alignment: body.alignment
                        )
                        target = 2.0.squareRoot() * rms.underlying
                    } else {
                        target = 0
                    }
                    let from = voices[index].amplitude ?? target
                    let step = (target - from) / Double(n)
                    let turn = 2 * Double.pi * hertz * dt
                    let c = Double.math.cos(turn)
                    let s = Double.math.sin(turn)
                    var (re, im) = (voices[index].re, voices[index].im)
                    var position = start
                    for j in 1...block where j <= n && position >= 0 && position < out.count {
                        out[position] += (from + step * Double(j)) * im
                        (re, im) = (re * c - im * s, re * s + im * c)
                        position &+= 1
                    }
                    let norm = (re * re + im * im).squareRoot()
                    voices[index].re = re / norm
                    voices[index].im = im / norm
                    voices[index].amplitude = target
                }
            }
            return out.map { Pressure.pascals($0) }
        }
    }

    extension Acoustics.Turbulence.Wind: Swift::Hashable {}
#endif

#if String
    internal import Numeric

    extension Acoustics.String {

        public struct Rosin: Hashable, Sendable {
            public var sliding: Friction.Value<Double>
            public var slow: Friction.Value<Double>
            public var fast: Friction.Value<Double>
            public var speed: Speed

            public init(
                sliding: Friction.Value<Double> = Friction.amount(0.35),
                slow: Friction.Value<Double> = Friction.amount(0.4),
                slowSpeed: Velocity.Value<Double> = Velocity.amount(0.01),
                fast: Friction.Value<Double> = Friction.amount(0.45),
                fastSpeed: Velocity.Value<Double> = Velocity.amount(0.1)
            ) {
                self.sliding = sliding
                self.slow = slow
                self.fast = fast
                self.speed = Speed(slow: slowSpeed, fast: fastSpeed)
            }
        }
    }

    extension Acoustics.String.Rosin {
        public var still: Friction.Value<Double> {
            Friction.amount(sliding.underlying + slow.underlying + fast.underlying)
        }

        @inlinable
        public func friction(sliding speed: Double) -> Double {
            let speed = speed.magnitude
            return sliding.underlying + slow.underlying * Double.math.exp(-speed / self.speed.slow.underlying)
                + fast.underlying * Double.math.exp(-speed / self.speed.fast.underlying)
        }
    }

#endif

#if String
    internal import Numeric

    extension Acoustics.String {

        /// How rosin's friction falls as the string slides faster under the hair: μ(v) = μ_d + a e^(−|v|/v_a) +
        /// b e^(−|v|/v_b).
        ///
        /// The values are the steady-sliding curve Smith and Woodhouse (2000, "The tribology of rosin", J. Mech. Phys.
        /// Solids 48, 1633–1681) fitted to rosin: μ_d = 0.35, a = 0.4 at 0.01 m/s, b = 0.45 at 0.1 m/s, so 1.2 held
        /// still. They also show the friction of rosin in stick and slip follows its temperature, not only its speed
        /// (their "thermal" model); this curve leaves that out.
        public struct Rosin: Hashable, Sendable {
            /// The friction left at high sliding speed.
            public var sliding: Friction.Value<Double>
            /// The first rise above `sliding` toward rest; it falls away over `speed.slow`.
            public var slow: Friction.Value<Double>
            /// The second rise; it falls away over `speed.fast`.
            public var fast: Friction.Value<Double>
            /// The speeds the two rises fall away over.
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
        /// The friction held still: the most the bow can grip with.
        public var still: Friction.Value<Double> { sliding + slow + fast }

        /// The friction at sliding speed `speed`, either way.
        @inlinable
        public func friction(sliding speed: Double) -> Double {
            let speed = speed.magnitude
            return sliding.underlying + slow.underlying * Double.math.exp(-speed / self.speed.slow.underlying)
                + fast.underlying * Double.math.exp(-speed / self.speed.fast.underlying)
        }
    }

    extension Acoustics.String.Rosin {
        @available(*, deprecated, renamed: "speed.slow")
        public var slowSpeed: Velocity.Value<Double> {
            get { speed.slow }
            set { speed.slow = newValue }
        }

        @available(*, deprecated, renamed: "speed.fast")
        public var fastSpeed: Velocity.Value<Double> {
            get { speed.fast }
            set { speed.fast = newValue }
        }
    }
#endif

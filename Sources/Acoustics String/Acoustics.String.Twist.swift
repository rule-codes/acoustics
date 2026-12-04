#if Contact
    internal import Numeric

    extension Acoustics.String {
        /// How the string twists: a wave of turning that runs along it, apart from its moving across.
        ///
        /// A bow grips the string at its surface, not at its centre, so the force that drags the string across also turns
        /// it, and the hair feels the surface move at v + r ω: the string's speed across plus its radius times how fast it
        /// turns (Bavu, Smith and Wolfe 2005, "Torsional waves in a bowed string", Acta Acustica united with Acustica 91,
        /// 241–246).
        ///
        /// The turning is held here as the surface's own displacement, r θ. Measured that way the twisting wave is a
        /// second string: its `inertia` is the rotary inertia per length over r², its pull `inertia` × `speed`², and its
        /// impedance at the surface `inertia` × `speed`.
        public struct Twist: Hashable, Sendable {
            /// How fast a twist runs along the string: √(G J / I), torsional rigidity over rotary inertia per length.
            public var speed: Velocity.Value<Double>
            /// The rotary inertia per length over the radius squared: the mass per length the surface's turning carries.
            public var inertia: Density.Linear.Value<Double>
            /// The share of a twisting mode's energy lost each cycle, 1/Q, the same at every mode.
            public var loss: Loss.Value<Double>

            public init(speed: Velocity.Value<Double>, inertia: Density.Linear.Value<Double>, loss: Loss.Value<Double>) {
                precondition(speed > .zero && inertia > .zero && loss >= .zero, "A twist needs a speed and an inertia.")
                self.speed = speed
                self.inertia = inertia
                self.loss = loss
            }
        }
    }

    extension Acoustics.String.Twist {
        /// The twisting of a solid round string of mass per length `density`, whose twist runs at `speed`.
        ///
        /// WHY: a round section turns with rotary inertia ρ J per length, J = π r⁴ / 2, which over r² is ρ π r² / 2, half
        /// the mass per length (Saint-Venant's torsion of a circular bar). Its twist runs at √(G / ρ).
        public static func solid(
            density: Density.Linear.Value<Double>,
            speed: Velocity.Value<Double>,
            loss: Loss.Value<Double>
        ) -> Self {
            Self(speed: speed, inertia: Density.Linear.amount(density.underlying / 2), loss: loss)
        }

        /// The twisting wave's impedance at the surface, in N·s/m: how much force across the surface it takes to turn it
        /// at a metre a second. No atom holds mechanical impedance here, so it is a scalar.
        public var impedance: Double { inertia.underlying * speed.underlying }
    }
#endif

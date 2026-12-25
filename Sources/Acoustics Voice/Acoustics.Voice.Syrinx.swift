#if Fourier
    import Product_Macro
    public import Acoustics

    extension Acoustics.Voice {
        @Memberwise
        public struct Syrinx: Hashable, Sendable {
            public var mass: Mass.Value<Double>
            public var stiffness: Stiffness.Value<Double>
            public var loss: Loss.Value<Double>
            public var saturation: Double
            public var length: Space::Space.Measure<1, Space.Physical>.Value<Double>
            public var thickness: Space::Space.Measure<1, Space.Physical>.Value<Double>
            public var entry: Space::Space.Area<Space.Physical>.Value<Double>
            public var exit: Space::Space.Area<Space.Physical>.Value<Double>
            public var delay: Time.Duration.Value<Double>
        }
    }

    extension Acoustics.Voice.Syrinx {
        public static var fowl: Self {
            let mass = 1040 * 5.8e-3 * 1.5e-3 * 1e-3
            let omega = 2 * Double.pi * 500
            return Self(
                mass: Mass.kilograms(mass),
                stiffness: Stiffness.amount(mass * omega * omega),
                loss: Loss.amount(0.2),
                saturation: 2e3,
                length: Space.Physical.metres(5.8e-3),
                thickness: Space.Physical.metres(1.5e-3),
                entry: Space::Space.Area<Space.Physical>.amount(0.6e-6),
                exit: Space::Space.Area<Space.Physical>.amount(0.3e-6),
                delay: Time.Duration.amount(0.1e-3)
            )
        }
    }
#endif

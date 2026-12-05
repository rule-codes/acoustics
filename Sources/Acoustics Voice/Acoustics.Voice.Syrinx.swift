#if Fourier
    public import Acoustics

    extension Acoustics.Voice {
        /// The syrinx: two labia that close the bronchus, set vibrating by the air through them as a bird calls.
        ///
        /// Each labium is one mass whose surface carries a wave upward, after Titze (1988, J. Acoust. Soc. Am. 83, 1536)
        /// as applied to the syrinx by Laje, Gardner and Mindlin (2002, Phys. Rev. E 65, 051921): the openings at its
        /// entry and exit are a₁ = a₁₀ + 2l(x + τẋ) and a₂ = a₂₀ + 2l(x − τẋ), τ the time the wave takes to cross half
        /// the labium. The mean pressure between the labia, P_e + (Pₛ − P_e)(1 − a₂/a₁) with P_e the pressure above,
        /// pushes on the face l T: m ẍ + r ẋ + c x² ẋ + k x = l T P̄, the cubic damping c keeping the swing bounded. The
        /// labia close on a contact spring 3k. The flow meets the tract's pressure at its input, as for `Folds`.
        ///
        /// The tension Q sets the pitch: it multiplies the stiffness and divides the mass.
        public struct Syrinx: Hashable, Sendable {
            public var mass: Mass.Value<Double>
            public var stiffness: Stiffness.Value<Double>
            /// The loss factor of its linear damping, η = 2ζ.
            public var loss: Loss.Value<Double>
            /// The cubic damping c, in newton seconds per cubic metre: no atom holds its kind yet.
            public var saturation: Double
            /// The length of the labia across the airway.
            public var length: Space::Space.Measure<1, Space.Physical>.Value<Double>
            /// The labia's depth along the airflow.
            public var thickness: Space::Space.Measure<1, Space.Physical>.Value<Double>
            /// The openings at the entry and the exit at rest.
            public var entry: Space::Space.Area<Space.Physical>.Value<Double>
            public var exit: Space::Space.Area<Space.Physical>.Value<Double>
            /// The time the surface wave takes to cross half the labium.
            public var delay: Time.Duration.Value<Double>

            public init(
                mass: Mass.Value<Double>,
                stiffness: Stiffness.Value<Double>,
                loss: Loss.Value<Double>,
                saturation: Double,
                length: Space::Space.Measure<1, Space.Physical>.Value<Double>,
                thickness: Space::Space.Measure<1, Space.Physical>.Value<Double>,
                entry: Space::Space.Area<Space.Physical>.Value<Double>,
                exit: Space::Space.Area<Space.Physical>.Value<Double>,
                delay: Time.Duration.Value<Double>
            ) {
                self.mass = mass
                self.stiffness = stiffness
                self.loss = loss
                self.saturation = saturation
                self.length = length
                self.thickness = thickness
                self.entry = entry
                self.exit = exit
                self.delay = delay
            }
        }
    }

    extension Acoustics.Voice.Syrinx {
        /// The fowl's labia as assumed for `Acoustics.Voice.rooster`: 5.8 mm long across the airway (its width,
        /// Sverdlova et al. 2012), 1.5 mm thick and 1 mm deep, of soft tissue at 1040 kg/m³, so 9 mg; a stiffness for
        /// an own frequency of 500 Hz; a damping ratio of 0.1; a cubic damping keeping the swing near a millimetre;
        /// openings of 0.6 and 0.3 mm²; a surface wave crossing half the labium in 0.1 ms.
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

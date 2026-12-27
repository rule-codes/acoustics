#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Testing
    import Acoustics_String

    extension Allocations {
        static let stringInterval: Time.Duration.Value<Double> = Time.Duration.seconds(1 / 96_000.0)
        static let stringLength: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(1.06)
        static let stringTension: Force.Value<Double> = Force.newtons(290)
        static let stringDensity: Density.Linear.Value<Double> = Density.Linear.amount(0.0062)
        static let stringStiffness: Rigidity.Flexural.Value<Double> = Rigidity.Flexural.amount(0.004)
        static let stringDiameter: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.0007)
        static let stringFrequency: Frequency.Value<Double> = Frequency.hertz(440)
        static let stringWavenumber: Wavenumber.Value<Double> = Wavenumber.amount(2.96)
        static let stringFlesh = Contact(
            pushing: Force.newtons(12.207_031_25),
            at: Space.Physical.metres(0x1p-10),
            exponent: 1.5
        )
        static let stringFret = Contact(
            pushing: Force.newtons(122_070.3125),
            at: Space.Physical.metres(0x1p-10),
            exponent: 1.5
        )
        static let stringReach: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.86)
        static let stringFriction: Friction.Value<Double> = Friction.amount(0.3)
        static let stringCreep: Velocity.Value<Double> = Velocity.amount(0.001)
        static let stringDamping: Slowness.Value<Double> = Slowness.amount(20)
        static let stringDecay = Acoustics.String.Decay(
            steady: Decay::Decay.amount(0.8),
            rising: Viscosity.Kinematic.amount(0.0004)
        )!
        static let stringLosses = Acoustics.String.Losses.nylon(diameter: Self.stringDiameter, in: .room)
        static let stringBoard = Acoustics.String.Board(
            reach: Self.stringReach,
            contact: Self.stringFret,
            friction: Self.stringFriction,
            creep: Self.stringCreep,
            damping: Self.stringDamping,
            clearance: { Space.Physical.metres(0.0008 + 0.006 * $0.underlying / 0.86) }
        )
        static let stringFingerPlace: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.30)
        static let stringFingerWidth: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.014)
        static let stringFingerRadius: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.007)
        static let stringFingerCentre = Acoustics.String.Offset<Space::Space.Measure<1, Space.Physical>>(
            up: Space.Physical.metres(0.0035),
            across: Space.Physical.metres(0.0005)
        )
        static let stringFingerSpeed = Acoustics.String.Offset<Velocity>(up: Velocity.amount(0.01), across: .zero)
        static let stringBowPlace: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.95)
        static let stringBowSpeed: Velocity.Value<Double> = Velocity.amount(0.2)
        static let stringBowForce: Force.Value<Double> = Force.newtons(0.3)
        static let stringBowWidth: Space::Space.Length<Space.Physical, Double> = Space.Physical.metres(0.01)
        static let stringRosin = Acoustics.String.Rosin()
        static let stringSliding: Friction.Value<Double> = Friction.amount(0.35)
        static let stringSlow: Friction.Value<Double> = Friction.amount(0.4)
        static let stringFast: Friction.Value<Double> = Friction.amount(0.45)
        static let stringSlowSpeed: Velocity.Value<Double> = Velocity.amount(0.01)
        static let stringFastSpeed: Velocity.Value<Double> = Velocity.amount(0.1)
        static let stringTwistSpeed: Velocity.Value<Double> = Velocity.amount((79e9 / 7850).squareRoot())
        static let stringTwistInertia: Density.Linear.Value<Double> = Density.Linear.amount(0.0031)
        static let stringTwistLoss: Loss.Value<Double> = Loss.amount(1 / 17.0)
        static let stringTwist = Acoustics.String.Twist(
            speed: Self.stringTwistSpeed,
            inertia: Self.stringTwistInertia,
            loss: Self.stringTwistLoss
        )
        static let stringLow: (frequency: Frequency.Value<Double>, time: Time.Duration.Value<Double>) = (
            Frequency.hertz(100), Time.Duration.seconds(5)
        )
        static let stringHigh: (frequency: Frequency.Value<Double>, time: Time.Duration.Value<Double>) = (
            Frequency.hertz(2_000), Time.Duration.seconds(1)
        )
        static let stringPlain = Acoustics.String(
            length: Self.stringLength,
            tension: Self.stringTension,
            density: Self.stringDensity,
            stiffness: Self.stringStiffness,
            decay: Self.stringDecay,
            board: nil,
            every: Self.stringInterval
        )
        static let stringPlucked: Acoustics.String = {
            var string = Self.stringPlain
            string.displace(Self.stringPluck)
            return string
        }()
        static let stringTwisted: Acoustics.String = {
            var string = Self.stringPlucked
            string.twist = Self.stringTwist
            return string
        }()
        static let stringBody = Acoustics.Resonator(
            [(98.0, 1.0, 0.3), (183.0, -0.8, 0.9), (412.0, 0.5, -0.7)].map {
                Acoustics.Resonator.Mode(
                    frequency: Frequency.hertz($0.0),
                    decay: Decay::Decay.amount(0),
                    mass: Mass.kilograms(0.4),
                    reach: 0,
                    driven: [$0.1, $0.2],
                    heard: [Acoustics.Resonator.Mode.Heard(moving: $0.1, turning: 0)]
                )
            },
            every: Self.stringInterval
        )
        static let stringStrings: [Acoustics.String] = [Self.stringPlucked, Self.stringPlain]
        static let stringBridge = Acoustics.String.Bridge(strings: Self.stringStrings, body: Self.stringBody)
        static let stringEnd = Acoustics.String.Offset<Space::Space.Measure<1, Space.Physical>>(
            up: .zero,
            across: Space.Physical.metres(0.00001)
        )

        static func stringPluck(
            _ place: Space::Space.Length<Space.Physical, Double>
        ) -> Acoustics.String.Offset<Space::Space.Measure<1, Space.Physical>> {
            let along = place.underlying / 1.06
            let tent = Swift.min(along / 0.8, (1 - along) / 0.2)
            return .init(up: Space.Physical.metres(0.002 * tent), across: Space.Physical.metres(0.003 * tent))
        }

        @Test
        func `Acoustics.String.Board.init(reach:contact:friction:creep:damping:clearance:) makes a board`() {
            Self.record("Acoustics.String.Board.init(reach:contact:friction:creep:damping:clearance:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.String.Board(
                        reach: Self.stringReach,
                        contact: Self.stringFret,
                        friction: Self.stringFriction,
                        creep: Self.stringCreep,
                        damping: Self.stringDamping,
                        clearance: { Space.Physical.metres(0.0008 + 0.006 * $0.underlying / 0.86) }
                    )
                )
            }
        }

        @Test
        func `Acoustics.String.Bow.init(place:speed:force:rosin:width:) makes a bow`() {
            Self.record("Acoustics.String.Bow.init(place:speed:force:rosin:width:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.String.Bow(
                        place: Self.stringBowPlace,
                        speed: Self.stringBowSpeed,
                        force: Self.stringBowForce,
                        rosin: Self.stringRosin,
                        width: Self.stringBowWidth
                    )
                )
            }
        }

        @Test
        func `Acoustics.String.Bridge.init(strings:body:) makes a bridge`() {
            Self.record("Acoustics.String.Bridge.init(strings:body:)", expected: 0) {
                Benchmark.consume(Acoustics.String.Bridge(strings: Self.stringStrings, body: Self.stringBody))
            }
        }

        @Test
        func `Acoustics.String.Bridge.advance() steps the bridge once`() {
            Self.record("Acoustics.String.Bridge.advance()", expected: 15) {
                var bridge = Self.stringBridge
                bridge.advance()
                Benchmark.consume(bridge)
            }
        }

        @Test
        func `Acoustics.String.Bridge.energy sums the bridge's energy`() {
            Self.record("Acoustics.String.Bridge.energy", expected: 12) {
                Benchmark.consume(Self.stringBridge.energy)
            }
        }

        @Test
        func `Acoustics.String.Bridge.heard gives what the ears hear`() {
            Self.record("Acoustics.String.Bridge.heard", expected: 0) {
                Benchmark.consume(Self.stringBridge.heard)
            }
        }

        @Test
        func `Acoustics.String.Decay.init(low:high:tension:density:stiffness:) fits a decay to two times`() {
            Self.record("Acoustics.String.Decay.init(low:high:tension:density:stiffness:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.String.Decay(
                        low: Self.stringLow,
                        high: Self.stringHigh,
                        tension: Self.stringTension,
                        density: Self.stringDensity,
                        stiffness: Self.stringStiffness
                    )
                )
            }
        }

        @Test
        func `Acoustics.String.Decay.init(steady:rising:) makes a decay`() {
            Self.record("Acoustics.String.Decay.init(steady:rising:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.String.Decay(
                        steady: Decay::Decay.amount(0.8),
                        rising: Viscosity.Kinematic.amount(0.0004)
                    )
                )
            }
        }

        @Test
        func `Acoustics.String.Finger.init(place:width:radius:centre:speed:contact:friction:creep:damping:) makes a finger`() {
            Self.record("Acoustics.String.Finger.init(place:width:radius:centre:speed:contact:friction:creep:damping:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.String.Finger(
                        place: Self.stringFingerPlace,
                        width: Self.stringFingerWidth,
                        radius: Self.stringFingerRadius,
                        centre: Self.stringFingerCentre,
                        speed: Self.stringFingerSpeed,
                        contact: Self.stringFlesh,
                        friction: Self.stringFriction,
                        creep: Self.stringCreep,
                        damping: Self.stringDamping
                    )
                )
            }
        }

        @Test
        func `Acoustics.String.Losses.init(diameter:air:bending:steady:) makes losses`() {
            Self.record("Acoustics.String.Losses.init(diameter:air:bending:steady:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.String.Losses(
                        diameter: Self.stringDiameter,
                        air: .room,
                        bending: Loss.amount(4.5e-3),
                        steady: Loss.amount(2.03e-4)
                    )
                )
            }
        }

        @Test
        func `Acoustics.String.Losses.loss(at:tension:density:stiffness:) gives the loss at a frequency`() {
            Self.record("Acoustics.String.Losses.loss(at:tension:density:stiffness:)", expected: 0) {
                Benchmark.consume(
                    Self.stringLosses.loss(
                        at: Self.stringFrequency,
                        tension: Self.stringTension,
                        density: Self.stringDensity,
                        stiffness: Self.stringStiffness
                    )
                )
            }
        }

        @Test
        func `Acoustics.String.Losses.decay(at:tension:density:stiffness:) gives the decay at a frequency`() {
            Self.record("Acoustics.String.Losses.decay(at:tension:density:stiffness:)", expected: 0) {
                Benchmark.consume(
                    Self.stringLosses.decay(
                        at: Self.stringFrequency,
                        tension: Self.stringTension,
                        density: Self.stringDensity,
                        stiffness: Self.stringStiffness
                    )
                )
            }
        }

        @Test
        func `Acoustics.String.Losses.steel(diameter:in:) gives steel losses`() {
            Self.record("Acoustics.String.Losses.steel(diameter:in:)", expected: 0) {
                Benchmark.consume(Acoustics.String.Losses.steel(diameter: Self.stringDiameter, in: .room))
            }
        }

        @Test
        func `Acoustics.String.Losses.nylon(diameter:in:) gives nylon losses`() {
            Self.record("Acoustics.String.Losses.nylon(diameter:in:)", expected: 0) {
                Benchmark.consume(Acoustics.String.Losses.nylon(diameter: Self.stringDiameter, in: .room))
            }
        }

        @Test
        func `Acoustics.String.Losses.gut(diameter:in:) gives gut losses`() {
            Self.record("Acoustics.String.Losses.gut(diameter:in:)", expected: 0) {
                Benchmark.consume(Acoustics.String.Losses.gut(diameter: Self.stringDiameter, in: .room))
            }
        }

        @Test
        func `Acoustics.String.Offset.init(up:across:) makes an offset`() {
            Self.record("Acoustics.String.Offset.init(up:across:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.String.Offset<Space::Space.Measure<1, Space.Physical>>(
                        up: Space.Physical.metres(0.001),
                        across: Space.Physical.metres(0.002)
                    )
                )
            }
        }

        @Test
        func `Acoustics.String.Offset.zero gives no offset`() {
            Self.record("Acoustics.String.Offset.zero", expected: 0) {
                Benchmark.consume(Acoustics.String.Offset<Force>.zero)
            }
        }

        @Test
        func `Acoustics.String.Rosin.Speed.init(slow:fast:) makes the rosin's speeds`() {
            Self.record("Acoustics.String.Rosin.Speed.init(slow:fast:)", expected: 0) {
                Benchmark.consume(Acoustics.String.Rosin.Speed(slow: Self.stringSlowSpeed, fast: Self.stringFastSpeed))
            }
        }

        @Test
        func `Acoustics.String.Rosin.init(sliding:slow:slowSpeed:fast:fastSpeed:) makes rosin`() {
            Self.record("Acoustics.String.Rosin.init(sliding:slow:slowSpeed:fast:fastSpeed:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.String.Rosin(
                        sliding: Self.stringSliding,
                        slow: Self.stringSlow,
                        slowSpeed: Self.stringSlowSpeed,
                        fast: Self.stringFast,
                        fastSpeed: Self.stringFastSpeed
                    )
                )
            }
        }

        @Test
        func `Acoustics.String.Rosin.friction(sliding:) gives the friction at a sliding speed`() {
            Self.record("Acoustics.String.Rosin.friction(sliding:)", expected: 0) {
                Benchmark.consume(Self.stringRosin.friction(sliding: 0.05))
            }
        }

        @Test
        func `Acoustics.String.Rosin.still gives the friction at rest`() {
            Self.record("Acoustics.String.Rosin.still", expected: 0) {
                Benchmark.consume(Self.stringRosin.still)
            }
        }

        @Test
        func `Acoustics.String.Twist.init(speed:inertia:loss:) makes a twist`() {
            Self.record("Acoustics.String.Twist.init(speed:inertia:loss:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.String.Twist(
                        speed: Self.stringTwistSpeed,
                        inertia: Self.stringTwistInertia,
                        loss: Self.stringTwistLoss
                    )
                )
            }
        }

        @Test
        func `Acoustics.String.Twist.solid(density:speed:loss:) makes a solid string's twist`() {
            Self.record("Acoustics.String.Twist.solid(density:speed:loss:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.String.Twist.solid(
                        density: Self.stringDensity,
                        speed: Self.stringTwistSpeed,
                        loss: Self.stringTwistLoss
                    )
                )
            }
        }

        @Test
        func `Acoustics.String.Twist.impedance gives the twist's impedance`() {
            Self.record("Acoustics.String.Twist.impedance", expected: 0) {
                Benchmark.consume(Self.stringTwist?.impedance)
            }
        }

        @Test
        func `Acoustics.String.init(length:tension:density:stiffness:decay:board:every:) makes a string`() {
            Self.record("Acoustics.String.init(length:tension:density:stiffness:decay:board:every:)", expected: 3) {
                Benchmark.consume(
                    Acoustics.String(
                        length: Self.stringLength,
                        tension: Self.stringTension,
                        density: Self.stringDensity,
                        stiffness: Self.stringStiffness,
                        decay: Self.stringDecay,
                        board: Self.stringBoard,
                        every: Self.stringInterval
                    )
                )
            }
        }

        @Test
        func `Acoustics.String.init(length:tension:density:stiffness:losses:board:every:) makes a string`() {
            Self.record("Acoustics.String.init(length:tension:density:stiffness:losses:board:every:)", expected: 1995) {
                Benchmark.consume(
                    Acoustics.String(
                        length: Self.stringLength,
                        tension: Self.stringTension,
                        density: Self.stringDensity,
                        stiffness: Self.stringStiffness,
                        losses: Self.stringLosses,
                        board: Self.stringBoard,
                        every: Self.stringInterval
                    )
                )
            }
        }

        @Test
        func `Acoustics.String.frequency gives the string's frequency`() {
            Self.record("Acoustics.String.frequency", expected: 0) {
                Benchmark.consume(Self.stringPlucked.frequency)
            }
        }

        @Test
        func `Acoustics.String.decay(at:) gives the decay at a wavenumber`() {
            Self.record("Acoustics.String.decay(at:)", expected: 0) {
                Benchmark.consume(Self.stringPlucked.decay(at: Self.stringWavenumber))
            }
        }

        @Test
        func `Acoustics.String.shape lists the string's offsets`() {
            Self.record("Acoustics.String.shape", expected: 1) {
                Benchmark.consume(Self.stringPlucked.shape)
            }
        }

        @Test
        func `Acoustics.String.pull gives the pull at the end`() {
            Self.record("Acoustics.String.pull", expected: 0) {
                Benchmark.consume(Self.stringPlucked.pull)
            }
        }

        @Test
        func `Acoustics.String.twist gives the string's twist`() {
            Self.record("Acoustics.String.twist", expected: 0) {
                Benchmark.consume(Self.stringTwisted.twist)
            }
        }

        @Test
        func `Acoustics.String.displace(_:) sets the string's shape`() {
            Self.record("Acoustics.String.displace(_:)", expected: 4) {
                var string = Self.stringPlain
                string.displace(Self.stringPluck)
                Benchmark.consume(string)
            }
        }

        @Test
        func `Acoustics.String.energy sums the string's energy`() {
            Self.record("Acoustics.String.energy", expected: 6) {
                Benchmark.consume(Self.stringPlucked.energy)
            }
        }

        @Test
        func `Acoustics.String.advance(end:) steps the string once`() {
            Self.record("Acoustics.String.advance(end:)", expected: 4) {
                var string = Self.stringPlucked
                string.advance(end: Self.stringEnd)
                Benchmark.consume(string)
            }
        }
    }
#endif

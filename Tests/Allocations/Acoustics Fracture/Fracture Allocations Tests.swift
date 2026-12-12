#if (os(macOS) || os(Linux)) && !DEBUG
    import Acoustics_Fracture
    import Benchmark
    import Testing

    extension Allocations {
        static let fractureElastic = Contact.Elastic(young: Modulus.Young.pascals(72e9), poisson: Strain.Ratio.amount(0.22))
        static let fractureFloor = Acoustics.Fracture.Floor.douglasFir
        static let fractureMaterial = Acoustics.Fracture.Material.glass
        static let fractureThickness = Space.Physical.metres(0.004)
        static let fractureMode = Acoustics.Fracture.Mode(
            frequency: Frequency.hertz(1000),
            efficiency: 0.5,
            corner: 2,
            release: Velocity.amount(0.2)
        )
        static let fractureBounce = Acoustics.Fracture.Bounce(
            time: Time.Duration.amount(0.001),
            speed: Velocity.amount(4),
            tilt: 0,
            mass: Mass.kilograms(0.025 / 4),
            restitution: 0.3
        )
        static let fractureModes = [fractureMode]
        static let fractureBounces = [fractureBounce]
        static let fractureFragment = Acoustics.Fracture.Fragment(
            x: Space.Physical.metres(0.0),
            y: Space.Physical.metres(0.0),
            area: Space::Space.Area<Space.Physical>.amount(0.0025),
            mass: Mass.kilograms(0.025),
            released: Time.Duration.amount(0),
            modes: fractureModes,
            bounces: fractureBounces
        )
        static let fractureFragments = [fractureFragment]
        static let fractureShatter = Acoustics.Fracture.Shatter(
            material: fractureMaterial,
            thickness: fractureThickness,
            fragments: fractureFragments
        )
        static let fractureImpact = Acoustics.Fracture.Impact(
            fragment: Mass.kilograms(0.01),
            corner: Mass.kilograms(0.0025),
            speed: Velocity.amount(4),
            tilt: 0,
            modes: fractureModes,
            radius: Space.Physical.metres(0.002),
            between: fractureElastic,
            and: fractureFloor.elastic,
            restitution: 0.3
        )
        static let fracturePane = Acoustics.Fracture.Pane(
            width: Space.Physical.metres(0.05),
            height: Space.Physical.metres(0.05),
            thickness: Space.Physical.metres(0.004),
            elevation: Space.Physical.metres(0.1)
        )
        static let fractureCount = Cardinal(UInt(64))
        static let fractureInterval = Time.Duration.amount(1 / 48_000.0)

        @Test
        func `Acoustics.Fracture.Bounce.init keeps its values`() {
            Self.record("Acoustics.Fracture.Bounce.init(time:speed:tilt:mass:restitution:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Fracture.Bounce(
                        time: Time.Duration.amount(0.001),
                        speed: Velocity.amount(4),
                        tilt: 0,
                        mass: Mass.kilograms(0.01),
                        restitution: 0.3
                    )
                )
            }
        }

        @Test
        func `Acoustics.Fracture.Bounce.tumble lists the bounces`() {
            Self.record("Acoustics.Fracture.Bounce.tumble(side:mass:height:tilt:radius:body:floor:from:)", expected: 4) {
                Benchmark.consume(
                    Acoustics.Fracture.Bounce.tumble(
                        side: 0.04,
                        mass: 0.016,
                        height: 0.1,
                        tilt: Double.pi / 2,
                        radius: 0.002,
                        body: Self.fractureElastic,
                        floor: Self.fractureFloor
                    )
                )
            }
        }

        @Test
        func `Acoustics.Fracture.Floor.douglasFir builds the floor`() {
            Self.record("Acoustics.Fracture.Floor.douglasFir", expected: 0) {
                Benchmark.consume(Acoustics.Fracture.Floor.douglasFir)
            }
        }

        @Test
        func `Acoustics.Fracture.Floor.init keeps its values`() {
            Self.record("Acoustics.Fracture.Floor.init(elastic:yield:friction:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Fracture.Floor(elastic: Self.fractureElastic, yield: Stress.amount(5.5e6), friction: 0.3)
                )
            }
        }

        @Test
        func `Acoustics.Fracture.Floor.restitution computes a ratio`() {
            Self.record("Acoustics.Fracture.Floor.restitution(mass:speed:radius:against:)", expected: 0) {
                Benchmark.consume(
                    Self.fractureFloor.restitution(
                        mass: Mass.kilograms(0.0025),
                        speed: Velocity.amount(4),
                        radius: Space.Physical.metres(0.002),
                        against: Self.fractureElastic
                    )
                )
            }
        }

        @Test
        func `Acoustics.Fracture.Fragment.init keeps its arrays`() {
            Self.record("Acoustics.Fracture.Fragment.init(x:y:area:mass:released:modes:bounces:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Fracture.Fragment(
                        x: Space.Physical.metres(0.0),
                        y: Space.Physical.metres(0.0),
                        area: Space::Space.Area<Space.Physical>.amount(0.0025),
                        mass: Mass.kilograms(0.025),
                        released: Time.Duration.amount(0),
                        modes: Self.fractureModes,
                        bounces: Self.fractureBounces
                    )
                )
            }
        }

        @Test
        func `Acoustics.Fracture.Fragment.landed reads the first bounce`() {
            Self.record("Acoustics.Fracture.Fragment.landed", expected: 0) {
                Benchmark.consume(Self.fractureFragment.landed)
            }
        }

        @Test
        func `Acoustics.Fracture.Fragment.side computes the side`() {
            Self.record("Acoustics.Fracture.Fragment.side", expected: 0) {
                Benchmark.consume(Self.fractureFragment.side)
            }
        }

        @Test
        func `Acoustics.Fracture.Impact equality compares two impacts`() {
            Self.record("Acoustics.Fracture.Impact.==(_:_:)", expected: 0) {
                Benchmark.consume(Self.fractureImpact == Self.fractureImpact)
            }
        }

        @Test
        func `Acoustics.Fracture.Impact.duration computes the duration`() {
            Self.record("Acoustics.Fracture.Impact.duration", expected: 0) {
                Benchmark.consume(Self.fractureImpact.duration)
            }
        }

        @Test
        func `Acoustics.Fracture.Impact.hash(into:) feeds a hasher`() {
            Self.record("Acoustics.Fracture.Impact.hash(into:)", expected: 0) {
                var hasher = Hasher()
                Self.fractureImpact.hash(into: &hasher)
                Benchmark.consume(hasher.finalize())
            }
        }

        @Test
        func `Acoustics.Fracture.Impact.impulse sums the forces`() {
            Self.record("Acoustics.Fracture.Impact.impulse", expected: 0) {
                Benchmark.consume(Self.fractureImpact.impulse)
            }
        }

        @Test
        func `Acoustics.Fracture.Impact.init simulates the contact`() {
            Self.record("Acoustics.Fracture.Impact.init(fragment:corner:speed:tilt:modes:radius:between:and:restitution:)", expected: 650) {
                Benchmark.consume(
                    Acoustics.Fracture.Impact(
                        fragment: Mass.kilograms(0.01),
                        corner: Mass.kilograms(0.0025),
                        speed: Velocity.amount(4),
                        tilt: 0,
                        modes: Self.fractureModes,
                        radius: Space.Physical.metres(0.002),
                        between: Self.fractureElastic,
                        and: Self.fractureFloor.elastic,
                        restitution: 0.3
                    )
                )
            }
        }

        @Test
        func `Acoustics.Fracture.Material.bar computes the bar speed`() {
            Self.record("Acoustics.Fracture.Material.bar", expected: 0) {
                Benchmark.consume(Self.fractureMaterial.bar)
            }
        }

        @Test
        func `Acoustics.Fracture.Material.fragment(rate:) computes a size`() {
            Self.record("Acoustics.Fracture.Material.fragment(rate:)", expected: 0) {
                Benchmark.consume(Self.fractureMaterial.fragment(rate: 100))
            }
        }

        @Test
        func `Acoustics.Fracture.Material.glass builds the material`() {
            Self.record("Acoustics.Fracture.Material.glass", expected: 0) {
                Benchmark.consume(Acoustics.Fracture.Material.glass)
            }
        }

        @Test
        func `Acoustics.Fracture.Material.init keeps its values`() {
            Self.record("Acoustics.Fracture.Material.init(young:density:poisson:surface:crack:loss:rupture:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Fracture.Material(
                        young: Modulus.Young.pascals(72e9),
                        density: Density.amount(2500),
                        poisson: Strain.Ratio.amount(0.22),
                        surface: 3.9,
                        crack: Velocity.amount(1500),
                        loss: Loss.amount(0.001),
                        rupture: Stress.amount(41e6)
                    )
                )
            }
        }

        @Test
        func `Acoustics.Fracture.Material.strength(flaw:) computes a stress`() {
            Self.record("Acoustics.Fracture.Material.strength(flaw:)", expected: 0) {
                Benchmark.consume(Self.fractureMaterial.strength(flaw: Space.Physical.metres(1e-5)))
            }
        }

        @Test
        func `Acoustics.Fracture.Material.toughness computes the toughness`() {
            Self.record("Acoustics.Fracture.Material.toughness", expected: 0) {
                Benchmark.consume(Self.fractureMaterial.toughness)
            }
        }

        @Test
        func `Acoustics.Fracture.Mode.init keeps its values`() {
            Self.record("Acoustics.Fracture.Mode.init(frequency:efficiency:corner:release:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Fracture.Mode(
                        frequency: Frequency.hertz(1000),
                        efficiency: 0.5,
                        corner: 2,
                        release: Velocity.amount(0.2)
                    )
                )
            }
        }

        @Test
        func `Acoustics.Fracture.Pane.curvatures(at:) computes two curvatures`() {
            Self.record("Acoustics.Fracture.Pane.curvatures(at:)", expected: 0) {
                Benchmark.consume(Self.fracturePane.curvatures(at: Space.Physical.metres(0.01)))
            }
        }

        @Test
        func `Acoustics.Fracture.Pane.init keeps its values`() {
            Self.record("Acoustics.Fracture.Pane.init(material:width:height:thickness:elevation:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Fracture.Pane(
                        material: Self.fractureMaterial,
                        width: Space.Physical.metres(0.05),
                        height: Space.Physical.metres(0.05),
                        thickness: Space.Physical.metres(0.004),
                        elevation: Space.Physical.metres(0.1)
                    )
                )
            }
        }

        @Test
        func `Acoustics.Fracture.Pane.shatter breaks a small pane`() {
            Self.record("Acoustics.Fracture.Pane.shatter(x:y:rate:floor:air:seed:)", expected: 288038) {
                Benchmark.consume(
                    Self.fracturePane.shatter(x: Space.Physical.metres(0.025), y: Space.Physical.metres(0.025), rate: 30, seed: 1)
                )
            }
        }

        @Test
        func `Acoustics.Fracture.Shatter.gain computes a gain`() {
            Self.record("Acoustics.Fracture.Shatter.gain(_:of:at:)", expected: 0) {
                Benchmark.consume(Self.fractureShatter.gain(Self.fractureMode, of: Self.fractureFragment, at: 1))
            }
        }

        @Test
        func `Acoustics.Fracture.Shatter.impact builds an impact`() {
            Self.record("Acoustics.Fracture.Shatter.impact(_:of:modes:)", expected: 660) {
                Benchmark.consume(
                    Self.fractureShatter.impact(Self.fractureBounce, of: Self.fractureFragment, modes: Self.fractureModes)
                )
            }
        }

        @Test
        func `Acoustics.Fracture.Shatter.init keeps its fragments`() {
            Self.record("Acoustics.Fracture.Shatter.init(material:thickness:floor:air:fragments:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Fracture.Shatter(
                        material: Self.fractureMaterial,
                        thickness: Self.fractureThickness,
                        floor: Self.fractureFloor,
                        air: .room,
                        fragments: Self.fractureFragments
                    )
                )
            }
        }

        @Test
        func `Acoustics.Fracture.Shatter.pressures renders samples`() {
            Self.record("Acoustics.Fracture.Shatter.pressures(count:interval:distance:)", expected: 665) {
                Benchmark.consume(
                    Self.fractureShatter.pressures(
                        count: Self.fractureCount,
                        interval: Self.fractureInterval,
                        distance: Space.Physical.metres(1.0)
                    )
                )
            }
        }

        @Test
        func `Acoustics.Fracture.Shatter.radiation computes a loss`() {
            Self.record("Acoustics.Fracture.Shatter.radiation(_:)", expected: 0) {
                Benchmark.consume(Self.fractureShatter.radiation(Self.fractureMode))
            }
        }

        @Test
        func `Acoustics.Fracture.gravity reads the constant`() {
            Self.record("Acoustics.Fracture.gravity", expected: 0) {
                Benchmark.consume(Acoustics.Fracture.gravity)
            }
        }
    }
#endif

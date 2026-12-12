#if (os(macOS) || os(Linux)) && !DEBUG
    import Acoustics_Turbulence
    import Benchmark
    import Testing

    extension Allocations {
        static let turbulenceWire = Acoustics.Turbulence.Cylinder(
            diameter: Space.Physical.metres(0.004),
            span: Space.Physical.metres(2.0),
            lift: 0.5,
            correlation: Space.Physical.metres(0.02)
        )
        static let turbulenceJet = Acoustics.Turbulence.Jet(diameter: Space.Physical.metres(0.01))
        static let turbulenceGust = Acoustics.Turbulence.Gust(
            mean: Velocity.amount(8),
            deviation: Velocity.amount(1.5),
            scale: Space.Physical.metres(40.0)
        )
        static let turbulenceSpeed = Velocity.amount(10.0)
        static let turbulenceDistance = Space.Physical.metres(3.0)
        static let turbulenceInterval = Time.Duration.seconds(1 / 48_000.0)
        static let turbulenceSpeeds = [Velocity.Value<Double>](repeating: Velocity.amount(10.0), count: 64)
        static let turbulenceHeat = [Power.Value<Double>](repeating: Power.watts(50.0), count: 64)
        static let turbulenceBody = Acoustics.Turbulence.Body(cylinder: turbulenceWire, distance: turbulenceDistance)
        static let turbulenceWind = Acoustics.Turbulence.Wind(
            gust: .steady(turbulenceSpeed),
            bodies: [turbulenceBody]
        )
        static let turbulenceFlame = Acoustics.Turbulence.Flame(jet: turbulenceJet, flicker: 0.05)

        @Test
        func `a body is made from a cylinder and a distance`() {
            Self.record("Acoustics.Turbulence.Body.init(cylinder:distance:alignment:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Turbulence.Body(cylinder: Self.turbulenceWire, distance: Self.turbulenceDistance, alignment: 0.5)
                )
            }
        }

        @Test
        func `a thicket draws its twigs`() {
            Self.record("Acoustics.Turbulence.Body.thicket(count:thinnest:thickest:span:lift:correlation:nearest:farthest:seed:)", expected: 1) {
                Benchmark.consume(
                    Acoustics.Turbulence.Body.thicket(
                        count: 4,
                        thinnest: Space.Physical.metres(0.002),
                        thickest: Space.Physical.metres(0.02),
                        span: Space.Physical.metres(0.3),
                        lift: 0.5,
                        correlation: 5,
                        nearest: Space.Physical.metres(2.0),
                        farthest: Space.Physical.metres(10.0),
                        seed: 1
                    )
                )
            }
        }

        @Test
        func `a cylinder is made from its sizes`() {
            Self.record("Acoustics.Turbulence.Cylinder.init(diameter:span:lift:correlation:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Turbulence.Cylinder(
                        diameter: Self.turbulenceDistance,
                        span: Self.turbulenceDistance,
                        lift: 0.5,
                        correlation: Self.turbulenceDistance
                    )
                )
            }
        }

        @Test
        func `a cylinder's tone has a pressure`() {
            Self.record("Acoustics.Turbulence.Cylinder.pressure(speed:air:distance:alignment:)", expected: 0) {
                Benchmark.consume(
                    Self.turbulenceWire.pressure(
                        speed: Self.turbulenceSpeed,
                        air: .room,
                        distance: Self.turbulenceDistance,
                        alignment: 1
                    )
                )
            }
        }

        @Test
        func `a cylinder sheds vortices at a frequency`() {
            Self.record("Acoustics.Turbulence.Cylinder.shedding(speed:air:)", expected: 0) {
                Benchmark.consume(Self.turbulenceWire.shedding(speed: Self.turbulenceSpeed, air: .room))
            }
        }

        @Test
        func `a flame is made from a jet`() {
            Self.record("Acoustics.Turbulence.Flame.init(jet:flicker:ratio:)", expected: 0) {
                Benchmark.consume(Acoustics.Turbulence.Flame(jet: Self.turbulenceJet, flicker: 0.05, ratio: 1.4))
            }
        }

        @Test
        func `a flame gives its pressures`() {
            Self.record("Acoustics.Turbulence.Flame.pressures(heat:speeds:interval:air:distance:seed:)", expected: 2) {
                Benchmark.consume(
                    Self.turbulenceFlame.pressures(
                        heat: Self.turbulenceHeat,
                        speeds: Self.turbulenceSpeeds,
                        interval: Self.turbulenceInterval
                    )
                )
            }
        }

        @Test
        func `a gust is made from its mean, deviation and scale`() {
            Self.record("Acoustics.Turbulence.Gust.init(mean:deviation:scale:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Turbulence.Gust(
                        mean: Self.turbulenceSpeed,
                        deviation: Self.turbulenceSpeed,
                        scale: Self.turbulenceDistance
                    )
                )
            }
        }

        @Test
        func `a gust has a spectrum`() {
            Self.record("Acoustics.Turbulence.Gust.spectrum(at:)", expected: 0) {
                Benchmark.consume(Self.turbulenceGust.spectrum(at: Frequency.hertz(100)))
            }
        }

        @Test
        func `a gust gives its speeds`() {
            Self.record("Acoustics.Turbulence.Gust.speeds(count:interval:highest:components:seed:)", expected: 13) {
                Benchmark.consume(
                    Self.turbulenceGust.speeds(
                        count: 16,
                        interval: Time.Duration.amount(0.01),
                        highest: Frequency.hertz(10),
                        components: 8,
                        seed: 3
                    )
                )
            }
        }

        @Test
        func `a steady gust keeps one speed`() {
            Self.record("Acoustics.Turbulence.Gust.steady(_:)", expected: 0) {
                Benchmark.consume(Acoustics.Turbulence.Gust.steady(Self.turbulenceSpeed))
            }
        }

        @Test
        func `a jet is made from its diameter`() {
            Self.record("Acoustics.Turbulence.Jet.init(diameter:constant:strouhal:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Turbulence.Jet(diameter: Self.turbulenceDistance, constant: 3e-5, strouhal: 0.2)
                )
            }
        }

        @Test
        func `a jet peaks at a frequency`() {
            Self.record("Acoustics.Turbulence.Jet.peak(speed:)", expected: 0) {
                Benchmark.consume(Self.turbulenceJet.peak(speed: Self.turbulenceSpeed))
            }
        }

        @Test
        func `a jet radiates a power`() {
            Self.record("Acoustics.Turbulence.Jet.power(speed:air:)", expected: 0) {
                Benchmark.consume(Self.turbulenceJet.power(speed: Self.turbulenceSpeed, air: .room))
            }
        }

        @Test
        func `a jet's noise has a pressure`() {
            Self.record("Acoustics.Turbulence.Jet.pressure(speed:air:distance:)", expected: 0) {
                Benchmark.consume(
                    Self.turbulenceJet.pressure(speed: Self.turbulenceSpeed, air: .room, distance: Self.turbulenceDistance)
                )
            }
        }

        @Test
        func `a jet gives its pressures`() {
            Self.record("Acoustics.Turbulence.Jet.pressures(speeds:interval:air:distance:seed:)", expected: 2) {
                Benchmark.consume(
                    Self.turbulenceJet.pressures(speeds: Self.turbulenceSpeeds, interval: Self.turbulenceInterval)
                )
            }
        }

        @Test
        func `a jet gives its turbulence`() {
            Self.record("Acoustics.Turbulence.Jet.turbulence(speeds:interval:seed:)", expected: 1) {
                Benchmark.consume(
                    Self.turbulenceJet.turbulence(speeds: Self.turbulenceSpeeds, interval: Self.turbulenceInterval, seed: 3)
                )
            }
        }

        @Test
        func `a wind is made from a gust and bodies`() {
            Self.record("Acoustics.Turbulence.Wind.init(air:gust:bodies:seed:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Turbulence.Wind(air: .room, gust: Self.turbulenceGust, bodies: [Self.turbulenceBody], seed: 1)
                )
            }
        }

        @Test
        func `a wind gives its pressures`() {
            Self.record("Acoustics.Turbulence.Wind.pressures(count:interval:)", expected: 4) {
                Benchmark.consume(Self.turbulenceWind.pressures(count: 64, interval: Self.turbulenceInterval))
            }
        }

        @Test
        func `the Reynolds number of a flow`() {
            Self.record("Acoustics.Turbulence.reynolds(speed:size:air:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Turbulence.reynolds(speed: Self.turbulenceSpeed, size: Self.turbulenceDistance, air: .room)
                )
            }
        }

        @Test
        func `the Strouhal number of a Reynolds number`() {
            Self.record("Acoustics.Turbulence.strouhal(reynolds:)", expected: 0) {
                Benchmark.consume(Acoustics.Turbulence.strouhal(reynolds: 1000))
            }
        }
    }
#endif

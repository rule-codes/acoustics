#if (os(macOS) || os(Linux)) && !DEBUG
    import Acoustics_Radiation
    import Benchmark
    import Testing

    extension Allocations {
        static let radiationMesh: Mesh<Point<3, Double>> = {
            let o = Point<3, Double>(x: 0, y: 0, z: 0)
            let a = Point<3, Double>(x: 0.1, y: 0, z: 0)
            let b = Point<3, Double>(x: 0, y: 0.1, z: 0)
            let c = Point<3, Double>(x: 0, y: 0, z: 0.1)
            return Mesh([Polygon(o, b, a), Polygon(o, a, c), Polygon(o, c, b), Polygon(a, b, c)]).welded
        }()
        static let radiationBody: Acoustics.Radiation.Body = {
            do throws(Acoustics.Radiation.Error) {
                return try Acoustics.Radiation.Body(radiationMesh, mounting: .free)
            } catch {
                preconditionFailure("\(error)")
            }
        }()
        static let radiationVelocity: [Velocity.Value<Double>] = radiationMesh.vertices.map { _ in Velocity.amount(1.0) }
        static let radiationFrequency = Frequency.hertz(500.0)
        static let radiationField: Acoustics.Radiation.Field = {
            do throws(Acoustics.Radiation.Error) {
                return try Acoustics.Radiation.Field(
                    radiationBody,
                    frequency: radiationFrequency,
                    velocity: radiationVelocity,
                    air: .room
                )
            } catch {
                preconditionFailure("\(error)")
            }
        }()
        static let radiationPoint = Point<3, Double>(x: 1, y: 1, z: 1)
        static let radiationDirection = Vector<3, Double>(x: 0, y: 0, z: 1)
        static let radiationDistance = Space.Physical.metres(10.0)

        @Test
        func `Acoustics.Radiation.Body.area of a tetrahedron`() {
            Self.record("Acoustics.Radiation.Body.area", expected: 0) {
                Benchmark.consume(Self.radiationBody.area)
            }
        }

        @Test
        func `Acoustics.Radiation.Body.init(_:mounting:) from a tetrahedron`() {
            Self.record("Acoustics.Radiation.Body.init(_:mounting:)", expected: 3) {
                do {
                    Benchmark.consume(try Acoustics.Radiation.Body(Self.radiationMesh, mounting: .free))
                } catch {}
            }
        }

        @Test
        func `Acoustics.Radiation.Field.init(_:frequency:velocity:air:) solves a tetrahedron`() {
            Self.record("Acoustics.Radiation.Field.init(_:frequency:velocity:air:)", expected: 20) {
                do {
                    Benchmark.consume(
                        try Acoustics.Radiation.Field(
                            Self.radiationBody,
                            frequency: Self.radiationFrequency,
                            velocity: Self.radiationVelocity,
                            air: .room
                        )
                    )
                } catch {}
            }
        }

        @Test
        func `Acoustics.Radiation.Field.pressure(at:) at a point outside`() {
            Self.record("Acoustics.Radiation.Field.pressure(at:)", expected: 0) {
                Benchmark.consume(Self.radiationField.pressure(at: Self.radiationPoint))
            }
        }

        @Test
        func `Acoustics.Radiation.Field.pressure(toward:at:) far above`() {
            Self.record("Acoustics.Radiation.Field.pressure(toward:at:)", expected: 0) {
                do {
                    Benchmark.consume(
                        try Self.radiationField.pressure(toward: Self.radiationDirection, at: Self.radiationDistance)
                    )
                } catch {}
            }
        }
    }
#endif

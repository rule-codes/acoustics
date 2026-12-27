#if Radiation
    import Acoustics_Radiation
    import Numeric
    import Testing

    @Suite struct `Acoustics.Radiation.Field Tests` {
        static let tetrahedron: Mesh<Point<3, Double>> = {
            let o = Point<3, Double>(x: 0, y: 0, z: 0)
            let a = Point<3, Double>(x: 0.1, y: 0, z: 0)
            let b = Point<3, Double>(x: 0, y: 0.1, z: 0)
            let c = Point<3, Double>(x: 0, y: 0, z: 0.1)
            return Mesh([Polygon(o, b, a), Polygon(o, a, c), Polygon(o, c, b), Polygon(a, b, c)]).welded
        }()

        static func field(
            _ mesh: Mesh<Point<3, Double>> = tetrahedron,
            hertz: Double = 300,
            velocity: Double = 1
        ) throws(Acoustics.Radiation.Error) -> Acoustics.Radiation.Field {
            try Acoustics.Radiation.Field(
                Acoustics.Radiation.Body(mesh),
                frequency: Frequency.hertz(hertz),
                velocity: mesh.vertices.map { _ in Velocity.amount(velocity) }
            )
        }

        @Test
        func `A direction without a length, or with an endless one, fails`() throws {
            let field = try Self.field()
            for z in [0, Double.infinity, Double.nan, Double.greatestFiniteMagnitude] {
                #expect(throws: Acoustics.Radiation.Error.direction) {
                    try field.pressure(toward: Vector(x: 0, y: 0, z: z), at: Space.Physical.metres(1))
                }
            }
        }

        @Test
        func `A frequency that is not above zero, or endless, fails`() {
            for hertz in [0, -1, Double.infinity, Double.nan] {
                #expect(throws: Acoustics.Radiation.Error.frequency) { try Self.field(hertz: hertz) }
            }
        }

        @Test
        func `A frequency whose wavenumber is endless has no solution`() {
            #expect(throws: Acoustics.Radiation.Error.singular) {
                try Self.field(hertz: Double.greatestFiniteMagnitude)
            }
        }

        @Test
        func `A body at rest radiates nothing`() throws {
            let field = try Self.field(velocity: 0)
            #expect(field.power.underlying == 0)
            #expect(field.efficiency == 0)
        }

        @Test
        func `A body without faces radiates nothing`() throws {
            let field = try Self.field(.empty)
            #expect(field.pressure.isEmpty)
            #expect(field.efficiency == 0)
            #expect(field.pressure(at: Point(x: 1, y: 0, z: 0)).underlying == .zero)
        }

        @Test
        func `The two halves of a roof carry one pressure, however high the frequency`() throws {
            func half(_ side: Double) -> Polygon<Point<3, Double>> {
                let low = Point<3, Double>(x: side * 2, y: -0.5, z: 0)
                let far = Point<3, Double>(x: side * 2, y: 0.5, z: 0)
                let high = Point<3, Double>(x: side * 1, y: 0, z: 1)
                return side > 0 ? Polygon(low, far, high) : Polygon(far, low, high)
            }
            for hertz in [100, 1e6, 1e10, 1e13] {
                let pressure = try Self.field(Mesh([half(-1), half(1)]), hertz: hertz).pressure.map { $0.underlying }
                #expect(pressure.count == 2)
                let gap = (pressure[0] - pressure[1]).magnitude.squared.value.squareRoot()
                #expect(gap < 1e-12 * pressure[0].magnitude.squared.value.squareRoot(), "\(pressure) at \(hertz) Hz")
            }
        }
    }
#endif

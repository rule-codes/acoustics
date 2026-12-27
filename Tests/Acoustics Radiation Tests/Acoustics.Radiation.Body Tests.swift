#if Radiation
    import Acoustics_Radiation
    import Numeric
    import Testing

    @Suite struct `Acoustics.Radiation.Body Tests` {
        static let upper = Polygon<Point<3, Double>>(
            Point(x: 0.25, y: 0, z: 1),
            Point(x: -0.125, y: 0.125, z: 1),
            Point(x: -0.125, y: -0.125, z: 1)
        )

        static func pressures(_ polygons: [Polygon<Point<3, Double>>]) throws -> [Complex.Number<Double>] {
            let body = try Acoustics.Radiation.Body(Mesh(polygons))
            let field = try Acoustics.Radiation.Field(
                body,
                frequency: Frequency.hertz(40),
                velocity: body.mesh.vertices.map { Velocity.amount($0.z - 0.4) }
            )
            return field.pressure.map { $0.underlying }
        }

        static func expect(
            _ found: [Complex.Number<Double>],
            near expected: [Complex.Number<Double>],
            within tolerance: Double
        ) {
            #expect(found.count == expected.count)
            for (a, b) in zip(found, expected) {
                let gap = (a - b).magnitude.squared.value.squareRoot()
                #expect(gap <= tolerance * b.magnitude.squared.value.squareRoot(), "found \(a), expected \(b)")
            }
        }

        static func lower(_ corners: [(x: Double, y: Double)]) -> Polygon<Point<3, Double>> {
            let points = corners.map { Point<3, Double>(x: $0.x, y: $0.y, z: 0) }
            return Polygon(points[0], points[1], points[2])
        }

        @Test
        func `A face below is found where the line to it meets a corner or an edge`() throws {
            let shapes: [[(x: Double, y: Double)]] = [
                [(0, 0), (1, 1), (1, -1)],
                [(1, 0), (0, 0), (1, 1)],
                [(1, 0), (1, -1), (0, 0)],
                [(1, -1), (-0.5, -0.5), (0.5, 0.5)],
            ]
            for corners in shapes {
                let x = corners.reduce(0) { $0 + $1.x } / 3
                let y = corners.reduce(0) { $0 + $1.y } / 3
                let inside = corners.map { (x: $0.x - 1e-7 * x, y: $0.y - 1e-7 * y) }
                let found = try Self.pressures([Self.upper, Self.lower(corners)])
                let expected = try Self.pressures([Self.upper, Self.lower(inside)])
                Self.expect(found, near: expected, within: 1e-5)
            }
        }

        @Test
        func `A face seen edge on does not close a body`() throws {
            func fin(leaning lean: Double) -> Polygon<Point<3, Double>> {
                Polygon(Point(x: -0.5, y: 0, z: 0), Point(x: 0.5, y: 0, z: 0), Point(x: -0.5, y: lean, z: 1))
            }
            let found = try Self.pressures([Self.upper, fin(leaning: 1e-14)])
            let expected = try Self.pressures([Self.upper, fin(leaning: 0)])
            Self.expect(found, near: expected, within: 1e-9)
        }

        @Test
        func `A sheet that faces the baffle is turned, and a free sheet stays as it is`() throws {
            let sheet = Mesh([
                Polygon(Point<3, Double>(x: 0, y: 0, z: 0), Point(x: 0, y: 1, z: 0), Point(x: 1, y: 0, z: 0))
            ])
            #expect(try Acoustics.Radiation.Body(sheet, mounting: .baffled).mesh == sheet.reversed)
            #expect(try Acoustics.Radiation.Body(sheet.reversed, mounting: .baffled).mesh == sheet.reversed)
            #expect(try Acoustics.Radiation.Body(sheet).mesh == sheet)
            #expect(try Acoustics.Radiation.Body(sheet).mounting == .free)
        }

        @Test
        func `A face without area fails`() throws {
            let line = Polygon(Point<3, Double>(x: 0, y: 0, z: 0), Point(x: 1, y: 0, z: 0), Point(x: 2, y: 0, z: 0))
            #expect(throws: Acoustics.Radiation.Error.face(1)) {
                try Acoustics.Radiation.Body(Mesh([Self.upper, line]))
            }
        }

        @Test
        func `Of sixteen faces every second one looks inward for a point, and of eight each one`() throws {
            let corners: [(x: Double, y: Double)] = [(0.5, -1), (-1, -1), (0.5, 0.5)]
            func pairs(_ count: Int) -> [Polygon<Point<3, Double>>] {
                (0..<count).flatMap { index in
                    [Self.upper, Self.lower(corners)].map { face in
                        face.map { Point<3, Double>(x: $0.x + 1e6 * Double(index), y: $0.y, z: $0.z) }
                    }
                }
            }
            let eight = try Self.pressures(pairs(8))
            let four = try Self.pressures(pairs(4))
            #expect(eight.count == 16)
            for pair in 0..<4 {
                Self.expect(Array(eight.dropFirst(4 * pair).prefix(2)), near: Array(four.dropFirst(2 * pair).prefix(2)), within: 1e-4)
            }
        }
    }
#endif

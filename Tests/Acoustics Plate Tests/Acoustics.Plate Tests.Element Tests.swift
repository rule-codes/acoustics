#if Plate
    import Standard_Library_Extensions_Test_Support
    import Testing

    @testable import Acoustics_Plate

    extension `Acoustics.Plate Tests` {
        @Suite struct Element {}
    }

    extension `Acoustics.Plate Tests`.Element {
        static let corners = [Point<2, Double>(x: 0, y: 0), Point(x: 0.03, y: 0.002), Point(x: 0.028, y: 0.02), Point(x: -0.003, y: 0.018)]

        static let area = 0.000554

        static func moved(_ matrix: [Double], by motion: [Double]) -> [Double] {
            (0..<12).map { row in (0..<12).reduce(0) { $0 + matrix[12 * row + $1] * motion[$1] } }
        }

        @Test(arguments: [0, 1, 3, 5, 8])
        func `Only four corners make an element`(count: Int) {
            let corners = Self.corners + Self.corners
            #expect(Acoustics.Plate.Element(Array(corners.prefix(count))) == nil)
            #expect(Acoustics.Plate.Element(Self.corners)?.corners == Self.corners)
        }

        @Test
        func `An element's determinant is its least stretch, a quarter of the area for a rectangle, negative when listed clockwise`() throws {
            let square = [Point<2, Double>(x: 1, y: 1), Point(x: 4, y: 1), Point(x: 4, y: 3), Point(x: 1, y: 3)]
            let flat = try #require(Acoustics.Plate.Element(square))
            #expect((flat.determinant - 1.5).magnitude < 1e-12)
            let turned = try #require(Acoustics.Plate.Element(square.reversed()))
            #expect((turned.determinant + 1.5).magnitude < 1e-12)
            let dented = try #require(Acoustics.Plate.Element([square[0], square[1], Point(x: 1.5, y: 1.5), square[3]]))
            #expect(dented.determinant < 0)
            let corners = [Point<2, Double>(x: 0, y: 0), Point(x: 1, y: 0), Point(x: 0.4, y: 0.4), Point(x: 0, y: 1)]
            let folded = try #require(Acoustics.Plate.Element(corners))
            #expect((folded.determinant + 0.05).magnitude < 1e-12, "only the corner itself is folded")
        }

        @Test
        func `An element at rest or moved as a stiff body is not strained, and its mass is that of its plate`() throws {
            let element = try #require(Acoustics.Plate.Element(Self.corners))
            let material = Acoustics.Plate.Material(.spruce.sitka, cut: .quarter)
            let (stiffness, mass) = element.matrices(thickness: Space.Physical.metres(0.03), material: material)
            let scale = stiffness.map(\.magnitude).max() ?? 0
            let lift = [[Double]](repeating: [1, 0, 0], count: 4).flatMap(\.self)
            let tiltX = Self.corners.flatMap { corner -> [Double] in [corner.x, -1, 0] }
            let tiltY = Self.corners.flatMap { corner -> [Double] in [corner.y, 0, -1] }
            for motion in [lift, tiltX, tiltY] {
                #expect(Self.moved(stiffness, by: motion).allSatisfy { $0.magnitude < 1e-9 * scale })
            }
            let twisted = Self.corners.flatMap { corner -> [Double] in [corner.x * corner.y, -corner.y, -corner.x] }
            #expect(Self.moved(stiffness, by: twisted).contains { $0.magnitude > 1e-6 * scale })
            let plate = material.density.underlying * 0.03 * Self.area
            #expect((Self.moved(mass, by: lift).reduce(0, +) / plate - 1).magnitude < 1e-9)
            let turning = zip(Self.moved(mass, by: tiltX), tiltX).reduce(0) { $0 + $1.0 * $1.1 }
            #expect(turning > 0)
            for row in 0..<12 {
                for column in 0..<12 {
                    #expect((stiffness[12 * row + column] - stiffness[12 * column + row]).magnitude < 1e-9 * scale)
                    #expect((mass[12 * row + column] - mass[12 * column + row]).magnitude < 1e-12 * plate)
                }
            }
        }

        @Test
        func `An element's moments are its area and its middle, and its overlaps add up to its area`() throws {
            let element = try #require(Acoustics.Plate.Element(Self.corners))
            let moments = element.moments
            #expect((moments.area / Self.area - 1).magnitude < 1e-9)
            #expect(((0..<4).reduce(0) { $0 + moments.weights[$1] } / moments.area - 1).magnitude < 1e-12)
            let overlap = element.overlap
            #expect(((0..<16).reduce(0) { $0 + overlap[$1] } / moments.area - 1).magnitude < 1e-12)
            let square = try #require(Acoustics.Plate.Element([Point(x: 1, y: 2), Point(x: 3, y: 2), Point(x: 3, y: 6), Point(x: 1, y: 6)]))
            #expect((square.moments.x / square.moments.area - 2).magnitude < 1e-12)
            #expect((square.moments.y / square.moments.area - 4).magnitude < 1e-12)
        }
    }

    extension `Acoustics.Plate Tests`.Element {
        static func plate(_ mesh: Mesh<Point<2, Double>>, thickness: Double = 0.003, edge: Acoustics.Plate.Edge = .free) -> Acoustics.Plate {
            Acoustics.Plate(
                mesh: mesh,
                thickness: Space.Physical.metres(thickness),
                material: `Acoustics.Plate Tests`.aluminium,
                edge: edge
            )
        }

        @Test(arguments: [Point<2, Double>(x: 0.1, y: 0.1), Point(x: 0.25, y: 0), Point(x: .nan, y: 1), Point(x: .infinity, y: 1)])
        func `A face that is dented, has no area or lies nowhere is refused`(corner: Point<2, Double>) throws {
            let mesh = try Mesh(
                vertices: [Point<2, Double>(x: 0, y: 0), Point(x: 1, y: 0), corner, Point(x: 0, y: 1)],
                faces: [Polygon(0, 1, 2, 3)]
            )
            #expect(throws: Acoustics.Plate.Error.face(0)) { try Acoustics.Plate.Modes(Self.plate(mesh), count: 1) }
        }

        @Test(arguments: Acoustics.Plate.Edge.allCases)
        func `A plate without faces has no modes`(edge: Acoustics.Plate.Edge) throws {
            let plate = Self.plate(.empty, edge: edge)
            #expect(try Acoustics.Plate.Modes(plate, count: 0).isEmpty)
            #expect(throws: Acoustics.Plate.Error.count) { try Acoustics.Plate.Modes(plate, count: 1) }
            let points = Self.plate(try Mesh(vertices: Self.corners, faces: []), edge: edge)
            #expect(throws: Acoustics.Plate.Error.self) { try Acoustics.Plate.Modes(points, count: 1) }
        }

        @Test
        func `A plate held at every vertex has no modes`() throws {
            let plate = Self.plate(`Acoustics.Plate Tests`.rectangle(0.1, 0.1, columns: 1, rows: 1), edge: .clamped)
            #expect(try Acoustics.Plate.Modes(plate, count: 0).isEmpty)
            #expect(throws: Acoustics.Plate.Error.count) { try Acoustics.Plate.Modes(plate, count: 1) }
        }

        @Test(arguments: [0, -0.003, .nan, .infinity, 1e-200, 1e200], Acoustics.Plate.Edge.allCases)
        func `A plate of an impossible thickness is refused by the solver`(thickness: Double, edge: Acoustics.Plate.Edge) {
            let plate = Self.plate(`Acoustics.Plate Tests`.rectangle(0.1, 0.1, columns: 3, rows: 3), thickness: thickness, edge: edge)
            #expect(throws: Acoustics.Plate.Error.self) { try Acoustics.Plate.Modes(plate, count: 2) }
        }

        @Test(arguments: [(-2_700, 70e9, 0.3), (.nan, 70e9, 0.3), (2_700, .nan, 0.3), (2_700, 0, 0.3), (2_700, 70e9, 1), (2_700, 70e9, -1)])
        func `A plate of an impossible material is refused by the solver`(density: Double, young: Double, poisson: Double) {
            var plate = Self.plate(`Acoustics.Plate Tests`.rectangle(0.1, 0.1, columns: 3, rows: 3), edge: .supported)
            plate.material = .isotropic(
                density: Density.amount(density),
                young: Modulus.Young.pascals(young),
                poisson: Strain.Ratio.amount(poisson)
            )
            #expect(throws: Acoustics.Plate.Error.self) { try Acoustics.Plate.Modes(plate, count: 2) }
        }

        @Test
        func `A place after the last mode stays there, and one before the first stays at the first`() throws {
            let modes = try Acoustics.Plate.Modes(`Acoustics.Plate Tests`.Laws.panel, count: 2)
            #expect(modes.index(after: modes.startIndex) == 1)
            #expect(modes.index(before: modes.endIndex) == 1)
            #expect(modes.index(before: modes.startIndex) == modes.startIndex)
            let last = Acoustics.Plate.Modes.Index(_unchecked: Ordinal(UInt.max))
            #expect(modes.index(after: last) == last)
        }

        @Test(.hang)
        func `Reading a mode past the last one stops the process`() async {
            await #expect(processExitsWith: .success) {
                let modes = try Acoustics.Plate.Modes(`Acoustics.Plate Tests`.Laws.panel, count: 2)
                _ = modes[1]
            }
            await #expect(processExitsWith: .failure) {
                let modes = try Acoustics.Plate.Modes(`Acoustics.Plate Tests`.Laws.panel, count: 2)
                _ = modes[2]
            }
        }
    }
#endif

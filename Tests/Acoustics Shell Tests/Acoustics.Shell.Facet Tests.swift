#if Shell
    import Acoustics_Shell
    import Numeric
    import Testing

    @Suite struct `Acoustics.Shell.Facet Tests` {}

    extension `Acoustics.Shell.Facet Tests` {
        typealias T = `Acoustics.Shell Tests`

        static func bar(
            from start: Point<3, Double>,
            to end: Point<3, Double>,
            side: Double = 1
        ) -> Acoustics.Shell.Bar {
            Acoustics.Shell.Bar(
                from: start,
                to: end,
                width: T.metres(0.005),
                height: T.metres(0.008),
                material: T.steel,
                side: Vector(x: 0, y: 0, z: side)
            )
        }

        static func moving(_ mesh: Mesh<Point<3, Double>>, free: Acoustics.Shell.Hold, bars: [Acoustics.Shell.Bar]) throws -> Double {
            let hold = Acoustics.Shell.Hold.clamped.subtracting(free)
            let shell = Acoustics.Shell(
                mesh: mesh,
                thickness: T.metres(0.003),
                material: T.steel,
                grain: Vector(x: 1, y: 0, z: 0),
                bars: bars,
                held: Dictionary(uniqueKeysWithValues: mesh.vertices.indices.map { ($0, hold) })
            )
            return try Acoustics.Shell.Modes(shell, count: 1)[.zero].mass.underlying
        }

        @Test(arguments: [Acoustics.Shell.Hold.x, .y, .z])
        func `A shell that moves as one weighs its plate and the part of its bars on it`(free: Acoustics.Shell.Hold) throws {
            let mesh = T.rectangle(0.2, 0.1, columns: 2, rows: 2)
            let plate = 7_850 * 0.003 * 0.2 * 0.1
            let perLength = 7_850 * 0.005 * 0.008
            let cases: [(start: (Double, Double), end: (Double, Double), length: Double)] = [
                ((0.02, 0.03), (0.15, 0.03), 0.13),
                ((0, 0.05), (0.2, 0.05), 0.2),
                ((0.02, 0.01), (0.14, 0.1), 0.15),
                ((0.15, 0.02), (0.3, 0.02), 0.05),
                ((-0.1, 0.02), (0.3, 0.02), 0.2),
                ((0, 0.2), (0.2, 0.2), 0),
                ((0.3, 0), (0.4, 0.1), 0),
                ((0.05, 0.05), (0.05, 0.05), 0),
            ]
            for (start, end, length) in cases {
                let rise = start == end ? 0.1 : 0
                let bar = Self.bar(from: Point(x: start.0, y: start.1, z: 0), to: Point(x: end.0, y: end.1, z: rise))
                let mass = try Self.moving(mesh, free: free, bars: [bar])
                #expect(abs(mass / (plate + perLength * length) - 1) < 1e-9, "\(start) \(end): \(mass)")
            }
        }

        @Test(arguments: [1.0, -1])
        func `A bar swings on the side of the shell it is glued to`(side: Double) throws {
            let rise = 0.03
            let mesh = T.grid(columns: 2, rows: 1) { i, j in
                Point(x: 0.1 * Double(i), y: 0.1 * Double(j), z: i == 0 ? 0 : rise)
            }
            func mass(bars: [Acoustics.Shell.Bar]) throws -> Double {
                let hinge = mesh.vertices.indices.filter { mesh.vertices[$0].x == 0 }
                let shell = Acoustics.Shell(
                    mesh: mesh,
                    thickness: T.metres(0.003),
                    material: T.steel,
                    grain: Vector(x: 1, y: 0, z: 0),
                    bars: bars,
                    held: Dictionary(uniqueKeysWithValues: hinge.map { ($0, Acoustics.Shell.Hold.pinned) })
                )
                return try Acoustics.Shell.Modes(shell, count: 1)[.zero].mass.underlying
            }
            let bar = Self.bar(from: Point(x: 0.12, y: 0.05, z: rise), to: Point(x: 0.18, y: 0.05, z: rise), side: side)
            let added = try mass(bars: [bar]) - mass(bars: [])
            let weight = 7_850 * 0.005 * 0.008 * 0.06
            let square = (0.12 * 0.12 + 0.12 * 0.18 + 0.18 * 0.18) / 3
            let height = rise + side * (0.003 + 0.008) / 2
            let expected = weight * (square + height * height) / (0.2 * 0.2 + rise * rise)
            #expect(abs(added / expected - 1) < 1e-5, "\(added) against \(expected)")
        }

        @Test
        func `A bar over skewed facets swings with the inertia of its own place`() throws {
            let mesh = T.grid(columns: 2, rows: 2) { i, j in
                let shift = i == 1 && j == 1 ? 0.02 : 0
                return Point(x: 0.1 * Double(i) + shift, y: 0.05 * Double(j) + shift / 2, z: 0)
            }
            func mass(bars: [Acoustics.Shell.Bar]) throws -> Double {
                let hinge = mesh.vertices.indices.filter { mesh.vertices[$0].x == 0 }
                let shell = Acoustics.Shell(
                    mesh: mesh,
                    thickness: T.metres(0.003),
                    material: T.steel,
                    grain: Vector(x: 1, y: 0, z: 0),
                    bars: bars,
                    held: Dictionary(uniqueKeysWithValues: hinge.map { ($0, Acoustics.Shell.Hold.pinned) })
                )
                return try Acoustics.Shell.Modes(shell, count: 1)[.zero].mass.underlying
            }
            let (start, end) = (Point<3, Double>(x: 0.02, y: 0.01, z: 0), Point<3, Double>(x: 0.17, y: 0.09, z: 0))
            let added = try mass(bars: [Self.bar(from: start, to: end)]) - mass(bars: [])
            let weight = 7_850 * 0.005 * 0.008 * (end.coordinates - start.coordinates).length
            let square = (start.x * start.x + start.x * end.x + end.x * end.x) / 3
            let above = (0.003 + 0.008) / 2
            let expected = weight * (square + above * above) / (0.2 * 0.2)
            #expect(abs(added / expected - 1) < 1e-5, "\(added) against \(expected)")
        }

        @Test
        func `A strip with a bar along its middle twists as Saint-Venant gives`() throws {
            let (l, w, h) = (0.4, 0.02, 0.002)
            let (b, t) = (0.005, 0.008)
            let mesh = T.rectangle(l, w, columns: 40, rows: 2)
            var held: [Int: Acoustics.Shell.Hold] = [:]
            for (index, p) in mesh.vertices.enumerated() {
                var hold: Acoustics.Shell.Hold = [.x, .y, .turn.z]
                if abs(p.y - w / 2) < 1e-12 { hold.formUnion(.z) }
                if p.x == 0 { hold.formUnion([.z, .turn.x]) }
                held[index] = hold
            }
            let shell = Acoustics.Shell(
                mesh: mesh,
                thickness: T.metres(h),
                material: T.steel,
                grain: Vector(x: 1, y: 0, z: 0),
                bars: [Self.bar(from: Point(x: 0, y: w / 2, z: 0), to: Point(x: l, y: w / 2, z: 0))],
                held: held
            )
            let found = try Acoustics.Shell.Modes(shell, count: 1)[.zero].frequency.underlying
            func saintVenant(_ long: Double, _ short: Double) -> Double {
                let sum = [1.0, 3, 5, 7, 9].reduce(0.0) { sum, n in
                    let x = Double.exp(-n * Double.pi * long / short)
                    return sum + (1 - x) / (1 + x) / (n * n * n * n * n)
                }
                let fifth = Double.pi * Double.pi * Double.pi * Double.pi * Double.pi
                return long * short * short * short * (1.0 / 3 - 64 * short / (fifth * long) * sum)
            }
            let shear = 210e9 / (2 * 1.3)
            let above = (h + t) / 2
            let inertia = 7_850 * (w * h * (w * w + h * h) / 12 + b * t * above * above)
            let expected = (shear * (saintVenant(w, h) + saintVenant(t, b)) / inertia).squareRoot() / (4 * l)
            #expect(abs(found / expected - 1) < 0.03, "\(found) against \(expected)")
        }

        @Test
        func `The largest motion of a mode is one long, and its largest part is positive`() throws {
            let mesh = T.grid(columns: 6, rows: 4) { i, j in
                let (x, y) = (0.4 * Double(i) / 6, 0.25 * Double(j) / 4)
                return Point(x: x, y: y, z: 0.5 * x * x + 0.3 * x * y)
            }
            let shell = Acoustics.Shell(
                mesh: mesh,
                thickness: T.metres(0.003),
                material: T.steel,
                grain: Vector(x: 1, y: 0, z: 0),
                held: [0: .clamped, 1: .pinned]
            )
            for mode in try Acoustics.Shell.Modes(shell, count: 8) {
                let parts = mode.shape.flatMap { [$0.x, $0.y, $0.z] }
                #expect(abs((mode.shape.map { $0.length }.max() ?? 0) - 1) < 1e-12)
                #expect((parts.max() ?? 0) >= -(parts.min() ?? 0))
            }
        }

        @Test
        func `A shell has a mode for each of its free motions and no more`() throws {
            let mesh = T.rectangle(0.2, 0.1, columns: 1, rows: 1)
            var shell = Acoustics.Shell(
                mesh: mesh,
                thickness: T.metres(0.003),
                material: T.steel,
                grain: Vector(x: 1, y: 0, z: 0),
                held: Dictionary(uniqueKeysWithValues: mesh.vertices.indices.map { ($0, .clamped) })
            )
            shell.held[3] = Acoustics.Shell.Hold.clamped.subtracting(.z)
            #expect(try Acoustics.Shell.Modes(shell, count: 1).count == 1)
            #expect(throws: Acoustics.Shell.Error.count) { try Acoustics.Shell.Modes(shell, count: 2) }
        }

        @Test
        func `A shell whose vertices may only turn stands still in its modes`() throws {
            let mesh = T.rectangle(0.2, 0.1, columns: 1, rows: 1)
            let shell = Acoustics.Shell(
                mesh: mesh,
                thickness: T.metres(0.003),
                material: T.steel,
                grain: Vector(x: 1, y: 0, z: 0),
                held: Dictionary(uniqueKeysWithValues: mesh.vertices.indices.map { ($0, .pinned) })
            )
            let mode = try Acoustics.Shell.Modes(shell, count: 1)[.zero]
            #expect(mode.shape.allSatisfy { $0 == .zero })
            #expect(mode.mass.underlying == 0)
            #expect(mode.frequency.underlying > 0)
        }

        @Test
        func `A face with a corner that points inwards is refused`() throws {
            let shell = Acoustics.Shell(
                mesh: try Mesh(
                    vertices: [
                        Point(x: 0, y: 0, z: 0), Point(x: 0.1, y: 0, z: 0), Point(x: 0.02, y: 0.02, z: 0), Point(x: 0, y: 0.1, z: 0),
                    ],
                    faces: [Polygon(vertices: [0, 1, 2, 3].map { Index<Point<3, Double>>(Ordinal(UInt($0))) })]
                ),
                thickness: T.metres(0.003),
                material: T.steel,
                grain: Vector(x: 1, y: 0, z: 0)
            )
            #expect(throws: Acoustics.Shell.Error.face(0)) { try Acoustics.Shell.Modes(shell, count: 1) }
        }

        @Test(arguments: [Vector<3, Double>(x: 0, y: 0, z: 1), .zero])
        func `A grain with no direction in the facet leaves a shell of steel as it is`(grain: Vector<3, Double>) throws {
            func modes(_ grain: Vector<3, Double>) throws -> [Double] {
                let mesh = T.rectangle(0.4, 0.25, columns: 4, rows: 3)
                let held = Dictionary(
                    uniqueKeysWithValues: T.rim(mesh, 0.4, 0.25).map { ($0, Acoustics.Shell.Hold.pinned) }
                )
                let shell = Acoustics.Shell(
                    mesh: mesh,
                    thickness: T.metres(0.003),
                    material: T.steel,
                    grain: grain,
                    held: held
                )
                return T.frequencies(try Acoustics.Shell.Modes(shell, count: 4))
            }
            for (a, b) in zip(try modes(grain), try modes(Vector(x: 0, y: 1, z: 0))) {
                #expect(abs(a / b - 1) < 1e-8, "\(a) \(b)")
            }
        }

        @Test
        func `A shell without mass has no modes`() throws {
            let shell = Acoustics.Shell(
                mesh: T.rectangle(0.2, 0.1, columns: 1, rows: 1),
                thickness: T.metres(0.003),
                material: T.isotropic(density: 0, young: 210e9, poisson: 0.3),
                grain: Vector(x: 1, y: 0, z: 0)
            )
            #expect(throws: Acoustics.Shell.Error.self) { try Acoustics.Shell.Modes(shell, count: 1) }
        }
    }
#endif

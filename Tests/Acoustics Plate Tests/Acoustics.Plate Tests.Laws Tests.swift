#if Plate
    import Testing

    @testable import Acoustics_Plate

    extension `Acoustics.Plate Tests` {
        @Suite struct Laws {}
    }

    extension `Acoustics.Plate Tests`.Laws {
        static let panel = Acoustics.Plate(
            mesh: `Acoustics.Plate Tests`.rectangle(0.4, 0.25, columns: 16, rows: 10),
            thickness: Space.Physical.metres(0.003),
            material: Acoustics.Plate.Material(.spruce.sitka, cut: .quarter),
            edge: .clamped
        )

        @Test
        func `Modes are ascending, their shapes peak at one, held vertices do not move, and the mass is positive`() throws {
            let modes = try Acoustics.Plate.Modes(Self.panel, count: 8)
            #expect(modes.count == 8)
            #expect(Array(modes.reversed()) == modes.elements.reversed())
            for (lower, higher) in zip(modes, modes.dropFirst()) {
                #expect(lower.frequency.underlying <= higher.frequency.underlying)
            }
            for mode in modes {
                #expect(mode.shape.max() == 1)
                #expect(mode.shape.min()! >= -1)
                #expect(mode.mass.underlying > 0)
                for (point, value) in zip(Self.panel.mesh.vertices, mode.shape)
                where point.x == 0 || point.y == 0 || point.x == 0.4 || point.y == 0.25 {
                    #expect(value == 0)
                }
            }
        }

        @Test
        func `The modes are a value: computed twice they are equal`() throws {
            #expect(try Acoustics.Plate.Modes(Self.panel, count: 4) == Acoustics.Plate.Modes(Self.panel, count: 4))
        }

        @Test
        func `A plate scaled by two in every length rings at half the frequency`() throws {
            let doubled = Acoustics.Plate(
                mesh: `Acoustics.Plate Tests`.rectangle(0.8, 0.5, columns: 16, rows: 10),
                thickness: Space.Physical.metres(0.006),
                material: Self.panel.material,
                edge: .clamped
            )
            let small = try Acoustics.Plate.Modes(Self.panel, count: 4)
            let large = try Acoustics.Plate.Modes(doubled, count: 4)
            for (s, l) in zip(small, large) {
                #expect(abs(2 * l.frequency.underlying - s.frequency.underlying) < 1e-9 * s.frequency.underlying)
                #expect(abs(l.mass.underlying - 8 * s.mass.underlying) < 1e-9 * l.mass.underlying)
            }
        }

        @Test
        func `A material given face by face acts where it is given and nowhere else`() throws {
            let walnut = Acoustics.Plate.Material(.blackWalnut, cut: .quarter)
            let faces = Self.panel.mesh.faces.indices
            var everywhere = Self.panel
            everywhere.materials = Dictionary(uniqueKeysWithValues: faces.map { ($0, walnut) })
            var uniform = Self.panel
            uniform.material = walnut
            #expect(
                try Acoustics.Plate.Modes(everywhere, count: 4).map(\.frequency)
                    == Acoustics.Plate.Modes(uniform, count: 4).map(\.frequency)
            )
            var stiff = Self.panel.material
            stiff.young.y = Modulus.Young.amount(10 * stiff.young.y.underlying)
            var banded = Self.panel
            for (index, face) in Self.panel.mesh.faces.enumerated() {
                let x = face.vertices.map { Self.panel.mesh.vertices[Int(bitPattern: $0)].x }.reduce(0, +) / 4
                if abs(x - 0.2) < 0.02 { banded.materials[index] = stiff }
            }
            let plain = try Acoustics.Plate.Modes(Self.panel, count: 4)
            let barred = try Acoustics.Plate.Modes(banded, count: 4)
            for (p, b) in zip(plain, barred) { #expect(b.frequency.underlying > p.frequency.underlying) }
            var stray = Self.panel
            stray.materials = [faces.count: walnut]
            #expect(throws: Acoustics.Plate.Error.face(faces.count)) { try Acoustics.Plate.Modes(stray, count: 1) }
        }

        @Test
        func `Faces listed clockwise give the same modes as counterclockwise`() throws {
            let reversed = Acoustics.Plate(
                mesh: Self.panel.mesh.reversed,
                thickness: Self.panel.thickness,
                material: Self.panel.material,
                edge: Self.panel.edge
            )
            let a = try Acoustics.Plate.Modes(Self.panel, count: 3)
            let b = try Acoustics.Plate.Modes(reversed, count: 3)
            for (x, y) in zip(a, b) {
                #expect(abs(x.frequency.underlying - y.frequency.underlying) < 1e-9 * x.frequency.underlying)
            }
        }

        @Test(arguments: Acoustics.Plate.Edge.allCases)
        func `Every other face listed clockwise, a plate keeps its modes`(edge: Acoustics.Plate.Edge) throws {
            var plate = Self.panel
            plate.edge = edge
            let listed = try Acoustics.Plate.Modes(plate, count: 6)
            plate.mesh = try Mesh(
                vertices: plate.mesh.vertices,
                faces: plate.mesh.faces.enumerated().map { $0 % 2 == 0 ? $1 : $1.reversed }
            )
            let mixed = try Acoustics.Plate.Modes(plate, count: 6)
            let highest = listed.map(\.frequency.underlying).max() ?? 0
            for (one, other) in zip(listed, mixed) {
                #expect(abs(one.frequency.underlying - other.frequency.underlying) < 1e-6 * highest)
            }
        }

        @Test(arguments: [20.0, 30, 44, 60, 90])
        func `However sharp, a corner of a supported plate cannot turn`(degrees: Double) throws {
            let angle = degrees * .pi / 180
            let mesh = Mesh(columns: 6, rows: 6) { column, row in
                let (along, up) = (Double(Int(bitPattern: column)) / 20, Double(Int(bitPattern: row)) / 20)
                return Point<2, Double>(x: along + up * Double.cos(angle), y: up * Double.sin(angle))
            }
            var plate = Self.panel
            plate.mesh = mesh
            plate.edge = .supported
            let modes = try Acoustics.Plate.Modes(plate, count: 3).elements
            plate.exceptions = [0: .clamped, 48: .clamped]
            #expect(try Acoustics.Plate.Modes(plate, count: 3).elements == modes)
        }

        @Test
        func `Two supported plates that touch at one corner ring as each alone`() throws {
            let square = [Point<2, Double>(x: 0, y: 0), Point(x: 0.1, y: 0), Point(x: 0.2, y: 0)]
            let points = [0, 0.1, 0.2].flatMap { up in square.map { Point<2, Double>(x: $0.x, y: up) } }
            let more = [0.2, 0.3, 0.4].flatMap { up in square.map { Point<2, Double>(x: $0.x + 0.2, y: up) } }
            let one: [Polygon<Index<Point<2, Double>>>] = [Polygon(0, 1, 4, 3), Polygon(1, 2, 5, 4), Polygon(3, 4, 7, 6), Polygon(4, 5, 8, 7)]
            let two: [Polygon<Index<Point<2, Double>>>] = [
                Polygon(8, 9, 12, 11), Polygon(9, 10, 13, 12), Polygon(11, 12, 15, 14), Polygon(12, 13, 16, 15),
            ]
            var plate = Self.panel
            plate.material = `Acoustics.Plate Tests`.aluminium
            plate.edge = .supported
            plate.mesh = try Mesh(vertices: points, faces: one)
            let alone = try Acoustics.Plate.Modes(plate, count: 1)[0].frequency.underlying
            plate.mesh = try Mesh(vertices: points + more.dropFirst(), faces: one + two)
            for frequency in `Acoustics.Plate Tests`.frequencies(try Acoustics.Plate.Modes(plate, count: 2)) {
                #expect(abs(frequency / alone - 1) < 1e-6)
            }
        }

        @Test
        func `A mode that only tilts, pinned at every vertex, moves no mass and makes no sound`() throws {
            var plate = Self.panel
            plate.mesh = `Acoustics.Plate Tests`.rectangle(0.1, 0.1, columns: 1, rows: 1)
            plate.edge = .pinned
            for mode in try Acoustics.Plate.Modes(plate, count: 2) {
                #expect(mode.frequency.underlying > 0)
                #expect(mode.shape == [0, 0, 0, 0])
                #expect(mode.mass == .zero)
                #expect(mode.area == .zero)
                #expect(mode.efficiency == 0)
            }
        }

        @Test
        func `Clamping, then supporting, then pinning, then freeing the edge lowers every frequency`() throws {
            var previous: [Double]? = nil
            for edge in [Acoustics.Plate.Edge.clamped, .supported, .pinned, .free] {
                var plate = Self.panel
                plate.edge = edge
                let found = `Acoustics.Plate Tests`.frequencies(try Acoustics.Plate.Modes(plate, count: 4))
                if let previous {
                    for (p, f) in zip(previous, found) { #expect(f <= p * (1 + 1e-9)) }
                }
                previous = found
            }
        }

        @Test
        func `Asking for more modes than the plate has fails`() {
            let tiny = Acoustics.Plate(
                mesh: `Acoustics.Plate Tests`.rectangle(0.1, 0.1, columns: 1, rows: 1),
                thickness: Space.Physical.metres(0.001),
                material: `Acoustics.Plate Tests`.aluminium,
                edge: .free
            )
            #expect(throws: Acoustics.Plate.Error.count) { try Acoustics.Plate.Modes(tiny, count: 13) }
        }

        @Test
        func `A triangle is refused`() throws {
            let mesh = try Mesh(
                vertices: [Point<2, Double>(x: 0, y: 0), Point(x: 1, y: 0), Point(x: 0, y: 1)],
                faces: [Polygon(0, 1, 2)]
            )
            let plate = Acoustics.Plate(
                mesh: mesh,
                thickness: Space.Physical.metres(0.001),
                material: `Acoustics.Plate Tests`.aluminium,
                edge: .free
            )
            #expect(throws: Acoustics.Plate.Error.face(0)) { try Acoustics.Plate.Modes(plate, count: 1) }
        }
    }

    extension `Acoustics.Plate Tests` {
        @Suite struct Wood {}
    }

    extension `Acoustics.Plate Tests`.Wood {
        @Test
        func
            `Sitka spruce: E_L is Table 5–3a's 10,800 MPa raised 10%, the rest Table 5–1's ratios, density from G₁₂ = 0.40`()
        {
            let wood = Acoustics.Plate.Material.Wood.spruce.sitka
            let e = 11_880e6
            #expect(abs(wood.young.longitudinal.underlying - e) < 1)
            #expect(abs(wood.young.radial.underlying - 0.078 * e) < 1)
            #expect(abs(wood.young.tangential.underlying - 0.043 * e) < 1)
            #expect(abs(wood.shear.longitudinal.radial.underlying - 0.064 * e) < 1)
            #expect(abs(wood.shear.longitudinal.tangential.underlying - 0.061 * e) < 1)
            #expect(abs(wood.shear.radial.tangential.underlying - 0.003 * e) < 1)
            #expect(wood.poisson.radial.underlying == 0.372)
            #expect(wood.poisson.tangential.underlying == 0.467)
            #expect(abs(wood.density.underlying - 448) < 1e-9)
        }

        @Test
        func `Coast Douglas-fir: E_L is Table 5–3a's 13,400 MPa raised 10%, the rest Table 5–1's ratios, density from G₁₂ = 0.48`() {
            let wood = Acoustics.Plate.Material.Wood.douglasFir
            let e = 14_740e6
            #expect(abs(wood.young.longitudinal.underlying - e) < 1)
            #expect(abs(wood.young.radial.underlying - 0.068 * e) < 1)
            #expect(abs(wood.young.tangential.underlying - 0.050 * e) < 1)
            #expect(abs(wood.shear.longitudinal.radial.underlying - 0.064 * e) < 1)
            #expect(abs(wood.shear.longitudinal.tangential.underlying - 0.078 * e) < 1)
            #expect(abs(wood.shear.radial.tangential.underlying - 0.007 * e) < 1)
            #expect(wood.poisson.radial.underlying == 0.292)
            #expect(wood.poisson.tangential.underlying == 0.449)
            #expect(abs(wood.density.underlying - 537.6) < 1e-9)
        }

        @Test
        func `Quartersawn puts the radial axis across the plate, flatsawn the tangential`() {
            let wood = Acoustics.Plate.Material.Wood.spruce.engelmann
            let quarter = Acoustics.Plate.Material(wood, cut: .quarter)
            let flat = Acoustics.Plate.Material(wood, cut: .flat)
            #expect(quarter.young.y == wood.young.radial)
            #expect(flat.young.y == wood.young.tangential)
            #expect(quarter.shear.xy == wood.shear.longitudinal.radial)
            #expect(flat.shear.xy == wood.shear.longitudinal.tangential)
            #expect(quarter.shear.yz == wood.shear.radial.tangential)
            #expect(flat.shear.yz == wood.shear.radial.tangential)
            #expect(quarter.poisson == wood.poisson.radial)
            #expect(flat.poisson == wood.poisson.tangential)
        }
    }
#endif

#if Shell
    import Acoustics_Shell
    import Standard_Library_Extensions_Test_Support
    import Testing

    extension `Acoustics.Shell Tests` {
        @Suite struct Laws {}
    }

    extension `Acoustics.Shell Tests`.Laws {
        typealias T = `Acoustics.Shell Tests`

        static func panel(columns: Int = 16, rows: Int = 10) -> (mesh: Mesh<Point<3, Double>>, rim: [Int]) {
            let mesh = T.rectangle(0.4, 0.25, columns: columns, rows: rows)
            return (mesh, T.rim(mesh, 0.4, 0.25))
        }

        static let spruce = Acoustics.Plate.Material(.spruce.sitka, cut: .quarter)

        @Test
        func `A flat shell bends as the plate does`() throws {
            let (mesh, rim) = Self.panel()
            let shell = Acoustics.Shell(
                mesh: mesh,
                thickness: T.metres(0.003),
                material: Self.spruce,
                grain: Vector(x: 1, y: 0, z: 0),
                held: Dictionary(uniqueKeysWithValues: rim.map { ($0, Acoustics.Shell.Hold.clamped) })
            )
            let flat = try Mesh<Point<2, Double>>(
                vertices: mesh.vertices.map { Point(x: $0.x, y: $0.y) },
                faces: mesh.faces.map { face in
                    try Polygon(vertices: face.vertices.map { Index(Ordinal(UInt(Int(bitPattern: $0)))) })
                }
            )
            let plate = Acoustics.Plate(mesh: flat, thickness: T.metres(0.003), material: Self.spruce, edge: .clamped)
            let shellModes = try Acoustics.Shell.Modes(shell, count: 6)
            let plateModes = try Acoustics.Plate.Modes(plate, count: 6)
            #expect(Array(shellModes.reversed()) == shellModes.elements.reversed())
            for (s, p) in zip(shellModes, plateModes) {
                #expect(abs(s.frequency.underlying / p.frequency.underlying - 1) < 1e-6)
                #expect(abs(s.mass.underlying / p.mass.underlying - 1) < 1e-6)
                for (motion, w) in zip(s.shape, p.shape) {
                    #expect(abs(abs(motion.z) - abs(w)) < 1e-6)
                    #expect(abs(motion.x) + abs(motion.y) < 1e-9)
                }
            }
        }

        @Test
        func `A shell held nowhere has six rigid motions first`() throws {
            let (mesh, _) = Self.panel(columns: 8, rows: 5)
            let bent = try Mesh(
                vertices: mesh.vertices.map { p in Point(x: p.x, y: p.y, z: 0.3 * (p.x - 0.2) * (p.x - 0.2)) },
                faces: mesh.faces
            )
            let shell = Acoustics.Shell(
                mesh: bent,
                thickness: T.metres(0.003),
                material: Self.spruce,
                grain: Vector(x: 1, y: 0, z: 0)
            )
            let modes = try Acoustics.Shell.Modes(shell, count: 8)
            let f = T.frequencies(modes)
            for value in f.prefix(6) { #expect(value < 1e-3 * f[6], "\(f)") }
            #expect(f[6] > 1)
            for mode in modes.prefix(6) {
                for (vertex, motion) in zip(bent.vertices, mode.shape).dropFirst() {
                    let arm = vertex.coordinates - bent.vertices[0].coordinates
                    #expect(abs(arm.dot(motion - mode.shape[0])) < 1e-6 * arm.length, "an edge keeps its length")
                }
            }
        }

        @Test
        func `A shell turned in space rings as before`() throws {
            let (mesh, _) = Self.panel(columns: 8, rows: 5)
            func curved(_ p: Point<3, Double>) -> Vector<3, Double> {
                Vector(x: p.x, y: p.y, z: 0.5 * (p.y - 0.125) * (p.y - 0.125))
            }
            let axis = Vector<3, Double>(x: 1.0 / 3, y: 2.0 / 3, z: 2.0 / 3)
            let (c, s) = (0.766044443118978, 0.6427876096865393)
            func turn(_ v: Vector<3, Double>) -> Vector<3, Double> {
                v.scaled(by: c) + axis.cross(v).scaled(by: s) + axis.scaled(by: axis.dot(v) * (1 - c))
            }
            func shell(_ place: (Vector<3, Double>) -> Vector<3, Double>) throws -> Acoustics.Shell {
                let moved = try Mesh(
                    vertices: mesh.vertices.map { Point(coordinates: place(curved($0))) },
                    faces: mesh.faces
                )
                let corners = [0, 8, mesh.vertices.endIndex - 9, mesh.vertices.endIndex - 1]
                return Acoustics.Shell(
                    mesh: moved,
                    thickness: T.metres(0.003),
                    material: Self.spruce,
                    grain: place(Vector(x: 1, y: 0, z: 0)),
                    bars: [
                        Acoustics.Shell.Bar(
                            from: Point(coordinates: place(curved(Point(x: 0.17, y: 0, z: 0)))),
                            to: Point(coordinates: place(curved(Point(x: 0.17, y: 0.25, z: 0)))),
                            width: T.metres(0.005),
                            height: T.metres(0.008),
                            material: Self.spruce,
                            side: place(Vector(x: 0, y: 0, z: -1))
                        )
                    ],
                    held: Dictionary(uniqueKeysWithValues: corners.map { ($0, Acoustics.Shell.Hold.pinned) })
                )
            }
            let still = T.frequencies(try Acoustics.Shell.Modes(try shell { $0 }, count: 6))
            let turned = T.frequencies(try Acoustics.Shell.Modes(try shell(turn), count: 6))
            for (a, b) in zip(still, turned) { #expect(abs(a / b - 1) < 1e-8, "\(a) \(b)") }
        }

        @Test
        func `A shell scaled in every length rings at the scale's inverse`() throws {
            let (mesh, rim) = Self.panel(columns: 8, rows: 5)
            func shell(_ scale: Double) throws -> Acoustics.Shell {
                let curved = try Mesh(
                    vertices: mesh.vertices.map { p in
                        Point(x: scale * p.x, y: scale * p.y, z: scale * 0.4 * (p.x - 0.2) * (p.x - 0.2))
                    },
                    faces: mesh.faces
                )
                return Acoustics.Shell(
                    mesh: curved,
                    thickness: T.metres(0.003 * scale),
                    material: Self.spruce,
                    grain: Vector(x: 1, y: 0, z: 0),
                    held: Dictionary(uniqueKeysWithValues: rim.map { ($0, Acoustics.Shell.Hold.pinned) })
                )
            }
            let one = try Acoustics.Shell.Modes(try shell(1), count: 4)
            let two = try Acoustics.Shell.Modes(try shell(2), count: 4)
            for (a, b) in zip(one, two) {
                #expect(abs(b.frequency.underlying * 2 / a.frequency.underlying - 1) < 1e-8)
                #expect(abs(b.mass.underlying / (8 * a.mass.underlying) - 1) < 1e-8)
            }
        }

        @Test
        func `Bad input is refused`() throws {
            let (mesh, _) = Self.panel(columns: 2, rows: 2)
            let shell = Acoustics.Shell(
                mesh: mesh,
                thickness: T.metres(0.003),
                material: Self.spruce,
                grain: Vector(x: 1, y: 0, z: 0)
            )
            var stray = shell
            stray.materials = [9: Self.spruce]
            #expect(throws: Acoustics.Shell.Error.face(9)) { try Acoustics.Shell.Modes(stray, count: 1) }
            var held = shell
            held.held = [99: .clamped]
            #expect(throws: Acoustics.Shell.Error.vertex(99)) { try Acoustics.Shell.Modes(held, count: 1) }
            var bar = shell
            bar.bars = [
                Acoustics.Shell.Bar(
                    from: Point(x: 0.1, y: 0, z: 0),
                    to: Point(x: 0.1, y: 0, z: 0),
                    width: T.metres(0.005),
                    height: T.metres(0.008),
                    material: Self.spruce,
                    side: Vector(x: 0, y: 0, z: 1)
                )
            ]
            #expect(throws: Acoustics.Shell.Error.bar(0)) { try Acoustics.Shell.Modes(bar, count: 1) }
            #expect(throws: Acoustics.Shell.Error.count) { try Acoustics.Shell.Modes(shell, count: 1_000) }
        }

        static func square(_ corners: [Int] = [0, 1, 2, 3], unused: Int = 0) throws -> Acoustics.Shell {
            let vertices: [Point<3, Double>] =
                [Point(x: 0, y: 0, z: 0), Point(x: 0.1, y: 0, z: 0), Point(x: 0.1, y: 0.1, z: 0), Point(x: 0, y: 0.1, z: 0)]
                + Array(repeating: Point(x: 1, y: 1, z: 1), count: unused)
            let face = try Polygon(vertices: corners.map { Index<Point<3, Double>>(Ordinal(UInt($0))) })
            return Acoustics.Shell(
                mesh: try Mesh(vertices: vertices, faces: [face]),
                thickness: T.metres(0.003),
                material: T.steel,
                grain: Vector(x: 1, y: 0, z: 0)
            )
        }

        @Test
        func `A face that is no quadrilateral with an area is refused`() throws {
            for corners in [[0, 1, 2], [0, 1, 2, 3, 0], [0, 1, 0, 1], [0, 2, 1, 3]] {
                let shell = try Self.square(corners)
                #expect(throws: Acoustics.Shell.Error.face(0)) { try Acoustics.Shell.Modes(shell, count: 1) }
            }
        }

        @Test
        func `A thickness or a bar that is none is refused by its number`() throws {
            var thick = try Self.square()
            thick.thicknesses = [1: T.metres(0.003)]
            #expect(throws: Acoustics.Shell.Error.face(1)) { try Acoustics.Shell.Modes(thick, count: 1) }
            let good = Acoustics.Shell.Bar(
                from: Point(x: 0, y: 0.05, z: 0),
                to: Point(x: 0.1, y: 0.05, z: 0),
                width: T.metres(0.005),
                height: T.metres(0.008),
                material: T.steel,
                side: Vector(x: 0, y: 0, z: 1)
            )
            var flat = good
            flat.width = T.metres(0)
            var low = good
            low.height = T.metres(0)
            var sideless = good
            sideless.side = .zero
            for bad in [flat, low, sideless] {
                var shell = try Self.square()
                shell.bars = [good, bad]
                #expect(throws: Acoustics.Shell.Error.bar(1)) { try Acoustics.Shell.Modes(shell, count: 1) }
            }
        }

        @Test
        func `A vertex of no face stands still and changes nothing`() throws {
            func modes(unused: Int) throws -> Acoustics.Shell.Modes {
                var shell = try Self.square(unused: unused)
                shell.held = [0: .clamped]
                return try Acoustics.Shell.Modes(shell, count: 3)
            }
            let alone = try modes(unused: 0)
            let beside = try modes(unused: 2)
            #expect(T.frequencies(alone) == T.frequencies(beside))
            for (a, b) in zip(alone, beside) { #expect(a.shape + [.zero, .zero] == b.shape) }
        }

        @Test
        func `A thickness and a material given for each face replace the shell's own`() throws {
            let (mesh, rim) = Self.panel(columns: 4, rows: 3)
            let held = Dictionary(uniqueKeysWithValues: rim.map { ($0, Acoustics.Shell.Hold.pinned) })
            let grain = Vector<3, Double>(x: 1, y: 0, z: 0)
            let whole = Acoustics.Shell(
                mesh: mesh,
                thickness: T.metres(0.003),
                material: T.steel,
                grain: grain,
                held: held
            )
            let each = Acoustics.Shell(
                mesh: mesh,
                thickness: T.metres(0.001),
                material: Self.spruce,
                grain: grain,
                thicknesses: Dictionary(uniqueKeysWithValues: mesh.faces.indices.map { ($0, T.metres(0.003)) }),
                materials: Dictionary(uniqueKeysWithValues: mesh.faces.indices.map { ($0, T.steel) }),
                held: held
            )
            #expect(try Acoustics.Shell.Modes(whole, count: 4).elements == Acoustics.Shell.Modes(each, count: 4).elements)
        }

        @Test
        func `The modes are read by position from the first to the last`() throws {
            let modes = try Acoustics.Shell.Modes(try Self.square(), count: 3)
            #expect(modes.count == 3)
            #expect(modes.indices.map { modes[$0] } == modes.elements)
            #expect(modes.index(before: modes.endIndex) == modes.index(modes.startIndex, offsetBy: 2))
            let last = Acoustics.Shell.Modes.Index(Ordinal(.max))
            #expect(modes.index(after: last) == last)
        }

        @Test(.hang)
        func `A read past the last mode stops the program`() async {
            await #expect(processExitsWith: .failure) {
                do {
                    let modes = try Acoustics.Shell.Modes(try Self.square(), count: 3)
                    _ = modes[modes.endIndex]
                } catch {}
            }
        }
    }
#endif

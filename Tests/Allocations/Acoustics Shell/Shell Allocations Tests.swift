#if (os(macOS) || os(Linux)) && !DEBUG
    import Acoustics_Shell
    import Benchmark
    import Testing

    extension Allocations {
        static let shellMesh: Mesh<Point<3, Double>> = Mesh(
            columns: Cardinal(UInt(3)),
            rows: Cardinal(UInt(3)),
            seams: (.open, .open)
        ) { column, row in
            Point<3, Double>(
                x: 0.3 * Double(Int(bitPattern: column)) / 3,
                y: 0.2 * Double(Int(bitPattern: row)) / 3,
                z: 0
            )
        }
        static let shellRim: [Int] = shellMesh.vertices.indices.filter { index in
            let p = shellMesh.vertices[index]
            return abs(p.x) < 1e-12 || abs(p.y) < 1e-12 || abs(p.x - 0.3) < 1e-12 || abs(p.y - 0.2) < 1e-12
        }
        static let shellSteel = Acoustics.Plate.Material.isotropic(
            density: Density.amount(7_850.0),
            young: Modulus.Young.pascals(210e9),
            poisson: Strain.Ratio.amount(0.3)
        )
        static let shellThickness = Space.Physical.metres(0.002)
        static let shellGrain = Vector<3, Double>(x: 1, y: 0, z: 0)
        static let shellBarStart = Point<3, Double>(x: 0.15, y: 0, z: 0)
        static let shellBarEnd = Point<3, Double>(x: 0.15, y: 0.2, z: 0)
        static let shellBarSide = Vector<3, Double>(x: 0, y: 0, z: -1)
        static let shellHeld: [Int: Acoustics.Shell.Hold] = Dictionary(
            uniqueKeysWithValues: shellRim.map { ($0, Acoustics.Shell.Hold.pinned) }
        )
        static let shellShell = Acoustics.Shell(
            mesh: shellMesh,
            thickness: shellThickness,
            material: shellSteel,
            grain: shellGrain,
            held: shellHeld
        )
        static let shellModes: Acoustics.Shell.Modes = {
            do throws(Acoustics.Shell.Error) {
                return try Acoustics.Shell.Modes(shellShell, count: 2)
            } catch {
                preconditionFailure("\(error)")
            }
        }()
        static let shellMode: Acoustics.Shell.Mode = shellModes.elements[0]
        static let shellTurn = Acoustics.Shell.Hold.Turn()

        @Test
        func `Acoustics.Shell.Bar.init(from:to:width:height:material:side:) across a panel`() {
            Self.record("Acoustics.Shell.Bar.init(from:to:width:height:material:side:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Shell.Bar(
                        from: Self.shellBarStart,
                        to: Self.shellBarEnd,
                        width: Space.Physical.metres(0.005),
                        height: Space.Physical.metres(0.008),
                        material: Self.shellSteel,
                        side: Self.shellBarSide
                    )
                )
            }
        }

        @Test
        func `Acoustics.Shell.Hold.Turn.init() makes a turn`() {
            Self.record("Acoustics.Shell.Hold.Turn.init()", expected: 0) {
                Benchmark.consume(Acoustics.Shell.Hold.Turn())
            }
        }

        @Test
        func `Acoustics.Shell.Hold.Turn.x holds a turn about x`() {
            Self.record("Acoustics.Shell.Hold.Turn.x", expected: 0) {
                Benchmark.consume(Self.shellTurn.x)
            }
        }

        @Test
        func `Acoustics.Shell.Hold.Turn.y holds a turn about y`() {
            Self.record("Acoustics.Shell.Hold.Turn.y", expected: 0) {
                Benchmark.consume(Self.shellTurn.y)
            }
        }

        @Test
        func `Acoustics.Shell.Hold.Turn.z holds a turn about z`() {
            Self.record("Acoustics.Shell.Hold.Turn.z", expected: 0) {
                Benchmark.consume(Self.shellTurn.z)
            }
        }

        @Test
        func `Acoustics.Shell.Hold.init(rawValue:) from bits`() {
            Self.record("Acoustics.Shell.Hold.init(rawValue:)", expected: 0) {
                Benchmark.consume(Acoustics.Shell.Hold(rawValue: 7))
            }
        }

        @Test
        func `Acoustics.Shell.Hold.turn gives the turns`() {
            Self.record("Acoustics.Shell.Hold.turn", expected: 0) {
                Benchmark.consume(Acoustics.Shell.Hold.turn)
            }
        }

        @Test
        func `Acoustics.Shell.Mode.init(frequency:shape:mass:) from a solved mode`() {
            Self.record("Acoustics.Shell.Mode.init(frequency:shape:mass:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Shell.Mode(
                        frequency: Self.shellMode.frequency,
                        shape: Self.shellMode.shape,
                        mass: Self.shellMode.mass
                    )
                )
            }
        }

        @Test
        func `Acoustics.Shell.Modes.count of two modes`() {
            Self.record("Acoustics.Shell.Modes.count", expected: 0) {
                Benchmark.consume(Self.shellModes.count)
            }
        }

        @Test
        func `Acoustics.Shell.Modes.endIndex of two modes`() {
            Self.record("Acoustics.Shell.Modes.endIndex", expected: 0) {
                Benchmark.consume(Self.shellModes.endIndex)
            }
        }

        @Test
        func `Acoustics.Shell.Modes.index(after:) the start`() {
            Self.record("Acoustics.Shell.Modes.index(after:)", expected: 0) {
                Benchmark.consume(Self.shellModes.index(after: Self.shellModes.startIndex))
            }
        }

        @Test
        func `Acoustics.Shell.Modes.index(before:) the end`() {
            Self.record("Acoustics.Shell.Modes.index(before:)", expected: 0) {
                Benchmark.consume(Self.shellModes.index(before: Self.shellModes.endIndex))
            }
        }

        @Test
        func `Acoustics.Shell.Modes.init(_:count:) solves a small pinned shell`() {
            Self.record("Acoustics.Shell.Modes.init(_:count:)", expected: 1865) {
                do {
                    Benchmark.consume(try Acoustics.Shell.Modes(Self.shellShell, count: 2))
                } catch {}
            }
        }

        @Test
        func `Acoustics.Shell.Modes.startIndex of two modes`() {
            Self.record("Acoustics.Shell.Modes.startIndex", expected: 0) {
                Benchmark.consume(Self.shellModes.startIndex)
            }
        }

        @Test
        func `Acoustics.Shell.Modes.subscript(_:) at the start`() {
            Self.record("Acoustics.Shell.Modes.subscript(_:)", expected: 0) {
                Benchmark.consume(Self.shellModes[Self.shellModes.startIndex])
            }
        }

        @Test
        func `Acoustics.Shell.init(mesh:thickness:material:grain:thicknesses:materials:bars:held:) from a mesh`() {
            Self.record("Acoustics.Shell.init(mesh:thickness:material:grain:thicknesses:materials:bars:held:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Shell(
                        mesh: Self.shellMesh,
                        thickness: Self.shellThickness,
                        material: Self.shellSteel,
                        grain: Self.shellGrain,
                        thicknesses: [:],
                        materials: [:],
                        bars: [],
                        held: Self.shellHeld
                    )
                )
            }
        }

        @Test
        func `Acoustics.Shell.normals of a flat panel`() {
            Self.record("Acoustics.Shell.normals", expected: 24) {
                Benchmark.consume(Self.shellShell.normals)
            }
        }
    }
#endif

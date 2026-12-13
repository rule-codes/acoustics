#if (os(macOS) || os(Linux)) && !DEBUG
    import Acoustics_Cavity
    import Benchmark
    import Testing

    extension Allocations {
        static let cavityVertices: [Point<3, Double>] = [
            Point(x: 0, y: 0, z: 0), Point(x: 0.4, y: 0, z: 0), Point(x: 0, y: 0.3, z: 0), Point(x: 0.4, y: 0.3, z: 0),
            Point(x: 0, y: 0, z: 0.2), Point(x: 0.4, y: 0, z: 0.2), Point(x: 0, y: 0.3, z: 0.2), Point(x: 0.4, y: 0.3, z: 0.2),
        ]
        static let cavityCells: [[Int]] = [[0, 1, 3, 2, 4, 5, 7, 6]]
        static let cavityBox = Acoustics.Cavity(vertices: cavityVertices, cells: cavityCells)
        static let cavityLid: [[Int]] = [[4, 5, 7, 6]]
        static let cavityDisplacement: [Vector<3, Double>] = cavityVertices.map {
            Vector<3, Double>(x: 0, y: 0, z: $0.z == 0.2 ? 1.0 : 0)
        }
        static let cavityWallMode = Acoustics.Cavity.Wall.Mode(
            frequency: Frequency.hertz(150),
            mass: Mass.kilograms(0.05),
            loss: 0.02,
            displacement: cavityDisplacement
        )
        static let cavityWallModes = [cavityWallMode]
        static let cavityWall = Acoustics.Cavity.Wall(faces: cavityLid, modes: cavityWallModes)
        static let cavityWalls = [cavityWall]
        static let cavityHole = Acoustics.Cavity.Opening(
            area: Space::Space.Area<Space.Physical>.amount(0.006),
            length: Space::Space.Measure<1, Space.Physical>.amount(0.08),
            centre: Point(x: 0, y: 0, z: 0)
        )
        static let cavityOpenings = [cavityHole]
        static let cavityAir: Acoustics.Cavity.Modes = {
            do throws(Acoustics.Cavity.Error) {
                return try Acoustics.Cavity.Modes(cavityBox, count: 1)
            } catch {
                preconditionFailure("\(error)")
            }
        }()
        static let cavityCoupling: Acoustics.Cavity.Coupling = {
            do throws(Acoustics.Cavity.Error) {
                return try Acoustics.Cavity.Coupling(
                    cavityAir,
                    walls: cavityWalls,
                    openings: cavityOpenings,
                    count: 2
                )
            } catch {
                preconditionFailure("\(error)")
            }
        }()
        static let cavityShape: [Double] = [1, 1, 1, 1, 1, 1, 1, 1]
        static let cavityAmplitudes: [[Double]] = [[1]]
        static let cavityPlugs: [Double] = [-0.5]
        static let cavityUp = Vector<3, Double>(x: 0, y: 0, z: 1)
        static let cavityVertex = Index::Index<Point<3, Double>>(_unchecked: Ordinal(UInt(4)))

        @Test
        func `Acoustics.Cavity.Coupling.Mode.init keeps its arrays`() {
            Self.record("Acoustics.Cavity.Coupling.Mode.init(frequency:mass:loss:volume:walls:openings:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Cavity.Coupling.Mode(
                        frequency: Frequency.hertz(150),
                        mass: Mass.kilograms(0.05),
                        loss: 0.01,
                        volume: Space::Space.Volume<Space.Physical>.amount(0.12),
                        walls: Self.cavityAmplitudes,
                        openings: Self.cavityPlugs
                    )
                )
            }
        }

        @Test
        func `Acoustics.Cavity.Coupling.count counts the modes`() {
            Self.record("Acoustics.Cavity.Coupling.count", expected: 0) {
                Benchmark.consume(Self.cavityCoupling.count)
            }
        }

        @Test
        func `Acoustics.Cavity.Coupling.endIndex reads the end`() {
            Self.record("Acoustics.Cavity.Coupling.endIndex", expected: 0) {
                Benchmark.consume(Self.cavityCoupling.endIndex)
            }
        }

        @Test
        func `Acoustics.Cavity.Coupling.index(after:) steps forward`() {
            Self.record("Acoustics.Cavity.Coupling.index(after:)", expected: 0) {
                Benchmark.consume(Self.cavityCoupling.index(after: Self.cavityCoupling.startIndex))
            }
        }

        @Test
        func `Acoustics.Cavity.Coupling.index(before:) steps back`() {
            Self.record("Acoustics.Cavity.Coupling.index(before:)", expected: 0) {
                Benchmark.consume(Self.cavityCoupling.index(before: Self.cavityCoupling.endIndex))
            }
        }

        @Test
        func `Acoustics.Cavity.Coupling.init solves a piston and a hole`() {
            Self.record("Acoustics.Cavity.Coupling.init(_:walls:openings:count:)", expected: 179) {
                do {
                    Benchmark.consume(
                        try Acoustics.Cavity.Coupling(Self.cavityAir, walls: Self.cavityWalls, openings: Self.cavityOpenings, count: 2)
                    )
                } catch {}
            }
        }

        @Test
        func `Acoustics.Cavity.Coupling.radiated sums the volume velocities`() {
            Self.record("Acoustics.Cavity.Coupling.radiated(toward:)", expected: 75) {
                Benchmark.consume(Self.cavityCoupling.radiated(toward: [Self.cavityUp]))
            }
        }

        @Test
        func `Acoustics.Cavity.Coupling.reach lists each mode's reach`() {
            Self.record("Acoustics.Cavity.Coupling.reach(at:along:)", expected: 1) {
                Benchmark.consume(Self.cavityCoupling.reach(at: Self.cavityVertex, along: Self.cavityUp))
            }
        }

        @Test
        func `Acoustics.Cavity.Coupling.startIndex reads the start`() {
            Self.record("Acoustics.Cavity.Coupling.startIndex", expected: 0) {
                Benchmark.consume(Self.cavityCoupling.startIndex)
            }
        }

        @Test
        func `Acoustics.Cavity.Coupling.subscript reads a mode`() {
            Self.record("Acoustics.Cavity.Coupling.subscript(_:)", expected: 0) {
                Benchmark.consume(Self.cavityCoupling[Self.cavityCoupling.startIndex])
            }
        }

        @Test
        func `Acoustics.Cavity.Mode.init keeps its shape`() {
            Self.record("Acoustics.Cavity.Mode.init(frequency:shape:volume:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Cavity.Mode(
                        frequency: Frequency.hertz(0),
                        shape: Self.cavityShape,
                        volume: Space::Space.Volume<Space.Physical>.amount(0.024)
                    )
                )
            }
        }

        @Test
        func `Acoustics.Cavity.Modes.count counts the modes`() {
            Self.record("Acoustics.Cavity.Modes.count", expected: 0) {
                Benchmark.consume(Self.cavityAir.count)
            }
        }

        @Test
        func `Acoustics.Cavity.Modes.endIndex reads the end`() {
            Self.record("Acoustics.Cavity.Modes.endIndex", expected: 0) {
                Benchmark.consume(Self.cavityAir.endIndex)
            }
        }

        @Test
        func `Acoustics.Cavity.Modes.index(after:) steps forward`() {
            Self.record("Acoustics.Cavity.Modes.index(after:)", expected: 0) {
                Benchmark.consume(Self.cavityAir.index(after: Self.cavityAir.startIndex))
            }
        }

        @Test
        func `Acoustics.Cavity.Modes.index(before:) steps back`() {
            Self.record("Acoustics.Cavity.Modes.index(before:)", expected: 0) {
                Benchmark.consume(Self.cavityAir.index(before: Self.cavityAir.endIndex))
            }
        }

        @Test
        func `Acoustics.Cavity.Modes.init solves a box of air`() {
            Self.record("Acoustics.Cavity.Modes.init(_:count:air:)", expected: 301) {
                do {
                    Benchmark.consume(try Acoustics.Cavity.Modes(Self.cavityBox, count: 1, air: .room))
                } catch {}
            }
        }

        @Test
        func `Acoustics.Cavity.Modes.startIndex reads the start`() {
            Self.record("Acoustics.Cavity.Modes.startIndex", expected: 0) {
                Benchmark.consume(Self.cavityAir.startIndex)
            }
        }

        @Test
        func `Acoustics.Cavity.Modes.subscript reads a mode`() {
            Self.record("Acoustics.Cavity.Modes.subscript(_:)", expected: 0) {
                Benchmark.consume(Self.cavityAir[Self.cavityAir.startIndex])
            }
        }

        @Test
        func `Acoustics.Cavity.Opening.circle builds a round hole`() {
            Self.record("Acoustics.Cavity.Opening.circle(radius:thickness:at:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Cavity.Opening.circle(
                        radius: Space.Physical.metres(0.04),
                        thickness: Space.Physical.metres(0.0025),
                        at: Point(x: 0.09, y: 0, z: 0)
                    )
                )
            }
        }

        @Test
        func `Acoustics.Cavity.Opening.init keeps its values`() {
            Self.record("Acoustics.Cavity.Opening.init(area:length:centre:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Cavity.Opening(
                        area: Space::Space.Area<Space.Physical>.amount(0.006),
                        length: Space::Space.Measure<1, Space.Physical>.amount(0.08),
                        centre: Point(x: 0, y: 0, z: 0)
                    )
                )
            }
        }

        @Test
        func `Acoustics.Cavity.Wall.Mode.init keeps its displacement`() {
            Self.record("Acoustics.Cavity.Wall.Mode.init(frequency:mass:loss:displacement:)", expected: 0) {
                Benchmark.consume(
                    Acoustics.Cavity.Wall.Mode(
                        frequency: Frequency.hertz(150),
                        mass: Mass.kilograms(0.05),
                        loss: 0.02,
                        displacement: Self.cavityDisplacement
                    )
                )
            }
        }

        @Test
        func `Acoustics.Cavity.Wall.init keeps its faces and modes`() {
            Self.record("Acoustics.Cavity.Wall.init(faces:modes:)", expected: 0) {
                Benchmark.consume(Acoustics.Cavity.Wall(faces: Self.cavityLid, modes: Self.cavityWallModes))
            }
        }

        @Test
        func `Acoustics.Cavity.init keeps its mesh`() {
            Self.record("Acoustics.Cavity.init(vertices:cells:open:)", expected: 0) {
                Benchmark.consume(Acoustics.Cavity(vertices: Self.cavityVertices, cells: Self.cavityCells, open: []))
            }
        }
    }
#endif

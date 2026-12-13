#if Cavity
    public import Acoustics
    public import Complex
    public import Galerkin
    public import Index
    internal import Eigen
    internal import Numeric

    extension Acoustics.Cavity {
        public struct Coupling {
            public let air: Acoustics.Cavity.Modes
            public let walls: [Wall]
            public let openings: [Opening]
            public let elements: [Mode]

            public init(
                _ air: Acoustics.Cavity.Modes,
                walls: [Wall],
                openings: [Opening] = [],
                count: Cardinal
            ) throws(Acoustics.Cavity.Error) {
                let system = try System(air, walls: walls, openings: openings)
                guard Int(clamping: count) <= system.order else { throw .count }
                let pairs: [Eigen.Pair<Double>]
                do throws(Eigen.Error) {
                    let pencil = try Eigen.Pencil(system.stiffness, system.mass)
                    pairs = try pencil.lowest(count)
                } catch {
                    throw .eigen(error)
                }
                self.air = air
                self.walls = walls
                self.openings = openings
                self.elements = pairs.map { system.mode($0) }
            }
        }
    }

    extension Acoustics.Cavity.Coupling: Hashable {}
    extension Acoustics.Cavity.Coupling: Sendable {}

    extension Acoustics.Cavity.Coupling: RandomAccessCollection {
        public typealias Index = Index::Index<Acoustics.Cavity.Coupling.Mode>

        public var startIndex: Index { Index(_unchecked: .zero) }
        public var endIndex: Index { Index(_unchecked: Ordinal(UInt(elements.count))) }
        public var count: Int { elements.count }

        public func index(after position: Index) -> Index { position + 1 }
        public func index(before position: Index) -> Index { position.predecessor.saturating() }

        public subscript(position: Index) -> Acoustics.Cavity.Coupling.Mode { elements[Int(bitPattern: position.underlying)] }
    }

    extension Acoustics.Cavity.Coupling {
        public func reach(at vertex: Index::Index<Point<3, Double>>, along direction: Vector<3, Double>) -> [Double] {
            let vertex = Int(bitPattern: vertex.underlying)
            return elements.map { mode in
                var sum = 0.0
                for (wall, shares) in zip(walls, mode.walls) {
                    for (share, wallMode) in zip(shares, wall.modes) where vertex < wallMode.displacement.count {
                        sum += share * wallMode.displacement[vertex].dot(direction)
                    }
                }
                return sum
            }
        }
    }

    extension Acoustics.Cavity.Coupling {
        public func radiated(
            toward directions: [Vector<3, Double>]
        ) -> [[Space::Space.Volume<Space.Physical>.Value<Complex.Number<Double>>]] {
            let points = air.cavity.vertices
            let speed = air.air.speed.underlying
            let square = Galerkin.Reference.Quadrilateral.quadrature(degree: 5, Double.self)
            let triangle = Galerkin.Reference.Triangle.quadrature(degree: 4, Double.self)
            let squareShapes = square.points.map { Galerkin.Reference.Quadrilateral.shape(at: $0) }
            let triangleShapes = triangle.points.map { Galerkin.Reference.Triangle.shape(at: $0) }
            typealias Sample = (place: Vector<3, Double>, area: Vector<3, Double>, values: [Double])
            let samples: [[[Sample]]] = walls.map { wall in
                wall.faces.map { face in
                    let shapes = face.count == 4 ? squareShapes : triangleShapes
                    let weights = face.count == 4 ? square.weights : triangle.weights
                    let corners = face.map { points[$0] }
                    return zip(shapes, weights).map { shape, weight in
                        var place = Vector<3, Double>.zero
                        for (value, corner) in zip(shape.values, corners) { place += corner.coordinates.scaled(by: value) }
                        let area = Galerkin.Jacobian.Surface(shape, corners: corners).normal.scaled(by: weight)
                        return (place, area, shape.values)
                    }
                }
            }
            let along: [[Double]] = directions.map { direction in
                samples.flatMap { wall in wall.flatMap { face in face.map { $0.place.dot(direction) } } }
            }
            let named: [[Int]] = walls.map { wall in
                var seen = [Bool](repeating: false, count: points.count)
                var vertices: [Int] = []
                vertices.reserveCapacity(points.count)
                for face in wall.faces {
                    for vertex in face where !seen[vertex] {
                        seen[vertex] = true
                        vertices.append(vertex)
                    }
                }
                return vertices
            }
            var motion = [Vector<3, Double>](repeating: .zero, count: points.count)
            var sent = [[Space::Space.Volume<Space.Physical>.Value<Complex.Number<Double>>]](
                repeating: [],
                count: directions.count
            )
            for toward in sent.indices { sent[toward].reserveCapacity(elements.count) }
            for mode in elements {
                let k = 2 * Double.pi * mode.frequency.underlying / speed
                var real = [Double](repeating: 0, count: directions.count)
                var imaginary = [Double](repeating: 0, count: directions.count)
                var spot = 0
                for (index, wall) in walls.enumerated() {
                    for vertex in named[index] { motion[vertex] = .zero }
                    for (share, wallMode) in zip(mode.walls[index], wall.modes) where share != 0 {
                        let displacement = wallMode.displacement
                        for vertex in named[index] { motion[vertex] += displacement[vertex].scaled(by: share) }
                    }
                    for (face, points) in zip(wall.faces, samples[index]) {
                        for sample in points {
                            var moved = Vector<3, Double>.zero
                            for (value, vertex) in zip(sample.values, face) {
                                moved += motion[vertex].scaled(by: value)
                            }
                            let pushed = moved.dot(sample.area)
                            for toward in directions.indices {
                                let phase = -k * along[toward][spot]
                                real[toward] += pushed * Double.math.cos(phase)
                                imaginary[toward] += pushed * Double.math.sin(phase)
                            }
                            spot += 1
                        }
                    }
                }
                for (opening, plug) in zip(openings, mode.openings) {
                    let pushed = opening.area.underlying * plug
                    for (toward, direction) in directions.enumerated() {
                        let phase = -k * opening.centre.coordinates.dot(direction)
                        real[toward] += pushed * Double.math.cos(phase)
                        imaginary[toward] += pushed * Double.math.sin(phase)
                    }
                }
                for toward in directions.indices {
                    sent[toward].append(Space::Space.Volume<Space.Physical>.amount(Complex.Number(real[toward], imaginary[toward])))
                }
            }
            return sent
        }
    }
#endif

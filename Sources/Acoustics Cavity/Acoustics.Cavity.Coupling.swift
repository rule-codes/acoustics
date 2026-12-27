#if Cavity
    public import Acoustics
    public import Complex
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

        public func index(after position: Index) -> Index {
            let next = position.successor.saturating()
            precondition(next > position, "No index follows the last one")
            return next
        }
        public func index(before position: Index) -> Index { position.predecessor.saturating() }

        public subscript(position: Index) -> Acoustics.Cavity.Coupling.Mode { elements[Int(bitPattern: position.underlying)] }
    }

    extension Acoustics.Cavity.Coupling {
        public func reach(at vertex: Index::Index<Point<3, Double>>, along direction: Vector<3, Double>) -> [Double] {
            let vertex = Int(bitPattern: vertex.underlying)
            return elements.map { mode in
                var sum = 0.0
                for (wall, shares) in zip(walls, mode.walls) {
                    for (share, wallMode) in zip(shares, wall.modes) {
                        let displacement = wallMode.displacement
                        guard vertex >= 0, vertex < displacement.count else { continue }
                        sum += share * displacement[vertex].dot(direction)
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
            let cavity = air.cavity
            let speed = air.air.speed.underlying
            let rule = Rule(square: 5, triangle: 4)
            let samples = walls.map { wall in wall.faces.flatMap { rule.samples($0, corners: cavity.corners($0)) } }
            let named: [Set<Int>] = walls.map { Set($0.faces.joined()) }
            var motion = [Vector<3, Double>](repeating: .zero, count: cavity.vertices.count)
            let places = samples.joined().map(\.place) + openings.map(\.centre.coordinates)
            let sources: [(k: Double, pushed: [Double])] = elements.map { mode in
                var pushed: [Double] = []
                pushed.reserveCapacity(places.count)
                for ((wall, shares), (vertices, samples)) in zip(zip(walls, mode.walls), zip(named, samples)) {
                    for vertex in vertices {
                        var moved = Vector<3, Double>.zero
                        for (share, wallMode) in zip(shares, wall.modes) where share != 0 {
                            moved += wallMode.displacement[vertex].scaled(by: share)
                        }
                        motion[vertex] = moved
                    }
                    for sample in samples {
                        var moved = Vector<3, Double>.zero
                        for index in sample.corners.indices {
                            let corner = sample.corners[index]
                            moved += motion[corner.vertex].scaled(by: corner.value)
                        }
                        pushed.append(moved.dot(sample.area))
                    }
                }
                for (opening, plug) in zip(openings, mode.openings) { pushed.append(opening.area.underlying * plug) }
                return (2 * Double.pi * mode.frequency.underlying / speed, pushed)
            }
            return directions.map { direction in
                let along = places.map { $0.dot(direction) }
                return sources.map { source in
                    var real = 0.0
                    var imaginary = 0.0
                    for (push, along) in zip(source.pushed, along) {
                        let phase = -source.k * along
                        real += push * Double.math.cos(phase)
                        imaginary += push * Double.math.sin(phase)
                    }
                    return Space::Space.Volume<Space.Physical>.amount(Complex.Number(real, imaginary))
                }
            }
        }
    }
#endif

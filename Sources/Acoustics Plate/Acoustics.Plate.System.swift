#if Plate
    import Acoustics
    import Eigen
    internal import Galerkin
    internal import Numeric

    extension Acoustics.Plate {
        internal struct System {
            let stiffness: Sparse.Symmetric<Double>
            let mass: Sparse.Symmetric<Double>
            let deflection: [Int?]
            let facets: [Facet]
        }
    }

    extension Acoustics.Plate.System {
        var order: Int { stiffness.order }
    }

    extension Acoustics.Plate.System {

        init(_ plate: Acoustics.Plate) throws(Acoustics.Plate.Error) {
            let points = plate.mesh.vertices
            var facets: [Facet] = []
            for (index, face) in plate.mesh.faces.enumerated() {
                let corners = face.vertices.map { Int(bitPattern: $0) }
                guard let facet = Facet(corners, among: points) ?? Facet(corners.reversed(), among: points) else { throw .face(index) }
                facets.append(facet)
            }
            if let stray = plate.materials.keys.first(where: { !facets.indices.contains($0) }) { throw .face(stray) }
            let held = Self.held(plate.edge, exceptions: plate.exceptions, points: points, outline: plate.mesh.outline)

            let unknowns = Galerkin.Unknowns<3>(vertices: Cardinal(UInt(points.count)), held: held.fixed)

            let h = plate.thickness.underlying
            func constants(_ material: Acoustics.Plate.Material) -> Constants { Constants(material, thickness: h) }
            let common = constants(plate.material)
            let others = plate.materials.mapValues(constants)

            var stiffness = Galerkin.Assembly(unknowns, rotations: held.rotations)
            var mass = stiffness
            for (index, facet) in facets.enumerated() {
                let c = others[index] ?? common
                let (k, m) = facet.element.matrices(thickness: h, density: c.density, q: c.q, s: c.s)
                let corners = facet.corners
                let vertices = [corners[0], corners[1], corners[2], corners[3]]
                do throws(Galerkin.Error) {
                    try stiffness.add(k, at: vertices)
                    try mass.add(m, at: vertices)
                } catch {
                    throw .face(index)
                }
            }
            self.stiffness = stiffness.matrix
            self.mass = mass.matrix
            self.deflection = (0..<UInt(points.count)).map { unknowns[Ordinal($0), 0].map(Int.init(bitPattern:)) }
            self.facets = facets
        }

        static func placed(_ vertices: [Int], among points: [Point<2, Double>]) -> [Point<2, Double>] {
            vertices.compactMap { $0 >= 0 && $0 < points.count ? points[$0] : nil }
        }

        static func held(
            _ edge: Acoustics.Plate.Edge,
            exceptions: [Int: Acoustics.Plate.Edge],
            points: [Point<2, Double>],
            outline: [Segment<Index<Point<2, Double>>>]
        ) -> (fixed: [Int: Set<Int>], rotations: [Int: Galerkin.Rotation<3, Double>]) {
            var fixed: [Int: Set<Int>] = [:]
            var rotations: [Int: Galerkin.Rotation<3, Double>] = [:]
            guard edge != .free || exceptions.values.contains(where: { $0 != .free }) else { return (fixed, rotations) }
            var directions: [Int: [(x: Double, y: Double)]] = [:]
            for segment in outline {
                let vertices = (start: Int(bitPattern: segment.start), end: Int(bitPattern: segment.end))
                let ends = placed([vertices.start, vertices.end], among: points)
                for (start, end) in zip(ends, ends.dropFirst()) {
                    let dx = end.x - start.x
                    let dy = end.y - start.y
                    let length = (dx * dx + dy * dy).squareRoot()
                    directions[vertices.start, default: []].append((dx / length, dy / length))
                    directions[vertices.end, default: []].append((-dx / length, -dy / length))
                }
            }
            let straight = 0.5.squareRoot()
            for (vertex, d) in directions {
                switch exceptions[vertex] ?? edge {
                case .free:
                    break

                case .pinned:
                    fixed[vertex] = [0]

                case .clamped:
                    fixed[vertex] = [0, 1, 2]

                case .supported:
                    fixed[vertex] = [0, 1, 2]
                    if d.count == 2, d[0].x * d[1].x + d[0].y * d[1].y <= -straight {
                        do throws(Galerkin.Error) {
                            rotations[vertex] = try Galerkin.Rotation(1, 2, along: (d[1].x - d[0].x, d[1].y - d[0].y))
                            fixed[vertex] = [0, 1]
                        } catch {}
                    }
                }
            }
            return (fixed, rotations)
        }
    }

    extension Acoustics.Plate.System {
        func mode(_ pair: Eigen.Pair<Double>, air: Acoustics.Air) -> Acoustics.Plate.Mode {
            var shape = deflection.map { number in
                guard let number, number >= 0, number < pair.vector.count else { return 0.0 }
                return pair.vector[number]
            }
            var peak = 0.0
            for value in shape where value.magnitude > peak.magnitude { peak = value }
            if peak != 0 {
                for index in shape.indices { shape[index] /= peak }
            }
            let frequency = Swift.max(pair.value, 0).squareRoot() / (2 * Double.pi)
            let mass = peak != 0 ? 1 / (peak * peak) : 0
            let radiation = radiation(shape, wavenumber: 2 * Double.pi * frequency / air.speed)
            return Acoustics.Plate.Mode(
                frequency: Frequency.hertz(frequency),
                shape: shape,
                mass: Mass.kilograms(mass),
                area: Space::Space.Area<Space.Physical>.amount(radiation.area),
                efficiency: radiation.efficiency
            )
        }

        func radiation(_ shape: [Double], wavenumber k: Double) -> (area: Double, efficiency: Double) {
            var sources: [(strength: Double, x: Double, y: Double)] = []
            sources.reserveCapacity(facets.count)
            var square = 0.0
            for facet in facets {
                let moments = facet.element.moments
                let overlap = facet.element.overlap
                let moved = facet.values(of: shape)
                var q = 0.0
                for i in 0..<4 { q += moments.weights[i] * moved[i] }
                sources.append((q, moments.x / moments.area, moments.y / moments.area))
                for i in 0..<4 {
                    for l in 0..<4 { square += overlap[4 * i + l] * moved[i] * moved[l] }
                }
            }
            let area = sources.reduce(0) { $0 + $1.strength }
            guard k > 0, square > 0 else { return (area, 0) }
            var sum = 0.0
            for i in sources.indices {
                let source = sources[i]
                sum += source.strength * source.strength
                var j = i + 1
                while j < sources.count {
                    let other = sources[j]
                    let dx = source.x - other.x
                    let dy = source.y - other.y
                    let kr = k * (dx * dx + dy * dy).squareRoot()
                    sum += 2 * source.strength * other.strength * (kr > 0 ? Double.sin(kr) / kr : 1)
                    j += 1
                }
            }
            return (area, k * k / (4 * Double.pi) * sum / (0.5 * square))
        }
    }
#endif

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
            let faces: [[Int]]
            let elements: [Element]
        }
    }

    extension Acoustics.Plate.System {
        var order: Int { stiffness.order }
    }

    extension Acoustics.Plate.System {

        init(_ plate: Acoustics.Plate) throws(Acoustics.Plate.Error) {
            let points = plate.mesh.vertices
            var faces: [[Int]] = []
            var elements: [Acoustics.Plate.Element] = []
            for (index, face) in plate.mesh.faces.enumerated() {
                var corners = face.vertices.map { Int(bitPattern: $0) }
                guard corners.count == 4 else { throw .face(index) }
                var element = Acoustics.Plate.Element(corners.map { points[$0] })
                if element.determinant < 0 {
                    corners.reverse()
                    element = Acoustics.Plate.Element(corners.map { points[$0] })
                }
                guard element.determinant > 0 else { throw .face(index) }
                faces.append(corners)
                elements.append(element)
            }
            if let stray = plate.materials.keys.first(where: { !faces.indices.contains($0) }) { throw .face(stray) }
            let held = Self.held(plate.edge, exceptions: plate.exceptions, points: points, outline: plate.mesh.outline)

            let unknowns = Galerkin.Unknowns(vertices: Cardinal(UInt(points.count)), components: 3, held: held.fixed)

            let h = plate.thickness.underlying
            func constants(_ material: Acoustics.Plate.Material) -> Constants { Constants(material, thickness: h) }
            let common = constants(plate.material)
            let others = plate.materials.mapValues(constants)

            var stiffness = Galerkin.Assembly(unknowns, rotations: held.rotations)
            var mass = stiffness
            for (index, (corners, element)) in zip(faces, elements).enumerated() {
                let c = others[index] ?? common
                let (k, m) = element.matrices(thickness: h, density: c.density, q: c.q, s: c.s)
                stiffness.add(k, at: corners)
                mass.add(m, at: corners)
            }
            self.stiffness = stiffness.matrix
            self.mass = mass.matrix
            self.deflection = points.indices.map { unknowns[Ordinal(UInt($0)), 0].map(Int.init(bitPattern:)) }
            self.faces = faces
            self.elements = elements
        }

        static func held(
            _ edge: Acoustics.Plate.Edge,
            exceptions: [Int: Acoustics.Plate.Edge],
            points: [Point<2, Double>],
            outline: [Segment<Index<Point<2, Double>>>]
        ) -> (fixed: [Int: Set<Int>], rotations: [Int: Galerkin.Rotation<Double>]) {
            var fixed: [Int: Set<Int>] = [:]
            var rotations: [Int: Galerkin.Rotation<Double>] = [:]
            guard edge != .free || exceptions.values.contains(where: { $0 != .free }) else { return (fixed, rotations) }
            var directions = [[(x: Double, y: Double)]](repeating: [], count: points.count)
            for segment in outline {
                let a = Int(bitPattern: segment.start)
                let b = Int(bitPattern: segment.end)
                let dx = points[b].x - points[a].x
                let dy = points[b].y - points[a].y
                let length = (dx * dx + dy * dy).squareRoot()
                directions[a].append((dx / length, dy / length))
                directions[b].append((dx / length, dy / length))
            }
            let straight = 0.5.squareRoot()
            for vertex in points.indices where !directions[vertex].isEmpty {
                switch exceptions[vertex] ?? edge {
                case .free:
                    break

                case .pinned:
                    fixed[vertex] = [0]

                case .clamped:
                    fixed[vertex] = [0, 1, 2]

                case .supported:
                    let d = directions[vertex]
                    let turn = d.count == 2 ? d[0].x * d[1].x + d[0].y * d[1].y : 0
                    if d.count == 2 && Swift.abs(turn) >= straight {
                        let sign: Double = turn < 0 ? -1 : 1
                        let tx = d[0].x + sign * d[1].x
                        let ty = d[0].y + sign * d[1].y
                        rotations[vertex] = Galerkin.Rotation(1 as Ordinal, 2 as Ordinal, along: (x: tx, y: ty))
                        fixed[vertex] = [0, 1]
                    } else {
                        fixed[vertex] = [0, 1, 2]
                    }
                }
            }
            return (fixed, rotations)
        }
    }

    extension Acoustics.Plate.System {
        func mode(_ pair: Eigen.Pair<Double>, air: Acoustics.Air) -> Acoustics.Plate.Mode {
            var shape = deflection.map { $0.map { pair.vector[$0] } ?? 0 }
            var peak = 0.0
            for value in shape where Swift.abs(value) > Swift.abs(peak) { peak = value }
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
            var strength = [Double](repeating: 0, count: faces.count)
            var cx = strength
            var cy = strength
            var square = 0.0
            for (index, (corners, element)) in zip(faces, elements).enumerated() {
                let moments = element.moments
                var q = 0.0
                for i in (0..<4) { q += moments.weights[i] * shape[corners[i]] }
                strength[index] = q
                cx[index] = moments.x / moments.area
                cy[index] = moments.y / moments.area
                let overlap = element.overlap
                for i in (0..<4) {
                    for l in (0..<4) { square += overlap[4 * i + l] * shape[corners[i]] * shape[corners[l]] }
                }
            }
            let area = strength.reduce(0, +)
            guard k > 0, square > 0 else { return (area, 0) }
            var sum = 0.0
            for i in strength.indices {
                sum += strength[i] * strength[i]
                var j = i + 1
                while j < strength.count {
                    let dx = cx[i] - cx[j]
                    let dy = cy[i] - cy[j]
                    let kr = k * (dx * dx + dy * dy).squareRoot()
                    sum += 2 * strength[i] * strength[j] * (kr > 0 ? Double.sin(kr) / kr : 1)
                    j += 1
                }
            }
            return (area, k * k / (4 * Double.pi) * sum / (0.5 * square))
        }
    }
#endif

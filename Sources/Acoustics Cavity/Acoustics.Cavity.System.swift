#if Cavity
    import Acoustics
    import Eigen
    internal import Galerkin

    extension Acoustics.Cavity {
        internal struct System {
            let stiffness: Sparse.Symmetric<Double>
            let mass: Sparse.Symmetric<Double>
            let open: Set<Int>
            let zero: [Double]
        }
    }

    extension Acoustics.Cavity.System {
        var order: Int { stiffness.order }
    }

    extension Acoustics.Cavity.System {

        init(_ cavity: Acoustics.Cavity) throws(Acoustics.Cavity.Error) {
            let points = cavity.vertices
            let cube = Galerkin.Reference.Hexahedron.quadrature(degree: 3, Double.self)
            let simplex = Galerkin.Reference.Tetrahedron.quadrature(degree: 2, Double.self)
            let hexahedron = Rule(
                shapes: cube.points.map { Galerkin.Reference.Hexahedron.shape(at: $0) },
                weights: cube.weights,
                zero: [Double](repeating: 0, count: 64)
            )
            let tetrahedron = Rule(
                shapes: simplex.points.map { Galerkin.Reference.Tetrahedron.shape(at: $0) },
                weights: simplex.weights,
                zero: [Double](repeating: 0, count: 16)
            )

            let unknowns = Galerkin.Unknowns(
                vertices: Cardinal(UInt(points.count)),
                components: 1,
                held: cavity.open.reduce(into: [:]) { held, vertex in held[vertex] = [0] }
            )
            var stiffness = Galerkin.Assembly<Double>(unknowns)
            var mass = stiffness
            var terms: [(x: Double, y: Double, z: Double, value: Double)] = []
            for (index, cell) in cavity.cells.enumerated() {
                let rule: Rule
                switch cell.count {
                case 8: rule = hexahedron
                case 4: rule = tetrahedron
                default: throw .cell(index)
                }
                guard cell.allSatisfy({ points.indices.contains($0) }) else { throw .cell(index) }
                func jacobians(_ corners: [Int]) -> [Galerkin.Jacobian<Double>.Solid] {
                    let corners = cavity.corners(corners)
                    return rule.shapes.map { Galerkin.Jacobian.Solid($0, corners: corners) }
                }
                var corners = cell
                var solids = jacobians(corners)
                if solids.allSatisfy({ $0.determinant < 0 }) {
                    corners = cell.count == 4 ? [cell[0], cell[2], cell[1], cell[3]] : Array(cell.suffix(4) + cell.prefix(4))
                    solids = jacobians(corners)
                }
                guard solids.allSatisfy({ $0.determinant > 0 }) else { throw .cell(index) }
                var k = rule.zero
                var m = rule.zero
                for (weight, (shape, solid)) in zip(rule.weights, zip(rule.shapes, solids)) {
                    let volume = weight * solid.determinant
                    let gradient = solid.gradients(shape)
                    terms.removeAll(keepingCapacity: true)
                    for (_, (((x, y), z), value)) in zip(corners, zip(zip(zip(gradient.x, gradient.y), gradient.z), shape.values)) {
                        terms.append((x, y, z, value))
                    }
                    var place = 0
                    for row in terms.indices {
                        let a = terms[row]
                        place += row
                        for column in row..<terms.count {
                            let b = terms[column]
                            k[place] += volume * (a.x * b.x + a.y * b.y + a.z * b.z)
                            m[place] += volume * a.value * b.value
                            place += 1
                        }
                    }
                }
                stiffness.add(k, at: corners)
                mass.add(m, at: corners)
            }
            self.stiffness = stiffness.matrix
            self.mass = mass.matrix
            self.open = cavity.open
            self.zero = [Double](repeating: 0, count: points.count)
        }

        func mode(_ pair: Eigen.Pair<Double>, speed: Double) -> Acoustics.Cavity.Mode {
            var shape = zero
            var values = pair.vector.makeIterator()
            for vertex in shape.indices where !open.contains(vertex) {
                if let value = values.next() { shape[vertex] = value }
            }
            var peak = 0.0
            for value in shape where value.magnitude > peak.magnitude { peak = value }
            if peak != 0 {
                for index in shape.indices { shape[index] /= peak }
            }
            let frequency = speed * Swift.max(pair.value, 0).squareRoot() / (2 * Double.pi)
            return Acoustics.Cavity.Mode(
                frequency: Frequency.hertz(frequency),
                shape: shape,
                volume: Space::Space.Volume<Space.Physical>.amount(peak != 0 ? 1 / (peak * peak) : 0)
            )
        }
    }
#endif

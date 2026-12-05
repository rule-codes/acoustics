#if Cavity
    import Acoustics
    import Eigen
    internal import Galerkin

    extension Acoustics.Cavity {
        /// The weak form of the Helmholtz equation over the cavity's unknown pressures: ∫ ∇N·∇N dV p = k² ∫ N N dV p,
        /// with k = ω / c. A rigid wall is its natural boundary condition; an open vertex is held at zero.
        internal struct System {
            let stiffness: Sparse.Symmetric<Double>
            let mass: Sparse.Symmetric<Double>
            /// For each vertex, the unknown its pressure is, or nil where it is open.
            let pressure: [Int?]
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
                turned: [4, 5, 6, 7, 0, 1, 2, 3]
            )
            let tetrahedron = Rule(
                shapes: simplex.points.map { Galerkin.Reference.Tetrahedron.shape(at: $0) },
                weights: simplex.weights,
                turned: [0, 2, 1, 3]
            )

            let unknowns = Galerkin.Unknowns(
                vertices: Cardinal(UInt(points.count)),
                components: 1,
                held: Dictionary(uniqueKeysWithValues: cavity.open.map { ($0, [0]) })
            )
            var stiffness = Galerkin.Assembly<Double>(unknowns)
            var mass = stiffness
            for (index, cell) in cavity.cells.enumerated() {
                let rule: Rule
                switch cell.count {
                case 8: rule = hexahedron
                case 4: rule = tetrahedron
                default: throw .cell(index)
                }
                guard cell.allSatisfy({ points.indices.contains($0) }) else { throw .cell(index) }
                var corners = cell
                var jacobians = rule.shapes.map { Galerkin.Jacobian.Solid($0, corners: corners.map { points[$0] }) }
                if jacobians.allSatisfy({ $0.determinant < 0 }) {
                    corners = rule.turned.map { cell[$0] }
                    jacobians = rule.shapes.map { Galerkin.Jacobian.Solid($0, corners: corners.map { points[$0] }) }
                }
                guard jacobians.allSatisfy({ $0.determinant > 0 }) else { throw .cell(index) }
                let n = corners.count
                var k = [Double](repeating: 0, count: n * n)
                var m = k
                for (point, (shape, jacobian)) in zip(rule.weights, zip(rule.shapes, jacobians)) {
                    let volume = point * jacobian.determinant
                    let gradient = jacobian.gradients(shape)
                    (0..<n).forEach { a in
                        (a..<n).forEach { b in
                            let dot =
                                gradient.x[a] * gradient.x[b] + gradient.y[a] * gradient.y[b]
                                + gradient.z[a] * gradient.z[b]
                            k[n * a + b] += volume * dot
                            m[n * a + b] += volume * shape.values[a] * shape.values[b]
                        }
                    }
                }
                (0..<n).forEach { a in
                    (0..<a).forEach { b in
                        k[n * a + b] = k[n * b + a]
                        m[n * a + b] = m[n * b + a]
                    }
                }
                stiffness.add(k, at: corners)
                mass.add(m, at: corners)
            }
            self.stiffness = stiffness.matrix
            self.mass = mass.matrix
            self.pressure = points.indices.map { unknowns[Ordinal(UInt($0)), 0].map(Int.init(bitPattern:)) }
        }

        /// The mode of an eigenpair: its frequency, its shape scaled to a largest pressure of one, and its modal volume
        /// at that scale.
        func mode(_ pair: Eigen.Pair<Double>, speed: Double) -> Acoustics.Cavity.Mode {
            var shape = pressure.map { $0.map { pair.vector[$0] } ?? 0 }
            var peak = 0.0
            for value in shape where Swift.abs(value) > Swift.abs(peak) { peak = value }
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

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
            let hexahedron = Rule<8>(
                samples: cube.samples.map { (Galerkin.Reference.Hexahedron.shape(at: $0.point), $0.weight) }
            )
            let tetrahedron = Rule<4>(
                samples: simplex.samples.map { (Galerkin.Reference.Tetrahedron.shape(at: $0.point), $0.weight) }
            )

            let unknowns = Galerkin.Unknowns<1>(
                vertices: Cardinal(UInt(points.count)),
                held: cavity.open.reduce(into: [:]) { held, vertex in held[vertex] = [0] }
            )
            var stiffness = Galerkin.Assembly<1, Double>(unknowns)
            var mass = stiffness
            for (index, cell) in cavity.cells.enumerated() {
                let mirrored = cell.count == 4 ? [cell[0], cell[2], cell[1], cell[3]] : Array(cell.suffix(4) + cell.prefix(4))
                guard
                    let element = hexahedron.matrices(cell, mirrored: mirrored, among: points)
                        ?? tetrahedron.matrices(cell, mirrored: mirrored, among: points)
                else { throw .cell(index) }
                do throws(Galerkin.Error) {
                    try stiffness.add(element.stiffness, at: element.corners)
                    try mass.add(element.mass, at: element.corners)
                } catch {
                    throw .cell(index)
                }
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

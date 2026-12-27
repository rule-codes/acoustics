#if Cavity
    internal import Galerkin

    extension Acoustics.Cavity.Coupling {
        struct Rule {
            let square: [(shape: Galerkin.Shape<Double>, weight: Double)]
            let triangle: [(shape: Galerkin.Shape<Double>, weight: Double)]

            init(square: Int, triangle: Int) {
                let quadrilateral = Galerkin.Reference.Quadrilateral.quadrature(degree: square, Double.self)
                let simplex = Galerkin.Reference.Triangle.quadrature(degree: triangle, Double.self)
                self.square = zip(quadrilateral.points, quadrilateral.weights).map { point, weight in
                    (Galerkin.Reference.Quadrilateral.shape(at: point), weight)
                }
                self.triangle = zip(simplex.points, simplex.weights).map { point, weight in
                    (Galerkin.Reference.Triangle.shape(at: point), weight)
                }
            }
        }
    }

    extension Acoustics.Cavity.Coupling.Rule {
        func samples(_ face: [Int], corners: [Point<3, Double>]) -> [Acoustics.Cavity.Coupling.Sample] {
            (face.count == 4 ? square : triangle).map { shape, weight in
                var weighed = [4 of Acoustics.Cavity.Coupling.Sample.Corner](repeating: .init(vertex: 0, value: 0))
                for (index, (vertex, value)) in zip(0..<4, zip(face, shape.values)) {
                    weighed[index] = Acoustics.Cavity.Coupling.Sample.Corner(vertex: vertex, value: value)
                }
                var place = Vector<3, Double>.zero
                for (value, corner) in zip(shape.values, corners) { place += corner.coordinates.scaled(by: value) }
                return Acoustics.Cavity.Coupling.Sample(
                    corners: weighed,
                    place: place,
                    area: Galerkin.Jacobian.Surface(shape, corners: corners).normal.scaled(by: weight)
                )
            }
        }
    }
#endif

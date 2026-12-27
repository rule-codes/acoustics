#if Cavity
    internal import Galerkin
    internal import Standard_Library_Extensions

    extension Acoustics.Cavity.Coupling {
        struct Rule {
            let square: [(shape: Galerkin.Shape<2, 4, Double>, weight: Double)]
            let triangle: [(shape: Galerkin.Shape<2, 3, Double>, weight: Double)]

            init(square: Cardinal, triangle: Cardinal) {
                let quadrilateral = Galerkin.Reference.Quadrilateral.quadrature(degree: square, Double.self)
                let simplex = Galerkin.Reference.Triangle.quadrature(degree: triangle, Double.self)
                self.square = quadrilateral.samples.map { sample in
                    (Galerkin.Reference.Quadrilateral.shape(at: sample.point), sample.weight)
                }
                self.triangle = simplex.samples.map { sample in
                    (Galerkin.Reference.Triangle.shape(at: sample.point), sample.weight)
                }
            }
        }
    }

    extension Acoustics.Cavity.Coupling.Rule {
        func samples(_ face: [Int], corners: [Point<3, Double>]) -> [Acoustics.Cavity.Coupling.Sample] {
            Self.samples(square, face, corners: corners) + Self.samples(triangle, face, corners: corners)
        }

        static func samples<let Count: Int>(
            _ rule: [(shape: Galerkin.Shape<2, Count, Double>, weight: Double)],
            _ face: [Int],
            corners: [Point<3, Double>]
        ) -> [Acoustics.Cavity.Coupling.Sample] {
            guard let corners = [Count of Point<3, Double>](corners) else { return [] }
            let x = Vector(corners).map { $0.x }
            let y = Vector(corners).map { $0.y }
            let z = Vector(corners).map { $0.z }
            return rule.map { shape, weight in
                var weighed = [4 of Acoustics.Cavity.Coupling.Sample.Corner](repeating: .init(vertex: 0, value: 0))
                for (index, (vertex, place)) in zip(Finite.Ordinal<4>.allCases, zip(face, Finite.Ordinal<Count>.allCases)) {
                    weighed[index] = Acoustics.Cavity.Coupling.Sample.Corner(vertex: vertex, value: shape.values[place])
                }
                return Acoustics.Cavity.Coupling.Sample(
                    corners: weighed,
                    place: Vector(x: shape.interpolated(x), y: shape.interpolated(y), z: shape.interpolated(z)),
                    area: Galerkin.Jacobian.Surface(shape, corners: corners).normal.scaled(by: weight)
                )
            }
        }
    }
#endif

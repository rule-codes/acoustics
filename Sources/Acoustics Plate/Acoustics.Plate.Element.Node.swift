#if Plate
    internal import Galerkin
    internal import Mesh

    extension Acoustics.Plate.Element {
        struct Node: Sendable {
            let point: Point<2, Double>
            let weight: Double
            let shape: Galerkin.Shape<Double>
            let values: [4 of Double]
            let xi: [4 of Double]
            let eta: [4 of Double]

            init(_ point: Point<2, Double>, weight: Double = 1) {
                let shape = Galerkin.Reference.Quadrilateral.shape(at: point)
                self.point = point
                self.weight = weight
                self.shape = shape
                self.values = Self.four(shape.values)
                self.xi = Self.four(shape.xi)
                self.eta = Self.four(shape.eta)
            }
        }
    }

    extension Acoustics.Plate.Element.Node {
        static let quadrature: [Self] = {
            let rule = Galerkin.Reference.Quadrilateral.quadrature(degree: 3, Double.self)
            return zip(rule.points, rule.weights).map { Self($0, weight: $1) }
        }()

        static let boundary: [Self] = Galerkin.Reference.Quadrilateral.corners(Double.self).map { Self($0) }

        static let middles = (
            above: Self(Point(x: 0, y: 1)),
            below: Self(Point(x: 0, y: -1)),
            right: Self(Point(x: 1, y: 0)),
            left: Self(Point(x: -1, y: 0))
        )

        private static func four(_ values: [Double]) -> [4 of Double] {
            var left = values.makeIterator()
            var four = [4 of Double](repeating: 0)
            for index in four.indices {
                if let value = left.next() { four[index] = value }
            }
            return four
        }
    }
#endif

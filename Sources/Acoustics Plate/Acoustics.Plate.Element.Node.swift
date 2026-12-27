#if Plate
    internal import Galerkin
    internal import Mesh

    extension Acoustics.Plate.Element {
        struct Node: Sendable {
            let point: Point<2, Double>
            let weight: Double
            let values: [4 of Double]
            let xi: [4 of Double]
            let eta: [4 of Double]

            init(_ point: Point<2, Double>, weight: Double = 1) {
                let shape = Galerkin.Reference.Quadrilateral.shape(at: point)
                self.point = point
                self.weight = weight
                self.values = shape.values.components
                self.xi = shape.xi.components
                self.eta = shape.eta.components
            }
        }
    }

    extension Acoustics.Plate.Element.Node {
        static let quadrature: [Self] = {
            let rule = Galerkin.Reference.Quadrilateral.quadrature(degree: 3, Double.self)
            return rule.samples.map { Self($0.point, weight: $0.weight) }
        }()

        static let boundary: [Self] = {
            let corners = Galerkin.Reference.Quadrilateral.corners(Double.self)
            var nodes: [Self] = []
            for index in corners.indices { nodes.append(Self(corners[index])) }
            return nodes
        }()

        static let middles = (
            above: Self(Point(x: 0, y: 1)),
            below: Self(Point(x: 0, y: -1)),
            right: Self(Point(x: 1, y: 0)),
            left: Self(Point(x: -1, y: 0))
        )
    }
#endif

#if Plate
    public import Acoustics
    internal import Galerkin
    public import Mesh

    extension Acoustics.Plate {
        public struct Element {
            public let corners: [Point<2, Double>]

            public init?(_ corners: [Point<2, Double>]) {
                guard corners.count == 4 else { return nil }
                self.corners = corners
            }
        }
    }

    extension Acoustics.Plate.Element: Hashable {}
    extension Acoustics.Plate.Element: Sendable {}

    extension Acoustics.Plate.Element {
        public func matrices(
            thickness: Space::Space.Measure<1, Space.Physical>.Value<Double>,
            material: Acoustics.Plate.Material
        ) -> (stiffness: [Double], mass: [Double]) {
            let constants = Acoustics.Plate.System.Constants(material, thickness: thickness.underlying)
            return matrices(
                thickness: thickness.underlying,
                density: constants.density,
                q: constants.q,
                s: constants.s
            )
        }
    }

    extension Acoustics.Plate.Element {

        func jacobian(at node: Node) -> Galerkin.Jacobian<Double> {
            var xi = (x: 0.0, y: 0.0)
            var eta = (x: 0.0, y: 0.0)
            for (index, corner) in zip(Finite.Ordinal<4>.allCases, corners) {
                xi.x += node.xi[index] * corner.x
                xi.y += node.xi[index] * corner.y
                eta.x += node.eta[index] * corner.x
                eta.y += node.eta[index] * corner.y
            }
            return Galerkin.Jacobian(xi: Vector(x: xi.x, y: xi.y), eta: Vector(x: eta.x, y: eta.y))
        }

        public var determinant: Double {
            var least = Double.infinity
            for nodes in [Node.quadrature, Node.boundary] {
                for node in nodes {
                    let determinant = jacobian(at: node).determinant
                    guard !determinant.isNaN else { return .nan }
                    least = Swift.min(least, determinant)
                }
            }
            return least
        }

        func covariant(_ node: Node, along: Bool) -> [12 of Double] {
            let j = jacobian(at: node)
            let d = along ? node.xi : node.eta
            let edge = along ? j.xi : j.eta
            var row = [12 of Double](repeating: 0)
            for i in 0..<4 {
                row[3 * i] = d[i]
                row[3 * i + 1] = node.values[i] * edge.x
                row[3 * i + 2] = node.values[i] * edge.y
            }
            return row
        }

        func matrices(
            thickness h: Double,
            density rho: Double,
            q: (q11: Double, q12: Double, q22: Double, q66: Double),
            s: (xz: Double, yz: Double)
        ) -> (stiffness: [Double], mass: [Double]) {
            var k = [144 of Double](repeating: 0)
            var m = [144 of Double](repeating: 0)
            let bend = h * h * h / 12
            let d = (d11: bend * q.q11, d12: bend * q.q12, d22: bend * q.q22, d66: bend * q.q66)
            let tie = (
                a: covariant(Node.middles.above, along: true),
                c: covariant(Node.middles.below, along: true),
                dd: covariant(Node.middles.right, along: false),
                b: covariant(Node.middles.left, along: false)
            )
            let translational = rho * h
            let rotary = rho * h * h * h / 12
            for node in Node.quadrature {
                let xi = node.point.x
                let eta = node.point.y
                let j = jacobian(at: node)
                let det = node.weight * j.determinant
                var kxx = [12 of Double](repeating: 0)
                var kyy = kxx
                var kxy = kxx
                for i in 0..<4 {
                    let (dx, dy) = j.cartesian(xi: node.xi[i], eta: node.eta[i])
                    kxx[3 * i + 1] = dx
                    kyy[3 * i + 2] = dy
                    kxy[3 * i + 1] = dy
                    kxy[3 * i + 2] = dx
                }
                var gxz = [12 of Double](repeating: 0)
                var gyz = gxz
                for a in 0..<12 {
                    let gxi = 0.5 * (1 + eta) * tie.a[a] + 0.5 * (1 - eta) * tie.c[a]
                    let geta = 0.5 * (1 + xi) * tie.dd[a] + 0.5 * (1 - xi) * tie.b[a]
                    (gxz[a], gyz[a]) = j.cartesian(xi: gxi, eta: geta)
                }
                for a in 0..<12 {
                    let mxx = d.d11 * kxx[a] + d.d12 * kyy[a]
                    let myy = d.d12 * kxx[a] + d.d22 * kyy[a]
                    let mxy = d.d66 * kxy[a]
                    let qx = s.xz * gxz[a]
                    let qy = s.yz * gyz[a]
                    for b in 0..<12 {
                        k[12 * a + b] += det * (mxx * kxx[b] + myy * kyy[b] + mxy * kxy[b] + qx * gxz[b] + qy * gyz[b])
                    }
                }
                for i in 0..<4 {
                    for l in 0..<4 {
                        let nn = det * node.values[i] * node.values[l]
                        m[12 * (3 * i) + 3 * l] += translational * nn
                        m[12 * (3 * i + 1) + 3 * l + 1] += rotary * nn
                        m[12 * (3 * i + 2) + 3 * l + 2] += rotary * nn
                    }
                }
            }
            return (Self.array(k.span), Self.array(m.span))
        }

        private static func array(_ values: Span<Double>) -> [Double] {
            var array: [Double] = []
            array.reserveCapacity(values.count)
            for index in values.indices { array.append(values[index]) }
            return array
        }

        var moments: (weights: [4 of Double], x: Double, y: Double, area: Double) {
            var weights = [4 of Double](repeating: 0)
            var mx = 0.0
            var my = 0.0
            var area = 0.0
            for node in Node.quadrature {
                let det = node.weight * jacobian(at: node).determinant
                for i in 0..<4 { weights[i] += det * node.values[i] }
                for (index, corner) in zip(Finite.Ordinal<4>.allCases, corners) {
                    mx += det * node.values[index] * corner.x
                    my += det * node.values[index] * corner.y
                }
                area += det
            }
            return (weights, mx, my, area)
        }

        var overlap: [16 of Double] {
            var result = [16 of Double](repeating: 0)
            for node in Node.quadrature {
                let det = node.weight * jacobian(at: node).determinant
                for i in 0..<4 {
                    for l in 0..<4 { result[4 * i + l] += det * node.values[i] * node.values[l] }
                }
            }
            return result
        }
    }
#endif

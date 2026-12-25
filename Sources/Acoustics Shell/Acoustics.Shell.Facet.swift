#if Shell
    internal import Galerkin
    internal import Standard_Library_Extensions

    extension Acoustics.Shell {
        internal struct Facet {
            let corners: [Int]
            let axes: (first: Vector<3, Double>, second: Vector<3, Double>, normal: Vector<3, Double>)
            let centre: Vector<3, Double>
            let plate: Acoustics.Plate.Element
        }
    }

    extension Acoustics.Shell.Facet {

        static let quadrature = Galerkin.Reference.Quadrilateral.quadrature(degree: 3, Double.self)

        static let drilling = 1e-3

        init?(corners: [Int], points: [Point<3, Double>], grain: Vector<3, Double>) {
            let positions = corners.map { points[$0] }
            let middle = Galerkin.Reference.Quadrilateral.shape(at: Point(x: 0.0, y: 0.0))
            let jacobian = Galerkin.Jacobian.Surface(middle, corners: positions)
            let length = jacobian.normal.length
            guard length > 0 else { return nil }
            let normal = jacobian.normal.scaled(by: 1 / length)
            var first = grain - normal.scaled(by: grain.dot(normal))
            if first.length < 1e-6 * grain.length || grain.length == 0 {
                first = jacobian.xi - normal.scaled(by: jacobian.xi.dot(normal))
            }
            first = first.scaled(by: 1 / first.length)
            let second = normal.cross(first)
            var centre = Vector<3, Double>.zero
            for position in positions { centre += position.coordinates.scaled(by: 0.25) }
            let flat = positions.map { position in
                let offset = position.coordinates - centre
                return Point(x: offset.dot(first), y: offset.dot(second))
            }
            let plate = Acoustics.Plate.Element(flat)
            guard plate.determinant > 0 else { return nil }
            self.corners = corners
            self.axes = (first, second, normal)
            self.centre = centre
            self.plate = plate
        }

        func local(_ point: Point<3, Double>) -> (x: Double, y: Double, z: Double) {
            let offset = point.coordinates - centre
            return (offset.dot(axes.first), offset.dot(axes.second), offset.dot(axes.normal))
        }

        func gradients(at point: Point<2, Double>) -> (values: [Double], x: [Double], y: [Double], area: Double) {
            let shape = Galerkin.Reference.Quadrilateral.shape(at: point)
            let jacobian = Galerkin.Jacobian(shape, corners: plate.corners)
            let (x, y) = jacobian.gradients(shape)
            return (shape.values, x, y, jacobian.determinant)
        }

        func reference(x: Double, y: Double) -> Point<2, Double> {
            var xi = 0.0
            var eta = 0.0
            for _ in 0..<20 {
                let shape = Galerkin.Reference.Quadrilateral.shape(at: Point(x: xi, y: eta))
                let jacobian = Galerkin.Jacobian(shape, corners: plate.corners)
                var px = 0.0
                var py = 0.0
                for (value, corner) in zip(shape.values, plate.corners) {
                    px += value * corner.x
                    py += value * corner.y
                }
                let (dx, dy) = (x - px, y - py)
                let det = jacobian.determinant
                let dxi = (jacobian.eta.y * dx - jacobian.eta.x * dy) / det
                let deta = (-jacobian.xi.y * dx + jacobian.xi.x * dy) / det
                xi += dxi
                eta += deta
                if Swift.abs(dxi) + Swift.abs(deta) < 1e-13 { break }
            }
            return Point(x: xi, y: eta)
        }
    }

    extension Acoustics.Shell.Facet {
        func matrices(
            thickness h: Double,
            material: Acoustics.Plate.Material
        ) -> (stiffness: [Double], mass: [Double]) {
            var k = [Double](repeating: 0, count: 576)
            var m = [Double](repeating: 0, count: 576)
            let (bending, inertia) = plate.matrices(thickness: Space.Physical.metres(h), material: material)
            let place = [(2, 1.0), (4, 1.0), (3, -1.0)]
            for a in (0..<12) {
                let (ra, sa) = place[a % 3]
                let row = 6 * (a / 3) + ra
                for b in (0..<12) {
                    let (rb, sb) = place[b % 3]
                    let column = 6 * (b / 3) + rb
                    k[24 * row + column] += sa * sb * bending[12 * a + b]
                    m[24 * row + column] += sa * sb * inertia[12 * a + b]
                }
            }
            let ex = material.young.x.underlying
            let ey = material.young.y.underlying
            let nxy = material.poisson.underlying
            let denominator = 1 - nxy * nxy * ey / ex
            let q11 = h * ex / denominator
            let q12 = h * nxy * ey / denominator
            let q22 = h * ey / denominator
            let q66 = h * material.shear.xy.underlying
            let penalty = Self.drilling * q66
            let rho = material.density.underlying
            for (point, weight) in zip(Self.quadrature.points, Self.quadrature.weights) {
                let g = gradients(at: point)
                let dA = weight * g.area
                var ex = [Double](repeating: 0, count: 24)
                var ey = ex
                var gxy = ex
                var drill = ex
                for i in (0..<4) {
                    ex[6 * i] = g.x[i]
                    ey[6 * i + 1] = g.y[i]
                    gxy[6 * i] = g.y[i]
                    gxy[6 * i + 1] = g.x[i]
                    drill[6 * i + 5] = g.values[i]
                    drill[6 * i] = 0.5 * g.y[i]
                    drill[6 * i + 1] = -0.5 * g.x[i]
                }
                for a in (0..<24) {
                    guard ex[a] != 0 || ey[a] != 0 || gxy[a] != 0 || drill[a] != 0 else { continue }
                    let nx = q11 * ex[a] + q12 * ey[a]
                    let ny = q12 * ex[a] + q22 * ey[a]
                    let nxy = q66 * gxy[a]
                    let p = penalty * drill[a]
                    for b in (0..<24) {
                        k[24 * a + b] += dA * (nx * ex[b] + ny * ey[b] + nxy * gxy[b] + p * drill[b])
                    }
                }
                for i in (0..<4) {
                    for j in (0..<4) {
                        let nn = dA * g.values[i] * g.values[j]
                        m[24 * (6 * i) + 6 * j] += rho * h * nn
                        m[24 * (6 * i + 1) + 6 * j + 1] += rho * h * nn
                        m[24 * (6 * i + 5) + 6 * j + 5] += rho * h * h * h / 12 * nn
                    }
                }
            }
            return (k, m)
        }
    }

    extension Acoustics.Shell.Facet {
        typealias Piece = (from: (Double, Double), to: (Double, Double), share: Double)

        typealias Strains = (values: [Double], axial: [Double], curvature: [Double], twist: [Double], shear: [Double])

        func clip(_ start: Point<3, Double>, _ end: Point<3, Double>) -> Piece? {
            let a = local(start)
            let b = local(end)
            var low = 0.0
            var high = 1.0
            let corners = plate.corners
            let size = (corners[2].coordinates - corners[0].coordinates).length
            let tolerance = 1e-9 * size
            var along = false
            for index in 0..<4 {
                let p = corners[index]
                let q = corners[(index + 1) % 4]
                let nx = -(q.y - p.y)
                let ny = q.x - p.x
                let length = (nx * nx + ny * ny).squareRoot()
                let start = (nx * (a.x - p.x) + ny * (a.y - p.y)) / length
                let rate = (nx * (b.x - a.x) + ny * (b.y - a.y)) / length
                if Swift.abs(rate) < tolerance {
                    if start < -tolerance { return nil }
                    if start < tolerance { along = true }
                    continue
                }
                let t = -start / rate
                if rate > 0 { low = Swift.max(low, t) } else { high = Swift.min(high, t) }
            }
            guard high - low > 1e-12 else { return nil }
            let from = (a.x.interpolated(to: b.x, at: low), a.y.interpolated(to: b.y, at: low))
            let to = (a.x.interpolated(to: b.x, at: high), a.y.interpolated(to: b.y, at: high))
            return (from, to, along ? 0.5 : 1)
        }

        func bar(_ bar: Acoustics.Shell.Bar, thickness h: Double) -> (stiffness: [Double], mass: [Double])? {
            guard let piece = clip(bar.start, bar.end) else { return nil }
            let dx = piece.to.0 - piece.from.0
            let dy = piece.to.1 - piece.from.1
            let length = (dx * dx + dy * dy).squareRoot()
            guard length > 0 else { return nil }
            let (sx, sy) = (dx / length, dy / length)
            let b = bar.width.underlying
            let t = bar.height.underlying
            let sign: Double = bar.side.dot(axes.normal) < 0 ? -1 : 1
            let e = sign * (h + t) / 2
            let area = b * t
            let own = b * t * t * t / 12
            let (thin, deep) = (Swift.min(b, t), Swift.max(b, t))
            let r = thin / deep
            let torsion = deep * thin * thin * thin * (1.0 / 3 - 0.21 * r * (1 - r * r * r * r / 12))
            let young = bar.material.young.x.underlying
            let shear = bar.material.shear.xz.underlying
            let twist = bar.material.shear.xy.underlying
            let rho = bar.material.density.underlying
            var k = [Double](repeating: 0, count: 576)
            var m = [Double](repeating: 0, count: 576)
            func add(_ matrix: inout [Double], _ row: [Double], _ scale: Double) {
                for a in (0..<24) {
                    guard row[a] != 0 else { continue }
                    for c in (0..<24) {
                        guard row[c] != 0 else { continue }
                        matrix[24 * a + c] += scale * row[a] * row[c]
                    }
                }
            }
            func rows(at s: Double) -> Strains {
                let point = reference(x: piece.from.0 + s * dx, y: piece.from.1 + s * dy)
                let g = gradients(at: point)
                var axial = [Double](repeating: 0, count: 24)
                var curvature = axial
                var turning = axial
                var shearing = axial
                for i in (0..<4) {
                    let along = sx * g.x[i] + sy * g.y[i]
                    axial[6 * i] = sx * along
                    axial[6 * i + 1] = sy * along
                    curvature[6 * i + 4] = sx * along
                    curvature[6 * i + 3] = -sy * along
                    turning[6 * i + 3] = sx * along
                    turning[6 * i + 4] = sy * along
                    shearing[6 * i + 2] = along
                    shearing[6 * i + 4] = g.values[i] * sx
                    shearing[6 * i + 3] = -g.values[i] * sy
                }
                return (g.values, axial, curvature, turning, shearing)
            }
            let rule = Galerkin.Quadrature<1, Double>.gauss(count: Cardinal(UInt(3)))
            for (node, weight) in zip(rule.nodes, rule.weights) {
                let s = (node + 1) / 2
                let ds = piece.share * weight * length / 2
                let at = rows(at: s)
                var stretch = at.axial
                for a in (0..<24) { stretch[a] += e * at.curvature[a] }
                add(&k, stretch, ds * young * area)
                add(&k, at.curvature, ds * young * own)
                add(&k, at.twist, ds * twist * torsion)
                var mx = [Double](repeating: 0, count: 24)
                var my = mx
                var mz = mx
                for i in (0..<4) {
                    let n = at.values[i]
                    mx[6 * i] = n
                    mx[6 * i + 4] = e * n
                    my[6 * i + 1] = n
                    my[6 * i + 3] = -e * n
                    mz[6 * i + 2] = n
                }
                add(&m, mx, ds * rho * area)
                add(&m, my, ds * rho * area)
                add(&m, mz, ds * rho * area)
            }
            let middle = rows(at: 0.5)
            add(&k, middle.shear, piece.share * length * 5.0 / 6 * shear * area)
            return (k, m)
        }
    }

    extension Acoustics.Shell.Facet {
        func turned(_ matrix: [Double]) -> [Double] {
            let rows = [axes.first, axes.second, axes.normal]
            var r = [Double](repeating: 0, count: 9)
            for i in (0..<3) {
                r[3 * i] = rows[i].x
                r[3 * i + 1] = rows[i].y
                r[3 * i + 2] = rows[i].z
            }
            var at = [Double](repeating: 0, count: 576)
            for row in (0..<24) {
                for block in (0..<8) {
                    for j in (0..<3) {
                        var sum = 0.0
                        for i in (0..<3) { sum += matrix[24 * row + 3 * block + i] * r[3 * i + j] }
                        at[24 * row + 3 * block + j] = sum
                    }
                }
            }
            var result = [Double](repeating: 0, count: 576)
            for block in (0..<8) {
                for j in (0..<3) {
                    for column in (0..<24) {
                        var sum = 0.0
                        for i in (0..<3) { sum += r[3 * i + j] * at[24 * (3 * block + i) + column] }
                        result[24 * (3 * block + j) + column] = sum
                    }
                }
            }
            return result
        }
    }
#endif

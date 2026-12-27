#if Shell
    internal import Galerkin
    internal import Standard_Library_Extensions

    extension Acoustics.Shell {
        internal struct Facet {
            let corners: [Int]
            let axes: (first: Vector<3, Double>, second: Vector<3, Double>, normal: Vector<3, Double>)
            let centre: Vector<3, Double>
            let flat: [4 of Point<2, Double>]
            let plate: Acoustics.Plate.Element
        }
    }

    extension Acoustics.Shell.Facet {

        static let quadrature = Galerkin.Reference.Quadrilateral.quadrature(degree: 3, Double.self)

        static let drilling = 1e-3

        init?(corners: [Int], positions: [Point<3, Double>], grain: Vector<3, Double>) {
            guard positions.count == 4 else { return nil }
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
            func flattened(_ position: Point<3, Double>) -> Point<2, Double> {
                let offset = position.coordinates - centre
                return Point(x: offset.dot(first), y: offset.dot(second))
            }
            let flat: [4 of Point<2, Double>] = [
                flattened(positions[0]), flattened(positions[1]), flattened(positions[2]), flattened(positions[3]),
            ]
            guard let plate = Acoustics.Plate.Element([flat[0], flat[1], flat[2], flat[3]]), plate.determinant > 0 else {
                return nil
            }
            self.corners = corners
            self.axes = (first, second, normal)
            self.centre = centre
            self.flat = flat
            self.plate = plate
        }

        func local(_ point: Point<3, Double>) -> (x: Double, y: Double, z: Double) {
            let offset = point.coordinates - centre
            return (offset.dot(axes.first), offset.dot(axes.second), offset.dot(axes.normal))
        }

        func gradients(
            at point: Point<2, Double>
        ) -> (values: [4 of Double], x: [4 of Double], y: [4 of Double], area: Double) {
            let shape = Galerkin.Reference.Quadrilateral.shape(at: point)
            let jacobian = Galerkin.Jacobian(shape, corners: plate.corners)
            let slopes = jacobian.gradients(shape)
            var values = [4 of Double](repeating: 0)
            var x = values
            var y = values
            var corners = zip(shape.values, zip(slopes.x, slopes.y)).makeIterator()
            for i in (0..<4) {
                if let (value, slope) = corners.next() {
                    values[i] = value
                    x[i] = slope.0
                    y[i] = slope.1
                }
            }
            return (values, x, y, jacobian.determinant)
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
                if dxi.magnitude + deta.magnitude < 1e-13 { break }
            }
            return Point(x: xi, y: eta)
        }
    }

    extension Acoustics.Shell.Facet {
        func add(
            thickness h: Double,
            material: Acoustics.Plate.Material,
            stiffness k: inout [576 of Double],
            mass m: inout [576 of Double]
        ) {
            let (bending, inertia) = plate.matrices(thickness: Space.Physical.metres(h), material: material)
            var entries = zip(bending, inertia).makeIterator()
            for i in (0..<4) {
                for p in (0..<3) {
                    let row = 6 * i + 2 + 2 * p % 3
                    for j in (0..<4) {
                        for q in (0..<3) {
                            let column = 6 * j + 2 + 2 * q % 3
                            let sign: Double = (p == 2) == (q == 2) ? 1 : -1
                            if let entry = entries.next() {
                                k[24 * row + column] += sign * entry.0
                                m[24 * row + column] += sign * entry.1
                            }
                        }
                    }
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
                var ex = [24 of Double](repeating: 0)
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
                for i in (0..<4) {
                    for component in (0..<3) {
                        let a = 6 * i + component + 3 * (component / 2)
                        let nx = q11 * ex[a] + q12 * ey[a]
                        let ny = q12 * ex[a] + q22 * ey[a]
                        let nxy = q66 * gxy[a]
                        let p = penalty * drill[a]
                        for b in (0..<24) {
                            k[24 * a + b] += dA * (nx * ex[b] + ny * ey[b] + nxy * gxy[b] + p * drill[b])
                        }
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
        }
    }

    extension Acoustics.Shell.Facet {
        typealias Piece = (from: (Double, Double), direction: (Double, Double), length: Double, share: Double)

        typealias Strains = (
            values: [4 of Double], axial: [24 of Double], curvature: [24 of Double], twist: [24 of Double], shear: [24 of Double]
        )

        func clip(_ start: Point<3, Double>, _ end: Point<3, Double>) -> Piece? {
            let a = local(start)
            let b = local(end)
            var low = 0.0
            var high = 1.0
            let size = (flat[2].coordinates - flat[0].coordinates).length
            let tolerance = 1e-9 * size
            var along = false
            for index in 0..<4 {
                let p = flat[index]
                let q = flat[(index + 1) % 4]
                let nx = -(q.y - p.y)
                let ny = q.x - p.x
                let length = (nx * nx + ny * ny).squareRoot()
                let start = (nx * (a.x - p.x) + ny * (a.y - p.y)) / length
                let rate = (nx * (b.x - a.x) + ny * (b.y - a.y)) / length
                if rate.magnitude < tolerance {
                    if start < -tolerance { return nil }
                    if start < tolerance { along = true }
                    continue
                }
                let t = -start / rate
                if rate > 0 { low = Swift.max(low, t) } else { high = Swift.min(high, t) }
            }
            let (dx, dy) = (b.x - a.x, b.y - a.y)
            let whole = (dx * dx + dy * dy).squareRoot()
            let length = (high - low) * whole
            guard length > 0 else { return nil }
            let from = (a.x.interpolated(to: b.x, at: low), a.y.interpolated(to: b.y, at: low))
            return (from, (dx / whole, dy / whole), length, along ? 0.5 : 1)
        }

        func add(
            _ bar: Acoustics.Shell.Bar,
            thickness h: Double,
            stiffness k: inout [576 of Double],
            mass m: inout [576 of Double]
        ) {
            guard let piece = clip(bar.start, bar.end) else { return }
            let length = piece.length
            let (sx, sy) = piece.direction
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
            func add(_ matrix: inout [576 of Double], _ row: [24 of Double], _ scale: Double) {
                for a in (0..<24) {
                    guard row[a] != 0 else { continue }
                    for c in (0..<24) {
                        guard row[c] != 0 else { continue }
                        matrix[24 * a + c] += scale * row[a] * row[c]
                    }
                }
            }
            func rows(at s: Double) -> Strains {
                let point = reference(x: piece.from.0 + s * length * sx, y: piece.from.1 + s * length * sy)
                let g = gradients(at: point)
                var axial = [24 of Double](repeating: 0)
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
                var mx = [24 of Double](repeating: 0)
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
        }
    }

    extension Acoustics.Shell.Facet {
        func turn(_ matrix: inout [576 of Double]) {
            let (u, v, w) = axes
            for row in (0..<24) {
                for block in (0..<8) {
                    let place = 24 * row + 3 * block
                    let (a, b, c) = (matrix[place], matrix[place + 1], matrix[place + 2])
                    matrix[place] = a * u.x + b * v.x + c * w.x
                    matrix[place + 1] = a * u.y + b * v.y + c * w.y
                    matrix[place + 2] = a * u.z + b * v.z + c * w.z
                }
            }
            for block in (0..<8) {
                for column in (0..<24) {
                    let place = 72 * block + column
                    let (a, b, c) = (matrix[place], matrix[place + 24], matrix[place + 48])
                    matrix[place] = u.x * a + v.x * b + w.x * c
                    matrix[place + 24] = u.y * a + v.y * b + w.y * c
                    matrix[place + 48] = u.z * a + v.z * b + w.z * c
                }
            }
        }
    }
#endif

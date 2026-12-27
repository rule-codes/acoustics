#if Radiation
    internal import Complex
    internal import Galerkin
    internal import Numeric

    extension Acoustics.Radiation {
        struct Kernel {
            let k: Double
        }
    }

    extension Acoustics.Radiation.Kernel {

        static let rule = Galerkin.Reference.Triangle.quadrature(degree: 4, Double.self)
        static let centred = Galerkin.Reference.Triangle.quadrature(degree: 8, around: Point(x: 1.0 / 3, y: 1.0 / 3))

        func phase(_ distance: Double) -> Complex.Number<Double> {
            Complex.Number(Double.cos(k * distance), Double.sin(k * distance))
        }

        func integrals(from x: Vector<3, Double>, over source: Source) -> Integrals {
            var sums = Integrals()
            func rule(_ p: Acoustics.Radiation.Corners<Point<2, Double>>, share: Double) {
                for sample in Self.rule.samples {
                    let reference = sample.point
                    let xi = p.a.x + reference.x * (p.b.x - p.a.x) + reference.y * (p.c.x - p.a.x)
                    let eta = p.a.y + reference.x * (p.b.y - p.a.y) + reference.y * (p.c.y - p.a.y)
                    add(
                        from: x,
                        at: source.point(xi, eta),
                        velocity: source.velocity(xi, eta),
                        weight: sample.weight * share * source.determinant,
                        normal: source.normal,
                        to: &sums
                    )
                }
            }
            func piece(_ p: Acoustics.Radiation.Corners<Point<2, Double>>, share: Double, size: Double, splits: Int) {
                let centroid = source.point((p.a.x + p.b.x + p.c.x) / 3, (p.a.y + p.b.y + p.c.y) / 3)
                guard splits != 0 && (x - centroid).length < 2 * size else { return rule(p, share: share) }
                func middle(_ p: Point<2, Double>, _ q: Point<2, Double>) -> Point<2, Double> {
                    Point(x: (p.x + q.x) / 2, y: (p.y + q.y) / 2)
                }
                let ab = middle(p.a, p.b)
                let bc = middle(p.b, p.c)
                let ca = middle(p.c, p.a)
                piece(.init(a: p.a, b: ab, c: ca), share: share / 4, size: size / 2, splits: splits &- 1)
                piece(.init(a: ab, b: p.b, c: bc), share: share / 4, size: size / 2, splits: splits &- 1)
                piece(.init(a: ca, b: bc, c: p.c), share: share / 4, size: size / 2, splits: splits &- 1)
                piece(.init(a: bc, b: ca, c: ab), share: share / 4, size: size / 2, splits: splits &- 1)
            }
            let whole = Acoustics.Radiation.Corners(
                a: Point(x: 0.0, y: 0.0),
                b: Point(x: 1.0, y: 0.0),
                c: Point(x: 0.0, y: 1.0)
            )
            piece(whole, share: 1, size: source.size, splits: 8)
            return sums
        }

        func add(
            from x: Vector<3, Double>,
            at y: Vector<3, Double>,
            velocity v: Double,
            weight: Double,
            normal: Vector<3, Double>,
            to sums: inout Integrals
        ) {
            let r = x - y
            let distance = r.length
            let g = phase(distance) * Complex.Real(weight / (4 * Double.pi * distance))
            sums.single += g * Complex.Real(v)
            let slope = Complex.Number(1, -k * distance) * Complex.Real(r.dot(normal) / (distance * distance))
            sums.double += g * slope
        }

        func integrals(centredOn source: Source) -> Integrals {
            let x = source.centroid
            let mean = (source.velocity.a + source.velocity.b + source.velocity.c) / 3
            let fourPi = 4 * Double.pi
            var single = Complex.Number<Double>(mean * Self.inverse(over: source.corners, from: x) / fourPi)
            for sample in Self.centred.samples {
                let reference = sample.point
                let distance = (x - source.point(reference.x, reference.y)).length
                let w = sample.weight * source.determinant
                let v = source.velocity(reference.x, reference.y)
                let e = phase(distance)
                single += (e - Complex.Number<Double>.one) * Complex.Real(w * mean / (fourPi * distance))
                single += e * Complex.Real(w * (v - mean) / (fourPi * distance))
            }
            return Integrals(single: single, double: .zero)
        }

        static func inverse(
            over corners: Acoustics.Radiation.Corners<Vector<3, Double>>,
            from x: Vector<3, Double>
        ) -> Double {
            func edge(_ a: Vector<3, Double>, _ b: Vector<3, Double>) -> Double {
                let tangent = (b - a).scaled(by: 1 / (b - a).length)
                let s1 = (a - x).dot(tangent)
                let s2 = (b - x).dot(tangent)
                let h = ((a - x) - tangent.scaled(by: s1)).length
                return h * (asinh(s2 / h) - asinh(s1 / h))
            }
            return edge(corners.a, corners.b) + edge(corners.b, corners.c) + edge(corners.c, corners.a)
        }

        static func asinh(_ value: Double) -> Double {
            let magnitude = value.magnitude
            let result = Double.log(magnitude + (magnitude * magnitude + 1).squareRoot())
            return value < 0 ? -result : result
        }
    }
#endif

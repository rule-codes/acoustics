#if Radiation
    public import Complex

    extension Acoustics.Radiation {
        struct Solution {
            let pressure: [Complex.Number<Double>]

            init(_ body: Body, wavenumber k: Double, velocity: [Velocity.Value<Double>]) throws(Acoustics.Radiation.Error) {
                let kernel = Kernel(k: k)
                let n = body.faces.count
                let sources = body.faces.map { face in
                    Kernel.Source(
                        corners: face.corners,
                        normal: face.normal,
                        velocity: face.vertices.map { velocity[$0].underlying }
                    )
                }
                let baffled = body.mounting == .baffled
                let images = baffled ? sources.map { $0.image } : []
                func row(_ x: Vector<3, Double>, own: Int?) -> [Kernel.Integrals] {
                    (0..<n).map { j in
                        let sums =
                            j == own ? kernel.integrals(centredOn: sources[j]) : kernel.integrals(from: x, over: sources[j])
                        guard baffled else { return sums }
                        guard !body.faces[j].planar else {
                            return Kernel.Integrals(single: sums.single + sums.single, double: .zero)
                        }
                        return sums + kernel.integrals(from: x, over: images[j])
                    }
                }
                var matrix = Dense(rows: n + body.interior.count, columns: n)
                var right = [Complex.Number<Double>](repeating: .zero, count: n + body.interior.count)
                for i in (0..<n) {
                    let sums = row(body.faces[i].centroid, own: i)
                    for j in (0..<n) {
                        matrix[i, j] = -sums[j].double
                        right[i] -= sums[j].single
                    }
                    matrix[i, i] += Complex.Number(baffled && body.faces[i].planar ? 1 : 0.5)
                }
                for (index, point) in body.interior.enumerated() {
                    let sums = row(point, own: nil)
                    for j in (0..<n) {
                        matrix[n + index, j] = sums[j].double
                        right[n + index] += sums[j].single
                    }
                }
                guard let pressure = matrix.solve(right) else { throw .singular }
                self.pressure = pressure
            }
        }
    }
#endif

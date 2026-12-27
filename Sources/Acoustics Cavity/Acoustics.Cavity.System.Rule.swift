#if Cavity
    import Acoustics
    import Eigen
    internal import Galerkin
    internal import Standard_Library_Extensions

    extension Acoustics.Cavity.System {
        struct Rule<let Count: Int> {
            let samples: [(shape: Galerkin.Shape<3, Count, Double>, weight: Double)]
        }
    }

    extension Acoustics.Cavity.System.Rule {
        func solids(_ cell: [Int], among points: [Point<3, Double>]) -> [Galerkin.Jacobian<Double>.Solid]? {
            let corners = cell.compactMap { $0 >= 0 && $0 < points.count ? points[$0] : nil }
            guard cell.count == corners.count, let corners = [Count of Point<3, Double>](corners) else { return nil }
            return samples.map { Galerkin.Jacobian.Solid($0.shape, corners: corners) }
        }

        func matrices(
            _ cell: [Int],
            mirrored: [Int],
            among points: [Point<3, Double>]
        ) -> (corners: [Int], stiffness: [Double], mass: [Double])? {
            guard var solids = solids(cell, among: points) else { return nil }
            var corners = cell
            if solids.allSatisfy({ $0.determinant < 0 }), let turned = self.solids(mirrored, among: points) {
                corners = mirrored
                solids = turned
            }
            guard solids.allSatisfy({ $0.determinant > 0 }) else { return nil }
            let terms = zip(samples, solids).map { sample, solid in
                (
                    volume: sample.weight * solid.determinant,
                    values: sample.shape.values,
                    gradient: solid.gradients(sample.shape)
                )
            }
            var k: [Double] = []
            var m: [Double] = []
            k.reserveCapacity(Count &* Count)
            m.reserveCapacity(Count &* Count)
            for a in Finite.Ordinal<Count>.allCases {
                for b in Finite.Ordinal<Count>.allCases {
                    var stiffness = 0.0
                    var mass = 0.0
                    if a.underlying <= b.underlying {
                        for (volume, values, slope) in terms {
                            let x = slope.x[a] * slope.x[b]
                            let y = slope.y[a] * slope.y[b]
                            let z = slope.z[a] * slope.z[b]
                            stiffness += volume * (x + y + z)
                            mass += volume * values[a] * values[b]
                        }
                    }
                    k.append(stiffness)
                    m.append(mass)
                }
            }
            return (corners, k, m)
        }
    }
#endif

#if Radiation
    import Complex
    internal import Galerkin
    internal import Numeric

    extension Acoustics.Radiation.Kernel {

        struct Source {
            let corners: Acoustics.Radiation.Corners<Vector<3, Double>>
            let normal: Vector<3, Double>
            let velocity: Acoustics.Radiation.Corners<Double>
            let ab: Vector<3, Double>
            let ac: Vector<3, Double>
            let determinant: Double
            let centroid: Vector<3, Double>
            let size: Double

            init(
                corners: Acoustics.Radiation.Corners<Vector<3, Double>>,
                normal: Vector<3, Double>,
                velocity: Acoustics.Radiation.Corners<Double>
            ) {
                self.corners = corners
                self.normal = normal
                self.velocity = velocity
                self.ab = corners.b - corners.a
                self.ac = corners.c - corners.a
                self.determinant = ab.cross(ac).length
                self.centroid = (corners.a + corners.b + corners.c).scaled(by: 1.0 / 3)
                self.size = Swift.max(ab.length, ac.length, (corners.c - corners.b).length)
            }
        }
    }

    extension Acoustics.Radiation.Kernel.Source {
        var image: Self {
            Self(
                corners: corners.map { Vector(x: $0.x, y: $0.y, z: -$0.z) },
                normal: Vector(x: normal.x, y: normal.y, z: -normal.z),
                velocity: velocity
            )
        }

        func point(_ xi: Double, _ eta: Double) -> Vector<3, Double> {
            corners.a + ab.scaled(by: xi) + ac.scaled(by: eta)
        }

        func velocity(_ xi: Double, _ eta: Double) -> Double {
            (1 - xi - eta) * velocity.a + xi * velocity.b + eta * velocity.c
        }
    }

    extension Acoustics.Radiation.Kernel.Source: Sendable {}
#endif

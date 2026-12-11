#if Radiation
    import Complex
    internal import Galerkin
    internal import Numeric

    extension Acoustics.Radiation.Kernel {

        struct Source {
            let corners: [Vector<3, Double>]
            let normal: Vector<3, Double>
            let velocity: [Double]
            let ab: Vector<3, Double>
            let ac: Vector<3, Double>
            let determinant: Double
            let centroid: Vector<3, Double>
            let size: Double

            init(corners: [Vector<3, Double>], normal: Vector<3, Double>, velocity: [Double]) {
                self.corners = corners
                self.normal = normal
                self.velocity = velocity
                self.ab = corners[1] - corners[0]
                self.ac = corners[2] - corners[0]
                self.determinant = ab.cross(ac).length
                self.centroid = (corners[0] + corners[1] + corners[2]).scaled(by: 1.0 / 3)
                self.size = Swift.max(ab.length, ac.length, (corners[2] - corners[1]).length)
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
            corners[0] + ab.scaled(by: xi) + ac.scaled(by: eta)
        }

        func velocity(_ xi: Double, _ eta: Double) -> Double {
            (1 - xi - eta) * velocity[0] + xi * velocity[1] + eta * velocity[2]
        }
    }
#endif

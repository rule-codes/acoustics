#if Radiation
    import Complex
    internal import Galerkin
    internal import Numeric

    extension Acoustics.Radiation.Kernel {

        /// A face as the integrals see it: its corners, its normal, and the velocity at each corner.
        struct Source {
            let corners: [Vector<3, Double>]
            let normal: Vector<3, Double>
            let velocity: [Double]
            /// The edges from the first corner to the second and to the third.
            let ab: Vector<3, Double>
            let ac: Vector<3, Double>
            /// Twice the area: the map's determinant from the reference triangle.
            let determinant: Double
            let centroid: Vector<3, Double>
            /// The longest edge.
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

            /// Its mirror image in the plane z = 0.
            var image: Self {
                Self(
                    corners: corners.map { Vector(x: $0.x, y: $0.y, z: -$0.z) },
                    normal: Vector(x: normal.x, y: normal.y, z: -normal.z),
                    velocity: velocity
                )
            }

            /// The point at (ξ, η) on the reference triangle.
            func point(_ xi: Double, _ eta: Double) -> Vector<3, Double> {
                corners[0] + ab.scaled(by: xi) + ac.scaled(by: eta)
            }

            /// The velocity at (ξ, η), linear between the corners.
            func velocity(_ xi: Double, _ eta: Double) -> Double {
                (1 - xi - eta) * velocity[0] + xi * velocity[1] + eta * velocity[2]
            }
        }
    }
#endif

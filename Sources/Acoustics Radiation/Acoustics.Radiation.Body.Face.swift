#if Radiation
    import Mesh

    extension Acoustics.Radiation.Body {
        /// A flat triangle of the surface.
        struct Face {
            /// The mesh's vertices at its corners.
            let vertices: [Int]
            /// Its corners in metres, counterclockwise seen from the air.
            let corners: [Vector<3, Double>]
            /// The unit normal, into the air.
            let normal: Vector<3, Double>
            let area: Double
            let centroid: Vector<3, Double>
            /// Its longest edge.
            let diameter: Double
            /// Whether it lies in the baffle's plane.
            let planar: Bool

            init(vertices: [Int], corners: [Vector<3, Double>]) {
                self.vertices = vertices
                self.corners = corners
                let cross = (corners[1] - corners[0]).cross(corners[2] - corners[0])
                let length = cross.length
                self.area = length / 2
                self.normal = length > 0 ? cross.scaled(by: 1 / length) : .zero
                self.centroid = (corners[0] + corners[1] + corners[2]).scaled(by: 1.0 / 3)
                self.diameter = Swift.max(
                    (corners[1] - corners[0]).length,
                    (corners[2] - corners[1]).length,
                    (corners[0] - corners[2]).length
                )
                self.planar = corners.allSatisfy { $0.z == 0 }
            }

            /// How far from `origin` along the unit `direction` the ray meets this face, if it does (Möller and
            /// Trumbore, 1997).
            func hit(from origin: Vector<3, Double>, along direction: Vector<3, Double>) -> Double? {
                let ab = corners[1] - corners[0]
                let ac = corners[2] - corners[0]
                let p = direction.cross(ac)
                let determinant = ab.dot(p)
                guard Swift.abs(determinant) > 1e-14 * ab.length * ac.length else { return nil }
                let offset = origin - corners[0]
                let u = offset.dot(p) / determinant
                guard u >= 0, u <= 1 else { return nil }
                let q = offset.cross(ab)
                let v = direction.dot(q) / determinant
                guard v >= 0, u + v <= 1 else { return nil }
                let distance = ac.dot(q) / determinant
                return distance > 0 ? distance : nil
            }

            var reversed: Self {
                Self(vertices: [vertices[0], vertices[2], vertices[1]], corners: [corners[0], corners[2], corners[1]])
            }
        }
    }
    extension Acoustics.Radiation.Body.Face: Sendable {}
#endif

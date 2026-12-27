#if Radiation
    import Mesh

    extension Acoustics.Radiation.Body {
        struct Face {
            let vertices: Acoustics.Radiation.Corners<Int>
            let corners: Acoustics.Radiation.Corners<Vector<3, Double>>
            let normal: Vector<3, Double>
            let area: Double
            let centroid: Vector<3, Double>
            let diameter: Double
            let planar: Bool

            init(
                vertices: Acoustics.Radiation.Corners<Int>,
                corners: Acoustics.Radiation.Corners<Vector<3, Double>>
            ) {
                self.vertices = vertices
                self.corners = corners
                let ab = corners.b - corners.a
                let ac = corners.c - corners.a
                let cross = ab.cross(ac)
                let length = cross.length
                self.area = length / 2
                self.normal = length > 0 ? cross.scaled(by: 1 / length) : .zero
                self.centroid = (corners.a + corners.b + corners.c).scaled(by: 1.0 / 3)
                self.diameter = Swift.max(ab.length, (corners.c - corners.b).length, ac.length)
                self.planar = corners.a.z == 0 && corners.b.z == 0 && corners.c.z == 0
            }
        }
    }

    extension Acoustics.Radiation.Body.Face {
        var reversed: Self { Self(vertices: vertices.reversed, corners: corners.reversed) }
    }
    extension Acoustics.Radiation.Body.Face: Sendable {}
#endif

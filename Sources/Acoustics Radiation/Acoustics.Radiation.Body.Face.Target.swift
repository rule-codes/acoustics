#if Radiation
    import Mesh

    extension Acoustics.Radiation.Body.Face {
        struct Target {
            let corner: Vector<3, Double>
            let ab: Vector<3, Double>
            let ac: Vector<3, Double>
            let grazing: Double
        }
    }

    extension Acoustics.Radiation.Body.Face.Target {
        init(_ corners: Acoustics.Radiation.Corners<Vector<3, Double>>) {
            let ab = corners.b - corners.a
            let ac = corners.c - corners.a
            self.init(corner: corners.a, ab: ab, ac: ac, grazing: 1e-14 * ab.length * ac.length)
        }

        @inline(always)
        func hit(from origin: Vector<3, Double>, along direction: Vector<3, Double>) -> Double? {
            let p = direction.cross(ac)
            let determinant = ab.dot(p)
            guard determinant.magnitude > grazing else { return nil }
            let offset = origin - corner
            let u = offset.dot(p) / determinant
            guard u >= 0, u <= 1 else { return nil }
            let q = offset.cross(ab)
            let v = direction.dot(q) / determinant
            guard v >= 0, u + v <= 1 else { return nil }
            let distance = ac.dot(q) / determinant
            return distance > 0 ? distance : nil
        }
    }
#endif

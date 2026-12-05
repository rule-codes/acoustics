#if Shell
    import Acoustics_Plate
    internal import Galerkin
    internal import Sparse

    extension Acoustics.Shell {
        /// A shell's stiffness and mass over its unknowns that are not held, and what turns an eigenvector back into a
        /// mode.
        internal struct System {
            let stiffness: Sparse.Symmetric<Double>
            let mass: Sparse.Symmetric<Double>
            /// For each vertex, the unknowns of its motion along x, y and z, or nil where held.
            let motion: [[Int?]]
        }
    }

    extension Acoustics.Shell.System {
        var order: Int { stiffness.order }
    }

    extension Acoustics.Shell.System {
        init(_ shell: Acoustics.Shell) throws(Acoustics.Shell.Error) {
            let points = shell.mesh.vertices
            var facets: [Acoustics.Shell.Facet] = []
            for (index, face) in shell.mesh.faces.enumerated() {
                let corners = face.vertices.map { Int(bitPattern: $0) }
                guard corners.count == 4,
                    let facet = Acoustics.Shell.Facet(corners: corners, points: points, grain: shell.grain)
                else { throw .face(index) }
                facets.append(facet)
            }
            if let stray = shell.materials.keys.first(where: { !facets.indices.contains($0) }) { throw .face(stray) }
            if let stray = shell.thicknesses.keys.first(where: { !facets.indices.contains($0) }) { throw .face(stray) }
            if let stray = shell.held.keys.first(where: { !points.indices.contains($0) }) { throw .vertex(stray) }
            for (index, bar) in shell.bars.enumerated() {
                let length = (bar.end.coordinates - bar.start.coordinates).length
                guard length > 0, bar.width.underlying > 0, bar.height.underlying > 0, bar.side.length > 0 else {
                    throw .bar(index)
                }
            }
            var used = [Bool](repeating: false, count: points.count)
            for facet in facets {
                for corner in facet.corners { used[corner] = true }
            }
            var held: [Int: Set<Int>] = [:]
            for (vertex, hold) in shell.held { held[vertex] = hold.components }
            for vertex in points.indices where !used[vertex] { held[vertex] = Set(0..<6) }
            let unknowns = Galerkin.Unknowns(vertices: Cardinal(UInt(points.count)), components: 6, held: held)
            var stiffness = Galerkin.Assembly<Double>(unknowns)
            var mass = stiffness
            for (index, facet) in facets.enumerated() {
                let h = (shell.thicknesses[index] ?? shell.thickness).underlying
                var (k, m) = facet.matrices(thickness: h, material: shell.materials[index] ?? shell.material)
                for bar in shell.bars {
                    guard let (kb, mb) = facet.bar(bar, thickness: h) else { continue }
                    (0..<576).forEach { entry in
                        k[entry] += kb[entry]
                        m[entry] += mb[entry]
                    }
                }
                stiffness.add(facet.turned(k), at: facet.corners)
                mass.add(facet.turned(m), at: facet.corners)
            }
            self.stiffness = stiffness.matrix
            self.mass = mass.matrix
            self.motion = points.indices.map { vertex in
                (0..<3).map { unknowns[Ordinal(UInt(vertex)), Ordinal(UInt($0))].map(Int.init(bitPattern:)) }
            }
        }

        /// The mode of an eigenpair: its frequency, its shape scaled so that the longest motion is one, and its mass at
        /// that scale.
        func mode(_ pair: Eigen.Pair<Double>) -> Acoustics.Shell.Mode {
            var shape = motion.map { components in
                let values = components.map { $0.map { pair.vector[$0] } ?? 0 }
                return Vector(x: values[0], y: values[1], z: values[2])
            }
            var peak = 0.0
            var sign = 1.0
            var largest = 0.0
            for motion in shape {
                peak = Swift.max(peak, motion.length)
                for component in [motion.x, motion.y, motion.z] where Swift.abs(component) > largest {
                    largest = Swift.abs(component)
                    sign = component < 0 ? -1 : 1
                }
            }
            if peak > 0 {
                shape = shape.map { $0.scaled(by: sign / peak) }
            }
            let frequency = Swift.max(pair.value, 0).squareRoot() / (2 * Double.pi)
            let mass = peak > 0 ? 1 / (peak * peak) : 0
            return Acoustics.Shell.Mode(frequency: Frequency.hertz(frequency), shape: shape, mass: Mass.kilograms(mass))
        }
    }
#endif

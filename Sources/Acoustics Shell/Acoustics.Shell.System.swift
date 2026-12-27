#if Shell
    import Acoustics_Plate
    internal import Galerkin
    internal import Sparse

    extension Acoustics.Shell {
        internal struct System {
            let stiffness: Sparse.Symmetric<Double>
            let mass: Sparse.Symmetric<Double>
            let motion: [[3 of Int]]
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
                guard
                    let facet = Acoustics.Shell.Facet(
                        corners: face.vertices.map { Int(bitPattern: $0) },
                        positions: face.vertices.map { points[unchecked: $0] },
                        grain: shell.grain
                    )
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
            var used: Set<Int> = []
            for facet in facets { used.formUnion(facet.corners) }
            var held: [Int: Set<Int>] = [:]
            for (vertex, hold) in shell.held { held[vertex] = hold.components }
            for vertex in points.indices where !used.contains(vertex) { held[vertex] = Set(0..<6) }
            let unknowns = Galerkin.Unknowns<6>(vertices: Cardinal(UInt(points.count)), held: held)
            var stiffness = Galerkin.Assembly<6, Double>(unknowns)
            var mass = stiffness
            for (index, facet) in facets.enumerated() {
                let h = (shell.thicknesses[index] ?? shell.thickness).underlying
                var k = [576 of Double](repeating: 0)
                var m = k
                facet.add(thickness: h, material: shell.materials[index] ?? shell.material, stiffness: &k, mass: &m)
                for bar in shell.bars { facet.add(bar, thickness: h, stiffness: &k, mass: &m) }
                facet.turn(&k)
                facet.turn(&m)
                do throws(Galerkin.Error) {
                    try stiffness.add((0..<576).map { k[$0] }, at: facet.corners)
                    try mass.add((0..<576).map { m[$0] }, at: facet.corners)
                } catch {
                    throw .face(index)
                }
            }
            self.stiffness = stiffness.matrix
            self.mass = mass.matrix
            let order = self.stiffness.order
            self.motion = (0..<points.count).map { vertex in
                var numbers = [3 of Int](repeating: order)
                for component in (0..<3) {
                    if let number = unknowns[Ordinal(UInt(vertex)), Ordinal(UInt(component))] {
                        numbers[component] = Int(bitPattern: number)
                    }
                }
                return numbers
            }
        }

        func mode(_ pair: Eigen.Pair<Double>) -> Acoustics.Shell.Mode {
            let vector = pair.vector
            func value(_ number: Int) -> Double {
                guard number >= 0, number < vector.count else { return 0 }
                return vector[number]
            }
            var shape = motion.map { Vector(x: value($0[0]), y: value($0[1]), z: value($0[2])) }
            var peak = 0.0
            var sign = 1.0
            var largest = 0.0
            for motion in shape {
                peak = Swift.max(peak, motion.length)
                for component in [motion.x, motion.y, motion.z] where component.magnitude > largest {
                    largest = component.magnitude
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

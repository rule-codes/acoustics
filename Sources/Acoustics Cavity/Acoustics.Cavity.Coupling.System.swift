#if Cavity
    import Acoustics
    import Eigen
    internal import Galerkin

    extension Acoustics.Cavity.Coupling {
        /// The coupled problem's stiffness and mass, and what turns an eigenvector back into a mode.
        internal struct System {
            let stiffness: Sparse.Symmetric<Double>
            let mass: Sparse.Symmetric<Double>
            /// Per wall mode, in order over the walls: its stiffness ω² m and loss factor.
            let wallStiffness: [Double]
            let wallLoss: [Double]
            /// How many amplitudes each wall has.
            let wallCounts: [Int]
            let openingCount: Int
            /// The volume each wall mode and each opening pushes out per unit of its amplitude.
            let swept: [Double]
            let density: Double
            let speed: Double
        }
    }

    extension Acoustics.Cavity.Coupling.System {
        var order: Int { stiffness.order }
    }

    extension Acoustics.Cavity.Coupling.System {
        init(
            _ air: Acoustics.Cavity.Modes,
            walls: [Acoustics.Cavity.Wall],
            openings: [Acoustics.Cavity.Opening]
        ) throws(Acoustics.Cavity.Error) {
            let cavity = air.cavity
            let points = cavity.vertices
            let density = air.air.density.underlying
            let speed = air.air.speed.underlying
            let modes = air.elements
            var size = 0.0
            if let first = points.first {
                var (low, high) = (first.coordinates, first.coordinates)
                for point in points {
                    low = Vector(x: Swift.min(low.x, point.x), y: Swift.min(low.y, point.y), z: Swift.min(low.z, point.z))
                    high = Vector(
                        x: Swift.max(high.x, point.x),
                        y: Swift.max(high.y, point.y),
                        z: Swift.max(high.z, point.z)
                    )
                }
                size = (high - low).length
            }
            let isStatic = modes.map { 2 * Double.pi * $0.frequency.underlying * size / speed < 1e-3 }
            guard openings.isEmpty || isStatic.contains(true) else { throw .opening }

            let square = Galerkin.Reference.Quadrilateral.quadrature(degree: 3, Double.self)
            let triangle = Galerkin.Reference.Triangle.quadrature(degree: 2, Double.self)
            let squareShapes = square.points.map { Galerkin.Reference.Quadrilateral.shape(at: $0) }
            let triangleShapes = triangle.points.map { Galerkin.Reference.Triangle.shape(at: $0) }

            var wallStiffness: [Double] = []
            var wallLoss: [Double] = []
            var wallMass: [Double] = []
            var swept: [Double] = []
            var coupling: [[Double]] = []
            for (index, wall) in walls.enumerated() {
                var weighted = [[Vector<3, Double>]](
                    repeating: [Vector<3, Double>](repeating: .zero, count: points.count),
                    count: modes.count
                )
                var area = [Vector<3, Double>](repeating: .zero, count: points.count)
                for face in wall.faces {
                    guard face.count == 4 || face.count == 3, face.allSatisfy({ points.indices.contains($0) }) else {
                        throw .wall(index)
                    }
                    let shapes = face.count == 4 ? squareShapes : triangleShapes
                    let weights = face.count == 4 ? square.weights : triangle.weights
                    let corners = face.map { points[$0] }
                    for (shape, weight) in zip(shapes, weights) {
                        let dS = Galerkin.Jacobian.Surface(shape, corners: corners).normal.scaled(by: weight)
                        for (a, vertex) in face.enumerated() {
                            let na = dS.scaled(by: shape.values[a])
                            area[vertex] += na
                            for (j, mode) in modes.enumerated() {
                                var pressure = 0.0
                                for (b, other) in face.enumerated() { pressure += shape.values[b] * mode.shape[other] }
                                weighted[j][vertex] += na.scaled(by: pressure)
                            }
                        }
                    }
                }
                for mode in wall.modes {
                    guard mode.displacement.count == points.count else { throw .wall(index) }
                    let omega = 2 * Double.pi * mode.frequency.underlying
                    wallMass.append(mode.mass.underlying)
                    wallStiffness.append(omega * omega * mode.mass.underlying)
                    wallLoss.append(mode.loss)
                    var volume = 0.0
                    for (d, s) in zip(mode.displacement, area) { volume += d.dot(s) }
                    swept.append(volume)
                    coupling.append(
                        weighted.map { row in
                            var sum = 0.0
                            for (d, w) in zip(mode.displacement, row) { sum += d.dot(w) }
                            return sum
                        }
                    )
                }
            }
            let walled = wallMass.count
            for opening in openings {
                swept.append(opening.area.underlying)
                wallMass.append(density * opening.area.underlying * opening.length.underlying)
            }
            let structural = wallMass.count
            let dynamic = modes.indices.filter { !isStatic[$0] }
            let order = structural + dynamic.count

            var stiffness: [Sparse.Symmetric<Double>.Entry] = []
            var mass: [Sparse.Symmetric<Double>.Entry] = []
            func entry(_ row: Int, _ column: Int, _ value: Double) -> Sparse.Symmetric<Double>.Entry {
                Sparse.Symmetric<Double>.Entry(Ordinal(UInt(row)), Ordinal(UInt(column)), value)
            }
            var uniform = [[Double]](repeating: [Double](repeating: 0, count: structural), count: structural)
            for j in modes.indices where isStatic[j] {
                let b = density * speed * speed / modes[j].volume.underlying
                let level = modes[j].shape.first ?? 1
                let g = (0..<structural).map { k in k < walled ? coupling[k][j] : swept[k] * level }
                (0..<structural).forEach { k in
                    (0..<structural).forEach { l in uniform[k][l] += b * g[k] * g[l] }
                }
            }
            var d = [[Double]](repeating: [Double](repeating: 0, count: dynamic.count), count: walled)
            for (column, j) in dynamic.enumerated() {
                let omega = 2 * Double.pi * modes[j].frequency.underlying
                let scale = (density * speed * speed / modes[j].volume.underlying).squareRoot() / omega
                (0..<walled).forEach { k in d[k][column] = coupling[k][j] * scale }
            }
            (0..<structural).forEach { k in
                (k..<structural).forEach { l in
                    let own = k == l && k < walled ? wallStiffness[k] : 0
                    let value = own + uniform[k][l]
                    if value != 0 { stiffness.append(entry(k, l, value)) }
                    var m = k == l ? wallMass[k] : 0
                    if k < walled && l < walled {
                        for column in dynamic.indices { m += d[k][column] * d[l][column] }
                    }
                    if m != 0 { mass.append(entry(k, l, m)) }
                }
                if k < walled {
                    for column in dynamic.indices where d[k][column] != 0 {
                        mass.append(entry(k, structural + column, d[k][column]))
                    }
                }
            }
            for (column, j) in dynamic.enumerated() {
                let omega = 2 * Double.pi * modes[j].frequency.underlying
                stiffness.append(entry(structural + column, structural + column, omega * omega))
                mass.append(entry(structural + column, structural + column, 1))
            }
            do throws(Sparse.Error) {
                self.stiffness = try Sparse.Symmetric(order: Cardinal(UInt(order)), entries: stiffness)
                self.mass = try Sparse.Symmetric(order: Cardinal(UInt(order)), entries: mass)
            } catch {
                throw .count
            }
            self.wallStiffness = wallStiffness
            self.wallLoss = wallLoss
            self.wallCounts = walls.map { $0.modes.count }
            self.openingCount = openings.count
            self.swept = swept
            self.density = density
            self.speed = speed
        }

        /// The mode of an eigenpair: its frequency, its shares scaled so that the largest amplitude of a wall mode or
        /// an opening is one, its mass at that scale, the volume it pushes out and its loss.
        func mode(_ pair: Eigen.Pair<Double>) -> Acoustics.Cavity.Coupling.Mode {
            let structural = swept.count
            var amplitudes = Array(pair.vector.prefix(structural))
            var peak = 0.0
            for value in amplitudes where Swift.abs(value) > Swift.abs(peak) { peak = value }
            if peak != 0 {
                for index in amplitudes.indices { amplitudes[index] /= peak }
            }
            let omega = Swift.max(pair.value, 0).squareRoot()
            let mass = peak != 0 ? 1 / (peak * peak) : 0
            var volume = 0.0
            for (share, swept) in zip(amplitudes, swept) { volume += share * swept }
            var own = 0.0
            for (index, (k, eta)) in zip(wallStiffness, wallLoss).enumerated() {
                own += eta * k * amplitudes[index] * amplitudes[index]
            }
            let loss: Double
            if mass > 0 && omega > 0 {
                loss = own / (omega * omega * mass) + density * omega * volume * volume / (4 * Double.pi * mass * speed)
            } else {
                loss = 0
            }
            var walls: [[Double]] = []
            var start = 0
            for count in wallCounts {
                walls.append(Array(amplitudes[start..<(start + count)]))
                start += count
            }
            return Acoustics.Cavity.Coupling.Mode(
                frequency: Frequency.hertz(omega / (2 * Double.pi)),
                mass: Mass.kilograms(mass),
                loss: loss,
                volume: Space::Space.Volume<Space.Physical>.amount(volume),
                walls: walls,
                openings: Array(amplitudes[start..<(start + openingCount)])
            )
        }
    }
#endif

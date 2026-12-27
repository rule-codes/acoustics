#if Cavity
    import Acoustics
    import Eigen

    extension Acoustics.Cavity.Coupling {
        internal struct System {
            let stiffness: Sparse.Symmetric<Double>
            let mass: Sparse.Symmetric<Double>
            let walls: [Acoustics.Cavity.Wall]
            let parts: [Acoustics.Cavity.Coupling.Part]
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
            func isStill(_ mode: Acoustics.Cavity.Mode) -> Bool {
                2 * Double.pi * mode.frequency.underlying * size / speed < 1e-3
            }
            let still = modes.filter { isStill($0) }
            let ringing = modes.filter { !isStill($0) }
            guard openings.isEmpty || !still.isEmpty else { throw .opening }
            let scales = ringing.map { mode in
                (density * speed * speed / mode.volume.underlying).squareRoot() / (2 * Double.pi * mode.frequency.underlying)
            }

            let rule = Acoustics.Cavity.Coupling.Rule(square: 3, triangle: 2)
            var parts: [Acoustics.Cavity.Coupling.Part] = []
            for (index, wall) in walls.enumerated() {
                guard
                    wall.faces.allSatisfy({ face in
                        (face.count == 4 || face.count == 3) && face.allSatisfy { points.indices.contains($0) }
                    }),
                    wall.modes.allSatisfy({ $0.displacement.count == points.count })
                else { throw .wall(index) }
                let samples = wall.faces.flatMap { rule.samples($0, corners: cavity.corners($0)) }
                func load(_ pressure: (Acoustics.Cavity.Coupling.Sample) -> Double) -> [Vector<3, Double>] {
                    var load = [Vector<3, Double>](repeating: .zero, count: points.count)
                    for sample in samples {
                        let pressure = pressure(sample)
                        for index in sample.corners.indices {
                            let corner = sample.corners[index]
                            load[corner.vertex] += sample.area.scaled(by: corner.value).scaled(by: pressure)
                        }
                    }
                    return load
                }
                func load(_ mode: Acoustics.Cavity.Mode) -> [Vector<3, Double>] {
                    let shape = mode.shape
                    return load { sample in
                        var pressure = 0.0
                        for index in sample.corners.indices {
                            let corner = sample.corners[index]
                            pressure += corner.value * shape[corner.vertex]
                        }
                        return pressure
                    }
                }
                let area = load { _ in 1 }
                let level = still.map { load($0) }
                let drive = ringing.map { load($0) }
                for mode in wall.modes {
                    func work(_ load: [Vector<3, Double>]) -> Double {
                        var sum = 0.0
                        for (displacement, load) in zip(mode.displacement, load) { sum += displacement.dot(load) }
                        return sum
                    }
                    let omega = 2 * Double.pi * mode.frequency.underlying
                    parts.append(
                        Acoustics.Cavity.Coupling.Part(
                            stiffness: omega * omega * mode.mass.underlying,
                            mass: mode.mass.underlying,
                            loss: mode.loss,
                            swept: work(area),
                            level: level.map { work($0) },
                            drive: zip(drive, scales).map { work($0) * $1 }
                        )
                    )
                }
            }
            for opening in openings {
                let area = opening.area.underlying
                parts.append(
                    Acoustics.Cavity.Coupling.Part(
                        stiffness: 0,
                        mass: density * area * opening.length.underlying,
                        loss: 0,
                        swept: area,
                        level: still.map { area * $0.shape.prefix(1).reduce(0, +) },
                        drive: []
                    )
                )
            }

            let order = parts.count + ringing.count
            let columns = (0..<order).dropFirst(parts.count)
            var stiffness: [Sparse.Symmetric<Double>.Entry] = []
            var mass: [Sparse.Symmetric<Double>.Entry] = []
            func entry(_ row: Int, _ column: Int, _ value: Double) -> Sparse.Symmetric<Double>.Entry {
                Sparse.Symmetric<Double>.Entry(Ordinal(UInt(bitPattern: row)), Ordinal(UInt(bitPattern: column)), value)
            }
            let springs = still.map { density * speed * speed / $0.volume.underlying }
            for (k, part) in parts.enumerated() {
                for (l, other) in parts.enumerated().dropFirst(k) {
                    var uniform = 0.0
                    for (spring, (g, h)) in zip(springs, zip(part.level, other.level)) { uniform += spring * g * h }
                    let value = (k == l ? part.stiffness : 0) + uniform
                    if value != 0 { stiffness.append(entry(k, l, value)) }
                    var m = k == l ? part.mass : 0
                    for (d, e) in zip(part.drive, other.drive) { m += d * e }
                    if m != 0 { mass.append(entry(k, l, m)) }
                }
                for (column, d) in zip(columns, part.drive) where d != 0 { mass.append(entry(k, column, d)) }
            }
            for (column, mode) in zip(columns, ringing) {
                let omega = 2 * Double.pi * mode.frequency.underlying
                stiffness.append(entry(column, column, omega * omega))
                mass.append(entry(column, column, 1))
            }
            do throws(Sparse.Error) {
                self.stiffness = try Sparse.Symmetric(order: Cardinal(UInt(bitPattern: order)), entries: stiffness)
                self.mass = try Sparse.Symmetric(order: Cardinal(UInt(bitPattern: order)), entries: mass)
            } catch {
                throw .count
            }
            self.walls = walls
            self.parts = parts
            self.density = density
            self.speed = speed
        }

        func mode(_ pair: Eigen.Pair<Double>) -> Acoustics.Cavity.Coupling.Mode {
            var amplitudes = Array(pair.vector.prefix(parts.count))
            var peak = 0.0
            for value in amplitudes where value.magnitude > peak.magnitude { peak = value }
            if peak != 0 {
                for index in amplitudes.indices { amplitudes[index] /= peak }
            }
            let omega = Swift.max(pair.value, 0).squareRoot()
            let mass = peak != 0 ? 1 / (peak * peak) : 0
            var volume = 0.0
            var own = 0.0
            for (share, part) in zip(amplitudes, parts) {
                volume += share * part.swept
                own += part.loss * part.stiffness * share * share
            }
            let loss: Double
            if mass > 0 && omega > 0 {
                loss = own / (omega * omega * mass) + density * omega * volume * volume / (4 * Double.pi * mass * speed)
            } else {
                loss = 0
            }
            var rest = amplitudes[...]
            let shares = walls.map { wall in
                let own = Array(rest.prefix(wall.modes.count))
                rest = rest.dropFirst(wall.modes.count)
                return own
            }
            return Acoustics.Cavity.Coupling.Mode(
                frequency: Frequency.hertz(omega / (2 * Double.pi)),
                mass: Mass.kilograms(mass),
                loss: loss,
                volume: Space::Space.Volume<Space.Physical>.amount(volume),
                walls: shares,
                openings: Array(rest)
            )
        }
    }
#endif

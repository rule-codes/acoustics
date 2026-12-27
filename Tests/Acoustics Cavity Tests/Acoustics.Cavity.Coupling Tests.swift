#if Cavity && Plate && Shell
    import Acoustics_Cavity
    import Numeric
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite struct `Acoustics.Cavity.Coupling Tests` {
        typealias Coupling = `Acoustics.Cavity Tests`.Coupling

        static func lid(triangles: Bool, frequency: Double = 150) -> Acoustics.Cavity.Wall {
            let wall = Coupling.piston(frequency: frequency, mass: 0.05)
            guard triangles else { return wall }
            return Acoustics.Cavity.Wall(
                faces: wall.faces.flatMap { [[$0[0], $0[1], $0[2]], [$0[0], $0[2], $0[3]]] },
                modes: wall.modes
            )
        }

        static func wave(_ k: Double, _ side: Double, _ slope: Double) -> Double {
            let x = k * side * slope / 2
            return x == 0 ? 1 : Double.math.sin(x) / x
        }

        @Test(arguments: [false, true])
        func `A piston beside a hole sends what a moving rectangle and a point send`(triangles: Bool) throws {
            let air = try Acoustics.Cavity.Modes(Coupling.box, count: 1)
            let hole = Acoustics.Cavity.Opening(
                area: Space::Space.Area<Space.Physical>.amount(0.006),
                length: Space::Space.Measure<1, Space.Physical>.amount(0.08),
                centre: Point(x: 0.1, y: 0.2, z: 0)
            )
            let body = try Acoustics.Cavity.Coupling(
                air,
                walls: [Self.lid(triangles: triangles)],
                openings: [hole],
                count: 2
            )
            let directions = [Vector<3, Double>(x: 0, y: 0, z: 1), Vector(x: 0.6, y: 0, z: 0.8), Vector(x: 0.48, y: 0.6, z: -0.64)]
            let sent = body.radiated(toward: directions)
            #expect(sent.map(\.count) == [2, 2, 2])
            for (direction, sent) in zip(directions, sent) {
                for (mode, sent) in zip(body, sent) {
                    let k = 2 * Double.pi * mode.frequency.underlying / Acoustics.Air.room.speed.underlying
                    let lid = 0.12 * mode.walls[0][0] * Self.wave(k, 0.4, direction.x) * Self.wave(k, 0.3, direction.y)
                    let far = -k * (0.2 * direction.x + 0.15 * direction.y + 0.2 * direction.z)
                    let plug = 0.006 * mode.openings[0]
                    let near = -k * (0.1 * direction.x + 0.2 * direction.y)
                    let real = lid * Double.math.cos(far) + plug * Double.math.cos(near)
                    let imaginary = lid * Double.math.sin(far) + plug * Double.math.sin(near)
                    #expect(abs(sent.underlying.real.value - real) < 2e-8 * 0.12)
                    #expect(abs(sent.underlying.imaginary.value - imaginary) < 2e-8 * 0.12)
                }
            }
        }

        @Test
        func `Two walls that move apart cancel at low frequency, and each keeps its own share`() throws {
            let air = try Acoustics.Cavity.Modes(Coupling.box, count: 1)
            let top = Self.lid(triangles: false)
            let floor = Acoustics.Cavity.Wall(
                faces: Coupling.lid.map { $0.map { $0 - 40 }.reversed() },
                modes: [130.0, 170].map { frequency in
                    Acoustics.Cavity.Wall.Mode(
                        frequency: Frequency.hertz(frequency),
                        mass: Mass.kilograms(0.05),
                        loss: 0,
                        displacement: Coupling.box.vertices.map { Vector(x: 0, y: 0, z: $0.z == 0 ? 1 : 0) }
                    )
                }
            )
            let body = try Acoustics.Cavity.Coupling(air, walls: [top, floor], count: 3)
            let up = Vector<3, Double>(x: 0, y: 0, z: 1)
            let sent = body.radiated(toward: [up])[0]
            let onTop = body.reach(at: Index(_unchecked: Ordinal(UInt(40))), along: up)
            let onFloor = body.reach(at: Index(_unchecked: Ordinal(UInt(0))), along: up)
            for (index, mode) in body.enumerated() {
                #expect(mode.walls.map(\.count) == [1, 2])
                #expect(mode.openings.isEmpty)
                let shares = Array(mode.walls.joined())
                #expect(shares.map(abs).max() == 1 && shares.contains(1))
                #expect(onTop[index] == shares[0])
                #expect(abs(onFloor[index] - (shares[1] + shares[2])) < 1e-15)
                #expect(abs(mode.volume.underlying - 0.12 * (shares[0] - shares[1] - shares[2])) < 1e-12)
                let k = 2 * Double.pi * mode.frequency.underlying / Acoustics.Air.room.speed.underlying
                let real = 0.12 * (shares[0] * Double.math.cos(0.2 * k) - shares[1] - shares[2])
                #expect(abs(sent[index].underlying.real.value - real) < 1e-12)
            }
        }

        @Test
        func `A light piston on a tube of air rings where its stiffness, its mass and the standing wave balance`() throws {
            let (side, length, frequency, mass) = (0.1, 1.0, 150.0, 0.005)
            let tube = `Acoustics.Cavity Tests`.Solid.box(side, side, length, cells: (1, 1, 60))
            let end = tube.vertices.count - 4
            let piston = Acoustics.Cavity.Wall(
                faces: [[end, end + 1, end + 3, end + 2]],
                modes: [
                    Acoustics.Cavity.Wall.Mode(
                        frequency: Frequency.hertz(frequency),
                        mass: Mass.kilograms(mass),
                        loss: 0,
                        displacement: tube.vertices.indices.map { Vector(x: 0, y: 0, z: $0 >= end ? 1 : 0) }
                    )
                ]
            )
            let air = try Acoustics.Cavity.Modes(tube, count: 10)
            let body = try Acoustics.Cavity.Coupling(air, walls: [piston], count: 4)
            let speed = Acoustics.Air.room.speed.underlying
            let impedance = Acoustics.Air.room.density.underlying * speed * side * side
            func balance(_ f: Double) -> Double {
                let (w, w0) = (2 * Double.pi * f, 2 * Double.pi * frequency)
                let phase = w * length / speed
                return mass * (w0 * w0 - w * w) * Double.math.sin(phase) + impedance * w * Double.math.cos(phase)
            }
            var exact: [Double] = []
            for step in 1..<700 where balance(Double(step)) * balance(Double(step + 1)) < 0 {
                var (low, high) = (Double(step), Double(step + 1))
                for _ in 0..<50 {
                    let middle = (low + high) / 2
                    if balance(low) * balance(middle) <= 0 { high = middle } else { low = middle }
                }
                exact.append(low)
            }
            #expect(exact.count >= 4)
            for (mode, f) in zip(body, exact) {
                #expect(abs(mode.frequency.underlying / f - 1) < 0.01, "\(mode.frequency.underlying) Hz, exact \(f)")
            }
        }

        @Test
        func `A vertex that the walls do not have does not move`() throws {
            let air = try Acoustics.Cavity.Modes(Coupling.box, count: 1)
            let body = try Acoustics.Cavity.Coupling(air, walls: [Self.lid(triangles: false)], count: 1)
            let count = UInt(Coupling.box.vertices.count)
            let up = Vector<3, Double>(x: 0, y: 0, z: 1)
            #expect(body.reach(at: Index(_unchecked: Ordinal(count - 1)), along: up) == [1])
            for vertex in [count, UInt(Int.max), UInt(Int.max) + 1, UInt.max] {
                #expect(body.reach(at: Index(_unchecked: Ordinal(vertex)), along: up) == [0])
            }
        }

        @Test
        func `Air without walls rings as it does alone, and moves nothing`() throws {
            let air = try Acoustics.Cavity.Modes(Coupling.box, count: 3)
            let body = try Acoustics.Cavity.Coupling(air, walls: [], count: 2)
            for (mode, alone) in zip(body, air.dropFirst()) {
                #expect(abs(mode.frequency.underlying / alone.frequency.underlying - 1) < 1e-9)
                #expect(mode.mass.underlying == 0 && mode.loss == 0 && mode.volume.underlying == 0)
                #expect(mode.walls.isEmpty && mode.openings.isEmpty)
            }
        }

        @Test(arguments: [0, Double.nan, .infinity])
        func `A wall without a usable mass cannot be solved`(mass: Double) throws {
            let air = try Acoustics.Cavity.Modes(Coupling.box, count: 1)
            #expect(throws: Acoustics.Cavity.Error.eigen(.shift)) {
                try Acoustics.Cavity.Coupling(air, walls: [Coupling.piston(frequency: 150, mass: mass)], count: 1)
            }
        }

        @Test(arguments: [-1, 60, Int.max, Int.min])
        func `A wall that names a vertex outside the mesh is refused`(vertex: Int) throws {
            #expect(Coupling.box.vertices.count == 60)
            let air = try Acoustics.Cavity.Modes(Coupling.box, count: 1)
            let wall = Coupling.piston(frequency: 150, mass: 0.05)
            let torn = Acoustics.Cavity.Wall(faces: [[0, 1, vertex]], modes: wall.modes)
            #expect(throws: Acoustics.Cavity.Error.wall(1)) {
                try Acoustics.Cavity.Coupling(air, walls: [wall, torn], count: 1)
            }
        }

        #if os(macOS) || os(Linux) || os(Windows)
            @Test(.hang)
            func `Reading a mode at the end stops the program`() async {
                await #expect(processExitsWith: .failure) {
                    let air = try Acoustics.Cavity.Modes(Coupling.box, count: 1)
                    let wall = Coupling.piston(frequency: 150, mass: 0.05)
                    let body = try Acoustics.Cavity.Coupling(air, walls: [wall], count: 1)
                    _ = body[body.endIndex]
                }
            }

            @Test(.hang)
            func `Stepping past the last possible index stops the program`() async {
                await #expect(processExitsWith: .failure) {
                    let air = try Acoustics.Cavity.Modes(Coupling.box, count: 1)
                    let wall = Coupling.piston(frequency: 150, mass: 0.05)
                    let body = try Acoustics.Cavity.Coupling(air, walls: [wall], count: 1)
                    print(body.index(after: Acoustics.Cavity.Coupling.Index(_unchecked: Ordinal(UInt.max))))
                }
            }
        #endif
    }
#endif

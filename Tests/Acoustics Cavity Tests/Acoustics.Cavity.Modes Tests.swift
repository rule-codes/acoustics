#if Cavity && Plate && Shell
    import Acoustics_Cavity
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite struct `Acoustics.Cavity.Modes Tests` {
        typealias Coupling = `Acoustics.Cavity Tests`.Coupling

        @Test
        func `A cavity has as many modes as vertices that are not open`() throws {
            let cell = `Acoustics.Cavity Tests`.Solid.box(0.4, 0.3, 0.2, cells: (1, 1, 1))
            let cavity = Acoustics.Cavity(vertices: cell.vertices, cells: cell.cells, open: [0, 1, 2, 3])
            #expect(try Acoustics.Cavity.Modes(cavity, count: 4).count == 4)
            #expect(throws: Acoustics.Cavity.Error.count) { try Acoustics.Cavity.Modes(cavity, count: 5) }
        }

        @Test
        func `A vertex that no cell uses cannot be solved`() {
            let stray = Acoustics.Cavity(
                vertices: Coupling.box.vertices + [Point(x: 9, y: 9, z: 9)],
                cells: Coupling.box.cells
            )
            #expect(throws: Acoustics.Cavity.Error.eigen(.shift)) { try Acoustics.Cavity.Modes(stray, count: 1) }
        }

        @Test(arguments: [Double.nan, .infinity])
        func `A coordinate without a finite value is refused`(value: Double) {
            var vertices = Coupling.box.vertices
            vertices[0] = Point(x: value, y: 0, z: 0)
            #expect(throws: Acoustics.Cavity.Error.cell(0)) {
                try Acoustics.Cavity.Modes(Acoustics.Cavity(vertices: vertices, cells: Coupling.box.cells), count: 1)
            }
        }

        @Test(arguments: [-1, 60, Int.max, Int.min])
        func `A cell that names a vertex outside the mesh is refused`(vertex: Int) {
            let box = Coupling.box
            #expect(box.vertices.count == 60)
            #expect(throws: Acoustics.Cavity.Error.cell(0)) {
                try Acoustics.Cavity.Modes(Acoustics.Cavity(vertices: box.vertices, cells: [[0, 1, 2, vertex]]), count: 1)
            }
        }

        #if os(macOS) || os(Linux) || os(Windows)
            @Test(.hang)
            func `Reading a mode at the end stops the program`() async {
                await #expect(processExitsWith: .failure) {
                    let air = try Acoustics.Cavity.Modes(Coupling.box, count: 1)
                    _ = air[air.endIndex]
                }
            }

            @Test(.hang)
            func `Stepping past the last possible index stops the program`() async {
                await #expect(processExitsWith: .failure) {
                    let air = try Acoustics.Cavity.Modes(Coupling.box, count: 1)
                    print(air.index(after: Acoustics.Cavity.Modes.Index(_unchecked: Ordinal(UInt.max))))
                }
            }
        #endif
    }
#endif

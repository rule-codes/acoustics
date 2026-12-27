#if Cavity
    extension Acoustics {
        public struct Cavity {
            public let vertices: [Point<3, Double>]
            public let cells: [[Int]]
            public let open: Set<Int>

            @inlinable
            public init(vertices: [Point<3, Double>], cells: [[Int]], open: Set<Int> = []) {
                self.vertices = vertices
                self.cells = cells
                self.open = open
            }
        }
    }

    extension Acoustics.Cavity {
        func corners(_ face: [Int]) -> [Point<3, Double>] { face.map { vertices[$0] } }
    }

    extension Acoustics.Cavity: Hashable {}
    extension Acoustics.Cavity: Sendable {}
#endif

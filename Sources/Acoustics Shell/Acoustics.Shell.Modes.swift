#if Galerkin
    public import Acoustics_Plate
    internal import Galerkin
    internal import Sparse

    extension Acoustics.Shell {
        /// A shell's lowest modes, computed once from its shape and material and kept as a value.
        public struct Modes {
            /// The shell they belong to.
            public let shell: Acoustics.Shell
            /// The modes, lowest first; a repeated frequency appears once for each mode that has it.
            public let elements: [Mode]

            /// The `count` lowest modes of `shell`.
            ///
            /// A shell held nowhere has six modes at zero frequency to rounding first: its rigid motions.
            public init(_ shell: Acoustics.Shell, count: Int) throws(Acoustics.Shell.Error) {
                let system = try Acoustics.Shell.System(shell)
                guard count >= 0, count <= system.order else { throw .count }
                let pairs: [Eigen.Pair<Double>]
                do throws(Eigen.Error) {
                    let pencil = try Eigen.Pencil(system.stiffness, system.mass)
                    pairs = try pencil.lowest(Cardinal(UInt(count)))
                } catch {
                    throw .eigen(error)
                }
                self.shell = shell
                self.elements = pairs.map { system.mode($0) }
            }
        }
    }

    extension Acoustics.Shell.Modes: Hashable {}
    extension Acoustics.Shell.Modes: Sendable {}

    extension Acoustics.Shell.Modes: RandomAccessCollection {
        public var startIndex: Int { elements.startIndex }
        public var endIndex: Int { elements.endIndex }
        public subscript(position: Int) -> Acoustics.Shell.Mode { elements[position] }
    }

    extension Acoustics.Shell {
        /// The unit normal at each vertex: the mean of the normals of the faces that use it, each weighted by the face's
        /// area and pointing to where its corners turn counterclockwise. A vertex no face uses has zero.
        public var normals: [Vector<3, Double>] {
            let points = mesh.vertices
            var sums = [Vector<3, Double>](repeating: .zero, count: points.count)
            let middle = Galerkin.Reference.Quadrilateral.shape(at: Point(x: 0.0, y: 0.0))
            for face in mesh.faces {
                let corners = face.vertices.map { Int(bitPattern: $0) }
                guard corners.count == 4 else { continue }
                let normal = Galerkin.Jacobian.Surface(middle, corners: corners.map { points[$0] }).normal
                for corner in corners { sums[corner] += normal }
            }
            return sums.map { $0.length > 0 ? $0.scaled(by: 1 / $0.length) : $0 }
        }
    }
#endif

#if Galerkin
    public import Acoustics
    internal import Eigen
    internal import Galerkin

    extension Acoustics.Cavity {
        /// A body of air's lowest acoustic modes, computed once from its shape and kept as a value.
        public struct Modes {
            /// The cavity they belong to.
            public let cavity: Acoustics.Cavity
            /// The air that fills it.
            public let air: Acoustics.Air
            /// The modes, lowest first; a repeated frequency appears once for each mode that has it.
            public let elements: [Mode]

            /// The `count` lowest modes of `cavity` filled with `air`.
            ///
            /// A cavity with no open vertex has a first mode at zero frequency to rounding: a pressure the same
            /// everywhere.
            public init(_ cavity: Acoustics.Cavity, count: Int, air: Acoustics.Air = .room) throws(Acoustics.Cavity.Error) {
                let system = try Acoustics.Cavity.System(cavity)
                guard count >= 0, count <= system.order else { throw .count }
                let pairs: [Eigen.Pair<Double>]
                do throws(Eigen.Error) {
                    let pencil = try Eigen.Pencil(system.stiffness, system.mass)
                    pairs = try pencil.lowest(Cardinal(UInt(count)))
                } catch {
                    throw .eigen(error)
                }
                self.cavity = cavity
                self.air = air
                self.elements = pairs.map { system.mode($0, speed: air.speed.underlying) }
            }
        }
    }

    extension Acoustics.Cavity.Modes: Hashable {}
    extension Acoustics.Cavity.Modes: Sendable {}

    extension Acoustics.Cavity.Modes: RandomAccessCollection {
        public var startIndex: Int { elements.startIndex }
        public var endIndex: Int { elements.endIndex }
        public subscript(position: Int) -> Acoustics.Cavity.Mode { elements[position] }
    }
#endif

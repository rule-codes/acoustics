#if Shell
    public import Acoustics_Plate
    public import Index
    internal import Galerkin
    internal import Sparse

    extension Acoustics.Shell {
        public struct Modes {
            public let shell: Acoustics.Shell
            public let elements: [Mode]

            public init(_ shell: Acoustics.Shell, count: Cardinal) throws(Acoustics.Shell.Error) {
                let system = try Acoustics.Shell.System(shell)
                guard Int(clamping: count) <= system.order else { throw .count }
                let pairs: [Eigen.Pair<Double>]
                do throws(Eigen.Error) {
                    let pencil = try Eigen.Pencil(system.stiffness, system.mass)
                    pairs = try pencil.lowest(count)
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
        public typealias Index = Index::Index<Acoustics.Shell.Mode>

        public var startIndex: Index { Index(_unchecked: .zero) }
        public var endIndex: Index { Index(_unchecked: Ordinal(UInt(elements.count))) }
        public var count: Int { elements.count }

        public func index(after position: Index) -> Index { position.successor.saturating() }
        public func index(before position: Index) -> Index { position.predecessor.saturating() }

        public subscript(position: Index) -> Acoustics.Shell.Mode { elements[Int(bitPattern: position.underlying)] }
    }
#endif

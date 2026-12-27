#if Cavity
    public import Acoustics
    public import Index
    internal import Eigen
    internal import Galerkin

    extension Acoustics.Cavity {
        public struct Modes {
            public let cavity: Acoustics.Cavity
            public let air: Acoustics.Air
            public let elements: [Mode]

            public init(_ cavity: Acoustics.Cavity, count: Cardinal, air: Acoustics.Air = .room) throws(Acoustics.Cavity.Error) {
                let system = try Acoustics.Cavity.System(cavity)
                guard Int(clamping: count) <= system.order else { throw .count }
                let pairs: [Eigen.Pair<Double>]
                do throws(Eigen.Error) {
                    let pencil = try Eigen.Pencil(system.stiffness, system.mass)
                    pairs = try pencil.lowest(count)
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
        public typealias Index = Index::Index<Acoustics.Cavity.Mode>

        public var startIndex: Index { Index(_unchecked: .zero) }
        public var endIndex: Index { Index(_unchecked: Ordinal(UInt(elements.count))) }
        public var count: Int { elements.count }

        public func index(after position: Index) -> Index {
            let next = position.successor.saturating()
            precondition(next > position, "No index follows the last one")
            return next
        }
        public func index(before position: Index) -> Index { position.predecessor.saturating() }

        public subscript(position: Index) -> Acoustics.Cavity.Mode { elements[Int(bitPattern: position.underlying)] }
    }

#endif

#if Plate
    public import Acoustics
    public import Index
    internal import Eigen
    internal import Galerkin
    internal import Numeric

    extension Acoustics.Plate {
        public struct Modes {
            public let plate: Acoustics.Plate
            public let air: Acoustics.Air
            public let elements: [Mode]

            public init(_ plate: Acoustics.Plate, count: Cardinal, air: Acoustics.Air = .room) throws(Acoustics.Plate.Error) {
                let system = try Acoustics.Plate.System(plate)
                guard Int(clamping: count) <= system.order else { throw .count }
                let pairs: [Eigen.Pair<Double>]
                do throws(Eigen.Error) {
                    let pencil = try Eigen.Pencil(system.stiffness, system.mass)
                    pairs = try pencil.lowest(count)
                } catch {
                    throw .eigen(error)
                }
                self.plate = plate
                self.air = air
                self.elements = pairs.map { system.mode($0, air: air) }
            }
        }
    }

    extension Acoustics.Plate.Modes: Hashable {}
    extension Acoustics.Plate.Modes: Sendable {}

    extension Acoustics.Plate.Modes: RandomAccessCollection {
        public typealias Index = Index::Index<Acoustics.Plate.Mode>

        public var startIndex: Index { Index(_unchecked: .zero) }
        public var endIndex: Index { Index(_unchecked: Ordinal(UInt(elements.count))) }
        public var count: Int { elements.count }

        public func index(after position: Index) -> Index { position.successor.saturating() }
        public func index(before position: Index) -> Index { position.predecessor.saturating() }

        public subscript(position: Index) -> Acoustics.Plate.Mode { elements[Int(bitPattern: position.underlying)] }
    }

#endif

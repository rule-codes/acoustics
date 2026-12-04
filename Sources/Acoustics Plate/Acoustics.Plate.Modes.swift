#if Plate
    public import Acoustics
    public import Index
    internal import Eigen
    internal import Galerkin
    internal import Numeric

    extension Acoustics.Plate {
        /// A plate's lowest modes, computed once from its shape and material and kept as a value, with each mode's
        /// radiation into the air given.
        public struct Modes {
            /// The plate they belong to.
            public let plate: Acoustics.Plate
            /// The air they radiate into.
            public let air: Acoustics.Air
            /// The modes, lowest first; a repeated frequency appears once for each mode that has it.
            public let elements: [Mode]

            /// The `count` lowest modes of `plate`, radiating into `air`.
            ///
            /// A free plate's first three modes are its rigid motions, at zero frequency to rounding.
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

    extension Acoustics.Plate.Modes {
        @_disfavoredOverload
        @available(*, deprecated, message: "rewrite: Modes.init($0, count: Cardinal(UInt($1)))")
        public init(_ plate: Acoustics.Plate, count: Int) throws(Acoustics.Plate.Error) {
            try self.init(plate, count: Cardinal(UInt(count)))
        }

        @_disfavoredOverload
        @available(*, deprecated, message: "rewrite: Modes.init($0, count: Cardinal(UInt($1)), air: $2)")
        public init(_ plate: Acoustics.Plate, count: Int, air: Acoustics.Air) throws(Acoustics.Plate.Error) {
            try self.init(plate, count: Cardinal(UInt(count)), air: air)
        }
    }

    extension Acoustics.Plate.Modes: Hashable {}
    extension Acoustics.Plate.Modes: Sendable {}

    extension Acoustics.Plate.Modes: RandomAccessCollection {
        public typealias Index = Index::Index<Acoustics.Plate.Mode>

        public var startIndex: Index { Index(_unchecked: .zero) }
        public var endIndex: Index { Index(_unchecked: Ordinal(UInt(elements.count))) }
        public var count: Int { elements.count }

        public func index(after position: Index) -> Index {
            Index(_unchecked: Ordinal(UInt(Int(bitPattern: position.underlying) + 1)))
        }

        public func index(before position: Index) -> Index {
            Index(_unchecked: Ordinal(UInt(Int(bitPattern: position.underlying) - 1)))
        }

        public subscript(position: Index) -> Acoustics.Plate.Mode { elements[Int(bitPattern: position.underlying)] }
    }

    extension Acoustics.Plate.Modes {
        @_disfavoredOverload
        @available(*, deprecated, message: "rewrite: [Index(_unchecked: Ordinal(UInt($0)))]")
        public subscript(position: Int) -> Acoustics.Plate.Mode { elements[position] }
    }
#endif

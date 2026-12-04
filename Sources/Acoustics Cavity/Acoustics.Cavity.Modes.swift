#if Cavity
    public import Acoustics
    public import Index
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

    extension Acoustics.Cavity.Modes {
        @_disfavoredOverload
        @available(*, deprecated, message: "rewrite: Modes.init($0, count: Cardinal(UInt($1)))")
        public init(_ cavity: Acoustics.Cavity, count: Int) throws(Acoustics.Cavity.Error) {
            guard count >= 0 else { throw .count }
            try self.init(cavity, count: Cardinal(UInt(count)))
        }

        @_disfavoredOverload
        @available(*, deprecated, message: "rewrite: Modes.init($0, count: Cardinal(UInt($1)), air: $2)")
        public init(_ cavity: Acoustics.Cavity, count: Int, air: Acoustics.Air) throws(Acoustics.Cavity.Error) {
            guard count >= 0 else { throw .count }
            try self.init(cavity, count: Cardinal(UInt(count)), air: air)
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
            Index(_unchecked: Ordinal(UInt(Int(bitPattern: position.underlying) + 1)))
        }

        public func index(before position: Index) -> Index {
            Index(_unchecked: Ordinal(UInt(Int(bitPattern: position.underlying) - 1)))
        }

        public subscript(position: Index) -> Acoustics.Cavity.Mode { elements[Int(bitPattern: position.underlying)] }
    }

    extension Acoustics.Cavity.Modes {
        @_disfavoredOverload
        @available(*, deprecated, message: "rewrite: [Index(_unchecked: Ordinal(UInt($0)))]")
        public subscript(position: Int) -> Acoustics.Cavity.Mode { elements[position] }
    }
#endif

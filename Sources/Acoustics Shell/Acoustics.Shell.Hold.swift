#if Shell
    extension Acoustics.Shell {
        public struct Hold: OptionSet {
            public let rawValue: UInt8

            @inlinable
            public init(rawValue: UInt8) {
                self.rawValue = rawValue
            }
        }
    }

    extension Acoustics.Shell.Hold: Hashable {}
    extension Acoustics.Shell.Hold: Sendable {}

    extension Acoustics.Shell.Hold {
        var components: Set<Int> {
            Set((0..<6).filter { rawValue & (1 << $0) != 0 })
        }
    }

    extension Acoustics.Shell.Hold {

        public static let x = Self(rawValue: 1 << 0)
        public static let y = Self(rawValue: 1 << 1)
        public static let z = Self(rawValue: 1 << 2)
        public static var turn: Turn { Turn() }
        public static let pinned: Self = [.x, .y, .z]
        public static let clamped: Self = [.x, .y, .z, .turn.x, .turn.y, .turn.z]
    }

#endif

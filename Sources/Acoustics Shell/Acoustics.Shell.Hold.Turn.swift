#if Shell
    extension Acoustics.Shell.Hold {
        public struct Turn: Hashable, Sendable {
            @inlinable
            public init() {}
        }
    }

    extension Acoustics.Shell.Hold.Turn {
        public var x: Acoustics.Shell.Hold { Acoustics.Shell.Hold(rawValue: 1 << 3) }
        public var y: Acoustics.Shell.Hold { Acoustics.Shell.Hold(rawValue: 1 << 4) }
        public var z: Acoustics.Shell.Hold { Acoustics.Shell.Hold(rawValue: 1 << 5) }
    }
#endif

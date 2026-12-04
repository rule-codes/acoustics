#if Shell
    extension Acoustics.Shell.Hold {
        /// The turns a vertex can be held against: about x, y and z.
        public struct Turn: Hashable, Sendable {
            @inlinable
            public init() {}
        }
    }

    extension Acoustics.Shell.Hold.Turn {
        /// No turning about x.
        public var x: Acoustics.Shell.Hold { Acoustics.Shell.Hold(rawValue: 1 << 3) }
        /// No turning about y.
        public var y: Acoustics.Shell.Hold { Acoustics.Shell.Hold(rawValue: 1 << 4) }
        /// No turning about z.
        public var z: Acoustics.Shell.Hold { Acoustics.Shell.Hold(rawValue: 1 << 5) }
    }
#endif

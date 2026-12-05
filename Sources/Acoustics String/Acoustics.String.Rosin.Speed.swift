#if String
    extension Acoustics.String.Rosin {
        /// The speeds rosin's two rises fall away over.
        public struct Speed: Hashable, Sendable {
            /// The speed the first rise, `slow`, falls away over.
            public var slow: Velocity.Value<Double>
            /// The speed the second rise, `fast`, falls away over.
            public var fast: Velocity.Value<Double>

            @inlinable
            public init(slow: Velocity.Value<Double>, fast: Velocity.Value<Double>) {
                self.slow = slow
                self.fast = fast
            }
        }
    }
#endif

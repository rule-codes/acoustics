#if String
    extension Acoustics.String.Rosin {
        public struct Speed: Hashable, Sendable {
            public var slow: Velocity.Value<Double>
            public var fast: Velocity.Value<Double>

            @inlinable
            public init(slow: Velocity.Value<Double>, fast: Velocity.Value<Double>) {
                self.slow = slow
                self.fast = fast
            }
        }
    }
#endif

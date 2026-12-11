#if String
    extension Acoustics.String {
        public struct Board: Sendable {
            public var reach: Space::Space.Length<Space.Physical, Double>
            public var contact: Contact
            public var friction: Friction.Value<Double>
            public var creep: Velocity.Value<Double>
            public var damping: Slowness.Value<Double>
            @usableFromInline var clearance: @Sendable (Space::Space.Length<Space.Physical, Double>) -> Space::Space.Length<Space.Physical, Double>

            public init(
                reach: Space::Space.Length<Space.Physical, Double>,
                contact: Contact,
                friction: Friction.Value<Double> = .zero,
                creep: Velocity.Value<Double> = Velocity.amount(0.001),
                damping: Slowness.Value<Double> = .zero,
                clearance: @escaping @Sendable (Space::Space.Length<Space.Physical, Double>) -> Space::Space.Length<Space.Physical, Double>
            ) {
                self.reach = reach
                self.contact = contact
                self.friction = friction
                self.creep = creep
                self.damping = damping
                self.clearance = clearance
            }
        }
    }
#endif

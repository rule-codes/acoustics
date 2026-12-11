#if String
    extension Acoustics.String {
        public struct Finger: Hashable, Sendable {
            public var place: Space::Space.Length<Space.Physical, Double>
            public var width: Space::Space.Length<Space.Physical, Double>
            public var radius: Space::Space.Length<Space.Physical, Double>
            public var centre: Offset<Space::Space.Measure<1, Space.Physical>>
            public var speed: Offset<Velocity>
            public var contact: Contact
            public var friction: Friction.Value<Double>
            public var creep: Velocity.Value<Double>
            public var damping: Slowness.Value<Double>

            public init(
                place: Space::Space.Length<Space.Physical, Double>,
                width: Space::Space.Length<Space.Physical, Double>,
                radius: Space::Space.Length<Space.Physical, Double>,
                centre: Offset<Space::Space.Measure<1, Space.Physical>>,
                speed: Offset<Velocity> = .zero,
                contact: Contact,
                friction: Friction.Value<Double> = .zero,
                creep: Velocity.Value<Double> = Velocity.amount(0.001),
                damping: Slowness.Value<Double> = .zero
            ) {
                self.place = place
                self.width = width
                self.radius = radius
                self.centre = centre
                self.speed = speed
                self.contact = contact
                self.friction = friction
                self.creep = creep
                self.damping = damping
            }
        }
    }
#endif

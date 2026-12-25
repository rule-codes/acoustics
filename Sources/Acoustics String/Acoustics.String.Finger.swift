#if String
    import Product_Macro

    extension Acoustics.String {
        @Memberwise
        public struct Finger: Hashable, Sendable {
            public var place: Space::Space.Length<Space.Physical, Double>
            public var width: Space::Space.Length<Space.Physical, Double>
            public var radius: Space::Space.Length<Space.Physical, Double>
            public var centre: Offset<Space::Space.Measure<1, Space.Physical>>
            public var speed: Offset<Velocity> = .zero
            public var contact: Contact
            public var friction: Friction.Value<Double> = .zero
            public var creep: Velocity.Value<Double> = Velocity.amount(0.001)
            public var damping: Slowness.Value<Double> = .zero
        }
    }
#endif

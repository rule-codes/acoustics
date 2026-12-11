#if Fracture
    extension Acoustics.Fracture {
        public struct Fragment: Hashable, Sendable {
            public var x: Space::Space.Length<Space.Physical, Double>
            public var y: Space::Space.Length<Space.Physical, Double>
            public var area: Space::Space.Area<Space.Physical>.Value<Double>
            public var mass: Mass.Value<Double>
            public var released: Time.Duration.Value<Double>
            public var modes: [Mode]
            public var bounces: [Bounce]

            @inlinable
            public init(
                x: Space::Space.Length<Space.Physical, Double>,
                y: Space::Space.Length<Space.Physical, Double>,
                area: Space::Space.Area<Space.Physical>.Value<Double>,
                mass: Mass.Value<Double>,
                released: Time.Duration.Value<Double>,
                modes: [Mode],
                bounces: [Bounce]
            ) {
                self.x = x
                self.y = y
                self.area = area
                self.mass = mass
                self.released = released
                self.modes = modes
                self.bounces = bounces
            }
        }
    }

    extension Acoustics.Fracture.Fragment {
        public var landed: Time.Duration.Value<Double>? { bounces.first?.time }

        public var side: Space::Space.Length<Space.Physical, Double> { Space.Physical.metres(area.underlying.squareRoot()) }
    }
#endif

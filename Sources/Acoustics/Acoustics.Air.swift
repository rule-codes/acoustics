extension Acoustics {
    public struct Air: Hashable, Sendable {
        public var density: Density.Value<Double>
        public var speed: Velocity.Value<Double>
        public var viscosity: Viscosity.Value<Double>

        public init(
            density: Density.Value<Double>,
            speed: Velocity.Value<Double>,
            viscosity: Viscosity.Value<Double>
        ) {
            self.density = density
            self.speed = speed
            self.viscosity = viscosity
        }
    }
}

extension Acoustics.Air {
    public static var room: Self {
        Self(density: Density.amount(1.204), speed: Velocity.amount(343.2), viscosity: Viscosity.amount(1.8e-5))
    }
}

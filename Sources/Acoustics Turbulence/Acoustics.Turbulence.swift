#if Threefry
    extension Acoustics {
        public enum Turbulence {}
    }

    extension Acoustics.Turbulence {
        @inlinable
        public static func reynolds(
            speed: Velocity.Value<Double>,
            size: Space::Space.Length<Space.Physical, Double>,
            air: Acoustics.Air
        ) -> Double {
            let kinematic: Viscosity.Kinematic.Value<Double> = air.viscosity / air.density
            return speed.underlying * size.underlying / kinematic.underlying
        }

        @inlinable
        public static func strouhal(reynolds: Double) -> Double? {
            guard reynolds >= 40 else { return nil }
            return reynolds <= 150 ? 0.212 - 4.5 / reynolds : 0.212 - 2.7 / reynolds
        }
    }
#endif

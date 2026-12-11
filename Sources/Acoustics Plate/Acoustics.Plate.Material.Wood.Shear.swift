#if Plate
    extension Acoustics.Plate.Material.Wood {
        public struct Shear: Hashable, Sendable {
            public var longitudinal: Longitudinal
            public var radial: Radial

            @inlinable
            public init(longitudinal: Longitudinal, radial: Radial) {
                self.longitudinal = longitudinal
                self.radial = radial
            }
        }
    }

#endif

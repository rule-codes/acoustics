#if Plate
    extension Acoustics.Plate.Material.Wood {
        public struct Spruce: Hashable, Sendable {
            @inlinable
            public init() {}
        }
    }

    extension Acoustics.Plate.Material.Wood.Spruce {
        public var sitka: Acoustics.Plate.Material.Wood {
            Acoustics.Plate.Material.Wood(
                specificGravity: 0.40,
                modulus: 10_800,
                ratios: (tangential: 0.043, radial: 0.078, lr: 0.064, lt: 0.061, rt: 0.003),
                poisson: (lr: 0.372, lt: 0.467)
            )
        }

        public var engelmann: Acoustics.Plate.Material.Wood {
            Acoustics.Plate.Material.Wood(
                specificGravity: 0.35,
                modulus: 8_900,
                ratios: (tangential: 0.059, radial: 0.128, lr: 0.124, lt: 0.120, rt: 0.010),
                poisson: (lr: 0.422, lt: 0.462)
            )
        }
    }
#endif

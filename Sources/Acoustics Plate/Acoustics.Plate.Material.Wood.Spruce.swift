#if Plate
    extension Acoustics.Plate.Material.Wood {
        /// The spruces the USDA Wood Handbook's tables give: `Wood.spruce.sitka`, `Wood.spruce.engelmann`.
        public struct Spruce: Hashable, Sendable {
            @inlinable
            public init() {}
        }
    }

    extension Acoustics.Plate.Material.Wood.Spruce {
        /// Sitka spruce (Picea sitchensis), the soundboard wood. Table 5–3a page 5–8; Table 5–1 "Spruce, Sitka";
        /// Table 5–2 "Spruce, Sitka".
        public var sitka: Acoustics.Plate.Material.Wood {
            Acoustics.Plate.Material.Wood(
                specificGravity: 0.40,
                modulus: 10_800,
                ratios: (tangential: 0.043, radial: 0.078, lr: 0.064, lt: 0.061, rt: 0.003),
                poisson: (lr: 0.372, lt: 0.467)
            )
        }

        /// Engelmann spruce (Picea engelmannii). Table 5–3a page 5–8; Tables 5–1 and 5–2 "Spruce, Engelmann".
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

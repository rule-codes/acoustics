#if Shell
    public import Acoustics_Plate

    extension Acoustics {
        public struct Shell {
            public var mesh: Mesh<Point<3, Double>>
            public var thickness: Space::Space.Measure<1, Space.Physical>.Value<Double>
            public var material: Acoustics.Plate.Material
            public var grain: Vector<3, Double>
            public var thicknesses: [Int: Space::Space.Measure<1, Space.Physical>.Value<Double>]
            public var materials: [Int: Acoustics.Plate.Material]
            public var bars: [Bar]
            public var held: [Int: Hold]

            @inlinable
            public init(
                mesh: Mesh<Point<3, Double>>,
                thickness: Space::Space.Measure<1, Space.Physical>.Value<Double>,
                material: Acoustics.Plate.Material,
                grain: Vector<3, Double>,
                thicknesses: [Int: Space::Space.Measure<1, Space.Physical>.Value<Double>] = [:],
                materials: [Int: Acoustics.Plate.Material] = [:],
                bars: [Bar] = [],
                held: [Int: Hold] = [:]
            ) {
                self.mesh = mesh
                self.thickness = thickness
                self.material = material
                self.grain = grain
                self.thicknesses = thicknesses
                self.materials = materials
                self.bars = bars
                self.held = held
            }
        }
    }

    extension Acoustics.Shell: Hashable {}
    extension Acoustics.Shell: Sendable {}
#endif

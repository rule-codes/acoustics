#if Plate
    public import Acoustics
    public import Mesh

    extension Acoustics {
        public struct Plate {
            public var mesh: Mesh<Point<2, Double>>
            public var thickness: Space::Space.Measure<1, Space.Physical>.Value<Double>
            public var material: Material
            public var materials: [Int: Material]
            public var edge: Edge
            public var exceptions: [Int: Edge]

            @inlinable
            public init(
                mesh: Mesh<Point<2, Double>>,
                thickness: Space::Space.Measure<1, Space.Physical>.Value<Double>,
                material: Material,
                materials: [Int: Material] = [:],
                edge: Edge,
                exceptions: [Int: Edge] = [:]
            ) {
                self.mesh = mesh
                self.thickness = thickness
                self.material = material
                self.materials = materials
                self.edge = edge
                self.exceptions = exceptions
            }
        }
    }

    extension Acoustics.Plate: Hashable {}
    extension Acoustics.Plate: Sendable {}
#endif

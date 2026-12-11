#if Shell
    public import Acoustics_Plate

    extension Acoustics.Shell {
        public struct Bar {
            public var start: Point<3, Double>
            public var end: Point<3, Double>
            public var width: Space::Space.Measure<1, Space.Physical>.Value<Double>
            public var height: Space::Space.Measure<1, Space.Physical>.Value<Double>
            public var material: Acoustics.Plate.Material
            public var side: Vector<3, Double>

            @inlinable
            public init(
                from start: Point<3, Double>,
                to end: Point<3, Double>,
                width: Space::Space.Measure<1, Space.Physical>.Value<Double>,
                height: Space::Space.Measure<1, Space.Physical>.Value<Double>,
                material: Acoustics.Plate.Material,
                side: Vector<3, Double>
            ) {
                self.start = start
                self.end = end
                self.width = width
                self.height = height
                self.material = material
                self.side = side
            }
        }
    }

    extension Acoustics.Shell.Bar: Hashable {}
    extension Acoustics.Shell.Bar: Sendable {}
#endif

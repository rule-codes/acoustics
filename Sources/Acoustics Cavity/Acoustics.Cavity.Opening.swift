#if Cavity
    extension Acoustics.Cavity {
        public struct Opening {
            public let area: Space::Space.Area<Space.Physical>.Value<Double>
            public let length: Space::Space.Measure<1, Space.Physical>.Value<Double>
            public let centre: Point<3, Double>

            @inlinable
            public init(
                area: Space::Space.Area<Space.Physical>.Value<Double>,
                length: Space::Space.Measure<1, Space.Physical>.Value<Double>,
                centre: Point<3, Double>
            ) {
                self.area = area
                self.length = length
                self.centre = centre
            }
        }
    }

    extension Acoustics.Cavity.Opening {
        @inlinable
        public static func circle(
            radius: Space::Space.Measure<1, Space.Physical>.Value<Double>,
            thickness: Space::Space.Measure<1, Space.Physical>.Value<Double>,
            at centre: Point<3, Double>
        ) -> Self {
            let a = radius.underlying
            return Self(
                area: Space::Space.Area<Space.Physical>.amount(Double.pi * a * a),
                length: Space::Space.Measure<1, Space.Physical>.amount(thickness.underlying + 2 * 0.85 * a),
                centre: centre
            )
        }
    }

    extension Acoustics.Cavity.Opening: Hashable {}
    extension Acoustics.Cavity.Opening: Sendable {}
#endif

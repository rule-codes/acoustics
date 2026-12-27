#if Threefry
    internal import Numeric
    internal import Standard_Library_Extensions
    internal import Threefry

    extension Acoustics.Turbulence {
        public struct Body: Hashable, Sendable {
            public var cylinder: Acoustics.Turbulence.Cylinder
            public var distance: Space::Space.Length<Space.Physical, Double>
            public var alignment: Double

            @inlinable
            public init(
                cylinder: Acoustics.Turbulence.Cylinder,
                distance: Space::Space.Length<Space.Physical, Double>,
                alignment: Double = 1
            ) {
                self.cylinder = cylinder
                self.distance = distance
                self.alignment = alignment
            }
        }
    }

    extension Acoustics.Turbulence.Body {
        public static func thicket(
            count: Cardinal,
            thinnest: Space::Space.Length<Space.Physical, Double>,
            thickest: Space::Space.Length<Space.Physical, Double>,
            span: Space::Space.Length<Space.Physical, Double>,
            lift: Double,
            correlation: Double,
            nearest: Space::Space.Length<Space.Physical, Double>,
            farthest: Space::Space.Length<Space.Physical, Double>,
            seed: UInt64 = 0
        ) -> [Self] {
            let count = Swift.max(Int(clamping: count), 0)
            let draws = Threefry.Draws(key: Threefry.Key(seed: seed), item: 0, stream: 0x7477_6967)
            let ratio = Double.math.log(thickest.underlying / thinnest.underlying)
            var next: UInt64 = 0
            var twigs: [Self] = []
            twigs.reserveCapacity(count)
            for _ in 0..<count {
                let diameter = thinnest.underlying * Double.math.exp(ratio * draws.unit(at: next, as: Double.self))
                next += 1
                let near = nearest.underlying
                let distance = near.interpolated(to: farthest.underlying, at: draws.unit(at: next, as: Double.self))
                next += 1
                let alignment = 2 * draws.unit(at: next, as: Double.self) - 1
                next += 1
                let twig = Self(
                    cylinder: Acoustics.Turbulence.Cylinder(
                        diameter: Space.Physical.metres(diameter),
                        span: span,
                        lift: lift,
                        correlation: Space.Physical.metres(correlation * diameter)
                    ),
                    distance: Space.Physical.metres(distance),
                    alignment: alignment
                )
                twigs.append(twig)
            }
            return twigs
        }
    }
#endif

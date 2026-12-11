#if Fracture
    internal import Acoustics_Plate
    internal import Numeric

    extension Acoustics.Fracture {
        public struct Floor: Hashable, Sendable {
            public var elastic: Contact.Elastic
            public var yield: Stress.Value<Double>
            public var friction: Double

            @inlinable
            public init(elastic: Contact.Elastic, yield: Stress.Value<Double>, friction: Double = 0) {
                self.elastic = elastic
                self.yield = yield
                self.friction = friction
            }
        }
    }

    extension Acoustics.Fracture.Floor {
        public static var douglasFir: Self {
            let wood = Acoustics.Plate.Material.Wood.douglasFir
            return Self(
                elastic: Contact.Elastic(young: wood.young.radial, poisson: wood.poisson.radial),
                yield: Stress.amount(5.5e6)
            )
        }

        public func restitution(
            mass: Mass.Value<Double>,
            speed: Velocity.Value<Double>,
            radius: Space::Space.Length<Space.Physical, Double>,
            against body: Contact.Elastic
        ) -> Double {
            let y = yield.underlying
            let modulus = body.contact(with: elastic).underlying
            let r = radius.underlying
            let energy = 0.5 * mass.underlying * speed.underlying * speed.underlying
            guard energy > 0 else { return 1 }
            let e = 3.8 * (y / modulus).squareRoot() * Double.math.pow(energy / (y * r * r * r), -0.125)
            return Swift.min(e, 1)
        }
    }
#endif

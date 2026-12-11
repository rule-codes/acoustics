#if Striker
    extension Acoustics {
        public struct Striker: Hashable, Sendable {
            public var mass: Mass.Value<Double>
            public var contact: Contact

            public init(mass: Mass.Value<Double>, contact: Contact) {
                self.mass = mass
                self.contact = contact
            }
        }
    }
#endif

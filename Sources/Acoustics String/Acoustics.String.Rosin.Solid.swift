#if String
    extension Acoustics.String.Rosin {
        @usableFromInline
        struct Solid: Sendable {
            @usableFromInline let conductances: [Double]
            @usableFromInline let capacities: [Double]
            @usableFromInline let shares: [Double]
            @usableFromInline let divisors: [Double]
            @usableFromInline let skin: Double
            @usableFromInline var warmths: [Double]
            @usableFromInline var carried: [Double]

            @usableFromInline
            init(conductivity: Double, capacity: Double, every interval: Double) {
                let layers = Self.layers
                let first = (conductivity / capacity * interval).squareRoot() / 2
                var conductances: [Double] = []
                var capacities: [Double] = []
                conductances.reserveCapacity(layers + 1)
                capacities.reserveCapacity(layers)
                var thickness = first
                for layer in 0...layers {
                    conductances.append(conductivity / thickness)
                    if layer < layers { capacities.append(capacity * thickness * (1 + Self.growth) / (2 * interval)) }
                    thickness *= Self.growth
                }
                var shares: [Double] = []
                var divisors: [Double] = []
                shares.reserveCapacity(layers)
                divisors.reserveCapacity(layers)
                var deeper = 0.0
                var below = conductivity / thickness * Self.growth
                for (capacity, conductance) in zip(capacities, conductances).reversed() {
                    let divisor = capacity + conductance + below * (1 - deeper)
                    deeper = conductance / divisor
                    divisors.append(divisor)
                    shares.append(deeper)
                    below = conductance
                }
                self.conductances = conductances
                self.capacities = capacities
                self.shares = shares.reversed()
                self.divisors = divisors.reversed()
                self.skin = capacity * first / (2 * interval)
                self.warmths = [Double](repeating: 0, count: layers)
                self.carried = [Double](repeating: 0, count: layers)
            }
        }
    }

    extension Acoustics.String.Rosin.Solid {
        @usableFromInline static let layers = 24
        @usableFromInline static let growth = 1.4

        @usableFromInline var taking: Double {
            guard let conductance = conductances.first, let share = shares.first else { return 0 }
            return conductance * (1 - share)
        }

        @usableFromInline
        mutating func carry(keeping kept: Double) -> Double {
            var deeper = 0.0
            var below = 0.0
            for index in warmths.indices.reversed() {
                deeper =
                    (capacities[index, beyond: 0] * warmths[index, beyond: 0] * kept + below * deeper)
                    / divisors[index, beyond: 1]
                carried[index, beyond: 0] = deeper
                below = conductances[index, beyond: 0]
            }
            return below * deeper
        }

        @usableFromInline
        mutating func settle(under surface: Double) {
            var above = surface
            for index in warmths.indices {
                above = shares[index, beyond: 0] * above + carried[index, beyond: 0]
                warmths[index, beyond: 0] = above
            }
        }
    }
#endif

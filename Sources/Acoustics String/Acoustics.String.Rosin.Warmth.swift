#if String

    extension Acoustics.String.Rosin {
        @usableFromInline
        struct Warmth: Sendable {
            @usableFromInline let rosin: Acoustics.String.Rosin
            @usableFromInline let interval: Double
            @usableFromInline let frictions: [Double]
            @usableFromInline let step: Double
            @usableFromInline var above = 0.0
            @usableFromInline var string: Solid
            @usableFromInline var wood: Solid

            @usableFromInline
            init(_ rosin: Acoustics.String.Rosin, every interval: Double) {
                self.rosin = rosin
                self.interval = interval
                let made = Self.frictions(of: rosin)
                frictions = made.frictions
                step = made.step
                string = Solid(conductivity: Self.steel.conductivity, capacity: Self.steel.capacity, every: interval)
                wood = Solid(conductivity: Self.wood.conductivity, capacity: Self.wood.capacity, every: interval)
            }
        }
    }

    extension Acoustics.String.Rosin.Warmth {
        @usableFromInline static let steel = (conductivity: 1.4, capacity: 3000.0 * 1000)
        @usableFromInline static let radius = 250e-6
        @usableFromInline static let hair = 60e-6
        @usableFromInline static let wood = (conductivity: 0.2, capacity: 600.0 * 1680)
        @usableFromInline static let capacity = 1010.0 * 250
        @usableFromInline static let layer = 1e-6
        @usableFromInline static let measured = (force: 3.0, radius: 0.5e-3, layer: 10e-6)
        @usableFromInline static let steps = 2048

        @usableFromInline
        static func steady(_ rosin: Acoustics.String.Rosin, sliding speed: Double) -> Double {
            let radius = measured.radius
            let carried = speed * radius * measured.layer * capacity
            let conducted =
                Double.pi * radius * radius * (wood.conductivity * wood.capacity * 3 * speed / (8 * radius)).squareRoot()
            guard carried + conducted > 0 else { return 0 }
            return rosin.friction(sliding: speed) * measured.force * speed / (carried + conducted)
        }

        @usableFromInline
        static func frictions(of rosin: Acoustics.String.Rosin) -> (frictions: [Double], step: Double) {
            let fastest = 64 * Swift.max(rosin.speed.slow.underlying, rosin.speed.fast.underlying, 0x1p-10)
            let warmest = steady(rosin, sliding: fastest)
            let still = rosin.still.underlying
            guard warmest > 0, warmest.isFinite else { return ([still, still], .infinity) }
            let step = warmest / Double(steps)
            var frictions = [still]
            frictions.reserveCapacity(steps + 1)
            var slower = (warmth: 0.0, friction: still)
            var speed = fastest * 0x1p-40
            var faster = (warmth: steady(rosin, sliding: speed), friction: rosin.friction(sliding: speed))
            while frictions.count <= steps {
                let wanted = Double(frictions.count) * step
                while faster.warmth < wanted, speed < fastest {
                    if faster.warmth > slower.warmth { slower = faster }
                    speed = Swift.min(fastest, speed * 0x1.01p0)
                    faster = (steady(rosin, sliding: speed), rosin.friction(sliding: speed))
                }
                let span = faster.warmth - slower.warmth
                let along = span > 0 ? Swift.min(1, Swift.max(0, (wanted - slower.warmth) / span)) : 1
                frictions.append(slower.friction + along * (faster.friction - slower.friction))
            }
            return (frictions, step)
        }

        @usableFromInline
        var friction: Double {
            let place = Swift.max(0, above / step)
            guard let last = frictions.indices.last, place < Double(last), let index = Int(exactly: place.rounded(.down)) else {
                return frictions.last ?? rosin.sliding.underlying
            }
            let lower = frictions[index, beyond: 0]
            return lower + (place - Double(index)) * (frictions[index + 1, beyond: lower] - lower)
        }

        @usableFromInline
        mutating func cool() {
            guard above != 0 else { return }
            above = 0
            string.warmths = [Double](repeating: 0, count: string.warmths.count)
            wood.warmths = [Double](repeating: 0, count: wood.warmths.count)
        }

        @usableFromInline
        mutating func heat(sliding speed: Double, grip: Double, pressed: Double) {
            guard pressed > 0 else { return cool() }
            let speed = speed.magnitude
            let rosin = Self.layer * Self.capacity
            let fromString = string.carry(keeping: 1)
            let fromWood = wood.carry(keeping: Swift.max(0, 1 - 3 * speed * interval / (8 * Self.hair)))
            let own = rosin / interval + string.skin + wood.skin
            let leaving = speed * rosin / (Double.pi * Self.hair)
            let made = grip.magnitude * speed / (Double.pi * Self.radius * Self.radius * pressed)
            above = (own * above + made + fromString + fromWood) / (own + leaving + string.taking + wood.taking)
            string.settle(under: above)
            wood.settle(under: above)
        }
    }
#endif

#if String
    internal import Numeric

    extension Acoustics.String {
        public struct Bow: Hashable, Sendable {
            public var place: Space::Space.Length<Space.Physical, Double>
            public var speed: Velocity.Value<Double>
            public var force: Force.Value<Double>
            public var rosin: Rosin
            public var width: Space::Space.Length<Space.Physical, Double>

            public init(
                place: Space::Space.Length<Space.Physical, Double>,
                speed: Velocity.Value<Double>,
                force: Force.Value<Double>,
                rosin: Rosin = .init(),
                width: Space::Space.Length<Space.Physical, Double> = .zero
            ) {
                self.place = place
                self.speed = speed
                self.force = force
                self.rosin = rosin
                self.width = width
            }
        }
    }

    extension Acoustics.String {
        @usableFromInline
        static func grip(
            _ free: Double,
            give: Double,
            force: Double,
            rosin: Rosin,
            slipping: inout Double
        ) -> Double {
            guard force > 0, give > 0 else {
                slipping = free
                return 0
            }
            guard free != 0 else {
                slipping = 0
                return 0
            }
            let pressed = give * force
            let ahead = free.magnitude
            let direction: Double = free > 0 ? 1 : -1
            func excess(_ sliding: Double) -> Double { sliding + pressed * rosin.friction(sliding: sliding) - ahead }
            let holds = ahead <= pressed * rosin.still.underlying
            let going = slipping != 0 && (slipping > 0) == (free > 0)
            if holds && !going {
                slipping = 0
                return -free / give
            }
            var roots = InlineArray<4, Double>(repeating: 0)
            var found = 0
            let samples = 48
            var low = 0.0
            var lowExcess = excess(0)
            var sample = 1
            while sample <= samples, found < 4 {
                let high = ahead * Double.math.pow(2, -24 * Double(samples - sample) / Double(samples))
                let highExcess = sample == samples ? pressed * rosin.friction(sliding: ahead) : excess(high)
                if (lowExcess < 0) != (highExcess < 0) {
                    var a = low
                    var b = high
                    var aExcess = lowExcess
                    for _ in 0..<60 {
                        let middle = (a + b) / 2
                        let middleExcess = excess(middle)
                        if (middleExcess < 0) == (aExcess < 0) {
                            a = middle
                            aExcess = middleExcess
                        } else {
                            b = middle
                        }
                        if b - a <= 1e-15 * ahead { break }
                    }
                    roots[found] = (a + b) / 2
                    found += 1
                }
                low = high
                lowExcess = highExcess
                sample += 1
            }
            guard found > 0 else {
                slipping = 0
                return -free / give
            }
            var chosen = roots[0]
            if going {
                let last = slipping.magnitude
                for index in (1..<found) {
                    guard (roots[index] - last).magnitude < (chosen - last).magnitude else { continue }
                    chosen = roots[index]
                }
            }
            slipping = direction * chosen
            return -direction * force * rosin.friction(sliding: chosen)
        }

        @usableFromInline
        static func share(_ index: Int, along: Double, reach: Double, whole: Double) -> Double {
            guard reach > 1 else {
                let first = along.rounded(.down)
                let offset = Double(index) - first
                return offset == 0 ? 1 - (along - first) : offset == 1 ? along - first : 0
            }
            return cover((Double(index) - along) / reach) / whole
        }

        @usableFromInline
        mutating func rub(_ bow: Bow, _ slack: Double) {
            let interval = self.interval.underlying
            let along = bow.place.underlying / spacing.underlying
            let reach = bow.width.underlying / (2 * spacing.underlying)
            let first = reach > 1 ? Int((along - reach).rounded(.up)) : Int(along.rounded(.down))
            let last = reach > 1 ? Int((along + reach).rounded(.down)) : first + 1
            var whole = 0.0
            if reach > 1 {
                for index in (first...last) { whole += Self.cover((Double(index) - along) / reach) }
            }
            var moving = 0.0
            var spread = 0.0
            for index in (first...last) {
                guard index > 0 && index < count else { continue }
                let weight = Self.share(index, along: along, reach: reach, whole: whole)
                moving += weight * (across.ahead[index] - across.before[index])
                spread += weight * weight
            }
            guard spread > 0 else { return }
            var free = moving / (2 * interval) - bow.speed.underlying
            var give = slack * spread / (2 * interval)
            var turning: (index: Int, near: Double, far: Double, slack: Double)?
            if let twisting {
                let (index, near, far) = twisting.beside(bow.place.underlying)
                let line = twisting.line
                let turned =
                    near * (line.ahead[index] - line.before[index]) + far * (line.ahead[index + 1] - line.before[index + 1])
                let twistSlack = interval * interval / twisting.mass
                free += turned / (2 * interval)
                give += twistSlack * (near * near + far * far) / (2 * interval)
                turning = (index, near, far, twistSlack)
            }
            let force = Self.grip(
                free,
                give: give,
                force: bow.force.underlying,
                rosin: bow.rosin,
                slipping: &slipping
            )
            for index in (first...last) {
                guard index > 0 && index < count else { continue }
                across.ahead[index] += slack * Self.share(index, along: along, reach: reach, whole: whole) * force
            }
            if let turning {
                twisting?.line.ahead[turning.index] += turning.slack * turning.near * force
                twisting?.line.ahead[turning.index + 1] += turning.slack * turning.far * force
            }
            rubbing = Velocity.amount(free + give * force)
            gripping = Force.newtons(force)
        }
    }
#endif

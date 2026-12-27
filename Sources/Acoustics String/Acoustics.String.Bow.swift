#if String
    import Product_Macro
    internal import Numeric

    extension Acoustics.String {
        @Memberwise
        public struct Bow: Hashable, Sendable {
            public var place: Space::Space.Length<Space.Physical, Double>
            public var speed: Velocity.Value<Double>
            public var force: Force.Value<Double>
            public var rosin: Rosin = .init()
            public var width: Space::Space.Length<Space.Physical, Double> = .zero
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
            let last = slipping.magnitude
            var chosen: Double?
            let samples = 48
            var low = 0.0
            var lowExcess = excess(0)
            var sample = 1
            while sample <= samples {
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
                    let root = (a + b) / 2
                    if let nearest = chosen {
                        if (root - last).magnitude < (nearest - last).magnitude { chosen = root }
                    } else {
                        chosen = root
                        if !going { break }
                    }
                }
                low = high
                lowExcess = highExcess
                sample += 1
            }
            guard let chosen else {
                slipping = 0
                return -free / give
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
            let half = Swift.max(reach, 1)
            guard let first = Int32(exactly: (along - half).rounded(.up)), let last = Int32(exactly: (along + half).rounded(.down))
            else { return }
            let points = stride(from: Int(first), through: Int(last), by: 1)
            var whole = 0.0
            if reach > 1 {
                for index in points { whole += Self.cover((Double(index) - along) / reach) }
            }
            var moving = 0.0
            var spread = 0.0
            for index in points {
                guard index > 0 && index < count else { continue }
                let weight = Self.share(index, along: along, reach: reach, whole: whole)
                moving += weight * (across.ahead[index, beyond: 0] - across.before[index, beyond: 0])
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
                    near * (line.ahead[index, beyond: 0] - line.before[index, beyond: 0]) + far * (line.ahead[index &+ 1, beyond: 0] - line.before[index &+ 1, beyond: 0])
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
            for index in points {
                guard index > 0 else { continue }
                across.ahead[index, beyond: 0] += slack * Self.share(index, along: along, reach: reach, whole: whole) * force
            }
            if let turning {
                twisting?.line.ahead[turning.index, beyond: 0] += turning.slack * turning.near * force
                twisting?.line.ahead[turning.index &+ 1, beyond: 0] += turning.slack * turning.far * force
            }
            rubbing = Velocity.amount(free + give * force)
            gripping = Force.newtons(force)
        }
    }
#endif

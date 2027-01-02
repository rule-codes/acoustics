#if String
    import Product_Macro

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
        static func grip(_ free: Double, give: Double, most: Double) -> Double {
            guard most > 0, give > 0 else { return 0 }
            return Swift.min(Swift.max(-free / give, -most), most)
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
            let pressed = bow.force.underlying
            if warmth?.rosin != bow.rosin { warmth = Rosin.Warmth(bow.rosin, every: interval) }
            let force = Self.grip(free, give: give, most: (warmth?.friction ?? 0) * pressed)
            warmth?.heat(sliding: free + give * force, grip: force, pressed: pressed)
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

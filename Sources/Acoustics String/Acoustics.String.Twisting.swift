#if String
    internal import Numeric

    extension Acoustics.String {
        @usableFromInline
        struct Twisting: Sendable {
            @usableFromInline var line: Line
            @usableFromInline let count: Int
            @usableFromInline let spacing: Double
            @usableFromInline let wave: Double
            @usableFromInline let rise: Double
            @usableFromInline let steady: Double
            @usableFromInline let rising: Double
            @usableFromInline let mass: Double
            @usableFromInline let pull: Double
            @usableFromInline let inertia: Double

            init(_ twist: Twist, length: Double, interval: Double) {
                let speed = twist.speed.underlying
                let loss = twist.loss.underlying
                let first = Double.pi / length
                let second = 2 * first
                let rising = loss * speed / (2 * (first + second))
                self.rising = rising
                let steadily = Swift.max(0, loss * speed * first / 2 - rising * first * first)
                let least = (speed * speed * interval * interval + 4 * rising * interval).squareRoot()
                count = Swift.max(2, Int(Int32(exactly: (length / least).rounded(.down)) ?? 2))
                spacing = length / Double(count)
                wave = speed * speed * interval * interval / (spacing * spacing)
                rise = 2 * rising * interval / (spacing * spacing)
                steady = steadily * interval
                inertia = twist.inertia.underlying
                pull = inertia * speed * speed
                mass = inertia * spacing * (1 + steady)
                line = Line(count + 1)
            }
        }
    }

    extension Acoustics.String.Twisting {
        @usableFromInline
        mutating func coast() {
            line.coast(wave: wave, stiff: 0, rise: rise, steady: steady, steep: 0)
        }

        @usableFromInline
        func beside(_ place: Double) -> (index: Int, near: Double, far: Double) {
            let along = Swift.min(Swift.max(place / spacing, 0), Double(count))
            guard let whole = Int(exactly: along.rounded(.down)) else { return (0, 0, 0) }
            let index = Swift.min(whole, count - 1)
            let far = along - Double(index)
            return (index, index > 0 ? 1 - far : 0, index + 1 < count ? far : 0)
        }

        @usableFromInline
        func energy(_ interval: Double) -> Double {
            let taut = pull / spacing
            let lagging = inertia * rising / (2 * interval * spacing)
            var total = 0.0
            var points = zip(line.now, line.before).makeIterator()
            guard var left = points.next() else { return total }
            var following = points.next()
            while let point = following {
                following = points.next()
                let speed = following == nil ? 0 : (point.0 - point.1) / interval
                let stretch = point.0 - left.0
                let stretched = point.1 - left.1
                total += inertia * spacing * speed * speed / 2
                total += taut * stretch * stretched / 2
                total -= lagging * (stretch - stretched) * (stretch - stretched)
                left = point
            }
            return total
        }
    }
#endif

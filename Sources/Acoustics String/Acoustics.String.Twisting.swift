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
                count = Swift.max(2, Int(length / least))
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
            let index = Swift.min(Int(along.rounded(.down)), count - 1)
            let far = along - Double(index)
            return (index, index > 0 ? 1 - far : 0, index + 1 < count ? far : 0)
        }

        @usableFromInline
        func energy(_ interval: Double) -> Double {
            let taut = pull / spacing
            let lagging = inertia * rising / (2 * interval * spacing)
            var total = 0.0
            for index in line.now.indices.dropFirst() {
                let speed = index == line.now.endIndex - 1 ? 0 : (line.now[index] - line.before[index]) / interval
                let stretch = line.now[index] - line.now[index - 1]
                let stretched = line.before[index] - line.before[index - 1]
                total += inertia * spacing * speed * speed / 2
                total += taut * stretch * stretched / 2
                total -= lagging * (stretch - stretched) * (stretch - stretched)
            }
            return total
        }
    }
#endif

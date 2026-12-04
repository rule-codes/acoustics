#if Contact
    internal import Numeric

    extension Acoustics.String {
        /// The twisting wave as the grid steps it: a line of its own, with its own spacing, rigid at the nut and bridge.
        @usableFromInline
        struct Twisting: Sendable {
            @usableFromInline var line: Line
            @usableFromInline let count: Int
            @usableFromInline let spacing: Double
            @usableFromInline let wave: Double
            @usableFromInline let rise: Double
            @usableFromInline let steady: Double
            /// The loss that grows with the wavenumber squared, in m²/s.
            @usableFromInline let rising: Double
            /// A point's mass, with the steady loss's share, as the bow's force moves it.
            @usableFromInline let mass: Double
            /// The pull along the twisting line, inertia × speed².
            @usableFromInline let pull: Double
            @usableFromInline let inertia: Double

            /// WHY: a twist runs several times faster than a wave across, so on the string's grid it would need steps
            /// several times shorter. It gets a grid of its own, as coarse as its speed allows, which costs a few dozen
            /// points at most.
            ///
            /// A loss the same share of every mode's energy decays mode n at η ω_n / 2. The grid's losses are a + b β²;
            /// they are matched to that at the first two modes, and lose more above, where the bow hardly drives the
            /// twist.
            init(_ twist: Twist, length: Double, interval: Double) {
                let speed = twist.speed.underlying
                let loss = twist.loss.underlying
                let first = Double.pi / length
                let second = 2 * first
                let rising = loss * speed / (2 * (first + second))
                self.rising = rising
                let steadily = Swift.max(0, loss * speed * first / 2 - rising * first * first)
                // WHY: von Neumann on the step: h² ≥ c²k² + 4 b k keeps every mode bounded.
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

            /// Where every point of the twisting line would be one step on, with nothing touching it.
            @usableFromInline
            mutating func coast() {
                line.coast(wave: wave, stiff: 0, rise: rise, steady: steady, steep: 0)
            }

            /// The point at or before `place` on the twisting line, and the share of the bow it and the next take. The
            /// rigid ends take none.
            @usableFromInline
            func beside(_ place: Double) -> (index: Int, near: Double, far: Double) {
                let along = Swift.min(Swift.max(place / spacing, 0), Double(count))
                let index = Swift.min(Int(along.rounded(.down)), count - 1)
                let far = along - Double(index)
                return (index, index > 0 ? 1 - far : 0, index + 1 < count ? far : 0)
            }

            /// The energy in the twisting.
            ///
            /// WHY the last term: the loss that grows with β² is taken over the last step, so what the step keeps from
            /// falling is the energy less σ₁ / (2k) times the stretch's change over that step; with it the sum only falls.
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
    }
#endif

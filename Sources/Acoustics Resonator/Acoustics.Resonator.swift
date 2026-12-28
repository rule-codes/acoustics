#if Resonator
    internal import Numeric

    extension Acoustics {
        public struct Resonator: Sendable {
            public let interval: Time.Duration.Value<Double>
            public let stiffening: Stiffness.Cubic.Value<Double>
            public let ears: Int
            public private(set) var touching = false
            public private(set) var force = Force.Value<Double>.zero
            public private(set) var heard: [Double]
            public let ports: Int
            public private(set) var felt: [Space::Space.Length<Space.Physical, Double>]
            @usableFromInline var driven: [Double]
            var resonances: [Resonance]
            var gains: [Mode.Heard]
            @usableFromInline var striker: Striker?
            @usableFromInline var place = 0.0
            @usableFromInline var placed = 0.0

            public init(
                _ modes: [Mode],
                stiffening: Stiffness.Cubic.Value<Double> = .zero,
                every interval: Time.Duration.Value<Double>
            ) {
                self.interval = interval
                let interval = interval.underlying
                self.stiffening = stiffening
                let heard = modes.min { $0.heard.count < $1.heard.count }?.heard.map { _ in 0.0 } ?? []
                let ears = heard.count
                self.ears = ears
                self.heard = heard
                let felt =
                    modes.min { $0.driven.count < $1.driven.count }?.driven.map { _ in
                        Space::Space.Length<Space.Physical, Double>.zero
                    } ?? []
                let ports = felt.count
                self.ports = ports
                self.felt = felt
                self.resonances = modes.map { mode in
                    let angle = 2 * Double.pi * mode.frequency.underlying
                    let half = Double.math.sin(angle * interval / 2)
                    return Resonance(
                        warped: 4 * half * half,
                        loss: mode.decay.underlying * interval,
                        mass: mode.mass.underlying,
                        reach: mode.reach,
                        stretch: mode.stretch
                    )
                }
                var driven: [Double] = []
                driven.reserveCapacity(modes.count.saturating.multiply(by: ports))
                var gains: [Mode.Heard] = []
                gains.reserveCapacity(modes.count.saturating.multiply(by: ears))
                for mode in modes {
                    driven.append(contentsOf: mode.driven.prefix(ports))
                    let angle = 2 * Double.pi * mode.frequency.underlying
                    for ear in mode.heard.prefix(ears) {
                        gains.append(
                            Mode.Heard(
                                moving: ear.moving / (interval * interval),
                                turning: ear.turning * angle / (2 * interval)
                            )
                        )
                    }
                }
                self.driven = driven
                self.gains = gains
            }
        }
    }

    extension Acoustics.Resonator {
        public var displacements: [Space::Space.Length<Space.Physical, Double>] {
            resonances.map { Space.Physical.metres($0.now) }
        }

        @usableFromInline
        var reached: Double {
            var sum = 0.0
            for mode in resonances { sum += mode.reach * mode.now }
            return sum
        }

        public mutating func displace(
            to displacements: [Space::Space.Length<Space.Physical, Double>],
            moving velocities: [Velocity.Value<Double>] = []
        ) {
            let interval = self.interval.underlying
            for index in resonances.indices {
                guard index < displacements.count else { break }
                let displacement = displacements[index].underlying
                resonances[index].now = displacement
                resonances[index].before =
                    displacement - (index < velocities.count ? velocities[index].underlying : 0) * interval
            }
        }

        public mutating func strike(with striker: Acoustics.Striker, at speed: Velocity.Value<Double>) {
            self.striker = striker
            place = reached
            placed = place - speed.underlying * interval.underlying
            touching = false
        }

        public var struck: Bool { striker != nil }

        public var energy: Energy.Value<Double> {
            let interval = self.interval.underlying
            var total = 0.0
            var reached = 0.0
            var reachedBefore = 0.0
            var spread = 0.0
            var spreadBefore = 0.0
            for mode in resonances {
                let velocity = (mode.now - mode.before) / interval
                let stiffness = mode.mass * mode.warped / (interval * interval)
                total += mode.mass * velocity * velocity / 2 + stiffness * mode.now * mode.before / 2
                reached += mode.reach * mode.now
                reachedBefore += mode.reach * mode.before
                spread += mode.stretch * mode.now * mode.now
                spreadBefore += mode.stretch * mode.before * mode.before
            }
            total += stiffening.underlying * spread * spreadBefore / 4
            if let striker {
                let velocity = (place - placed) / interval
                total += striker.mass.underlying * velocity * velocity / 2
                total +=
                    (Self.energy(of: striker, pressed: place - reached)
                        + Self.energy(of: striker, pressed: placed - reachedBefore))
                    / 2
            }
            return Energy.joules(total)
        }

        public mutating func advance(driven forces: [Force.Value<Double>] = [], unread: [Bool] = []) {
            let interval = self.interval.underlying
            var spread = 0.0
            if stiffening != .zero {
                for mode in resonances { spread += mode.stretch * mode.now * mode.now }
            }
            let tension = stiffening.underlying * spread
            let step = interval * interval
            var free = 0.0
            var give = 0.0
            var reachedBefore = 0.0
            var pushes = driven.makeIterator()
            for index in resonances.indices {
                let mode = resonances[index]
                let extra = tension == 0 ? 0 : tension * mode.stretch / mode.mass * step / 2
                let weight = 1 + mode.loss + extra
                var next =
                    (2 * mode.now - (1 - mode.loss + extra) * mode.before - mode.warped * mode.now)
                    / weight
                if !forces.isEmpty {
                    var pushed = 0.0
                    for port in felt.indices {
                        if let drive = pushes.next(), port < forces.count, forces[port].underlying != 0 {
                            pushed += drive * forces[port].underlying
                        }
                    }
                    next += step * pushed / (mode.mass * weight)
                }
                let lean = step * mode.reach / (mode.mass * weight)
                resonances[index].ahead = next
                resonances[index].lean = lean
                reachedBefore += mode.reach * mode.before
                free += mode.reach * next
                give += mode.reach * lean
            }
            var push = 0.0
            if let striker {
                let coasting = 2 * place - placed
                let last = placed - reachedBefore
                let wanted = coasting - free - last
                push = Self.push(striker, from: last, wanted: wanted, slack: step / striker.mass.underlying + give)
                let next = coasting - step * push / striker.mass.underlying
                placed = place
                place = next
                touching = push > 0
                if !touching, place < placed, last + wanted < 0 { self.striker = nil }
            } else {
                touching = false
            }
            force = Force.newtons(push)
            for ear in heard.indices { heard[ear] = 0 }
            for port in felt.indices { felt[port] = .zero }
            var hearing = gains.makeIterator()
            var feeling = driven.makeIterator()
            for index in resonances.indices {
                let mode = resonances[index]
                let next = mode.ahead + mode.lean * push
                let quickening = next - 2 * mode.now + mode.before
                let speed = next - mode.before
                for ear in heard.indices {
                    if let gain = hearing.next() {
                        heard[ear] += gain.moving * quickening - gain.turning * speed
                    }
                }
                for port in felt.indices {
                    if let drive = feeling.next(), !(port < unread.count && unread[port]) {
                        felt[port] += Space.Physical.metres(drive * next)
                    }
                }
                resonances[index].before = mode.now
                resonances[index].now = next
            }
        }

        static func push(
            _ striker: Acoustics.Striker,
            from last: Double,
            wanted: Double,
            slack: Double
        )
            -> Double
        {
            guard last > 0 || last + wanted > 0 else { return 0 }
            func secant(_ change: Double) -> Double {
                change.magnitude < 1e-13
                    ? force(of: striker, pressed: last + change / 2)
                    : (energy(of: striker, pressed: last + change) - energy(of: striker, pressed: last)) / change
            }
            var high = wanted
            var low =
                wanted - slack
                * Swift.max(force(of: striker, pressed: last), force(of: striker, pressed: last + wanted))
            var count = 0
            while count < 64 {
                let middle = low + (high - low) / 2
                if middle + slack * secant(middle) - wanted > 0 { high = middle } else { low = middle }
                count += 1
            }
            return secant(low + (high - low) / 2)
        }

        static func force(of striker: Acoustics.Striker, pressed compression: Double) -> Double {
            striker.contact.force(pressed: Space.Physical.metres(compression)).underlying
        }

        static func energy(of striker: Acoustics.Striker, pressed compression: Double) -> Double {
            striker.contact.energy(pressed: Space.Physical.metres(compression)).underlying
        }
    }

    extension Acoustics.Resonator: Swift::Hashable {}
#endif

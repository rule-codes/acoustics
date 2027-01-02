#if String
    internal import Numeric

    extension Acoustics {
        public struct String: Sendable {
            public let length: Space::Space.Length<Space.Physical, Double>
            public let tension: Force.Value<Double>
            public let density: Density.Linear.Value<Double>
            public let stiffness: Rigidity.Flexural.Value<Double>
            @usableFromInline let stepped: Rigidity.Flexural.Value<Double>
            @usableFromInline let damping: Damping
            @usableFromInline let pulls: [Double]
            @usableFromInline let follows: [Double]
            public let interval: Time.Duration.Value<Double>
            public let spacing: Space::Space.Length<Space.Physical, Double>
            public let count: Int
            public let board: Board?
            public var fingers: [Finger] = []
            public var bow: Bow?
            public var twist: Twist? {
                didSet {
                    guard twist != oldValue else { return }
                    twisting = twist.map { Twisting($0, length: length.underlying, interval: interval.underlying) }
                }
            }
            @usableFromInline var twisting: Twisting?
            public internal(set) var rubbing: Velocity.Value<Double> = .zero
            public internal(set) var gripping: Force.Value<Double> = .zero
            @usableFromInline var warmth: Rosin.Warmth?
            @usableFromInline var up: Line
            @usableFromInline var across: Line
            @usableFromInline var top: [Double]
            @usableFromInline var held: [Double] = []
            @usableFromInline var pattern: [Int] = []
            @usableFromInline var factorings: [(places: [Double], matrix: [Double])] = []
            @usableFromInline var layout = Layout()
            @usableFromInline var work = Work()
            @usableFromInline var plain = false

            public init(
                length: Space::Space.Length<Space.Physical, Double>,
                tension: Force.Value<Double>,
                density: Density.Linear.Value<Double>,
                stiffness: Rigidity.Flexural.Value<Double> = .zero,
                losses: Losses = .none,
                board: Board? = nil,
                every interval: Time.Duration.Value<Double>
            ) {
                var spacing = 0.0
                var damping = Damping(steady: .zero, rising: .zero, steep: 0)
                for _ in 0..<3 {
                    damping = Damping(
                        matching: { frequency in
                            losses.decay(
                                at: Frequency.hertz(frequency),
                                tension: tension,
                                density: density,
                                stiffness: stiffness
                            ).underlying
                        },
                        length: length.underlying,
                        speed: tension.underlying / density.underlying,
                        bending: stiffness.underlying / density.underlying,
                        top: Swift.min(16_000, 0.25 / interval.underlying),
                        spacing: spacing,
                        every: interval.underlying,
                        remembering: true
                    )
                    let grid = Self.grid(
                        length: length.underlying,
                        tension: tension.underlying,
                        density: density.underlying,
                        stiffness: stiffness.underlying,
                        damping: damping,
                        interval: interval.underlying
                    )
                    let next = length.underlying / grid.count
                    if next == spacing { break }
                    spacing = next
                }
                self.init(
                    length: length,
                    tension: tension,
                    density: density,
                    stiffness: stiffness,
                    damping: damping,
                    board: board,
                    every: interval
                )
            }

            public init(
                length: Space::Space.Length<Space.Physical, Double>,
                tension: Force.Value<Double>,
                density: Density.Linear.Value<Double>,
                stiffness: Rigidity.Flexural.Value<Double> = .zero,
                decay: Decay,
                board: Board? = nil,
                every interval: Time.Duration.Value<Double>
            ) {
                self.init(
                    length: length,
                    tension: tension,
                    density: density,
                    stiffness: stiffness,
                    damping: Damping(steady: decay.steady, rising: decay.rising, steep: 0),
                    board: board,
                    every: interval
                )
            }

            init(
                length: Space::Space.Length<Space.Physical, Double>,
                tension: Force.Value<Double>,
                density: Density.Linear.Value<Double>,
                stiffness: Rigidity.Flexural.Value<Double>,
                damping: Damping,
                board: Board?,
                every interval: Time.Duration.Value<Double>
            ) {
                self.length = length
                self.tension = tension
                self.density = density
                self.stiffness = stiffness
                self.damping = damping
                self.board = board
                self.interval = interval
                let length = length.underlying
                let grid = Self.grid(
                    length: length,
                    tension: tension.underlying,
                    density: density.underlying,
                    stiffness: stiffness.underlying,
                    damping: damping,
                    interval: interval.underlying
                )
                self.stepped = Rigidity.Flexural.amount(grid.stepped)
                self.count = Swift.max(2, Int(Int32(exactly: grid.count) ?? 2))
                let spacing = length / Double(count)
                self.spacing = Space.Physical.metres(spacing)
                let step = interval.underlying * interval.underlying
                self.pulls = damping.memory.map { $0.strength * step / (spacing * spacing) }
                self.follows = damping.memory.map { 1 - Double.math.exp(-interval.underlying / $0.time) }
                self.up = Line(count + 1, memory: damping.memory.count)
                self.across = Line(count + 1, memory: damping.memory.count)
                self.top = (0...count).map { index in
                    guard let board, Double(index) * spacing <= board.reach.underlying else { return -Double.infinity }
                    return -board.clearance(Space.Physical.metres(Double(index) * spacing)).underlying
                }
            }
        }
    }

    extension Acoustics.String {
        static func grid(
            length: Double,
            tension: Double,
            density: Double,
            stiffness: Double,
            damping: Damping,
            interval: Double
        ) -> (count: Double, stepped: Double) {
            let step = interval * interval
            let wave = (tension / density + damping.strength) * step + 4 * damping.rising.underlying * interval
            let steep = 64 * damping.steep * interval
            func points(_ stiff: Double) -> Double {
                let least = ((wave + (wave * wave + 16 * stiff / density * step + steep).squareRoot()) / 2)
                    .squareRoot()
                return Swift.max(2, (length / least).rounded(.down))
            }
            var sized = stiffness
            var raised = stiffness
            for _ in 0..<8 {
                let spacing = length / points(sized)
                let speed = tension / density
                raised = stiffness + density * speed * (spacing * spacing - speed * step) / 12
                if raised <= sized { break }
                sized = raised
            }
            return (points(sized), Swift.min(raised, sized))
        }
    }

    extension Acoustics.String {
        public var frequency: Frequency.Value<Double> {
            let tension = self.tension.underlying
            let density = self.density.underlying
            let stiffness = self.stiffness.underlying
            let wavenumber = Double.pi / length.underlying
            return Frequency.hertz(
                (tension / density * wavenumber * wavenumber
                    + stiffness / density * wavenumber * wavenumber * wavenumber * wavenumber).squareRoot()
                    / (2 * Double.pi)
            )
        }

        public func decay(at wavenumber: Wavenumber.Value<Double>) -> Decay::Decay.Value<Double> {
            let beta = wavenumber.underlying
            let angular =
                ((tension.underlying * beta * beta + stiffness.underlying * beta * beta * beta * beta) / density.underlying)
                .squareRoot()
            return Decay::Decay.amount(damping.decay(beta, angular: angular, spacing: spacing.underlying))
        }

        public var shape: [Offset<Space::Space.Measure<1, Space.Physical>>] {
            let rising = up.now.span
            let sliding = across.now.span
            var shape: [Offset<Space::Space.Measure<1, Space.Physical>>] = []
            shape.reserveCapacity(rising.count)
            var index = 0
            while index < rising.count, index < sliding.count {
                shape.append(Offset(up: Space.Physical.metres(rising[index]), across: Space.Physical.metres(sliding[index])))
                index += 1
            }
            return shape
        }

        public var pull: Offset<Force> {
            let tension = self.tension.underlying
            let stepped = self.stepped.underlying
            let spacing = self.spacing.underlying
            return Offset(
                up: Force.newtons(Self.pull(up, tension / spacing, stepped / (spacing * spacing * spacing))),
                across: Force.newtons(Self.pull(across, tension / spacing, stepped / (spacing * spacing * spacing)))
            )
        }

        @usableFromInline
        static func pull(_ line: Line, _ taut: Double, _ stiff: Double) -> Double {
            var (second, next, end) = (0.0, 0.0, 0.0)
            for point in line.now.suffix(3) { (second, next, end) = (next, end, point) }
            return -taut * (end - next) - stiff * (end - 2 * next + second)
        }

        public mutating func displace(
            _ shape: (Space::Space.Length<Space.Physical, Double>) -> Offset<Space::Space.Measure<1, Space.Physical>>
        ) {
            var rising: [Double] = []
            var sliding: [Double] = []
            rising.reserveCapacity(up.now.count)
            sliding.reserveCapacity(across.now.count)
            for index in up.now.indices {
                let offset = index == 0 ? Offset.zero : shape(Space.Physical.metres(Double(index) * spacing.underlying))
                rising.append(offset.up.underlying)
                sliding.append(offset.across.underlying)
            }
            rest(&up, at: rising)
            rest(&across, at: sliding)
            pattern = []
        }

        func rest(_ line: inout Line, at points: [Double]) {
            line.now = points
            line.before = points
            line.bent = Self.bend(points)
            line.kept.removeAll(keepingCapacity: true)
            for _ in damping.memory { line.kept.append(contentsOf: points) }
        }

        @usableFromInline
        static func bend(_ line: [Double]) -> [Double] {
            var bent: [Double] = []
            bent.reserveCapacity(line.count)
            var (second, next) = (0.0, 0.0)
            let points = line.span
            var index = 0
            while index < points.count {
                let point = points[index]
                if index > 1 { bent.append(point - 2 * next + second) }
                if index == 0 || index == line.endIndex - 1 { bent.append(0) }
                (second, next) = (next, point)
                index += 1
            }
            return bent
        }

        public var energy: Energy.Value<Double> {
            let interval = self.interval.underlying
            let density = self.density.underlying
            let spacing = self.spacing.underlying
            let taut = tension.underlying / spacing
            let stiff = stepped.underlying / (spacing * spacing * spacing)
            let presses = fingers.isEmpty ? [] : presses()
            let regions = regions(presses)
            var total = 0.0
            var firm = [Double](repeating: stiff, count: top.count)
            for region in regions {
                for index in region.removed { firm[index, beyond: 0] = 0 }
            }
            for line in [up, across] {
                let curvature = Self.bend(line.now)
                let former = Self.bend(line.before)
                let now = line.now.span
                let before = line.before.span
                let curves = curvature.span
                let formers = former.span
                let firmness = firm.span
                var index = 1
                while index < now.count, index < before.count, index < curves.count, index < formers.count, index < firmness.count {
                    let speed = index == line.now.endIndex - 1 ? 0 : (now[index] - before[index]) / interval
                    total += density * spacing * speed * speed / 2
                    total += taut * (now[index] - now[index - 1]) * (before[index] - before[index - 1]) / 2
                    total += firmness[index] * curves[index] * formers[index] / 2
                    index += 1
                }
                var remembered = line.kept.span
                for part in damping.memory {
                    let row = remembered.extracting(first: now.count)
                    var point = 0
                    while point + 1 < now.count, point + 1 < row.count {
                        let lag = now[point] - row[point]
                        let next = now[point + 1] - row[point + 1]
                        total += density * part.strength * (next - lag) * (next - lag) / (2 * spacing)
                        point += 1
                    }
                    remembered = remembered.extracting(droppingFirst: now.count)
                }
            }
            let kept = patterned
            for region in regions {
                for before in [false, true] {
                    var level =
                        vertices(region, before ? up.before : up.now, before ? across.before : across.now, before: before)
                    if !kept {
                        var unused: [Double] = []
                        level = solve(region, presses, from: level, toward: level, start: level, .rest, factored: &unused)
                    }
                    total += stored(region, presses, level.0, level.1) / 2
                }
            }
            let floors = floors(outside: regions)
            var index = 1
            while index + 1 < floors.count {
                let floor = floors[index, beyond: -Double.infinity]
                total += lying(floor, up.now[index, beyond: 0]) / 2
                total += lying(floor, up.before[index, beyond: 0]) / 2
                index += 1
            }
            if let twisting { total += twisting.energy(interval) }
            return Energy.joules(total)
        }
    }

    extension Acoustics.String {
        func floors(outside regions: [Region]) -> [Double] {
            var floors = top
            for region in regions {
                for vertex in region.vertices { floors[vertex, beyond: 0] = -Double.infinity }
            }
            return floors
        }

        static func slot(of vertex: Int) -> Int { 4 &* ~vertex }

        @usableFromInline
        func lying(_ index: Int, _ up: Double) -> Double { lying(top[index, beyond: -Double.infinity], up) }

        func lying(_ floor: Double, _ up: Double) -> Double {
            guard let board else { return 0 }
            return spacing.underlying * board.contact.energy(pressed: Space.Physical.metres(floor - up)).underlying
        }

        @usableFromInline
        func lifting(_ floor: Double, _ up: Double) -> Double {
            var push = 0.0
            if let board {
                push = spacing.underlying * board.contact.force(pressed: Space.Physical.metres(floor - up)).underlying
            }
            return push
        }

        @usableFromInline
        mutating func keep(_ presses: [Press], _ regions: [Region]) {
            held = [Double](repeating: 0, count: 4 * presses.count)
            for region in regions {
                for before in [false, true] {
                    var level = vertices(
                        region,
                        before ? up.before : up.now,
                        before ? across.before : across.now,
                        before: before,
                        straight: true
                    )
                    var unused: [Double] = []
                    level = solve(region, presses, from: level, toward: level, start: level, .rest, factored: &unused)
                    for (vertex, (rising, sliding)) in zip(region.vertices, zip(level.0, level.1)) where vertex < 0 {
                        let slot = Self.slot(of: vertex) &+ (before ? 2 : 0)
                        held[slot, beyond: 0] = rising
                        held[slot &+ 1, beyond: 0] = sliding
                    }
                }
            }
            pattern = fingers.map(samples)
        }

        public mutating func advance(end: Offset<Space::Space.Measure<1, Space.Physical>> = .zero) {
            let interval = self.interval.underlying
            let tension = self.tension.underlying
            let density = self.density.underlying
            let spacing = self.spacing.underlying
            let step = interval * interval
            let wave = tension * step / (density * spacing * spacing)
            let stiff = stepped.underlying * step / (density * spacing * spacing * spacing * spacing)
            let rise = 2 * damping.rising.underlying * interval / (spacing * spacing)
            let steady = damping.steady.underlying * interval
            let steep = 2 * damping.steep * interval / (spacing * spacing * spacing * spacing)
            up.coast(wave: wave, stiff: stiff, rise: rise, steady: steady, steep: steep, pulls: pulls)
            across.coast(wave: wave, stiff: stiff, rise: rise, steady: steady, steep: steep, pulls: pulls)
            twisting?.coast()
            let mass = density * spacing * (1 + steady)
            let slack = step / mass
            let (presses, regions) = laid()
            if regions.isEmpty {
                pattern = []
                held = []
                factorings = []
            } else {
                up.ahead[count, beyond: 0] = end.up.underlying
                across.ahead[count, beyond: 0] = end.across.underlying
                if !patterned { keep(presses, regions) }
                let shared = 1 + steady
                for region in regions {
                    for index in region.removed {
                        let upCurve = up.bend[index, beyond: 0] * stiff / shared
                        let acrossCurve = across.bend[index, beyond: 0] * stiff / shared
                        up.ahead[index &- 1, beyond: 0] += upCurve
                        up.ahead[index, beyond: 0] -= 2 * upCurve
                        up.ahead[index &+ 1, beyond: 0] += upCurve
                        across.ahead[index &- 1, beyond: 0] += acrossCurve
                        across.ahead[index, beyond: 0] -= 2 * acrossCurve
                        across.ahead[index &+ 1, beyond: 0] += acrossCurve
                    }
                }
                up.ahead[0, beyond: 0] = 0
                across.ahead[0, beyond: 0] = 0
                up.ahead[count, beyond: 0] = end.up.underlying
                across.ahead[count, beyond: 0] = end.across.underlying
            }
            if board != nil {
                let floors = floors(outside: regions)
                for index in floors.indices.dropFirst().dropLast() {
                    let floor = floors[index, beyond: -Double.infinity]
                    guard floor > up.ahead[index, beyond: 0] || floor > up.before[index, beyond: 0] else { continue }
                    settle(index, floor, mass, slack)
                }
            }
            if !regions.isEmpty {
                var work = self.work
                self.work = Work()
                defer { self.work = work }
                var assembled = layout.assembled
                layout.assembled = []
                defer { layout.assembled = assembled }
                var (from, toward, start) = (work.from, work.toward, work.level)
                work.from = ([], [])
                work.toward = ([], [])
                work.level = ([], [])
                defer { (work.from, work.toward, work.level) = (from, toward, start) }
                var factorings: [(places: [Double], matrix: [Double])] = []
                factorings.reserveCapacity(regions.count)
                for (number, region) in regions.enumerated() {
                    vertices(region, up.before, across.before, before: true, into: &from)
                    vertices(region, up.ahead, across.ahead, before: false, into: &toward)
                    Self.size(&start.up, toward.up.count)
                    Self.size(&start.across, toward.across.count)
                    let ups = zip(from.up, toward.up)
                    let acrosses = zip(from.across, toward.across)
                    for (index, (vertex, (rising, sliding))) in zip(region.vertices, zip(ups, acrosses)).enumerated() {
                        if vertex < 0 {
                            start.up[index, beyond: 0] = 2 * rising.1 - rising.0
                            start.across[index, beyond: 0] = 2 * sliding.1 - sliding.0
                        } else if vertex > 0, vertex < count {
                            start.up[index, beyond: 0] = 2 * up.now[vertex, beyond: 0] - rising.0
                            start.across[index, beyond: 0] = 2 * across.now[vertex, beyond: 0] - sliding.0
                        } else {
                            start.up[index, beyond: 0] = rising.1
                            start.across[index, beyond: 0] = sliding.1
                        }
                    }
                    let last = self.factorings[number, beyond: ([], [])]
                    var factored = last.places == region.places ? last.matrix : []
                    var matrix = assembled[number, beyond: []]
                    assembled[number, beyond: []] = []
                    solve(
                        region,
                        presses,
                        from: from,
                        toward: toward,
                        start: &start,
                        .step(slack: slack),
                        factored: &factored,
                        assembled: &matrix,
                        work: &work
                    )
                    assembled[number, beyond: []] = matrix
                    factorings.append((region.places, factored))
                    for (vertex, (rising, sliding)) in zip(region.vertices, zip(start.up, start.across)) {
                        if vertex > 0, vertex < count {
                            up.ahead[vertex, beyond: 0] = rising
                            across.ahead[vertex, beyond: 0] = sliding
                        } else if vertex < 0 {
                            let slot = Self.slot(of: vertex)
                            held[slot &+ 2, beyond: 0] = held[slot, beyond: 0]
                            held[slot &+ 3, beyond: 0] = held[slot &+ 1, beyond: 0]
                            held[slot, beyond: 0] = rising
                            held[slot &+ 1, beyond: 0] = sliding
                        }
                    }
                }
                self.factorings = factorings
            }
            if let bow {
                rub(bow, slack)
            } else {
                warmth?.cool()
                rubbing = .zero
                gripping = .zero
            }
            up.turn(end: end.up.underlying, follows: follows)
            across.turn(end: end.across.underlying, follows: follows)
            twisting?.line.turn(end: 0)
        }

        @usableFromInline
        mutating func settle(_ index: Int, _ floor: Double, _ mass: Double, _ slack: Double) {
            let interval = self.interval.underlying
            let wasUp = up.before[index, beyond: 0]
            let wasAcross = across.before[index, beyond: 0]
            var nextUp = Contact.settle(
                from: Space.Physical.metres(wasUp),
                toward: Space.Physical.metres(up.ahead[index, beyond: 0]),
                mass: Mass.kilograms(mass),
                every: self.interval,
                energy: { Energy.joules(lying(floor, $0.underlying)) },
                slope: { Force.newtons(-lifting(floor, $0.underlying)) }
            ).underlying
            var nextAcross = across.ahead[index, beyond: 0]
            if let board, board.friction > .zero || board.damping > .zero, case let push = lifting(floor, nextUp), push > 0 {
                let drag = slack * push / (2 * interval)
                nextUp = wasUp + (nextUp - wasUp) / (1 + drag * board.damping.underlying)
                nextAcross =
                    wasAcross
                    + Self.rub(
                        nextAcross - wasAcross,
                        slack * push * board.friction.underlying,
                        2 * interval * board.creep.underlying
                    )
            }
            up.ahead[index, beyond: 0] = nextUp
            across.ahead[index, beyond: 0] = nextAcross
        }

        @usableFromInline
        static func rub(_ slide: Double, _ grip: Double, _ creep: Double) -> Double {
            guard grip > 0 else { return slide }
            let held = slide / (1 + grip / creep)
            if held.magnitude <= creep { return held }
            return slide > 0 ? slide - grip : slide + grip
        }
    }
#endif

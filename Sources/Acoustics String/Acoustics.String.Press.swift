#if String
    import Standard_Library_Extensions
    import Standard_Library_Extensions_Span

    extension Acoustics.String {
        @usableFromInline
        struct Press: Sendable {
            @usableFromInline var place: Double
            @usableFromInline var finger: Int
            @usableFromInline var share: Double

            @usableFromInline
            init(place: Double, finger: Int, share: Double) {
                self.place = place
                self.finger = finger
                self.share = share
            }
        }
    }

    extension Acoustics.String {
        @usableFromInline
        static func cover(_ off: Double) -> Double {
            guard off.magnitude < 1 else { return 0 }
            let rest = 1 - off * off
            return rest * rest
        }

        @usableFromInline
        static func whole(_ number: Double) -> Int { Int(exactly: number) ?? 0 }

        @usableFromInline
        func samples(_ finger: Finger) -> Int {
            guard !finger.place.underlying.isNaN,
                let half = UInt32(exactly: (finger.width.underlying / spacing.underlying).rounded(.up))
            else { return 0 }
            return 2 * Int(half) + 1
        }

        @usableFromInline
        func presses() -> [Press] {
            var presses: [Press] = []
            let length = self.length.underlying
            for (which, finger) in fingers.enumerated() {
                let reach = finger.width.underlying / 2
                let count = samples(finger)
                var whole = 0.0
                for sample in (0..<count) { whole += Self.cover(-1 + Double(2 * sample + 1) / Double(count)) }
                for sample in (0..<count) {
                    let off = -1 + Double(2 * sample + 1) / Double(count)
                    presses.append(
                        Press(
                            place: Swift.min(Swift.max(finger.place.underlying + reach * off, 0), length),
                            finger: which,
                            share: Self.cover(off) / whole
                        )
                    )
                }
            }
            return presses
        }

        @usableFromInline
        func regions(_ presses: [Press]) -> [Region] {
            let spacing = self.spacing.underlying
            var spans: [(presses: ArraySlice<Press>, start: Double, end: Double, low: Int, high: Int)] = []
            var free = presses[...]
            while let start = free.first, case let held = free.prefix(while: { $0.finger == start.finger }), let end = held.last {
                let low = Self.whole((start.place / spacing).rounded(.down))
                let high = Swift.min(count, Self.whole((end.place / spacing).rounded(.up)))
                spans.append((held, start.place, end.place, low, high))
                free = free.dropFirst(held.count)
            }
            spans.sort { $0.low < $1.low }
            var regions: [Region] = []
            var apart = spans[...]
            while let first = apart.first {
                var reach = first.high &+ 2
                let joined = apart.dropFirst().prefix { span in
                    guard span.low &- 2 <= reach else { return false }
                    reach = Swift.max(reach, span.high &+ 2)
                    return true
                }
                let group = apart.prefix(joined.count + 1)
                regions.append(region(group))
                apart = apart.dropFirst(group.count)
            }
            return regions
        }

        @usableFromInline
        func region(_ spans: ArraySlice<(presses: ArraySlice<Press>, start: Double, end: Double, low: Int, high: Int)>) -> Region {
            let spacing = self.spacing.underlying
            let tension = self.tension.underlying
            let stiffness = stepped.underlying
            let shortest = spacing * 0x1p-20
            var region = Region()
            var lowest = count
            var highest = 0
            for span in spans {
                lowest = Swift.min(lowest, span.low)
                highest = Swift.max(highest, span.high)
            }
            region.removed = top.indices.dropLast().dropFirst(Swift.max(1, lowest &- 1)).prefix { $0 <= highest &+ 1 }

            var nodes: [(along: Double, order: Int, vertex: Int, place: Double)] = []
            for point in top.indices.dropFirst(Swift.max(0, lowest &- 2)).prefix(while: { $0 <= highest &+ 2 }) {
                nodes.append((Double(point), 1, point, Double(point) * spacing))
            }
            for span in spans {
                let middle = (span.start + span.end) / 2
                for (index, press) in zip(span.presses.indices, span.presses) {
                    nodes.append((press.place / spacing, press.place <= middle ? 2 : 0, ~index, press.place))
                }
            }
            nodes.sort { $0.along < $1.along || ($0.along == $1.along && $0.order < $1.order) }
            region.vertices = nodes.map { $0.vertex }
            region.places = nodes.map { $0.place }

            var widest = 1
            var previous = 0
            for (index, node) in nodes.enumerated().dropFirst() where node.vertex >= 0 {
                let run = index &- previous
                if run > 1 {
                    let pieces = nodes.enumerated().dropFirst(Swift.max(0, previous))
                    for ((a, from), (b, to)) in zip(pieces, pieces.dropFirst()).prefix(run) {
                        region.springs.append(Spring(a: a, b: b, stiffness: tension / Swift.max(to.place - from.place, shortest)))
                    }
                    region.springs.append(Spring(a: previous, b: index, stiffness: -tension / spacing))
                    widest = Swift.max(widest, run)
                }
                previous = index
            }

            var members: [(node: Int, vertex: Int, place: Double)] = []
            for (index, node) in nodes.enumerated()
            where node.vertex < 0 || !spans.contains(where: { $0.start / spacing < node.along && node.along < $0.end / spacing }) {
                members.append((index, node.vertex, node.place))
            }

            var edges: [(member: Int, kept: Double)] = []
            func hand(_ press: Int, _ step: Int) {
                if let tip = members.firstIndex(where: { $0.vertex == ~press }), case let edge = tip &+ step,
                    edge >= 1, edge < members.count &- 1,
                    let from = members.span.element(at: tip), let to = members.span.element(at: edge),
                    to.vertex > 0, to.vertex < count,
                    edges.allSatisfy({ ($0.member &- edge).magnitude > 2 }),
                    case let near = (from.place - to.place).magnitude / (spacing / 2), near < 1
                {
                    edges.append((edge, near * near))
                }
            }
            for span in spans {
                hand(span.presses.startIndex, -1)
                hand(span.presses.endIndex &- 1, 1)
            }

            func bend(_ first: Int, _ second: Int, _ third: Int, _ share: Double) {
                let members = members.span
                if share > 0, let a = members.element(at: first), let b = members.element(at: second), let c = members.element(at: third) {
                    let before = Swift.max(b.place - a.place, shortest)
                    let after = Swift.max(c.place - b.place, shortest)
                    region.bends.append(
                        Bend(
                            a: a.node,
                            b: b.node,
                            c: c.node,
                            ca: 1 / before,
                            cb: -1 / before - 1 / after,
                            cc: 1 / after,
                            weight: share * stiffness / (before + after)
                        )
                    )
                    widest = Swift.max(widest, c.node &- a.node)
                }
            }
            for (index, member) in members.enumerated().dropFirst().dropLast()
            where member.vertex < 0 || region.removed.contains(member.vertex) {
                guard let edge = edges.first(where: { ($0.member &- index).magnitude <= 1 }) else {
                    bend(index &- 1, index, index &+ 1, 1)
                    continue
                }
                bend(index &- 1, index, index &+ 1, edge.kept)
                if index < edge.member {
                    bend(index &- 1, index, index &+ 2, 1 - edge.kept)
                } else if index > edge.member {
                    bend(index &- 2, index, index &+ 1, 1 - edge.kept)
                }
            }
            region.band = 2 &* widest &+ 1
            return region
        }
    }

    extension Acoustics.String {
        @usableFromInline
        func beside(_ place: Double) -> (index: Int, part: Double) {
            let along = place / spacing.underlying
            let index = Swift.min(count &- 1, Swift.max(0, Self.whole(along.rounded(.down))))
            return (index, along - Double(index))
        }

        @usableFromInline
        func level(_ place: Double) -> Double? {
            let (index, part) = beside(place)
            guard let here = top.span.element(at: index), let next = top.span.element(at: index &+ 1),
                here.isFinite, next.isFinite
            else { return nil }
            return here.interpolated(to: next, at: part)
        }

        @usableFromInline
        func stored(_ region: Region, _ presses: [Press], _ ups: [Double], _ acrosses: [Double]) -> Double {
            var total = 0.0
            let y = ups.span
            let z = acrosses.span
            for spring in region.springs {
                let up = y.element(at: spring.a, or: 0) - y.element(at: spring.b, or: 0)
                let across = z.element(at: spring.a, or: 0) - z.element(at: spring.b, or: 0)
                total += spring.stiffness * (up * up + across * across) / 2
            }
            for bend in region.bends {
                let up =
                    bend.ca * y.element(at: bend.a, or: 0) + bend.cb * y.element(at: bend.b, or: 0)
                    + bend.cc * y.element(at: bend.c, or: 0)
                let across =
                    bend.ca * z.element(at: bend.a, or: 0) + bend.cb * z.element(at: bend.b, or: 0)
                    + bend.cc * z.element(at: bend.c, or: 0)
                total += bend.weight * (up * up + across * across)
            }
            for (vertex, (up, across)) in zip(region.vertices, zip(ups, acrosses)) {
                if vertex > 0, vertex < count { total += lying(vertex, up) }
                guard let press = presses.span.element(at: ~vertex), let finger = fingers.span.element(at: press.finger) else { continue }
                if let board, let level = level(press.place), level > up {
                    total +=
                        finger.width.underlying * press.share
                        * board.contact.energy(pressed: Space.Physical.metres(level - up)).underlying
                }
                let rise = up - finger.centre.up.underlying
                let side = across - finger.centre.across.underlying
                let away = (rise * rise + side * side).squareRoot()
                if away < finger.radius.underlying {
                    total +=
                        press.share
                        * finger.contact.energy(pressed: Space.Physical.metres(finger.radius.underlying - away)).underlying
                }
            }
            return total
        }

        @usableFromInline
        func vertices(
            _ region: Region,
            _ ups: [Double],
            _ acrosses: [Double],
            before: Bool,
            straight: Bool = false
        ) -> ([Double], [Double]) {
            var level: (up: [Double], across: [Double]) = ([], [])
            vertices(region, ups, acrosses, before: before, straight: straight, into: &level)
            return level
        }

        @usableFromInline
        func vertices(
            _ region: Region,
            _ ups: [Double],
            _ acrosses: [Double],
            before: Bool,
            straight: Bool = false,
            into level: inout (up: [Double], across: [Double])
        ) {
            var upward: [Double] = []
            var sideways: [Double] = []
            swap(&upward, &level.up)
            swap(&sideways, &level.across)
            defer {
                swap(&upward, &level.up)
                swap(&sideways, &level.across)
            }
            Self.size(&upward, region.vertices.count)
            Self.size(&sideways, region.vertices.count)
            var y = upward.mutableSpan
            var z = sideways.mutableSpan
            let ups = ups.span
            let acrosses = acrosses.span
            let held = held.span
            for (index, (vertex, place)) in zip(region.vertices, region.places).enumerated() {
                if vertex >= 0 {
                    y.put(ups.element(at: vertex, or: 0), at: index)
                    z.put(acrosses.element(at: vertex, or: 0), at: index)
                } else if !straight, case let base = 4 &* ~vertex &+ (before ? 2 : 0), base &+ 1 < held.count {
                    y.put(held.element(at: base, or: 0), at: index)
                    z.put(held.element(at: base &+ 1, or: 0), at: index)
                } else {
                    let (left, part) = beside(place)
                    y.put(ups.element(at: left, or: 0).interpolated(to: ups.element(at: left &+ 1, or: 0), at: part), at: index)
                    z.put(
                        acrosses.element(at: left, or: 0).interpolated(to: acrosses.element(at: left &+ 1, or: 0), at: part),
                        at: index
                    )
                }
            }
        }
    }

    extension Acoustics.String {

        @usableFromInline
        mutating func laid() -> (presses: [Press], regions: [Region]) {
            var tips = layout.tips.makeIterator()
            let same =
                !plain && layout.tips.count == 2 &* fingers.count
                && fingers.allSatisfy { tips.next() == $0.place.underlying && tips.next() == $0.width.underlying }
            if !same {
                layout.tips.removeAll(keepingCapacity: true)
                for finger in fingers {
                    layout.tips.append(finger.place.underlying)
                    layout.tips.append(finger.width.underlying)
                }
                layout.presses = presses()
                layout.regions = regions(layout.presses)
                layout.assembled = [[Double]](repeating: [], count: layout.regions.count)
            }
            return (layout.presses, layout.regions)
        }

        @usableFromInline
        var patterned: Bool { pattern.elementsEqual(fingers) { $0 == samples($1) } }
    }

    extension Acoustics.String {

        @usableFromInline
        func solve(
            _ region: Region,
            _ presses: [Press],
            from: (up: [Double], across: [Double]),
            toward: (up: [Double], across: [Double]),
            start: (up: [Double], across: [Double]),
            _ way: Solve,
            factored: inout [Double]
        ) -> (up: [Double], across: [Double]) {
            var work = Work()
            var assembled: [Double] = []
            var level = start
            solve(
                region,
                presses,
                from: from,
                toward: toward,
                start: &level,
                way,
                factored: &factored,
                assembled: &assembled,
                work: &work
            )
            return level
        }

        @usableFromInline
        func solve(
            _ region: Region,
            _ presses: [Press],
            from: (up: [Double], across: [Double]),
            toward: (up: [Double], across: [Double]),
            start: inout (up: [Double], across: [Double]),
            _ way: Solve,
            factored: inout [Double],
            assembled: inout [Double],
            work: inout Work
        ) {
            let vertices = region.vertices
            let total = vertices.count
            let twice = 2 * interval.underlying
            let spacing = self.spacing.underlying
            var resting = false
            var slack = 1.0
            switch way {
            case .step(let given): slack = given
            case .rest: resting = true
            }
            var unknown: [Int] = []
            swap(&unknown, &work.unknown)
            defer { swap(&unknown, &work.unknown) }
            unknown.removeAll(keepingCapacity: true)
            unknown.reserveCapacity(vertices.count)
            var numbered = 0
            for vertex in vertices {
                let moves = vertex < 0 || (!resting && vertex > 0 && vertex < count)
                unknown.append(moves ? numbered : -1)
                if moves { numbered += 2 }
            }
            let unknowns = numbered
            var ups: [Double] = []
            var acrosses: [Double] = []
            swap(&ups, &start.up)
            swap(&acrosses, &start.across)
            defer {
                swap(&ups, &start.up)
                swap(&acrosses, &start.across)
            }
            guard unknowns > 0 else { return }
            let band = Swift.min(region.band, unknowns &- 1)
            let row = 2 &* band &+ 1
            var matrix: [Double] = []
            var miss: [Double] = []
            var saved: [Double] = []
            var savedMiss: [Double] = []
            var change: [Double] = []
            var middleUp: [Double] = []
            var middleAcross: [Double] = []
            var reaches: [Double] = []
            var columns: [Int] = []
            var sites: [Site] = []
            swap(&matrix, &work.matrix)
            swap(&miss, &work.miss)
            swap(&saved, &work.saved)
            swap(&savedMiss, &work.savedMiss)
            swap(&change, &work.change)
            swap(&middleUp, &work.middleUp)
            swap(&middleAcross, &work.middleAcross)
            swap(&reaches, &work.reaches)
            swap(&columns, &work.columns)
            swap(&sites, &work.sites)
            defer {
                swap(&matrix, &work.matrix)
                swap(&miss, &work.miss)
                swap(&saved, &work.saved)
                swap(&savedMiss, &work.savedMiss)
                swap(&change, &work.change)
                swap(&middleUp, &work.middleUp)
                swap(&middleAcross, &work.middleAcross)
                swap(&reaches, &work.reaches)
                swap(&columns, &work.columns)
                swap(&sites, &work.sites)
            }
            Self.size(&matrix, unknowns &* row)
            Self.size(&miss, unknowns)
            Self.size(&middleUp, total)
            Self.size(&middleAcross, total)
            Self.size(&columns, band)
            sites.removeAll(keepingCapacity: true)
            let half = resting ? 1.0 : 0.5

            var building = true
            func at(_ i: Int, _ j: Int) -> Int { i &* row &+ j &- i &+ band }

            var lossy = false
            if case .step = way {
                for finger in fingers where finger.friction > .zero || finger.damping > .zero { lossy = true }
                if let board, board.friction > .zero || board.damping > .zero { lossy = true }
            }

            func assemble(
                _ matrix: inout [Double],
                _ miss: inout [Double],
                _ sites: inout [Site],
                _ middleUp: inout [Double],
                _ middleAcross: inout [Double]
            ) -> (worst: Double, touching: Bool) {
                var touching = false
                var m = matrix.mutableSpan
                var r = miss.mutableSpan
                var mu = middleUp.mutableSpan
                var ma = middleAcross.mutableSpan
                let ups = ups.span
                let acrosses = acrosses.span
                let fromUps = resting ? ups : from.up.span
                let fromAcrosses = resting ? acrosses : from.across.span
                let towardUps = toward.up.span
                let towardAcrosses = toward.across.span
                let unknown = unknown.span
                let vertices = vertices.span
                let top = top.span
                let presses = presses.span
                let fingers = fingers.span
                func add(_ m: inout Span<Double>.Mutable, _ i: Int, _ j: Int, _ value: Double) {
                    guard building else { return }
                    m.add(value, at: at(i, j))
                }
                let laying = building && (plain || assembled.count != m.count)
                func lay(_ m: inout Span<Double>.Mutable, _ i: Int, _ j: Int, _ value: Double) {
                    guard laying, i >= 0, j >= 0 else { return }
                    let entry = at(i, j)
                    m.add(value, at: entry)
                    m.add(value, at: entry &+ row)
                }
                if laying {
                    for index in m.indices { m[index] = 0 }
                } else if building {
                    let laid = assembled.span
                    for index in m.indices { m[index] = laid.element(at: index, or: 0) }
                }
                for index in r.indices { r[index] = 0 }
                sites.removeAll(keepingCapacity: true)
                for index in mu.indices {
                    let up = ups.element(at: index, or: 0)
                    let across = acrosses.element(at: index, or: 0)
                    mu[index] = (fromUps.element(at: index, or: 0) + up) / 2
                    ma.put((fromAcrosses.element(at: index, or: 0) + across) / 2, at: index)
                    let at = unknown.element(at: index, or: -1)
                    if at >= 0, !resting, vertices.element(at: index, or: 0) >= 0 {
                        r.put(up - towardUps.element(at: index, or: 0), at: at)
                        r.put(across - towardAcrosses.element(at: index, or: 0), at: at &+ 1)
                        lay(&m, at, at, 1)
                    }
                }
                for spring in region.springs {
                    let up = spring.stiffness * (mu.element(at: spring.a, or: 0) - mu.element(at: spring.b, or: 0))
                    let across = spring.stiffness * (ma.element(at: spring.a, or: 0) - ma.element(at: spring.b, or: 0))
                    let a = unknown.element(at: spring.a, or: -1)
                    let b = unknown.element(at: spring.b, or: -1)
                    let firm = slack * spring.stiffness * half
                    r.add(slack * up, slack * across, at: a)
                    r.add(-(slack * up), -(slack * across), at: b)
                    lay(&m, a, a, firm)
                    lay(&m, b, b, firm)
                    lay(&m, a, b, -firm)
                    lay(&m, b, a, -firm)
                }
                for bend in region.bends {
                    let up =
                        2 * bend.weight
                        * (bend.ca * mu.element(at: bend.a, or: 0) + bend.cb * mu.element(at: bend.b, or: 0)
                            + bend.cc * mu.element(at: bend.c, or: 0))
                    let across =
                        2 * bend.weight
                        * (bend.ca * ma.element(at: bend.a, or: 0) + bend.cb * ma.element(at: bend.b, or: 0)
                            + bend.cc * ma.element(at: bend.c, or: 0))
                    let at: InlineArray<3, Int> = [
                        unknown.element(at: bend.a, or: -1),
                        unknown.element(at: bend.b, or: -1),
                        unknown.element(at: bend.c, or: -1),
                    ]
                    let by: InlineArray<3, Double> = [bend.ca, bend.cb, bend.cc]
                    for i in (0..<3) {
                        r.add(slack * up * by[i], slack * across * by[i], at: at[i])
                        guard laying else { continue }
                        for j in (0..<3) { lay(&m, at[i], at[j], slack * 2 * bend.weight * by[i] * by[j] * half) }
                    }
                }
                if laying {
                    Self.size(&assembled, m.count)
                    var laid = assembled.mutableSpan
                    for index in m.indices { laid.put(m[index], at: index) }
                }
                if !untouched {
                    for index in mu.indices {
                        let at = unknown.element(at: index, or: -1)
                        guard at >= 0 else { continue }
                        let vertex = vertices.element(at: index, or: 0)
                        let up = ups.element(at: index, or: 0)
                        let across = acrosses.element(at: index, or: 0)
                        let fromUp = fromUps.element(at: index, or: 0)
                        let fromAcross = fromAcrosses.element(at: index, or: 0)
                        var length = spacing
                        var level: Double?
                        var press: Press?
                        if vertex >= 0 {
                            let height = top.element(at: vertex, or: -.infinity)
                            if height.isFinite { level = height }
                        } else if let pressing = presses.element(at: ~vertex),
                            let width = fingers.element(at: pressing.finger)?.width.underlying
                        {
                            press = pressing
                            length = width * pressing.share
                            level = self.level(pressing.place)
                        }
                        if let board, let level {
                            let contact = board.contact
                            let now = level - up
                            let was = level - fromUp
                            if now > 0 || was > 0 {
                                touching = true
                                let mean = Self.mean(
                                    now,
                                    was,
                                    { length * contact.energy(pressed: Space.Physical.metres($0)).underlying },
                                    force: { length * contact.force(pressed: Space.Physical.metres($0)).underlying },
                                    firmness: {
                                        $0 > 0
                                            ? contact.exponent * length
                                                * contact.force(pressed: Space.Physical.metres($0)).underlying / $0 : 0
                                    }
                                )
                                r.add(-(slack * mean.value), at: at)
                                add(&m, at, at, slack * mean.slope * 2 * half)
                            }
                            if lossy, was > 0 {
                                let push = length * contact.force(pressed: Space.Physical.metres(was)).underlying
                                let damping = board.damping.underlying * push / twice
                                r.add(slack * damping * (up - fromUp), at: at)
                                add(&m, at, at, slack * damping)
                                if board.friction > .zero, push > 0, board.creep > .zero {
                                    sites.append(
                                        Site(
                                            first: at &+ 1,
                                            second: at,
                                            along: 1,
                                            besides: 0,
                                            slid: across - fromAcross,
                                            most: board.friction.underlying * push,
                                            creep: twice * board.creep.underlying
                                        )
                                    )
                                }
                            }
                        }
                        guard let press, let finger = fingers.element(at: press.finger) else { continue }
                        let radius = finger.radius.underlying
                        let contact = finger.contact
                        let share = press.share
                        let nowUp = up - finger.centre.up.underlying
                        let nowAcross = across - finger.centre.across.underlying
                        let wasUp = fromUp - finger.centre.up.underlying
                        let wasAcross = fromAcross - finger.centre.across.underlying
                        let now = (nowUp * nowUp + nowAcross * nowAcross).squareRoot()
                        let was = (wasUp * wasUp + wasAcross * wasAcross).squareRoot()
                        if now < radius || was < radius, now + was > 0 {
                            touching = true
                            let mean = Self.mean(
                                radius - now,
                                radius - was,
                                { share * contact.energy(pressed: Space.Physical.metres($0)).underlying },
                                force: { share * contact.force(pressed: Space.Physical.metres($0)).underlying },
                                firmness: {
                                    $0 > 0
                                        ? contact.exponent * share
                                            * contact.force(pressed: Space.Physical.metres($0)).underlying / $0 : 0
                                }
                            )
                            let sum = now + was
                            let outUp = (nowUp + wasUp) / sum
                            let outAcross = (nowAcross + wasAcross) / sum
                            r.add(-(slack * mean.value * outUp), -(slack * mean.value * outAcross), at: at)
                            let towardUp = now > 0 ? nowUp / now : 0
                            let towardAcross = now > 0 ? nowAcross / now : 0
                            let firm = slack * mean.slope * 2 * half
                            let soft = slack * mean.value * 2 * half / sum
                            add(&m, at, at, firm * outUp * towardUp - soft * (1 - outUp * towardUp))
                            add(&m, at, at &+ 1, firm * outUp * towardAcross + soft * outUp * towardAcross)
                            add(&m, at &+ 1, at, firm * outAcross * towardUp + soft * outAcross * towardUp)
                            add(&m, at &+ 1, at &+ 1, firm * outAcross * towardAcross - soft * (1 - outAcross * towardAcross))
                        }
                        if lossy, was < radius, was > 0, finger.damping > .zero || finger.friction > .zero {
                            let push = share * contact.force(pressed: Space.Physical.metres(radius - was)).underlying
                            let outUp = wasUp / was
                            let outAcross = wasAcross / was
                            let movedUp = up - fromUp - twice * finger.speed.up.underlying
                            let movedAcross = across - fromAcross - twice * finger.speed.across.underlying
                            let damping = finger.damping.underlying * push / twice
                            let normal = movedUp * outUp + movedAcross * outAcross
                            let slide = movedAcross * outUp - movedUp * outAcross
                            r.add(slack * damping * normal * outUp, slack * damping * normal * outAcross, at: at)
                            add(&m, at, at, slack * damping * outUp * outUp)
                            add(&m, at &+ 1, at &+ 1, slack * damping * outAcross * outAcross)
                            if finger.friction > .zero, push > 0, finger.creep > .zero {
                                sites.append(
                                    Site(
                                        first: at &+ 1,
                                        second: at,
                                        along: outUp,
                                        besides: -outAcross,
                                        slid: slide,
                                        most: finger.friction.underlying * push,
                                        creep: twice * finger.creep.underlying
                                    )
                                )
                            }
                            let both = slack * damping * outUp * outAcross
                            add(&m, at, at &+ 1, both)
                            add(&m, at &+ 1, at, both)
                        }
                    }
                }
                var worst = 0.0
                for index in r.indices { worst = Swift.max(worst, r[index].magnitude) }
                return (worst, touching)
            }

            func factor(_ matrix: inout [Double]) {
                var m = matrix.mutableSpan
                var nonzero = columns.mutableSpan
                for pivot in (0..<unknowns) {
                    let pivots = at(pivot, 0)
                    let diagonal = m.element(at: pivots &+ pivot, or: 0)
                    let end = Swift.min(unknowns, pivot &+ band &+ 1)
                    var count = 0
                    var column = pivot &+ 1
                    while column < end {
                        if plain || m.element(at: pivots &+ column, or: 0) != 0 {
                            nonzero.put(pivots &+ column, at: count)
                            count &+= 1
                        }
                        column &+= 1
                    }
                    let found = nonzero.span.part(from: 0, count)
                    var lower = pivot &+ 1
                    while lower < end {
                        let lowers = at(lower, 0)
                        let entry = m.element(at: lowers &+ pivot, or: 0)
                        if entry != 0 {
                            let factor = entry / diagonal
                            m.put(factor, at: lowers &+ pivot)
                            let shift = lowers &- pivots
                            for which in found.indices {
                                let above = found[which]
                                m.add(-factor, timesElementAt: above, at: above &+ shift)
                            }
                        }
                        lower &+= 1
                    }
                }
            }
            func through(_ matrix: [Double], _ right: inout [Double]) {
                var r = right.mutableSpan
                through(matrix.span, &r, from: 0)
            }
            func through(_ m: Span<Double>, _ r: inout Span<Double>.Mutable, from base: Int) {
                for pivot in (0..<unknowns) {
                    let end = Swift.min(unknowns, pivot &+ band &+ 1)
                    let value = r.element(at: base &+ pivot, or: 0)
                    guard value != 0 else { continue }
                    var lower = pivot &+ 1
                    var entry = at(lower, pivot)
                    while lower < end {
                        r.add(-value, timesElementAt: entry, of: m, at: base &+ lower)
                        entry &+= row &- 1
                        lower &+= 1
                    }
                }
                for pivot in (0..<unknowns).reversed() {
                    var sum = r.element(at: base &+ pivot, or: 0)
                    let reach = Swift.min(unknowns &- pivot &- 1, band)
                    let diagonal = at(pivot, pivot)
                    do {
                        let entries = m.part(from: diagonal &+ 1, reach)
                        let after = r.span.part(from: base &+ pivot &+ 1, reach)
                        if entries.count == after.count {
                            for index in entries.indices { sum -= entries[index] * after[index] }
                        }
                    }
                    r.put(sum / m.element(at: diagonal, or: 0), at: base &+ pivot)
                }
            }
            func touches() -> Bool {
                let ups = ups.span
                let acrosses = acrosses.span
                let fromUps = resting ? ups : from.up.span
                let fromAcrosses = resting ? acrosses : from.across.span
                let unknown = unknown.span
                let top = top.span
                let presses = presses.span
                let fingers = fingers.span
                for (index, vertex) in vertices.enumerated() where unknown.element(at: index, or: -1) >= 0 {
                    let up = ups.element(at: index, or: 0)
                    let across = acrosses.element(at: index, or: 0)
                    let fromUp = fromUps.element(at: index, or: 0)
                    let fromAcross = fromAcrosses.element(at: index, or: 0)
                    if vertex >= 0 {
                        let level = top.element(at: vertex, or: -.infinity)
                        if level.isFinite, level > up || level > fromUp { return true }
                        continue
                    }
                    guard let press = presses.element(at: ~vertex), let finger = fingers.element(at: press.finger) else { continue }
                    let radius = finger.radius.underlying
                    let centre = (up: finger.centre.up.underlying, across: finger.centre.across.underlying)
                    let rise = up - centre.up
                    let side = across - centre.across
                    if rise * rise + side * side < radius * radius { return true }
                    let wasRise = fromUp - centre.up
                    let wasSide = fromAcross - centre.across
                    if wasRise * wasRise + wasSide * wasSide < radius * radius { return true }
                    if let level = level(press.place), level > up || level > fromUp { return true }
                }
                return false
            }
            func slid(_ site: Site) -> Double {
                site.slid + site.along * change.span.element(at: site.first, or: 0)
                    + site.besides * change.span.element(at: site.second, or: 0)
            }
            var wasLinear = false
            var untouched = false
            var lastSize = Double.infinity
            var rounds = 0
            var scale = 0x1p-30
            while rounds < 60 {
                rounds += 1
                untouched = !touches()
                if untouched, wasLinear { break }
                building = !(untouched && factored.count == matrix.count)
                let (worst, touching) = assemble(&matrix, &miss, &sites, &middleUp, &middleAcross)
                if worst == 0 { break }
                let linear = !touching && sites.isEmpty
                wasLinear = linear
                if !sites.isEmpty {
                    Self.copy(matrix, into: &saved)
                    Self.copy(miss, into: &savedMiss)
                    var m = matrix.mutableSpan
                    var r = miss.mutableSpan
                    for site in sites {
                        if site.slid.magnitude <= site.creep || rounds == 1 {
                            let firm = slack * site.most / site.creep
                            r.add(firm * site.slid * site.along, at: site.first)
                            r.add(firm * site.slid * site.besides, at: site.second)
                            if building {
                                m.add(firm * site.along * site.along, at: at(site.first, site.first))
                                m.add(firm * site.along * site.besides, at: at(site.first, site.second))
                                m.add(firm * site.besides * site.along, at: at(site.second, site.first))
                                m.add(firm * site.besides * site.besides, at: at(site.second, site.second))
                            }
                        } else {
                            let push = slack * (site.slid > 0 ? site.most : -site.most)
                            r.add(push * site.along, at: site.first)
                            r.add(push * site.besides, at: site.second)
                        }
                    }
                }
                let reused = linear && factored.count == matrix.count
                if !reused {
                    factor(&matrix)
                    if linear { factored = matrix }
                }
                Self.copy(miss, into: &change)
                through(reused ? factored : matrix, &change)
                for index in change.indices { change[index] = -change[index] }
                var kept = true
                for site in sites {
                    let slid = slid(site)
                    let holding = site.slid.magnitude <= site.creep || rounds == 1
                    if holding ? slid.magnitude > site.creep * (1 + 0x1p-30) : slid * site.slid <= site.creep * site.slid.magnitude {
                        kept = false
                        break
                    }
                }
                if !kept {
                    Self.copy(saved, into: &matrix)
                    Self.copy(savedMiss, into: &miss)
                    factor(&matrix)
                    Self.copy(miss, into: &change)
                    through(matrix, &change)
                    for index in change.indices { change[index] = -change[index] }
                    let count = sites.count
                    Self.fill(&reaches, 0, count &* unknowns)
                    var free: [Double] = []
                    free.reserveCapacity(count)
                    var weights: [Double] = []
                    weights.reserveCapacity(Swift.max(0, count &* count))
                    do {
                        let m = matrix.span
                        var all = reaches.mutableSpan
                        for (k, site) in sites.enumerated() {
                            let base = k &* unknowns
                            all.put(slack * site.along, at: base &+ site.first)
                            all.add(slack * site.besides, at: base &+ site.second)
                            through(m, &all, from: base)
                            free.append(slid(site))
                        }
                    }
                    let all = reaches.span
                    for site in sites {
                        for other in sites.indices {
                            let base = other &* unknowns
                            weights.append(
                                site.along * all.element(at: base &+ site.first, or: 0)
                                    + site.besides * all.element(at: base &+ site.second, or: 0)
                            )
                        }
                    }
                    for (k, push) in Self.box(weights, free, sites).enumerated() where push != 0 {
                        for index in change.indices { change[index] -= all.element(at: k &* unknowns &+ index, or: 0) * push }
                    }
                }
                var size = 0.0
                do {
                    var u = ups.mutableSpan
                    var a = acrosses.mutableSpan
                    let change = change.span
                    for (index, at) in unknown.enumerated() {
                        let up = u.element(at: index, or: 0)
                        let across = a.element(at: index, or: 0)
                        scale = Swift.max(scale, up.magnitude, across.magnitude)
                        guard at >= 0 else { continue }
                        let rise = change.element(at: at, or: 0)
                        let side = change.element(at: at &+ 1, or: 0)
                        u.put(up + rise, at: index)
                        a.put(across + side, at: index)
                        size = Swift.max(size, rise.magnitude, side.magnitude)
                    }
                }
                let previous = lastSize
                lastSize = size
                if size <= 0x1p-26 * scale { break }
                if size <= 0x1p-40 * scale, size > previous / 8 { break }
                if rounds > 6, size >= previous { break }
            }
        }

        @usableFromInline
        static func fill<Element>(_ array: inout [Element], _ value: Element, _ count: Int) {
            array.removeAll(keepingCapacity: true)
            array.append(contentsOf: repeatElement(value, count: Swift.max(0, count)))
        }

        @usableFromInline
        static func size<Element: Swift.Numeric>(_ array: inout [Element], _ count: Int) {
            if array.count != count { fill(&array, .zero, count) }
        }

        @usableFromInline
        static func copy(_ array: [Double], into copy: inout [Double]) {
            copy.removeAll(keepingCapacity: true)
            copy.append(contentsOf: array)
        }

        @usableFromInline
        static func mean(
            _ now: Double,
            _ was: Double,
            _ energy: (Double) -> Double,
            force: (Double) -> Double,
            firmness: (Double) -> Double
        ) -> (value: Double, slope: Double) {
            let change = now - was
            if change.magnitude < 1e-12 {
                let middle = (now + was) / 2
                return (force(middle), firmness(middle) / 2)
            }
            let value = (energy(now) - energy(was)) / change
            return (value, (force(now) - value) / change)
        }

        @usableFromInline
        static func lag(
            _ row: Int,
            _ free: Double,
            _ weights: Swift.Span<Double>,
            _ pushes: Swift.Span<Double>,
            besides other: Int = -1
        ) -> Double {
            let weights = weights.part(from: row &* pushes.count, pushes.count)
            var slid = free
            if weights.count == pushes.count {
                for column in weights.indices where column != other { slid -= weights[column] * pushes[column] }
            }
            return slid
        }

        @usableFromInline
        static func box(_ weights: [Double], _ free: [Double], _ sites: [Site]) -> [Double] {
            let count = sites.count
            let most = sites.map { $0.most }
            var matrix = weights
            do {
                var m = matrix.mutableSpan
                for (k, site) in sites.enumerated() { m.add(site.creep / site.most, at: k &* count &+ k) }
            }
            var bound = [Double](repeating: 0, count: count)
            var pushes = [Double](repeating: 0, count: count)
            var settled = false
            var rounds = 0
            while !settled, rounds < 2 &* count &+ 4 {
                rounds += 1
                for (k, (held, most)) in zip(bound, most).enumerated() where held != 0 {
                    var pushes = pushes.mutableSpan
                    pushes.put(held * most, at: k)
                }
                let open = bound.count { $0 == 0 }
                var system = [Double](repeating: 0, count: Swift.max(0, open &* open))
                var right = [Double](repeating: 0, count: Swift.max(0, open))
                do {
                    var system = system.mutableSpan
                    var right = right.mutableSpan
                    let bounds = bound.span
                    var row = 0
                    var entry = 0
                    for (k, (held, free)) in zip(bound, free).enumerated() where held == 0 {
                        let weights = matrix.span.part(from: k &* count, count)
                        var slid = free
                        for j in weights.indices {
                            if bounds.element(at: j, or: 0) == 0 {
                                system.put(weights[j], at: entry)
                                entry &+= 1
                            } else {
                                slid -= weights[j] * pushes.span.element(at: j, or: 0)
                            }
                        }
                        right.put(slid, at: row)
                        row &+= 1
                    }
                }
                guard solved(&system, &right) else { break }
                var solution = right.makeIterator()
                for index in pushes.indices where bound.span.element(at: index, or: 0) == 0 {
                    if let push = solution.next() { pushes[index] = push }
                }
                settled = true
                do {
                    var bound = bound.mutableSpan
                    for (k, (push, (free, most))) in zip(pushes, zip(free, most)).enumerated() {
                        let held = bound.element(at: k, or: 0)
                        if held == 0 {
                            if push.magnitude > most {
                                bound.put(push > 0 ? 1 : -1, at: k)
                                settled = false
                            }
                        } else if lag(k, free, matrix.span, pushes.span) * held < 0 {
                            bound.put(0, at: k)
                            settled = false
                        }
                    }
                }
            }
            if settled { return pushes }
            var held = pushes.mutableSpan
            for (k, most) in most.enumerated() { held.put(Swift.min(most, Swift.max(-most, held.element(at: k, or: 0))), at: k) }
            var sweeps = 0
            while sweeps < 400 {
                sweeps += 1
                var moved = 0.0
                for (k, (free, most)) in zip(free, most).enumerated() {
                    let slid = lag(k, free, matrix.span, held.span, besides: k)
                    let push = Swift.min(most, Swift.max(-most, slid / matrix.span.element(at: k &* count &+ k, or: 0)))
                    moved = Swift.max(moved, (push - held.element(at: k, or: 0)).magnitude / most)
                    held.put(push, at: k)
                }
                if moved < 0x1p-40 { break }
            }
            return pushes
        }

        @usableFromInline
        static func solved(_ system: inout [Double], _ right: inout [Double]) -> Bool {
            var l = system.mutableSpan
            var x = right.mutableSpan
            let size = x.count
            for i in x.indices {
                for j in (0..<(i + 1)) {
                    var sum = l.element(at: i &* size &+ j, or: 0)
                    for m in (0..<j) { sum -= l.element(at: i &* size &+ m, or: 0) * l.element(at: j &* size &+ m, or: 0) }
                    if i == j {
                        if sum <= 0 { return false }
                        l.put(sum.squareRoot(), at: i &* size &+ i)
                    } else {
                        l.put(sum / l.element(at: j &* size &+ j, or: 0), at: i &* size &+ j)
                    }
                }
            }
            for i in x.indices {
                var sum = x[i]
                for m in (0..<i) { sum -= l.element(at: i &* size &+ m, or: 0) * x.element(at: m, or: 0) }
                x[i] = sum / l.element(at: i &* size &+ i, or: 0)
            }
            for i in x.indices.reversed() {
                var sum = x.element(at: i, or: 0)
                var m = i &+ 1
                while m < size {
                    sum -= l.element(at: m &* size &+ i, or: 0) * x.element(at: m, or: 0)
                    m &+= 1
                }
                x.put(sum / l.element(at: i &* size &+ i, or: 0), at: i)
            }
            return true
        }
    }
#endif

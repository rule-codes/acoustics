#if String
    import Standard_Library_Extensions
    import Testing
    @testable import Acoustics_String

    extension `Acoustics Tests`.Press {
        @Suite struct Solve {}
    }

    extension `Acoustics Tests`.Press.Solve {
        static func held(_ centre: (up: Double, across: Double), board: Acoustics.String.Board?) -> Acoustics.String {
            var string = `Acoustics Tests`.Press.Region.held([(0.30, 0.014), (0.318, 0.012)], board: board)
            string.displace(`Acoustics Tests`.pulled(.init(up: 0.002, across: 0.006), at: 0.86))
            for index in string.fingers.indices {
                string.fingers[index].centre = .init(
                    up: `Acoustics Tests`.metres(centre.up),
                    across: `Acoustics Tests`.metres(centre.across)
                )
            }
            return string
        }

        enum Tip: CaseIterable { case flesh, fleshOverBoard, glass }

        @Test(arguments: [(0.0035, 0.0005), (0.003, 0.004), (0.004, -0.003), (0.05, 0)], Tip.allCases)
        func `A string at rest under fingertips lies where moving any part of it costs energy`(
            centre: (up: Double, across: Double),
            tip: Tip
        ) throws {
            var string = Self.held(centre, board: tip == .fleshOverBoard ? `Acoustics Tests`.board() : nil)
            if tip == .glass {
                for index in string.fingers.indices {
                    string.fingers[index].contact = .init(pushing: 122_070.3125, at: 0x1p-10, exponent: 1.5)
                }
            }
            let presses = string.presses()
            let region = try #require(string.regions(presses).first)
            let straight = string.vertices(region, string.up.now, string.across.now, before: false, straight: true)
            var factored: [Double] = []
            let rest = string.solve(region, presses, from: straight, toward: straight, start: straight, .rest, factored: &factored)
            let shift = 1e-9
            for (index, vertex) in region.vertices.enumerated() {
                guard vertex < 0 else {
                    #expect(rest.up[index] == straight.0[index] && rest.across[index] == straight.1[index])
                    continue
                }
                func pull(_ up: Double, _ across: Double) -> Double {
                    var moved = rest
                    moved.up[index] += up
                    moved.across[index] += across
                    var back = rest
                    back.up[index] -= up
                    back.across[index] -= across
                    let more = string.stored(region, presses, moved.up, moved.across)
                    let less = string.stored(region, presses, back.up, back.across)
                    return (more - less) / (2 * shift)
                }
                #expect(pull(shift, 0).magnitude < 1e-4)
                #expect(pull(0, shift).magnitude < 1e-4)
            }
        }

        @Test func `A place lies as high as the board between its two grid points, and nowhere past the board`() throws {
            let spacing = `Acoustics Tests`.Press.Region.spacing
            let string = Self.held((0.05, 0), board: `Acoustics Tests`.board())
            let level = try #require(string.level(100.25 * spacing))
            #expect((level + 0.0008 + 0.006 * 100.25 * spacing / 0.86).magnitude < 1e-15)
            #expect(string.level(0) == string.top.first)
            #expect(string.level(0.86 - spacing) != nil)
            #expect(string.level(0.87) == nil)
            #expect(string.level(1.06) == nil)
            #expect(Self.held((0.05, 0), board: nil).level(0.3) == nil)
        }

        @Test func `The mean force over a move is the energy it takes, and the force itself when nothing moves`() {
            let flesh = `Acoustics Tests`.flesh
            func force(_ depth: Double) -> Double { 0.5 * flesh.force(pressed: `Acoustics Tests`.metres(depth)).underlying }
            func energy(_ depth: Double) -> Double { 0.5 * flesh.energy(pressed: `Acoustics Tests`.metres(depth)).underlying }
            let moved = Acoustics.String.mean(0.002, 0.001, flesh, 0.5)
            #expect((moved.value * 0.001 - (energy(0.002) - energy(0.001))).magnitude < 1e-15)
            #expect((moved.slope * 0.001 - (force(0.002) - moved.value)).magnitude < 1e-12)
            let still = Acoustics.String.mean(0.002, 0.002, flesh, 0.5)
            #expect(still.value == force(0.002))
            #expect((still.slope - (force(0.002 + 1e-7) - force(0.002 - 1e-7)) / 4e-7).magnitude < 1e-5)
            let least = Acoustics.String.mean(1e-12, 0, flesh, 0.5)
            #expect((least.value * 1e-12 / energy(1e-12) - 1).magnitude < 1e-12)
            let apart = Acoustics.String.mean(-0.002, -0.002, flesh, 0.5)
            #expect(apart.value == 0 && apart.slope == 0)
        }

        @Test func `A fingertip presses hardest in its middle and not at its edge`() {
            #expect([-2, -1, -0.5, 0, 0.5, 1, 2].map(Acoustics.String.cover) == [0, 0, 0.5625, 1, 0.5625, 0, 0])
        }

        @Test func `No number counts no whole points`() {
            #expect([2, .nan, .infinity].map(Acoustics.String.whole) == [2, 0, 0])
        }

        @Test func `A place between two grid points starts on the straight line between them`() throws {
            let string = Self.held((0.05, 0), board: nil)
            let region = try #require(string.regions(string.presses()).first)
            let line = (0...string.count).map { Double($0) * string.spacing.underlying }
            let level = string.vertices(region, line, line.map { 1 - 2 * $0 }, before: true, straight: true)
            for (place, (up, across)) in zip(region.places, zip(level.0, level.1)) {
                #expect((up - place).magnitude < 1e-15)
                #expect((across - 1 + 2 * place).magnitude < 1e-15)
            }
        }

        @Test func `A string touches a fingertip it is or was inside, and a board it lies or lay below`() throws {
            let lifted = Self.held((0.05, 0), board: `Acoustics Tests`.board())
            let string = Self.held((0.0065, 0), board: `Acoustics Tests`.board())
            let presses = string.presses()
            let region = try #require(string.regions(presses).first)
            let moving = Array(region.vertices.indices)
            func line(_ up: Double, _ across: Double = 0) -> (up: [Double], across: [Double]) {
                (region.vertices.map { _ in up }, region.vertices.map { _ in across })
            }
            func touches(
                _ string: Acoustics.String,
                _ from: (up: [Double], across: [Double]),
                _ to: (up: [Double], across: [Double]),
                resting: Bool = false
            ) -> Bool {
                string.touches(region, presses, from: from, to: to, moving: moving, resting: resting)
            }
            #expect(!touches(lifted, line(0), line(0)))
            #expect(touches(string, line(0), line(0, 1)))
            #expect(touches(string, line(0, 1), line(0)))
            #expect(!touches(string, line(0, 1), line(0, 1)))
            #expect(!touches(string, line(0), line(0, 1), resting: true))
            #expect(touches(lifted, line(0), line(-0.004)))
            #expect(touches(lifted, line(-0.004), line(0)))
            #expect(!touches(lifted, line(-0.004), line(0), resting: true))
            for (index, vertex) in region.vertices.enumerated() {
                var dented = line(0)
                dented.up[index] = -0.004
                #expect(touches(lifted, line(0), dented), "\(vertex)")
                #expect(!lifted.touches(region, presses, from: line(0), to: dented, moving: moving.map { $0 == index ? -1 : $0 }, resting: false))
            }
        }
    }

    extension `Acoustics Tests`.Press.Solve {
        static let slack = 3.7e-6

        struct Drag: Sendable {
            var speed = (up: 0.0, across: 0.0)
            var friction = 0.0
            var damping = 0.0
            var board = (friction: 0.0, damping: 0.0)
            var moved = 0.0
        }

        static let drags: [Drag] = [
            .init(speed: (0, 0.0004), friction: 0.8),
            .init(speed: (0, 0.9), friction: 0.8),
            .init(speed: (0, -1.4), friction: 0.8),
            .init(speed: (-0.3, 6), friction: 0.8),
            .init(speed: (0.2, 1), damping: 40),
            .init(speed: (0.2, 1), friction: 0.3, damping: 40),
            .init(board: (0.3, 0), moved: 1e-9),
            .init(board: (0.3, 0), moved: 3e-6),
            .init(board: (0.3, 0), moved: -8e-5),
            .init(board: (0, 20), moved: 8e-5),
            .init(speed: (0, 1), friction: 0.8, damping: 10, board: (0.3, 20), moved: 2e-5),
        ]

        typealias Line = (up: [Double], across: [Double])

        static func dragged(
            _ drag: Drag
        ) throws -> (string: Acoustics.String, region: Acoustics.String.Region, from: Line, toward: Line, to: Line) {
            let board = `Acoustics Tests`.board(friction: drag.board.friction, damping: drag.board.damping)
            var string = held((0.0036, 0.0005), board: board)
            for index in string.fingers.indices {
                string.fingers[index].speed = .init(up: Velocity.amount(drag.speed.up), across: Velocity.amount(drag.speed.across))
                string.fingers[index].friction = Friction.amount(drag.friction)
                string.fingers[index].damping = Slowness.amount(drag.damping)
            }
            let presses = string.presses()
            let region = try #require(string.regions(presses).first)
            let straight = string.vertices(region, string.up.now, string.across.now, before: false, straight: true)
            var factored: [Double] = []
            let from = string.solve(region, presses, from: straight, toward: straight, start: straight, .rest, factored: &factored)
            let toward: Line = (from.up, from.across.map { $0 + drag.moved })
            let to = string.solve(region, presses, from: from, toward: toward, start: from, .step(slack: slack), factored: &factored)
            return (string, region, from, toward, to)
        }

        @Test func `A step that sets out from a fingertip's centre comes to the same place`() throws {
            let (string, region, from, toward, to) = try Self.dragged(.init(moved: 3e-6))
            let presses = string.presses()
            var centred = from
            for (index, vertex) in region.vertices.enumerated() where vertex < 0 {
                let finger = string.fingers[presses[-1 - vertex].finger]
                centred.up[index] = finger.centre.up.underlying
                centred.across[index] = finger.centre.across.underlying
            }
            var factored: [Double] = []
            let again = string.solve(region, presses, from: from, toward: toward, start: centred, .step(slack: Self.slack), factored: &factored)
            for (one, other) in zip(again.up + again.across, to.up + to.across) { #expect((one - other).magnitude < 1e-10) }
        }

        @Test(arguments: drags)
        func `A solved step solves itself`(drag: Drag) throws {
            let (string, region, from, toward, to) = try Self.dragged(drag)
            var factored: [Double] = []
            let again = string.solve(
                region,
                string.presses(),
                from: from,
                toward: toward,
                start: to,
                .step(slack: Self.slack),
                factored: &factored
            )
            for (one, other) in zip(again.up + again.across, to.up + to.across) { #expect((one - other).magnitude < 1e-10) }
        }

        @Test(arguments: drags)
        func `Friction holds or slides a string by Coulomb's law, and balances every other force on it`(drag: Drag) throws {
            let (string, region, from, toward, to) = try Self.dragged(drag)
            let presses = string.presses()
            let twice = 2 * string.interval.underlying
            let board = try #require(string.board)
            let mid = zip(from.across, to.across).map { ($0 + $1) / 2 }
            var forces = mid.map { _ in 0.0 }
            for spring in region.springs {
                let pull = spring.stiffness * (mid[spring.a] - mid[spring.b])
                forces[spring.a] -= pull
                forces[spring.b] += pull
            }
            for bend in region.bends {
                let turn = 2 * bend.weight * (bend.ca * mid[bend.a] + bend.cb * mid[bend.b] + bend.cc * mid[bend.c])
                forces[bend.a] -= turn * bend.ca
                forces[bend.b] -= turn * bend.cb
                forces[bend.c] -= turn * bend.cc
            }
            func rub(_ moved: Double, _ most: Double, _ creep: Double) -> Double {
                most * Swift.min(1, Swift.max(-1, moved / (twice * creep)))
            }
            for (index, vertex) in region.vertices.enumerated() where vertex < 0 || (vertex > 0 && vertex < string.count) {
                let moved = to.across[index] - from.across[index]
                var level = vertex >= 0 ? string.top[vertex] : -.infinity
                var length = string.spacing.underlying
                if vertex >= 0 {
                    forces[index] -= (to.across[index] - toward.across[index]) / Self.slack
                } else {
                    let press = presses[-1 - vertex]
                    let finger = string.fingers[press.finger]
                    level = string.level(press.place) ?? -.infinity
                    length = finger.width.underlying * press.share
                    let radius = finger.radius.underlying
                    let was = (
                        up: from.up[index] - finger.centre.up.underlying, across: from.across[index] - finger.centre.across.underlying
                    )
                    let now = (up: to.up[index] - finger.centre.up.underlying, across: to.across[index] - finger.centre.across.underlying)
                    let far = (was.up * was.up + was.across * was.across).squareRoot()
                    let near = (now.up * now.up + now.across * now.across).squareRoot()
                    let mean = Acoustics.String.mean(radius - near, radius - far, finger.contact, press.share).value
                    forces[index] += mean * (was.across + now.across) / (far + near)
                    let push = press.share * finger.contact.force(pressed: `Acoustics Tests`.metres(radius - far)).underlying
                    let out = (up: was.up / far, across: was.across / far)
                    let slip = (
                        up: to.up[index] - from.up[index] - twice * drag.speed.up, across: moved - twice * drag.speed.across
                    )
                    let along = slip.across * out.up - slip.up * out.across
                    let normal = slip.up * out.up + slip.across * out.across
                    forces[index] -= rub(along, drag.friction * push, finger.creep.underlying) * out.up
                    forces[index] -= drag.damping * push * normal / twice * out.across
                }
                let push = length * board.contact.force(pressed: `Acoustics Tests`.metres(level - from.up[index])).underlying
                forces[index] -= rub(moved, drag.board.friction * push, board.creep.underlying)
                #expect(forces[index].magnitude < 1e-7, "\(vertex)")
            }
        }
    }
#endif

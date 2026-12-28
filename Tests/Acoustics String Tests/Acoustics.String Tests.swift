#if String
    import Numeric
    import Testing
    @testable import Acoustics_String

    @Suite struct `Acoustics.String Tests` {}

    extension `Acoustics.String Tests` {
        typealias Shape = Acoustics.String.Offset<Space::Space.Measure<1, Space.Physical>>

        static func string(
            length: Double = 1.06,
            tension: Double = 290,
            stiffness: Double = 0.004,
            losses: Acoustics.String.Losses = .none,
            every interval: Double = `Acoustics Tests`.interval
        ) -> Acoustics.String {
            Acoustics.String(
                length: Space.Physical.metres(length),
                tension: Force.newtons(tension),
                density: Density.Linear.amount(0.0062),
                stiffness: Rigidity.Flexural.amount(stiffness),
                losses: losses,
                every: Time.Duration.seconds(interval)
            )
        }

        static func wavy(_ place: Space::Space.Length<Space.Physical, Double>) -> Shape {
            let along = place.underlying / 1.06
            return .init(
                up: Space.Physical.metres(0.002 * along * (1 - along) * (1 + along)),
                across: Space.Physical.metres(0.003 * along * (1 - along) * (2 - along))
            )
        }

        @Test func `A string whose points can't be counted takes the coarsest grid, and steps`() {
            for var string in [
                Self.string(every: 1e-30),
                Self.string(tension: 0, stiffness: 0),
                Self.string(length: .infinity),
                Self.string(length: .nan),
            ] {
                #expect(string.count == 2)
                string.displace(Self.wavy)
                string.advance()
                #expect(string.shape.count == 3)
            }
        }

        @Test(arguments: [(Double.nan, 0.0), (.infinity, 0), (-.infinity, 0), (-1, 0), (2, 0), (0.5, .infinity), (1e300, 1)])
        func `A bow that is nowhere on the string leaves it as it is`(bow: (place: Double, width: Double)) {
            var string = Self.string()
            string.displace(Self.wavy)
            var bowed = string
            bowed.bow = .init(
                place: Space.Physical.metres(bow.place),
                speed: Velocity.amount(0.2),
                force: Force.newtons(0.5),
                width: Space.Physical.metres(bow.width)
            )
            for _ in 0..<20 {
                string.advance()
                bowed.advance()
            }
            #expect(bowed.shape == string.shape)
            #expect(bowed.rubbing == .zero)
        }

        @Test func `The energy of a string that remembers is the sum over its points and memories`() {
            var string = Self.string(losses: .gut(diameter: Space.Physical.metres(0.0009)))
            string.displace(Self.wavy)
            for _ in 0..<50 { string.advance() }
            #expect(!string.damping.memory.isEmpty)
            let interval = string.interval.underlying
            let density = string.density.underlying
            let spacing = string.spacing.underlying
            let taut = string.tension.underlying / spacing
            let stiff = string.stepped.underlying / (spacing * spacing * spacing)
            var wanted = 0.0
            for line in [string.up, string.across] {
                for index in 1...string.count {
                    let speed = index == string.count ? 0 : (line.now[index] - line.before[index]) / interval
                    wanted += density * spacing * speed * speed / 2
                    wanted += taut * (line.now[index] - line.now[index - 1]) * (line.before[index] - line.before[index - 1]) / 2
                    if index < string.count {
                        let curve = line.now[index + 1] - 2 * line.now[index] + line.now[index - 1]
                        let curved = line.before[index + 1] - 2 * line.before[index] + line.before[index - 1]
                        wanted += stiff * curve * curved / 2
                    }
                    for (number, part) in string.damping.memory.enumerated() {
                        let kept = number * line.now.count + index
                        let strain = line.now[index] - line.now[index - 1] - line.kept[kept] + line.kept[kept - 1]
                        wanted += density * part.strength * strain * strain / (2 * spacing)
                    }
                }
            }
            #expect(wanted > 0)
            #expect((string.energy.underlying / wanted - 1).magnitude < 1e-12)
        }

        @Test func `A displaced string rests in its shape, with its near end held`() {
            var string = Self.string(losses: .gut(diameter: Space.Physical.metres(0.0009)))
            string.displace { _ in .init(up: 0.001, across: 0.002) }
            #expect(string.shape.first == .zero)
            #expect(string.shape.dropFirst().allSatisfy { $0 == .init(up: 0.001, across: 0.002) })
            #expect(string.up.before == string.up.now && string.across.before == string.across.now)
            for line in [string.up, string.across] {
                #expect(line.kept == string.damping.memory.flatMap { _ in line.now })
                #expect(line.bent.first == 0 && line.bent.last == 0)
                #expect(line.bent[1] == -line.now[1])
                #expect(line.bent.count == line.now.count)
            }
        }

        @Test func `The pull at the end is the tension along the last stretch and the stiffness of its bend`() {
            var string = Self.string()
            string.displace(Self.wavy)
            let spacing = string.spacing.underlying
            let last = string.shape.suffix(3).map { $0.up.underlying }
            let taut = 290 * (last[2] - last[1]) / spacing
            let stiff = string.stepped.underlying * (last[2] - 2 * last[1] + last[0]) / (spacing * spacing * spacing)
            #expect((string.pull.up.underlying / (-taut - stiff) - 1).magnitude < 1e-12)
        }

        @Test func `A string pressed into its fingerboard stores the contact of each point it presses`() {
            let board = `Acoustics Tests`.board()
            var bare = `Acoustics Tests`.string()
            var over = `Acoustics Tests`.string(board: board)
            let shape = { (place: Space::Space.Length<Space.Physical, Double>) in
                Shape(up: Space.Physical.metres(place.underlying < 1.06 ? -0.003 : 0))
            }
            bare.displace(shape)
            over.displace(shape)
            var stored = 0.0
            for index in 1..<over.count {
                let place = Double(index) * over.spacing.underlying
                let pressed = 0.003 - (0.0008 + 0.006 * place / 0.86)
                if place <= 0.86, pressed > 0 {
                    stored += over.spacing.underlying * board.contact.energy(pressed: Space.Physical.metres(pressed)).underlying
                }
            }
            #expect(stored > 0)
            #expect((over.energy.underlying - bare.energy.underlying) / stored > 1 - 1e-6)
            #expect((over.energy.underlying - bare.energy.underlying) / stored < 1 + 1e-6)
        }

        @Test func `A fingerboard reaches the point at its very end and none past it`() {
            let spacing = `Acoustics Tests`.string().spacing
            var board = `Acoustics Tests`.board()
            board.reach = Space.Physical.metres(10 * spacing.underlying)
            let top = `Acoustics Tests`.string(board: board).top
            #expect(top[10].isFinite)
            #expect(top.dropFirst(11).allSatisfy { $0 == -.infinity })
        }

        @Test(arguments: [(0.3, 0.0), (0, 20)])
        func `Friction and damping of the fingerboard each take energy from a string that rubs it`(board: (friction: Double, damping: Double)) {
            var strings = [(0.0, 0.0), board].map {
                `Acoustics Tests`.string(board: `Acoustics Tests`.board(friction: $0.0, damping: $0.1))
            }
            for index in strings.indices {
                strings[index].displace(`Acoustics Tests`.pulled(.init(up: -0.006, across: 0.006), at: 0.5))
                for _ in 0..<1_200 { strings[index].advance() }
            }
            #expect(strings[1].energy.underlying < (1 - 1e-6) * strings[0].energy.underlying)
        }

        @Test(arguments: [0.004, 1.057])
        func `A fingertip beside an end of the string keeps its energy`(place: Double) {
            var string = `Acoustics Tests`.string()
            string.fingers = [
                .init(
                    place: Space.Physical.metres(place),
                    width: 0.004,
                    radius: 0.007,
                    centre: .init(up: 0.0065),
                    contact: `Acoustics Tests`.flesh
                )
            ]
            string.displace(`Acoustics Tests`.pulled(.init(up: 0.002, across: 0.003), at: 0.5))
            let energy = `Acoustics Tests`.drift(&string, steps: 1_000)
            #expect(energy.start > 0)
            #expect((energy.most - energy.least) / energy.start < 1e-9)
            #expect(string.shape.first == .zero && string.shape.last == .zero)
        }

        @Test func `A fingertip that slides moves the string as one laid anew at each step`() {
            var string = `Acoustics Tests`.string()
            string.fingers = [.init(place: 0.30, width: 0.014, radius: 0.007, centre: .init(up: 0.02), contact: `Acoustics Tests`.flesh)]
            string.displace(`Acoustics Tests`.pulled(.init(up: 0.002, across: 0.003), at: 0.5))
            var anew = string
            for step in 0..<200 {
                let place = Space.Physical.metres(0.30 + 1e-5 * Double(step / 2))
                string.fingers[0].place = place
                anew.fingers[0].place = place
                anew.factorings = []
                string.advance()
                anew.advance()
            }
            #expect(string.shape == anew.shape)
        }

        @Test func `A twist set again as it is goes on turning, and another one starts at rest`() throws {
            func twist(loss: Double) throws -> Acoustics.String.Twist {
                try #require(.init(speed: Velocity.amount(2_000), inertia: Density.Linear.amount(2e-8), loss: Loss.amount(loss)))
            }
            var string = Self.string()
            string.twist = try twist(loss: 0.01)
            string.bow = .init(place: Space.Physical.metres(0.3), speed: Velocity.amount(0.1), force: Force.newtons(1))
            string.advance()
            let turned = try #require(string.twisting?.line.now)
            #expect(turned.contains { $0 != 0 })
            string.twist = try twist(loss: 0.01)
            #expect(string.twisting?.line.now == turned)
            string.twist = try twist(loss: 0.02)
            #expect(string.twisting?.line.now.allSatisfy { $0 == 0 } == true)
        }

        @Test func `The points a fingertip lies over are its own, and the fingerboard's others stay`() {
            var string = `Acoustics Tests`.string(board: `Acoustics Tests`.board())
            string.fingers = [.init(place: 0.30, width: 0.014, radius: 0.007, centre: .init(up: 0.02), contact: `Acoustics Tests`.flesh)]
            let regions = string.regions(string.presses())
            let own = Set(regions.flatMap(\.vertices).filter { $0 >= 0 })
            #expect(!own.isEmpty)
            for (index, floor) in string.floors(outside: regions).enumerated() {
                #expect(floor == (own.contains(index) ? -.infinity : string.top[index]))
            }
            #expect(string.floors(outside: []) == string.top)
        }

        @Test func `Four numbers are held for each place a fingertip presses, with no gap`() {
            #expect((1...3).map { Acoustics.String.slot(of: -$0) } == [0, 4, 8])
        }

        @Test func `The decay at a wavenumber is the steady part and the rising part times its square`() throws {
            let string = `Acoustics Tests`.string(decay: try #require(.init(steady: 0.8, rising: 0.0004)))
            let spacing = string.spacing.underlying
            let felt = 2 * Double.math.sin(10 * spacing / 2) / spacing
            let decay = string.decay(at: Wavenumber.amount(10)).underlying
            #expect((decay - 0.8 - 0.0004 * felt * felt).magnitude < 1e-9)
        }
    }
#endif

#if String
    import Testing
    @testable import Acoustics_String

    extension `Acoustics Tests` {
        @Suite struct Twisting {}
    }

    extension `Acoustics Tests`.Twisting {
        static func twisting(speed: Double) throws -> Acoustics.String.Twisting {
            let twist = Acoustics.String.Twist(speed: Velocity.amount(speed), inertia: Density.Linear.amount(2e-8), loss: Loss.amount(0.01))
            return .init(try #require(twist), length: 0.6, interval: 1 / 96_000)
        }

        @Test func `A twist that barely travels takes the coarsest grid`() throws {
            #expect(try Self.twisting(speed: 1e-300).count == 2)
        }

        @Test func `A place that is no number touches no point`() throws {
            let found = try Self.twisting(speed: 2_000).beside(.nan)
            #expect(found.index == 0 && found.near == 0 && found.far == 0)
        }

        @Test func `A twist's energy is its points' motion and stretch, as a sum over their indices`() throws {
            var twisting = try Self.twisting(speed: 2_000)
            let interval = 1 / 96_000.0
            for index in twisting.line.now.indices.dropFirst().dropLast() {
                twisting.line.now[index] = 1e-3 * Double(index % 7 - 3)
                twisting.line.before[index] = 1e-3 * Double(index % 5 - 2)
            }
            let line = twisting.line
            let taut = twisting.pull / twisting.spacing
            let lagging = twisting.inertia * twisting.rising / (2 * interval * twisting.spacing)
            var wanted = 0.0
            for index in line.now.indices.dropFirst() {
                let speed = index == line.now.indices.last ? 0 : (line.now[index] - line.before[index]) / interval
                let stretch = line.now[index] - line.now[index - 1]
                let stretched = line.before[index] - line.before[index - 1]
                wanted += twisting.inertia * twisting.spacing * speed * speed / 2
                wanted += taut * stretch * stretched / 2
                wanted -= lagging * (stretch - stretched) * (stretch - stretched)
            }
            #expect(twisting.energy(interval) == wanted)
        }

        @Test func `A twist on a line of no points holds no energy`() throws {
            var twisting = try Self.twisting(speed: 2_000)
            twisting.line = .init(0)
            #expect(twisting.energy(1 / 96_000.0) == 0)
        }
    }
#endif

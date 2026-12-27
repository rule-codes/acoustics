#if String
    import Standard_Library_Extensions
    import Testing
    @testable import Acoustics_String

    extension `Acoustics Tests`.Press {
        @Suite struct Region {}
    }

    extension `Acoustics Tests`.Press.Region {
        static func held(_ tips: [(place: Double, width: Double)], board: Acoustics.String.Board? = nil) -> Acoustics.String {
            var string = `Acoustics Tests`.string(board: board)
            string.fingers = tips.map { tip in
                .init(
                    place: `Acoustics Tests`.metres(tip.place),
                    width: `Acoustics Tests`.metres(tip.width),
                    radius: 0.007,
                    centre: .init(up: 0.008),
                    contact: `Acoustics Tests`.flesh
                )
            }
            return string
        }

        static let spacing = `Acoustics Tests`.string().spacing.underlying

        static let layouts: [[(place: Double, width: Double)]] = [
            [(0.30, 0.014)],
            [(0.30, 0.014), (0.318, 0.012)],
            [(0.318, 0.012), (0.30, 0.014)],
            [(0.30, 0.014), (0.70, 0.02)],
            [(0.70, 0.02), (0.30, 0.014), (0.31, 0.014)],
            [(50.2 * spacing, 0)],
            [(50.3 * spacing, 2 * spacing)],
            [(50.7 * spacing, 2 * spacing)],
            [(50.4 * spacing, 3 * spacing), (54.4 * spacing, 3 * spacing)],
            [(2.3 * spacing, 2 * spacing)],
            [(1.06 - 2.3 * spacing, 2 * spacing)],
        ]

        @Test(arguments: layouts)
        func `The springs beside a fingertip leave a straight string straight`(tips: [(place: Double, width: Double)]) {
            let string = Self.held(tips)
            for region in string.regions(string.presses()) {
                #expect(!region.springs.isEmpty)
                var pulls = region.places.map { _ in 0.0 }
                for spring in region.springs {
                    let pull = spring.stiffness * (region.places[spring.a] - region.places[spring.b])
                    pulls[spring.a] += pull
                    pulls[spring.b] -= pull
                }
                #expect(pulls.allSatisfy { $0.magnitude < 1e-9 * 290 })
            }
        }

        @Test(arguments: layouts)
        func `A fingertip bends a parabola as a uniform bar does, and a grid point it comes close to fades out`(tips: [(place: Double, width: Double)]) {
            let string = Self.held(tips)
            let presses = string.presses()
            let spans = string.fingers.indices.map { which in presses.filter { $0.finger == which }.map(\.place) }
            for region in string.regions(presses) {
                let shape = region.places.map { $0 * $0 }
                var bent = region.places.map { _ in 0.0 }
                for bend in region.bends {
                    let reach = region.places[bend.c] - region.places[bend.a]
                    let turned = bend.ca * shape[bend.a] + bend.cb * shape[bend.b] + bend.cc * shape[bend.c]
                    #expect((turned - reach).magnitude < 1e-7 * Self.spacing)
                    bent[bend.b] += bend.weight * reach / string.stepped.underlying
                }
                for ((vertex, place), share) in zip(zip(region.vertices, region.places), bent) {
                    guard vertex >= 0 else {
                        #expect((share - 1).magnitude < 1e-9)
                        continue
                    }
                    let under = spans.contains { $0[0] < place && place < $0[$0.endIndex - 1] }
                    let faded = spans.joined().map { ($0 - place) / (Self.spacing / 2) }.filter { $0.magnitude < 1 }.map { $0 * $0 }
                    let whole = faded.isEmpty || spans.count > 1 ? [1.0] : []
                    let wanted = under || !region.removed.contains(vertex) ? [0] : faded + whole
                    #expect(wanted.contains { ($0 - share).magnitude < 1e-9 })
                }
            }
        }

        @Test(arguments: layouts + [[(50 * spacing, 0)], [(0, 0.01)], [(1.06, 0.01)]])
        func `Every spring and bend fits a region's band, and one of them fills it`(tips: [(place: Double, width: Double)]) {
            let string = Self.held(tips)
            for region in string.regions(string.presses()) {
                let reaches = region.springs.map { $0.b - $0.a } + region.bends.map { $0.c - $0.a }
                #expect(region.band == 2 * (reaches.max() ?? 1) + 1)
            }
        }

        @Test func `A grid point at a fingertip's edge lies outside it`() throws {
            let one = Self.held([(50 * Self.spacing, 0)])
            #expect(try #require(one.regions(one.presses()).first).vertices == [48, 49, 50, -1, 51, 52])
            let last = Self.held([(1.06 - Self.spacing, 5 * Self.spacing)])
            let vertices = try #require(last.regions(last.presses()).first).vertices
            #expect(last.presses().last?.place == 1.06)
            #expect(vertices.last == last.count)
            #expect(vertices.filter { $0 < 0 } == last.presses().indices.map { -1 - $0 })
        }

        @Test func `Fingertips that share a stretch of string share a region, and others have their own`() {
            func ranges(_ tips: [(place: Double, width: Double)]) -> [Range<Int>] {
                let string = Self.held(tips)
                return string.regions(string.presses()).map { $0.removed }
            }
            let spacing = Self.spacing
            #expect(ranges([]) == [])
            #expect(ranges([(50.5 * spacing, 0)]) == [49..<53])
            #expect(ranges([(50.5 * spacing, 0), (55.5 * spacing, 0)]) == [49..<58])
            #expect(ranges([(50.5 * spacing, 0), (56.5 * spacing, 0)]) == [49..<53, 55..<59])
            #expect(ranges([(56.5 * spacing, 0), (50.5 * spacing, 0)]) == [49..<53, 55..<59])
            #expect(ranges([(50.5 * spacing, 0), (53.5 * spacing, 0), (57.5 * spacing, 0)]) == [49..<60])
            #expect(ranges([(0, 0)]) == [1..<2])
            #expect(ranges([(1.06, 0)]).map(\.upperBound) == [Self.held([]).count])
        }
    }
#endif

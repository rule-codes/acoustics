#if String
    import Testing
    @testable import Acoustics_String

    extension `Acoustics Tests`.Press {
        @Suite struct Box {}
    }

    extension `Acoustics Tests`.Press.Box {
        static func site(most: Double, creep: Double = 0.5) -> Acoustics.String.Site {
            .init(first: 1, second: 0, along: 1, besides: 0, slid: 0, most: most, creep: creep)
        }

        static func lagging(_ weights: [Double], _ free: [Double], _ pushes: [Double]) -> [Double] {
            free.indices.map { row in
                free[row] - free.indices.reduce(0) { $0 + weights[row * free.count + $1] * pushes[$1] }
            }
        }

        static let coupled = [
            2.0, 0.5, 0.2, 0.1,
            0.5, 1.5, 0.4, 0.3,
            0.2, 0.4, 1.0, 0.6,
            0.1, 0.3, 0.6, 2.5,
        ]

        static let slides: [[Double]] = [
            [0.1, -0.2, 0.15, 0.05],
            [3, -0.2, 0.15, 0.05],
            [3, -4, 5, -6],
            [9, 8, 7, 6],
            [-9, 1.4, 0.9, 0.2],
            [2.6, 1.9, 1.7, 1.6],
            [0, 0, 0, 0],
        ]

        @Test(arguments: slides)
        func `A contact slides only at its full friction, and else creeps in step with its push`(free: [Double]) {
            let sites = [1.0, 0.8, 0.5, 0.25].map { Self.site(most: $0) }
            let pushes = Acoustics.String.box(Self.coupled, free, sites)
            for (site, (push, slid)) in zip(sites, zip(pushes, Self.lagging(Self.coupled, free, pushes))) {
                #expect(push.magnitude <= site.most)
                if push.magnitude < site.most {
                    #expect((slid - push * site.creep / site.most).magnitude < 1e-14)
                } else {
                    #expect(slid * push >= site.creep * site.most - 1e-14)
                }
            }
        }

        @Test func `Contacts that let go and hold again in turn still settle`() {
            let weights = [14.0, -16, -10, -16, 19, 13, -10, 13, 11]
            let free = [-5.0, 4, 2]
            let sites = [2, 2, 0.5].map { Self.site(most: $0) }
            let pushes = Acoustics.String.box(weights, free, sites)
            for (site, (push, slid)) in zip(sites, zip(pushes, Self.lagging(weights, free, pushes))) {
                #expect(push.magnitude <= site.most)
                if push.magnitude < site.most {
                    #expect((slid - push * site.creep / site.most).magnitude < 1e-9)
                } else {
                    #expect(slid * push >= site.creep * site.most - 1e-9)
                }
            }
        }

        @Test func `No contact needs no push`() {
            #expect(Acoustics.String.box([], [], []) == [])
        }

        @Test func `Contacts whose weights no root solves still keep within their friction`() {
            let sites = [Self.site(most: 1), Self.site(most: 1)]
            let weights = [0.5, 1.2, 1.2, 0.5]
            let free = [0.4, 0.6]
            let pushes = Acoustics.String.box(weights, free, sites)
            #expect(pushes.allSatisfy { $0.magnitude <= 1 })
            for (push, slid) in zip(pushes, Self.lagging(weights, free, pushes)) {
                let creeping = (slid - push * 0.5).magnitude < 1e-14
                #expect(creeping || (push.magnitude == 1 && slid * push >= 0.5 - 1e-14))
            }
        }

        @Test func `A matrix with no root is not solved`() {
            var flat = [1.0, 1, 1, 1]
            var right = [1.0, 2]
            let flatly = Acoustics.String.solved(&flat, &right)
            #expect(!flatly)
            var firm = [4.0, 2, 2, 5]
            right = [8, 12]
            let firmly = Acoustics.String.solved(&firm, &right)
            #expect(firmly)
            #expect(right == [1, 2])
        }
    }
#endif

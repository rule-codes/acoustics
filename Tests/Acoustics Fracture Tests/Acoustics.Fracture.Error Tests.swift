#if Fracture
    import Acoustics_Fracture
    import Testing

    @Suite struct `Acoustics.Fracture.Error Tests` {
        func pane(width: Double = 0.1, thickness: Double = 0.004) -> Acoustics.Fracture.Pane {
            Acoustics.Fracture.Pane(
                width: Space.Physical.metres(width),
                height: Space.Physical.metres(0.1),
                thickness: Space.Physical.metres(thickness),
                elevation: Space.Physical.metres(0.5)
            )
        }

        func shatter(
            _ pane: Acoustics.Fracture.Pane,
            rate: Double
        ) throws(Acoustics.Fracture.Error) -> Acoustics.Fracture.Shatter {
            try pane.shatter(x: Space.Physical.metres(0), y: Space.Physical.metres(0), rate: rate)
        }

        @Test(arguments: [-1, -Double.infinity, .infinity, .nan])
        func `a strain rate that gives the fragments no size is refused`(rate: Double) {
            #expect(throws: Acoustics.Fracture.Error.rate) { try shatter(pane(), rate: rate) }
        }

        @Test func `an endless pane is refused`() {
            #expect(throws: Acoustics.Fracture.Error.size) { try shatter(pane(width: .infinity), rate: 30) }
        }

        @Test func `a pane without thickness is refused by the plate that has no modes`() {
            let error = #expect(throws: Acoustics.Fracture.Error.self) { try shatter(pane(thickness: 0), rate: 30) }
            guard case .plate = error else {
                Issue.record("\(String(describing: error))")
                return
            }
        }

        @Test func `a pane without width has no fragments`() throws {
            #expect(try shatter(pane(width: 0), rate: 30).fragments.isEmpty)
        }
    }
#endif

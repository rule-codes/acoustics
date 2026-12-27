#if String
    import Acoustics_String
    import Numeric
    import Testing

    @Suite struct `Acoustics.String.Rosin Tests` {
        @Test func `Rosin holds most at rest, and slides with the sum of its slow and fast parts`() {
            let rosin = Acoustics.String.Rosin()
            #expect((rosin.still.underlying - 1.2).magnitude < 1e-12)
            #expect((rosin.friction(sliding: 0) - rosin.still.underlying).magnitude < 1e-12)
            let wanted = 0.35 + 0.4 * Double.math.exp(-2) + 0.45 * Double.math.exp(-0.2)
            #expect((rosin.friction(sliding: 0.02) - wanted).magnitude < 1e-12)
            #expect(rosin.friction(sliding: -0.02) == rosin.friction(sliding: 0.02))
        }
    }
#endif

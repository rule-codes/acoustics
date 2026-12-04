#if Contact
    import Standard_Library_Extensions_Span

    extension Acoustics.String {

        /// A friction in a solve: it slides by `along` the unknown `first` and `besides` the unknown `second`, has slid
        /// `slid` so far, pushes with at most `most`, and holds like a spring below `creep`.
        @usableFromInline
        struct Site: Sendable {
            @usableFromInline var first: Int
            @usableFromInline var second: Int
            @usableFromInline var along: Double
            @usableFromInline var besides: Double
            @usableFromInline var slid: Double
            @usableFromInline var most: Double
            @usableFromInline var creep: Double

            @usableFromInline
            init(first: Int, second: Int, along: Double, besides: Double, slid: Double, most: Double, creep: Double) {
                self.first = first
                self.second = second
                self.along = along
                self.besides = besides
                self.slid = slid
                self.most = most
                self.creep = creep
            }
        }
    }
#endif

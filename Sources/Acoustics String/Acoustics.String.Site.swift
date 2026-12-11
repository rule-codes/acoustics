#if String
    import Standard_Library_Extensions_Span

    extension Acoustics.String {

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

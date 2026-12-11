#if String
    import Standard_Library_Extensions_Span

    extension Acoustics.String {

        @usableFromInline
        struct Region: Sendable {
            @usableFromInline var vertices: [Int] = []
            @usableFromInline var places: [Double] = []
            @usableFromInline var springs: [Spring] = []
            @usableFromInline var bends: [Bend] = []
            @usableFromInline var removed: Range<Int> = 0..<0
            @usableFromInline var band = 0

            @usableFromInline
            init() {}
        }
    }
#endif

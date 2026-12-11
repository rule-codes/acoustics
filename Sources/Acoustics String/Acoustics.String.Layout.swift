#if String
    import Standard_Library_Extensions_Span

    extension Acoustics.String {

        @usableFromInline
        struct Layout: Sendable {
            @usableFromInline var tips: [Double] = []
            @usableFromInline var presses: [Press] = []
            @usableFromInline var regions: [Region] = []
            @usableFromInline var assembled: [[Double]] = []

            @usableFromInline
            init() {}
        }
    }
#endif

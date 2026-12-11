#if String
    import Standard_Library_Extensions_Span

    extension Acoustics.String {
        @usableFromInline
        struct Work: Sendable {
            @usableFromInline var unknown: [Int] = []
            @usableFromInline var columns: [Int] = []
            @usableFromInline var matrix: [Double] = []
            @usableFromInline var miss: [Double] = []
            @usableFromInline var saved: [Double] = []
            @usableFromInline var savedMiss: [Double] = []
            @usableFromInline var change: [Double] = []
            @usableFromInline var middleUp: [Double] = []
            @usableFromInline var middleAcross: [Double] = []
            @usableFromInline var reaches: [Double] = []
            @usableFromInline var sites: [Site] = []
            @usableFromInline var from: (up: [Double], across: [Double]) = ([], [])
            @usableFromInline var toward: (up: [Double], across: [Double]) = ([], [])
            @usableFromInline var level: (up: [Double], across: [Double]) = ([], [])
            @usableFromInline var inside: [Bool] = []

            @usableFromInline
            init() {}
        }
    }
#endif

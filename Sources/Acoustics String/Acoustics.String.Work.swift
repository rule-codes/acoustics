#if Contact
    import Standard_Library_Extensions_Span

    extension Acoustics.String {
        /// What a solve writes as it goes, kept from step to step so a step allocates nothing for it.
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
            /// A region's vertices two steps before, where they would coast, and where its solve starts and ends.
            @usableFromInline var from: (up: [Double], across: [Double]) = ([], [])
            @usableFromInline var toward: (up: [Double], across: [Double]) = ([], [])
            @usableFromInline var level: (up: [Double], across: [Double]) = ([], [])
            /// Whether each point is in a region.
            @usableFromInline var inside: [Bool] = []

            @usableFromInline
            init() {}
        }
    }
#endif

#if Contact
    import Standard_Library_Extensions_Span

    extension Acoustics.String {

        /// Where fingertips press the string, solved together each step: the points near the tips, and a node of the
        /// string without mass under each press.
        @usableFromInline
        struct Region: Sendable {
            /// Nut to bridge: a point's index, or `-1 - press` for the node under a press.
            @usableFromInline var vertices: [Int] = []
            @usableFromInline var places: [Double] = []
            /// What tension stores along the region above what the grid's straight stretches store: `c / 2 (w_a − w_b)²`.
            @usableFromInline var springs: [Spring] = []
            /// What bending stores: `weight × (slope after − slope before)²` at a vertex, its neighbours in the bending.
            @usableFromInline var bends: [Bend] = []
            /// The grid's own bending is left out at these points: the region bends them instead.
            @usableFromInline var removed: Range<Int> = 0..<0
            /// How far apart, in unknowns, two unknowns of the region can be and still act on each other.
            @usableFromInline var band = 0

            @usableFromInline
            init() {}
        }
    }
#endif

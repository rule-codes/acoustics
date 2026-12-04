#if Contact
    import Standard_Library_Extensions_Span

    extension Acoustics.String {

        /// The fingers' presses and the regions they make.
        ///
        /// WHY: both follow from where the tips are along the string and how wide they are, and nothing else that changes;
        /// they are kept while no tip moves along the string, so a held or lifted tip doesn't lay them out every step.
        @usableFromInline
        struct Layout: Sendable {
            /// Each finger's place and width, in turn.
            @usableFromInline var tips: [Double] = []
            @usableFromInline var presses: [Press] = []
            @usableFromInline var regions: [Region] = []
            /// Each region's matrix as laid by its masses, springs and bending, once a step has laid it.
            @usableFromInline var assembled: [[Double]] = []

            @usableFromInline
            init() {}
        }
    }
#endif

#if Contact
    import Standard_Library_Extensions_Span

    extension Acoustics.String {
        /// How a region is solved.
        @usableFromInline
        enum Solve {
            /// One step on: the points move as their masses and the explicit step say, the nodes balance, and every store
            /// pushes by its change across the two steps, so what the string loses the stores gain exactly.
            case step(slack: Double)
            /// The nodes alone, at rest where the stores balance, the points held.
            case rest
        }
    }
#endif

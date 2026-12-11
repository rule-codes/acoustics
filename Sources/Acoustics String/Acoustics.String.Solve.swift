#if String
    import Standard_Library_Extensions_Span

    extension Acoustics.String {
        @usableFromInline
        enum Solve {
            case step(slack: Double)
            case rest
        }
    }
#endif

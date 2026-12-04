#if Contact
    import Standard_Library_Extensions_Span

    extension Acoustics.String {

        @usableFromInline
        struct Spring: Sendable {
            @usableFromInline var a: Int
            @usableFromInline var b: Int
            @usableFromInline var stiffness: Double

            @usableFromInline
            init(a: Int, b: Int, stiffness: Double) {
                self.a = a
                self.b = b
                self.stiffness = stiffness
            }
        }
    }
#endif

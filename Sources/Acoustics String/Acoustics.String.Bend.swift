#if Contact
    import Standard_Library_Extensions_Span

    extension Acoustics.String {

        @usableFromInline
        struct Bend: Sendable {
            @usableFromInline var a: Int
            @usableFromInline var b: Int
            @usableFromInline var c: Int
            @usableFromInline var ca: Double
            @usableFromInline var cb: Double
            @usableFromInline var cc: Double
            @usableFromInline var weight: Double

            @usableFromInline
            init(a: Int, b: Int, c: Int, ca: Double, cb: Double, cc: Double, weight: Double) {
                self.a = a
                self.b = b
                self.c = c
                self.ca = ca
                self.cb = cb
                self.cc = cc
                self.weight = weight
            }
        }
    }
#endif

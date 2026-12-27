#if String
    extension Swift.Span {
        @inline(__always)
        func holds(_ index: Int) -> Bool { UInt(bitPattern: index) < UInt(bitPattern: count) }

        @inline(__always)
        @_lifetime(copy self)
        func part(from start: Int, _ length: Int) -> Swift.Span<Element> {
            extracting(droppingFirst: Swift.max(0, start)).extracting(first: Swift.max(0, length))
        }

        @inline(__always)
        func element(at index: Int) -> Element? { holds(index) ? self[index] : nil }

        @inline(__always)
        func element(at index: Int, or other: Element) -> Element { holds(index) ? self[index] : other }
    }
#endif

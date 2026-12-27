#if String
    extension Swift.MutableSpan {
        @inline(__always)
        func holds(_ index: Int) -> Bool { UInt(bitPattern: index) < UInt(bitPattern: count) }

        @inline(__always)
        func element(at index: Int, or other: Element) -> Element {
            holds(index) ? self[index] : other
        }

        @inline(__always)
        mutating func put(_ element: Element, at index: Int) {
            if holds(index) { self[index] = element }
        }
    }

    extension Swift.MutableSpan<Double> {
        @inline(__always)
        mutating func add(_ amount: Double, at index: Int) {
            if holds(index) { self[index] += amount }
        }

        @inline(__always)
        mutating func add(_ first: Double, _ second: Double, at index: Int) {
            if holds(index), holds(index &+ 1) {
                self[index] += first
                self[index &+ 1] += second
            }
        }

        @inline(__always)
        mutating func add(_ factor: Double, timesElementAt source: Int, at index: Int) {
            if holds(source), holds(index) { self[index] += factor * self[source] }
        }

        @inline(__always)
        mutating func add(_ factor: Double, timesElementAt source: Int, of other: Swift.Span<Double>, at index: Int) {
            if other.holds(source), holds(index) { self[index] += factor * other[source] }
        }
    }
#endif

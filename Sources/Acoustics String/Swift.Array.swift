#if String
    extension Swift.Array {
        subscript(index: Int, beyond rest: Element) -> Element {
            @inline(__always)
            get { index >= 0 && index < count ? self[index] : rest }
            @inline(__always)
            set { if index >= 0, index < count { self[index] = newValue } }
        }
    }
#endif

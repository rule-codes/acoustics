#if Plate
    extension Acoustics.Plate {
        public enum Edge: Hashable, Sendable, CaseIterable {
            case free
            case pinned
            case supported
            case clamped
        }
    }
#endif

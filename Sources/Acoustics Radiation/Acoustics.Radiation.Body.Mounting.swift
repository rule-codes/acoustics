#if Radiation

    extension Acoustics.Radiation.Body {
        public enum Mounting: Hashable, Sendable {
            case free
            case baffled
        }
    }
#endif

#if Radiation

    extension Acoustics.Radiation.Body {
        /// Where the air is.
        public enum Mounting: Hashable, Sendable {
            /// All around the body, without bound.
            case free
            /// Above an infinite rigid plane, z = 0, the body on or above it: the air fills z > 0.
            case baffled
        }
    }
#endif

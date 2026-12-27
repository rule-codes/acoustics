#if Radiation
    extension Acoustics.Radiation {
        public enum Error: Swift.Error, Hashable, Sendable {
            case face(Int)
            case vertex(Int)
            case velocity
            case frequency
            case direction
            case singular
        }
    }
#endif

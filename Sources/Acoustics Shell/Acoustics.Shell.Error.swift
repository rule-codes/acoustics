#if Shell
    public import Eigen

    extension Acoustics.Shell {
        public enum Error: Swift.Error {
            case face(Int)
            case bar(Int)
            case vertex(Int)
            case count
            case eigen(Eigen.Error)
        }
    }

    extension Acoustics.Shell.Error: Hashable {}
    extension Acoustics.Shell.Error: Sendable {}
#endif

#if Plate
    public import Eigen

    extension Acoustics.Plate {
        public enum Error: Swift.Error, Hashable {
            case face(Int)
            case eigen(Eigen.Error)
            case count
        }
    }
#endif

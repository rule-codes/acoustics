#if Cavity
    public import Eigen

    extension Acoustics.Cavity {
        public enum Error: Swift.Error, Hashable {
            case cell(Int)
            case eigen(Eigen.Error)
            case count
            case wall(Int)
            case opening
        }
    }
#endif

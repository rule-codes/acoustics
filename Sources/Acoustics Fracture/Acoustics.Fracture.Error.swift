#if Fracture
    public import Acoustics_Plate

    extension Acoustics.Fracture {
        public enum Error: Swift.Error, Hashable, Sendable {
            case rate
            case size
            case plate(Acoustics.Plate.Error)
        }
    }
#endif

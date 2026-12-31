#if Fourier
    extension Acoustics.Voice {
        public enum Error: Swift.Error, Hashable {
            case rate
            case tract
            case call
        }
    }
#endif

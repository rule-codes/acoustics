#if Fourier
    extension Acoustics.Voice {
        public enum Error: Swift.Error, Hashable, Sendable {
            case rate
            case tract
            case call
        }
    }
#endif

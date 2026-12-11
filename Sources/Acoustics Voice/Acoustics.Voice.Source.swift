#if Fourier
    extension Acoustics.Voice {
        public enum Source: Hashable, Sendable {
            case folds(Folds)
            case syrinx(Syrinx)
        }
    }
#endif

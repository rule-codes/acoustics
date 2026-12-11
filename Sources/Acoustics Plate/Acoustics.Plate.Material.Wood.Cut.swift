#if Plate
    extension Acoustics.Plate.Material.Wood {
        public enum Cut: Hashable, Sendable, CaseIterable {
            case quarter
            case flat
        }
    }
#endif

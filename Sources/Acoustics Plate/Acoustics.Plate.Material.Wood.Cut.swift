#if Plate
    extension Acoustics.Plate.Material.Wood {
        /// How a board is cut from the log, which decides the wood's axes that lie in the plate.
        public enum Cut: Hashable, Sendable, CaseIterable {
            /// The plate lies in the longitudinal–radial plane, as a soundboard does.
            case quarter
            /// The plate lies in the longitudinal–tangential plane.
            case flat
        }
    }
#endif

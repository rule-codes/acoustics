#if Cavity

    extension Acoustics.Cavity {
        /// A part of a cavity's boundary that moves, such as a soundboard or a bowl, given by its own modes in vacuo: the
        /// faces it covers and, for each mode, how each of their corners moves.
        ///
        /// A wall is whatever structure its modes come from, a plate, a shell or a membrane; the air needs only where
        /// it moves and how much mass and stiffness each mode has.
        public struct Wall {
            /// The faces the wall covers, each as three or four of the cavity's vertices, in the order of
            /// swift-galerkin's `Galerkin.Reference.Triangle` or `Quadrilateral`, turning counterclockwise seen from
            /// outside the air, so that their normal points out of it.
            public let faces: [[Int]]
            /// The wall's modes in vacuo.
            public let modes: [Mode]

            @inlinable
            public init(faces: [[Int]], modes: [Mode]) {
                self.faces = faces
                self.modes = modes
            }
        }
    }

    extension Acoustics.Cavity.Wall: Hashable {}
    extension Acoustics.Cavity.Wall: Sendable {}
#endif

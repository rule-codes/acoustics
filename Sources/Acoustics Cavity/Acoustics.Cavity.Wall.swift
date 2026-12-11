#if Cavity

    extension Acoustics.Cavity {
        public struct Wall {
            public let faces: [[Int]]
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

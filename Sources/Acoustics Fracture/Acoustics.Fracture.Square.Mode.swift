#if Fracture
    internal import Numeric

    extension Acoustics.Fracture.Square {
        struct Mode {
            let frequency: Double
            let efficiency: Double
            let corner: Double
            let bend: (xx: Double, yy: Double, xy: Double)
        }
    }

    extension Acoustics.Fracture.Square.Mode: Sendable {}

    extension Acoustics.Fracture.Square.Mode {
        func bending(along angle: Double) -> Double {
            let c = Double.math.cos(angle)
            let s = Double.math.sin(angle)
            return c * c * bend.xx + s * s * bend.yy + 2 * c * s * bend.xy
        }
    }
#endif

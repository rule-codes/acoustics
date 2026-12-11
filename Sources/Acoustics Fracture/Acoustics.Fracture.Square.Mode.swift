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

    extension Acoustics.Fracture.Square.Mode: Hashable {
        static func == (l: Self, r: Self) -> Bool {
            l.frequency == r.frequency && l.efficiency == r.efficiency && l.corner == r.corner
                && l.bend.xx == r.bend.xx && l.bend.yy == r.bend.yy && l.bend.xy == r.bend.xy
        }

        func hash(into hasher: inout Hasher) {
            hasher.combine(frequency)
            hasher.combine(efficiency)
            hasher.combine(corner)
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

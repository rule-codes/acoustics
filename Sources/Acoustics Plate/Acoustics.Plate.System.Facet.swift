#if Plate
    internal import Mesh

    extension Acoustics.Plate.System {
        struct Facet {
            let corners: [4 of Int]
            let element: Acoustics.Plate.Element

            init?(_ corners: [Int], among points: [Point<2, Double>]) {
                guard
                    corners.count == 4,
                    let element = Acoustics.Plate.Element(Acoustics.Plate.System.placed(corners, among: points)),
                    element.determinant > 0
                else { return nil }
                self.corners = [corners[0], corners[1], corners[2], corners[3]]
                self.element = element
            }
        }
    }

    extension Acoustics.Plate.System.Facet {
        func values(of shape: [Double]) -> [4 of Double] {
            var values = [4 of Double](repeating: 0)
            for corner in 0..<4 { values[corner] = shape[corners[corner]] }
            return values
        }
    }
#endif

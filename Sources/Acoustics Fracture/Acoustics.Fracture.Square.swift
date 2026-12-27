#if Fracture
    internal import Acoustics_Plate
    internal import Numeric

    extension Acoustics.Fracture {
        internal struct Square: Sendable {
            let side: Double
            let modes: [Mode]

            init(
                side: Double,
                thickness: Double,
                material: Acoustics.Fracture.Material,
                air: Acoustics.Air
            ) throws(Acoustics.Plate.Error) {
                self.side = side
                let n = Self.cells
                let mesh = Mesh<Point<2, Double>>(columns: Cardinal(UInt(n)), rows: Cardinal(UInt(n))) { column, row in
                    Point<2, Double>(
                        x: side * Double(Int(bitPattern: column)) / Double(n),
                        y: side * Double(Int(bitPattern: row)) / Double(n)
                    )
                }
                let plate = Acoustics.Plate(
                    mesh: mesh,
                    thickness: Space.Physical.metres(thickness),
                    material: .isotropic(density: material.density, young: material.young, poisson: material.poisson),
                    edge: .free
                )
                let found = try Acoustics.Plate.Modes(plate, count: 6, air: air)
                let mass = material.density.underlying * thickness * side * side
                func weight(_ i: Int) -> Double { (i == 0 || i == n) ? 0.5 : 1 }
                self.modes = found.dropFirst(3).map { mode in
                    let scale = (mass / mode.mass.underlying).squareRoot()
                    var xx = 0.0
                    var yy = 0.0
                    var xy = 0.0
                    var corner = 0.0
                    var values = mode.shape.makeIterator()
                    for row in (0...n) {
                        for column in (0...n) {
                            guard let value = values.next() else { break }
                            let w = weight(row) * weight(column) / Double(n * n)
                            let phi = value * scale
                            if row == 0, column == 0 { corner = phi }
                            let x = Double(column) / Double(n) - 0.5
                            let y = Double(row) / Double(n) - 0.5
                            xx += w * phi * 0.5 * x * x
                            yy += w * phi * 0.5 * y * y
                            xy += w * phi * x * y
                        }
                    }
                    let sign: Double = (corner.magnitude > 1e-6 ? corner : xx + xy) < 0 ? -1 : 1
                    return Mode(
                        frequency: mode.frequency.underlying,
                        efficiency: mode.efficiency,
                        corner: sign * corner,
                        bend: (sign * xx, sign * yy, sign * xy)
                    )
                }
            }
        }
    }

    extension Acoustics.Fracture.Square {
        static var cells: Int { 16 }
    }
#endif

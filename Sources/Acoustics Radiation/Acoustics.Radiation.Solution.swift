#if Radiation
    public import Complex

    extension Acoustics.Radiation {
        struct Solution {
            let pressure: [Complex.Number<Double>]

            init(_ body: Body, _ panels: [Panel], wavenumber k: Double) throws(Acoustics.Radiation.Error) {
                let kernel = Kernel(k: k)
                func equation(at x: Vector<3, Double>, own: Int?) -> Equation {
                    var coefficients: [Complex.Number<Double>] = []
                    coefficients.reserveCapacity(panels.count)
                    var right = Complex.Number<Double>.zero
                    for (index, panel) in panels.enumerated() {
                        if index == own {
                            let sums = panel.integrals(kernel, kernel.integrals(centredOn: panel.source), from: x)
                            coefficients.append(-sums.double + Complex.Real(panel.jump))
                            right -= sums.single
                        } else {
                            let sums = panel.integrals(kernel, kernel.integrals(from: x, over: panel.source), from: x)
                            coefficients.append(-sums.double)
                            right -= sums.single
                        }
                    }
                    coefficients.reverse()
                    return Equation(coefficients: coefficients, right: right)
                }
                var equations: [Equation] = []
                equations.reserveCapacity(panels.count &+ body.interior.count)
                for (index, face) in body.faces.enumerated() {
                    equations.append(equation(at: face.centroid, own: index))
                }
                for point in body.interior { equations.append(equation(at: point, own: nil)) }
                guard let pressure = equations.leastSquares(unknowns: panels.count) else { throw .singular }
                self.pressure = pressure
            }
        }
    }
#endif

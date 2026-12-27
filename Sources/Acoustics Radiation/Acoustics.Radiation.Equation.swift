#if Radiation
    import Complex

    extension Acoustics.Radiation {
        struct Equation {
            var coefficients: [Complex.Number<Double>]
            var right: Complex.Number<Double>
        }
    }

    extension Acoustics.Radiation.Equation {
        mutating func add(_ other: Self, times factor: Complex.Number<Double>) {
            right += factor * other.right
            var values = other.coefficients.makeIterator()
            for index in coefficients.indices {
                if let value = values.next() { coefficients[index] += factor * value }
            }
        }
    }

    extension [Acoustics.Radiation.Equation] {
        consuming func leastSquares(unknowns: Int) -> [Complex.Number<Double>]? {
            let equations = consume self
            guard equations.count != unknowns else { return equations.eliminated() }
            var normal: Self = []
            normal.reserveCapacity(unknowns)
            for equation in equations.prefix(1) {
                for index in equation.coefficients.indices {
                    var coefficients: [Complex.Number<Double>] = []
                    coefficients.reserveCapacity(unknowns)
                    for _ in 0...index { coefficients.append(.zero) }
                    normal.append(Element(coefficients: coefficients, right: .zero))
                }
            }
            for equation in equations {
                var coefficients = equation.coefficients.makeIterator()
                for index in normal.indices {
                    if let coefficient = coefficients.next() {
                        normal[index].add(equation, times: coefficient.conjugate)
                    }
                }
            }
            for row in normal.indices {
                var coefficients = normal[row].coefficients.dropLast().makeIterator()
                for index in normal.indices {
                    guard let coefficient = coefficients.next() else { break }
                    normal[index].coefficients.append(coefficient.conjugate)
                }
            }
            return normal.eliminated()
        }

        consuming func eliminated() -> [Complex.Number<Double>]? {
            var rest = consume self
            var pivots: [(head: Complex.Number<Double>, equation: Element)] = []
            pivots.reserveCapacity(rest.count)
            while !rest.isEmpty {
                var pivot = 0
                var largest = 0.0
                for index in rest.indices {
                    if let size = rest[index].coefficients.last?.magnitude.squared.value, size >= largest {
                        largest = size
                        pivot = index
                    }
                }
                var equation = rest.removeLast()
                if pivot >= 0, pivot < rest.count { swap(&rest[pivot], &equation) }
                guard largest > 0, largest.isFinite, let head = equation.coefficients.popLast() else { return nil }
                let inverse = Complex.Number<Double>.one / head
                for index in rest.indices {
                    if let coefficient = rest[index].coefficients.popLast() {
                        let factor = coefficient * inverse
                        if factor != .zero { rest[index].add(equation, times: -factor) }
                    }
                }
                pivots.append((head, equation))
            }
            var solution: [Complex.Number<Double>] = []
            solution.reserveCapacity(pivots.count)
            for (head, equation) in pivots.reversed() {
                var sum = equation.right
                for (coefficient, value) in zip(equation.coefficients.reversed(), solution.reversed()) {
                    sum -= coefficient * value
                }
                solution.append(sum / head)
            }
            solution.reverse()
            return solution
        }
    }
#endif

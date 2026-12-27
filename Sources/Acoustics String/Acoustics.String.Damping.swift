#if String
    internal import Numeric
    internal import Standard_Library_Extensions

    extension Acoustics.String {
        @usableFromInline
        struct Damping: Sendable {
            @usableFromInline let steady: Decay::Decay.Value<Double>
            @usableFromInline let rising: Viscosity.Kinematic.Value<Double>
            @usableFromInline let steep: Double
            @usableFromInline let memory: [(strength: Double, time: Double)]
            @usableFromInline let interval: Double

            @usableFromInline
            init(
                steady: Decay::Decay.Value<Double>,
                rising: Viscosity.Kinematic.Value<Double>,
                steep: Double,
                memory: [(strength: Double, time: Double)] = [],
                every interval: Double = 0
            ) {
                precondition(
                    steady >= .zero && rising >= .zero && steep >= 0 && memory.allSatisfy { $0.strength >= 0 && $0.time > 0 }
                )
                self.steady = steady
                self.rising = rising
                self.steep = steep
                self.memory = memory
                self.interval = interval
            }
        }
    }

    extension Acoustics.String.Damping {
        @usableFromInline
        var strength: Double { memory.reduce(0) { $0 + $1.strength } }

        @usableFromInline
        func decay(_ beta: Double, angular: Double, spacing: Double) -> Double {
            let square = Self.felt(beta, spacing)
            var total = steady.underlying + rising.underlying * square + steep * square * square
            for part in memory { total += part.strength * square * Self.lagging(angular, part.time, interval) }
            return total
        }

        @usableFromInline
        static func lagging(_ angular: Double, _ time: Double, _ interval: Double) -> Double {
            guard interval > 0 else { return time / (2 * (1 + angular * angular * time * time)) }
            let follow = 1 - Double.math.exp(-interval / time)
            let turn = angular * interval
            let real = Double.math.cos(turn) - 1 + follow
            let imaginary = Double.math.sin(turn)
            return interval * follow * (1 - follow) / (2 * (real * real + imaginary * imaginary))
        }

        @usableFromInline
        static func felt(_ beta: Double, _ spacing: Double) -> Double {
            guard spacing > 0 else { return beta * beta }
            let half = Double.math.sin(beta * spacing / 2) * 2 / spacing
            return half * half
        }
    }

    extension Acoustics.String.Damping {
        static func lags(down lowest: Double) -> [Double] {
            var lags: [Double] = []
            var corner = 16_000.0
            while corner >= lowest / 2 {
                lags.append(1 / (2 * Double.pi * corner))
                corner /= Double.math.pow(10, 1.0 / 3)
            }
            return lags
        }

        init(
            matching decay: (_ frequency: Double) -> Double,
            length: Double,
            speed: Double,
            bending: Double,
            top: Double,
            spacing: Double = 0,
            every interval: Double = 0,
            remembering: Bool = false
        ) {
            var rows: [(x: Double, angular: Double, target: Double, weight: Double)] = []
            var partial = 1.0
            while true {
                let beta = partial * Double.pi / length
                let frequency = (speed * beta * beta + bending * beta * beta * beta * beta).squareRoot() / (2 * Double.pi)
                guard (frequency <= top && beta * spacing < Double.pi) || rows.isEmpty else { break }
                let target = decay(frequency)
                let weight = 1 / (partial * target * target)
                if target > 0, target.isFinite, weight.isFinite, frequency.isFinite {
                    rows.append((Self.felt(beta, spacing).squareRoot(), 2 * Double.pi * frequency, target, weight))
                }
                partial += 1
                if partial > 100_000 { break }
            }
            guard let lowest = rows.first, let top = rows.last, case let fourth = top.x * top.x * top.x * top.x,
                fourth > 0, fourth.isFinite
            else {
                self.init(steady: .zero, rising: .zero, steep: 0)
                return
            }
            let reach = top.x
            let lags = remembering ? Self.lags(down: lowest.angular / (2 * Double.pi)) : []
            func column(_ which: Int, _ row: (x: Double, angular: Double, target: Double, weight: Double)) -> Double {
                let scaled = (row.x / reach) * (row.x / reach)
                switch which {
                case 0: return 1

                case 1: return scaled

                case 2: return scaled * scaled

                default:
                    guard let time = lags.dropFirst(Swift.max(which, 3) - 3).first else { return 0 }
                    let reference = Self.lagging(top.angular, time, interval)
                    return reference > 0 ? scaled * Self.lagging(row.angular, time, interval) / reference : 0
                }
            }
            let columns = 3 + lags.count
            var matrix = [[Double]](repeating: [Double](repeating: 0, count: columns), count: columns)
            var vector = [Double](repeating: 0, count: columns)
            for row in rows {
                var lines = matrix.mutableSpan
                var sums = vector.mutableSpan
                var i = 0
                while i < lines.count, i < sums.count {
                    let left = column(i, row)
                    var line = lines[i].mutableSpan
                    var j = 0
                    while j < line.count {
                        line[j] += row.weight * left * column(j, row)
                        j += 1
                    }
                    sums[i] += row.weight * left * row.target
                    i += 1
                }
            }
            let found = Self.nonnegative(matrix, vector)
            let square = reach * reach
            var memory: [(strength: Double, time: Double)] = []
            var parts = found.makeIterator()
            let steady = parts.next() ?? 0
            let rising = parts.next() ?? 0
            let steep = parts.next() ?? 0
            for (time, strength) in zip(lags, IteratorSequence(parts)) where strength > 0 {
                memory.append((strength / (square * Self.lagging(top.angular, time, interval)), time))
            }
            self.init(
                steady: Decay::Decay.amount(steady),
                rising: Viscosity.Kinematic.amount(rising / square),
                steep: steep / (square * square),
                memory: memory,
                every: interval
            )
        }

        static func nonnegative(_ matrix: [[Double]], _ vector: [Double]) -> [Double] {
            let size = vector.count
            var solution = [Double](repeating: 0, count: size)
            var free = [Bool](repeating: false, count: size)
            func gradient(_ x: [Double]) -> [Double] {
                zip(matrix, vector).map { row, value in value - zip(row, x).reduce(0) { $0 + $1.0 * $1.1 } }
            }
            func solved(_ set: [Bool]) -> [Double]? {
                var system: [[Double]] = []
                system.reserveCapacity(size)
                for (chosen, (row, value)) in zip(set, zip(matrix, vector)) where chosen {
                    var line: [Double] = []
                    line.reserveCapacity(size &+ 1)
                    for (wanted, entry) in zip(set, row) where wanted { line.append(entry) }
                    line.append(value)
                    system.append(line)
                }
                guard let part = solve(system) else { return nil }
                var values = part.makeIterator()
                return set.map { $0 ? values.next() ?? 0 : 0 }
            }
            let scale = matrix.enumerated().reduce(0.0) { Swift.max($0, entry($1.element, $1.offset)) }
            fitting: for _ in 0..<(3 * size) {
                let slope = gradient(solution)
                guard
                    let entering = zip(free, slope).enumerated().lazy.filter({
                        !$0.element.0 && $0.element.1 > 1e-12 * scale * (1 + $0.element.1.magnitude)
                    }).max(by: { $0.element.1 < $1.element.1 })?.offset
                else { break }
                if entering >= 0, entering < free.count { free[entering] = true }
                var inner = 0
                while inner < 3 * size {
                    inner += 1
                    guard let trial = solved(free) else {
                        if entering >= 0, entering < free.count { free[entering] = false }
                        break fitting
                    }
                    if zip(free, trial).allSatisfy({ !$0 || $1 > 0 }) {
                        solution = trial
                        break
                    }
                    var step = 1.0
                    for (isFree, (value, goal)) in zip(free, zip(solution, trial)) where isFree && goal <= 0 {
                        step = Swift.min(step, value / (value - goal))
                    }
                    var values = solution.mutableSpan
                    var i = 0
                    while i < values.count, i < trial.count {
                        values[i] = values[i].interpolated(to: trial[i], at: step)
                        i += 1
                    }
                    var k = 0
                    while k < free.count, k < values.count {
                        if free[k] {
                            if values[k] <= 1e-300 {
                                free[k] = false
                                values[k] = 0
                            }
                        }
                        k += 1
                    }
                }
            }
            return solution.map { $0 > 0 ? $0 : 0 }
        }

        static func entry(_ row: [Double], _ column: Int) -> Double {
            column >= 0 && column < row.count ? row[column] : 0
        }

        static func solve(_ system: [[Double]]) -> [Double]? {
            var matrix = system
            let size = matrix.count
            guard size > 0 else { return [] }
            var column = 0
            while column >= 0, column < size, column < matrix.count {
                guard
                    let pivot = matrix.enumerated().dropFirst(column).max(by: {
                        entry($0.element, column).magnitude < entry($1.element, column).magnitude
                    }),
                    pivot.offset >= 0, pivot.offset < matrix.count,
                    entry(pivot.element, column).magnitude > 1e-300
                else { return nil }
                let lead = pivot.element
                var rows = matrix.mutableSpan
                let other = pivot.offset
                if column >= 0, column < rows.count, other >= 0, other < rows.count { rows.swapAt(column, other) }
                var row = 0
                while row < rows.count {
                    if row > column {
                        var line = rows[row].mutableSpan
                        let first = column >= 0 && column < line.count ? line[column] : 0
                        let factor = first / entry(lead, column)
                        var index = column
                        while index >= 0, index < line.count, index < lead.count {
                            line[index] -= factor * lead[index]
                            index += 1
                        }
                    }
                    row += 1
                }
                column += 1
            }
            var solution = [Double](repeating: 0, count: size)
            var row = Swift.min(matrix.count, solution.count) - 1
            while row >= 0, row < matrix.count, row < solution.count {
                var sum = entry(matrix[row], size)
                for (value, known) in zip(matrix[row], solution).dropFirst(row + 1) { sum -= value * known }
                solution[row] = sum / entry(matrix[row], row)
                row -= 1
            }
            return solution
        }
    }
#endif

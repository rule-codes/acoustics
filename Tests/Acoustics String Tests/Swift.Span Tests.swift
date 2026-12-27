#if String
    import Standard_Library_Extensions_Span
    import Testing
    @testable import Acoustics_String

    extension `Acoustics Tests` {
        @Suite struct Span {}
    }

    extension `Acoustics Tests`.Span {
        @Test func `Reading before the first element or past the last gives the other value`() {
            var numbers = [3.0, 4, 5]
            #expect((-1...3).map { numbers.span.element(at: $0, or: 9) } == [9, 3, 4, 5, 9])
            var read: [Double] = []
            do {
                let span = numbers.mutableSpan
                for index in (-1...3) { read.append(span.element(at: index, or: 9)) }
            }
            #expect(read == [9, 3, 4, 5, 9])
        }

        @Test func `A part starts where asked and ends with the numbers or the length, whichever is first`() {
            func part(from start: Int, _ length: Int) -> [Double] {
                let numbers = [3.0, 4, 5]
                let part = numbers.span.part(from: start, length)
                return part.indices.map { part[$0] }
            }
            #expect(part(from: 0, 3) == [3, 4, 5])
            #expect(part(from: 1, 1) == [4])
            #expect(part(from: 1, 7) == [4, 5])
            #expect(part(from: 4, 1) == [])
            #expect(part(from: 0, -1) == [])
        }

        @Test func `Adding to two neighbours, or adding a multiple of another element, needs both to be there`() {
            var numbers = [3.0, 4, 5]
            do {
                var span = numbers.mutableSpan
                for index in (-1...3) { span.add(10, 20, at: index) }
            }
            #expect(numbers == [13, 34, 25])
            numbers = [3, 4, 5]
            do {
                var span = numbers.mutableSpan
                for source in [-1, 3] { span.add(2, timesElementAt: source, at: 0) }
                for index in [-1, 3] { span.add(2, timesElementAt: 0, at: index) }
                span.add(2, timesElementAt: 0, at: 2)
                span.add(2, timesElementAt: 2, at: 0)
            }
            #expect(numbers == [25, 4, 11])
            let others = [1.0, 2]
            do {
                var span = numbers.mutableSpan
                for source in [-1, 2] { span.add(3, timesElementAt: source, of: others.span, at: 0) }
                for index in [-1, 3] { span.add(3, timesElementAt: 0, of: others.span, at: index) }
                span.add(3, timesElementAt: 0, of: others.span, at: 2)
                span.add(3, timesElementAt: 1, of: others.span, at: 0)
            }
            #expect(numbers == [31, 4, 14])
        }

        @Test func `Writing and adding change the element at an index, and nothing past either end`() {
            var numbers = [3.0, 4, 5]
            do {
                var span = numbers.mutableSpan
                for index in (-1...3) { span.add(Double(index + 2), at: index) }
            }
            #expect(numbers == [5, 7, 9])
            do {
                var span = numbers.mutableSpan
                for index in (-1...3) { span.put(Double(index), at: index) }
            }
            #expect(numbers == [0, 1, 2])
        }
    }
#endif

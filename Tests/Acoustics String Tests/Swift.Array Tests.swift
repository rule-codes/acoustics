#if String
    import Testing
    @testable import Acoustics_String

    @Suite struct `Swift.Array Tests` {
        @Test func `An array gives and takes only at its own places`() {
            var numbers = [1.0, 2, 3]
            #expect((-1...3).map { numbers[$0, beyond: 9] } == [9, 1, 2, 3, 9])
            for index in -1...3 { numbers[index, beyond: 9] = 10 * Double(index) }
            #expect(numbers == [0, 10, 20])
        }
    }
#endif

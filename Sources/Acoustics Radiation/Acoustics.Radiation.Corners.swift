#if Radiation

    extension Acoustics.Radiation {
        struct Corners<Value> {
            let a: Value
            let b: Value
            let c: Value
        }
    }

    extension Acoustics.Radiation.Corners {
        init?(_ values: [Value]) {
            guard values.count == 3 else { return nil }
            self.init(a: values[0], b: values[1], c: values[2])
        }

        func map<Result>(_ transform: (Value) -> Result) -> Acoustics.Radiation.Corners<Result> {
            Acoustics.Radiation.Corners<Result>(a: transform(a), b: transform(b), c: transform(c))
        }

        var reversed: Self { Self(a: a, b: c, c: b) }
    }

    extension Acoustics.Radiation.Corners where Value == Int {
        func values<Element>(in elements: [Element]) -> Acoustics.Radiation.Corners<Element> {
            map { elements[$0] }
        }
    }

    extension Acoustics.Radiation.Corners: Sendable where Value: Sendable {}
#endif

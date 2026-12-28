#if Fourier
    import Acoustics_Voice
    import Testing

    extension `Acoustics.Voice Tests` {
        @Suite struct Animal {}
    }

    extension `Acoustics.Voice Tests`.Animal {
        typealias Base = `Acoustics.Voice Tests`
        static let rate = 48000.0

        static func render(_ voice: Acoustics.Voice) throws(Acoustics.Voice.Error) -> [Double] {
            try voice.render(rate: Frequency.hertz(rate)).map { $0.underlying }
        }

        static func stretch(_ samples: [Double], _ start: Double, _ end: Double) -> [Double] {
            Array(samples[Int(start * rate)..<Int(end * rate)])
        }

        static func dispersion(_ formants: [Frequency.Value<Double>]) -> Double {
            var sum = 0.0
            var squares = 0.0
            for (i, formant) in formants.enumerated() {
                let x = Double(2 * i + 1) / 2
                sum += x * formant.underlying
                squares += x * x
            }
            return sum / squares
        }

        @Test
        func `The dog's formant dispersion is a growl's and a bark's`() throws {
            let dispersion = try Self.dispersion(Acoustics.Voice.dog.tract.formants(count: Cardinal(4)))
            #expect(Swift.abs(dispersion - 795) < 170.7, "\(dispersion) Hz")
            #expect(Base.error(dispersion, 744) < 0.1, "\(dispersion) Hz")
        }

        @Test
        func `The dog barks within a measured bark's pitch`() throws {
            let bark = try Self.stretch(Self.render(.dog), 0.06, 0.17)
            let f0 = Base.fundamental(bark, rate: Self.rate, low: 60, high: 1500)
            #expect(Swift.abs(f0 - 415.7) < 95.1, "\(f0) Hz")
        }

        @Test
        func `The cat meows at a measured meow's pitch and brightness`() throws {
            let meow = try Self.render(.cat)
            let middle = Base.fundamental(Self.stretch(meow, 0.2, 0.32), rate: Self.rate, low: 150, high: 1500)
            #expect(Base.error(middle, 698) < 0.15, "\(middle) Hz")
            for (start, end) in [(0.08, 0.2), (0.2, 0.32), (0.4, 0.52)] {
                let f0 = Base.fundamental(Self.stretch(meow, start, end), rate: Self.rate, low: 150, high: 1500)
                #expect(f0 > 221 && f0 < 1185, "\(f0) Hz at \(start) s")
            }
            let centroid = Base.centroid(Self.stretch(meow, 0.06, 0.56), rate: Self.rate)
            #expect(centroid > 530 && centroid < 3680, "\(centroid) Hz")
        }

        @Test
        func `The donkey's formants are near a horse's`() throws {
            let formants = try Acoustics.Voice.donkey.tract.formants(count: Cardinal(4)).map(\.underlying)
            for (formant, (mean, deviation)) in zip(formants, [(238.0, 53.0), (541, 72), (1005, 85), (1332, 125)]) {
                #expect(Swift.abs(formant - mean) < 2 * deviation, "\(formant) Hz, measured \(mean)")
            }
        }

        @Test
        func `The donkey's hee is a horse whinny's pitch and its haw far below`() throws {
            let bray = try Self.render(.donkey)
            let hee = Base.fundamental(Self.stretch(bray, 0.15, 0.45), rate: Self.rate, low: 60, high: 1500)
            let haw = Base.fundamental(Self.stretch(bray, 0.7, 1.0), rate: Self.rate, low: 60, high: 1500)
            #expect(Swift.abs(hee - 385) < 87, "\(hee) Hz")
            #expect(haw < hee / 2, "\(haw) Hz")
        }

        @Test
        func `The rooster's windpipe and shut beak ring as a tube closed at the syrinx`() throws {
            let formants = try Acoustics.Voice.rooster.tract.formants(count: Cardinal(3))
            let length = 0.196 + 8 * 2.9e-3 / (3 * Double.pi)
            for (n, formant) in formants.enumerated() {
                let exact = Double(2 * n + 1) * Base.c / (4 * length)
                #expect(Base.error(formant.underlying, exact) < 0.01, "\(formant.underlying) Hz, exact \(exact)")
            }
        }

        @Test
        func `The rooster crows near its windpipe's first resonance with a band where crows have theirs`() throws {
            let crow = try Self.render(.rooster)
            let resonance = try Acoustics.Voice.rooster.tract.formants(count: .one)[0].underlying
            let last = Self.stretch(crow, 0.95, 1.85)
            let f0 = Base.fundamental(last, rate: Self.rate, low: 150, high: 1500)
            #expect(f0 > 300 && f0 < 1.1 * resonance, "\(f0) Hz, resonance \(resonance) Hz")
            let band =
                Base.spectrum(last, rate: Self.rate)
                .filter { $0.frequency > 1000 && $0.frequency < 4000 }
                .max { $0.power < $1.power }?.frequency ?? 0
            #expect(band > 1200 && band < 2500, "\(band) Hz")
        }

        @Test
        func `The rooster's crow climbs through its syllables and falls at its end`() throws {
            let crow = try Self.render(.rooster)
            let first = Base.fundamental(Self.stretch(crow, 0.06, 0.18), rate: Self.rate, low: 150, high: 1500)
            let third = Base.fundamental(Self.stretch(crow, 0.56, 0.76), rate: Self.rate, low: 150, high: 1500)
            let crest = Base.fundamental(Self.stretch(crow, 1.0, 1.3), rate: Self.rate, low: 150, high: 1500)
            let tail = Base.fundamental(Self.stretch(crow, 1.86, 2.0), rate: Self.rate, low: 150, high: 1500)
            #expect(third > first + 20, "\(first) Hz, then \(third) Hz")
            #expect(crest > first + 40, "\(first) Hz, then \(crest) Hz")
            #expect(tail < crest - 60, "\(crest) Hz, then \(tail) Hz")
        }

        @Test
        func `The rooster's crow swells to its last syllable and is sung to its end`() throws {
            let crow = try Self.render(.rooster)
            func level(_ start: Double, _ end: Double) -> Double {
                let part = Self.stretch(crow, start, end)
                return (part.reduce(0) { $0 + $1 * $1 } / Double(part.count)).squareRoot()
            }
            #expect(level(1.0, 1.6) > 1.5 * level(0.06, 0.18))
            #expect(level(1.6, 1.8) > 0.5 * level(1.0, 1.6))
            #expect(level(1.95, 2.03) < 0.5 * level(1.6, 1.8))
            #expect(level(0.215, 0.245) < 0.2 * level(0.06, 0.18))
        }

        @Test
        func `A call stretched lasts longer and a call tensed is sung higher`() throws {
            var slow = Acoustics.Voice.rooster
            slow.call = slow.call.stretched(by: 1.05)
            var low = Acoustics.Voice.rooster
            low.call = low.call.tensed(by: 0.94)
            #expect(Base.error(slow.call.duration.underlying, 1.05 * Acoustics.Voice.rooster.call.duration.underlying) < 1e-9)
            #expect(low.call.duration == Acoustics.Voice.rooster.call.duration)
            let usual = try Base.fundamental(Self.stretch(Self.render(.rooster), 1.0, 1.3), rate: Self.rate, low: 150, high: 1500)
            let lower = try Base.fundamental(Self.stretch(Self.render(low), 1.0, 1.3), rate: Self.rate, low: 150, high: 1500)
            #expect(lower < usual, "\(lower) Hz against \(usual) Hz")
        }
    }
#endif
